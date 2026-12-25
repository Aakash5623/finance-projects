# When AI news breaks, who moves with Nvidia?

An event study of 31 stocks around 26 AI news events from January 2025 to December 2026. When news hits the industry leader, do its peers move with it, or gain at its expense?

## Answer

It depends on the news. Industry and chip-policy news moved the whole AI supply chain. News about Nvidia alone moved its peers much less.

| Group | Average move on industry and policy news (9 events) | Average move on Nvidia news (17 events) |
|---|---:|---:|
| Nvidia | 6.2%*** | 5.7%*** |
| Rivals | 4.5%*** | 1.1% |
| Suppliers | 2.4%** | 0.9%* |
| Partners | 3.5%*** | 1.4%* |
| Indian AI-linked IT | 0.4% | 0.3% |
| Consumer staples (control) | -0.5% | 0.0% |

Moves are abnormal returns on the event day. A positive number means the group moved in the direction of the news. Stars mark significance at 10%, 5% and 1%.

![Average move by group and type of news](moves-by-news-type.png)

**For a portfolio manager:** a shock specific to the leader can be hedged with its rivals, but an industry shock cannot. Indian AI-linked IT did not move with US AI news, so it diversified an AI allocation in this sample.

## Method

1. **Event study.** A market model is fitted for each stock and event, using an equal-weighted S&P 500, the KOSPI or the Nifty 50 as the benchmark.
2. **Significance.** A group move counts only if two separate tests agree (Boehmer-Musumeci-Poulsen and Brown-Warner). On 122 ordinary days this rule raised few false alarms, while a simple t-test raised many.
3. **Regression.** The result is tested against beta, volatility, size, earlier price moves and region, with standard errors clustered by event. On industry news, partners still moved 2.6 points more than the control group (p = 0.02). For rivals the gap was 3.3 points, just short of the 5% level (p = 0.053).
4. **Cross-check.** The Excel VBA engine and the Python notebook give the same results for all 789 stock-event pairs.

## Files

| File | What it does |
|---|---|
| [1_data.ipynb](1_data.ipynb) | Downloads prices and builds the event list, with sources |
| [EventStudyEngine.bas](EventStudyEngine.bas) | Runs the event study in Excel VBA |
| [2_event_study_and_regression.ipynb](2_event_study_and_regression.ipynb) | Repeats it in Python and runs the regressions, with saved output |

Run the first notebook, then the second. Prices come from Yahoo Finance and are not stored here.

## Limits

- Groups are small, with four to nine stocks each.
- Some events fall within days of each other, so their effects can overlap.
- The direction of earnings news is taken from Nvidia's own reaction. This makes Nvidia's own average move on that news positive by design.

## Context

MBA coursework in Financial Analytics at IIM Bodh Gaya, December 2026.
