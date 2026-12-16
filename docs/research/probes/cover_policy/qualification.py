"""Read every original RPT independently. Retain failed attempts and diagnostic repeats."""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
import re
import subprocess
import tempfile

from audit import check, HERE, runner
from read import dump
from run import PINS

HEADER = re.compile(r"^===== (?:REPEAT (\d+)/(\d+) )?SHARD (\d+)/(\d+) .*?tests=([^)]*)\) =====\s*$")
DIAG = re.compile(r'INFO start check (\d+) (\w+) probe \[(true|false),"(.*?)","(.*?)"\] answer '
                  r'\[(?:"([^"]*)",(true|false),([-\.\d]+),([-\.\d]+),([-\.\d]+),)?.*?\] first '
                  r'\[(?:"(\w+)",)?.*?\] stride ([-\.\d]+) owner .*? boundary \[([^\]]*)\]')


def reports(path, output):
    """Require the same shard list on every repeat, even on a failed assertion."""
    batches = defaultdict(list)
    assigned = {}
    size = (1, 1)
    current = (1, 1)
    for line in path.read_text().splitlines():
        head = HEADER.match(line)
        if head:
            rep, reps, shard, shards, tests = head.groups()
            current = (int(rep or 1), int(shard))
            size = int(reps or 1), int(shards)
            check(current not in assigned, path, "duplicate shard")
            assigned[current] = tests.split(",")
        else:
            batches[current].append(line)
            if "INFO start check " in line:
                match = DIAG.search(line.replace('""', '"'))
                check(match, path, line)
                fields = "owner case ready probe command answer ran age moved frame first stride boundary"
                output.append(dict(test=path.parent.name, repeat=current[0], shard=current[1],
                                   **dict(zip(fields.split(), match.groups(), strict=True))))
    expected = {(r + 1, s + 1) for r in range(size[0]) for s in range(size[1])}
    check(set(batches) == expected, path, "missing server logs")
    for (repeat, shard), lines in batches.items():
        r = runner.parse_rpt_log(lines)
        actual = [runner._extract_test_name(x) for x in (r.passed + r.failed + r.skipped)]
        if assigned and r.suite_done:
            check(sorted(actual) == sorted(assigned[repeat, shard]), path, repeat, shard, actual, assigned[repeat, shard])
        if r.suite_done:
            check((len(actual), len(r.passed), len(r.failed), len(r.skipped)) ==
                  (r.reported_total, r.reported_passed, r.reported_failed, r.reported_skipped), path, "footer")
        yield repeat, r


def extract(path, diags):
    log = path.with_suffix(".log").read_text()
    identity = re.search(r"^\+ git rev-parse HEAD\n([a-f0-9]{40})$", log, re.M)
    source = identity[1] if identity else ""
    mounted = re.search(r'^\{"build": .+?"revision": "([0-9a-f]{40})".+\}$', log, re.M)
    actual = mounted[1] if mounted else source
    arm = {rev: key for key, rev in PINS.items()}.get(actual, "")
    repeats = defaultdict(list)
    for rep, report in reports(path, diags):
        repeats[rep].append(report)
    for rep, reports_for_rep in sorted(repeats.items()):
        def tests(field):
            return sorted(t for report in reports_for_rep for t in getattr(report, field))
        passed, failed, skipped = (tests(name) for name in ("passed", "failed", "skipped"))
        messages = tests("script_errors")
        ok = all(r.is_success() and not r.skipped for r in reports_for_rep)
        yield dict(folder=path.parent.name, label=path.stem, repeat=rep, arm=arm, checkout=source,
                   build=actual, shards=len(reports_for_rep), passed=len(passed), failures=len(failed),
                   skips=len(skipped), scriptDiagnostics=len(messages), hc=int("test_hc_locality" in passed),
                   healthy=int(ok), fail=" ".join(failed), skip=" ".join(skipped), passTests=" ".join(passed))


def qualify(d, rows, arm, folder, full=None, label="suite"):
    # Read the exact registered set from the candidate, not the research branch.
    sha = PINS[arm]
    with tempfile.TemporaryDirectory() as temp:
        p = Path(temp) / "initServer.sqf"
        p.write_bytes(subprocess.check_output(["git", "show", f"{sha}:tools/test_harness/bcombat_test.VR/initServer.sqf"]))
        expected = sorted(runner.parse_registered_tests(p))
    offline = (d / "checks" / folder / "offline.log").read_text()
    digest = json.loads((HERE / "pins.json").read_text())["builds"][arm][1]
    check(all(x in offline for x in [sha, digest, "+ hemtt check", "+ hemtt build --no-bin", "[self-test] PASS"]),
          arm, "offline")
    mine = [r for r in rows if r["folder"] == folder and r["build"] == sha]
    if full is not None:
        # The original verdict must remain present and distinct from a retest.
        first, = [r for r in mine if r["label"] == "suite"]
        check((full,label) != (folder,"suite"), arm, "same test")
        print(arm, "initial full suite", "pass" if first["healthy"] else "fail",
              "checking independent full run", full, label)
        log = (d / "checks" / full / (label+".log")).read_text()
        check("+ python3 tools/run_tests.py --hc -j auto --save-log " in log, arm, "default-shard full run")
    suite, = [r for r in rows if r["folder"] == (full or folder) and r["build"] == sha and r["label"] == label]
    check(suite["healthy"] and suite["hc"] and sorted(suite["passTests"].split()) == expected, arm, "full tier")
    required = {"test_hc_cover_launch", "test_cover_launch_waypoints", "test_cover_peer", "test_cover_followers"}
    required.update(set(expected) & {"test_cover_replan", "test_cover_consecutive", "test_cover_order_gap",
                                    "test_cover_recent_route", "test_cover_stride", "test_hc_cover_stride",
                                    "test_cover_detachments", "test_hc_cover_detachments", "test_cover_anchor_order"})
    totals = Counter(r["label"] for r in mine)
    labels = Counter(r["label"] for r in mine if r["healthy"] and required.issubset(r["passTests"].split()))
    check(any(n == totals[tag] == 10 for tag, n in labels.items()), arm, "ten complete focused repeats", labels, totals)
    print(arm, sha, len(expected), "registered tests passed, HC and ten complete repeats verified")


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("archive", type=Path)
    ap.add_argument("tables", type=Path)
    ap.add_argument("--require", nargs=2, action="append", metavar=("BUILD", "FOLDER"), default=[])
    ap.add_argument("--retest", nargs=4, action="append", default=[],
                    metavar=("BUILD", "FOLDER", "FULL_FOLDER", "LABEL"))
    args = ap.parse_args()
    diagnostic = []
    rows = [r for p in sorted((args.archive / "checks").glob("*/*.rpt")) for r in extract(p, diagnostic)]
    for spec in args.require + args.retest:
        qualify(args.archive, rows, *spec)
    dump(args.tables / "qualification.csv", rows)
    dump(args.tables / "hop_diagnostic.csv", diagnostic)
    for key, count in sorted(Counter((r["folder"], r["label"]) for r in rows if not r["healthy"]).items()):
        print("Retained non-passing repeats", *key, count)
    print(len(rows), "test runs or repeats,", len(diagnostic), "diagnostic lane results")
