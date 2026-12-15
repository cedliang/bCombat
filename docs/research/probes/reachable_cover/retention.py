"""Check protection away from the goal at timeout and new proximity after release."""
import argparse
from collections import Counter
from math import dist
from pathlib import Path

from evidence import one, require
from measure import checked, first, paths_from, write_table
from read_burst import collect


def timeouts(meta, data):
    zero = one(data, "burst")[1]
    for subject in collect(meta, data):
        if not subject["timeout"]:
            continue
        actor = subject["id"]
        rows = [r for r in data if r[1] == actor]
        events = [r[2] for r in rows if r[0] == "owner"]
        report = first(events, lambda r: r[2] == "abandoned" and r[5] == "timed out")
        release = first(events, lambda r: r[2] == "released")
        goal = first(rows, lambda r: r[0] == "choose")[19]
        require(report and goal, "missing timeout or choice")
        seq = [r for r in rows if r[0] == "feet" and r[2] < 14]
        sample = first(seq, lambda s: zero + s[2] >= report[0])
        gap = lambda s: dist(s[3][:2], goal[:2])
        near = first(seq, lambda s: s[5] and gap(s) <= 2.2)
        yield dict(run=meta["run"], scene=meta["params"][1], actor=actor, arm=subject["arm"],
                   report=subject["reportTime"], release=subject["release"],
                   screenAt=subject["screenedAtReport"], gap=gap(sample) if sample else None,
                   firstNear=near[2] if near else None,
                   onlyAfter=int(bool(near and release and zero + near[2] > release[0])),
                   sustained=subject["sustain"], finalNear=subject["final"], finalBody=subject["body"])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("inputs", type=Path, nargs="+")
    args = parser.parse_args()
    cases, seen = [], set()
    for path in paths_from(args.inputs):
        meta, data = checked(path)
        scene = meta["params"][1]
        if scene not in ("group", "groupReverse"):
            continue
        key = scene, meta["params"][3]
        require(key not in seen, "duplicate observation")
        seen.add(key)
        cases.extend(timeouts(meta, data))
    require(seen, "no group missions")
    write_table(args.out, cases)
    print("Missions", len(seen), "timeouts", len(cases), "by arm", dict(Counter(r["arm"] for r in cases)))
    print("Screened at report beyond 2.2 m", sum(r["screenAt"] == 1 and r["gap"] > 2.2 for r in cases))
    for metric in ("screenAt", "onlyAfter", "sustained", "finalNear", "finalBody"):
        values = [c[metric] for c in cases if c[metric] is not None]
        print(metric, sum(values), "of", len(values))


if __name__ == "__main__":
    main()
