#!/usr/bin/env python3
"""Recheck the historical comparisons offline from the repository root.

Usage: python3 -B prior.py PATH_TO_LAUNCH_FULL NEW_DIRECTORY
The full release comparison uses a local build. Keep that label in the
analyzer and group trial counts by verified revision only within each study.
"""
import argparse
import csv
import hashlib
import json
import subprocess
import sys
from collections import defaultdict
from pathlib import Path

ARCHIVE = Path("docs/benchmarks")
COOLDOWN = ARCHIVE / "cover_launch_cooldown"
PAIRS = ARCHIVE / "cover_return_cost"
# Pins for the two collection indexes and the two unindexed full-run manifests.
INDEX = {
    COOLDOWN: "4093982bf6d77a2bd92fedaca17e2e2e87d6cab205db64d29315e6bf4a6d95a8",
    PAIRS: "3eb58d4f497aaf1182644dbcf5b45bf7cb75fa9d8d1b294cb016ce32f7cbfcb1",
}
FULL = {
    "ab1-5c527697ee27": "985613e8d330f2432d064a1b3159ced0960e90a2cc7c48b3d873c604ebe74599",
    "ab1-88d46ff76124": "166ad73210521fd7dce7536102f2d5cadbaedaaa0cd05925cfb788c2e198085a",
}
ROUTE = "refused aligned alone admitted starts replay shared shelter released turnClean obeyed".split()
PAIR = ("open admitted started returnChanged shelter obeyed partnerOpen partnerAdmitted "
        "partnerShelter travelFree partnerFree").split()
CASES = {"partnerFirst", "leaderFirst", "oneOfTwo"}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def checked(path, expected):
    raw = path.read_bytes()
    require(hashlib.sha256(raw).hexdigest() == expected, f"digest mismatch at {path}")
    return raw


def verify_archives(full):
    for folder, digest in INDEX.items():
        index = json.loads(checked(folder / "index.json", digest))
        for run in index["runs"]:
            for name, sha in run["sha256"].items():
                checked(folder / run["id"] / name, sha)
    for run, digest in FULL.items():
        checked(full / run / "manifest.json", digest)


def git(ref):
    return subprocess.check_output(["git", "rev-parse", "--verify", ref], text=True).strip()


def write_csv(path, rows):
    with path.open("x", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)


def extract(run, pairs):
    # Preserve rep, worker, side and trial even when counts will be pooled.
    for case in run["cases"]:
        if pairs:
            if case["scenario"] != "return_shelter":
                continue
        elif case["scenario"] not in ("renewed_route", "renewed_isolated"):
            continue
        for row in case["rows"]:
            v = row["values"]
            if pairs and v["case"] not in CASES:
                continue
            fields = {key: v[key] for key in (PAIR if pairs else ROUTE)}
            if pairs:
                for method in ("walk", "hop", "none"):
                    fields["partner_" + method] = int(v["partnerFirstMove"] == method)
                fields["lostFollower"] = int(v["attachedBefore"] == "1" and v["attachedAfter"] == "0")
                fields["vetoWithWalk"] = int(v["returnChanged"] == "1" and fields["partner_walk"])
                fields["bothSheltered"] = int(v["shelter"] == v["partnerShelter"] == "1")
            yield dict(side=row["build"], rep=row["rep"], worker=case["workers"][str(row["rep"])],
                       scenario=case["scenario"], trial=row["trial"],
                       role=v["case" if pairs else "role"], wait=v.get("wait", ""), **fields)


