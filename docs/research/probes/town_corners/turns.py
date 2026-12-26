"""Audit what can be replayed before a driven turn. No fights."""
import argparse
from collections import Counter
import json
from math import atan2, degrees, hypot
from pathlib import Path
from statistics import median

from ends import logs
from read import require

HERE = Path(__file__).parent


def events(released, box):
    for arm, directory in (("released", released), ("box", box)):
        for (town, slot), _, data in logs(directory, arm):
            expected = [False, False, True, True] if arm == "released" else [True, True, True, False]
            require(data["flags"] == [expected] * 2, "wrong switches")
            (n,), = data["end"]

            def index(tag):
                records = {i: row for i, *row in data[tag]}
                require(len(records) == len(data[tag]), f"duplicate {tag}")
                return records

            hops, done = index("start"), index("finish")
            require(hops.keys() == done.keys() == set(range(1, n+1)), "missing hop")
            if arm == "released":
                order, watch, stops, veto = map(index, ("admission", "watch", "stop", "veto"))
                require(hops.keys() == order.keys() == watch.keys(), "missing replay")
            for i in sorted(hops):
                chords = {r[1] for r in data["hit"] if r[0] == i}
                hits = [r for r in data["hit"] if r[0] == i and r[4] in ("GEOM", "plane")]
                key = f"{arm} {town}-{slot} {i}"
                event = dict(key=key, arm=arm, hits=hits, finish=done[i], saved=len(chords))
                if arm == "released":
                    event.update(order=order[i], watch=watch[i], stop=stops.get(i), veto=veto.get(i),
                                 motion=[r for r in data["motion"] if r[0] == i])
                yield event


def mission(released, box):
    """Anchor measured chords by both local coordinates, even for the older control."""
    rows = []
    for e in events(released, box):
        for _, step, _, mesh, layer, _, a, b, _, s, t, *_ in e["hits"]:
            if layer != "GEOM":
                continue
            brake, prior, old = [], [], []
            if e["arm"] == "released":
                brake = e["stop"][1]
                (prior,) = [r[-1] for r in e["motion"] if r[1:4] == [step, layer, mesh]]
                if e["veto"] and e["veto"][1][0] < brake[0]:
                    old = e["veto"][1]
            rows.append([e["key"], mesh, a, b, s, t, brake, prior, old])
    return ("ST_cases = " + json.dumps(rows, allow_nan=False) + ";\n").encode() + (HERE / "turns.sqf").read_bytes()


def kind(mesh):
    if mesh.startswith(("b_", "t_")):
        return "tree or shrub"
    if mesh.startswith(("i_", "u_", "d_", "unfinished_", "chapel_", "metal_shed", "kiosk_")):
        return "building or shed"
    if mesh.startswith(("city", "stone_", "wall_", "wired_fence", "concrete_smallwall", "pipewall")):
        return "wall, post or fence"
    return "other"


def angle(a, b):
    return abs((a - b + 180) % 360 - 180)


def tagged(path):
    lines = path.read_text(errors="replace").splitlines()
    require(json.loads(lines[0])["ok"], "failed run")
    for line in lines:
        for mark in ("TURN", "ENDS", "STEP"):
            token = f"[{mark}] "
            if token in line:
                yield mark, json.loads(line.split(token, 1)[1])


