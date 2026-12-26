"""Compare brakes before steering, on a complete motion record."""
import argparse
from collections import Counter, defaultdict
from contextlib import redirect_stdout
import hashlib
from io import StringIO
import json
from math import atan2, degrees, hypot
from pathlib import Path
from statistics import median, quantiles

from read import require
from run import ORIGINS
from turns import angle, point, tagged, verify_steps


def lead(warning, stop, moves):
    """Credit a full step only when the centre moved before the real brake."""
    if warning is None:
        return "clear"
    if not stop:
        return "open"
    if warning[0] >= stop[0]:
        return "same frame"
    if any(warning[0] < move[0] <= stop[0] for move in moves):
        return "step"
    return "same step"


def read(path, dev):
    with redirect_stdout(StringIO()):
        verify_steps(path)
    flags, rows = [], defaultdict(lambda: defaultdict(list))
    for tag, (name, i, *rest) in tagged(path):
        if name == "flags":
            flags.append([i, *rest])
        elif name != "end":
            rows[i][tag, name].append(rest)
    require(flags == [[dev, dev, True, True]] * 2, "bad settings")
    for i, items in sorted(rows.items()):
        def one(name, tag="ENDS"):
            (r,) = items[tag, name]
            return r

        k, dry, launch, _ = one("admission")
        _, old, cause = one("watch")
        _, distance, result = one("finish")
        stop = one("stop")[1] if items["ENDS", "stop"] else []
        _, _, _, bypass, house = one("path", "STEP")
        if dev:
            require(house and bypass, "surface arm not enabled")
        hits = [r for r in items["ENDS", "hit"] if r[3] in ("GEOM", "plane")]
        samples = [pose for _, pose in items["STEP", "move"]]
        orders = items["STEP", "request"]
        require(not result or stop, "finished without stop")
        require(not stop or all(r[0][0] <= stop[0] for r in orders), "aim after brake")
        yield dict(key=f"{path.stem} {i}", kind=k, result=result, distance=distance,
                   hits=hits, stop=stop, cause=cause, samples=samples, orders=orders,
                   watch=items["STEP", "watch"], dry=dry, launch=launch, old=old)


def warnings(h):
    if not h["dry"][0] or not h["launch"][0]:
        yield "velocity", "admission", []
    else:
        first = h["old"]
        pose = next((pose for _, r, pose, _ in h["watch"] if not r[0]), None)
        require(bool(first) == bool(pose), "old watch")
        yield "velocity", lead(pose, h["stop"], h["samples"]), pose

    watch = next((pose for _, _, pose, clear in h["watch"] if not clear), None)
    yield "watch", lead(watch, h["stop"], h["samples"]), watch
    for k, col in (("facing", 3), ("aim", 4)):
        pose = next((r[0] for r in h["orders"] if not r[col]), None)
        yield k, lead(pose, h["stop"], h["samples"]), pose


def prediction_errors(h):
    """Last requested turn before each observed step of an established run."""
    orders = h["orders"]
    for i, (pose, requested, _, _, _, _, run) in enumerate(orders):
        speed = hypot(*pose[3][:2])
        carry = degrees(atan2(*pose[3][:2]))
        if run < 0 or speed < 1.2 or angle(carry, requested) < 1:
            continue
        nxt = next((r for r in h["samples"] if r[0] > pose[0]), None)
        if nxt is None or (i+1 < len(orders) and orders[i+1][0][0] < nxt[0]):
            continue
        a, b = point(pose[2]), point(nxt[2])
        dx, dy = b[0]-a[0], b[1]-a[1]
        bearing = degrees(atan2(dx, dy))
        if hypot(dx, dy) > .01:
            yield angle(bearing, requested), angle(bearing, carry), hypot(dx, dy)/speed


