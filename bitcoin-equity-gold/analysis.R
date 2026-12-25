# Does Bitcoin move the S&P 500 or gold?
# 1. Weekly VAR and Granger causality: do Bitcoin returns lead equity returns?
# 2. GARCH(1,1) with squared Bitcoin returns: does Bitcoin add to equity volatility?
# 3. Gold on lagged Bitcoin returns, with robust standard errors.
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

# ---- Data: daily log returns ----
daily_log_return <- function(ticker, name) {
  prices <- getSymbols(ticker, src = "yahoo", from = start_date, to = end_date,
                       auto.assign = FALSE)
  returns <- dailyReturn(na.omit(Ad(prices)), type = "log")
  colnames(returns) <- name
  returns
}

btc  <- daily_log_return("BTC-USD", "BTC")
spx  <- daily_log_return("^GSPC", "SPX")
gold <- daily_log_return("GC=F", "GOLD")

daily <- na.omit(merge(btc, spx, gold))
cat("Daily observations:", nrow(daily), "\n")

# ---- 1. Weekly VAR and Granger causality ----
week_ends <- endpoints(daily, on = "weeks")
weekly <- merge(period.apply(daily$BTC, week_ends, sum),
                period.apply(daily$SPX, week_ends, sum))
colnames(weekly) <- c("BTC", "SPX")
cat("Weekly observations:", nrow(weekly), "\n")

var_model <- VAR(as.matrix(weekly), p = 2, type = "const")
print(summary(var_model))
print(causality(var_model, cause = "BTC")$Granger)
print(causality(var_model, cause = "SPX")$Granger)

# ---- 2. GARCH(1,1) with squared Bitcoin returns in the variance equation ----
btc_squared <- as.matrix(daily$BTC^2)

garch_spec <- ugarchspec(
  variance.model = list(model = "sGARCH", garchOrder = c(1, 1),
                        external.regressors = btc_squared),
  mean.model = list(armaOrder = c(1, 0), include.mean = TRUE),
  distribution.model = "std"
)
garch_fit <- ugarchfit(garch_spec, daily$SPX)
print(garch_fit@fit$matcoef)

# ---- 3. Gold on the previous trading day's Bitcoin return ----
gold_data <- na.omit(merge(daily$GOLD, xts::lag.xts(daily$BTC, k = 1)))
colnames(gold_data) <- c("GOLD", "BTC_lag1")

gold_model <- lm(GOLD ~ BTC_lag1, data = as.data.frame(gold_data))
print(coeftest(gold_model, vcov = vcovHC(gold_model, type = "HC1")))
