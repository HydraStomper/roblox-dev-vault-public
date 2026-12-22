#!/usr/bin/env python3
"""Taxi loop income simulator for the Alexandria sea-front slice (Phase 7 rules, TaxiConfig numbers).

Monte Carlo over many jobs on the real road: piece centres and directions dumped from Studio (BuildSeaFront,
45 pieces of 64 studs). Per job: drive from where the last drop-off was to the passenger (picked 250..1100 studs
away, like TaxiService.pickSpot), stop, board, ride to a drop-off place at least 600 studs away, stop, get paid.
Travel time = distance along the road / (average speed) + a U-turn when the passenger is behind you.
Average speed = SPEED_SHARE x the car's top speed (bends, braking, kids not flooring it).

Usage: python3 alexandria_taxi_sim.py [jobs]   Prints coins per minute and seconds per job for each car.
"""
import math, random, sys

# piece index -> (x, z) of its centre, from Studio 2026-11-13
PIECES = {1: (-1418.0, -2000.0), 2: (-1354.0, -2000.0), 3: (-1290.0, -2000.0), 4: (-1226.0, -2000.0), 5: (-1162.0, -2000.0),
    6: (-1098.0, -1998.3), 7: (-1034.3, -1993.3), 8: (-970.8, -1985.0), 9: (-907.9, -1973.3), 10: (-845.7, -1958.4),
    11: (-784.4, -1940.2), 12: (-724.1, -1918.8), 13: (-665.0, -1894.3), 14: (-605.8, -1869.9), 15: (-545.5, -1848.5),
    16: (-484.2, -1830.3), 17: (-422.0, -1815.4), 18: (-359.1, -1803.7), 19: (-295.6, -1795.4), 20: (-231.9, -1790.4),
    21: (-167.9, -1788.7), 22: (-104.0, -1790.4), 23: (-40.2, -1795.4), 24: (23.3, -1803.7), 25: (86.2, -1815.4),
    26: (148.4, -1830.3), 27: (209.7, -1848.5), 28: (270.0, -1869.9), 29: (329.1, -1894.3), 30: (388.2, -1918.8),
    31: (448.6, -1940.2), 32: (509.9, -1958.4), 33: (572.1, -1973.3), 34: (635.0, -1985.0), 35: (698.4, -1993.3),
    36: (762.2, -1998.3), 37: (826.2, -2000.0), 38: (890.2, -2000.0), 39: (954.2, -2000.0), 40: (1018.2, -2000.0),
    41: (1082.2, -2000.0), 42: (1146.2, -2000.0), 43: (1210.2, -2000.0), 44: (1274.2, -2000.0), 45: (1338.2, -2000.0)}
PLACES = {"The Fort": 3, "Bus Stop": 12, "Sea View": 16, "Raml Station": 21.5, "Sunny Mango": 27, "Palm Walk": 31,
    "Pharaoh Pizza": 36, "Corniche Cars": 41.5}
FARE_BASE, FARE_PER_STUD = 20, 0.06
FUEL_COST_PER_STUD = 20 / 9000
STOP_S, BOARD_S, NEXT_S, UTURN_S = 2.5, 1.5, 1.5, 6.0
SPEED_SHARE = 0.6
CARS = {"ClassicSaloon": 110, "CityHatch": 100, "FamilyWagon": 105, "ModernSaloon": 125, "Desert4x4": 100,
    "Pickup": 105, "Minibus": 90, "SportCoupe": 150, "DuneBuggy": 115, "PatrolCar": 140, "Supercar": 190}

def pos(i):
    lo, hi = int(math.floor(i)), int(math.ceil(i))
    if lo == hi or hi not in PIECES: return PIECES[min(max(lo, 1), 45)]
    t = i - lo
    a, b = PIECES[lo], PIECES[hi]
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)

def straight(i, j):
    a, b = pos(i), pos(j)
    return math.hypot(a[0] - b[0], a[1] - b[1])

def road(i, j):  # distance along the road, 64 studs a piece
    return abs(i - j) * 64

def simulate(top, jobs=20000, seed=1):
    rnd = random.Random(seed)
    v = top * SPEED_SHARE
    at, heading = 10.0, 1  # piece position, +1 = driving toward higher pieces
    t = coins = 0.0
    fares, times = [], []
    for _ in range(jobs):
        cands = [k + rnd.uniform(-0.4, 0.4) for k in range(4, 44)]
        good = [c for c in cands if 250 < straight(at, c) < 1100] or cands
        p = rnd.choice(good)
        dt = 0.0
        if (p - at) * heading < 0: dt += UTURN_S
        heading = 1 if p > at else -1
        dt += road(at, p) / v + STOP_S + BOARD_S
        far = [q for q in PLACES.values() if straight(p, q) >= 600]
        if not far: far = [max(PLACES.values(), key=lambda q: straight(p, q))]
        d = rnd.choice(far)
        if (d - p) * heading < 0: dt += UTURN_S
        heading = 1 if d > p else -1
        dt += road(p, d) / v + STOP_S + NEXT_S
        fare = round(FARE_BASE + straight(p, d) * FARE_PER_STUD)
        fuel = (road(at, p) + road(p, d)) * FUEL_COST_PER_STUD
        coins += fare - fuel
        t += dt
        fares.append(fare); times.append(dt)
        at = d
    return coins / t * 60, sum(times) / len(times), sum(fares) / len(fares), min(fares), max(fares)

if __name__ == "__main__":
    jobs = int(sys.argv[1]) if len(sys.argv) > 1 else 20000
    print(f"{'car':>14} {'top':>4} {'coins/min':>9} {'s/job':>6} {'avg fare':>8} {'min':>4} {'max':>4}")
    for name, top in CARS.items():
        cpm, spj, avg, lo, hi = simulate(top, jobs)
        print(f"{name:>14} {top:>4} {cpm:>9.0f} {spj:>6.1f} {avg:>8.0f} {lo:>4} {hi:>4}")
