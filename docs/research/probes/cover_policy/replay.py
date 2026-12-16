"""Rebuild and compare the delivered evidence offline in a new directory, without starting Arma."""
import argparse
import json
from pathlib import Path
import subprocess
import sys

from audit import HERE, check
from run import ROOT, BASE, STUDY

# Each requirement specifies actual, original console and RPT receipts.
TESTS = ("--require", "F", "play_fast", "--require", "Pair", "pair_checked",
         "--require", "Turn2", "turn_order", "--require", "Guarded", "guarded",
         "--retest", "Combined", "combined", "combined_sides", "reverse",
         "--require", "Recovery", "recovery_final")


def step(name, *args):
    print("Rebuilding", name, flush=True)
    subprocess.run([sys.executable, "-B", HERE / (name + ".py"), *args], cwd=ROOT, check=True)


def tables(d, destination, runs):
    path = destination / "tables"
    step("read", path, *runs)
    step("compare", path)
    step("stock", d/"launch", path)
    step("transfers", d, path)
    step("runtime", d, path)
    step("holdover", d, path)
    for name in ("signals","offers","incidence","renewals","journeys","carriers","holds"):
        step(name, path)
    step("ledger", d, path)
    step("encounters", path)
    step("cohort", path)
    step("qualification", d, path, *TESTS)
    step("lanes", d, path)


def publications(d, destination, runs):
    path = destination / "tables"
    step("misses", path, destination/"orders.html")
    step("workers", path/"contact_missions.csv", destination/"workers.html")
    step("review", destination/"comparisons/final", *runs)
    step("traces", path/"members.csv", destination/"paths", *runs)
    step("exports", d, destination/"collections")
    # Render the original index using the verified inputs and its original links.
    step("index", d, destination/"index.html")


def replay(d, dest):
    meta = json.loads((d/"manifest.json").read_text())
    rev = subprocess.check_output(["git","rev-parse","HEAD"],cwd=ROOT,text=True).strip()
    check((rev,BASE,STUDY)==tuple(meta[k] for k in ("research","baseline","historical")), "wrong revision")
    check(not subprocess.check_output(["git","status","--porcelain","-uall"],cwd=ROOT),"use a clean research tree")
    subprocess.run(["git","diff","--exit-code",BASE,"--","addons","tools",".hemtt","docs/workpad",
                    "docs/decision_roadmap.md"],cwd=ROOT,check=True)
    check(not dest.is_relative_to(d) and not dest.exists(), "use a new destination outside the archive")
    step("seal", d)
    dest.mkdir(parents=True)
    runs = [p for folder in ("prior/runs","runs") for p in sorted((d/folder).glob("ab1-*"))]

    def compare(*parts):
        for part in parts:
            subprocess.run(["diff","-qr",d/part,dest/part],check=True)
            print("Identical",part,flush=True)

    step("check", d)
    step("rehearsals", d)
    step("rebuild","--all-builds",*runs)
    labels = [m["label"] for m in json.loads((d/"builds/play.json").read_text())]
    step("play",dest/"builds",*labels)
    patches = json.loads((d/"diffs/index.json").read_text())
    step("patches",dest/"diffs",*(v for m in patches for v in ("--compare",m["base"],m["result"])))
    step("observe","--export",dest/"observation")
    step("observe","--town","--export",dest/"patrol")
    compare("builds","diffs","observation","patrol")
    tables(d,dest,runs)
    compare("tables")
    publications(d,dest,runs)
    compare("comparisons/final","paths","collections","index.html","orders.html","workers.html")
    print("Replay complete at",rev)


if __name__ == "__main__":
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("archive",type=Path)
    cli.add_argument("destination",type=Path)
    args = cli.parse_args()
    replay(args.archive.resolve(), args.destination.resolve())
