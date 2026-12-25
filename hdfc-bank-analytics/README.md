# Operations and marketing models for a large bank

Small models of decisions a bank like HDFC Bank faces, from where to spend to whom to call.

## Results

| Question | Method | Answer |
|---|---|---|
| How should Rs 400 crore be split between branches and ATMs? | Linear programming | 200 branches and 1,000 ATMs |
| How much cash should an ATM hold each day? | Newsvendor model | About Rs 5.8 lakh, not the Rs 4.5 lakh first tested |
| Is one ATM enough at a busy branch? | Queue simulation | Usually: the average wait is 0.9 minutes, but one customer in 20 waits over 3.6 |
| Which city should get the next branch? | Analytic hierarchy process | City A, unless customer reach counts for less than 47% of the decision |
| Who is likely to open a term deposit? | Association rules | Customers with no loans: 25% did, against 15% overall |
| How likely is a married manager with a housing loan to open one? | Naive Bayes | 7% |
| How far can UPI payments grow? | Bass diffusion | This model cannot say |

## What the checks changed

- **UPI growth.** The submitted version read the fitted limit of 754 billion as payments per year, with plenty of room to grow. It is a lifetime total, and 65% of it was used by FY25. The model then has payments falling from 185 billion to 82 billion in two years, which is not believable. Bass describes people adopting a product once, while UPI payments repeat.
- **ATM cash.** Rs 4.5 lakh runs out on about 23% of days. On the same assumptions, running out costs far more than idle cash, so holding more is cheaper.
- **City choice.** The submitted report gave weights of 83% and 17%. The model uses 75% and 25%, and the scores match those.

## Limits

- Costs, staffing, cash demand, arrival times and city ratings are assumptions, not HDFC Bank data.
- The customers come from a Portuguese bank, and only 23 of the 149 opened a deposit. Three rules were tested, so treat the no-loans result (p = 0.018) as a lead, not proof.

## Run it

```
pip install pandas numpy scipy
python bank_analytics.py
```

## Data and context

[customers.csv](customers.csv) is a sample of the [Bank Marketing dataset](https://archive.ics.uci.edu/dataset/222/bank+marketing) (Moro, Rita and Cortez, UCI Machine Learning Repository, CC BY 4.0). UPI volumes are from NPCI, and FY25 is an estimate from part-year figures.

MBA coursework in Advanced Spreadsheet Modelling at IIM Bodh Gaya, 2026, submitted as a team project. Built in Excel, then rebuilt and checked in Python. The [customer response model](../customer-response-lda) comes from the same project.
