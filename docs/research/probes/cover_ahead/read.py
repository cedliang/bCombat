#!/usr/bin/env python3
"""Read the [BCA] trace of bench_cover_ahead from the worker logs of `run_tests.py ab` runs.

Usage: python3 docs/research/probes/cover_ahead/read.py RUN_DIR [RUN_DIR ...] [--side base|head] [--scenario S] [--json OUT]

RUN_DIR is `.hemttout/test/ab/<run_id>`. Every `*.log` in it is one container. The reader answers, for reactive
cover decisions (incoming fire or a hit) of west soldiers with a route duty:
  1. where the chosen cover lies against the direction to the waypoint (forward, sideways, back) and the metres it
     gains or loses along that direction;
  2. when the winner went sideways or back, whether a forward candidate that protected as well was among the scored
     options or the shadow candidates, and how far the scores were apart;
  3. how long the hold after each cover move lasted and what ended it;
  4. how far the search reached and how many fixture objects ahead lay inside and outside that reach.
Standard library only.
"""
from __future__ import annotations

import argparse
import json
import math
import re
import statistics
import sys
from collections import Counter, defaultdict
from pathlib import Path

LINE = re.compile(r'\[BCA\] (\w+) (.*?)"?\s*$')
PAIR = re.compile(r'(\w+)=(.*?)(?=\s\w+=|$)')
FORWARD_COS = math.cos(math.radians(45))


def parse_pos(text: str):
    if not text or text.startswith("na"):
        return None
    x, y = text.split(",")[:2]
    return float(x), float(y)


def fnum(text, default=None):
    try:
        return float(text)
    except (TypeError, ValueError):
        return default


def read_log(path: Path):
    """Yield (kind, fields) for each [BCA] line, with the scenario the line belongs to."""
    scenario = ""
    for raw in path.read_text(encoding="utf-8", errors="replace").splitlines():
        m = LINE.search(raw)
        if not m:
            continue
        kind, body = m.group(1), m.group(2)
        fields = {k: v.strip() for k, v in PAIR.findall(body)}
        if kind in ("trial", "obj"):
            scenario = fields.get("sc", scenario)
        fields["_sc"] = fields.get("sc", scenario)
        yield kind, fields


def classify(step, route):
    """(class, along, length) of a step against a route direction."""
    length = math.hypot(*step)
    rl = math.hypot(*route)
    if length < 0.5 or rl < 1:
        return "none", 0.0, length
    ux, uy = route[0] / rl, route[1] / rl
    along = step[0] * ux + step[1] * uy
    cos = along / length
    cls = "forward" if cos >= FORWARD_COS else ("back" if cos <= -FORWARD_COS else "side")
    return cls, along, length


def protection(opt):
    """Protection rank of a candidate: 2 for full-height hard cover, 1 for low hard cover, 0 for soft."""
    if opt.get("cls") != "hard":
        return 0
    return 2 if opt.get("h") == "full" else 1


def search_score(opt):
    """A scored option's total without the path and engagement terms, comparable with a shadow score."""
    return fnum(opt["s"], 0) - fnum(opt.get("path"), 0) - fnum(opt.get("engage"), 0)


def load(run_dirs, side="", scenario=""):
    decisions = []
    logs = defaultdict(list)
    objects = defaultdict(list)
    bases = {}
    for run in run_dirs:
        for path in sorted(Path(run).glob(f"{side}*.log")):
            key = f"{Path(run).name}/{path.stem}"
            current = {}
            for kind, f in read_log(path):
                if scenario and not any(x in f["_sc"] for x in scenario.split(",")):
                    current = {}
                    continue
                if kind == "dec":
                    current = {"key": key, "sc": f["_sc"], **f, "opts": [], "shadow": []}
                    decisions.append(current)
                elif kind == "opt" and current and f.get("id") == current.get("id"):
                    current["opts"].append(f)
                elif kind == "sh" and current and f.get("id") == current.get("id"):
                    current["shadow"].append(f)
                elif kind == "log":
                    logs[(key, f["u"])].append(f)
                elif kind == "obj":
                    objects[(key, f["sc"], f["tr"])].append(f)
                elif kind == "trial":
                    bases[(key, f["sc"], f["tr"])] = parse_pos(f["base"])
    return decisions, logs, objects, bases


