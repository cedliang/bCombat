"""The contact lanes of bench_stride, per block: ground north before the turn and east after it, standing, shots, orders.

    python3 -I lanes.py RUN_DIR [RUN_DIR ...]

Reads the worker logs of `tools/run_tests.py ab -k bench_stride` runs and writes nothing. A block is one repeat: one mission
of each build with the same six lanes. Lanes are averaged inside a mission first. Standing is a man who came less than
0.15 m in half a second, from 24 s, when the enemy goes, to the turn at 47 s.
"""
import collections
import json
import math
import re
import statistics
import sys
from pathlib import Path

GROUPS = {'quiet (0, 1)': (0, 1), 'contact, bare (2, 3)': (2, 3), '  bare, YELLOW (2)': (2,), '  bare, RED (3)': (3,),
          'contact, walls (4, 5)': (4, 5)}
KEYS = ('meanNorth', 'meanEast', 'restartGain', 'shots', 'renewals', 'fourMoving', 'standing')
ROW = re.compile(r'\[BCOMBAT_BENCH\] (.*?)"*$')
STRIDE = re.compile(r'\[STRIDE\] (\[.*\])')


def mission(log):
    rows, trace = {}, collections.defaultdict(list)
    for line in log.read_text(errors='replace').splitlines():
        if m := ROW.search(line):
            f = dict(p.split('=', 1) for p in m[1].split() if '=' in p)
            if 'meanNorth' in f:
                rows[int(f['trial'])] = f
        elif m := STRIDE.search(line):
            lane, t, men = json.loads(m[1].replace('""', '"'))
            trace[lane].append((t / 100, men))
    out = {}
    for lane, f in rows.items():
        still = n = 0
        for (t0, a), (t1, b) in zip(trace[lane], trace[lane][1:]):
            if t0 < 24 or t1 > 47:
                continue
            for p, q in zip(a, b):
                n += t1 - t0
                still += (t1 - t0) * (math.dist(p[:2], q[:2]) / 10 / (t1 - t0) < 0.3)
        out[lane] = {**{k: float(f[k]) for k in KEYS if k in f}, 'standing': still / n if n else math.nan}
    return out


def main():
    for run in map(Path, sys.argv[1:]):
        blocks = [[mission(run / f'{b}-s{i}.log') for b in ('base', 'head')] for i in range(1, len(json.loads((run / 'plan.json').read_text())) + 1)]
        print(f'===== {run.name}: {len(blocks)} blocks')
        for name, lanes in GROUPS.items():
            for k in KEYS:
                pairs = [tuple(statistics.mean(m[x][k] for x in lanes) for m in block) for block in blocks if all(x in m for m in block for x in lanes)]
                d = [h - b for b, h in pairs]
                se = statistics.stdev(d) / len(d) ** 0.5
                print(f'  {name:24s} {k:12s} {statistics.mean(b for b, _ in pairs):8.2f} -> {statistics.mean(h for _, h in pairs):8.2f}  '
                      f'{statistics.mean(d):+7.2f} SE {se:5.2f}  {sum(x < 0 for x in d)}/{sum(x == 0 for x in d)}/{sum(x > 0 for x in d)}')


if __name__ == '__main__':
    main()
