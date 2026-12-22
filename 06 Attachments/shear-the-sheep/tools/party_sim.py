#!/usr/bin/env python3
"""Shear the Sheep: how long one whole run takes for a party of 1, 2, 3 or 4 (owner, Update 4).

Built on economy_sim.py's player model (same walk, snip and buying rules), with what that one leaves out:
  - the sheep of a field are shared: every player takes the next sheep, so a field empties faster with more players;
  - coins are each player's own; whoever first has the gate price pays, and the field opens for everybody (RunManager.OpenGate);
  - an empty newest field regrows after Config.RegrowWait seconds instead of handing out the missing coins;
  - the one lift (4,000 coins) is bought on reaching Field 6, where the tops of the sheep go out of reach;
  - Field 8 ends when the party has sheared the Mega Ram bald (600 tufts, 40 hp each), all cutting at once;
  - the opening cutscene (about 40 s) and the ending (about 13 s) are counted.
Numbers are Config.luau's as of Update 4. eff is how much of a tool's top speed a kid really gets, as in economy_sim.py.

Run:  python party_sim.py
"""
import heapq, math, random

SHEEP = {  # tufts, hp per tuft
    'Lamb': (6, 1), 'Woolly': (12, 2), 'Puffball': (20, 3), 'CottonRam': (30, 5), 'BigFluff': (45, 8),
    'CloudSheep': (60, 12), 'HugeWoolly': (80, 18), 'YetiSheep': (100, 25), 'GoldenGiant': (120, 35),
}
FIELDS = [  # mix, coins per wool, zone side, gate price out of it
    ([('Lamb', 15), ('Woolly', 15)], 1, 270, 60),
    ([('Woolly', 8), ('Puffball', 22)], 2, 285, 250),
    ([('Puffball', 9), ('CottonRam', 26)], 3, 295, 800),
    ([('CottonRam', 9), ('BigFluff', 26)], 5, 315, 2500),
    ([('BigFluff', 10), ('CloudSheep', 30)], 8, 345, 7000),
    ([('CloudSheep', 10), ('HugeWoolly', 30)], 12, 360, 18000),
    ([('HugeWoolly', 11), ('YetiSheep', 34)], 18, 385, 45000),
    ([('YetiSheep', 11), ('GoldenGiant', 34)], 25, 430, 0),
]
TOOLS = [('Rusty', 1, 5, 0, 0), ('Steel', 2, 6, 0, 10), ('Big', 4, 6, 1, 150), ('Electric', 8, 9, 0, 1500), ('Turbo', 20, 10, 2, 15000), ('Golden', 50, 12, 3, 70000)]
CARRIERS = [('Hands', 20, 0), ('Small Basket', 40, 20), ('Big Basket', 100, 200), ('Wool Sack', 200, 1200), ('Giant Sack', 400, 6000), ('Mega Bale', 800, 25000)]
UPGRADES = dict(Sharpness=(8, 40, 0.25), SnipSpeed=(6, 100, 0.10), CutRadius=(5, 500, 0.5), WalkSpeed=(6, 30, 0.08))
GROWTH = 2.1
WALK = 24
EFF = 0.75
REGROW = 8
LIFT_COST, LIFT_FIELD = 4000, 6
MEGA_TUFTS, MEGA_HP = 600, 40
OPENING, ENDING = 40, 13
MUTATION_BONUS = 1.3  # a few mutated sheep in every load (economy_sim.py)


def friendly(n):
    step = 5 if n < 100 else 10 if n < 1000 else 50 if n < 10000 else 500
    return int(n / step + 0.5) * step


class Player:
    def __init__(self, i):
        self.i = i
        self.coins = 0
        self.carry = 0
        self.tool = 0
        self.cr = 0
        self.up = {k: 0 for k in UPGRADES}
        self.lift = False
        self.sheep = None  # [tufts left, hp] of the sheep being sheared
        self.sell_now = False  # the field is empty: sell what you carry while it grows back

    def power(self):
        return TOOLS[self.tool][1] * (1 + self.up['Sharpness'] * UPGRADES['Sharpness'][2] + 0.05)

    def rate(self):
        return TOOLS[self.tool][2] * (1 + self.up['SnipSpeed'] * UPGRADES['SnipSpeed'][2]) * EFF

    def speed(self):
        return WALK * (1 + self.up['WalkSpeed'] * UPGRADES['WalkSpeed'][2])

    def cut(self):
        r = TOOLS[self.tool][3] + self.up['CutRadius'] * UPGRADES['CutRadius'][2]
        return min(1 + 0.8 * r * r, 15) if r > 0 else 1

    def cap(self):
        return CARRIERS[self.cr][1]

    def buy(self, field, gate):
        """Next tool and basket first, the lift once it is needed, then upgrades with what is left over half the gate's price."""
        bought = True
        while bought:
            bought = False
            if field >= LIFT_FIELD and not self.lift and self.coins >= LIFT_COST:
                self.coins -= LIFT_COST
                self.lift = True
                bought = True
                continue
            if self.tool + 1 < len(TOOLS) and self.coins >= TOOLS[self.tool + 1][4]:
                self.coins -= TOOLS[self.tool + 1][4]
                self.tool += 1
                bought = True
                continue
            if self.cr + 1 < len(CARRIERS) and self.coins >= CARRIERS[self.cr + 1][2]:
                self.coins -= CARRIERS[self.cr + 1][2]
                self.cr += 1
                bought = True
                continue
            for k in ('Sharpness', 'WalkSpeed', 'SnipSpeed', 'CutRadius'):
                levels, base, _ = UPGRADES[k]
                if self.up[k] < levels:
                    cost = friendly(base * GROWTH ** self.up[k])
                    if self.coins - cost >= gate * 0.5:
                        self.coins -= cost
                        self.up[k] += 1
                        bought = True
                        break


