# Which bank customers will take a term deposit?

A small classification study showing why accuracy can mislead when few customers say yes.

## Results

The sample has 149 customers, of whom 23 (15%) subscribed.

| Model | Accuracy | Subscribers found (recall) | Correct when it says yes (precision) |
|---|---:|---:|---:|
| Predict that nobody subscribes | 84.6% | 0% | n/a |
| Excel Solver rule, tested on the data it was fitted to | 87.2% | 26% | 75% |
| Linear discriminant analysis | 86.1% | 20% | 66% |
| The same, treating both classes as equally important | 77.4% | 49% | 34% |

The last two rows are cross-validated and averaged over 50 random splits.

- **High accuracy means little here.** Predicting "no" for everyone already scores 84.6%.
- **The useful trade-off is recall.** The last model finds about half the subscribers, against a fifth for the standard one, but two in three of its "yes" calls are wrong.
- **Account balance adds nothing.** A model using only the length of the last call does slightly better than one using both.

## The catch

Call duration is known only after the call ends, so this model could not choose whom to call. A usable version would need facts known beforehand, such as age, job, existing loans and past contact.

## Run it

```
pip install pandas scikit-learn
python lda.py
```

## Data and context

[customers.csv](customers.csv) is a sample of the [Bank Marketing dataset](https://archive.ics.uci.edu/dataset/222/bank+marketing) (Moro, Rita and Cortez, UCI Machine Learning Repository, CC BY 4.0), which covers a Portuguese bank.

MBA coursework in Advanced Spreadsheet Modelling at IIM Bodh Gaya, 2026. First built in Excel with Solver, then rebuilt and cross-validated in Python.
