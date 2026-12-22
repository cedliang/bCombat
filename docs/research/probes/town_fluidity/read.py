"""Read town missions and score every squad on both sides of the trade. Standard library only.

read.py DIRECTORY [DIRECTORY ...] --json out.json     one row per squad
"""
import argparse
import ast
import gzip
import json
import math
from pathlib import Path
from statistics import mean, median

HERE = Path(__file__).resolve().parent
GONE = 90
FIELDS = ("command", "plan", "px", "py", "lead", "stance", "task", "hold", "moving", "suppression", "shots", "hits",
          "sight", "exposed", "near", "assigned", "paused", "behaviour")
TAGS = ("p", "s", "order", "clock", "squad", "edit", "foes", "gone", "noted", "config", "cross", "path")


def routes():
    text = (HERE / "routes.sqf").read_text().split("\n", 1)[1]
    return {r[0]: r for r in json.loads(text)}


ROUTES = routes()


def load(path):
    with gzip.open(path, "rt") as f:
        meta = json.loads(f.readline())
        rows = {t: [] for t in TAGS}
        for line in f:
            if "[TF] " in line:
                kind, _, body = line.split("[TF] ", 1)[1].strip().partition(" ")
                if kind in rows:
                    rows[kind].append(ast.literal_eval(body.rstrip('"')))
    squads = {}
    for index, name, start, goal, edit, behaviour in rows["squad"]:
        r = ROUTES[name]
        origin = r[2]
        squads[index] = dict(name=name, origin=origin, way=[(w[0] - origin[0], w[1] - origin[1]) for w in r[5]], times=[], tracks=[[] for _ in range(6)], slow={},
                             goal=[(goal if meta["scene"] == "march" else r[3])[i] - origin[i] for i in (0, 1)], edit=[r[4][i] - origin[i] for i in (0, 1)],
                             orders=[], foes=[], crossed=[])
    for index, t, row in rows["p"]:
        s = squads[index]
        s["times"].append(t / 100)
        for i in range(6):
            s["tracks"][i].append((row[2 * i] / 10, row[2 * i + 1] / 10))
    for index, t, first, members in rows["s"]:
        cell = squads[index]["slow"].setdefault(t / 100, [None] * 6)
        for i, m in enumerate(members):
            cell[first + i] = dict(zip(FIELDS, m, strict=True))
    for who, t, kind, to, command in rows["order"]:
        if t < 0:
            continue
        squads[who // 6]["orders"].append((t / 100, who % 6, kind, command, to))
    for index, places in rows["foes"]:
        squads[index]["foes"] = [[p[i] - squads[index]["origin"][i] for i in (0, 1)] for p in places]
    # Runs recorded before the nine-line check logged any hit, corners included. They say nothing about walls.
    checked = all(len(r) > 3 for r in rows["cross"])
    for who, t, _, *found in rows["cross"] if checked else ():
        if found[0]:
            door = len(found) > 2 and any("door" in part.lower() or "gate" in part.lower() for part in found[2])
            squads[who // 6]["crossed"].append((t / 100, who % 6, found[1] + (" door" if door else "")))
    for s in squads.values():
        s["checked"] = checked
    for row in rows["edit"]:
        squads[row[0]]["edited"] = row[1] / 100
        squads[row[0]]["first_live"] = row[2]
        # The engine can nudge a waypoint. Score against the point it accepted.
        squads[row[0]]["edit"] = [row[3][i] - squads[row[0]]["origin"][i] for i in (0, 1)]
    return meta, squads, rows


def runs(flags):
    """Yield (value, first, last+1) for consecutive equal flags."""
    first = 0
    for i in range(1, len(flags) + 1):
        if i == len(flags) or flags[i] != flags[first]:
            yield flags[first], first, i
            first = i


def index_at(times, t):
    return min(range(len(times)), key=lambda i: abs(times[i] - t))


def longest_hold(times, tracks, first, last, need, radius=5.0, stride=3, valid=None):
    """Longest time for which the same `need` soldiers each stay near where they stood when it began, with its samples."""
    best = 0.0, first, first
    for a in range(first, last, stride):
        if times[last - 1] - times[a] <= best[0]:
            break
        inside = set(range(len(tracks)))
        b = a
        while b < last and (valid is None or valid[b]):
            inside = {i for i in inside if math.dist(tracks[i][a], tracks[i][b]) <= radius}
            if len(inside) < need:
                break
            b += 1
        if b > a:
            best = max(best, (times[b - 1] - times[a], a, b - 1), key=lambda held: held[0])
    return best


def leg(times, tracks, goal, first, last):
    """How a squad moved between two samples. Speeds use one second, long enough to swamp decimetre rounding."""
    span = 4
    out = {}
    steps = range(first, last - span)
    speed = [[math.dist(tr[i], tr[i + span]) / (times[i + span] - times[i]) for i in steps] for tr in tracks]
    close = [[(math.dist(tr[i], goal) - math.dist(tr[i + span], goal)) / (times[i + span] - times[i]) for i in steps] for tr in tracks]
    n = len(steps)
    out["four_advancing"] = mean(sum(c[k] > 1 for c in close) >= 4 for k in range(n))
    out["four_moving"] = mean(sum(v[k] > 1 for v in speed) >= 4 for k in range(n))
    out["mean_moving"] = mean(sum(v[k] > 1 for v in speed) for k in range(n))
    out["nobody_moving"] = mean(all(v[k] < 0.3 for v in speed) for k in range(n))
    out["still_share"] = mean(mean(x < 0.3 for x in v) for v in speed)
    gains = [math.dist(tr[first], goal) - math.dist(tr[last - 1], goal) for tr in tracks]
    walked = [sum(math.dist(tr[i], tr[i + 2]) for i in range(first, last - 2, 2)) for tr in tracks]
    out["gain"], out["least_gain"], out["lead_gain"], out["best_gain"] = mean(gains), min(gains), gains[0], max(gains)
    out["walked"] = mean(walked)
    out["useful_walk"] = sum(gains) / max(sum(walked), 1)
    strides, brief, waits, long_wait = [], 0, [], 0.0
    for tr, v in zip(tracks, speed):
        marks = [2 if x > 1 else 0 if x < 0.3 else 1 for x in v]
        go = [m == 2 for m in marks]
        parts = list(runs(go))
        for j, (value, a, b) in enumerate(parts):
            if value:
                strides.append(math.dist(tr[first + a], tr[first + b - 1 + span]))
            elif 0 < j < len(parts) - 1 and times[first + b] - times[first + a] <= 1.5 and min(v[a:b]) < 0.6:
                brief += 1
        # A wait begins when he stops for two seconds and ends when he is three metres from that spot.
        k = 0
        while k < n:
            if v[k] < 0.3 and all(x < 0.3 for x in v[k:k + 5]):
                a = k
                while k < n and math.dist(tr[first + a], tr[first + k]) < 3:
                    k += 1
                waits.append((times[first + min(k, n - 1)] - times[first + a], k < n))
                long_wait += waits[-1][0] if waits[-1][0] > 20 else 0
            else:
                k += 1
    total = times[last - 1] - times[first]
    out["stride_m"] = mean(strides) if strides else 0
    out["long_stride_share"] = sum(s for s in strides if s >= 10) / max(sum(strides), 1)
    out["brief_stops_100m"] = 100 * brief / max(sum(walked), 1)
    out["brief_stops"] = brief / 6
    out["waits"] = len(waits) / 6
    out["wait_median"] = median(w for w, _ in waits) if waits else 0
    out["wait_mean"] = mean(w for w, _ in waits) if waits else 0
    out["wait_p90"] = sorted(w for w, _ in waits)[int(0.9 * (len(waits) - 1))] if waits else 0
    out["long_wait_share"] = long_wait / (6 * total)
    # Walking without getting anywhere: 20 s in which he covers 10 m but never leaves a 4 m circle around his mean place.
    circles, size = 0, 80
    windows = range(first, last - size, 8)
    for tr in tracks:
        for a in windows:
            part = tr[a:a + size + 1]
            if sum(math.dist(part[i], part[i + 2]) for i in range(0, size - 1, 2)) >= 10:
                cx, cy = mean(p[0] for p in part), mean(p[1] for p in part)
                circles += max(math.dist(p, (cx, cy)) for p in part) <= 4
    out["circling_share"] = circles / max(6 * len(windows), 1)
    return out


def delay(times, tracks, goal, first, last, metres):
    """Mean seconds until each man is that much nearer the goal. A man who never gets there counts the whole window."""
    out = []
    for tr in tracks:
        base = math.dist(tr[first], goal)
        out.append(next((times[i] - times[first] for i in range(first, last) if base - math.dist(tr[i], goal) >= metres),
                        times[last - 1] - times[first]))
    return mean(out)


def along(way, point):
    """Metres of street route behind the nearest route point. Checks straight-line progress on routes that bend."""
    return 10 * min(range(len(way)), key=lambda i: math.dist(way[i], point))


def spread(tracks, i):
    mid = (median(tr[i][0] for tr in tracks), median(tr[i][1] for tr in tracks))
    gaps = [math.dist(tr[i], tracks[0][i]) for tr in tracks[1:]]
    away = [math.dist(tr[i], mid) for tr in tracks]
    return max(gaps), max(away), sum(a > 50 for a in away), sum(a > 100 for a in away)


def score(meta, squad):
    scene = meta["scene"]
    times, tracks = squad["times"], squad["tracks"]
    turn = index_at(times, squad["edited"])
    end = len(times)
    row = dict(scene=scene, arm=meta["arm"], block=meta["block"], route=squad["name"])
    goal = squad["goal"]
    lead_far = [math.dist(tracks[0][i], goal) >= 40 for i in range(end)]
    first = index_at(times, 0)
    if scene != "contact":
        part = leg(times, tracks, goal, first, turn)
        row.update(part)
        hold, *_ = longest_hold(times, tracks, first, turn, 5, valid=lead_far)
        row.update(stall=hold, stall30=hold >= 30, stall60=hold >= 60, stall120=hold >= 120)
        row["lead_gap"], row["mid_gap"], row["over50"], row["over100"] = spread(tracks, turn)
        row["start_s"] = delay(times, tracks, goal, first, turn, 10)
        route = [along(squad["way"], tr[turn]) - along(squad["way"], tr[first]) for tr in tracks]
        row["route_gain"], row["route_least"] = mean(route), min(route)
    after = leg(times, tracks, squad["edit"], turn, end)
    gains = [math.dist(tr[turn], squad["edit"]) - math.dist(tr[end - 1], squad["edit"]) for tr in tracks]
    old = [math.dist(tr[turn], goal) - math.dist(tr[end - 1], goal) for tr in tracks]
    row["edit_gain"], row["edit_least"], row["edit_lead"] = mean(gains), min(gains), gains[0]
    row["edit_followed"] = sum(g >= 10 for g in gains) / 6
    row["edit_astray"] = sum(g < 0 and o > 15 for g, o in zip(gains, old)) / 6
    row["edit_all"] = float(min(gains) >= 10)
    row["edit_start_s"] = delay(times, tracks, squad["edit"], turn, end, 10)
    row["edit_four_moving"] = after["four_moving"]
    row["edit_stall"], *_ = longest_hold(times, tracks, turn, end, 5)
    row["end_lead_gap"], row["end_mid_gap"], row["end_over50"], row["end_over100"] = spread(tracks, end - 1)
    last = squad["slow"][max(squad["slow"])]
    plan = (last[0]["px"], last[0]["py"])
    row["edit_plan"] = float(math.dist(plan, squad["edit"]) < 5)
    slow = sorted(squad["slow"].items())
    kinds = [o[2] for o in squad["orders"] if o[0] < squad["edited"]]
    row["orders"], row["order_moves"] = len(kinds) - kinds.count("alarm"), kinds.count("move")
    if squad["checked"]:
        row["walls"] = len(squad["crossed"]) / 6
        row["walls_km"] = 1000 * row["walls"] / max(leg(times, tracks, goal, first, end)["walked"], 1)
    row["split_lead"] = mean(mean(m["lead"] != 0 for m in cell[1:]) for t, cell in slow if t < squad["edited"])
    if scene == "contact":
        row.update(fight(times, tracks, slow, goal, squad))
    return row


def fight(times, tracks, slow, goal, squad):
    """What each man did between first contact and the moment the opponents left, then how the squad picked up again."""
    out = {}
    met = [t for t, cell in slow if t < GONE and any(m["exposed"] or m["sight"] >= 50 for m in cell)]
    fired = [t for t, cell in slow if t < GONE and any(m["shots"] for m in cell)]
    out["met"], out["met_at"] = float(bool(met)), met[0] if met else None
    out["fired_at"] = fired[0] if fired else None
    span = 4
    kinds = ("moving", "slow", "firing", "watching", "sheltered", "open")
    if met:
        tally = dict.fromkeys(kinds, 0)
        total = exposed = still = 0
        shots_then = [[(t, cell[i]["shots"]) for t, cell in slow] for i in range(6)]
        for t, cell in slow:
            if not met[0] <= t < GONE - 1:
                continue
            k = index_at(times, t)
            for i, m in enumerate(cell):
                total += 1
                exposed += m["exposed"]
                v = math.dist(tracks[i][k], tracks[i][min(k + span, len(times) - 1)])
                recent = m["shots"] - next(n for s, n in reversed(shots_then[i]) if s <= max(t - 3, slow[0][0]))
                ahead = next((n for s, n in shots_then[i] if s >= t + 1), m["shots"]) - m["shots"]
                if v > 1:
                    kind = "moving"
                elif v >= 0.3:
                    kind = "slow"
                else:
                    still += 1
                    # In order of use: shooting, a clear view, out of sight, and last standing where an opponent can hit him.
                    kind = "firing" if recent + ahead > 0 else "watching" if m["sight"] >= 50 else "open" if m["exposed"] else "sheltered"
                tally[kind] += 1
        for kind in kinds:
            out["did_" + kind] = tally[kind] / total
        out["exposed_share"] = exposed / total
    a, b = index_at(times, met[0] if met else 0), index_at(times, GONE)
    part = leg(times, tracks, goal, a, b) if b - a > 40 else {}
    for key in ("four_moving", "four_advancing", "gain", "least_gain", "brief_stops_100m", "still_share"):
        out["fight_" + key] = part.get(key)
    cell = [c for t, c in slow if t < GONE][-1]
    out["shots"] = sum(m["shots"] for m in cell) / 6
    out["shooters"] = sum(m["shots"] > 0 for m in cell) / 6
    out["hits"] = sum(m["hits"] for m in cell) / 6
    turn = index_at(times, squad["edited"])
    # From where the fight left each man. Ten metres nearer the goal counts as going again.
    out["resume_s"] = delay(times, tracks, goal, b, turn, 10)
    out["resumed"] = sum(any(math.dist(tr[b], goal) - math.dist(p, goal) >= 10 for p in tr[b:turn]) for tr in tracks) / 6
    # Squads that settle leave COMBAT. The mode belongs to the group, but read all six.
    after = [(t, sum(m["behaviour"] == 3 for m in cell)) for t, cell in slow if t >= GONE]
    out["settled_s"] = next((t for t, n in after if n == 0), after[-1][0]) - GONE
    out["settled"] = float(any(n == 0 for _, n in after))
    out["combat_after"] = mean(n / 6 for t, n in after if t >= GONE + 5)
    out["alarms"] = len([o for o in squad["orders"] if o[2] == "alarm" and o[0] < GONE])
    tail = leg(times, tracks, goal, b, len(times))
    out["after_four_moving"], out["after_still_share"] = tail["four_moving"], tail["still_share"]
    out["lull_gain"] = mean(math.dist(tr[b], goal) - math.dist(tr[turn], goal) for tr in tracks)
    out["lead_gap"], out["mid_gap"], out["over50"], out["over100"] = spread(tracks, b)
    return out


def clock(rows):
    """Simulated seconds per wall second, mean frames per second and the worst gap between frames."""
    last = rows["clock"][-1]
    return dict(sim_ratio=last[0] / last[1], fps=last[2] / (last[1] / 100), worst_ms=max(c[3] for c in rows["clock"]),
                recorder_share=last[4] / 1000 / (last[1] / 100))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directories", nargs="+", type=Path)
    parser.add_argument("--json", type=Path, required=True)
    args = parser.parse_args()
    out, missions, rejected = [], [], []
    for folder in args.directories:
        for path in sorted(folder.glob("*.rpt.gz")):
            meta, squads, rows = load(path)
            if meta["scene"] not in ("travel", "aware", "contact", "march"):
                continue
            if not meta["ok"]:
                rejected.append(dict(file=path.name, failed=meta["failed"], errors=meta["errors"]))
                continue
            missions.append(dict(file=path.name, arm=meta["arm"], block=meta["block"], scene=meta["scene"],
                                 pbo=(meta["build"] or {}).get("pbo_sha256"), load=meta["load"], fixture=meta["fixture"], **clock(rows)))
            out += [score(meta, s) for s in squads.values()]
    args.json.write_text(json.dumps(dict(missions=missions, rejected=rejected, squads=out), indent=1) + "\n")
    print(len(missions), "missions", len(out), "squads", len(rejected), "rejected")


if __name__ == "__main__":
    main()
