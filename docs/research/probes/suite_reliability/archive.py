#!/usr/bin/env python3
"""Count full-suite verdicts in saved `run_tests.py` console logs.

    python3 docs/research/probes/suite_reliability/archive.py DIR [DIR ...] [--min-tests 60] [--tests]

Walks each DIR for `*.log` files that hold a "bCombat Test Summary", keeps one entry per run id
(the first file seen wins, so copies of one log count once) and prints one line per full run:
date of the file, run id, shard count, passed/failed, and the failed tests. `--tests` adds a
per-test failure tally and a split by shard count. Standard library only; it only reads.
"""

from __future__ import annotations

import argparse
import collections
import datetime as dt
import os
import re
import sys

RE_RUN = re.compile(r"run_id=([0-9a-f]{8})|Flakiness run ([0-9a-f]{8})")
RE_COUNT = re.compile(r"^(Passed|Failed|Skipped|Script Errors):\s+(\d+)", re.M)
RE_WORKERS = re.compile(r"^Workers:\s+(\d+)", re.M)
RE_VERDICT = re.compile(r"^Verdict:\s+(\S+)", re.M)
RE_FAILED = re.compile(r"^\s+- (?:\[S\d+\] )?(test_[a-z0-9_]+):", re.M)


def scan(roots: list[str], min_tests: int) -> list[dict]:
    seen: dict[str, dict] = {}
    for root in roots:
        for dirpath, _dirs, files in os.walk(root):
            for name in sorted(files):
                if not name.endswith(".log"):
                    continue
                path = os.path.join(dirpath, name)
                try:
                    text = open(path, encoding="utf-8", errors="replace").read()
                except OSError:
                    continue
                if "bCombat Test Summary" not in text:
                    continue
                m = RE_RUN.search(text)
                if not m:
                    continue
                run = m.group(1) or m.group(2)
                summary = text[text.rindex("bCombat Test Summary"):]
                counts = {k: int(v) for k, v in RE_COUNT.findall(summary)}
                total = counts.get("Passed", 0) + counts.get("Failed", 0) + counts.get("Skipped", 0)
                if total < min_tests or run in seen:
                    continue
                failed_block = summary.split("Failed tests:", 1)[1] if "Failed tests:" in summary else ""
                failed_block = re.split(r"\n\s*\n", failed_block, maxsplit=1)[0]
                workers = RE_WORKERS.search(summary)
                verdict = RE_VERDICT.search(summary)
                seen[run] = {
                    "run": run,
                    "path": path,
                    "mtime": os.path.getmtime(path),
                    "workers": int(workers.group(1)) if workers else 0,
                    "passed": counts.get("Passed", 0),
                    "failed": counts.get("Failed", 0),
                    "errors": counts.get("Script Errors", 0),
                    "verdict": verdict.group(1) if verdict else "?",
                    "failures": sorted(set(RE_FAILED.findall(failed_block))),
                }
    return sorted(seen.values(), key=lambda r: r["mtime"])


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("roots", nargs="+")
    ap.add_argument("--min-tests", type=int, default=60, help="smallest test count that counts as a full run")
    ap.add_argument("--tests", action="store_true", help="add per-test and per-shard-count tallies")
    args = ap.parse_args()
    runs = scan(args.roots, args.min_tests)
    for r in runs:
        when = dt.datetime.fromtimestamp(r["mtime"]).strftime("%d %b %H:%M")
        print(f"{when} {r['run']} shards={r['workers']:>2} pass={r['passed']:>3} fail={r['failed']} "
              f"err={r['errors']} {r['verdict']:<4} {' '.join(r['failures'])}")
    failing = [r for r in runs if r["failed"] or r["errors"] or r["verdict"] != "PASS"]
    print(f"\n{len(runs)} full runs, {len(failing)} did not pass")
    if args.tests:
        tally = collections.Counter(t for r in runs for t in r["failures"])
        print("\nFailures per test (runs it failed in / full runs):")
        for test, n in tally.most_common():
            print(f"  {n:>3}/{len(runs)} {test}")
        print("\nBy shard count (passed / runs):")
        for few in (True, False):
            group = [r for r in runs if (r["workers"] < 10) == few]
            ok = sum(1 for r in group if r not in failing)
            print(f"  {'fewer than 10' if few else '10 or more   '} shards: {ok}/{len(group)}")
        print("\nBy day (passed / runs):")
        days = collections.defaultdict(list)
        for r in runs:
            days[dt.datetime.fromtimestamp(r["mtime"]).strftime("%d %b")].append(r)
        for day, group in days.items():
            ok = sum(1 for r in group if r not in failing)
            print(f"  {day}: {ok}/{len(group)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
