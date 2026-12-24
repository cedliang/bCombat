"""What became of renewed formation orders: the lines the renewal itself writes at debug level 80.

    python3 -I funnel.py RUN_DIR [RUN_DIR ...] [--json OUT] [--lanes 2,3]

Reads the worker logs of `tools/run_tests.py ab` runs of bench_teamfight and bench_stride and writes nothing else.

Steps, for every follower the maintenance pass asks about while his squad is under Arma's alarm:
  asked     one line a pass (every 3 s), with the first condition that refused him, or "held"
  held      every condition held. The order is then given ("ordered"), or withheld because he walks ("walking") or because
            the setting is off ("off"). All three are watched alike, so the shipped side shows the same men without an order
  after     15 s of what he did: his speed every quarter second for 3 s, metres after 5 s, whether he reached the place

A man counts as walking above 0.3 m/s at the moment itself. Of walking men: "halted" is any sample below 0.3 m/s within
1.5 s, the town study's measure. Of all: "gained" is 2 m or more nearer to the place he was making for after 5 s, "moved"
2 m or more from where he was, "reached" within 3 m of that place in 15 s. Men who died before 5 s have no gain.

The mission is the unit. Every share is taken inside a mission first and then averaged over missions with its standard
error. Shares of base and head are never pooled over soldiers. In bench_teamfight attackers and defenders are kept apart.
"""
import argparse
import collections
import json
import re
import statistics
from pathlib import Path

ASKED = re.compile(r'renewal asked (.+?): ([^"]+?)"*\s*$')
AFTER = re.compile(r'renewal after (id=.*?)"*\s*$')
TICK = re.compile(r'\[BTF_TICK\] \[(\d+)')


def missions_of(run):
    for i, mapping in enumerate(json.loads((run / 'plan.json').read_text()), 1):
        for key, reps in mapping.items():
            yield i, key.split('/', 1)[1], reps


def read(log, scenario):
    """[(second or None, side, fields)] for asked and watched. The second is that of the last replay frame before the line."""
    now, asked, after = None, [], []
    attack = {'w': 'B', 'e': 'O'}.get(scenario[-1]) if '24v24' in scenario else None

    def side(name):
        return 'all' if attack is None else 'attackers' if name.startswith(attack) else 'defenders'

    for line in log.read_text(errors='replace').splitlines():
        if m := TICK.search(line):
            now = int(m[1])
        elif m := ASKED.search(line):
            asked.append((now, side(m[1]), m[2]))
        elif m := AFTER.search(line):
            f = dict(item.partition('=')[::2] for item in m[1].split())
            f['speeds'] = json.loads(f['speeds'])
            after.append((now, side(f['who']), f))
    return asked, after


def share(xs):
    xs = list(xs)
    return sum(xs) / len(xs) if xs else None


def measures(asked, after, side):
    out = {}
    mine = [r for _, s, r in asked if s == side]
    out['asked'] = len(mine)
    out['held'] = sum(r == 'held' for r in mine)
    out['held, share of asked'] = out['held'] / len(mine) if mine else None
    for why, n in collections.Counter(r for r in mine if r != 'held').items():
        out[f'refused: {why}'] = n
    rows = [f for _, s, f in after if s == side]
    for order in ('ordered', 'walking', 'off'):
        some = [f for f in rows if f['order'] == order]
        out[f'{order}'] = len(some)
        for gait, pick in (('standing', lambda v: v <= 3), ('walking', lambda v: v > 3)):
            men = [f for f in some if pick(f['speeds'][0])]
            k = f'{order}, was {gait}'
            out[k] = len(men)
            done = [f for f in men if f['closer']]
            out[f'{k}: gained 2 m in 5 s'] = share(float(f['closer']) >= 2 for f in done)
            out[f'{k}: moved 2 m in 5 s'] = share(float(f['moved']) >= 2 for f in done)
            out[f'{k}: metres nearer in 5 s'] = share(float(f['closer']) for f in done)
            out[f'{k}: reached his place in 15 s'] = share(float(f['reached']) >= 0 for f in men)
            out[f'{k}: speed at the moment, m/s'] = share(f['speeds'][0] / 10 for f in men)
            for a, b, label in ((1, 5, '0-1 s'), (5, 9, '1-2 s'), (9, 13, '2-3 s')):
                out[f'{k}: speed {label}, m/s'] = share(v / 10 for f in men for v in f['speeds'][a:b])
            if gait == 'walking':
                out[f'{k}: halted within 1.5 s'] = share(min(f['speeds'][1:7] or [99]) < 3 for f in men)
                out[f'{k}: still halted at 3 s'] = share(f['speeds'][-1] < 3 for f in men if len(f['speeds']) >= 12)
    return out