def run(n, seed):
    rng = random.Random(seed)
    players = [Player(i) for i in range(n)]
    field = 0
    pool = []

    def fill(p):
        mix = FIELDS[p][0]
        out = []
        for name, c in mix:
            out += [list(SHEEP[name]) for _ in range(c)]
        rng.shuffle(out)
        return out

    pool = fill(0)
    regrow_at = None
    mega = MEGA_TUFTS * 1.0
    q = [(OPENING + rng.random(), i) for i in range(n)]
    heapq.heapify(q)
    gates = []
    while q:
        t, i = heapq.heappop(q)
        pl = players[i]
        mix, value, side, gate = FIELDS[field]
        press = side * 0.5
        # Field 8: everyone goes for the Mega Ram
        if field == 7:
            if not pl.lift and pl.coins >= LIFT_COST:
                pl.coins -= LIFT_COST
                pl.lift = True
            hits = math.ceil(MEGA_HP / pl.power())
            per_second = pl.cut() * pl.rate() / hits * (1 if pl.lift else 0.6)  # without a lift only the low half is in reach for long
            mega -= per_second * 2
            if mega <= 0:
                return t + 2 + ENDING, gates
            heapq.heappush(q, (t + 2, i))
            continue
        # full: walk to the press, sell, shop, maybe open the gate
        if pl.carry >= pl.cap() or (pl.sell_now and pl.carry > 0):
            pl.sell_now = False
            t += 2 * press / pl.speed() * rng.uniform(0.8, 1.2) + 3
            pl.coins += pl.carry * value * MUTATION_BONUS
            pl.carry = 0
            pl.buy(field + 1, gate)
            if gate and pl.coins >= gate:
                pl.coins -= gate
                gates.append(t)
                field += 1
                pool = fill(field)
                regrow_at = None
                for other in players:
                    other.sheep = None
                # everyone heads into the new field; their wool still sells there
                walk_in = FIELDS[field][2] * 0.5
                q = [(max(tt, t) + walk_in / players[j].speed(), j) for tt, j in q]
                heapq.heapify(q)
                heapq.heappush(q, (t + walk_in / pl.speed(), i))
                continue
            heapq.heappush(q, (t, i))
            continue
        # the next sheep
        if pl.sheep is None:
            if not pool:
                if regrow_at is None:
                    regrow_at = t + REGROW
                if t < regrow_at:
                    # sell what you carry while the wool grows back, if it is worth the walk
                    if pl.carry > 0:
                        pl.sell_now = True
                        heapq.heappush(q, (t, i))
                    else:
                        heapq.heappush(q, (regrow_at, i))
                    continue
                pool = fill(field)
                regrow_at = None
            pl.sheep = pool.pop()
            gap = math.sqrt(side * side / max(len(pool) + 1, 1)) * 0.8
            t += gap / pl.speed() + 1.0
        tufts, hp = pl.sheep
        hits = math.ceil(hp / max(pl.power(), 0.01))
        take = min(tufts, pl.cap() - pl.carry)
        t += take * hits / pl.cut() / pl.rate()
        pl.carry += take
        pl.sheep[0] -= take
        if pl.sheep[0] <= 0:
            pl.sheep = None
        heapq.heappush(q, (t, i))
    return None, gates


if __name__ == '__main__':
    print('Average over 200 runs each (opening and ending cutscenes included):')
    for n in (1, 2, 3, 4):
        totals, firsts = [], []
        for s in range(200):
            total, gates = run(n, s * 7 + n)
            totals.append(total)
            firsts.append(gates[0])
        totals.sort()
        avg = sum(totals) / len(totals)
        print('  %d player%s: %.1f min (fastest %.1f, slowest %.1f), Field 2 opens at %.1f min' % (
            n, '' if n == 1 else 's', avg / 60, totals[0] / 60, totals[-1] / 60, sum(firsts) / len(firsts) / 60))
