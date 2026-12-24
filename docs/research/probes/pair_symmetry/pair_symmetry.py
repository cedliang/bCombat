"""Do the two copies of one build differ by their name (base, head) or by which was launched first?

    python3 -I pair_symmetry.py RUN [RUN ...] [--seen ID,ID] [--bench teamfight] [--fps 30] [--json OUT]
    python3 -I pair_symmetry.py --find FOLDER [FOLDER ...]      # every same-build run below these folders

Reads rows.csv, manifest.json and schedule.json of finished `tools/run_tests.py ab` runs and writes nothing but the JSON.
Used are pairs of one build against itself (equal mod digest, nothing given to one side alone) whose launch order was
randomised. Runs with a fixed order always launch base first, so name and order cannot be told apart in them. They are
counted and left out.

One value a mission (the mean of its trials). For every numeric measure of the rows two contrasts over the pairs:
    name   head minus base
    order  launched second minus launched first
Each is read as mean, standard error and t, and tested by flipping the sign of whole pairs, all measures at once: `family p`
is the share of flips whose largest |t| over all measures and both contrasts is at least this one. It is the chance that
some measure looks this striking when nothing differs, so it pays for having looked at them all. A measure that fewer than
nine pairs in ten have, or that differs in fewer than one pair in ten, is not in the family: its t says nothing.

`--order-of-any-build` reads the order alone, over runs of two builds as well. What the build does is taken out by
subtracting each run's own mean for the scene, which the randomised order leaves free of the order.
`--second up` takes as second the mission whose suite started later, in place of the one launched later.

`--seen` names the runs in which an effect was first noticed. They are read apart from the rest, which confirm or do not.
"""
import argparse
import csv
import hashlib
import json
import math
import random
import statistics
import sys
from collections import defaultdict
from datetime import datetime
from pathlib import Path

FLIPS = 4000
# Of the harness or the observer, not of the fight: reported, and not part of the family.
NOT_PLAY = {'simWall', 'fpsMean', 'ftP95', 'ftP99', 'obsMs', 'srchTot', 'srchMaxF', 'locSrv'}


def find(roots):
    return sorted({m.parent.resolve() for r in roots for m in Path(r).rglob('.hemttout/test/ab/*/manifest.json')})


def load(run, any_build=False, second='launched'):
    """(why not used, pairs). A pair: benchmark scene, frame cap, {side: {measure: value}}, side launched second."""
    meta = json.loads((run / 'manifest.json').read_text())['metadata']
    b, h = meta['builds']['base'], meta['builds']['head']
    if not any_build and (not b.get('mod_sha256') or b['mod_sha256'] != h.get('mod_sha256')):
        return 'two builds', []
    if not any_build and meta.get('sides'):
        return 'sides set up differently', []
    if meta.get('clock') and meta['clock'].get('time_scale', 1) != 1:
        return 'accelerated', []
    if not (run / 'schedule.json').is_file():
        return 'no launch order recorded', []
    plan = json.loads((run / 'schedule.json').read_text())
    if not plan.get('fresh_missions'):
        return 'several scenes a mission', []
    cells = defaultdict(lambda: defaultdict(list))
    with (run / 'rows.csv').open() as f:
        for row in csv.DictReader(f):
            for k, v in row.items():
                if k in ('build', 'bench', 'scenario', 'trial', 'rep') or v in (None, '', 'na'):
                    continue
                try:
                    cells[row['build'], row['bench'] + '/' + row['scenario'], row['rep']][k].append(float(v))
                except ValueError:
                    pass
    launched = {(x['pair_index'], x['build']): x for x in plan['launches']}
    fps = (meta.get('frame') or {}).get('idle_fps') or 30
    pairs = []
    for index in sorted({i for i, _ in launched}):
        two = {s: launched.get((index, s)) for s in ('base', 'head')}
        if any(x is None or x['timed_out'] or not x['suite_done'] or x['failed_count'] or x['script_error_count'] for x in two.values()):
            continue
        scene, rep = next(iter(two['base']['reps'].items()))
        sides = {s: {k: statistics.mean(v) for k, v in cells[s, scene, str(rep)].items()} for s in two}
        began = {s: datetime.fromisoformat(x['started_utc']).timestamp() for s, x in two.items()}
        up = {s: began[s] + (x['boot_seconds'] or 0) for s, x in two.items()}
        launched_later = max(two, key=lambda s: two[s]['launch_index'])
        pairs.append({'run': run.name, 'scene': scene, 'fps': fps, 'sides': sides, 'gap': abs(began['base'] - began['head']), 'head_up_later': up['head'] - up['base'],
                      'second_up_first': up[launched_later] < min(v for s, v in up.items() if s != launched_later),
                      'second': launched_later if second == 'launched' else max(up, key=up.get)})
    return (None if plan.get('randomize_order') else 'fixed order'), pairs


