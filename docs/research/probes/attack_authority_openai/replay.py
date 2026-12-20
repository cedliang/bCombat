"""Rebuild all measurement tables plus the offline index from archived inputs."""

import argparse
import json
from pathlib import Path
import subprocess
import sys

HERE = Path(__file__).resolve().parent
GROUPS = {
    "calibration": ["77ffb509e6", "f1b3453618", "18fb27119f", "08cc4d9da0", "3cab64a76a"],
    "controls": ["1a79cebf02", "81e293cf6d", "a520ecab00", "18a3d74a8f", "d607e591cd", "e3206211c4"],
    "field": ["fb04f159e3", "7ebf6cef66"],
}


def run(program, *args):
    subprocess.run([sys.executable, "-B", HERE / program, *args], check=True)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("source", type=Path)
    p.add_argument("out", type=Path)
    args = p.parse_args()
    source, out = args.source, args.out
    tables = out / "tables"
    groups = {k: [source / name for name in names] for k, names in GROUPS.items()}
    out.mkdir(exist_ok=True, parents=True)
    ledger = []
    for key, folders in groups.items():
        for folder in folders:
            entries = json.loads((folder / "plan.json").read_text())
            assert len(entries) == len(list(folder.glob("*.rpt")))
            ledger.append(
                dict(
                    set=folder.name,
                    panel=key,
                    missions=len(entries),
                    fixture=entries[0]["fixture"],
                    launch=entries[0]["command"],
                )
            )
    (out / "ledger.json").write_text(json.dumps(ledger, indent=2) + "\n")
    run("check.py", *groups["calibration"])
    run("controls.py", tables, *groups["controls"])
    run("measure.py", tables, *groups["field"])
    run("view.py", out, *groups["field"])
    run(
        HERE.parents[3] / "tools" / "analyze_benchmarks.py",
        source / "bench" / "ab1-a105a69fe32c",
        "--json",
        out / "noise.json",
        "--report",
        out / "noise.md",
    )


if __name__ == "__main__":
    main()
