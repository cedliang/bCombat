"""Two same-build `ab` runs that differ in their forced settings, launched together with one seed: which measures move?

    python3 -I compare_settings.py RUN_A RUN_B [--by-trial] [--teamfight] [--all]

The analyzers refuse to put runs with different settings into one comparison. This script exists to compare exactly that.
It prints B minus A. The unit is the mission: copy N of a side in run A against copy N of the same side in run B, each
value the mean over the scenario's trials. --by-trial keeps the trials apart, for scenes whose trials are different lanes.
--teamfight adds the measures of ../larger_fights_baseline/paired_floor.py and the unthrottled rounds from the worker logs.

A measure counts as moved ("**") when B minus A is 3 standard errors or more over all missions and both halves (the
missions of the base sides, those of the head sides) point the same way. "aa" gives head minus base inside each run in
standard errors. The last line counts how many same-build comparisons pass the 3 SE bar: that is the noise to expect.
"""
import argparse
import csv
import json
import re
import statistics
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / 'larger_fights_baseline'))
IDS = ('build', 'bench', 'scenario', 'trial', 'rep')
UNIT = re.compile(r'\[BTF_UNIT_SUM\] (\[.*\])"')


def rounds(log):
    """All cartridges fired. The mission's own `shots` measure counts at most one a second per soldier."""
    units = [json.loads(x.replace('""', '"')) for x in UNIT.findall(log.read_text(errors='replace'))]
    return {'rounds, attackers': sum(u[17] for u in units if u[2]), 'rounds, defenders': sum(u[17] for u in units if not u[2])}


def load(run, by_trial, teamfight):
    """{(scenario, metric): {(side, rep): value}}"""
    cells = {}
    with (run / 'rows.csv').open(newline='') as stream:
        rows = list(csv.DictReader(stream))
    for row in rows:
        where = f"{row['bench']}/{row['scenario']}" + (f" #{row['trial']}" if by_trial else '')
        for key, text in row.items():
            if key in IDS:
                continue
            try:
                value = float(text)
            except (TypeError, ValueError):  # Not measured in this trial, or a column of another scene.
                continue
            cells.setdefault((where, key), {}).setdefault((row['build'], int(row['rep'])), []).append(value)
    out = {k: {u: statistics.mean(v) for u, v in by.items()} for k, by in cells.items()}
    if teamfight:
        import paired_floor
        import recount
        index = {(r['build'], r['scenario'], r['rep']): r for r in rows}
        for i, scenario, rep in recount.missions_of(run):
            for side in ('base', 'head'):
                log = run / f'{side}-s{i}.log'
                values = {**paired_floor.values(log, index.get((side, scenario, str(rep)), {})), **rounds(log)}
                for key, value in values.items():
                    if value is not None:
                        # Mirrored scenes are one family: the pair is still one mission against its twin.
                        out.setdefault(('24v24', key), {})[side, f'{scenario} {rep}'] = value
    return out


def stat(d):
    if len(d) < 2:
        return (statistics.mean(d) if d else 0.0), 0.0, 0.0
    m, se = statistics.mean(d), statistics.stdev(d) / len(d) ** 0.5
    return m, se, (m / se if se else (0.0 if m == 0 else float('inf') * (1 if m > 0 else -1)))


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('a', type=Path)
    ap.add_argument('b', type=Path)
    ap.add_argument('--by-trial', action='store_true')
    ap.add_argument('--teamfight', action='store_true')
    ap.add_argument('--all', action='store_true', help='print every measure, not only those at 2 SE or more')
    args = ap.parse_args()
    for name, run in (('A', args.a), ('B', args.b)):
        meta = json.loads((run / 'manifest.json').read_text())['metadata']
        print(f"{name} {run.name}: forced {meta.get('forced_settings', 'not recorded')}, "
              f"frame {meta['frame']['idle_fps'] or 'stock'}, builds {[b['pbo_sha256'][:12] for b in meta['builds'].values()]}")
    a, b = load(args.a, args.by_trial, args.teamfight), load(args.b, args.by_trial, args.teamfight)
    print(f"{'measure':64s} {'A':>9s} {'B':>9s} {'B-A':>9s} {'SE':>8s} {'t':>6s}  {'base half':>9s} {'head half':>9s}  {'aa A':>5s} {'aa B':>5s}  higher")
    tested = moved = controls = noisy = 0
    for key in a:
        units = sorted(set(a[key]) & set(b.get(key, {})), key=str)
        if len(units) < 3:
            continue
        d = {u: b[key][u] - a[key][u] for u in units}
        m, se, t = stat(list(d.values()))
        halves = [statistics.mean([v for u, v in d.items() if u[0] == side] or [0]) for side in ('base', 'head')]
        aa = []
        for run in (a, b):
            pairs = [run[key]['head', u[1]] - run[key]['base', u[1]] for u in run[key] if u[0] == 'base' and ('head', u[1]) in run[key]]
            aa.append(stat(pairs)[2])
        tested += 1
        controls += 2
        noisy += sum(abs(x) >= 3 for x in aa)
        star = abs(t) >= 3 and halves[0] * halves[1] > 0
        moved += star
        if args.all or star or abs(t) >= 2:
            label = f'{key[0]} {key[1]}'
            print(f"{label:64s} {statistics.mean(a[key][u] for u in units):9.3f} {statistics.mean(b[key][u] for u in units):9.3f} {m:+9.3f} {se:8.3f} "
                  f"{t:+6.1f}  {halves[0]:+9.3f} {halves[1]:+9.3f}  {aa[0]:+5.1f} {aa[1]:+5.1f}  {sum(v > 0 for v in d.values())}/{len(d)}{' **' if star else ''}")
    print(f'{tested} measures, {moved} moved. Same-build comparisons at 3 SE or more: {noisy} of {controls}.')


if __name__ == '__main__':
    main()
