"""Use the stock archive tool for small, portable selections alongside the original data."""
import argparse
import csv
import json
from pathlib import Path

from audit import check
from run import PINS
import archive_benchmarks as archive


def export(source, target):
    with (source / "tables/ledger.csv").open() as f:
        inputs = {r["label"]: source / r["area"] / r["run"] for r in csv.DictReader(f)
                  if r["area"] in ("runs", "prior/runs")}
    # Only the destination changes. The standard writer checks the originals,
    # membership of A/A controls and a second read of every copied file.
    archive.ROOT = target
    for group in json.loads((source / "guide.json").read_text())["selections"]:
        base, name = group["base"], group["name"]
        comparisons = [inputs[k] for k in group["pairs"]]
        controls = [inputs[k] for k in group["controls"]]
        archive.main([name, *map(str, comparisons), "--baseline", PINS[base],
                      "--purpose", group["purpose"], "--reference", "docs/research/cover_policy.md",
                      *(item for p in controls for item in ("--noise", str(p)))])
        index = json.loads((target / name / "index.json").read_text())
        check({r["id"] for r in index["runs"]} == {p.name for p in comparisons + controls}, name)
        check(all(r["health"] == "ok" and not r["excluded"] for r in index["runs"]), name)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    export(args.archive.resolve(), args.output.resolve())
