"""Run the repository analyzer per fixture, retaining every A/A and reversed assignment."""
import argparse
from collections import defaultdict
import json
from pathlib import Path
import subprocess
import sys

from audit import check, HERE
import run

# When both builds have controls, keep one consistent orientation.
ORDER = "B A D C E H G DE CE DH D2 G2 DEH CEH".split()


def review(output, paths, pins):
    output.mkdir(parents=True)
    rows = defaultdict(list)
    labels = {sha: name for name, sha in run.PINS.items()}
    cases = {}
    for path in sorted(paths):
        m = run.runner.artifacts.read_manifest(path)["metadata"]
        key = m["mission_sha256"]
        pair = []
        for b in m["builds"].values():
            label = labels[b["revision"]]
            check([b["mod_sha256"], b["pbo_sha256"]] == pins["builds"][label], path, label, "identity")
            pair.append(label)
        rows[key, *sorted(pair)].append(path)
        cases[path] = set(m["scenarios"])
    for (digest, a, b), runs in sorted(rows.items()):
        if a == b:
            continue
        scenarios = set.union(*(cases[r] for r in runs))
        def noise(label):
            return [r for r in rows.get((digest, label, label), []) if scenarios & cases[r]]
        def key(label):
            controls = set().union(*(cases[r] for r in noise(label)))
            return -len(scenarios & controls), ORDER.index(label) if label in ORDER else len(ORDER)
        base, head = sorted([a, b], key=key)
        controls = noise(base)
        panel = pins["missions"][digest]["panel"]
        name = f"{panel}-{digest[:7]}-{base}-{head}"
        cmd = [sys.executable, "-B", run.ROOT / "tools/analyze_benchmarks.py", *runs,
               "--baseline", run.PINS[base], "--report", output / (name + ".md"),
               "--json", output / (name + ".json")]
        for path in controls:
            cmd.extend(["--noise", path])
        with (output / (name + ".log")).open("x") as f:
            subprocess.run(cmd, stdout=f, check=True)
        report = json.loads((output / (name + ".json")).read_text())
        check(all(not r["excluded"] and r["health"] == "ok" for r in report["runs"]), name)
        cmp, = report["comparisons"]
        check(set(cmp["runs"]) == {r.name for r in runs}, name, "missing comparisons")
        check(set(report["references"]["runs"]) == {r.name for r in controls}, name, "missing controls")
        measures = cmp["metrics"]
        print(name, len(runs), "runs", len(controls), "controls", len(measures), "metrics",
              sum(bool(m["estimate"] and m["estimate"]["value_runs"]) for m in measures), "measured",
              sum(bool(m["reference"]) for m in measures), "with A/A")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("output", type=Path)
    p.add_argument("runs", type=Path, nargs="+")
    a = p.parse_args()
    review(a.output, a.runs, json.loads((HERE / "pins.json").read_text()))
