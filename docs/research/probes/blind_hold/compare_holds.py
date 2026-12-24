"""Holds in cover of one teamfight run, base against head: what a soldier without a view got out of his cover.

    python3 docs/research/probes/blind_hold/compare_holds.py RUN_DIR [RUN_DIR ...]

RUN_DIR is a run of `tools/run_tests.py ab` over the teamfights. Holds, sightings and hits are read as in
../holds_and_places/held_holds.py. A voluntary look is the decision log's "look ended" line, which says when it was chosen
and how long he took to rise, to reach the pose and to see the enemy.

Every figure is worked out per fight and given as the mean over fights, with the standard error of the difference between
the paired fights. "na" where a side has no case. Reads only.
"""
import collections
import re
import statistics
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "holds_and_places"))
import held_holds as held  # noqa: E402

LOOK = re.compile(r"([\d.]+) raised (na|[\d.]+) reached (na|[\d.]+) saw (na|[\d.]+) fired ([01]) ?(.*)")


def looks_of(m):
    out = []
    for uid, events in m["events"].items():
        for t, kind, data in events:
            if kind != "own" or data[0] != "look" or data[1] != "ended":
                continue
            found = LOOK.search(data[3])
            if not found:
                continue
            took, *steps = found.groups()
            after = [f[1] for f in m["frames"].get(uid, ()) if t - float(took) < f[0] <= t - float(took) + 10]
            raised, reached, saw = (None if s == "na" else float(s) for s in steps[:3])
            chosen = t - float(took)
            hits = m["taken"].get(uid, ())
            out.append(dict(uid=uid, trigger=data[2], chosen=chosen, took=float(took), raised=raised, reached=reached, saw=saw,
                            fired=steps[3] == "1", hit=any(chosen < h <= chosen + 10 for h in hits), full=chosen + 10 <= m["window"],
                            view10=any(f[14] for f in after), line10=saw is not None or any(f[13] for f in after), why=steps[4]))
    return out


def share(rows, test):
    rows = list(rows)
    return sum(map(test, rows)) / len(rows) if rows else None


def figures(m):
    holds = held.holds_of(m)
    looks = looks_of(m)
    blind = [h for h in holds if not h["saw"]]
    left = [h for h in holds if not h["saw"] and h["how"] == "released" and h.get("followed")]
    walked = [h for h in left if h["moved"] > 3]
    mine = [x for x in looks if x["trigger"] == "blind"]
    started = [x for x in mine if x["raised"] is not None]
    done = [x for x in started if x["full"]]
    return {
        "holds": len(holds),
        "length of a hold, s": statistics.mean(h["length"] for h in holds),
        "seconds blind a hold": statistics.mean(h["blind_s"] for h in holds),
        "seconds blind before the first view, holds that got none in full": statistics.mean((h["first_saw"] if h["saw"] else h["length"]) for h in holds),
        "holds with a view or a round": share(holds, lambda h: h["saw"] or h["fired"] > 0),
        "holds with a view": share(holds, lambda h: h["saw"]),
        "length of a hold that stayed blind, s": statistics.mean(h["length"] for h in blind) if blind else None,
        "hit in a blind hold, each": share(blind, lambda h: any(h["t0"] < t <= h["t1"] for t in m["taken"].get(h["uid"], ()))),
        "left blind: walked over 3 m": share(left, lambda h: h["moved"] > 3),
        "walked and back within 3 m in 20 s": share(walked, lambda h: h.get("next_gap", 99) <= 20 and h.get("next_dist", 99) <= 3),
        "left blind: a view in 10 s": share(left, lambda h: h["saw_after"]),
        "left blind: an enemy in line in 10 s": share(left, lambda h: h["line_after"]),
        "left blind: hit in 10 s": share(left, lambda h: h["hit_after"]),
        "left blind, a fight": len(left),
        "blind looks chosen": len(mine),
        "of them raised": len(started),
        "of them reached the pose": sum(x["reached"] is not None for x in mine),
        "of them saw him": sum(x["saw"] is not None for x in mine),
        "of them fired": sum(x["fired"] for x in mine),
        "after a blind look: a view in 10 s": share(done, lambda x: x["view10"]),
        "after a blind look: an enemy in line in 10 s": share(done, lambda x: x["line10"]),
        "after a blind look: hit in 10 s": share(done, lambda x: x["hit"]),
        "other looks chosen": len(looks) - len(mine),
        "soldiers hit": len({u for u, times in m["taken"].items() if times}),
        "dead": sum(any(k == "kill" for _, k, _ in events) for events in m["events"].values()),
        "rounds fired": sum(sum(k == "shot" for _, k, _ in events) for events in m["events"].values()),
    }


def main():
    pairs = collections.defaultdict(lambda: ([], []))
    steps = collections.defaultdict(list)
    for run in map(Path, sys.argv[1:]):
        for side, tag in ((0, "base"), (1, "head")):
            for log in sorted(run.glob(f"{tag}-s*.log")):
                m = held.load(log)
                if m is None:
                    continue
                scene = re.sub(r"_[we]$", "", m["scene"])
                pairs[scene][side].append((m["scene"], figures(m)))
                if side:
                    steps[scene] += [x for x in looks_of(m) if x["trigger"] == "blind"]
    for scene, sides in sorted(pairs.items()):
        by = [collections.defaultdict(list) for _ in sides]
        for table, rows in zip(by, sides):
            for name, row in rows:
                table[name].append(row)
        paired = [(a, b) for name in sorted(by[0]) for a, b in zip(by[0][name], by[1][name])]
        print(f"\n## {scene}: {len(sides[0])} fights off, {len(sides[1])} on, {len(paired)} pairs\n\n| | off | on | on less off | standard error |\n|---|---|---|---|---|")
        for key in paired[0][0]:
            off, on = ([row[key] for _, row in rows if row[key] is not None] for rows in sides)
            both = [b[key] - a[key] for a, b in paired if a[key] is not None and b[key] is not None]
            error = statistics.stdev(both) / len(both) ** 0.5 if len(both) > 1 else None
            show = [f"{statistics.mean(v):.3g}" if v else "na" for v in (off, on, both)]
            print(f"| {key} | {show[0]} | {show[1]} | {show[2]} | {'na' if error is None else f'{error:.2g}'} |")
        rows = steps[scene]
        if rows:
            print("\nSteps of a blind look, seconds from the choice (median): " + ", ".join(
                f"{k} {statistics.median(v):.1f} ({len(v)})" for k in ("raised", "reached", "saw", "took") if (v := [x[k] for x in rows if x[k] is not None])))
            print("Why they ended: " + ", ".join(f"{why} {n}" for why, n in collections.Counter(x["why"] for x in rows).most_common()))


if __name__ == "__main__":
    main()
