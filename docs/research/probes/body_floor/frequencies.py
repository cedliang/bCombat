"""Recount the original close-contact archive, without starting a server.

Pass the original archive directory. Only the first, second and fourth panels
are used. The samples are per living soldier, the requests per cover run.
"""
import argparse
from collections import Counter, defaultdict
import csv
import json
from pathlib import Path

BASE = "883316b3301b4765ca5f8b7e154d7bf3a587bc75"


def mission(path):
    """Keep the two shipped lanes, including all chunks of the owner's notes."""
    samples = defaultdict(list)
    notes = defaultdict(list)
    shipped = set()
    rate = None
    with path.open() as f:
        meta = json.loads(next(f))
        assert meta["ok"] and meta["build"] == BASE
        assert (meta["scene"], meta["mode"], meta["waves"]) == ("cover_80_lethal", "YELLOW", 1)
        for line in f:
            if "[FCA] " not in line:
                continue
            data = line.rstrip().split("[FCA] ", 1)[1].split(" ", 4)
            if data[0] not in ("PERF", "LANE", "S", "O"):
                continue
            kind, _, _, lane, payload = data
            if kind == "PERF":
                rate = float(lane.split("=")[1])
            if kind == "LANE" and payload.split()[0] == "B":
                shipped.add(lane)
            if lane not in shipped:
                continue
            if kind == "S":
                v = payload.split(",")
                # Soldier, lane-relative centiseconds, stance, speed, animation.
                samples[lane, v[0]].append((round(100*float(v[1])), v[2], float(v[4]), v[21]))
            if kind == "O":
                who, t0, events = payload.split(" ", 2)
                for event in events.split(";"):
                    tick, _, msg = event.partition("~")
                    if msg.startswith("cover|"):
                        notes[lane, who].append((round(100*(float(tick)-float(t0))), *msg.split("|")[1:]))
    assert len(shipped) == 2 and rate >= {30: 27, 60: 55}[meta["fps"]]
    return meta, samples, notes


def requests(events):
    """Assign only the first movement issue. Keep requests without one."""
    pending = None
    for t, phase, cmd, detail in events:
        if phase in ("requested", "released", "holding", "abandoned") and pending is not None:
            yield pending, "no issue", "", ""
            pending = None
        if phase == "requested":
            pending = t
        if phase == "moving" and pending is not None:
            yield pending, cmd, detail, detail.partition("no hop (")[2].partition(")")[0]
            pending = None
    if pending is not None:
        yield pending, "no issue", "", ""


def classify(pre):
    if not pre:
        return ("unknown", "unknown", "unknown")
    _, pose, speed, anim = pre
    state = "other"
    if anim.startswith("aidl"):
        state = "idle"
    if anim in ("amovpercmstpsraswrfldnon", "amovpknlmstpsraswrfldnon", "amovppnemstpsraswrfldnon"):
        state = "ready"
    return pose, ("still" if speed < 0.5 else "moving"), state


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("archive", type=Path)
    args = p.parse_args()
    seen = set()
    totals = Counter()
    for panel in sorted(args.archive.glob("P[124]?")):
        for path in sorted(panel.glob("*.rpt")):
            meta, samples, notes = mission(path)
            key = (panel.name, meta["fps"])
            assert meta["mission"] not in seen
            seen.add(meta["mission"])
            for row in samples.values():
                totals[key + ("opening", "", "", "", *classify(row[0] if row[0][0] <= 35 else None))] += 1
            for who, events in notes.items():
                for tick, cmd, detail, reason in requests(events):
                    # The archive rounds to centiseconds. Exclude ties and stale or absent samples.
                    pre = next((r for r in reversed(samples[who]) if 0 < tick-r[0] <= 35), None)
                    kind = ""
                    if cmd == "direct hop":
                        if "launch" in detail:
                            kind = "launch"
                        elif "route" in detail:
                            kind = "route"
                        elif "corner" in detail:
                            kind = "corner"
                        else:
                            kind = "straight " + ("2" if detail == "2 m" else
                                                   "3-6" if int(detail.split()[0]) <= 6 else "7+")
                    totals[key + ("request", cmd, reason, kind, *classify(pre))] += 1
    assert len(seen) == 320
    out = Path(".hemttout/test/body-floor/frequencies.tsv")
    out.parent.mkdir(parents=True, exist_ok=True)
    with out.open("w") as f:
        w = csv.writer(f, delimiter="\t", lineterminator="\n")
        w.writerow("panel cap sample first reason hop stance motion animation count".split())
        for k, n in sorted(totals.items()):
            w.writerow([*k, n])
    print(out, len(seen), "missions")
    for key in ("opening", "request"):
        group = [(k,n) for k,n in totals.items() if k[2] == key]
        print(key, sum(n for k,n in group), "samples", sum(n for k,n in group if k[-1] == "idle"), "idle",
              sum(n for k,n in group if k[-1] == "unknown"), "unknown")


if __name__ == "__main__":
    main()
