"""Count what each judge of orders.sqf made of the plan change and of real orders.

    python3 orders.py LOG... [--misses]

A lane counts when both men started, and with a real order when that came at least 0.15 s before the follower's run ended.
"Before" are lanes in which the judge had taken the plan change for an order already, so the real one no longer mattered.
"""
import collections
import json
import re
import sys

JUDGES = {"bare": ["guard", "reading", "cleared"], "own": ["guard", "kept"]}
SQUAD = {"waypoint added", "waypoint moved"}


def lanes(paths):
    for path in paths:
        text = open(path, errors="replace").read()
        meta = json.loads(text.split("\n", 1)[0])
        options = dict(re.findall(r"LR_(\w+)='?(\w+)'?;", meta["set"]))
        for line in re.findall(r"\[MS\] LANE\|(.*)", text):
            row = dict(part.split("=", 1) for part in line.rstrip().rstrip('"').split("|"))
            for key in ("guard", "reading", "cleared", "kept", "end", "was"):
                row[key] = json.loads(row[key])
            row.update(options, fps=meta["fps"], hc=meta["hc"], file=path)
            row["given"] = float(row["given"])
            yield row


def main():
    paths = [a for a in sys.argv[1:] if not a.startswith("--")]
    rows = list(lanes(paths))
    bad = collections.Counter(r["bad"] for r in rows if r["bad"])
    rows = [r for r in rows if not r["bad"] and r["end"]]
    print(f"{len(rows)} lanes counted, {sum(bad.values())} did not start: {dict(bad)}\n")
    late = lambda r: r["order"] != "none" and not 0 <= r["given"] < r["end"][1] - 0.15
    print("orders that came too late to count:", sum(map(late, rows)), "\n")
    rows = [r for r in rows if not late(r)]
    for way, judges in JUDGES.items():
        print(f"== {way}: no order given. Taken for an order (of all lanes)")
        for squad in ("march", "halt"):
            for leader in ("stays", "runs", "walks"):
                for short in ("0", "1"):
                    if leader == "stays" and short == "1":
                        continue
                    sel = [r for r in rows if r["way"] == way and r["squad"] == squad and r["leader"] == leader and r["order"] == "none"
                           and (leader == "stays" or r["short"] == short)]
                    if sel:
                        print(f"  {squad:6} leader {leader:6}{' short way' if short == '1' else '':10} " + "  ".join(f"{j} {sum(bool(r[j]) for r in sel)}/{len(sel)}" for j in judges))
        for title, picked in (("the leader leaves", ("runs", "walks")), ("the leader stays, as with any first run today", ("stays",))):
            print(f"== {way}: a real order given, {title}. Missed until the run ended / before / of all lanes, slowest answer in seconds")
            total = {j: [0, 0, 0] for j in judges}
            for squad in ("march", "halt"):
                for order in sorted({r["order"] for r in rows} - {"none"}, key=lambda o: (o in SQUAD, o)):
                    sel = [r for r in rows if r["way"] == way and r["squad"] == squad and r["order"] == order and r["leader"] in picked]
                    if not sel:
                        continue
                    out = []
                    for j in judges:
                        early = sum(bool(r[j]) and r[j][1] < r["given"] - 0.001 for r in sel)
                        seen = [r[j][1] - r["given"] for r in sel if r[j] and r[j][1] >= r["given"] - 0.001]
                        missed = len(sel) - early - len(seen)
                        if order not in SQUAD:
                            total[j] = [a + b for a, b in zip(total[j], (missed, early, len(sel)))]
                        out.append(f"{j} {missed}/{early}/{len(sel)}" + (f" ({max(seen):.2f})" if seen else ""))
                    print(f"  {squad:6} {order:22} " + "  ".join(out))
            print("  all but the squad's waypoints  " + "  ".join(f"{j} {'/'.join(map(str, t))}" for j, t in total.items()))
        print()
    if "--misses" in sys.argv:
        for r in rows:
            judge = JUDGES[r["way"]][-1]
            if (r["order"] == "none") == bool(r[judge]) and r["order"] not in SQUAD:
                print({k: r[k] for k in ("n", "way", "leader", "order", "given", judge, "end", "mood", "squad", "when", "fps", "hc", "file")})


if __name__ == "__main__":
    main()