def t_of(d):
    if len(d) < 3:
        return None
    m, sd = statistics.mean(d), statistics.stdev(d)
    return (m, sd / math.sqrt(len(d)), m / (sd / math.sqrt(len(d)))) if sd else None


def contrasts(pairs):
    """{(measure, contrast): [difference or None for each pair]}"""
    names = sorted({k for p in pairs for s in p['sides'].values() for k in s})
    out = {}
    for k in names:
        d = [p['sides']['head'][k] - p['sides']['base'][k] if all(k in s for s in p['sides'].values()) else None for p in pairs]
        out[k, 'name'] = d
        out[k, 'order'] = [x if x is None else x * (1 if p['second'] == 'head' else -1) for x, p in zip(d, pairs)]
    return out


def within_runs(pairs):
    """The order contrast with the mean of each run and scene taken out, scaled back for the mean that was fitted."""
    groups = defaultdict(list)
    for i, p in enumerate(pairs):
        groups[p['run'], p['scene'].removesuffix('_w').removesuffix('_e')].append(i)
    out = {}
    for (k, contrast), d in contrasts(pairs).items():
        if contrast == 'order':
            continue
        e = [None] * len(d)
        for members in groups.values():
            got = [i for i in members if d[i] is not None]
            if len({pairs[i]['second'] for i in got}) < 2:
                continue
            # The build's effect is the mean of the two orders' means, which a lopsided draw does not tilt.
            build = statistics.mean(statistics.mean(d[i] for i in got if pairs[i]['second'] == s) for s in ('base', 'head'))
            for i in got:
                e[i] = (d[i] - build) * (1 if pairs[i]['second'] == 'head' else -1) * math.sqrt(len(got) / (len(got) - 1))
        out[k, 'order'] = e
    return out


def family(table, n, rng):
    """For each random flip of whole pairs: the largest |t| of any measure, and how many reach 1.96. Plain sums keep it quick."""
    cols = []
    for d in table.values():
        got = [(i, x) for i, x in enumerate(d) if x is not None]
        square = sum(x * x for _, x in got)
        if len(got) >= 3 and square:
            cols.append((got, len(got), square))
    tops, many = [], []
    for _ in range(FLIPS):
        sign = [rng.choice((-1, 1)) for _ in range(n)]
        top, count = 0.0, 0
        for got, m, square in cols:
            mean = sum(sign[i] * x for i, x in got) / m
            var = (square - m * mean * mean) / (m - 1)
            if var > 1e-15:
                t = abs(mean) / math.sqrt(var / m)
                top, count = max(top, t), count + (t >= 1.96)
        tops.append(top)
        many.append(count)
    return tops, many