def summary(released, box, recast):
    by_arm = {}
    counts = Counter()
    objects = Counter()
    cases = set()
    for e in events(released, box):
        arm = e["arm"]
        c = by_arm.setdefault(arm, Counter())
        samples, _, result = e["finish"]
        c.update(hops=1, changed=samples, saved=e["saved"], any_saved=e["saved"] > 0)
        for r in e["hits"]:
            if r[4] == "GEOM":
                cases.add((e["key"], r[3]))
        if arm == "box":
            continue
        _, dry, launch, _ = e["order"]
        checks, first, _ = e["watch"]
        c.update(checks=checks, veto=bool(first), stops=bool(e["stop"]))
        require(bool(first) == bool(e["veto"]) and dry and launch, "incomplete gate record")
        if not e["hits"]:
            c.update(clean=1, arrived=result == "arrived", admission=not (dry[0] and launch[0]),
                     arrivals_without_positions=result == "arrived" and not e["saved"])
        if not first or not (dry[0] and launch[0]):
            continue
        if e["stop"] and first[1] >= e["stop"][1][0]:
            continue
        _, motion = e["veto"]
        yaw = angle(motion[6], motion[7])
        to_vertex = motion[5]
        if not e["hits"]:
            objects[kind(first[3]), "early"] += 1
            objects[kind(first[3]), "arrived"] += result == "arrived"
        for label, include in [("all", True), ("one degree", yaw >= 1),
                               ("half step", yaw >= 17), ("full step to vertex", to_vertex >= 34),
                               ("both", yaw >= 17 and to_vertex >= 34)]:
            if include:
                counts[label, "contact"] += bool(e["hits"])
                counts[label, "clean"] += not e["hits"]
                counts[label, "arrived"] += not e["hits"] and result == "arrived"
    print("available", by_arm)
    print("first earlier watch veto only", counts)
    print("first object", objects)
    if not recast:
        return by_arm, counts, objects
    errors = [[], [], []]
    seen = set()
    for tag, row in tagged(recast):
        if tag != "TURN":
            continue
        key, mesh, step, direction, hit, tests, earlier = row
        require(hit and (key, mesh) in cases, "geometry disagreement")
        cases.remove((key, mesh))
        print(key, mesh, "metres", round(hypot(*step[:2]), 3), "bearing", direction,
              "fit", tests, "one step earlier", earlier)
        if tests and key not in seen:
            seen.add(key)
            # Keep the straight stop separate. Use one chord for the
            # wall and pillar struck on the same step.
            if hypot(*step[:2]) > .1:
                for family, (err, _, _) in zip(errors, tests):
                    family.append(err)
    require(not cases, "missing map replay")
    print("median error at observed distance", [median(group) for group in errors])
    return by_arm, counts, objects


def point(data):
    i, j, dx, dy, z = data
    return (i * 100 + dx, j * 100 + dy, z)


def verify_steps(path):
    """Require one complete record per change, gate, vertex and cached object."""
    rows = {}
    n = None
    for tag, fields in tagged(path):
        name, i, *rest = fields
        if tag == "ENDS" and name in ("flags", "end"):
            if name == "end":
                require(n is None, "duplicate trace end")
                n = i
            continue
        rows.setdefault((i, tag, name), []).append(rest)
    require(n is not None and {i for i, _, _ in rows} == set(range(1, n+1)), "missing trace end or hop")
    for i in range(1, n+1):
        def end(name):
            (r,) = rows[i, "ENDS", name]
            return r

        def series(name, count, start=0):
            items = rows.get((i, "STEP", name), [])
            require([r[0] for r in items] == list(range(start, start+count)), "missing " + name)
            return items

        (header,) = rows[i, "STEP", "path"]
        boxes, initial, vertices, _, _ = header
        series("box", boxes)
        series("vertex", vertices)
        _, dry, launch, _ = end("admission")
        require(len(dry) == len(launch) == 5, "missing admission pose")
        ncheck, first, _ = end("watch")
        checks = series("watch", ncheck, 1)
        for _, answer, pose, _ in checks:
            require(answer[1] == pose[0] and answer[4][0] == pose[2], "watch pose mismatch")
        require(first == next((r[1] for r in checks if not r[1][0]), []), "old veto mismatch")
        warnings = [pose[1] for _, _, pose, clear in checks if not clear]
        samples, distance, result = end("finish")
        moves = [initial] + [r[1] for r in series("move", samples)]
        total = 0.
        errors = []
        for prev, cur in zip(moves, moves[1:]):
            a, b = point(prev[2]), point(cur[2])
            dx, dy = b[0]-a[0], b[1]-a[1]
            total += hypot(dx, dy)
            vx, vy, _ = prev[3]
            if hypot(vx, vy) >= 1.2 and not prev[12]:
                bearing = degrees(atan2(vx, vy))
                if angle(prev[4], bearing) >= 1:
                    errors.append((angle(bearing, degrees(atan2(dx, dy))),
                                   angle(prev[4], degrees(atan2(dx, dy)))))
        require(abs(total-distance) < .001 * (samples+1), "travel disagreement")
        print(path.name, i, result, "changes", samples, "metres", distance, "checks", ncheck,
              "first old", first[:4], "first trial", warnings[:1], "turns", len(errors),
              "median next direction error (velocity, facing)", [median(col) for col in zip(*errors)])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--fights", type=Path)
    parser.add_argument("--box", type=Path)
    parser.add_argument("--recast", type=Path)
    parser.add_argument("--steps", type=Path, nargs="+")
    args = parser.parse_args()
    if args.fights and args.box:
        summary(args.fights, args.box, args.recast)
    elif not args.steps or args.fights or args.box or args.recast:
        parser.error("supply --fights and --box or --steps")
    for path in args.steps or []:
        verify_steps(path)
