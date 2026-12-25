# Does Bitcoin move the S&P 500 or gold?

A time-series study in R of whether Bitcoin's returns and volatility carry over into US equities and gold, using data from January 2018 to February 2026.

## Results

| Question | Method | Finding |
|---|---|---|
| Do Bitcoin returns lead S&P 500 returns? | Weekly VAR with two lags, Granger causality test | Yes (F = 11.4, p < 0.001). There is no significant effect in the other direction |
| Does Bitcoin add to S&P 500 volatility? | GARCH(1,1) with squared Bitcoin returns in the variance equation | No significant effect (p about 0.99) |
| Does gold react to Bitcoin? | Regression on the previous day's Bitcoin return, robust standard errors | No significant effect (p > 0.25) |

Bitcoin and equities appear linked through returns, not through volatility. S&P 500 volatility is highly persistent (alpha + beta is about 0.99), so it is explained mainly by its own past.

## Data

Daily prices for BTC-USD, the S&P 500 (^GSPC) and gold futures (GC=F) from Yahoo Finance, converted to log returns. This gives 2,044 daily and 425 weekly observations. The script downloads the data, so no data file is stored here.

## Run it

```r
install.packages(c("quantmod", "vars", "rugarch", "lmtest", "sandwich"))
source("analysis.R")
```

## Limits

- Granger causality shows that Bitcoin returns help predict equity returns. It does not prove that one causes the other.
- The sample includes March 2020, when most assets fell together, so a few extreme weeks may drive the result. Testing it without that period is the natural next step.
- Yahoo Finance revises past prices, so a new run may differ slightly.

## Context

Individual MBA econometrics assignment at IIM Bodh Gaya, February 2026. The results come from the original report; the script has since been tidied.
