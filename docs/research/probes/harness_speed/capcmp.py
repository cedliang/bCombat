"""Compare one build comparison across two frame caps on the broken-ground 24 against 24 panel, mission pair by pair.

usage: python3 -I capcmp.py A=RUN_DIR[,RUN_DIR] B=RUN_DIR[,RUN_DIR] [--level NAME=RUN_DIR[,RUN_DIR] ...] [--json OUT]

A and B are two arms of the same base/head comparison, for example 30=... and 60=.... For every measure the script
prints base and head per arm, the paired difference with its standard error and signs, and the difference between the two
arms' paired differences with a two-sided permutation p over whole mission pairs. It then compares each build's own
level between the arms. --level adds same-build runs to an arm's head level only (the head build must be the same).
Measures come from ../larger_fights_baseline/recount.py, read from the raw logs. Sustained stops come from rows.csv.
The deciding measures were fixed before the first same-batch run: leader stall seconds, and the leader still on MOVE
without a task after 90 s. Both exist for every mission. The late-phase share exists only where six defenders were left.
"""
import argparse
import csv
import importlib.util
import json
import random
import statistics as st
from pathlib import Path

spec = importlib.util.spec_from_file_location(
    "recount", Path(__file__).resolve().parent.parent / "larger_fights_baseline" / "recount.py")
recount = importlib.util.module_from_spec(spec)
spec.loader.exec_module(recount)

DECIDING = ("stall_s_all", "lead90_free_still")
SHOW = DECIDING + ("late_leader_free", "late_move_free", "free_still_90", "still", "still_move_free", "still_hold",
                   "aSustStp", "fwd_speed", "aAlive", "dAlive", "first_late", "moving_90")
MEASURE = {k: f for k, _, f in recount.MEASURES}
ROWS = ("aSustStp", "aAlive", "dAlive")


def rows_metrics(run):
    out = {}
    with (run / "rows.csv").open() as f:
        for r in csv.DictReader(f):
            out[(r["scenario"], r["rep"], r["build"])] = {k: float(r[k]) for k in ROWS if r.get(k)}
    return out


def load(run):
    rows = rows_metrics(run)
    pairs = []
    for idx, scenario, rep in recount.missions_of(run):
        p = {"run": run.name, "pair": idx, "scenario": scenario, "rep": rep}
        for build in ("base", "head"):
            m = recount.mission(run / f"{build}-s{idx}.log")
            p[build] = {k: MEASURE[k](m) for k in SHOW if k in MEASURE}
            p[build].update(rows.get((scenario, str(rep), build), {}))
            p[build]["episodes"] = m["stalls_all"]
        pairs.append(p)
    return pairs


def diffs(pairs, k):
    return [p["head"][k] - p["base"][k] for p in pairs if p["head"].get(k) is not None and p["base"].get(k) is not None]


def level(pairs, build, k):
    return [p[build][k] for p in pairs if p[build].get(k) is not None]


def se(x):
    return st.stdev(x) / len(x) ** 0.5 if len(x) > 1 else float("nan")


def permutation(a, b, n=50000):
    obs = st.mean(b) - st.mean(a)
    pool, k, hits = a + b, len(a), 0
    rng = random.Random(1)
    for _ in range(n):
        rng.shuffle(pool)
        hits += abs(st.mean(pool[k:]) - st.mean(pool[:k])) >= abs(obs) - 1e-12
    return obs, (hits + 1) / (n + 1)


def signs(x):
    return f"{sum(d < 0 for d in x)}/{sum(d == 0 for d in x)}/{sum(d > 0 for d in x)}"


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("arms", nargs=2)
    ap.add_argument("--level", action="append", default=[])
    ap.add_argument("--json", type=Path)
    args = ap.parse_args()
    split = lambda s: (s.split("=", 1)[0], [Path(x) for x in s.split("=", 1)[1].split(",")])
    arms = {name: [p for run in runs for p in load(run)] for name, runs in map(split, args.arms)}
    extra = {name: [p for run in runs for p in load(run)] for name, runs in map(split, args.level)}
    (a, pa), (b, pb) = arms.items()
    for name, pairs in arms.items():
        print(f"== arm {name}: {len(pairs)} mission pairs, base / head")
        for p in pairs:
            print(f"  {p['run'][-6:]}:s{p['pair']}:{p['scenario'][-1]} " + "  ".join(
                f"{k} {recount.fmt(p['base'].get(k), 2)}/{recount.fmt(p['head'].get(k), 2)}"
                for k in ("stall_s_all", "lead90_free_still", "late_leader_free", "still_hold", "aSustStp")))
    print("\n== paired difference per arm (mean, standard error, pairs lower/equal/higher) and between arms")
    for k in SHOW:
        cells = []
        for name, pairs in arms.items():
            d = diffs(pairs, k)
            cells.append(f"{name}: {st.mean(level(pairs, 'base', k)):.3f}/{st.mean(level(pairs, 'head', k)):.3f} "
                         f"{st.mean(d):+.3f} se {se(d):.3f} {signs(d)}")
        o, p = permutation(diffs(pa, k), diffs(pb, k))
        print(f"  {'*' if k in DECIDING else ' '}{k:18} " + "  |  ".join(cells) + f"  |  {b}-{a} {o:+.3f} p={p:.3f}")
    print("\n== each build's own level, arm against arm (missions)")
    for k in SHOW:
        base = [level(pairs, "base", k) for pairs in arms.values()]
        head = [level(arms[n], "head", k) + (level(extra[n], "base", k) + level(extra[n], "head", k) if n in extra else [])
                for n in arms]
        text = []
        for label, (x, y) in (("base", base), ("head", head)):
            o, p = permutation(x, y)
            text.append(f"{label} {st.mean(x):.3f} (n{len(x)}) -> {st.mean(y):.3f} (n{len(y)}) {o:+.3f} p={p:.3f}")
        print(f"  {'*' if k in DECIDING else ' '}{k:18} " + "  |  ".join(text))
    if args.json:
        args.json.write_text(json.dumps({"arms": arms, "level": extra}, indent=1) + "\n")


if __name__ == "__main__":
    main()
