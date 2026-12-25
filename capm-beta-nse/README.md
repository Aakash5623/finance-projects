# Beta and CAPM on five NSE stocks

How much market risk did five Indian stocks carry, and did they earn the return that risk implied?

**Period:** 2 April 2024 to 28 March 2025, 248 daily returns  
**Benchmark:** NIFTY 50  
**Tool:** Excel ([capm-beta-nse.xlsx](capm-beta-nse.xlsx)), with live formulas throughout

## Results

| Stock | Beta | Actual return | CAPM expected | Alpha | Alpha t-stat |
|---|---:|---:|---:|---:|---:|
| Asian Paints | 0.60 | -18.3% | 5.9% | -24.3% | -1.19 |
| DLF | 1.69 | -28.0% | 5.2% | -33.3% | -1.37 |
| ITC | 0.67 | 3.3% | 5.9% | -2.6% | -0.16 |
| TVS Motor | 1.07 | 16.6% | 5.6% | 11.0% | 0.45 |
| Mazagon Dock | 1.74 | 120.1% | 5.2% | 115.0% | 1.86 |

## What it shows

- **Similar beta, opposite outcomes.** DLF and Mazagon Dock both moved about 1.7 times as much as the index, yet one lost 28% and the other gained 120%. Most of Mazagon Dock's movement was specific to the company: the index explains only 14% of it.
- **The market premium was negative.** The NIFTY 50 returned 5.7%, below the 6.33% risk-free rate, so CAPM expected slightly less from higher-beta stocks in this period.
- **No alpha is statistically significant.** Every t-stat is below 2 in size, so one year of data cannot separate skill or mispricing from chance.

## Method

1. Beta is the covariance of stock and index returns divided by the variance of index returns.
2. Returns are the average daily return multiplied by 252.
3. Expected return is the risk-free rate plus beta times the realised market premium.
4. Alpha is the actual return minus the expected return.

## Limits

- One year of daily data, and price returns only, so dividends are left out.
- Averaging daily returns and multiplying by 252 differs from a buy-and-hold return. Mazagon Dock's compounded return over the period was 164%.
- The workbook also has a forward-looking view that assumes a 16.58% market return. Under that assumption TVS Motor's gap falls to about zero, so its result depends on the market return chosen.
- The 6.33% risk-free rate is an assumption. Using 6% or 7% instead would change each alpha by less than one point.
- Past alpha is not a valuation or a recommendation.

## Context

MBA coursework at IIM Bodh Gaya, 2025. Later corrected and extended with standard errors and significance tests.
