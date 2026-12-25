"""Which bank customers will take a term deposit? A small discriminant analysis.

Run: pip install pandas scikit-learn, then python lda.py
"""
from pathlib import Path

import pandas as pd
from sklearn.discriminant_analysis import LinearDiscriminantAnalysis
from sklearn.metrics import accuracy_score, f1_score, precision_score, recall_score, roc_auc_score
from sklearn.model_selection import StratifiedKFold, cross_val_predict

data = pd.read_csv(Path(__file__).with_name("customers.csv"))
y = data["subscribed"]
folds = StratifiedKFold(n_splits=5, shuffle=True, random_state=42)


def scores(name, predicted):
    return {"Model": name, "Accuracy": accuracy_score(y, predicted),
            "Precision": precision_score(y, predicted, zero_division=0),
            "Recall": recall_score(y, predicted), "F1": f1_score(y, predicted)}


rows = [scores("Predict nobody subscribes", 0 * y),
        # Weight and cutoff found with Excel Solver; balance received a weight of zero
        scores("Excel Solver rule, same data", (4.224426 * data["call_duration_seconds"] >= 3031.29).astype(int))]

for label, columns in [("balance and call duration", ["balance", "call_duration_seconds"]),
                       ("balance only", ["balance"])]:
    for weights, priors in [("", None), (", equal class weights", [0.5, 0.5])]:
        model = LinearDiscriminantAnalysis(priors=priors)
        predicted = cross_val_predict(model, data[columns], y, cv=folds)
        probability = cross_val_predict(model, data[columns], y, cv=folds, method="predict_proba")[:, 1]
        rows.append({**scores(f"LDA, {label}{weights}", predicted), "ROC AUC": roc_auc_score(y, probability)})

print(f"{len(data)} customers, {y.sum()} subscribed ({y.mean():.1%})\n")
print(pd.DataFrame(rows).round(3).to_string(index=False))
