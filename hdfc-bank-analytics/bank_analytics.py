"""Seven small operations and marketing models for a large Indian bank.

Run: pip install pandas numpy scipy, then python bank_analytics.py
"""
from pathlib import Path

import numpy as np
import pandas as pd
from scipy.optimize import least_squares, linprog
from scipy.stats import fisher_exact, norm


def bass():
    """Bass diffusion fitted to yearly UPI volume, FY17 to FY25 (billion)."""
    volume = np.array([0.02, 0.92, 5.35, 12.52, 22.3, 46.02, 83.71, 131.0, 185.0])
    before = np.r_[0, volume.cumsum()[:-1]]

    def predict(params, cumulative):
        p, q, m = params
        return (p + q * cumulative / m) * (m - cumulative)

    def fit(n):
        return least_squares(lambda t: predict(t, before[:n]) - volume[:n], [0.01, 0.5, 800],
                             bounds=([0, 0, 1], [1, 5, 1e6]), x_scale=[0.01, 1, 1000]).x

    p, q, m = params = fit(len(volume))
    total, path = volume.sum(), []
    for _ in range(3):
        path.append(predict(params, total))
        total += path[-1]
    print(f"UPI: p {p:.4f}, q {q:.2f}, lifetime total {m:.0f}bn, used so far {volume.sum() / m:.0%}")
    print("  Model's own FY26 to FY28 path:", ", ".join(f"{v:.0f}bn" for v in path))
    print(f"  Fitted to FY24, it predicts {predict(fit(8), before[8]):.0f}bn for FY25; actual {volume[8]:.0f}bn")


def capex():
    """Branches and ATMs that add the most value within budget and staff limits."""
    best = linprog([-0.6, -0.03], A_ub=[[1.5, 0.1], [10, 0.4]], b_ub=[400, 2400])
    print(f"Capital: {best.x[0]:.0f} branches, {best.x[1]:.0f} ATMs, value Rs {-best.fun:.0f} crore")


def atm_cash(mean=390_000, sd=80_000, idle=0.000178, shortage=0.02):
    """Newsvendor: daily cash load that balances idle cash against running out."""
    def cost(load):
        z = (load - mean) / sd
        short = sd * (norm.pdf(z) - z * norm.sf(z))
        return idle * (load - mean + short) + shortage * short

    best = mean + sd * norm.ppf(shortage / (shortage + idle))
    for load in (450_000, best):
        print(f"ATM cash: load Rs {load:,.0f}, runs out {norm.sf((load - mean) / sd):.1%} of days, "
              f"cost Rs {cost(load):.0f} a day")


def atm_queue(runs=2000, customers=300):
    """One ATM: arrivals uniform on 0 to 3 minutes, service normal (1.2, 0.3)."""
    rng = np.random.default_rng(1)
    gaps = rng.uniform(0, 3, (runs, customers))
    service = np.maximum(rng.normal(1.2, 0.3, (runs, customers)), 0)
    waits = np.zeros((runs, customers))
    for i in range(1, customers):
        waits[:, i] = np.maximum(waits[:, i - 1] + service[:, i - 1] - gaps[:, i], 0)
    means = waits.mean(axis=1)
    print(f"Queue: average wait {means.mean():.2f} min (90% of runs {np.quantile(means, 0.05):.2f} to "
          f"{np.quantile(means, 0.95):.2f}); one customer in 20 waits over {np.quantile(waits, 0.95):.1f} min")


def city_choice():
    """Analytic hierarchy process with two criteria and three cities."""
    def weights(matrix):
        matrix = np.array(matrix, float)
        return (matrix / matrix.sum(axis=0)).mean(axis=1)

    criteria = weights([[1, 3], [1 / 3, 1]])
    reach = weights([[1, 2, 4], [1 / 2, 1, 2], [1 / 4, 1 / 2, 1]])
    digital = weights([[1, 1 / 2, 1 / 3], [2, 1, 1 / 2], [3, 2, 1]])
    scores = criteria[0] * reach + criteria[1] * digital
    gap = digital[2] - digital[0]
    switch = gap / (gap + reach[0] - reach[2])
    print("City scores:", ", ".join(f"{c} {s:.3f}" for c, s in zip("ABC", scores)),
          f"(C overtakes A if reach weighs under {switch:.0%})")


def customers():
    """Association rules and naive Bayes on 149 bank customers."""
    data = pd.read_csv(Path(__file__).with_name("customers.csv"))
    yes = data["subscribed"].eq("yes")
    base = yes.mean()
    rules = {"No housing or personal loan": data["housing_loan"].eq("no") & data["personal_loan"].eq("no"),
             "Has a housing loan": data["housing_loan"].eq("yes"),
             "No personal loan": data["personal_loan"].eq("no")}
    print(f"Customers: base rate {base:.1%}")
    for name, group in rules.items():
        share = yes[group].mean()
        p = fisher_exact(pd.crosstab(group, yes))[1]
        print(f"  {name}: {share:.1%} subscribe, lift {share / base:.2f}, p {p:.3f}")

    profile = {"job": "management", "marital": "married", "housing_loan": "yes"}
    odds = {outcome: (yes == outcome).mean() * np.prod([data.loc[yes == outcome, k].eq(v).mean()
                                                       for k, v in profile.items()])
            for outcome in (True, False)}
    print(f"  Naive Bayes, married manager with a housing loan: {odds[True] / sum(odds.values()):.1%}")


for model in (bass, capex, atm_cash, atm_queue, city_choice, customers):
    model()
