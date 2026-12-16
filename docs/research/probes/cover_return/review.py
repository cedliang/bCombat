"""Orient the stock analyzer by baseline. Keep mission digests and A/A arms distinct."""
import argparse
import json
from pathlib import Path
import subprocess
import sys
from collections import defaultdict

from read import BUILDS, MISSIONS, ROOT, check, read_manifest


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("output", type=Path)
    p.add_argument("runs", type=Path, nargs="+")
    args = p.parse_args()
    groups = defaultdict(list)
    for path in sorted(args.runs):
        meta = read_manifest(path)["metadata"]
        pair = sorted(BUILDS[b["mod_sha256"]][0] for b in meta["builds"].values())
        groups[MISSIONS[meta["mission_sha256"]], *pair].append(path)
    args.output.mkdir(parents=True)
    for (panel, a, b), runs in groups.items():
        if a == b:
            continue
        base = "parent" if "parent" in (a, b) else "merged"
        noise = groups.get((panel, base, base), [])
        check(noise, f"Missing {panel} {base} A/A")
        name = f"{panel}-{a}-{b}"
        command = [sys.executable, "-B", ROOT/"tools/analyze_benchmarks.py", *runs,
                   "--baseline", "7bde7bf" if base == "parent" else "cfe2799",
                   "--report", args.output/f"{name}.md", "--json", args.output/f"{name}.json"]
        for path in noise:
            command.extend(["--noise",path])
        with (args.output/f"{name}.log").open("x") as log:
            subprocess.run(command, stdout=log, check=True)
        report = json.loads((args.output/f"{name}.json").read_text())
        check(all(not r["excluded"] and r["health"] == "ok" for r in report["runs"]), name)
        comparison, = report["comparisons"]
        metrics = comparison["metrics"]
        check(set(comparison["runs"]) == {r.name for r in runs}, name)
        check(set(report["references"]["runs"]) == {r.name for r in noise}, name)
        check(all(m["estimate"] and m["reference"] for m in metrics), f"{name} coverage")
        print(name, len(metrics), "comparable with controls,",
              sum(bool(m["estimate"]["value_runs"]) for m in metrics), "measured")


if __name__ == "__main__":
    main()
