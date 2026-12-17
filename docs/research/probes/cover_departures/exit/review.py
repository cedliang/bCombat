"""Check a perception read against the next release and the subsequent trip."""
import json
import sys
from collections import Counter
from pathlib import Path

from probe import inputs, launch
from journal import Mission, check
from measure import cycles


def available(data):
    return bool(data and data[3] and data[6])


def panel(folder):
    digest = launch.digest(inputs())
    seen = set()
    for batch in sorted(p.parent for p in Path(folder).glob("*/plan.json")):
        planned = json.loads((batch / "plan.json").read_text())
        check(len(planned) == 4 and {r["run"] for r in planned} ==
              {p.stem for p in batch.glob("*.rpt")}, "incomplete batch")
        for spec in planned:
            mission = Mission(batch / (spec["run"] + ".rpt"))
            check(mission.fixture == digest and mission.case == "free" and not mission.control,
                  "unexpected condition")
            key = mission.opening, mission.rep
            check(key not in seen, "duplicate assignment")
            seen.add(key)
            reads = {}
            for a, b in zip(mission.events, mission.events[1:]):
                if a.kind == "opportunity":
                    check(b.phase == "released" and a.i == b.i and a.t == b.t
                          and a.data[-1] == b.frame, "unmatched timing")
                    check((a.i, a.t) not in reads, "duplicate read")
                    reads[a.i, a.t] = a.data
            releases = list(cycles(mission))
            print(mission.run, "lower" if mission.opening else "higher", len(releases), "releases")
            for row in releases:
                (focus, old), _, stance, _ = reads[row["i"], row["at"]]
                again = bool(row["renewed"] and row["nextClaim"] and row["trigger"] == "incoming fire")
                yield row["reason"], again, {
                    "focus": bool(focus), "anchor": bool(focus and focus[3]),
                    "clear": available(focus), "rise": available(focus) and focus[6] == "Up" and stance != "STAND",
                    "view": bool(focus and focus[3] and focus[5] > .5),
                    "precise": available(focus) and focus[7],
                    "old": bool(old and old[3]), "oldClear": available(old),
                    "noSightOrHit": not row["everSeen"] and not row["linked"],
                }
    check(seen == {(lower, n) for lower in (False, True) for n in range(1, 5)}, "incomplete panel")


def report(rows):
    for why in ("all", "threat lost", "max hold reached"):
        for renewed in (False, True):
            keep = [r for r in rows if (not renewed or r[1]) and (why == "all" or r[0] == why)]
            sums = Counter()
            for row in keep:
                sums.update(row[2])
            print(why, "cycle" if renewed else "all", len(keep), dict(sums))


if __name__ == "__main__":
    report(list(panel(sys.argv[1])))