def route_duty(d):
    """'leader', 'follower' or '' for a decision's soldier."""
    if d.get("wpt") != "MOVE":
        return ""
    base, wp = parse_pos(d["base"]), parse_pos(d["wp"])
    if base is None or wp is None:
        return ""
    if d["lead"] == "1":
        return "leader"
    form = parse_pos(d.get("form", ""))
    if form is None:
        return ""
    # A formation place ahead: nearer the waypoint than he stands.
    if math.dist(form, wp) < math.dist(base, wp) - 1:
        return "follower"
    return ""


def summarise(decisions, logs, objects, bases):
    out = {}
    reactive = [d for d in decisions if d["trig"] in ("incoming fire", "hit")]
    out["decisions"] = len(decisions)
    out["reactive"] = len(reactive)
    out["triggers"] = Counter(d["trig"] for d in decisions)
    duty = [d for d in reactive if route_duty(d)]
    out["with_duty"] = Counter(route_duty(d) for d in duty)
    out["search"] = Counter((route_duty(d), d["search"]) for d in duty)

    winners = Counter()
    moves = []
    for d in duty:
        win = int(d["win"])
        opt = next((o for o in d["opts"] if int(o["i"]) == win), None)
        kind = opt["k"] if opt else "?"
        winners[(route_duty(d), kind)] += 1
        if kind != "cover":
            continue
        base, wp = parse_pos(d["base"]), parse_pos(d["wp"])
        route = (wp[0] - base[0], wp[1] - base[1])
        pos = parse_pos(opt["pos"])
        cls, along, length = classify((pos[0] - base[0], pos[1] - base[1]), route)
        # Every scored cover candidate and every shadow candidate, against the same route.
        cands = []
        for o in d["opts"]:
            if o["k"] != "cover":
                continue
            p = parse_pos(o["pos"])
            c, a, ln = classify((p[0] - base[0], p[1] - base[1]), route)
            cands.append({"src": "opt", "cls": c, "along": a, "len": ln, "prot": protection(o), "h": o.get("h"),
                          "score": search_score(o), "full": fnum(o["s"]), "dir": fnum(o.get("direction"), 0),
                          "travel": fnum(o.get("travel"), 0), "exposure": fnum(o.get("exposure"), 0),
                          "slot": fnum(o.get("slot"), 0), "pos": p, "win": int(o["i"]) == win})
        shadow = []
        for o in d["shadow"]:
            p = parse_pos(o["pos"])
            c, a, ln = classify((p[0] - base[0], p[1] - base[1]), route)
            shadow.append({"src": "shadow", "cls": c, "along": a, "len": ln, "prot": protection(o), "h": o.get("h"),
                           "score": fnum(o["s"]), "dir": fnum(o.get("direction"), 0), "travel": fnum(o.get("travel"), 0),
                           "exposure": fnum(o.get("exposure"), 0), "slot": fnum(o.get("slot"), 0), "pos": p,
                           "obj": o.get("obj")})
        moves.append({"d": d, "duty": route_duty(d), "cls": cls, "along": along, "len": length, "prot": protection(opt),
                      "h": opt.get("h"), "score": search_score(opt), "full": fnum(opt["s"]), "cands": cands,
                      "shadow": shadow, "dir": fnum(opt.get("direction"), 0), "pos": pos})
    out["winners"] = winners
    out["moves"] = moves
    # Every reactive cover winner on a live MOVE waypoint, with or without a duty, as the bench's coverFwd counts them.
    every = []
    for d in reactive:
        if d.get("wpt") != "MOVE":
            continue
        win = int(d["win"])
        opt = next((o for o in d["opts"] if int(o["i"]) == win), None)
        if not opt or opt["k"] != "cover":
            continue
        base, wp, pos = parse_pos(d["base"]), parse_pos(d["wp"]), parse_pos(opt["pos"])
        if base is None or wp is None or pos is None:
            continue
        cls, along, length = classify((pos[0] - base[0], pos[1] - base[1]), (wp[0] - base[0], wp[1] - base[1]))
        every.append({"duty": route_duty(d) or "none", "cls": cls, "along": along, "trig": d["trig"]})
    out["every"] = every
    return out


