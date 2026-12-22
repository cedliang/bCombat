"""Write replay.json for replay.html from finished missions and read.py's scores.

replay.py SURVEY.rpt.gz CASES.json --runs DIRECTORY [DIRECTORY ...] --scores main.json --out replay.json
CASES.json: [{"id", "name", "note", "scene", "route", "block", "arms": [...]}, ...].
Track positions are one second apart, in decimetres from the start.
"""
import argparse
import json
import math
from pathlib import Path

import read
from routes import survey

EDGE = 45
DOTS = ("native", "v125", "combined", "combined_helper")


def street_map(name, roads, blocks, box):
    """Buildings, walls and roads near the route, in metres from its start."""
    town, origin = name[0], name[1]
    left, low, right, high = box

    def inside(x, y):
        return left <= x <= right and low <= y <= high

    houses, walls = [], []
    for _, x, y, direction, a, b, tall in blocks[town]:
        x, y = x - origin[0], y - origin[1]
        if not inside(x, y):
            continue
        turn = math.radians(direction)
        cos, sin = math.cos(turn), math.sin(turn)
        corners = [(sx * a / 2, sy * b / 2) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        shape = [round(v, 1) for cx, cy in corners for v in (x + cx * cos + cy * sin, y - cx * sin + cy * cos)]
        (walls if min(a, b) < 1.2 else houses).append(shape)
    lines = []
    for one, two, _ in roads[town].values():
        a, b = [(p[0] - origin[0], p[1] - origin[1]) for p in (one, two)]
        if inside(*a) or inside(*b):
            lines.append([round(v, 1) for v in (*a, *b)])
    return dict(houses=houses, walls=walls, roads=lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("survey", type=Path)
    parser.add_argument("cases", type=Path)
    parser.add_argument("--runs", nargs="+", type=Path, required=True)
    parser.add_argument("--scores", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    from routes import PICKS
    towns = {p[0]: p[1] for p in PICKS}
    roads, blocks = survey(args.survey)
    cases = json.loads(args.cases.read_text())
    tracks, boxes, rows = [], {}, []
    for case in cases:
        for arm in case["arms"]:
            name = f"{case['scene']}-{case['block']:02d}-{arm}.rpt.gz"
            path, = [d / name for d in args.runs if (d / name).exists()]
            _, squads, _ = read.load(path)
            squad, = [s for s in squads.values() if s["name"] == case["route"]]
            times = squad["times"]
            picks = [read.index_at(times, t) for t in range(int(times[-1]) + 1)]
            slow = squad["slow"]
            seconds = sorted(slow)
            shots = []
            for t in range(len(picks)):
                cell = slow[min(seconds, key=lambda s: abs(s - t))]
                shots.append([m["shots"] for m in cell])
            men = [[round(10 * v) for i in picks for v in track[i]] for track in squad["tracks"]]
            tracks.append(dict(kind="track", case=case["id"], arm=arm, men=men,
                               fired=[[t for t in range(1, len(shots)) if shots[t][i] > shots[t - 1][i]] for i in range(6)],
                               edited=round(squad["edited"]), gone=read.GONE if case["scene"] == "contact" else None))
            xs, ys = [v / 10 for m in men for v in m[0::2]], [v / 10 for m in men for v in m[1::2]]
            for p in (squad["goal"], squad["edit"], *squad["foes"]):
                xs.append(p[0])
                ys.append(p[1])
            old = boxes.get(case["id"], (1e9, 1e9, -1e9, -1e9))
            boxes[case["id"]] = (min(old[0], *xs), min(old[1], *ys), max(old[2], *xs), max(old[3], *ys))
            case["squad"] = squad
    for case in cases:
        squad, (left, low, right, high) = case.pop("squad"), boxes[case["id"]]
        box = [round(v) for v in (left - EDGE, low - EDGE, right + EDGE, high + EDGE)]
        rows.append(dict(kind="case", **case, town=towns[case["route"]], box=box, goal=squad["goal"], edit=squad["edit"],
                         foes=squad["foes"], way=[[round(v, 1) for v in w[:2]] for w in squad["way"]],
                         **street_map((towns[case["route"]], squad["origin"]), roads, blocks, box)))
    dots = [dict(kind="squad", arm=r["arm"], route=r["route"], block=r["block"], gain=round(r["least_gain"], 1), gap=round(r["mid_gap"], 1))
            for r in json.loads(args.scores.read_text())["squads"] if r["scene"] == "travel" and r["arm"] in DOTS]
    args.out.write_text("[\n" + ",\n".join(json.dumps(r, separators=(",", ":")) for r in rows + tracks + dots) + "\n]\n")
    print(args.out, round(args.out.stat().st_size / 1e6, 2), "MB", len(rows), "cases", len(tracks), "tracks", len(dots), "squads")


if __name__ == "__main__":
    main()
