"""Four long-only portfolios of five Indian stocks, April 2025 to March 2026.

Run: pip install numpy pandas scipy, then python portfolios.py
"""
from pathlib import Path

import numpy as np
import pandas as pd
from scipy.optimize import minimize

RISK_FREE = 0.072

returns = pd.read_csv(Path(__file__).with_name("returns.csv"), index_col="date", parse_dates=True)
stocks = returns.drop(columns="Nifty 50")
days = len(stocks)
mean = stocks.mean().to_numpy()
cov = stocks.cov(ddof=0).to_numpy()
n = stocks.shape[1]
equal = np.full(n, 1 / n)


def annual_return(w):
    return (1 + w @ mean) ** days - 1


def annual_risk(w):
    return np.sqrt(w @ cov @ w * days)


def risk_shares(w):
    return w * (cov @ w) / (w @ cov @ w)


def optimise(objective, extra=()):
    constraints = [{"type": "eq", "fun": lambda w: w.sum() - 1}, *extra]
    result = minimize(objective, equal, method="SLSQP", bounds=[(0, 1)] * n,
                      constraints=constraints, options={"ftol": 1e-14, "maxiter": 1000})
    if not result.success:
        raise RuntimeError(result.message)
    return result.x


risk_limit = annual_risk(equal)
portfolios = {
    "Equal weight": equal,
    "Maximum return": optimise(lambda w: -annual_return(w),
                               [{"type": "ineq", "fun": lambda w: risk_limit - annual_risk(w)}]),
    "Minimum variance": optimise(annual_risk),
    "Risk parity": optimise(lambda w: 100 * ((risk_shares(w) - 1 / n) ** 2).sum()),
}

summary = pd.DataFrame({
    name: {
        **dict(zip(stocks.columns, w)),
        "Annual return": annual_return(w),
        "Annual risk": annual_risk(w),
        "Sharpe ratio": (annual_return(w) - RISK_FREE) / annual_risk(w),
        "Largest risk share": risk_shares(w).max(),
    }
    for name, w in portfolios.items()
}).T
print(summary.round(4).T.to_string())

# Check: the closed-form minimum variance weights should match the optimiser
closed_form = np.linalg.solve(cov, np.ones(n))
closed_form /= closed_form.sum()
print("\nLargest gap to closed-form minimum variance weights:",
      f"{np.abs(closed_form - portfolios['Minimum variance']).max():.1e}")

# Out-of-sample test: choose weights on the first half, measure risk on the second
half = days // 2
cov = stocks.iloc[:half].cov(ddof=0).to_numpy()
first_half_weights = optimise(annual_risk)
cov = stocks.iloc[half:].cov(ddof=0).to_numpy()
print(f"\nSecond-half risk: equal weight {annual_risk(equal):.1%}, "
      f"minimum variance chosen on the first half {annual_risk(first_half_weights):.1%}")
