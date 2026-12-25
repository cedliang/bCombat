"""Runs to cover in the ambush of the moving start: who replaces the order of a run that is called off, and what follows.

    python3 -I docs/research/probes/called_off/ambush.py DIR [DIR ...] [--arm walk|new|both]

DIR holds the logs of docs/research/probes/moving_start/fights/run.py. In a mission of two arms every second squad is the
control, and that is what is read by default. The squad's leader is soldier 0: "fell" is his death. Who leads after him
is not in the logs, so "leader dead" means that the first leader is dead, not that nobody leads yet.
"""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
from statistics import mean, median
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "moving_start" / "fights"))
import read as F  # noqa: E402

REPLACED = "abandoned: order replaced"


def table(title, head, rows):
    F.table(title, head, rows)


def load(folder, arm):
    events = {}
    for path in Path(folder).glob("*.rpt"):
        lines = path.read_text(errors="replace").splitlines()
        e = events[json.loads(lines[0])["mission"]] = defaultdict(list)
        for line in lines:
            if "[MS] E " in line:
                field, who, what, times = line.split("[MS] E ")[1].split()
                e[field, who, what] += [float(x) for x in times.split(",")]
    n, out = 0, []
    for meta, _, requests in F.missions(folder, None):
        if not meta["ok"] or meta["stuck"]:
            continue
        n += 1
        for r in requests:
            control = (int(r["field"]) + meta["mission"]) % 2 == 0
            if not r["order"] or arm != "both" and control != (arm == "walk"):
                continue
            e = events[meta["mission"]]
            r["z"], r["over"] = r["t"] + r["endT"], meta["window"]
            r["death"] = min(e[r["field"], r["who"], "death"], default=None)
            r["fell"] = min(e[r["field"], "0", "death"], default=999)
            r["taken"] = [h - r["z"] for h in e[r["field"], r["who"], "taken"]]
            out.append(r)
    return n, out


def share(values):
    v = list(values)
    return f"{100 * mean(v):.0f}%" if v else "-"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("dirs", nargs="+")
    parser.add_argument("--arm", choices=("walk", "new", "both"), default="walk")
    args = parser.parse_args()
    count, runs = 0, []
    for d in args.dirs:
        n, some = load(d, args.arm)
        count, runs = count + n, runs + some
    print(f"{count} missions, {len(runs)} runs with an order")
    ends = Counter(r["end"] for r in runs)
    table("How the runs end", ["End", "All", "First order a hop", "First order a walk"],
          [[k, F.share(v, len(runs))] + [F.share(sum(r["end"] == k for r in s), len(s)) for s in ([r for r in runs if (r["order"] == "direct hop") == h] for h in (True, False))]
           for k, v in ends.most_common() if v >= 5])

    dead = lambda s: share(r["death"] is not None and r["death"] - r["z"] <= 10 for r in s if r["z"] + 10 <= r["over"])
    hits = lambda s: f"{mean(sum(0 < h <= 10 for h in r['taken']) for r in s if r['z'] + 10 <= r['over']):.2f}"
    off = [r for r in runs if r["end"] == REPLACED]
    held = [r for r in runs if r["end"] == "holding"]
    near = lambda r: r["endD"] <= 1.5
    row = lambda n, s: [n, len(s), f"{median(r['endT'] for r in s):.1f}", f"{median(r['endD'] for r in s):.1f}", share(r["fell"] <= r["z"] for r in s),
                        share(0 <= r["z"] - r["fell"] <= 3 for r in s), hits(s), dead(s)] if s else [n, 0] + ["-"] * 6
    table("Order replaced", ["Run", "Runs", "After, s", "Left, m", "Leader dead", "Fell in the last 3 s", "Hits in 10 s", "Dead in 10 s"],
          [row("holds", held), row("holds, leader alive", [r for r in held if r["fell"] > r["z"]]), row("holds, leader dead", [r for r in held if r["fell"] <= r["z"]]),
           row("replaced", off), row("replaced, within 1.5 m", [r for r in off if near(r)]), row("replaced, farther", [r for r in off if not near(r)])])

    # What a hop in place of the order would have needed.
    first = lambda r: "hop" if r["order"] == "direct hop" else F.group(r)
    when = lambda r: "leader dead at the order" if r["fell"] <= r["t"] + r["orderT"] else "leader fell on the way" if r["fell"] <= r["z"] else "leader alive to the end"
    kinds = [k for k, _ in Counter(first(r) for r in off).most_common()]
    table("The replaced runs: first order, and when the leader fell", ["First order", "Runs", "Leader dead at the order", "Fell on the way", "Alive to the end", "Ended within 1.5 m"],
          [[k, len(s)] + [sum(when(r) == w for r in s) for w in ("leader dead at the order", "leader fell on the way", "leader alive to the end")] + [sum(map(near, s))]
           for k in kinds + ["all"] for s in [[r for r in off if k in ("all", first(r))]]])
    table("All runs by the leader at the order", ["", "Runs", "Holds", "Order replaced", "Dead"],
          [[f"{w}, {n}", len(s), share(r["end"] == "holding" for r in s), share(r["end"] == REPLACED for r in s), share(r["end"] == "dead" for r in s)]
           for w, late in (("leader alive", False), ("leader dead", True)) for n, hop in (("hop", True), ("walk", False))
           for s in [[r for r in runs if (r["fell"] <= r["t"] + r["orderT"]) == late and (r["order"] == "direct hop") == hop]] if s])

    kinds = [("hop, stood still", True, False), ("walk, stood still", False, False), ("walk, was moving", False, True)]
    until = lambda r: r["two"] if r["two"] >= 0 else r["endT"]
    table("The wait: seconds until 2 m nearer or the end of the run, cover 3 m off or more", ["First order", "Runs", "Order out, s"] + F.PHASES + ["All"],
          [[n, len(s), f"{median(r['orderT'] for r in s):.2f}"] + [f"{mean(F.phases(r, until(r))[k] for r in s):.2f}" for k in F.PHASES] + [f"{mean(sum(F.phases(r, until(r)).values()) for r in s):.2f}"]
           for n, hop, moving in kinds for s in [[r for r in runs if (r["order"] == "direct hop") == hop and r["moving"] == moving and r["d0"] >= 3]] if s])


if __name__ == "__main__":
    main()
