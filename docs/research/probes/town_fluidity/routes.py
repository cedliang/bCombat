"""Snap hand-picked town crossings to the surveyed road graph and write routes.sqf.

Usage: routes.py SURVEY.rpt.gz [SIGHT.rpt.gz]. The second log adds opponent posts from sight.sqf.
"""
import ast
import collections
import gzip
import heapq
import json
import math
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
# id, town, layout, start, goal, edited goal. Rough points on streets, chosen from the building map before any run.
PICKS = [
    ("NeoEast", "Neochori", 0, (12645, 14275), (12363, 14522), (12420, 14245)),
    ("LakkaN", "Lakka", 0, (12385, 15518), (12402, 15872), (12545, 15548)),
    ("KavalaN", "Kavala", 0, (3405, 13180), (3655, 12935), (3625, 13265)),
    ("PyrgosS", "Pyrgos", 0, (16790, 12858), (16935, 12560), (17030, 12670)),
    ("AthiraS", "Athira", 0, (13910, 18800), (14115, 18500), (14128, 18860)),
    ("ParosS", "Paros", 0, (20900, 17150), (20870, 16800), (21140, 16990)),
    ("NeoWest", "Neochori", 1, (12320, 14255), (12650, 14395), (12395, 14480)),
    ("LakkaS", "Lakka", 1, (12402, 15872), (12385, 15518), (12150, 15620)),
    ("KavalaS", "Kavala", 1, (3385, 13000), (3555, 12680), (3665, 12810)),
    ("PyrgosN", "Pyrgos", 1, (16655, 12450), (16880, 12760), (16950, 12520)),
    ("AthiraW", "Athira", 1, (14140, 18700), (13830, 18650), (13980, 18510)),
    ("ParosE", "Paros", 1, (20820, 16960), (21140, 16985), (20990, 17150)),
]


def survey(path):
    roads, blocks = collections.defaultdict(dict), collections.defaultdict(list)
    with gzip.open(path, "rt") as f:
        for line in f:
            for kind in ("road", "block"):
                tag = f"[TF] {kind} "
                if tag in line:
                    row = ast.literal_eval(line.split(tag, 1)[1].strip().rstrip('"'))
                    if kind == "road":
                        roads[row[0]][row[1]] = (row[4], row[5], row[6])
                    else:
                        blocks[row[0]].append(row[1:])
    return roads, blocks


def path_between(segments, a, b):
    """Shortest way along road segment ends. Survey ends of connected segments can differ by a few centimetres."""
    nodes, edges = [], collections.defaultdict(list)

    def node(p):
        for i, q in enumerate(nodes):
            if math.dist(p, q) < 4:
                return i
        nodes.append(tuple(p))
        return len(nodes) - 1

    for one, two, _ in segments.values():
        i, j = node(one), node(two)
        d = math.dist(nodes[i], nodes[j])
        edges[i].append((j, d))
        edges[j].append((i, d))
    # Junction pieces can leave a gap between the listed ends. Follow the engine's own connections across it.
    for one, two, linked in segments.values():
        for other in linked:
            if other in segments:
                d, p, q = min((math.dist(p, q), p, q) for p in (one, two) for q in segments[other][:2])
                i, j = node(p), node(q)
                if i != j and d < 25:
                    edges[i].append((j, d))
                    edges[j].append((i, d))
    source = min(range(len(nodes)), key=lambda i: math.dist(nodes[i], a))
    target = min(range(len(nodes)), key=lambda i: math.dist(nodes[i], b))
    best, queue, back = {source: 0}, [(0, source)], {}
    while queue:
        d, i = heapq.heappop(queue)
        if i == target:
            break
        if d > best[i]:
            continue
        for j, w in edges[i]:
            if d + w < best.get(j, 1e9):
                best[j], back[j] = d + w, i
                heapq.heappush(queue, (d + w, j))
    chain = [target]
    while chain[-1] != source:
        chain.append(back[chain[-1]])
    return [nodes[i] for i in reversed(chain)], best[target]


def along(path, step=10):
    """Evenly spaced points along the way."""
    out, carry = [path[0]], step
    for p, q in zip(path, path[1:]):
        d = math.dist(p, q)
        while d >= carry:
            out.append((p[0] + (q[0] - p[0]) * carry / d, p[1] + (q[1] - p[1]) * carry / d))
            carry += step
        carry -= d
    return out


def build(survey_log):
    roads, blocks = survey(survey_log)
    routes = []
    for name, town, layout, start, goal, edit in PICKS:
        way, length = path_between(roads[town], start, goal)
        _, turn = path_between(roads[town], way[len(way) // 2], edit)
        edit = min((p for s in roads[town].values() for p in s[:2]), key=lambda p: math.dist(p, edit))
        points = along(way)
        houses = [b for b in blocks[town] if b[4] * b[5] > 25 and b[6] > 2.5]
        dense = sum(sum(math.dist(p, (b[1], b[2])) < 30 for b in houses) for p in points) / len(points)
        routes.append(dict(name=name, town=town, layout=layout, start=way[0], goal=way[-1], edit=tuple(edit),
                           length=round(length), direct=round(math.dist(way[0], way[-1])),
                           houses=round(dense, 1), points=[[round(c, 1) for c in p] for p in points]))
    return routes


def main():
    routes = build(sys.argv[1])
    posts = {}
    if len(sys.argv) > 2:
        with gzip.open(sys.argv[2], "rt") as f:
            for line in f:
                if "[TF] post " in line:
                    row = ast.literal_eval(line.split("[TF] post ", 1)[1].strip().rstrip('"'))
                    posts[row[0]] = row[1:]
    for r in routes:
        print(f"{r['name']:8} {r['town']:9} road {r['length']:4} m, straight {r['direct']:4} m, "
              f"{r['houses']:4} houses within 30 m, edit {math.dist(r['points'][len(r['points']) // 3], r['edit']):.0f} m from a third of the way", posts.get(r["name"], ""))
    rows = [[r["name"], r["layout"], [*r["points"][0], 0], [*map(lambda c: round(c, 1), r["goal"]), 0],
             [*map(lambda c: round(c, 1), r["edit"]), 0], [[*p, 0] for p in r["points"]], posts.get(r["name"], [])] for r in routes]
    (HERE / "routes.sqf").write_text("// Written by routes.py. [name, layout, start, goal, edited goal, way every 10 m, opponent posts]\n[\n"
                                     + ",\n".join("\t" + json.dumps(r) for r in rows) + "\n]\n")
    return routes


if __name__ == "__main__":
    main()
