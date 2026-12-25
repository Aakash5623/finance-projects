# Four ways to build a five-stock portfolio

Does optimising a portfolio beat simply splitting the money equally? This compares four portfolios of UltraTech Cement, HDFC Life, ONGC, Tech Mahindra and Max Healthcare, using daily returns from April 2025 to March 2026.

## Results

| Portfolio | Annual return | Annual risk | Largest share of risk from one stock |
|---|---:|---:|---:|
| Equal weight | -1.3% | 14.3% | 22.5% |
| Maximum return at the same risk | 0.4% | 14.3% | 28.0% |
| Minimum variance | -1.1% | 14.2% | 22.2% |
| Risk parity | -1.2% | 14.3% | 20.0% |

- **Diversification did most of the work.** The average stock had 23.6% annual risk, against 14.3% for the equal-weight portfolio.
- **Optimising added little.** All four portfolios carry almost the same risk. The maximum-return portfolio gained 1.7 points, mainly by holding more ONGC, the year's best performer.
- **The advantage did not last.** With weights chosen on the first half of the year, the minimum variance portfolio had more risk in the second half than equal weighting (16.5% against 14.5%).
- **Every portfolio lagged the 7.2% risk-free rate** used in the study, so all the Sharpe ratios are negative.

## Method

[portfolios.py](portfolios.py) finds the weights from [returns.csv](returns.csv), with no short selling. It confirms the minimum variance weights against their closed-form solution.

```
pip install numpy pandas scipy
python portfolios.py
```

## Limits

- The table chooses and measures the weights on the same year, which flatters the optimised portfolios.
- Five stocks and one year is a small sample, and trading costs are ignored.

## Context

MBA coursework in Security Analysis and Portfolio Management at IIM Bodh Gaya, 2026. First built in Excel with Solver, then rebuilt in Python.
