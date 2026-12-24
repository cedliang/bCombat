"""Reads the logs of run.py: what a cover request looks like and where its time goes.

    python3 -I docs/research/probes/moving_start/fights/read.py DIR [--scene cover80-35-aware ...] [--cells FILE]

Without --scene the 104 missions of the panel are read (course 35, AWARE). --cells writes the counts by scene, frame cap,
motion, gait, bearing, distance and first order. --weights writes the refused moving requests by the cells of Part 2,
with the answer of the prototype's check where it was asked.
"""
import argparse
from collections import Counter, defaultdict
import csv
import json
from math import atan2, cos, degrees, hypot, radians
from pathlib import Path
import re
from statistics import mean, median, quantiles

FIELDS = ("t trigger what x y cx cy speed course dir stance anim damage legs cmd plan leads alive behind level stop unitPos "
          "half two near still order orderT orderWhy end endT endD").split()
NUMBERS = "t x y cx cy speed course dir damage legs level half two near orderT endT endD".split()
CHANGE = re.compile(r"amovp(\w)\w\wm.*_amovp(\w)\w\wm")
REFUSED = "no room to blend"


def angle(a, b):
    return abs((a - b + 540) % 360 - 180)


def gait(r):
    """What his legs do. The animation may already be a stop while the body still moves, so speed decides between them."""
    if r["speed"] < 0.5:
        return "still"
    a, crouched = r["anim"], r["stance"] == "CROUCH"
    if r["stance"] == "PRONE" or "ppne" in a:
        return "to or from prone"
    pose = "crouched" if crouched else "upright"
    if r["speed"] >= 4.4:
        return pose + " sprint"
    if r["speed"] >= (2.4 if crouched else 3.3):
        return pose + " run"
    return pose + (" walk or slowing" if r["speed"] >= 1.2 else " below 1.2 m/s")


def lane(r):
    """The gait of the controlled probe that stands for this one."""
    return {"upright sprint": "sprint", "upright run": "run", "crouched run": "crouchup", "crouched walk or slowing": "stalkup", "crouched below 1.2 m/s": "stalkup",
            "to or from prone": "dive"}.get(r["gait"], "walk" if r["speed"] < 2.2 else "tactical")


def reached(r):
    """Would the recommended method take him over: the ground of the stop is free, and past the spot as far as he can run on?"""
    answer = r["what"].split("#")[1:]
    return len(answer) > 5 and answer[1] == "" and float(answer[5]) >= (0.6 if "crouched" in r["gait"] else 1) and answer[6:] != ["man"]


