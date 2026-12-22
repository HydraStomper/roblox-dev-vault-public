#!/usr/bin/env python3
"""Shear the Sheep pacing simulator. One average kid plays a whole run with the numbers below.

Owner, 2026-11-09: every sheep in a field must be sheared before its gate opens, the gate still costs coins but lets you through with what you
have if you are short, wool never grows back, and a whole run should take 2-3 hours. The last field holds only the Mega Ram.
Time for one sheep = walk to it + snips. When the basket is full: walk to the press and back, sell, buy.
eff is how much of the tool's top speed a kid really gets (they stop, look around, miss). find is extra seconds per sheep spent looking for it.
The numbers here are the ones in game/shared/Config.luau. Change both together.

Run:  python economy_sim.py
"""
import math

SHEEP = {  # tufts, hp per tuft
    'Lamb': (6, 1), 'Woolly': (12, 2), 'Puffball': (20, 3), 'CottonRam': (30, 5), 'BigFluff': (45, 12),
    'CloudSheep': (60, 20), 'HugeWoolly': (80, 30), 'YetiSheep': (100, 42), 'GoldenGiant': (120, 35),
}
CFG = dict(
    walk=24, eff=0.75, find=6,
    fields=[  # mix small to big, coins per wool, zone side, gate price out of it
        ([('Lamb', 20), ('Woolly', 35)], 1, 270, 150),
        ([('Woolly', 20), ('Puffball', 40)], 2, 285, 500),
        ([('Puffball', 15), ('CottonRam', 40)], 3, 295, 1300),
        ([('CottonRam', 12), ('BigFluff', 43)], 4, 315, 3000),
        ([('BigFluff', 12), ('CloudSheep', 43)], 6, 345, 5000),
        ([('CloudSheep', 10), ('HugeWoolly', 40)], 8, 360, 9000),
        ([('HugeWoolly', 10), ('YetiSheep', 40)], 11, 385, 18000),
    ],
    mega=(600, 90),  # tufts, hp per tuft
    tools=[('Rusty', 1, 5, 0, 0), ('Steel', 2, 6, 0, 10), ('Big', 4, 6, 1, 500), ('Electric', 8, 9, 0, 4000), ('Turbo', 20, 10, 2, 30000), ('Golden', 50, 12, 3, 100000)],
    carriers=[('Hands', 20, 0), ('Small Basket', 40, 20), ('Big Basket', 100, 600), ('Wool Sack', 200, 3500), ('Giant Sack', 400, 15000), ('Mega Bale', 800, 60000)],
    upgrades=dict(Sharpness=(8, 300, 0.25), SnipSpeed=(6, 750, 0.10), CutRadius=(5, 3500, 0.5), WalkSpeed=(6, 200, 0.08)),
    growth=2.1,
)


def friendly(n):
    step = 5 if n < 100 else 10 if n < 1000 else 50 if n < 10000 else 500
    return int(n / step + 0.5) * step


def run(cfg, verbose=True):
    t, coins, carry = 0.0, 0, 0
    tool, cr = 0, 0
    up = {k: 0 for k in cfg['upgrades']}
    log = []

    def note(what):
        log.append((t, what))

    def power():
        return cfg['tools'][tool][1] * (1 + up['Sharpness'] * cfg['upgrades']['Sharpness'][2] + 0.05)

    def rate():
        return cfg['tools'][tool][2] * (1 + up['SnipSpeed'] * cfg['upgrades']['SnipSpeed'][2]) * cfg['eff']

    def speed():
        return cfg['walk'] * (1 + up['WalkSpeed'] * cfg['upgrades']['WalkSpeed'][2])

    def cut():
        r = cfg['tools'][tool][3] + up['CutRadius'] * cfg['upgrades']['CutRadius'][2]
        return min(1 + 0.8 * r * r, 15) if r > 0 else 1

    def buy(keep):
        """A kid buys the next tool and basket first, then upgrades with what is left over the money kept for the gate."""
        nonlocal coins, tool, cr
        bought = True
        while bought:
            bought = False
            if tool + 1 < len(cfg['tools']):
                n, _, _, _, cost = cfg['tools'][tool + 1]
                if coins >= cost:
                    coins -= cost
                    tool += 1
                    bought = True
                    note('buy ' + n + ' %d' % cost)
                    continue
            if cr + 1 < len(cfg['carriers']):
                n, _, cost = cfg['carriers'][cr + 1]
                if coins >= cost:
                    coins -= cost
                    cr += 1
                    bought = True
                    note('buy ' + n + ' %d' % cost)
                    continue
            for k in ('Sharpness', 'WalkSpeed', 'SnipSpeed', 'CutRadius'):
                levels, base, _ = cfg['upgrades'][k]
                if up[k] < levels:
                    cost = friendly(base * cfg['growth'] ** up[k])
                    if coins - cost >= keep:
                        coins -= cost
                        up[k] += 1
                        bought = True
                        note('buy %s %d %d' % (k, up[k], cost))
                        break

    first = True
    for pi, (mix, value, side, gate) in enumerate(cfg['fields']):
        p = pi + 1
        n = sum(c for _, c in mix)
        gap = math.sqrt(side * side / n) * 0.8
        press = side * 0.5
        order = []
        for name, c in mix:
            order += [name] * c
        tp = t
        for name in order:
            tufts, hp = SHEEP[name]
            t += gap / speed() + 1.0 + cfg['find']
            hits = math.ceil(hp / max(power(), 0.01))
            left = tufts
            while left > 0:
                room = cfg['carriers'][cr][1] - carry
                if room <= 0:
                    t += 2 * press / speed() + 3.0
                    if first:
                        first = False
                        note('first sale')
                    coins += carry * value * 1.3      # a few mutated sheep in every load
                    carry = 0
                    buy(gate * 0.6)
                    continue
                take = min(left, room)
                t += take * hits / cut() / rate()
                carry += take
                left -= take
        # the field is sheared: sell what is carried, buy, open the gate (short of coins, it takes what you have)
        t += press / speed() + 2
        coins += carry * value * 1.3
        carry = 0
        buy(gate)
        paid = min(gate, coins)
        coins -= paid
        t += press / speed()
        income = sum(SHEEP[nm][0] * c for nm, c in mix) * value * 1.3
        note('field %d done in %.1f min, income %d, gate %d (paid %d), coins left %d' % (p, (t - tp) / 60, income, gate, paid, coins))
        buy(0)
    tufts, hp = cfg['mega']
    hits = math.ceil(hp / power())
    tm = tufts * hits / cut() / rate() * 1.6  # dodging, sneaking and waiting for it to be knocked out
    t += tm
    note('Mega Ram took %.1f min' % (tm / 60))
    if verbose:
        for a, b in log:
            if b.startswith('field') or b.startswith('Mega') or b.startswith('buy') and any(x in b for x in ('Steel', 'Big ', 'Electric', 'Turbo', 'Golden', 'Basket', 'Sack', 'Bale')):
                print('%7.1f min  %s' % (a / 60, b))
        print('total %.1f min (%.2f h). Top tool %s, carrier %s, upgrades %s' % (t / 60, t / 3600, cfg['tools'][tool][0], cfg['carriers'][cr][0], up))
    return t, log


if __name__ == '__main__':
    run(CFG)