def report(root, arm, slots):
    total, seen, builds, digest = Counter(), set(), set(), hashlib.sha256()
    totals = defaultdict(Counter)
    errors = []
    for path in sorted((root / arm).glob("*.rpt")):
        data = path.read_bytes()
        digest.update(data)
        meta = json.loads(data.splitlines()[0])
        key = meta["town"], meta["slot"]
        require(key not in seen and meta["arm"] == arm and meta["fps"] == 60, "bad fight")
        seen.add(key)
        builds.add(meta["mod"])
        for h in read(path, arm == "surface"):
            errors.extend(prediction_errors(h))
            hit = bool(h["hits"])
            arrived = h["result"] == "arrived" and not hit
            total.update(hops=1, moves=len(h["samples"]), metres=h["distance"],
                         watch=len(h["watch"]), requests=len(h["orders"]), open=not h["result"],
                         contacts=hit, clean=not hit, arrivals=arrived)
            if hit:
                print(arm, h["key"], h["result"], h["kind"], h["cause"], "brake", h["stop"],
                      [(r[0],r[2],r[3]) for r in h["hits"]])
            for method, when, pose in warnings(h):
                c = totals[method]
                if hit:
                    print(" ", method, when, pose[:2] if pose else "")
                    c["contact", when] += 1
                else:
                    c["clean", when] += 1
                    if arrived:
                        c["arrived", when] += 1
    require(seen == {(t, s) for t in ORIGINS for s in slots} and len(builds) == 1, "mixed or missing fights")
    print(arm, *builds, "logs", digest.hexdigest(), total)
    if len(errors) >= 20:
        print("turns", len(errors), "median / p95: request, velocity, length/speed",
              [(median(v), quantiles(v, n=20)[18]) for v in zip(*errors)])
    order = ("admission", "step", "same step", "same frame", "open", "clear")
    print("admission, step, same step, same frame, open, clear")
    for method, c in totals.items():
        print(method, *(f"{g} " + "/".join(str(c[g, k]) for k in order) for g in ("contact", "clean", "arrived")))
    return builds.pop()


def sweep_mission(directory):
    """Recheck all moving turn requests against static ground, without a fight."""
    samples = []
    for arm in ("released", "surface"):
        for path in sorted((directory / arm).glob("*.rpt")):
            for h in read(path, arm == "surface"):
                for j, (pose, requested, course, straight, bend, anim, run) in enumerate(h["orders"]):
                    speed = hypot(*pose[3][:2])
                    if speed < 1.2 or angle(degrees(atan2(*pose[3][:2])), requested) < 1:
                        continue
                    samples.append([arm, h["key"], j, pose[2], speed, requested, course, pose[11]])
    require(samples, "no requests")
    data = ",\n".join(json.dumps(s, allow_nan=False) for s in samples)
    return ("ST_rows = [\n" + data + "\n];\n").encode() + Path(__file__).with_name("sweep.sqf").read_bytes()


def risks(pose, anim, live, limits):
    """Use the two extremal stopping directions only outside one turn of the vertex."""
    if anim < 0:
        return False, False
    a, b = point(pose[2]), point(pose[6])
    vertex = degrees(atan2(b[0]-a[0], b[1]-a[1]))
    carry = degrees(atan2(*pose[3][:2]))
    wide = angle(vertex, carry) > 34
    return not (live and all(limits)), not live or (wide and not all(limits))


def compare_recast(root, path):
    answers = {}
    lines = path.read_text(errors="replace").splitlines()
    require(json.loads(lines[0])["ok"], "failed sweep")
    for line in lines:
        if "[SWEEP] " in line:
            arm, key, j, results = json.loads(line.split("[SWEEP] ")[1])
            require((arm, key, j) not in answers, "duplicate request")
            answers[arm, key, j] = results
    for arm in ("released", "surface"):
        c = Counter()
        for log in sorted((root / arm).glob("*.rpt")):
            for h in read(log, arm == "surface"):
                warnings_at = {}
                for j, (pose, requested, _, facing, bend, anim, _) in enumerate(h["orders"]):
                    if hypot(*pose[3][:2]) < 1.2 or angle(degrees(atan2(*pose[3][:2])), requested) < 1:
                        continue
                    _, along, toward, left, right = answers.pop((arm, h["key"], j))
                    c["replayed"] += 1
                    c["disagreement"] += (along, toward) != (facing, bend)
                    full, wide = risks(pose, anim, facing, (left, right))
                    for mode, veto in (("always wide", full), ("at bend", wide)):
                        if veto:
                            warnings_at.setdefault(mode, pose)
                for mode in ("always wide", "at bend"):
                    when = lead(warnings_at.get(mode), h["stop"], h["samples"])
                    if not h["dry"][0] or not h["launch"][0]:
                        when = "admission"
                    if h["hits"]:
                        c[mode, "contact", when] += 1
                    else:
                        c[mode, "clean", when] += 1
                        if h["result"] == "arrived":
                            c[mode, "arrived", when] += 1
        print(arm, c)
    require(not answers, "unmatched request")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("--slots", nargs="+", type=int, default=[1, 3])
    parser.add_argument("--sweep", type=Path)
    args = parser.parse_args()
    require(report(args.root, "released", args.slots) == report(args.root, "surface", args.slots),
            "different builds")
    if args.sweep:
        compare_recast(args.root, args.sweep)