def missions(folder, scenes):
    for path in sorted(Path(folder).glob("*.rpt")):
        lines = path.read_text(errors="replace").splitlines()
        meta = json.loads(lines[0])
        scene = f"{meta['kind']}{meta['range']}-{meta['bearing']}-{meta['mood'].lower()}"
        if scenes and scene not in scenes or not scenes and (meta["bearing"], meta["mood"]) != (35, "AWARE"):
            continue
        requests, names, events, perf = {}, {}, defaultdict(list), None
        for line in lines[1:]:
            if "[MS] " not in line:
                continue
            kind, _, rest = line.split("[MS] ", 1)[1].partition(" ")
            if kind == "PERF":
                perf = dict(p.split("=") for p in rest.split())
            elif kind == "ANIM":
                names.update(p.split("=") for p in rest.split())
            elif kind == "E":
                field, who, what, times = rest.split()
                events[field, who, what] += [float(x) for x in times.split(",")]
            elif kind in "RNDP":
                field, who, number, rest = rest.split(" ", 3)
                r = requests.setdefault(int(number), dict(field=field, who=who, notes=[], dry=[], path=[]))
                if kind == "R":
                    values = rest.split("|")
                    assert len(values) == len(FIELDS), rest
                    r.update(zip(FIELDS, values))
                    for k in NUMBERS:
                        r[k] = float(r[k])
                    r["still"] = [float(x) for x in r["still"].split("/")]
                elif kind == "N":
                    r["notes"] += [n.split("~") for n in rest.split(";")]
                elif kind == "D":
                    r["dry"] += [d.split("~") for d in rest.split(";")]
                else:
                    r["path"] += [p.split(",") for p in rest.split(";")]
        out = []
        for number, r in sorted(requests.items()):
            r["scene"], r["fps"], r["mission"] = f"{meta['kind']} {meta['range']} m", meta["fps"], meta["mission"]
            r["d0"] = hypot(r["cx"] - r["x"], r["cy"] - r["y"])
            r["to"] = degrees(atan2(r["cx"] - r["x"], r["cy"] - r["y"])) % 360
            r["off"] = angle(r["to"], r["course"]) if r["speed"] >= 0.5 else None
            r["offFace"] = angle(r["to"], r["dir"])
            r["gait"] = gait(r)
            r["moving"] = r["speed"] >= 0.5
            r["dryWhy"] = r["dry"][0][1] if r["dry"] else "none"
            r["path"] = [(float(t), float(x), float(y), float(v), float(c), float(d), names[a]) for t, x, y, v, c, d, a in r["path"]]
            hits = events[r["field"], r["who"], "taken"]
            r["hits"] = sum(r["t"] <= h <= r["t"] + r["endT"] for h in hits)
            # Whatever became of the run. None where the scene ended before.
            r["hits20"] = sum(r["t"] <= h <= r["t"] + 20 for h in hits) if r["t"] + 20 <= meta["window"] else None
            shots, deaths = (events[r["field"], r["who"], k] for k in ("shot", "death"))
            whole = r["t"] + 20 <= meta["window"]
            r["shots20"] = sum(r["t"] <= s <= r["t"] + 20 for s in shots) if whole else None
            r["dead20"] = any(r["t"] <= d <= r["t"] + 20 for d in deaths) if whole else None
            # Hits and living seconds in his first 10 s at the cover, None where he never held.
            r["atCover"] = None
            if r["end"] == "holding":
                a = r["t"] + r["endT"]
                b = min([a + 10, meta["window"], *(d for d in deaths if d >= a)])
                r["atCover"] = (sum(a < h <= b for h in hits), b - a)
            r["dead10"] = any(r["t"] <= d <= r["t"] + 10 for d in events[r["field"], r["who"], "death"]) if r["t"] + 10 <= meta["window"] else None
            out.append(r)
        # A fault of the test host puts every soldier of a mission into the drag pose from the start, and he cannot walk
        # (docs/research/suite_reliability.md, "soldiers stuck in the drag pose").
        meta["stuck"] = sum(r["anim"].startswith("acin") for r in out) > len(out) / 2
        meta["lost"] = Counter(int(field) for (field, who, what) in events if what == "death" and int(who) < 10)
        yield meta, float(perf["fps"]), out


def group(r):
    """The first order, with the reason a walk was given in place of a hop."""
    if r["order"] == "direct hop":
        return "hop"
    if r["order"] == "":
        return "no order"
    why = r["orderWhy"].partition("no hop (")[2].partition(")")[0]
    return "walk: " + (why or ("too short" if r["dryWhy"] == "too short" else "too far, in cover or indoors"))


def phase(sample, nxt, r):
    """What he does between two samples. A standing man turns when his body's heading changes by 5 degrees or more."""
    t, x, y, v, _, facing, anim = sample
    if CHANGE.search(anim) and len(set(CHANGE.search(anim).groups())) == 2:
        return "changing posture"
    if v < 0.5:
        return "standing, turning" if angle(facing, nxt[5]) >= 5 else "standing"
    away = hypot(r["cx"] - nxt[1], r["cy"] - nxt[2]) - hypot(r["cx"] - x, r["cy"] - y)
    dt = max(nxt[0] - t, 0.01)
    return "closing" if -away / dt >= 0.5 else "moving, not closing"


PHASES = ["moving, not closing", "standing", "standing, turning", "changing posture", "closing"]


def phases(r, until=99):
    """Steps come 5 to 10 times a second, so a single interval can show no movement: positions are taken 0.3 s apart."""
    out = Counter()
    p = r["path"]
    for i, a in enumerate(p[:-1]):
        if a[0] >= until:
            break
        b = p[min(i + 3, len(p) - 1)]
        out[phase(a, b, r)] += p[i + 1][0] - a[0]
    return out


def mid(values, missing=True):
    got = [v for v in values if v >= 0]
    if not got:
        return f"none of {len(values)}"
    text = f"{median(got):.2f}"
    if len(got) >= 4:
        q = quantiles(got, n=4)
        text += f" [{q[0]:.2f}-{q[2]:.2f}]"
    return text + (f" {len(got)}/{len(values)}" if missing else "")


