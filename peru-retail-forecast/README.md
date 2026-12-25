# Forecasting Peru's retail sales for a purchase decision

How fast will real retail sales grow in August and September 2026, and how much stock should a department store commit to for the fourth quarter?

**Read the [five-page executive brief](peru-retail-forecast-brief.pdf).** It is written as a memo to the planning head and CFO of Saga Falabella Peru. This is a coursework scenario, not work done for the company.

## Answer

- **Forecast:** real retail sales grow 6.8% in August and 5.9% in September, year on year. The 95% range for August is wide, from -3% to 17%.
- **Recommendation:** commit a PEN 904 million purchase budget, which is 7.5% more volume than last year.
- **What would change it:** hold volumes if electricity generation growth stays below 4.9% for two months, and cut them if it falls below 1.7%.

## Models

Monthly data, January 2015 to July 2026.

| Model | Drivers | R-squared | Can it forecast? |
|---|---|---:|---|
| 1 | Electricity generation | 0.49 | No, electricity is published too late |
| 2 | Electricity, consumer loans, exchange rate, policy rate | 0.82 | Only under assumed scenarios |
| 3 | Last month's growth, policy rate | 0.57 | Yes |

Models 2 and 3 also control for the pandemic shock and rebound.

## Does it beat a simple guess?

Each model was re-estimated on data to July 2024, then tested on the next 24 months.

| Forecast | Error (RMSE, points) |
|---|---:|
| **Model 3** | **4.04** |
| Naive: growth stays at last month's rate | 4.51 |
| Model 2, given the actual driver values | 4.62 |
| Model 3 plus consumer loans | 5.36 |

Model 3's error is about 10% lower than the naive forecast's, but 24 months is too short to be sure the gain is real (Diebold-Mariano p = 0.39). Model 2 fits the past best but forecasts worse, so it is used only for scenarios.

## From forecast to order

The order is treated as a newsvendor problem: running short costs 0.33 per PEN 1 of demand and overstocking costs 0.23. Three scenarios then turn the growth forecast into a budget.

| Scenario | Purchase budget, PEN million | Volume vs last year | Decision |
|---|---:|---:|---|
| Baseline | 904 | +7.5% | Expand |
| Optimistic | 930 | +10.6% | Expand |
| Pessimistic | 846 | +0.5% | Hold |

## Limits

- **The decision is close.** The recommendation uses Model 2 with assumed electricity growth. Model 3, the better forecaster, gives 3.9% and 2.7% growth and only 4.5% more volume, just under the 5% hurdle for expanding.
- The electricity link is mostly a pandemic effect. Without those months, its correlation with retail growth falls from 0.70 to 0.06.
- Model 2's errors are autocorrelated (Durbin-Watson 1.24), so its standard errors are too small. With robust errors, electricity, the exchange rate and the policy rate remain significant and consumer loans do not.
- The fourth-quarter sales base, clearance recovery and 5% hurdle are assumptions.

## Data and context

The data comes from CEIC, a licensed database, so the Excel workbook is not published here. Individual MBA assignment at IIM Bodh Gaya, October 2026.
