#!/usr/bin/env python3
"""Economy simulator: how long does the player wait between upgrades?

Model: one upgrade line. Level n costs   cost(n)   = base_cost * cost_growth ** n
                          and gives      income(n) = base_income * income_growth ** n   (per second)
The player buys the next level as soon as they can afford it (idle-optimal play).
Prints the wait for each level, total time, and flags waits outside the target band.

Usage: python3 economy_sim.py [levels] [base_cost] [cost_growth] [base_income] [income_growth]
Defaults give a fast-early, gentle-later curve for kids' sessions.
"""
import sys

def simulate(levels=30, base_cost=10.0, cost_growth=1.18, base_income=1.0, income_growth=1.12):
    rows, t, coins = [], 0.0, 0.0
    for n in range(levels):
        cost = base_cost * cost_growth ** n
        income = base_income * income_growth ** n
        wait = max(0.0, (cost - coins) / income)
        t += wait
        coins = 0.0  # spend everything for the simple model
        rows.append((n + 1, cost, income, wait, t))
    return rows

def band(n, levels):
    """Target wait band (seconds) that grows smoothly: ~5-20s early, up to ~3 min late."""
    f = n / max(1, levels - 1)
    return (4 + 10 * f, 20 + 160 * f)

if __name__ == "__main__":
    a = sys.argv[1:]
    levels = int(a[0]) if len(a) > 0 else 30
    kw = dict(levels=levels,
              base_cost=float(a[1]) if len(a) > 1 else 10.0,
              cost_growth=float(a[2]) if len(a) > 2 else 1.18,
              base_income=float(a[3]) if len(a) > 3 else 1.0,
              income_growth=float(a[4]) if len(a) > 4 else 1.12)
    rows = simulate(**kw)
    print(f"{'lvl':>3} {'cost':>10} {'income/s':>9} {'wait s':>8} {'total min':>9}  flag")
    bad = 0
    for i, (n, cost, inc, wait, t) in enumerate(rows):
        lo, hi = band(i, levels)
        flag = "TOO FAST" if wait < lo else ("TOO SLOW" if wait > hi else "")
        if flag: bad += 1
        print(f"{n:>3} {cost:>10.0f} {inc:>9.2f} {wait:>8.1f} {t/60:>9.1f}  {flag}")
    print(f"\nfirst upgrade after {rows[0][3]:.0f}s; level {levels} after {rows[-1][4]/60:.1f} min; {bad} level(s) outside the target band")