def review(out, name, folder, baseline, fixture, runs, noise, expected, binaries):
    command = [sys.executable, "-B", "tools/analyze_benchmarks.py", *(folder / run for run in runs),
               "--baseline", baseline, "--noise", folder / noise,
               "--report", out / f"{name}.md", "--json", out / f"{name}.json"]
    subprocess.run(command, check=True)
    result = json.loads((out / f"{name}.json").read_text())
    comparison, = result["comparisons"]
    metrics = comparison["metrics"]
    actual = (len(metrics), sum(bool(m["estimate"] and m["estimate"]["value_runs"]) for m in metrics),
              sum(bool(m["reference"]) for m in metrics))
    require(all(m["estimate"] for m in metrics) and actual == expected, f"{name} coverage {actual}")
    require(result["references"]["runs"] == [noise] and set(comparison["runs"]) == set(runs), name)

    trials = []
    groups = defaultdict(list)
    pairs = folder == PAIRS
    for run in result["runs"]:
        key = run["id"]
        require(not run["excluded"] and run["health"] == "ok", f"{key} failed")
        meta = run["manifest"]["metadata"]
        require(meta["checkout"] == {"dirty": False, "revision": git(fixture)}, f"{key} fixture")
        builds = meta["builds"]
        for side, build in builds.items():
            rev = build["revision"][:7]
            target = baseline if key == noise or side == run["baseline_side"] else fixture
            require(build["revision"] == git(target), f"{key} {side} revision")
            binary = {k: build[k] for k in ("mod_sha256", "pbo_sha256")}
            require(binaries.setdefault(rev, binary) == binary, f"{rev} binaries differ")
        for row in extract(run, pairs):
            side = row["side"]
            rev = builds[side]["revision"][:7]
            arm = "AA-" + side if key == noise else "AB"
            trials.append(dict(run=key, arm=arm, revision=rev, **row))
            groups[arm, rev, row["role"], row["wait"]].append(row)

    counts = []
    for (arm, rev, role, wait), rows in sorted(groups.items()):
        fields = list(rows[0])
        sums = {}
        for field in fields[fields.index("wait") + 1:]:
            values = [r[field] for r in rows if r[field] != "na"]
            require(len(values) in (0, len(rows)), f"{name} mixed availability for {field}")
            sums[field] = sum(map(int, values)) if values else "na"
        counts.append(dict(arm=arm, revision=rev, role=role, wait=wait, n=len(rows), **sums))
    repeats = {"release": 1, "parent": 4, "pairs": 8}[name]
    for row in counts:
        n = repeats * (len(runs) if row["arm"] == "AB" else 1)
        require(row["n"] == n, f"{name} trial count mismatch for {row}")
    require(len(counts) == (12 if pairs else 48), f"{name} missing lanes")
    write_csv(out / f"{name}-trials.csv", trials)
    write_csv(out / f"{name}-counts.csv", counts)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("launch_full", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    verify_archives(args.launch_full)
    out = args.output
    out.mkdir(parents=True, exist_ok=False)
    binaries = {}
    review(out, "release", args.launch_full, "2c6a12f", "91575ab", ["ab1-5c527697ee27"],
           "ab1-88d46ff76124", (3039, 2877, 3029), binaries)
    checked(out / "release.md", "e1c68b580111aa56f4cf930f0a1e89e26a2286de76d92f2317879bbc09438357")
    review(out, "parent", COOLDOWN, "7bde7bf", "91575ab", ["ab1-b8a3d64f68bf", "ab1-96be3a1d5efa"],
           "ab1-7fafbc6aca05", (156, 153, 156), binaries)
    review(out, "pairs", PAIRS, "1b5a9fc", "3ffd508",
           ["ab1-6795d08afda2", "ab1-a8a4a20e1b39", "ab1-ef6a17df0cb3", "ab1-b4080df6d0ce"],
           "ab1-d281a89250e8", (49, 49, 49), binaries)
    require(binaries["7bde7bf"] == binaries["3ffd508"], "waypoint parent binary mismatch")
    for left, right in [("9ad144b", "2c6a12f"), ("3ffd508", "7bde7bf"), ("91575ab", "cfe2799")]:
        require(git(left + ":addons") == git(right + ":addons"), f"addon drift {left} vs {right}")
    (out / "binaries.json").write_text(json.dumps(binaries, indent=2, sort_keys=True) + "\n")


if __name__ == "__main__":
    main()
