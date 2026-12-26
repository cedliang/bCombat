#!/usr/bin/env python3
"""Summarise the per-test history that `run_tests.py` appends to `.hemttout/test/history.jsonl`.

  python3 tools/suite_history.py                      # every test that ever failed, with its rate
  python3 tools/suite_history.py -k attack_cover      # one test: failing against passing conditions
  python3 tools/suite_history.py --since 12 --rev c95a855
  python3 tools/suite_history.py --runs               # one line per run and its verdict
  python3 tools/suite_history.py --ground [-k lean]   # which ground each test used, and who shares it

A failure rate is only as good as its denominator: compare like with like (same revision, filter and load).
Standard library only.
"""
from __future__ import annotations

import argparse
import json
import sys
import time
from collections import defaultdict
from pathlib import Path
from statistics import median

from run_conditions import coarse_cells

DEFAULT = Path(__file__).resolve().parent.parent / ".hemttout" / "test" / "history.jsonl"

# (label, getter) for the comparison of failing and passing runs of one test.
MEASURES = (
    ("server fps", lambda r: r.get("perf", {}).get("fps")),
    ("lowest fps", lambda r: r.get("perf", {}).get("fpsmin")),
    ("longest frame ms", lambda r: r.get("perf", {}).get("maxms")),
    ("sim/real", lambda r: (r["perf"]["sim"] / r["perf"]["real"]) if r.get("perf", {}).get("real") else None),
    ("lowest sim/real", lambda r: r.get("perf", {}).get("ratiomin")),
    ("script delay s", lambda r: r.get("perf", {}).get("lag")),
    ("mission time at start", lambda r: r.get("perf", {}).get("t0")),
    ("position in shard", lambda r: r.get("position")),
    ("container cores", lambda r: r.get("ctr_cpu_cores")),
    ("container CPU wait", lambda r: r.get("ctr_cpu_stall")),
    ("container memory wait", lambda r: r.get("ctr_memory_stall")),
    ("host busy", lambda r: r.get("host_busy_mean")),
    ("host CPU wait", lambda r: r.get("host_cpu_stall_mean")),
    ("host swap-in pages", lambda r: r.get("host_swap_in")),
    ("harness servers", lambda r: r.get("workers_max")),
    ("units at start", lambda r: r.get("perf", {}).get("before", {}).get("units")),
    ("groups at start", lambda r: r.get("perf", {}).get("before", {}).get("groups")),
    ("scripts at start", lambda r: r.get("perf", {}).get("before", {}).get("scripts")),
    ("agents at start", lambda r: r.get("perf", {}).get("before", {}).get("agents")),
    ("CBA frame handlers at start", lambda r: r.get("perf", {}).get("before", {}).get("pfh")),
    ("earlier tests on its ground", lambda r: len(r.get("ground_shared", {})) if "ground" in r else None),
    ("soldiers stuck dragging", lambda r: r.get("drag_pose", 0)),
)


def load(path: Path, args) -> list[dict]:
    rows = []
    since = time.time() - args.since * 3600 if args.since else None
    try:
        lines = path.read_text(encoding="utf-8").splitlines()
    except OSError:
        sys.exit(f"no history at {path}")
    for line in lines:
        try:
            rec = json.loads(line)
        except ValueError:
            continue
        if since and rec.get("time", 0) < since:
            continue
        if args.host and rec.get("host") != args.host:
            continue
        if args.rev and not str(rec.get("rev", "")).startswith(args.rev):
            continue
        if args.run and rec.get("run") not in args.run.split(","):
            continue
        rows.append(rec)
    # The test before each one in its mission.
    missions = defaultdict(list)
    for rec in rows:
        missions[(rec.get("run"), rec.get("repeat"), rec.get("shard"))].append(rec)
    for recs in missions.values():
        recs.sort(key=lambda r: r.get("position", 0))
        for before, after in zip(recs, recs[1:]):
            after["previous"] = before["test"]
    return rows


def fmt(values: list[float]) -> str:
    if not values:
        return "-"
    return f"{median(values):.2f} [{min(values):.2f}..{max(values):.2f}] n={len(values)}"


def compare(rows: list[dict], name: str) -> None:
    mine = [r for r in rows if r["test"] == name]
    bad = [r for r in mine if r["verdict"] in ("fail", "missing")]
    good = [r for r in mine if r["verdict"] == "pass"]
    print(f"\n{name}: failed {len(bad)} of {len(bad) + len(good)}")
    hosts = sorted({r.get("host") or "unknown" for r in mine})
    if len(hosts) > 1:
        print("  runs of several hosts together (--host reads one): " + ", ".join(
            f"{h} failed {sum(r.get('host') == h for r in bad)} of {sum((r.get('host') or 'unknown') == h for r in bad + good)}" for h in hosts))
    print(f"  {'measure':<24} {'failing (median [range])':<36} passing")
    for label, get in MEASURES:
        b = [v for v in map(get, bad) if v is not None]
        g = [v for v in map(get, good) if v is not None]
        if b or g:
            print(f"  {label:<24} {fmt(b):<36} {fmt(g)}")
    prev = defaultdict(lambda: [0, 0])
    for r in mine:
        prev[r.get("previous", "(first)")][r["verdict"] == "pass"] += 1
    print("  previous test in the mission: " + ", ".join(
        f"{k} {v[0]}/{v[0] + v[1]}" for k, v in sorted(prev.items(), key=lambda kv: -sum(kv[1]))))
    # Earlier tests whose soldiers stood near this one's, as failed/runs when it was there.
    ground = defaultdict(lambda: [0, 0])
    for r in mine:
        for other in r.get("ground_shared", {}):
            ground[other][r["verdict"] == "pass"] += 1
    if ground:
        print("  earlier tests on its ground (failed/runs): " + ", ".join(
            f"{k} {v[0]}/{v[0] + v[1]}" for k, v in sorted(ground.items(), key=lambda kv: (-kv[1][0], -sum(kv[1])))))
    for r in bad:
        print(f"  - {time.strftime('%d %b %H:%M', time.localtime(r.get('time', 0)))} run {r.get('run')} "
              f"rev {r.get('rev')} S{r.get('shard')}#{r.get('position')}: {r.get('message', r['verdict'])[:300]}")


