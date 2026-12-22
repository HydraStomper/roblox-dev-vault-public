---
type: note
tags: [design, economy, balance]
status: active
---

# Economy and Balancing

Numbers decide whether a loop feels rewarding or boring. Set them with the simulator before building content.

## Model for one upgrade line
- `cost(n) = baseCost * costGrowth^n`
- `income(n) = baseIncome * incomeGrowth^n` (per second)
- Wait for next upgrade = `cost(n) / income(n)` seconds (idle-optimal player).
- If `costGrowth > incomeGrowth` the waits grow smoothly. If it is much larger, waits explode (walls).

## Start values (tune with the sim)
| Setting | Start value | Why |
|---|---|---|
| First upgrade wait | 10 to 30 s | Fast first win |
| costGrowth | 1.15 to 1.25 | Gentle rising waits |
| incomeGrowth | 1.08 to 1.15 | Slightly below costGrowth |
| Wait band early | ~4 to 15 s | Constant small wins |
| Wait band late | up to ~3 min | Longer goals, bigger payoffs |
| New unlock cadence early | every 1 to 2 min | Fresh content for short attention |

The simulator flags levels outside a target band that grows from about 5 to 20 s early to 15 to 180 s late. Defaults (cost growth 1.18, income growth 1.12, 20 levels) pass with first upgrade at 10 s and level 20 at 5.7 min. A bad curve (cost 1.5, income 1.05) is flagged: 14 of 20 levels too slow.

## Multiple lines and currencies
- Give each currency a clear job and a clear sink.
- Secondary currencies (gems, tickets) come from fun events (quests, chests, milestones), not from a slow grind.
- Keep exchange rates simple (round numbers, whole multiples).
- Use multipliers sparingly and show them clearly ("x2"), never stack many hidden multipliers.

## Rewards from activity
- Reward = a fraction of what the next goal costs. Aim that 3 to 10 actions fill the next goal early on.
- Use random bonus moments (rare drop, lucky crit) as celebrations, not as the only way to progress.
- Randomness must have visible, fair odds and a pity or floor so kids are not left empty ([[Monetization]]).

## Number display
Use short formats: 1.2K, 3.4M, with a count-up animation ([[UI Animation Standards]]). Cap huge-number growth: design for the late game to reach billions at most unless the owner wants more, and use `math.floor`/safe integer ranges (doubles are exact to 2^53).

## Balance process
1. Define lines and growth rates in a table (a Config module, [[Script Architecture]]).
2. Run `economy_sim.py` and read the wait column.
3. Fix flagged levels by changing growth or base costs.
4. Playtest 10 minutes in Studio with the real numbers and watch the pacing.
5. After launch, adjust from analytics ([[Publishing and Analytics]]).

## Simulator (tested)
Source `06 Attachments/scripts/design/economy_sim.py`. Run `python3 economy_sim.py 20 10 1.18 1 1.12` (levels, base cost, cost growth, base income, income growth).
```python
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
```

Related: [[Core Loop and Progression]], [[Game Design]], [[Monetization]]
