# Does Bitcoin move the S&P 500 or gold?

A time-series study in R of whether Bitcoin's returns and volatility carry over into US equities and gold, from January 2018 to February 2026.

## Answer

There is little reliable evidence that it does. A standard test says Bitcoin's weekly returns predict the S&P 500, but the result does not survive closer checks.

| Weekly sample | Standard test, p-value | Robust test, p-value |
|---|---:|---:|
| Full sample, 423 weeks | < 0.001 | 0.10 |
| Without the 2020 crash | 0.05 | 0.11 |
| 2018 to 2021 | < 0.001 | 0.13 |
| 2022 to 2026 | 0.45 | 0.52 |

The test asks whether past Bitcoin returns help predict the S&P 500 (Granger causality). The robust version allows for volatility that changes over time, which is normal in market data. There is no sign of an effect after 2021, or from the S&P 500 to Bitcoin.

- **Volatility:** adding Bitcoin's previous-day squared return to a GARCH(1,1) model of the S&P 500 does not improve the fit.
- **Gold:** the previous day's Bitcoin return does not predict gold (p = 0.46).

## Two choices that matter

- **Weekend returns.** Bitcoin trades every day and the S&P 500 does not. Prices are lined up before returns are calculated, so Bitcoin's weekend moves are kept.
- **Robust tests.** Market volatility is uneven, so the standard test overstates its own precision. Relying on it would have reversed the conclusion.

## Data and code

Daily prices for BTC-USD, the S&P 500 (^GSPC) and gold futures (GC=F) come from Yahoo Finance. [analysis.R](analysis.R) downloads them, so no data is stored here.

```r
install.packages(c("quantmod", "vars", "rugarch", "lmtest", "sandwich"))
source("analysis.R")
```

## Limits

- Yahoo's daily Bitcoin price is taken a few hours after the US stock market closes, so the two series are not measured at the same moment.
- Granger causality is about prediction. It does not prove that one market moves another.

## Context

Individual MBA econometrics assignment at IIM Bodh Gaya, February 2026, later revised with the checks above.