def table(title, head, rows):
    print(f"\n### {title}\n")
    print("| " + " | ".join(head) + " |")
    print("| --- |" + " ---: |" * (len(head) - 1))
    for row in rows:
        print("| " + " | ".join(str(c) for c in row) + " |")


def share(n, of):
    return f"{n} ({n / of:.0%})" if of else "0"


BEARINGS = [(0, 22.5, "0"), (22.5, 67.5, "45"), (67.5, 112.5, "90"), (112.5, 157.5, "135"), (157.5, 181, "180")]
DISTANCES = [(0, 4.5, "3 m"), (4.5, 8, "6 m"), (8, 14, "10 m"), (14, 999, "farther")]


def bucket(value, buckets):
    return next(name for lo, hi, name in buckets if lo <= value < hi)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("dir")
    parser.add_argument("--scene", nargs="*")
    parser.add_argument("--cells", type=Path)
    parser.add_argument("--weights", type=Path, help="write the refused moving requests by the gaits, bearings and distances of Part 2")
    args = parser.parse_args()
    rs, count, slow = [], Counter(), []
    for meta, fps, requests in missions(args.dir, args.scene):
        if not meta["ok"] or fps < (55 if meta["fps"] == 60 else 27) or meta["stuck"]:
            slow.append((meta["kind"], meta["range"], meta["fps"], meta["mission"], "stuck in the drag pose" if meta["stuck"] else "failed" if not meta["ok"] else f"{fps} frames a second"))
            continue
        count[f"{meta['kind']} {meta['range']} m", meta["fps"]] += 1
        rs += requests
    print(sum(count.values()), "missions,", len(rs), "requests; left out:", slow or "none")
    for key, n in sorted(count.items()):
        print("  ", *key, "fps:", n, "missions,", sum((r["scene"], r["fps"]) == key for r in rs), "requests")

    held = [r for r in rs if r["end"] == "holding"]
    good = sum(r["endD"] <= 2.8 for r in held)
    print(f"observer: {good} of {len(held)} holding within 2.8 m ({good / max(1, len(held)):.1%})")
    for name, some in (("cover 80 m", [r for r in rs if r["scene"] == "cover 80 m"]), ("all scenes", rs)):
        for state in (False, True):
            part = [r for r in some if r["moving"] is state]
            print(f"  {name}, {'moving' if state else 'still'}: hop first {share(sum(r['order'] == 'direct hop' for r in part), len(part))} of {len(part)}")

    scenes = sorted({r["scene"] for r in rs})
    rows = []
    for name in scenes + ["all"]:
        some = [r for r in rs if name in ("all", r["scene"])]
        move = [r for r in some if r["moving"]]
        no = [r for r in move if r["dryWhy"] == REFUSED]
        rows.append([name, len(some), share(len(move), len(some)), share(sum(r["order"] == "direct hop" for r in move), len(move)),
                     share(len(no), len(some)), share(sum(r["order"] == "direct hop" for r in some if not r["moving"]), len(some) - len(move))])
    table("Requests by scene", ["Scene", "Requests", "Moving", "Moving, hop first", "Moving, refused (of all)", "Still, hop first"], rows)

    order = sorted({group(r) for r in rs}, key=lambda g: -sum(group(r) == g for r in rs))
    table("First order by motion", ["First order", "Still", "Moving", "All"],
          [[g] + [share(sum(group(r) == g for r in part), len(part)) for part in ([r for r in rs if not r["moving"]], [r for r in rs if r["moving"]], rs)] for g in order])
    whys = Counter(r["dryWhy"] or "may hop" for r in rs)
    table("What the dry run of the hop answered", ["Answer", "Still", "Moving", "All"],
          [[w] + [sum((r["dryWhy"] or "may hop") == w for r in part) for part in ([r for r in rs if not r["moving"]], [r for r in rs if r["moving"]], rs)] for w, _ in whys.most_common()])

    move = [r for r in rs if r["moving"]]
    no = [r for r in move if r["dryWhy"] == REFUSED]
    gaits = sorted({r["gait"] for r in move}, key=lambda g: -sum(r["gait"] == g for r in move))
    table("Gaits of the moving", ["Gait", "Moving", "Refused", "Hop first", "Speed of the refused, median", "Leaders among the refused"],
          [[g, share(len(a), len(move)), share(len(b), len(no)), sum(r["order"] == "direct hop" for r in a), f"{median(r['speed'] for r in b or a):.2f}", sum(r["leads"] == "true" for r in b)]
           for g in gaits for a in [[r for r in move if r["gait"] == g]] for b in [[r for r in a if r["dryWhy"] == REFUSED]]])

    for title, some in (("Refused moving requests by bearing from the motion and distance", no),
                        ("Moving requests whose first order was a hop", [r for r in move if r["order"] == "direct hop"])):
        table(title, ["Distance"] + [b[2] + "°" for b in BEARINGS] + ["All"],
              [[d] + [share(sum(bucket(r["off"], BEARINGS) == b[2] for r in part), len(some)) for b in BEARINGS] + [share(len(part), len(some))]
               for d in [x[2] for x in DISTANCES] for part in [[r for r in some if bucket(r["d0"], DISTANCES) == d]]])
    table("Refused moving requests: bearing by gait", ["Gait"] + [b[2] + "°" for b in BEARINGS],
          [[g] + [sum(r["gait"] == g and bucket(r["off"], BEARINGS) == b[2] for r in no) for b in BEARINGS] for g in gaits])
    turned = [r for r in no if angle(r["course"], r["dir"]) > 30]
    print(f"\nbody more than 30° off the motion: {share(len(turned), len(no))} of the refused")
    # The three terms of the rule, recomputed from the state at the request.
    terms = Counter()
    for r in no:
        near = r["d0"] <= r["speed"]
        bend = min(cos(radians(r["off"])), cos(radians(r["offFace"])))
        wide = bend < 0.5 or r["speed"] / radians(170) * (1 - bend) > 0.35
        terms["too near and too wide" if near and wide else "nearer than a second of travel" if near else "too wide a turn" if wide else "neither at the request"] += 1
    table("Which term of the rule refuses", ["Term", "Refused"], [[k, share(v, len(no))] for k, v in terms.most_common()])

    groups = [("Still, hop", [r for r in rs if not r["moving"] and r["order"] == "direct hop"]),
              ("Moving, hop", [r for r in move if r["order"] == "direct hop"]),
              ("Moving, refused, walk", [r for r in no if r["order"] not in ("", "direct hop")]),
              ("Moving, other walk", [r for r in move if r["dryWhy"] != REFUSED and r["order"] not in ("", "direct hop")]),
              ("Still, walk", [r for r in rs if not r["moving"] and r["order"] not in ("", "direct hop")])]
    two = lambda part: [r["two"] for r in part if r["d0"] >= 3]
    table("What followed, median [middle half] and how many got there", ["Group", "Requests", "0.5 m nearer, s", "2 m nearer, s, cover 3 m or farther", "Held in cover, s", "Below 0.5 m/s, s a run", "Hits a run", "Held", "Dead", "Called off", "Asked again or over"],
          [[name, len(p), mid([r["half"] for r in p]), mid(two(p)), mid([r["endT"] if r["end"] in ("holding", "arrived") else -1 for r in p]),
            f"{mean(sum(r['still']) for r in p):.2f}", f"{mean(r['hits'] for r in p):.2f}",
            share(sum(r["end"] in ("holding", "arrived") for r in p), len(p)), share(sum(r["end"] == "dead" for r in p), len(p)),
            share(sum(r["end"][:9] in ("abandoned", "released:") for r in p), len(p)), share(sum(r["end"] in ("asked again", "window over") for r in p), len(p))]
           for name, p in groups if p])

    late = lambda values: sorted(v if v >= 0 else 99 for v in values)[len(values) // 2] if values else -1
    print("\n2 m nearer with those who never got there counted as late, median: " + ", ".join(f"{name} {late(two(p)):.2f}" for name, p in groups if p))
    print(f"cover at 90° or more: {share(sum(r['off'] >= 90 for r in no), len(no))} of the refused; within 4 m: {share(sum(r['d0'] <= 4 for r in no), len(no))}")
    table("Seconds a run by what he does, whole run", ["Group"] + PHASES + ["All"],
          [[name] + [f"{mean(phases(r)[k] for r in p):.2f}" for k in PHASES] + [f"{mean(sum(phases(r).values()) for r in p):.2f}"] for name, p in groups if p])
    walk = groups[2][1]
    slices = [("all", walk)] + [(b[2] + "°", [r for r in walk if bucket(r["off"], BEARINGS) == b[2]]) for b in BEARINGS] + \
             [(g, [r for r in walk if r["gait"] == g]) for g in gaits] + [(d[2], [r for r in walk if bucket(r["d0"], DISTANCES) == d[2]]) for d in DISTANCES]
    limit = lambda r: r["two"] if r["two"] >= 0 else r["endT"]
    table("Refused moving soldiers given a walk: until he is 2 m nearer, or the end of the run", ["Slice", "Requests"] + PHASES + ["2 m nearer, s", "Held, s", "Dead"],
          [[name, len(p)] + [f"{mean(phases(r, limit(r))[k] for r in p):.2f}" for k in PHASES]
           + [mid(two(p)), mid([r["endT"] if r["end"] in ("holding", "arrived") else -1 for r in p]), f"{sum(r['end'] == 'dead' for r in p) / len(p):.0%}"]
           for name, p in slices if len(p) >= 10])
    table("The same soldiers second by second: share of those still on the run", ["From, s", "On the run"] + PHASES,
          [[f"{k * 0.25:.2f}", sum(c.values())] + [f"{c[x] / max(1, sum(c.values())):.0%}" for x in PHASES] for k in range(12)
           for c in [Counter(phase(a, p[min(i + 3, len(p) - 1)], r) for r in walk for p in [r["path"]] for i, a in [min(enumerate(p[:-1]), key=lambda q: abs(q[1][0] - k * 0.25), default=(0, None))]
                             if a and abs(a[0] - k * 0.25) <= 0.08)]])

    # The close-contact study's line: a walk is ordered and the body does not move yet, below 1 m/s and not changing posture.
    waits, held_up, runs = defaultdict(float), Counter(), len(rs)
    for r in rs:
        if r["order"] in ("", "direct hop"):
            continue
        hop = next((float(n[0]) for n in r["notes"] if n[1] == "moving" and n[2] == "direct hop"), 99)
        for a, b in zip(r["path"], r["path"][1:]):
            if r["orderT"] <= a[0] < hop and a[3] < 1 and not (CHANGE.search(a[6]) and len(set(CHANGE.search(a[6]).groups())) == 2):
                who = "moving, refused" if r["moving"] and r["dryWhy"] == REFUSED else "moving, other" if r["moving"] else "still"
                waits[who, "turning" if "_turn" in a[6] else "not turning"] += b[0] - a[0]
                if who == "still":
                    held_up[group(r)] += b[0] - a[0]
    total = sum(waits.values())
    table("Walk ordered, body not yet moving: seconds a run over all requests", ["Soldier at the request", "Turning", "Not turning", "Share"],
          [[w, f"{waits[w, 'turning'] / runs:.3f}", f"{waits[w, 'not turning'] / runs:.3f}", f"{(waits[w, 'turning'] + waits[w, 'not turning']) / total:.0%}"]
           for w in ("moving, refused", "moving, other", "still")])
    print(f"\nall together {total / runs:.3f} s a run; of the still: " + ", ".join(f"{k} {v / held_up.total():.0%}" for k, v in held_up.most_common()))

    print("\n## Side counts")
    hurt = [r for r in rs if r["dryWhy"] == "wounded"]
    sound = [r for r in hurt if r["legs"] < 0.5]
    print(f"\nrefused as wounded {len(hurt)}: legs below 0.5 {share(len(sound), len(hurt))}; damage of these {mid([r['damage'] for r in sound], False)}; "
          f"by damage and legs {dict(Counter(('body 0.5+' if r['damage'] >= 0.5 else 'body below') + (', legs 0.5+' if r['legs'] >= 0.5 else ', legs below') for r in hurt))}")
    table("The wounded", ["Legs", "Requests", "0.5 m nearer, s", "2 m nearer, s", "Held, s", "Held", "Dead"],
          [[name, len(p), mid([r["half"] for r in p]), mid(two(p)), mid([r["endT"] if r["end"] == "holding" else -1 for r in p]), share(sum(r["end"] == "holding" for r in p), len(p)), share(sum(r["end"] == "dead" for r in p), len(p))]
           for name, p in (("below 0.5", sound), ("0.5 or more", [r for r in hurt if r["legs"] >= 0.5])) if p])
    led = [r for r in rs if "leader moving to cover" in r["orderWhy"]]
    others = [r for r in rs if r["order"] == "direct hop" and r["leads"] != "true"]
    table("A leader moving to cover", ["Group", "Requests", "Moving", "0.5 m nearer, s", "2 m nearer, s", "Held, s", "Held", "Dead", "Order replaced", "Other call-off"],
          [[name, len(p), share(sum(r["moving"] for r in p), len(p)), mid([r["half"] for r in p]), mid(two(p)), mid([r["endT"] if r["end"] == "holding" else -1 for r in p]),
            share(sum(r["end"] == "holding" for r in p), len(p)), share(sum(r["end"] == "dead" for r in p), len(p)), share(sum(r["end"] == "abandoned: order replaced" for r in p), len(p)),
            sum(r["end"][:9] == "abandoned" and r["end"] != "abandoned: order replaced" for r in p)]
           for name, p in [(f"{name}, group leader {'alive' if a == 'true' else 'dead'}", [r for r in part if r["alive"] == a]) for a in ("true", "false")
                             for name, part in (("refused for the leader", led), ("followers who hopped", others))] if p])
    hops = [r for r in rs if r["order"] == "direct hop"]
    table("Stance at the start of a first hop", ["Stance", "Still", "Moving", "All"],
          [[s] + [share(sum(r["stance"] == s for r in part), len(part)) for part in ([r for r in hops if not r["moving"]], [r for r in hops if r["moving"]], hops)] for s in ("STAND", "CROUCH", "PRONE", "UNDEFINED") if any(r["stance"] == s for r in hops)])

    asked = [r for r in no if "#" in r["what"]]
    if asked:
        answers = {id(r): r["what"].split("#")[1:] for r in asked}
        slices = [(g, [r for r in asked if g in ("all", r["gait"])]) for g in gaits + ["all"]] + [(s, [r for r in asked if r["scene"] == s]) for s in sorted({r["scene"] for r in asked})]
        table("What the prototype's check says to the refused moving soldiers", ["Soldiers", "Asked", "His stride carried", "Stopped and turned", "of them round a corner", "Left to Arma", "Reached by the recommended method"],
              [[g, len(p)] + [share(sum(answers[id(r)][0] == m or m == "turn corner" and answers[id(r)][0] == "turn" and answers[id(r)][4] == "corner" for r in p), len(p)) for m in ("carry", "turn", "turn corner", "")] + [share(sum(map(reached, p)), len(p))] for g, p in slices if p])
        for k, name in ((1, "the stop"), (2, "the stride")):
            print(f"why not {name}:", dict(Counter(a[k] or "clear" for a in answers.values()).most_common()))
        print("milliseconds a check:", mid([float(a[3]) for a in answers.values()]), "refused but never asked:", len(no) - len(asked))
        taken = [a for a in answers.values() if a[0] and len(a) > 5]
        if taken:
            print("metres free past the spot, of those it takes over:", {f"{k} m": share(sum(float(a[5]) == k for a in taken), len(taken)) for k in (1, 0.6, 0)})
            known = [a for a in taken if len(a) > 6]
            if known:
                print("a man in the ground a late stop can carry him over, of those it takes over:", share(sum(a[6] == "man" for a in known), len(known)))
    if args.weights:
        weights = Counter((lane(r), bucket(r["off"], BEARINGS).strip("°"), bucket(r["d0"], DISTANCES).split()[0], (r["what"].split("#")[1] or "left") if "#" in r["what"] else "", "yes" if reached(r) else "") for r in no)
        with args.weights.open("w") as f:
            w = csv.writer(f, delimiter="\t", lineterminator="\n")
            w.writerow("gait bearing distance check reached refused".split())
            w.writerows([*k, n] for k, n in sorted(weights.items()))
    if args.cells:
        cells = Counter((r["scene"], r["fps"], "moving" if r["moving"] else "still", r["gait"], bucket(r["off"], BEARINGS) if r["moving"] else "", bucket(r["d0"], DISTANCES),
                         r["dryWhy"] or "may hop", r["order"] or "none", r["end"].partition(":")[0]) for r in rs)
        with args.cells.open("w") as f:
            w = csv.writer(f, delimiter="\t", lineterminator="\n")
            w.writerow("scene cap motion gait bearing distance dry_run first_order end count".split())
            w.writerows([*k, n] for k, n in sorted(cells.items(), key=str))


if __name__ == "__main__":
    main()
