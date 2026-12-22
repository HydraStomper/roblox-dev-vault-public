#!/usr/bin/env python3
"""Racing-vs-bots income simulator (placeholder prizes, Phase 11). Compare with the taxi's ~118 coins/min.

Race = 3 laps x LAP_S (the player's own lap time; an expert is near 22-26 s), plus OVERHEAD_S (pick difficulty, 3-2-1 lamps, podium, Race again).
Player skill = fraction of the Supercar top speed the player averages around the circuit. Bots run at 78/92/100 %
of that top speed with a small random spread; placement = rank of the player among 4 runners (3 bots).
First win per difficulty per UTC day pays +50 % (once a day, so it is amortised over DAY_RACES races played).
Usage: python3 alexandria_race_sim.py
"""
import random

PRIZES = {"EASY": (40, 25, 15, 10), "MEDIUM": (90, 55, 30, 10), "HARD": (160, 100, 55, 10)}  # MEDIUM/HARD raised after the first run (was 70/45/25 and 120/75/40)
BOT_SPEED = {"EASY": 0.78, "MEDIUM": 0.92, "HARD": 1.24}
LAP_S, OVERHEAD_S, DAY_RACES = 26.0, 20.0, 15  # a 100 % bot laps in about 26 s (5100 studs at 190 studs/s with U-turn slowdowns)
SKILLS = {"casual kid (80%)": 0.80, "good (90%)": 0.90, "expert (98%)": 0.98, "hotshot (110%)": 1.10}
TAXI_CPM = 118

def race(diff: str, skill: float, rnd: random.Random) -> int:
    me = skill * rnd.uniform(0.96, 1.02)
    bots = [BOT_SPEED[diff] * rnd.uniform(0.97, 1.03) for _ in range(3)]
    return 1 + sum(b > me for b in bots)

def run(diff: str, skill: float, n: int = 20000):
    rnd = random.Random(7)
    coins, wins = 0.0, 0
    for _ in range(n):
        p = race(diff, skill, rnd)
        coins += PRIZES[diff][p - 1]
        wins += p == 1
    bonus = PRIZES[diff][0] * 0.5 / DAY_RACES  # first-win bonus, once a day
    coins = coins / n + (bonus if wins else 0)
    secs = 3 * LAP_S + OVERHEAD_S
    return coins, wins / n, coins / secs * 60

if __name__ == "__main__":
    print(f"{'level':>7} {'skill':>17} {'win%':>5} {'coins/race':>10} {'coins/min':>9} {'vs taxi':>8}")
    for d in PRIZES:
        for name, s in SKILLS.items():
            c, w, cpm = run(d, s)
            print(f"{d:>7} {name:>17} {w*100:>4.0f}% {c:>10.1f} {cpm:>9.0f} {cpm/TAXI_CPM*100:>7.0f}%")
