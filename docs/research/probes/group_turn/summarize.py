"""Read the four native group-turn missions. Never infer a turn from motion alone."""
from collections import Counter, defaultdict
import hashlib
import json
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from records import read

PATHS = ("control", "point", "stopPoint", "stopFollow", "walkPoint", "walkFollow",
         "latePoint", "lateFollow")
KINDS = ("script", "waypoint", "private", "new")
TIMES = (0, 4, 6, 8, 9, 10, 12, 14, 26)


def check(ok, reason):
    if not ok:
        raise ValueError(reason)


def overlay(params):
    mission = HERE.parents[3] / "tools/test_harness/bcombat_test.VR"
    files = {"probe.sqf": (HERE / "probe.sqf").read_bytes(),
             "initServer.sqf": (HERE.parent / "server.sqf").read_bytes(),
             "params.sqf": json.dumps(params).encode(), "cba_settings.sqf": b"",
             "description.ext": (mission / "description.ext").read_bytes().split(
                 b"class Extended_InitPost_EventHandlers")[0]}
    digest = hashlib.sha256()
    for name, data in sorted(files.items()):
        digest.update(name.encode() + b"\0" + data)
    return digest.hexdigest()


def plan(row):
    if row[5:7] != ["MOVE", "LEADER PLANNED"] or len(row[7]) != 2:
        return "none"
    north, west = row[7]
    return "north" if north <= .1 else "west" if west <= .1 else "other"


def cases(path, arm, order):
    meta, rows = read(path)
    params = ["native", arm, 26.0, order, False]
    check(meta["topic"] == "group_turn" and meta["params"] == params
          and meta["baseline"] == "3eaebabf35f6451e9c6952ce1af2e0ab9770319b"
          and meta["overlays"] == overlay(params), f"{path}: wrong fixture")
    expected = [(kind, label, t) for t in TIMES for kind in KINDS
                for label in (PATHS if order == 1 else PATHS[::-1])]
    check(rows[1][0] == "roster" and rows[-1] == ["end", len(expected)]
          and [tuple(r[:3]) for r in rows[2:-1]] == expected, f"{path}: incomplete")
    by_lane = defaultdict(dict)
    for r in rows[2:-1]:
        check(len(r) == 12 and r[11] and 0 <= r[3] - r[2] < .25, f"{path}: timing or leader {r}")
        by_lane[tuple(r[:2])][r[2]] = r
    for (kind, label), lane in by_lane.items():
        start = lane[4]
        initial = "none" if (kind, label) == ("new", "control") else "north"
        check(plan(start) == initial and (start[8] < start[9]) == (kind == "waypoint"),
              f"{path}: start {start}")
        if label not in ("control", "point"):
            check(lane[8][5] == "STOP", f"{path}: missing stop {lane[8]}")
        if label.startswith("late"):
            check(lane[10][5] == "STOP", f"{path}: no stop at turn {lane[10]}")
        finish = lane[26]
        check((finish[8] < finish[9]) == (kind in ("waypoint", "new")),
              f"{path}: waypoint state {finish}")
        x, y, _ = lane[10][4]
        west, north = x - finish[4][0], finish[4][1] - y
        yield kind, label, plan(lane[10]), plan(lane[14]), plan(finish), west, north


def main(folder):
    total = defaultdict(Counter)
    for arm in ("plain", "partner"):
        for order in (1, 2):
            path = folder / f"{arm}-{order}.rpt"
            for kind, label, before, early, final, west, north in cases(path, arm, order):
                right = "north" if kind == "private" else "west"
                gain = north if right == "north" else west
                row = total[kind, label]
                row[final] += 1
                row["met"] += early == final == right and gain > 10
                print(path.name, kind, label, before, early, final,
                      f"west {west:+.1f} north {north:+.1f}")
    print("kind path west north none other met (of four)")
    for k, row in total.items():
        print(*k, *(row[v] for v in ("west", "north", "none", "other", "met")))


if __name__ == "__main__":
    main(Path(sys.argv[1]))
