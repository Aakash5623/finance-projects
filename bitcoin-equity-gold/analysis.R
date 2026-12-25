# Does Bitcoin move the S&P 500 or gold?
# 1. Weekly VAR and Granger causality, with robust tests and sub-periods
# 2. GARCH(1,1) with the previous day's squared Bitcoin return
# 3. Gold on the previous day's Bitcoin return, with robust standard errors
#
# Needs: install.packages(c("quantmod", "vars", "rugarch", "lmtest", "sandwich"))

library(quantmod)
library(vars)
library(rugarch)
library(lmtest)
library(sandwich)

# Fixed dates, so that a later run uses the same sample
start_date <- as.Date("2018-01-01")
end_date   <- as.Date("2026-02-17")

# ---- Data ----
adjusted_price <- function(ticker, name) {
  prices <- na.omit(Ad(getSymbols(ticker, src = "yahoo", from = start_date,
                                  to = end_date, auto.assign = FALSE)))
  colnames(prices) <- name
  prices
}

# Line up prices first and compute returns second. Bitcoin trades at weekends, so
# computing returns first and then matching dates would drop its weekend moves.
prices <- na.omit(merge(adjusted_price("BTC-USD", "BTC"),
                        adjusted_price("^GSPC", "SPX"),
                        adjusted_price("GC=F", "GOLD")))
daily  <- na.omit(diff(log(prices)))
weekly <- na.omit(diff(log(prices[endpoints(prices, on = "weeks")])))[, c("BTC", "SPX")]
cat("Observations:", nrow(daily), "daily,", nrow(weekly), "weekly\n")

# ---- 1. Weekly VAR and Granger causality ----
granger <- function(data, label) {
  model <- VAR(as.matrix(data), p = 2, type = "const")
  p_value <- function(cause, ...) causality(model, cause = cause, ...)$Granger$p.value[1]
  data.frame(sample = label, weeks = nrow(data),
             btc_to_spx = p_value("BTC"),
             btc_to_spx_robust = p_value("BTC", vcov. = vcovHC(model)),
             spx_to_btc = p_value("SPX"))
}

crash <- index(weekly) >= as.Date("2020-02-20") & index(weekly) <= as.Date("2020-04-10")
results <- rbind(granger(weekly, "Full sample"),
                 granger(weekly[!crash], "Without the 2020 crash"),
                 granger(weekly["/2021"], "2018 to 2021"),
                 granger(weekly["2022/"], "2022 to 2026"))
cat("\nGranger causality p-values\n")
print(results, digits = 2, row.names = FALSE)

# ---- 2. Does Bitcoin help explain S&P 500 volatility? ----
n <- nrow(daily)
btc_squared_lag <- (100 * coredata(daily$BTC)[-n])^2
spx_percent <- 100 * daily$SPX[-1]

garch_spec <- function(regressor = NULL) {
  ugarchspec(variance.model = list(model = "sGARCH", garchOrder = c(1, 1),
                                   external.regressors = regressor),
             mean.model = list(armaOrder = c(1, 0), include.mean = TRUE),
             distribution.model = "std")
}
without_btc <- ugarchfit(garch_spec(), spx_percent)
with_btc    <- ugarchfit(garch_spec(matrix(btc_squared_lag)), spx_percent)
cat("\nGARCH log-likelihood without Bitcoin:", likelihood(without_btc),
    " with Bitcoin:", likelihood(with_btc), "\n")

# ---- 3. Gold on the previous day's Bitcoin return ----
gold_data <- data.frame(gold = coredata(daily$GOLD)[-1], btc_lag = coredata(daily$BTC)[-n])
gold_model <- lm(gold ~ btc_lag, data = gold_data)
cat("\nGold regression\n")
print(coeftest(gold_model, vcov = vcovHC(gold_model, type = "HC1")))
