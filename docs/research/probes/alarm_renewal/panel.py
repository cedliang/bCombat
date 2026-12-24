"""The fight itself, per mission pair: the measures the criteria of docs/plans/alarm_renewal.md name.

    python3 -I panel.py RUN_DIR [RUN_DIR ...] [--json OUT]

Reads the worker logs and rows.csv of `tools/run_tests.py ab -k bench_teamfight` runs and writes nothing but the optional
JSON. Each run and scenario is a panel and is reported alone. Name several runs of one comparison and the pair differences
are also taken together at the end. Never name runs of different comparisons in one call.

For each measure: mean of base and of head, mean pair difference, its standard error (SE), the mean in SEs, and pairs
lower/equal/higher on head. A star marks 3 SE or more with at least nine pairs in ten on one side.

Measures. Attackers unless the name says otherwise.
  sustained stops          the analyzer's aSustStp, over the whole fight
  ... after 90 s           who_stands.py, from the replay frames. Reads higher than the first
  ... while fighting       while_fighting.py, 20 to 60 s and only while a defender lives
  standing after 90 s      living attackers below 0.3 m/s, any reason
  damage                   summed over the 24 men of a side at the end, 1 is a dead man
  leader ahead             metres of the real leader ahead of the mean of his living followers along the attack, after 20 s,
                           mean of the squads. Also after 90 s
  health                   the harness's own frame rate and simulated over real time
"""
import argparse
import collections
import csv
import json
import statistics
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'larger_fights_baseline'))
import recount as rc  # noqa: E402
import while_fighting  # noqa: E402
import who_stands  # noqa: E402

ROWS = {'aSustStp': 'sustained stops', 'aFwdM': 'ground gained, m', 'aAlive': 'attackers alive at the end',
        'dAlive': 'defenders alive at the end', 'aObjArr': 'attackers who got to the objective', 'expIdle': 'exposed and idle'}


def ahead(ticks, leads, since):
    out = []
    for t, frame in ticks.items():
        if t < since:
            continue
        for squad, uid in leads[t].items():
            men = [u for u in frame.values() if u[0] // 8 == squad and u[0] < 24 and u[0] != uid and u[11]]
            if men:
                out.append(frame[uid][2] - statistics.mean(u[2] for u in men))
    return statistics.mean(out) if out else None


def values(log, row):
    v = {label: float(row[k]) if row.get(k) not in (None, '') else None for k, label in ROWS.items()}
    c = who_stands.mission(log, 20, 90)['c']
    v['... after 90 s'] = who_stands.part(c, 'late', 'sustained')
    v['... 20 to 60 s, while fighting'] = while_fighting.share(while_fighting.mission(log)['c'], (20, 60))
    ticks = rc.load(log)
    late = [u[4] < 0.3 for t, f in ticks.items() if t >= 90 for u in f.values() if u[0] < 24 and u[11]]
    v['standing after 90 s'] = sum(late) / len(late) if late else None
    leads, _ = rc.real_leaders(log, ticks)
    v['leader ahead after 20 s, m'] = ahead(ticks, leads, 20)
    v['leader ahead after 90 s, m'] = ahead(ticks, leads, 90)
    men = list(rc.records(log, 'UNIT_SUM'))
    for side, atk in (('attackers', 1), ('defenders', 0)):
        mine = [m for m in men if m[2] == atk]
        if len(mine) != 24:
            print(f'  NOTE {log}: {len(mine)} {side} in the closing summary, not 24')
        v[f'damage to {side}'] = sum(1 if not m[3] else m[4] for m in mine)
        v[f'rounds fired by {side}'] = sum(m[17] for m in mine)
    p = rc.perf(log)
    v['health: frame rate'], v['health: slowest sim/real'] = p.get('fps'), p.get('ratiomin')
    v['health: lowest frame rate'] = p.get('fpsmin')
    return v


def report(title, pairs):
    print(f'===== {title}: {len(pairs)} mission pairs')
    out = {}
    for k in pairs[0][0]:
        ok = [(b[k], h[k]) for b, h in pairs if b.get(k) is not None and h.get(k) is not None]
        if len(ok) < 2:
            continue
        d = [h - b for b, h in ok]
        m, se = statistics.mean(d), statistics.stdev(d) / len(d) ** 0.5
        one_way = max(sum(x > 0 for x in d), sum(x < 0 for x in d)) / len(d)
        dp = 1 if max(abs(b) + abs(h) for b, h in ok) > 3 else 3
        base, head = statistics.mean(b for b, _ in ok), statistics.mean(h for _, h in ok)
        print(f'  {k:36s} {base:8.{dp}f} -> {head:8.{dp}f}  {m:+8.{dp}f}  SE {se:6.{dp}f}  '
              f'{m / se if se else float("nan"):+5.1f} SE {"*" if se and abs(m) >= 3 * se and one_way >= 0.9 else " "} {who_stands.signs(d):>7s}')
        out[k] = {'pairs': ok, 'mean': m, 'se': se}
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('runs', nargs='+', type=Path)
    ap.add_argument('--json', type=Path)
    args = ap.parse_args()
    out, everything = {}, []
    for run in args.runs:
        rows = {(r['build'], r['scenario'], r['rep']): r for r in csv.DictReader((run / 'rows.csv').open())}
        panels = collections.defaultdict(list)
        for i, sc, rep in rc.missions_of(run):
            panels[sc[:-2]].append([values(run / f'{b}-s{i}.log', rows.get((b, sc, str(rep)), {})) for b in ('base', 'head')])
        for name, pairs in panels.items():
            out[f'{run.name}/{name}'] = report(f'{run.name}, {name}', pairs)
            everything += pairs
    if len(out) > 1:
        out['all'] = report('all of these together', everything)
    if args.json:
        args.json.write_text(json.dumps(out, indent=1) + '\n')


if __name__ == '__main__':
    main()