def runs(rows: list[dict]) -> None:
    by_run = defaultdict(list)
    for r in rows:
        by_run[(r.get("run"), r.get("repeat"))].append(r)
    for (run, rep), recs in sorted(by_run.items(), key=lambda kv: min(r.get("time", 0) for r in kv[1])):
        failed = sorted({r["test"] for r in recs if r["verdict"] in ("fail", "missing")})
        workers = max((r.get("workers_max", 0) for r in recs), default=0)
        fps = [r["perf"]["fps"] for r in recs if "fps" in r.get("perf", {})]
        start = time.strftime("%d %b %H:%M", time.localtime(min(r.get("time", 0) for r in recs)))
        print(f"{start} {run} r{rep} rev {recs[0].get('rev')} -k {recs[0].get('filter') or '(all)'} "
              f"tests={len(recs)} failed={len(failed)} servers<= {workers} host={recs[0].get('host')} "
              f"min fps={min(fps) if fps else -1:.0f} {' '.join(failed)}")


def ground_run(rows: list[dict], any_filter: bool = False) -> tuple[str | None, list[dict]]:
    """The newest full run that logged ground, and its records with ground."""
    full = [r for r in rows if (any_filter or not r.get("filter")) and r.get("ground")]
    if not full:
        return None, []
    newest = max(full, key=lambda r: r.get("time", 0))["run"]
    return newest, [r for r in full if r["run"] == newest]


def ground(rows: list[dict], tokens: list[str]) -> None:
    """The 250 m cells each test's soldiers used in the newest full run, as a map, and the tests sharing ground."""
    newest, recs = ground_run(rows)
    if not recs:
        print("no full run with ground cells in the history")
        return
    cells = defaultdict(set)
    for r in recs:
        cells[r["test"]].update(coarse_cells(r))
    print(f"ground in run {newest}, {len(cells)} tests, one character per 250 m cell (digit: tests there)")
    used = defaultdict(int)
    for found in cells.values():
        for cell in found:
            used[cell] += 1
    xs = [x for x, _ in used] or [0]
    ys = [y for _, y in used] or [0]
    for y in range(max(ys), min(ys) - 1, -1):
        print(f"{y:4d} " + "".join("." if not used.get((x, y)) else str(min(used[(x, y)], 9))
                                   for x in range(min(xs), max(xs) + 1)))
    print("     " + "".join(str(abs(x) % 10) for x in range(min(xs), max(xs) + 1)) + f"  (x from {min(xs)})")
    for name in sorted(n for n in cells if any(t in n for t in tokens)):
        near = {other: sum(1 for (x, y) in cells[name]
                           if any(abs(x - a) <= 1 and abs(y - b) <= 1 for (a, b) in theirs))
                for other, theirs in cells.items() if other != name}
        print(f"{name} {sorted(cells[name])}\n  within one cell: "
              + (", ".join(f"{k} ({v})" for k, v in sorted(near.items(), key=lambda kv: -kv[1]) if v) or "none"))


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--history", type=Path, default=DEFAULT)
    parser.add_argument("-k", dest="filter", help="comma-separated substrings of test names to compare")
    parser.add_argument("--since", type=float, help="only the last N hours")
    parser.add_argument("--host", help="only runs on this host, named as in --on")
    parser.add_argument("--rev", help="only this revision prefix")
    parser.add_argument("--run", help="only these run IDs (comma-separated)")
    parser.add_argument("--runs", action="store_true", help="one line per run")
    parser.add_argument("--ground", action="store_true", help="map of the ground tests used in the newest full run")
    args = parser.parse_args(argv)
    rows = load(args.history, args)
    if args.runs:
        runs(rows)
        return 0
    tokens = [t for t in (args.filter or "").split(",") if t]
    if args.ground:
        ground(rows, tokens)
        return 0
    names = sorted({r["test"] for r in rows if (any(t in r["test"] for t in tokens) if tokens
                    else r["verdict"] in ("fail", "missing"))})
    totals = defaultdict(lambda: [0, 0])
    for r in rows:
        totals[r["test"]][0] += r["verdict"] in ("fail", "missing")
        totals[r["test"]][1] += r["verdict"] != "skip"
    print(f"{len({(r.get('run'), r.get('repeat')) for r in rows})} runs, {len(rows)} test results")
    for name in sorted(names, key=lambda n: -totals[n][0]):
        print(f"  {name}: failed {totals[name][0]} of {totals[name][1]}")
    for name in names:
        compare(rows, name)
    return 0


if __name__ == "__main__":
    sys.exit(main())
