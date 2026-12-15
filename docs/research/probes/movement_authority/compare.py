"""Compare only trials with a real native leg. Keep zero-qualified missions and unmatched sites."""
import argparse
from collections import Counter, defaultdict
from pathlib import Path
from statistics import median

from summarize import Mission, require
from attack import travel


def pair(left, right):
    return [(left[k], right[k]) for k in sorted(left.keys() & right.keys())]


def differences(rows):
    a, b = 0, 0
    for x, y in rows:
        a += x["arrival"] and not y["arrival"]
        b += y["arrival"] and not x["arrival"]
    return dict(sites=len(rows), same_role=sum(x["role"] == y["role"] for x,y in rows),
                both=sum(x["arrival"] and y["arrival"] for x,y in rows), left_only=a, right_only=b,
                neither=sum(not x["arrival"] and not y["arrival"] for x,y in rows))


def outcome(rows):
    launched = [r for r in rows if r["launched"]]
    return dict(eligible=len(rows), admitted=sum(r["accepted"] for r in rows),
                started=len(launched), arrived=sum(r["arrival"] for r in rows),
                active_visit=sum(r["visit"] for r in rows), visit21=sum(r["visit21"] for r in rows),
                lost5=sum(r["lost5"] for r in rows), pull=sum(r["afterApproach"] for r in rows),
                ms=median(r["delay"] for r in launched) if launched else "-")


def compare(paths):
    panels = defaultdict(dict)
    runs = set()
    observers = set()
    for path in paths:
        m = Mission(path)
        observers.add(m.formation_task)
        require(len(observers)==1, "compare original and quieter captures separately")
        require(m.case in ("march", "still"), "expected march or still")
        selected = panels[m.case, m.light]
        key = (m.cycle, m.arm)
        require(key not in selected and m.run not in runs, f"duplicate {m.case} {key}")
        runs.add(m.run)
        selected[key] = {r["key"]: r for r in travel(m)}
        require(len(selected[key]) + len(m.by["miss"]) == 9, "site denominator")
    return panels


def show(case, observation, panel):
    print(case, ["full", "light"][observation])
    cycles = sorted({c for c, _ in panel})
    require(all((c, arm) in panel for c in cycles for arm in ("base", "guard")), "missing build")
    for arm in ("base", "guard"):
        mission = [list(panel[c, arm].values()) for c in cycles]
        rows = [r for sub in mission for r in sub]
        print(arm, 9*len(cycles), "sites", outcome(rows))
        print("cycle:arrival/eligible", " ".join(f"{c}:{sum(r['arrival'] for r in sub)}/{len(sub)}"
                                               for c, sub in zip(cycles, mission)))
        print("failures", dict(Counter(r["reason"] for r in rows if not r["arrival"])))
        if not observation:
            print("issue command, method, suspendable, point immediately adopted",
                  dict(Counter((r["issueCmd"],r["method"],r["canSuspend"],r["immediateMatch"]) for r in rows)))
            print("lost 5m with point, arrived", dict(Counter((r["matched5"],r["arrival"]) for r in rows)))
    ab = [p for c in cycles for p in pair(panel[c, "base"], panel[c, "guard"])]
    print("base vs guard, joint sites", differences(ab))
    print("joint sites, same role", differences([(a,b) for a,b in ab if a["role"] == b["role"]]))
    print("on joint sites", *(outcome([p[j] for p in ab]) for j in (0,1)))
    # Same direction and build, non-overlapping repeats. Never pair a site to itself.
    for arm in ("base", "guard"):
        checks = []
        for parity in (0,1):
            same = [c for c in cycles if c % 2 == parity]
            for x,y in zip(same[::2], same[1::2]):
                checks += pair(panel[x,arm], panel[y,arm])
        print(arm, "same build", differences(checks))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("logs", type=Path, nargs="+")
    panels = compare(parser.parse_args().logs)
    for (case, light), panel in sorted(panels.items()):
        show(case, light, panel)
        if light and (case, 0) in panels:
            for arm in ("base", "guard"):
                full = panels[case, 0]
                both = [p for key in sorted(panel.keys() & full.keys()) if key[1] == arm
                        for p in pair(full[key], panel[key])]
                print(arm, "full vs light", differences(both))


if __name__ == "__main__":
    main()
