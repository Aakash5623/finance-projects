"""Which bank customers will take a term deposit? A small discriminant analysis.

Run: pip install pandas scikit-learn, then python lda.py
"""
from pathlib import Path

import pandas as pd
from sklearn.discriminant_analysis import LinearDiscriminantAnalysis
from sklearn.metrics import accuracy_score, precision_score, recall_score
from sklearn.model_selection import StratifiedKFold, cross_val_predict

REPEATS = 50  # one split of 149 customers is noisy, so average over many

data = pd.read_csv(Path(__file__).with_name("customers.csv"))
y = data["subscribed"]


def scores(predicted):
    return {"Accuracy": accuracy_score(y, predicted),
            "Precision": precision_score(y, predicted, zero_division=0),
            "Recall": recall_score(y, predicted)}


def cross_validated(columns, priors=None):
    model = LinearDiscriminantAnalysis(priors=priors)
    runs = [scores(cross_val_predict(model, data[columns], y,
                                     cv=StratifiedKFold(5, shuffle=True, random_state=seed)))
            for seed in range(REPEATS)]
    return pd.DataFrame(runs).mean().to_dict()


both, duration, balance = ["balance", "call_duration_seconds"], ["call_duration_seconds"], ["balance"]
equal = [0.5, 0.5]
table = pd.DataFrame({
    "Predict nobody subscribes": scores(0 * y),
    # Weight and cutoff found with Excel Solver, which gave balance a weight of zero
    "Excel Solver rule, same data": scores((4.224426 * data["call_duration_seconds"] >= 3031.29).astype(int)),
    "LDA, balance and duration": cross_validated(both),
    "LDA, balance and duration, equal class weights": cross_validated(both, equal),
    "LDA, duration only, equal class weights": cross_validated(duration, equal),
    "LDA, balance only, equal class weights": cross_validated(balance, equal),
}).T

print(f"{len(data)} customers, {y.sum()} subscribed ({y.mean():.1%})\n")
print(table.round(3).to_string())
