"""Reads the logs of start.sqf.

    python3 -I docs/research/probes/moving_start/start/read.py DIR [--weights CELLS.tsv] [--tsv FILE] [--full]

Positions are turned into the frame of his motion when the cover was named: x towards the cover's side, y ahead. The line T
of a trial holds its times, H its hops, O bCombat's own notes and P a row for each of his steps.
"""
import argparse
from collections import Counter, defaultdict
import csv
import json
from math import cos, hypot, radians, sin
from pathlib import Path
import re
from statistics import mean, median, quantiles

GAITS = ["walk", "tactical", "run", "sprint", "crouchup", "stalkup", "crouch", "stalk", "dive", "still"]
CROUCHED = ("crouchup", "stalkup", "crouch", "stalk")
METHODS = ["arma", "today", "brake", "carry", "upright", "turn", "clear"]
TAKES = ("carry", "upright", "turn", "clear")
# Metres past the spot, straight on, that a hop has checked: the ring round the spot, and what "clear" asks for on top.
AHEAD = 0.45
FARTHER = {"upright": 1.0, "crouched": 0.6}
CUT = 1.1
CLEAN = re.compile(r"^1111/-1/")


def to_segment(p, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    length = dx * dx + dy * dy
    k = 0 if length == 0 else min(1, max(0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / length))
    return hypot(p[0] - a[0] - k * dx, p[1] - a[1] - k * dy)


def to_path(p, points):
    return min(to_segment(p, a, b) for a, b in zip(points, points[1:]))


def trials(paths, again=()):
    for path in paths:
        lines = path.read_text(errors="replace").splitlines()
        meta = json.loads(lines[0])
        meta["again"] = any(a in path.parents for a in again)
        names, rs, perf = {}, {}, None
        for line in lines[1:]:
            if "[MS] " not in line:
                continue
            kind, _, rest = line.split("[MS] ", 1)[1].partition(" ")
            if kind == "BOX":
                low, high = json.loads(rest)[:2]
                meta["wall"] = (high[0] - low[0]) / 2, (high[1] - low[1]) / 2
            elif kind == "PERF":
                perf = dict(p.split("=") for p in rest.split())
            elif kind == "ANIM":
                names.update(p.split("=") for p in rest.split())
            elif kind in ("T", "NOT"):
                head = rest.split()[:8]
                r = dict(zip("id gait bearing dist method after obstacle side".split(), head), hops=[], notes=[], path=[], steady=kind == "T", raw=rest)
                for k in ("id", "bearing", "dist", "side"):
                    r[k] = int(r[k])
                r["obstacle"] = r["obstacle"].replace("-", "")
                if kind == "T":
                    for part in rest.split(" | ", 1)[1].split(" ; "):
                        k, _, v = part.partition("=")
                        v = v.strip('"')
                        r[k] = float(v) if re.fullmatch(r"-?\d+(\.\d+)?", v) else v
                rs[r["id"]] = r
            elif kind in "HOP":
                number, _, rest = rest.partition(" ")
                r = rs[int(number)]
                if kind == "H":
                    h = dict(p.partition("=")[::2] for p in rest.split())
                    if len(line) > 1030:
                        # The log cuts a line here: within the last of the checked ways, or within the place where he braked.
                        h["path"], h["end"] = h["path"] if "end" in h else h["path"].rpartition("+")[0], "-"
                    r["hops"].append(h)
                elif kind == "O":
                    r["notes"] += [n.split("~") for n in rest.split(";")]
                else:
                    r["path"] += [p.split(",") for p in rest.split(";") if p]
        meta["names"] = {v: k for k, v in names.items()}
        for r in rs.values():
            r["path"] = [(float(t), float(x), float(y), float(v), float(d), names[a]) for t, x, y, v, d, a in r["path"]]
            r["wall"] = meta.get("wall")
            r["fps"], r["machine"], r["mission"] = meta["fps"], ("client" if meta["hc"] else "server") + (" far" if "MS_back=" in meta["set"] else ""), meta["mission"]
        # A fault of the test host puts every soldier of a mission into the drag pose (docs/research/suite_reliability.md).
        meta["stuck"] = sum("acin" in r["raw"].lower() for r in rs.values()) > len(rs) / 2
        yield meta, perf, list(rs.values())


def measure(r):
    """The figures of one trial, or why it does not count."""
    if not r["steady"]:
        return "never at a steady gait"
    if r["alive"] != "true":
        return "dead or on another machine"
    if r["method"] != "arma" and r.get("accepted") != "true":
        return "cover move not accepted"
    c, s = radians(r["course"]), r["side"]
    turn = lambda x, y: (s * (x * cos(c) - y * sin(c)), x * sin(c) + y * cos(c))
    p = [(t, *turn(x, y), v, d, a) for t, x, y, v, d, a in r["path"]]
    b = radians(r["bearing"])
    goal = (r["dist"] * sin(b), r["dist"] * cos(b))
    left = lambda q: hypot(goal[0] - q[1], goal[1] - q[2])
    m = {"p": p, "goal": goal}
    for key, gain in (("half", 0.5), ("two", 2)):
        m[key] = next((q[0] for q in p if r["dist"] - left(q) >= gain), None)
    # He stands at the cover: within 2.2 m of the spot, behind the wall, and less than 0.3 m from there in the next 1.5 s,
    # which no pause on the way lasts.
    last = r.get("orderAt", 12)
    m["stand"] = None
    for i, q in enumerate(p):
        if q[0] > last - 1 or left(q) > 2.2 or abs(q[2] - goal[1]) > 1.7 or q[1] > goal[0] + 1.2:
            continue
        if all(hypot(n[1] - q[1], n[2] - q[2]) < 0.3 for n in p[i + 1:] if n[0] <= min(last, q[0] + 1.5)):
            m["stand"], m["miss"], m["at"] = q[0], left(q), q
            break
    until = m["stand"] if m["stand"] is not None else r.get("overAt", last)
    way = [q for q in p if q[0] <= until]
    m["stray"] = max(to_segment(q[1:3], (0, 0), goal) for q in way)
    m["far"] = max(hypot(q[1], q[2]) for q in way)
    m["ahead"] = max(q[2] for q in way)
    # The ground the hop had checked, from its start to the end of its brake: the legs of its ways and the free ring round
    # the spot. How far he runs past the spot is told apart.
    m["off"] = m["aside"] = m["slide"] = m["past"] = None
    if r["hops"]:
        h = r["hops"][0]
        ways = [[turn(*map(float, q.split(","))) for q in way.split("/")] for way in h["path"].split("+")]
        on_past = []
        ahead = FARTHER["crouched" if r["gait"] in CROUCHED else "upright"] if r["method"] == "clear" else AHEAD
        for w in ways:
            (ax, ay), (bx, by) = w[-2:]
            k = ahead / (hypot(bx - ax, by - ay) or 1)
            w.append((bx + (bx - ax) * k, by + (by - ay) * k))
            on_past.append([(ax, ay), (bx + (bx - ax) * 4 * k / ahead, by + (by - ay) * 4 * k / ahead)])
        # Round a corner he changes legs early. The shipped corner search has checked that short cut as well.
        for w in ways[:] if "corner" in h["mode"] or (h["mode"] == "-" and len(ways[0]) == 4) else []:
            a, p1, z = w[-4], w[-3], w[-2]
            l1, l2 = hypot(p1[0] - a[0], p1[1] - a[1]) or 1, hypot(z[0] - p1[0], z[1] - p1[1]) or 1
            c1, c2 = min(CUT, l1 / 2, l2 / 2) / l1, min(CUT, l1 / 2, l2 / 2) / l2
            ways.append([(p1[0] + (a[0] - p1[0]) * c1, p1[1] + (a[1] - p1[1]) * c1), (p1[0] + (z[0] - p1[0]) * c2, p1[1] + (z[1] - p1[1]) * c2)])
        start, end = float(h["start"]), float(h["ended"]) if h["ended"] != "-" else until
        on = [q for q in p if start <= q[0] <= end]
        if on:
            m["off"] = max(min(to_path(q[1:3], way) for way in ways) for q in on)
            m["aside"] = max(min(to_path(q[1:3], way) for way in ways + on_past) for q in on)
            at, spot, before = on[-1], ways[0][-2], ways[0][-3]
            along = hypot(spot[0] - before[0], spot[1] - before[1]) or 1
            m["past"] = ((at[1] - spot[0]) * (spot[0] - before[0]) + (at[2] - spot[1]) * (spot[1] - before[1])) / along
        if h["end"] != "-" and m["stand"] is not None and len(r["hops"]) == 1:
            e = turn(*map(float, h["end"].split(",")))
            m["slide"] = hypot(m["at"][1] - e[0], m["at"][2] - e[1])
    elif m["stand"] is not None:
        stops = [q for i, q in enumerate(way) if "mstp" in q[5] and all("mstp" in n[5] for n in way[i:])]
        m["slide"] = hypot(m["at"][1] - stops[0][1], m["at"][2] - stops[0][2]) if stops else 0
    # How near his middle came to the wall end's face or to the squadmate's middle: in his first hop, and up to the cover.
    m["block"] = m["blockAll"] = None
    walls = ("wall", "shut", "corner", "back")
    if r["obstacle"] and "blockAt" in r and (r["wall"] or r["obstacle"] not in walls):
        ahead, aside = (float(v) for v in str(r["blockAt"]).strip("[]").split(","))
        since = 0.3 if r["obstacle"] == "late" else 0
        # The wall across the straight line of "corner" and "back" is turned with it, the others lie across his course.
        t = b if r["obstacle"] in ("corner", "back") else 0

        def near(q):
            x, y = q[1] - aside, q[2] - ahead
            if r["obstacle"] not in walls:
                return hypot(x, y)
            along, across = x * cos(t) - y * sin(t), x * sin(t) + y * cos(t)
            dx, dy = abs(along) - r["wall"][0], abs(across) - r["wall"][1]
            return max(dx, dy) if dx < 0 and dy < 0 else hypot(max(0, dx), max(0, dy))
        m["blockAll"] = min(near(q) for q in p if since <= q[0] <= max(until, r.get("overAt", until)))
        ended = float(r["hops"][0]["ended"]) + 0.3 if r["hops"] and r["hops"][0]["ended"] != "-" else until
        m["block"] = min((near(q) for q in way if since <= q[0] <= ended), default=None)
    m["mode"] = r["hops"][0]["mode"] if r["hops"] and r["hops"][0]["mode"] != "-" else r["mode"] if r.get("mode") == "left" else "-"
    m["hopped"] = len(r["hops"])
    m["clean"] = bool(CLEAN.match(str(r.get("back", "")))) if "back" in r else None
    # Phase 3 is a trial followed to its end. A wave can end before a late starter has shown what he does next.
    m["obeyed"] = "obeyed" in r if "orderAt" in r and ("obeyed" in r or r["phase"] == 3) else None
    m["on"] = "onAt" in r if r["after"] == "waypoint" and "overAt" in r and ("onAt" in r or r["phase"] == 3) else None
    frames = r["way"].strip("[]").split(",") if "way" in r else None
    m["frames"], m["turns"], m["maxTurn"] = map(float, frames[:3]) if frames else (None,) * 3
    m["checks"] = r.get("checks")
    m["ms"] = r.get("ms")
    m["step"], m["jump"] = r["step"], r["jump"]
    return m


def mid(values, form="{:.2f}"):
    got = [v for v in values if v is not None]
    return form.format(median(got)) if got else "-"


def spread(values):
    got = [v for v in values if v is not None]
    if not got:
        return "-"
    q = quantiles(got, n=4) if len(got) > 3 else (min(got), 0, max(got))
    return f"{median(got):.2f} [{q[0]:.2f}-{q[2]:.2f}]" + (f" {len(got)}/{len(values)}" if len(got) < len(values) else "")


def rate(values):
    got = [v for v in values if v is not None]
    return f"{sum(got)}/{len(got)}" if got else "-"


def middle(cells, key, name):
    """The median of a cell, when at least half of its trials got there."""
    got = [m[name] for c in cells.get(key, []) if c for m in [c[1]]]
    there = [v for v in got if v is not None]
    return median(there) if got and len(there) >= len(got) / 2 else None


def load(path):
    with path.open() as f:
        return [(r["gait"], int(r["bearing"]), int(r["distance"]), r["check"], int(r["refused"]), r["reached"] == "yes") for r in csv.DictReader(f, delimiter="\t")]


def gains(cells, weights, reach):
    """Seconds sooner than bCombat today, over the refused moving requests of the fights."""
    print("\n### Seconds sooner than bCombat today, weighted by the refused requests of the fights (positive is sooner)\n")
    print("| fps | on | method | weight measured | 0.5 m | 2 m | stands | cells with 5% of the weight that are later at the cover |")
    print("|" + " --- |" * 8)
    names = ("half", "two", "stand")
    all_weights = Counter()
    for g, b, d, _, n, _ in load(weights):
        all_weights[g, b, d] += n
    for fps, on in sorted({k[:2] for k in cells}):
        def gain(g, b, d, method, name):
            # A crouched man keeps his crouched run. A man on his way down is left to Arma: nothing gained.
            method = "carry" if method == "upright" and g in CROUCHED else method
            if g == "dive" and method != "brake":
                return 0
            now, then = (middle(cells, (fps, on, g, b, d, "", m), name) for m in ("today", method))
            return None if now is None or then is None else now - then
        for method in METHODS[2:]:
            if not any(k[:2] == (fps, on) and k[6] == method for k in cells):
                continue
            line, late, weight = [], [], []
            for name in names:
                got = [(gain(*k, method, name), n) for k, n in all_weights.items()]
                got = [(v, n) for v, n in got if v is not None]
                if not got:
                    line.append(None)
                    continue
                line.append(sum(v * n for v, n in got) / sum(n for _, n in got))
                weight.append(f"{sum(n for _, n in got) / all_weights.total():.0%}")
            for k, n in all_weights.items():
                v = gain(*k, method, "stand")
                if v is not None and n >= 0.05 * all_weights.total() and v < 0:
                    late.append(f"{k[0]} {k[1]}° {k[2]} m {-v:.2f} s")
            print(f"| {fps} | {on} | {method} | {' / '.join(weight)} | " + " | ".join("-" if v is None else f"{v:+.2f}" for v in line) + f" | {', '.join(late) or 'none'} |")
        if reach:
            asked = load(reach)
            total = sum(a[4] for a in asked)
            for choice, use in (("carried where the check allows it, else turn", {"carry": "upright", "turn": "turn"}), ("turn alone", {"carry": "turn", "turn": "turn"}), ("clear alone, where the ground past the spot is free too", {"carry": "clear", "turn": "clear"})):
                line = []
                for name in names:
                    cells_ = [(g, b, d, "left" if choice.startswith("clear") and not free else c, n) for g, b, d, c, n, free in asked]
                    got = [(0 if c == "left" else gain(g, b, d, use[c], name), n, c) for g, b, d, c, n in cells_]
                    got = [(v, n, c) for v, n, c in got if v is not None]
                    in_reach = [(v, n) for v, n, c in got if c != "left"]
                    line.append(f"{sum(v * n for v, n in in_reach) / max(1, sum(n for _, n in in_reach)):+.2f} / {sum(v * n for v, n, _ in got) / max(1, sum(n for _, n, _ in got)):+.2f}")
                print(f"| {fps} | {on} | over the requests of the dry run, {choice}: taken over / all refused | {total} asked | " + " | ".join(line) + " | |")


def criteria(cells):
    """What the criteria for ground, hand-back and turning ask of every method, over all of its trials."""
    print("\n### Ground, hand-back and turning over all trials\n")
    print("| fps | on | panel | method | attempted | valid | took over | off the checked ground, 99% / most, m | by more than 0.3 m | the same without the way past the spot, most, m | past the spot, 99% / most, m | nearest obstacle in the hop, m | within 0.35 m of a man or 0.1 m of a wall: in the hop / at all | jump above his pace, most, m | step, most, m | turn a frame, 99% / most | body and speed back | took the order | went on along the waypoint |")
    print("|" + " --- |" * 19)
    groups = defaultdict(list)
    for (fps, on, gait, _, _, obstacle, method), got in cells.items():
        panel = "main" if not obstacle else obstacle if obstacle in ("squad", "corner") else "past" if obstacle in ("beyond", "back") else "blocked"
        groups[fps, on, "still" if gait == "still" else panel, method] += [(c, obstacle) for c in got]
    for (fps, on, panel, method), all_ in sorted(groups.items(), key=lambda g: (*g[0][:3], METHODS.index(g[0][3]))):
        got = [(c[1], o) for c, o in all_ if c]
        ms = [m for m, _ in got]
        # Ground and obstacles are judged where the method took him over. A man it left alone is moved by the shipped code.
        mine = [(m, o) for m, o in got if panel == "still" or method not in TAKES or m["mode"].startswith(("carry", "turn"))]
        col = lambda k: sorted(m[k] for m in (ms if k in ("jump", "step", "maxTurn") else [m for m, _ in mine]) if m.get(k) is not None)
        high = lambda v, form="{:.2f}": f"{form.format(v[min(len(v) - 1, int(len(v) * 0.99))])} / {form.format(v[-1])}" if v else "-"
        limit = lambda o: 0.35 if o in ("man", "late", "beyond") else 0.1
        near = [sum(m[k] is not None and m[k] < limit(o) for m, o in mine) for k in ("block", "blockAll")]
        obstacles = [m for m, o in mine if m["block"] is not None]
        print("| " + " | ".join(map(str, [fps, on, panel, method, len(all_), len(got), sum(m["mode"].startswith(("carry", "turn")) for m in ms), high(col("off")), f"{sum(v > 0.3 for v in col('off'))} of {len(col('off'))}", f"{col('aside')[-1]:.2f}" if col("aside") else "-", high(col("past")),
                                          f"{min(col('block')):.2f}" if col("block") else "-", f"{near[0]} / {near[1]} of {len(obstacles)}" if obstacles else "-", f"{col('jump')[-1]:.2f}", f"{col('step')[-1]:.2f}",
                                          high(col("maxTurn"), "{:.0f}°"), rate([m["clean"] for m in ms]), rate([m["obeyed"] for m in ms]), rate([m["on"] for m in ms])])) + " |")


def costs(cells, on="server"):
    """Seconds until he stands at the cover as a start and a pace, over 3, 6 and 10 m."""
    print(f"\n### Seconds to stand at the cover: a start and a second for so many metres (least squares over the medians at 3, 6 and 10 m; both caps; {on})\n")
    print("| gait | method | " + " | ".join(f"{b}°" for b in (0, 45, 90, 135, 180)) + " |\n|" + " --- |" * 7)
    for gait in GAITS:
        for method in METHODS:
            line = []
            for b in (0, 45, 90, 135, 180):
                points = []
                for d in (3, 6, 10):
                    got = [c[1]["stand"] for fps in (30, 60) for c in cells.get((fps, on, gait, b, d, "", method), []) if c]
                    there = [v for v in got if v is not None]
                    if got and len(there) >= len(got) / 2:
                        points.append((d, median(there)))
                if len(points) < 2:
                    line.append("-")
                    continue
                x, y = mean(p[0] for p in points), mean(p[1] for p in points)
                slope = sum((p[0] - x) * (p[1] - y) for p in points) / sum((p[0] - x) ** 2 for p in points)
                line.append(f"{y - slope * x:.2f} + d/{1 / slope:.1f}" + ("*" if len(points) < 3 else "") if slope > 0 else "-")
            if any(v != "-" for v in line):
                print(f"| {gait} | {method} | " + " | ".join(line) + " |")


def stops(cells):
    """How far a hop slides from the moment its stop is asked for, by how long before that he took his last step."""
    print("\n### Slide of the hops that arrived, by the time between his last step and the stop\n")
    print("| stop | method | asked within 0.05 s of a step: hops, slide, two steps or more | asked later | past the spot, 90% / 99% / most, m |\n|" + " --- |" * 5)
    groups = defaultdict(list)
    for (_, _, _, _, _, obstacle, method), got in cells.items():
        for r, m in (c for c in got if c):
            if not r["hops"] or obstacle in ("late", "man"):
                continue
            h = r["hops"][0]
            if h["result"] != "arrived" or h["brake"] == "-":
                continue
            asked, p = float(h["brake"]) + 0.001, m["p"]
            steps = [(q[0], hypot(q[1] - o[1], q[2] - o[2])) for o, q in zip(p, p[1:]) if hypot(q[1] - o[1], q[2] - o[2]) > 0.05]
            before, after = [t for t, _ in steps if t <= asked], [d for t, d in steps if asked < t < asked + 1]
            if before and after:
                own = "bCombat" if method in ("today", "brake") else "prototype"
                groups["upright" if "perc" in h["stop"].lower() else "crouched", own].append((asked - before[-1], sum(after), sum(d > 0.3 for d in after) > 1, m["past"]))
    for (stop, own), rows in sorted(groups.items()):
        line = []
        for part in ([r for r in rows if r[0] < 0.05], [r for r in rows if r[0] >= 0.05]):
            line.append(f"{len(part)}, {median(r[1] for r in part):.2f} m, {sum(r[2] for r in part)}" if part else "-")
        past = sorted(r[3] for r in rows if r[3] is not None)
        print(f"| {stop} | {own} | " + " | ".join(line) + f" | {past[int(len(past) * 0.9)]:.2f} / {past[int(len(past) * 0.99)]:.2f} / {past[-1]:.2f} |")


def by_bearing(cells, weights, on="server"):
    """The refused requests of the fights as they are spread, by bearing: the times of each method."""
    print(f"\n### By bearing, weighted by the refused requests of the fights, {on}: 2 m nearer / stands, s\n")
    all_weights = Counter()
    for g, b, d, _, n, _ in load(weights):
        all_weights[g, b, d] += n
    print("| fps | bearing | share of the refused | " + " | ".join(METHODS) + " |\n|" + " --- |" * (3 + len(METHODS)))
    for fps in sorted({k[0] for k in cells if k[1] == on}):
        for b in (0, 45, 90, 135, 180, None):
            line = []
            for method in METHODS:
                pair = []
                for name in ("two", "stand"):
                    got = []
                    for (g, b1, d), n in all_weights.items():
                        if b is not None and b1 != b:
                            continue
                        use = "carry" if method == "upright" and g in CROUCHED else "turn" if g == "dive" and method in TAKES else method
                        v = middle(cells, (fps, on, g, b1, d, "", use), name)
                        if v is not None:
                            got.append((v, n))
                    pair.append(f"{sum(v * n for v, n in got) / sum(n for _, n in got):.2f}" if got else "-")
                line.append(" / ".join(pair))
            share = sum(n for (_, b1, _), n in all_weights.items() if b is None or b1 == b) / all_weights.total()
            print(f"| {fps} | {'all' if b is None else f'{b}°'} | {share:.0%} | " + " | ".join(line) + " |")


def write(cells, path, order):
    head = ("fps on gait bearing distance obstacle method attempted valid excluded half_n half_s two_n two_s two_q1 two_q3 stand_n stand_s stand_q1 stand_q3 miss_m stray_m off_checked_max_m off_checked_aside_max_m past_spot_max_m "
            "slide_m turns max_turn_deg max_step_m max_jump_m obstacle_first_hop_min_m obstacle_min_m carried turned left clean obeyed goes_on command").split()
    with path.open("w") as f:
        w = csv.writer(f, delimiter="\t", lineterminator="\n")
        w.writerow(head)
        for key in sorted(cells, key=order):
            got = [c[1] for c in cells[key] if c]
            col = lambda k: [m[k] for m in got if m.get(k) is not None]
            num = lambda v, form="{:.2f}": "" if v is None else form.format(v)
            med = lambda k, form="{:.2f}": num(median(col(k)) if col(k) else None, form)
            quart = lambda k: [num(q) for q in quantiles(col(k), n=4)[::2]] if len(col(k)) > 3 else ["", ""]
            most = lambda k: num(max(col(k)) if col(k) else None)
            of = lambda k: f"{sum(col(k))}/{len(col(k))}" if col(k) else ""
            fps, on, gait, bearing, dist, obstacle, method = key
            panel = {"": "main", "squad": "squad", "corner": "corner", "beyond": "past", "back": "past"}.get(obstacle, "blocked") if on.startswith("server") else "client"
            panel = "clear" if method == "clear" and panel == "main" else "raised" if gait in ("crouchup", "stalkup") else panel
            far = on.endswith("far")
            panel = {"client": "finalclient"}.get(panel, "final") if far else panel
            command = f"start/run.py start/start.sqf 1 --fps {fps}{' --plain' if method == 'arma' else ''}{' --hc' if on.startswith('client') else ''} --set '{"MS_back=2.4;" if far else ""}MS_panel=\"{panel}\";MS_only=[\"{gait}\",{bearing},{dist},\"{method}\",\"{obstacle}\"];MS_reps=16;' --out OUT"
            w.writerow([fps, on, gait, bearing, dist, obstacle, method, len(cells[key]), len(got), len(cells[key]) - len(got), len(col("half")), med("half"), len(col("two")), med("two"), *quart("two"),
                        len(col("stand")), med("stand"), *quart("stand"), med("miss"), med("stray"), most("off"), most("aside"), most("past"), med("slide"), med("turns", "{:.0f}"), most("maxTurn"), most("step"), most("jump"),
                        *(num(min(col(k)) if col(k) else None) for k in ("block", "blockAll")), *(sum(m["mode"].startswith(k) for m in got) for k in ("carry", "turn", "left")), of("clean"), of("obeyed"), of("on"), command])


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("paths", type=Path, nargs="+")
    parser.add_argument("--weights", type=Path, help="refused requests by cell, written by ../fights/read.py --weights")
    parser.add_argument("--reach", type=Path, help="the same from missions with the dry run of the prototype")
    parser.add_argument("--replace", type=Path, action="append", default=[], help="a folder whose cells take the place of the same cells elsewhere; may be given again")
    parser.add_argument("--tsv", type=Path, help="write one line a cell")
    args = parser.parse_args()
    files = [f for p in args.paths + args.replace for f in (sorted(p.glob("start-*.rpt")) if p.is_dir() else [p])]
    cells, out, whys, health = defaultdict(list), Counter(), defaultdict(Counter), []
    replaced, stuck = set(), []
    for meta, perf, rs in trials(sorted(files, key=lambda f: not any(a in f.parents for a in args.replace)), args.replace):
        if meta["stuck"]:
            stuck.append((meta["fps"], meta["mission"], "without the mod" if not any("accepted" in r for r in rs) else "with it"))
            continue
        health.append((meta["fps"], float(perf["fps"]), float(perf["simPerWall"]), meta["ok"]))
        for r in rs:
            key = (r["fps"], r["machine"], r["gait"], r["bearing"], r["dist"], r["obstacle"], r["method"])
            if meta["again"]:
                replaced.add(key)
            elif key in replaced:
                continue
            m = measure(r)
            if isinstance(m, str):
                out[key[:3] + (r["method"], m)] += 1
                cells[key].append(None)
            else:
                cells[key].append((r, m))
                if r.get("notCarried"):
                    whys[r["gait"], r["bearing"], r["dist"], r["obstacle"], r["method"]][r["notCarried"] + (" / " + r["left"] if "left" in r else "")] += 1
    print(len(health), "missions; frames a second", {cap: f"{min(h[1] for h in health if h[0] == cap)}" for cap in {h[0] for h in health}}, "passed", sum(h[3] for h in health))
    print("left out, every soldier in the drag pose:", stuck or "none")
    print("excluded:", dict(out) or "none")
    order = lambda k: (k[0], k[1], GAITS.index(k[2]), k[3], k[4], k[5], METHODS.index(k[6]))
    print("\n| fps | on | gait | bearing | m | obstacle | method | n | 0.5 m, s | 2 m, s | stands, s | miss, m | stray, m | off checked, m | past the spot, m | slide, m | turns | max turn | max step | jump | started | nearest obstacle in the first hop, m | nearest at all, m | clean | obeys | goes on |")
    print("|" + " --- |" * 26)
    for key in sorted(cells, key=order):
        got = [c for c in cells[key] if c]
        if not got:
            continue
        ms = [m for _, m in got]
        col = lambda k: [m[k] for m in ms]
        print("| " + " | ".join(map(str, [*key[:6], key[6], f"{len(got)}/{len(cells[key])}", mid(col("half")), spread(col("two")), spread(col("stand")), mid([m.get("miss") for m in ms]),
                                          mid(col("stray")), f"{max((o for o in col('off') if o is not None), default=-1):.2f}", f"{max((o for o in col('past') if o is not None), default=-1):.2f}", mid(col("slide")), mid(col("turns"), "{:.0f}"),
                                          mid(col("maxTurn"), "{:.0f}"), f"{max(col('step')):.2f}", f"{max(col('jump')):.2f}", " ".join(f"{k} {n}" for k, n in Counter(col("mode")).most_common()), *(f"{min((b for b in col(k) if b is not None), default=-1):.2f}" for k in ("block", "blockAll")), rate(col("clean")), rate(col("obeyed")), rate(col("on"))])) + " |")
    criteria(cells)
    ons = sorted({k[1] for k in cells if k[1].startswith("server")})
    for on in ons:
        costs(cells, on)
    stops(cells)
    if args.weights:
        for on in ons:
            by_bearing(cells, args.weights, on)
        gains(cells, args.weights, args.reach)
    if args.tsv:
        write(cells, args.tsv, order)
    print("\nwhy the stride was not carried / why he was left to the shipped code:")
    for k, c in sorted(whys.items(), key=str):
        print("  ", *k, dict(c))


if __name__ == "__main__":
    main()