def table(per, label):
    """per: {build: [measures of each mission]}"""
    keys = list(dict.fromkeys(k for b in per.values() for m in b for k in m))
    print(f'  -- {label}: mean of missions ± standard error (missions that have the value)')
    for k in keys:
        cells = []
        for b in ('base', 'head'):
            counts = ':' not in k and 'share' not in k or k.startswith('refused')
            v = [m.get(k, 0 if counts else None) for m in per[b]]
            v = [x for x in v if x is not None]
            if not v:
                cells.append('-')
                continue
            se = statistics.stdev(v) / len(v) ** 0.5 if len(v) > 1 else float('nan')
            cells.append(f'{statistics.mean(v):8.2f} ± {se:.2f} ({len(v)})')
        if any(c != '-' for c in cells) and not all(c.strip().startswith('0.00 ± 0.00') or c == '-' for c in cells):
            print(f'     {k:48s} {cells[0]:>24s} {cells[1]:>24s}')


def compared(per, least=3):
    """The two measures the criteria use, pair by pair: men whose order was given against men in the same state on the other
    side, whose order was not. Only pairs with at least `least` such men on each side."""
    for name, gait in (('gained 2 m in 5 s', 'standing'), ('halted within 1.5 s', 'walking')):
        d, both = [], []
        for b, h in zip(per['base'], per['head']):
            sides = []
            for m in (b, h):
                order = max(('ordered', 'off'), key=lambda o: m[f'{o}, was {gait}'])
                n = m[f'{order}, was {gait}']
                sides.append(m[f'{order}, was {gait}: {name}'] if n >= least else None)
            if None not in sides:
                d.append(sides[1] - sides[0])
                both.append(sides)
        line = f'     PAIRS {gait:8s} {name:20s} '
        if len(d) < 2:
            print(f'{line}{len(d)} of {len(per["base"])} pairs have {least} such men on both sides')
            continue
        se = statistics.stdev(d) / len(d) ** 0.5
        print(f'{line}{statistics.mean(b for b, _ in both):.2f} -> {statistics.mean(h for _, h in both):.2f}  {statistics.mean(d):+.2f} '
              f'SE {se:.2f}  lower/equal/higher {sum(x < 0 for x in d)}/{sum(x == 0 for x in d)}/{sum(x > 0 for x in d)}  '
              f'({len(d)} of {len(per["base"])} pairs)')
    for b in ('base', 'head'):
        print(f'     {b}: orders a mission {sorted(m["ordered"] for m in per[b])}, conditions held {sorted(m["held"] for m in per[b])}')


def together(everything, least=3):
    """All the named runs at once, mission by mission and not paired: every mission with at least `least` such men gives one
    value. For states too rare to be found on both sides of enough pairs. Name only runs of one arm."""
    print(f'===== all of these runs, attackers, missions with {least} such men or more, not paired')
    names = ('gained 2 m in 5 s', 'metres nearer in 5 s', 'reached his place in 15 s', 'speed 0-1 s, m/s', 'speed 1-2 s, m/s', 'speed 2-3 s, m/s',
             'halted within 1.5 s', 'still halted at 3 s')
    for gait in ('standing', 'walking'):
        for name in names:
            cells = []
            for b in ('base', 'head'):
                v = []
                for m in everything[b]:
                    order = max(('ordered', 'off'), key=lambda o: m[f'{o}, was {gait}'])
                    x = m.get(f'{order}, was {gait}: {name}')
                    if m[f'{order}, was {gait}'] >= least and x is not None:
                        v.append(x)
                cells.append(v)
            if min(map(len, cells)) < 2:
                continue
            (a, h), se = cells, [statistics.stdev(v) / len(v) ** 0.5 for v in cells]
            d = statistics.mean(h) - statistics.mean(a)
            print(f'  {gait:8s} {name:26s} {statistics.mean(a):6.2f} ± {se[0]:.2f} ({len(a)})  -> {statistics.mean(h):6.2f} ± {se[1]:.2f} ({len(h)})  '
                  f'{d:+.2f} ± {(se[0] ** 2 + se[1] ** 2) ** 0.5:.2f}')


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('runs', nargs='+', type=Path)
    ap.add_argument('--json', type=Path)
    args = ap.parse_args()
    out, everything = {}, {'base': [], 'head': []}
    for run in args.runs:
        print(f'===== {run.name}')
        groups = collections.defaultdict(lambda: {'base': [], 'head': []})
        for i, scenario, rep in missions_of(run):
            for b in ('base', 'head'):
                asked, after = read(run / f'{b}-s{i}.log', scenario)
                fam = scenario[:-2] if '24v24' in scenario else scenario
                for side in (('attackers', 'defenders') if '24v24' in scenario else ('all',)):
                    groups[fam, side][b].append(measures(asked, after, side))
        for (fam, side), per in groups.items():
            table(per, f'{fam}, {side}')
            if side != 'defenders':
                compared(per)
                for b in everything:
                    everything[b] += per[b]
            out.setdefault(run.name, {})[f'{fam}/{side}'] = per
    together(everything)
    if args.json:
        args.json.write_text(json.dumps(out, indent=1) + '\n')


if __name__ == '__main__':
    main()
