"""Every measure the report rests on, per mission pair with its standard error: is a difference more than two sides of one build give?

    python3 -I paired_floor.py CONTROL_RUN [RUN ...] [--json OUT]

Reads the worker logs and rows.csv of `tools/run_tests.py ab` teamfight runs and writes nothing but the optional JSON.
Use normal speed only. Run it first on a same-build control at the same frame cap, mission and host as the panel,
then on the panel.

For each run and measure: mean over mission pairs of head minus base, its standard error (SE, the standard deviation of
the pair differences over the square root of their number), the mean in SEs, and pairs lower/equal/higher on head.
A star marks 3 SE or more with at least nine pairs in ten on one side. The star is a rule of thumb for a single panel,
not a test: over twenty measures a few reach 2 SE by chance, and the SE itself is rough with ten pairs. A measure whose
control moves a lot needs a second panel even with a star.

Definitions are those of who_stands.py, holds.py, followers_by_leader.py and while_fighting.py. Every value here is a
mission's own, so means differ a little from the pooled rates those print. A pair in which a side has no value is left out.
"""
import argparse
import csv
import json
import statistics
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[4] / "tools"))
from benchmark_analysis import manifest  # noqa: E402

sys.path.insert(0, str(Path(__file__).resolve().parent))
import followers_by_leader  # noqa: E402
import holds  # noqa: E402
import recount as rc  # noqa: E402
import while_fighting  # noqa: E402
import who_stands  # noqa: E402

ROWS = {'aFwdM': 'ground gained, m', 'aAlive': 'attackers alive at the end', 'dAlive': 'defenders alive at the end',
        'aObjArr': 'attackers who got to the objective', 'expIdle': 'exposed and idle'}


def values(log, row):
    w = who_stands.mission(log, 20, 90)
    c = w['c']
    h = holds.mission(log, 'follower', 0)
    held = [x['s'] for x in h['holds']]
    kept = [x['s'] for x in h['holds'] if x['why'] != 'anchor too far']
    after = [x['next']['back'] for x in h['holds'] if 'next' in x]
    f = followers_by_leader.mission(log, 90, 1e9)
    n = sum(f['n', s] for s in followers_by_leader.STATES)
    v = {'sustained stops, after 20 s': who_stands.part(c, 'all', 'sustained'),
         'sustained stops, 20 to 90 s': who_stands.part(c, 'early', 'sustained'),
         'sustained stops, after 90 s': who_stands.part(c, 'late', 'sustained'),
         "... a follower's own, after 90 s": who_stands.rate(c, 'late', 'sustained', 'follower'),
         "... a leader's own, after 90 s": who_stands.rate(c, 'late', 'sustained', 'leader'),
         'sustained stops, 20 to 60 s, fighting': while_fighting.share(while_fighting.mission(log)['c'], (20, 60)),
         'leader stalls of 10 s or more, s': w['stall_s'],
         "followers' holds": len(held),
         'mean hold, s': statistics.mean(held) if held else None,
         'seconds held': sum(held),
         '... no near miss or hit for 6 s': sum(h['secs'][k] for k in holds.DUTY[1:]),
         '... over 10 s after the last threat': sum(h['secs'][k] for k in holds.TAILS[2:]),
         'holds ended as "anchor too far"': sum(x['why'] == 'anchor too far' for x in h['holds']),
         'mean hold not ended that way, s': statistics.mean(kept) if kept else None,
         'share of holds over within 1 s': sum(s <= 1 for s in held) / len(held) if held else None,
         'back to cover within 10 s of a hold': sum(after) / len(after) if after else None,
         'free, place over 25 m off, after 90 s': f['free', 'over 25 m'] / n if n else None}
    for k, label in ROWS.items():
        try:
            v[label] = float(row[k])
        except (KeyError, ValueError):
            v[label] = None
    return v


def conditions(run):
    """Frame settings, forced bCombat settings and the host. Runs that differ in any are not each other's control."""
    try:
        meta = json.loads((run / 'manifest.json').read_text())['metadata']
    except (OSError, KeyError, ValueError):
        return 'conditions not recorded'
    frame = meta.get('frame') or {}
    forced = meta.get('forced_settings', {'bcombat_suppressive_fire_duration_infantry': '0.2'})  # Before the record, the suite's file.
    return f"idle cap {frame.get('idle_fps') or 'stock'}, " + (', '.join(f'{k}={v}' for k, v in sorted(forced.items())) or 'shipped settings') + (
        f", on {meta['host']}" if 'host' in meta else '')


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('runs', nargs='+', type=Path)
    ap.add_argument('--json', type=Path)
    args = ap.parse_args()
    out = {}
    try:
        metadata = {run: (manifest.read_manifest(run) or {}).get("metadata", {}) for run in args.runs}
        if any(manifest.accelerated(meta) for meta in metadata.values()):
            ap.error("accelerated runs cannot supply noise estimates, use normal speed")
        manifest.check_clocks([(run.name, meta) for run, meta in metadata.items()])
    except (ValueError, OSError) as error:
        ap.error(str(error))
    if len({conditions(run) for run in args.runs}) > 1:
        print('NOTE: these runs differ in frame cap, forced settings or host, so none is a control for another')
    for run in args.runs:
        rows = {(r['build'], r['scenario'], r['rep']): r for r in csv.DictReader((run / 'rows.csv').open())}
        excluded = manifest.excluded_pairs(metadata[run])
        for line in manifest.clock_lines(metadata[run]):
            print(line)
        pairs = [[values(run / f'{b}-s{i}.log', rows.get((b, sc, str(rep)), {})) for b in ('base', 'head')]
                 for i, sc, rep in rc.missions_of(run) if i not in excluded]
        print(f'===== {run.name}: {len(pairs)} mission pairs, {conditions(run)}')
        for line in manifest.side_lines(metadata[run]):
            print(line)
        if not pairs:
            continue
        for k in pairs[0][0]:
            ok = [(b[k], h[k]) for b, h in pairs if b[k] is not None and h[k] is not None]
            if len(ok) < 3:
                continue
            d = [h - b for b, h in ok]
            m, se = statistics.mean(d), statistics.stdev(d) / len(d) ** 0.5
            one_way = max(sum(x > 0 for x in d), sum(x < 0 for x in d)) / len(d)
            star = '*' if se and abs(m) >= 3 * se and one_way >= 0.9 else ' '
            dp = 1 if max(abs(b) + abs(h) for b, h in ok) > 3 else 3
            print(f'  {k:40s} {statistics.mean(b for b, _ in ok):8.{dp}f} -> {statistics.mean(h for _, h in ok):8.{dp}f}  {m:+8.{dp}f}  SE {se:6.{dp}f}  '
                  f'{m / se if se else float("nan"):+5.1f} SE {star} {who_stands.signs(d):>7s}')
            out.setdefault(run.name, {})[k] = {'pairs': ok, 'mean': m, 'se': se, 'star': star == '*'}
    if args.json:
        args.json.write_text(json.dumps(out, indent=1) + '\n')


if __name__ == '__main__':
    main()