def report(title, pairs, show, always, any_build=False):
    rng = random.Random(1)
    table = within_runs(pairs) if any_build else contrasts(pairs)
    read = {key: t_of([x for x in d if x is not None]) for key, d in table.items()}
    play = {k: d for k, d in table.items() if k[0] not in NOT_PLAY and read[k] and sum(x is not None for x in d) >= 0.9 * len(d)
            and sum(bool(x) for x in d) >= 0.1 * len(d)}
    if not play:
        print(f'== {title}: {len(pairs)} pairs, nothing to read')
        return None
    tops, many = family(play, len(pairs), rng)
    beyond = {c: sum(abs(read[k][2]) >= 1.96 for k in play if k[1] == c) for c in ('name', 'order')}
    count = len({k[0] for k in play})
    print(f'== {title}: {len(pairs)} pairs in {len({p["run"] for p in pairs})} runs, {count} measures')
    print(f'   beyond 1.96 standard errors: ' + ('' if any_build else f'by name {beyond["name"]}, ') + f'by order {beyond["order"]}, '
          f'by chance about {0.05 * count:.1f} each')
    total = sum(beyond.values())
    print(f'   so many or more in {sum(x >= total for x in many) / len(many):.3f} of the random flips (the measures move together)')
    print(f'   launched {statistics.median(p["gap"] for p in pairs) * 1000:.0f} ms apart (median, most {max(p["gap"] for p in pairs):.1f} s), '
          f'the one launched second up first in {sum(p["second_up_first"] for p in pairs)} of {len(pairs)}')
    order = sorted(play, key=lambda k: -abs(read[k][2]))
    out = {}
    rows = order[:show] + [k for k in order[show:] if k[0] in always] + \
        [k for k in table if k[0] in NOT_PLAY and read[k] and k[0] in ('fpsMean', 'ftP99', 'simWall')]
    for k in rows:
        m, se, t = read[k]
        d = [x for x in table[k] if x is not None]
        p = sum(x >= abs(t) for x in tops) / len(tops) if k in play else float('nan')
        print(f'   {k[0]:<10} by {k[1]:<5} {m:+9.3f} ±{se:7.3f}  t {t:+5.2f}  ahead {sum(x > 0 for x in d):3d}, behind {sum(x < 0 for x in d):3d}'
              f'  family p {p:.3f}')
    for k in play:
        m, se, t = read[k]
        out['/'.join(k)] = {'mean': m, 'se': se, 't': t, 'pairs': sum(x is not None for x in table[k])}
    return {'pairs': len(pairs), 'measures': count, 'beyond': beyond, 'top_by_chance_median': statistics.median(tops), 'read': out}


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('runs', nargs='*', type=Path)
    ap.add_argument('--find', nargs='+', type=Path, default=[])
    ap.add_argument('--seen', default='', help='run IDs in which the effect was first noticed')
    ap.add_argument('--bench', default='bench_teamfight/', help='substring of benchmark/scene')
    ap.add_argument('--fps', type=int, help='only runs at this frame cap')
    ap.add_argument('--top', type=int, default=6)
    ap.add_argument('--always', default='aFwdM', help='measures shown whatever they read')
    ap.add_argument('--by-run', action='store_true', help='one line a run for the --always measures')
    ap.add_argument('--order-of-any-build', action='store_true', help='launch order alone, over runs of two builds too')
    ap.add_argument('--second', choices=('launched', 'up'), default='launched')
    ap.add_argument('--json', type=Path)
    args = ap.parse_args()
    seen = {x for x in args.seen.split(',') if x}
    groups, left, contents = {'seen': [], 'rest': []}, defaultdict(int), set()
    for run in [r.resolve() for r in args.runs] + find(args.find):
        try:
            digest = hashlib.sha256((run / 'rows.csv').read_bytes()).digest()
            if digest in contents:  # Worktrees copy folders.
                continue
            contents.add(digest)
            why, pairs = load(run, args.order_of_any_build, args.second)
        except (OSError, KeyError, ValueError, StopIteration) as error:
            why, pairs = f'unreadable ({type(error).__name__})', []
        pairs = [p for p in pairs if args.bench in p['scene'] and (not args.fps or p['fps'] == args.fps)]
        if why:
            left[why] += len(pairs) or (0 if why == 'fixed order' else 1)
            continue
        groups['seen' if run.name in seen else 'rest'] += pairs
    print('left out: ' + ', '.join(f'{n} {"pairs" if w == "fixed order" else "runs"} {w}' for w, n in sorted(left.items())))
    always = set(args.always.split(','))
    out = {name: report(name, pairs, args.top, always, args.order_of_any_build) for name, pairs in groups.items() if pairs}
    if all(groups.values()):
        out['all'] = report('all', groups['seen'] + groups['rest'], args.top, always, args.order_of_any_build)
    if args.by_run:
        everything = groups['seen'] + groups['rest']
        for run in sorted({p['run'] for p in everything}):
            table = contrasts([p for p in everything if p['run'] == run])
            for k in sorted(always):
                a, b = (t_of([x for x in table.get((k, c), []) if x is not None]) for c in ('name', 'order'))
                if a and b:
                    print(f'   {run} {k}: {len(table[k, "name"]):3d} pairs, by name {a[0]:+7.2f} ±{a[1]:.2f}, by order {b[0]:+7.2f} ±{b[1]:.2f}')
    if args.json:
        args.json.write_text(json.dumps(out, indent=1) + '\n')


if __name__ == '__main__':
    sys.exit(main())