def hold_records(logs):
    """Per cover move: [unit key, lead, trigger, requested t, hold start, hold end, end phase, reason]."""
    rows = []
    for (key, unit), entries in logs.items():
        entries = [e for e in entries if e.get("act") == "cover"]
        req = None
        hold = None
        for e in entries:
            t = fnum(e["t"])
            ph = e["ph"]
            if ph == "requested":
                req = e
                hold = None
            elif ph == "holding":
                hold = e
            elif ph in ("released", "departed", "abandoned", "arrived") and req is not None:
                start = fnum(hold["t"]) if hold else None
                rows.append({"key": key, "unit": unit, "lead": e.get("lead"), "trig": req.get("trig"), "sc": e["_sc"],
                             "req": fnum(req["t"]), "hold": start, "end": t, "phase": ph, "why": e.get("why", ""),
                             "held": (t - start) if start is not None else 0.0})
                if ph != "abandoned" or hold is None:
                    req = None
                    hold = None
    return rows


def fmt_share(counter, keys):
    total = sum(counter[k] for k in keys)
    return ", ".join(f"{k} {counter[k]} ({counter[k] / total:.0%})" for k in keys if total) + f" of {total}"


def report(run_dirs, side="", scenario=""):
    decisions, logs, objects, bases = load(run_dirs, side, scenario)
    s = summarise(decisions, logs, objects, bases)
    print(f"Decisions logged: {s['decisions']}; reactive (incoming fire or hit): {s['reactive']}")
    print(f"Triggers: {dict(s['triggers'])}")
    print(f"Reactive with a route duty: {dict(s['with_duty'])}")
    print("Search state with a route duty:", {f"{a}/{b}": n for (a, b), n in sorted(s["search"].items())})
    print("Winners with a route duty:", {f"{a}/{b}": n for (a, b), n in sorted(s["winners"].items())})

    moves = s["moves"]
    print("\n== 1. Where cover moves go (winner = cover, route duty) ==")
    for duty in ("leader", "follower", "all"):
        sel = [m for m in moves if duty == "all" or m["duty"] == duty]
        if not sel:
            continue
        c = Counter(m["cls"] for m in sel)
        alongs = [m["along"] for m in sel]
        print(f"  {duty}: {fmt_share(c, ['forward', 'side', 'back'])}; along-route mean {statistics.mean(alongs):+.1f} m, "
              f"median {statistics.median(alongs):+.1f} m; length mean {statistics.mean(m['len'] for m in sel):.1f} m")
        for cls in ("forward", "side", "back"):
            sub = [m for m in sel if m["cls"] == cls]
            if sub:
                print(f"    {cls}: n={len(sub)} along mean {statistics.mean(m['along'] for m in sub):+.1f} m, "
                      f"length {statistics.mean(m['len'] for m in sub):.1f} m, direction term mean "
                      f"{statistics.mean(m['dir'] for m in sub):+.1f}, height {dict(Counter(m['h'] for m in sub))}")

    every = s["every"]
    if every:
        print("  every reactive cover winner on a live MOVE waypoint, with or without a duty:")
        for duty in ("leader", "follower", "none"):
            sel = [m for m in every if m["duty"] == duty]
            if sel:
                print(f"    {duty}: {fmt_share(Counter(m['cls'] for m in sel), ['forward', 'side', 'back'])}; along-route mean "
                      f"{statistics.mean(m['along'] for m in sel):+.1f} m")

    print("\n== 2. Side or back winners: was forward cover available? ==")
    for src in ("opt", "shadow"):
        sel = [m for m in moves if m["cls"] in ("side", "back")]
        if not sel:
            continue
        found = 0
        as_well = 0
        gaps = []
        dir_gaps = []
        bests = []
        for m in sel:
            pool = m["cands"] if src == "opt" else m["shadow"] + [c for c in m["cands"] if c["cls"] == "forward"]
            fwd = [c for c in pool if c["cls"] == "forward" and c["along"] >= 2]
            if not fwd:
                continue
            found += 1
            good = [c for c in fwd if c["prot"] >= m["prot"] - 0.01]
            if not good:
                continue
            as_well += 1
            best = max(good, key=lambda c: c["score"])
            gaps.append(m["score"] - best["score"])
            dir_gaps.append(m["dir"] - best["dir"])
            bests.append(best)
        label = "scored options" if src == "opt" else "shadow search (all candidates in reach)"
        print(f"  {label}: {len(sel)} side/back moves; forward candidate (>= 2 m ahead) in {found}; "
              f"one protecting as well in {as_well}")
        if gaps:
            q = statistics.quantiles(gaps, n=4) if len(gaps) >= 4 else sorted(gaps)
            print(f"    score gap winner - best equal-protection forward (scores before the path and engagement terms): median {statistics.median(gaps):.1f}, "
                  f"quartiles {[round(x, 1) for x in q]}, within 5: {sum(g <= 5 for g in gaps)}, within 10: {sum(g <= 10 for g in gaps)}, "
                  f"within 20: {sum(g <= 20 for g in gaps)}")
            print(f"    of which the direction term: median {statistics.median(dir_gaps):.1f}")
            print(f"    best forward candidate: length median {statistics.median(c['len'] for c in bests):.1f} m, "
                  f"along median {statistics.median(c['along'] for c in bests):+.1f} m, travel median "
                  f"{statistics.median(c['travel'] for c in bests):.1f}, exposure median "
                  f"{statistics.median(c['exposure'] for c in bests):.1f}, direction median "
                  f"{statistics.median(c['dir'] for c in bests):.1f}, slot median {statistics.median(c['slot'] for c in bests):.1f}")

    # Fixture geometry: what lay ahead of the soldier when he went sideways or back, inside and outside his reach.
    sel = [m for m in moves if m["cls"] in ("side", "back")]
    if sel:
        nearest, inside, outside, total_in = [], 0, 0, []
        for m in sel:
            d = m["d"]
            objs = objects.get((d["key"], d["sc"], d.get("tr")), [])
            if not objs:
                continue
            base, wp = parse_pos(d["base"]), parse_pos(d["wp"])
            route = (wp[0] - base[0], wp[1] - base[1])
            reach = fnum(d["reach"], 40)
            ahead = []
            within = 0
            for o in objs:
                p = parse_pos(o["pos"])
                c, a, ln = classify((p[0] - base[0], p[1] - base[1]), route)
                if ln <= reach:
                    within += 1
                if c == "forward" and a >= 2:
                    ahead.append(ln)
            total_in.append(within)
            if ahead:
                nearest.append(min(ahead))
                inside += any(x <= reach for x in ahead)
                outside += not any(x <= reach for x in ahead)
        print(f"  fixture objects (centres) for {len(total_in)} side/back moves: some ahead inside reach {inside}, "
              f"ahead only beyond reach {outside}, none ahead {len(total_in) - inside - outside}")
        if nearest:
            print(f"    nearest object ahead: median {statistics.median(nearest):.1f} m, quartiles "
                  f"{[round(x, 1) for x in statistics.quantiles(nearest, n=4)] if len(nearest) >= 4 else sorted(nearest)}")
        if total_in:
            print(f"    objects inside reach: median {statistics.median(total_in):.0f}, max {max(total_in)}, "
                  f"above the 16-object limit {sum(x > 16 for x in total_in)}")

    # Every reactive decision with a duty, by how near the nearest fixture object ahead was: what won?
    print("  winners by the nearest fixture object ahead (every reactive decision with a route duty):")
    buckets = defaultdict(Counter)
    for d in decisions:
        if d["trig"] not in ("incoming fire", "hit") or not route_duty(d):
            continue
        objs = objects.get((d["key"], d["sc"], d.get("tr")), [])
        if not objs:
            continue
        base, wp = parse_pos(d["base"]), parse_pos(d["wp"])
        route = (wp[0] - base[0], wp[1] - base[1])
        ahead = []
        for o in objs:
            p = parse_pos(o["pos"])
            c, a, ln = classify((p[0] - base[0], p[1] - base[1]), route)
            if c == "forward" and a >= 2:
                ahead.append(ln)
        near = min(ahead) if ahead else 999
        bucket = "<= 15 m" if near <= 15 else ("15-25 m" if near <= 25 else "> 25 m")
        win = int(d["win"])
        opt = next((o for o in d["opts"] if int(o["i"]) == win), None)
        kind = opt["k"] if opt else "?"
        if kind == "cover":
            pos = parse_pos(opt["pos"])
            kind = "cover " + classify((pos[0] - base[0], pos[1] - base[1]), route)[0]
        buckets[bucket][kind] += 1
    for bucket in ("<= 15 m", "15-25 m", "> 25 m"):
        if buckets[bucket]:
            print(f"    {bucket}: {sum(buckets[bucket].values())} decisions, {dict(buckets[bucket].most_common())}")

    print("\n== 3. Holds after cover moves ==")
    rows = hold_records(logs)
    for lead in ("1", "0"):
        sel = [r for r in rows if r["lead"] == lead and r["trig"] in ("incoming fire", "hit")]
        if not sel:
            continue
        held = [r for r in sel if r["hold"] is not None]
        name = "leaders" if lead == "1" else "followers"
        durations = [r["held"] for r in held]
        print(f"  {name}: {len(sel)} reactive cover moves ended; {len(held)} held, total {sum(durations):.0f} s, "
              f"median {statistics.median(durations) if durations else 0:.1f} s, >=5 s: {sum(x >= 5 for x in durations)}")
        print(f"    ends: {dict(Counter((r['phase'], r['why']) for r in sel).most_common(12))}")
        for sc in sorted({r["sc"] for r in sel}):
            sub = [r["held"] for r in held if r["sc"] == sc]
            print(f"    {sc}: held {sum(sub):.0f} s over {len(sub)} holds")

    print("\n== 4. Search reach ==")
    for duty in ("leader", "follower"):
        sel = [m["d"] for m in moves if m["duty"] == duty]
        allsel = [d for d in decisions if d["trig"] in ("incoming fire", "hit") and route_duty(d) == duty]
        if allsel:
            reach = [fnum(d["reach"]) for d in allsel]
            moving = sum(d["mot"] == "1" for d in allsel)
            print(f"  {duty}: reach median {statistics.median(reach):.1f} m (min {min(reach):.1f}); in motion {moving} of {len(allsel)}; "
                  f"drive median {statistics.median(fnum(d['drive']) for d in allsel):.3f}; pressure median "
                  f"{statistics.median(fnum(d['pres']) for d in allsel):.2f}")
    return s, rows


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("runs", nargs="+")
    ap.add_argument("--json")
    ap.add_argument("--side", default="", help="only worker logs whose name starts with this (base or head)")
    ap.add_argument("--scenario", default="", help="only scenarios whose name contains one of these comma-separated strings")
    args = ap.parse_args(argv)
    s, rows = report(args.runs, args.side, args.scenario)
    if args.json:
        Path(args.json).write_text(json.dumps({"moves": [{k: v for k, v in m.items() if k != "d"} for m in s["moves"]],
                                               "holds": rows}, default=str, indent=1))
    return 0


if __name__ == "__main__":
    sys.exit(main())
