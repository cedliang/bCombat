"""Readers for the logs of the step-and-corner study.

    python3 -I docs/research/probes/step_and_corner/read.py survey DIR [DIR ...] [--tsv FILE]
    python3 -I docs/research/probes/step_and_corner/read.py fire DIR [DIR ...] [--tsv FILE]
    python3 -I docs/research/probes/step_and_corner/read.py stop DIR [DIR ...] [--by stance|stride]
    python3 -I docs/research/probes/step_and_corner/read.py step DIR [DIR ...] [--by dist|bearing|stance] [--min-dist M] [--max-dist M]
    python3 -I docs/research/probes/step_and_corner/read.py guards DIR [DIR ...]
    python3 -I docs/research/probes/step_and_corner/read.py lean DIR [DIR ...]
    python3 -I docs/research/probes/step_and_corner/read.py resight DIR [DIR ...] [--by method,aid,hide,enemy]
    python3 -I docs/research/probes/step_and_corner/read.py seat DIR [DIR ...]
    python3 -I docs/research/probes/step_and_corner/read.py bodies DIR [DIR ...]
    python3 -I docs/research/probes/step_and_corner/read.py leanwall DIR [DIR ...]
    python3 -I docs/research/probes/step_and_corner/read.py arms DIR [DIR ...] [--by arm,enemy,know,kind,side,stance,mode,squad]
    python3 -I docs/research/probes/step_and_corner/read.py detect DIR [DIR ...]
    python3 -I docs/research/probes/step_and_corner/read.py clock DIR [DIR ...]

Each DIR holds the .rpt files run.py wrote: a first line of JSON about the mission, then the server's log.
"""
import argparse
from collections import defaultdict
import json
import math
from pathlib import Path
import re
from statistics import median
import sys

LINE = re.compile(r"\[SC\] (\w+) ?(.*)")


def missions(dirs):
    """Every mission log under dirs: (meta, [(kind, rest of the line)])."""
    for folder in dirs:
        for path in sorted(Path(folder).glob("*.rpt")):
            with open(path, encoding="utf-8", errors="replace") as handle:
                meta = json.loads(handle.readline())
                meta["file"] = path.name
                rows = []
                for line in handle:
                    match = LINE.search(line)
                    if match:
                        rows.append((match[1], match[2].rstrip().rstrip('"')))
                # A known fault of the host: now and then every soldier of a mission stands in the pose of a man who drags
                # another, and nothing in it can be used.
                dragged = sum(1 for _, rest in rows if "acinpknlmstp" in rest.lower())
                if dragged >= 20:
                    print(f"left out, its soldiers stood in the drag pose: {path}", file=sys.stderr)
                    continue
                yield meta, rows


def clock(meta, rows):
    """The mission's own clock check: [asked, speed, frames to a mission second, steps at the ceiling], and whether it held."""
    for kind, rest in rows:
        if kind == "CLOCK":
            f = dict(part.split("=") for part in rest.split())
            asked, got = float(f["asked"]), float(f["simPerWall"])
            ok = abs(got / asked - 1) <= 0.03
            return dict(asked=asked, speed=got, fpss=float(f["framesPerSimSecond"]), ceiling=int(f["ceiling"]), max_step=float(f["maxStep"]), ok=ok)
    return None


def paths(rows, kind="P"):
    """Trace rows by lane number: [t, right, ahead, turn, animation number]."""
    out = defaultdict(list)
    for k, rest in rows:
        if k == kind:
            n, _, body = rest.partition(" ")
            for row in body.split(";"):
                if row:
                    out[int(n)].append([float(x) for x in row.split(",")])
    return out


def names(rows):
    out = {}
    for k, rest in rows:
        if k == "ANIM":
            for part in rest.split(";"):
                n, _, name = part.partition("=")
                out[int(n)] = name
    return out


def med(values, digits=2):
    values = [v for v in values if v is not None]
    return "–" if not values else f"{median(values):.{digits}f}"


def span(values, digits=2):
    values = [v for v in values if v is not None]
    return "–" if not values else f"{median(values):.{digits}f} [{min(values):.{digits}f}–{max(values):.{digits}f}]"


# --- the survey: strides from rest, ended by time -------------------------------------------------------------------

def survey_trials(dirs):
    for meta, rows in missions(dirs):
        ck = clock(meta, rows)
        trace = paths(rows)
        for kind, rest in rows:
            if kind != "S":
                continue
            head, settle, first, brake, rest_t, end, last = [p.strip() for p in rest.split("|")]
            n, stance, anim, arm, rep = head.split()[:5]
            far = float(head.split()[5]) if len(head.split()) > 5 else None
            path = trace[int(n)]
            moves = [(p, q) for p, q in zip(path, path[1:]) if math.hypot(q[1] - p[1], q[2] - p[2]) > 0.0005]
            if not moves:
                yield dict(meta=meta, clock=ck, stance=stance, anim=anim, arm=arm, moved=False)
                continue
            brake = float(brake)
            first_t = moves[0][1][0]
            end_right, end_ahead, end_turn = [float(x) for x in end.split()]
            # Where he was when the stop was asked for, and where he came to rest.
            at_brake = max((p for p in path if p[0] <= brake + 1e-6), key=lambda p: p[0]) if brake >= 0 else None
            rest_row = moves[-1][1]
            steps = [math.hypot(q[1] - p[1], q[2] - p[2]) for p, q in moves]
            gaps = [q[0] - p[0] for (_, p), (_, q) in zip(moves, moves[1:])]
            # The steady stride: steps after the first, before the last two.
            body = steps[1:-2] if len(steps) > 4 else []
            body_gaps = gaps[0:-2] if len(gaps) > 3 else []
            dist = math.hypot(rest_row[1], rest_row[2])
            yield dict(meta=meta, clock=ck, stance=stance, anim=anim, arm=arm, moved=True, first=first_t, far=far,
                       anim_at=next((p[0] for p in path if p[4] != path[0][4]), None),
                       brake=brake if brake >= 0 else None,
                       rest=rest_row[0], dist=dist, bearing=math.degrees(math.atan2(rest_row[1], rest_row[2])),
                       after_brake=(dist - math.hypot(at_brake[1], at_brake[2])) if at_brake else None,
                       stop_time=(rest_row[0] - brake) if brake >= 0 else None,
                       step=median(body) if body else None, gap=median(body_gaps) if body_gaps else None,
                       speed=(sum(body) / sum(body_gaps[:len(body)])) if body and len(body_gaps) >= len(body) and sum(body_gaps[:len(body)]) > 0 else None,
                       steps=len(steps), first_step=steps[0], last_step=steps[-1], turn=end_turn,
                       pulled=math.hypot(end_right - rest_row[1], end_ahead - rest_row[2]), ended=last.split()[0], flag=last.split()[1])


def survey(args):
    trials = list(survey_trials(args.dirs))
    bad = [t for t in trials if t["clock"] and not t["clock"]["ok"]]
    print(f"{len(trials)} trials, {sum(1 for t in trials if not t['moved'])} never moved, {len(bad)} in missions that lost their clock")
    cells = defaultdict(list)
    for t in trials:
        if t["moved"]:
            cells[(t["stance"], t["anim"])].append(t)
    out = open(args.tsv, "w", encoding="utf-8") if args.tsv else None
    head = ["stance", "anim", "n", "first_s", "speed", "step_m", "gap_s", "bearing", "cycle_m", "cycle_s", "two_m", "min_m", "after_brake_m", "stop_s", "turn", "pulled_m"]
    if out:
        print("\t".join(head), file=out)
    print("\t".join(head))
    for (stance, anim), ts in cells.items():
        cyc = [t for t in ts if t["arm"] == "cycle"]
        two = [t for t in ts if t["arm"] == "two"]
        mins = [t for t in ts if t["arm"] == "min"]
        timed = [t for t in ts if t["brake"] is not None]
        row = [stance, anim, str(len(ts)), span([t["first"] for t in ts]), med([t["speed"] for t in ts if t["arm"] in ("cycle", "two")]),
               med([t["step"] for t in ts], 3), med([t["gap"] for t in ts], 3), med([t["bearing"] for t in ts], 0),
               span([t["dist"] for t in cyc]), med([t["rest"] for t in cyc]), span([t["dist"] for t in two]), span([t["dist"] for t in mins], 3),
               span([t["after_brake"] for t in timed], 3), span([t["stop_time"] for t in timed]), span([abs(t["turn"]) for t in ts], 1),
               span([t["pulled"] for t in ts], 3)]
        print("\t".join(row))
        if out:
            print("\t".join(row), file=out)
    if out:
        out.close()


# --- ways of stopping a stride ----------------------------------------------------------------------------------------------

def stop(args):
    cells, seen = defaultdict(list), defaultdict(list)
    for meta, rows in missions(args.dirs):
        far = {}
        for kind, rest in rows:
            if kind == "V" and "gone" not in rest:
                parts = [p.strip() for p in rest.split("|")]
                far[int(parts[0])] = (float(parts[3].split()[0]), float(parts[4].split()[1]))
        for kind, rest in rows:
            if kind == "NOT":
                print("no stop:", rest)
            if kind != "Z":
                continue
            p = [x.strip() for x in rest.split("|")]
            n, stance, anim, way, when, _ = p[0].split()
            gone, after, side = [float(v) for v in p[2].split()]
            moves, last = p[3].split()
            jump, gap = [float(v) for v in p[6].split()]
            key = (stance if args.by == "stance" else anim, way, when)
            cells[key].append(dict(after=after, side=side, moves=int(moves), last=float(last), showed=float(p[4]), ended=p[5].split()[0], turn=float(p[5].split()[1]),
                                   jump=jump, gap=gap))
            if int(n) in far:
                seen[key].append(far[int(n)])
    print("\t".join(["stance" if args.by == "stance" else "stride", "way", "asked at", "n", "m after it", "in jumps", "moves after it", "s until the last", "s until the stop shows",
                     "never showed it", "ended in", "turned deg worst", "other machine: m apart worst"]))
    for key, ts in sorted(cells.items()):
        ends = defaultdict(int)
        for t in ts:
            ends[t["ended"]] += 1
        print("\t".join([*key, str(len(ts)), span([t["after"] for t in ts], 3), span([t["after"] / t["jump"] for t in ts if t["jump"] > 0]), span([t["moves"] for t in ts], 0),
                         span([max(t["last"], 0) for t in ts]), span([t["showed"] for t in ts if t["showed"] >= 0]), str(sum(1 for t in ts if t["showed"] < 0)),
                         " ".join(f"{k} {v}" for k, v in sorted(ends.items(), key=lambda kv: -kv[1])[:2]), fmt(max(abs(t["turn"]) for t in ts), 1),
                         fmt(max((a for a, _ in seen.get(key, [])), default=None))]))


# --- fire during a driven stride ---------------------------------------------------------------------------------------

def fire_trials(dirs):
    for meta, rows in missions(dirs):
        ck = clock(meta, rows)
        nm = names(rows)
        shots = paths(rows, "R")
        trace = paths(rows)
        barrel = paths(rows, "B")
        for kind, rest in rows:
            if kind == "NOT":
                yield dict(meta=meta, clock=ck, ok=False, why=rest)
            if kind != "F":
                continue
            head, engaged, brake, end, last = [p.strip() for p in rest.split("|")]
            n, stance, anim, rep = head.split()[:4]
            arm = " ".join(head.split()[4:])
            n = int(n)
            brake = float(brake)
            mine = shots.get(n, [])
            path = trace.get(n, [])
            moving = [nm.get(int(s[1]), "?") for s in mine]
            stride = [s for s, name in zip(mine, moving) if name == anim.lower()]
            right, ahead, turn = [float(x) for x in end.split()]
            # His turn while he was driven: the largest in the trace up to the stop.
            turned = max((abs(p[3]) for p in path if p[0] <= brake + 0.5), default=0.0)
            yield dict(meta=meta, clock=ck, ok=True, stance=stance, anim=anim, arm=arm, brake=brake,
                       before=sum(1 for s in mine if -3 <= s[0] < 0) / 3,
                       during=sum(1 for s in mine if 0.6 <= s[0] < brake),
                       barrel=[b[1] for b in barrel.get(n, []) if 0.3 <= b[0] < brake], in_stride=len(stride), hits_in_stride=sum(1 for s in stride if s[2] > 0),
                       after=sum(1 for s in mine if brake <= s[0] < brake + 3.5),
                       next_shot=min((s[0] for s in mine if s[0] >= 0), default=None),
                       after_brake=min((s[0] - brake for s in mine if s[0] >= brake), default=None),
                       hits_before=sum(1 for s in mine if -3 <= s[0] < 0 and s[2] > 0), shots_before=sum(1 for s in mine if -3 <= s[0] < 0),
                       dist=math.hypot(right, ahead), turned=turned, end_turn=turn)


def fire(args):
    trials = list(fire_trials(args.dirs))
    good = [t for t in trials if t["ok"]]
    print(f"{len(trials)} lanes, {len(trials) - len(good)} never came to the step: " + "; ".join(sorted({t['why'].split(' ', 4)[-1][:60] for t in trials if not t['ok']}))[:300])
    cells = defaultdict(list)
    for t in good:
        cells[(t["stance"], t["anim"], t["arm"])].append(t)
    head = ["stance", "stride", "arm", "n", "rounds/s before", "rounds 0.6 s to stop", "of them in the stride", "lanes that fired in the stride",
            "first round after the order, s", "first round after the stop, s", "rounds in 3.5 s after", "turned by, deg", "moved, m", "barrel off the enemy in the stride, deg"]
    print("\t".join(head))
    out = open(args.tsv, "w", encoding="utf-8") if args.tsv else None
    if out:
        print("\t".join(head), file=out)
    for (stance, anim, arm), ts in cells.items():
        row = [stance, anim, arm, str(len(ts)), med([t["before"] for t in ts]), str(sum(t["during"] for t in ts)), str(sum(t["in_stride"] for t in ts)),
               f"{sum(1 for t in ts if t['in_stride'])}/{len(ts)}", span([t["next_shot"] for t in ts]), span([t["after_brake"] for t in ts]),
               med([t["after"] for t in ts], 1), span([t["turned"] for t in ts], 1), med([t["dist"] for t in ts]), span([b for t in ts for b in t["barrel"]], 1)]
        print("\t".join(row))
        if out:
            print("\t".join(row), file=out)
    if out:
        out.close()


# --- the step to a mark --------------------------------------------------------------------------------------------------

LEG = ["result", "error", "along", "across", "facing", "order", "shown", "first", "stop", "rest", "end", "jumps", "jump", "stops", "orders", "gap", "ran_on", "again"]


def step_trials(dirs):
    for meta, rows in missions(dirs):
        ck = clock(meta, rows)
        seen = {}
        for kind, rest in rows:
            if kind == "V" and "gone" not in rest:
                parts = [p.strip() for p in rest.split("|")]
                apart, turn = parts[3].split()
                moves, largest, gap = parts[4].split()
                seen[int(parts[0])] = dict(apart=float(apart), turn=float(turn), moves=int(moves), largest=float(largest), gap=float(gap), anims=parts[5])
        all_legs = defaultdict(list)
        for kind, rest in rows:
            if kind == "D":
                n, _, body = rest.partition(" ")
                all_legs[int(n)] += [leg for leg in body.split(";") if leg]
        for kind, rest in rows:
            if kind == "NOT":
                yield dict(meta=meta, clock=ck, ok=False, why=rest)
            if kind != "T":
                continue
            head, legs, pulled, last = [p.strip() for p in rest.split("|")]
            n, stance, bearing, dist, rep, cls, far = head.split()
            out = []
            for leg in (all_legs.get(int(n)) or legs.split()):
                f = leg.split(",")
                out.append({k: (v if k == "result" else float(v)) for k, v in zip(LEG, f)})
            yield dict(meta=meta, clock=ck, ok=True, n=int(n), stance=stance, bearing=float(bearing), dist=float(dist), cls=cls, far=float(far), legs=out,
                       pulled=float(pulled.split()[0]), pulled_turn=float(pulled.split()[1]), max_step=float(last.split()[2]), seen=seen.get(int(n)))


def pct(values, q):
    values = sorted(values)
    return values[min(len(values) - 1, int(q * len(values)))] if values else None


def fmt(value, digits=3):
    return "–" if value is None else f"{value:.{digits}f}"


def step(args):
    trials = list(step_trials(args.dirs))
    good = [t for t in trials if t["ok"]]
    print(f"{len(trials)} lanes, {len(trials) - len(good)} never came to the step")
    keys = {"dist": lambda t: (t["stance"], t["cls"], t["dist"]), "bearing": lambda t: (t["stance"], t["cls"], t["bearing"]),
            "stance": lambda t: (t["stance"], t["cls"], "all")}[args.by]
    cells = defaultdict(list)
    for t in good:
        if args.min_dist <= t["dist"] <= args.max_dist:
            cells[keys(t)].append(t)
    head = ["stance", "soldier", args.by, "n", "results", "error m: median", "90%", "worst", "along m: median [range]", "across m: worst", "facing deg: worst",
            "to first movement s", "to rest s", "to the end s", "interval s", "pulled m: worst", "jumps", "taken again"]
    print("\t".join(head))
    for key, ts in sorted(cells.items(), key=lambda kv: (kv[0][0], kv[0][1], str(kv[0][2]) if isinstance(kv[0][2], str) else kv[0][2])):
        first = [t["legs"][0] for t in ts]
        results = defaultdict(int)
        for leg in first:
            results[leg["result"]] += 1
        went = [leg for leg in first if leg["result"] == "arrived"]
        errs = [leg["error"] for leg in first if leg["result"] in ("arrived", "there")]
        row = [key[0], key[1].replace("B_", ""), str(key[2]), str(len(ts)), " ".join(f"{k} {v}" for k, v in sorted(results.items())),
               fmt(median(errs) if errs else None), fmt(pct(errs, 0.9)), fmt(max(errs) if errs else None), span([leg["along"] for leg in went], 3),
               fmt(max((abs(leg["across"]) for leg in went), default=None)), fmt(max((abs(leg["facing"]) for leg in went), default=None), 1),
               med([leg["first"] for leg in went if leg["first"] >= 0]), med([leg["rest"] for leg in went if leg["rest"] >= 0]), med([leg["end"] for leg in went]),
               med([leg["gap"] for leg in went if leg["jumps"] >= 2], 3), fmt(max((t["pulled"] for t in ts), default=None)), med([leg["jumps"] for leg in went], 0), str(sum(1 for leg in went if leg.get("again", 0) > 0))]
        print("\t".join(row))
    turns = [t for t in good if len(t["legs"]) > 1]
    if turns:
        print("\nthere and back, by the number of the leg (odd legs end at the mark, even ones where he began): error m, median [range]")
        most = max(len(t["legs"]) for t in turns)
        by = defaultdict(list)
        for t in turns:
            for i, leg in enumerate(t["legs"]):
                by[(t["stance"], i + 1)].append(leg["error"])
        for stance in sorted({k[0] for k in by}):
            print(stance + "\t" + "\t".join(span(by[(stance, i)], 3) for i in range(1, most + 1) if (stance, i) in by))
    saw = [t for t in good if t["seen"]]
    if saw:
        print("\nwhat the other machine saw: lanes, metres apart at the end median [range], degrees apart worst, moves it saw median, their gap s, its largest jump m")
        for stance in sorted({t["stance"] for t in saw}):
            ts = [t["seen"] for t in saw if t["stance"] == stance]
            print("\t".join([stance, str(len(ts)), span([x["apart"] for x in ts], 3), fmt(max(abs(x["turn"]) for x in ts), 1), med([x["moves"] for x in ts], 0),
                             med([x["gap"] for x in ts if x["gap"] >= 0], 3), fmt(max(x["largest"] for x in ts))]))
        print("animations it saw:", sorted({a for t in saw for a in t["seen"]["anims"].split(",")}))


# --- the lean as a move -----------------------------------------------------------------------------------------------------

def lean(args):
    cells = defaultdict(list)
    lanes = 0
    for meta, rows in missions(args.dirs):
        turns = defaultdict(list)
        for kind, rest in rows:
            if kind == "K":
                n, _, body = rest.partition(" ")
                turns[int(n)] += [[float(v) for v in t.split(",")] for t in body.split(";") if t]
        for kind, rest in rows:
            if kind == "NOT":
                print("no lean:", rest)
            if kind != "L":
                continue
            head, made, end, last = [p.strip() for p in rest.split("|")]
            n, stance, side, exit_, variant, rep = head.split()
            lanes += 1
            right, ahead, turn = [float(v) for v in end.split()]
            cells[(stance, side, exit_, variant)].append(dict(turns=turns[int(n)], right=right, ahead=ahead, turn=turn, flag=last.split()[-1]))
    print(f"{lanes} lanes")
    head = ["stance", "side", "exit", "variant", "lanes", "turns", "in s", "out s", "eye right m", "eye up m", "place right while leaned m", "left over right m", "ahead m",
            "the fix's error m: median [range]", "a turn s", "after all turns: right m", "ahead m", "turned deg worst"]
    print("\t".join(head))
    for (stance, side, exit_, variant), ts in sorted(cells.items()):
        allt = [t for lane in ts for t in lane["turns"]]
        if not allt:
            continue
        col = lambda i: [t[i] for t in allt]
        fixes = [t[7] for t in allt if t[7] >= 0]
        print("\t".join([stance, side, exit_, variant, str(len(ts)), str(len(allt)), span(col(0)), span(col(1)), span(col(2), 3), med(col(3), 3), med(col(4), 3), span(col(5), 3),
                         med(col(6), 3), span(fixes, 3), med(col(8)), span([t["right"] for t in ts], 3), span([t["ahead"] for t in ts], 3),
                         fmt(max(abs(t["turn"]) for t in ts), 1)]))


# --- out again after a time behind cover -------------------------------------------------------------------------------------

def resight_trials(dirs):
    for meta, rows in missions(dirs):
        ck = clock(meta, rows)
        shots, seen, marks, shifts = paths(rows, "R"), paths(rows, "E"), {}, {}
        for kind, rest in rows:
            if kind == "M":
                n, _, body = rest.partition(" ")
                marks[int(n)] = [float(v) for v in body.split(",")]
            if kind == "S":
                n, _, body = rest.partition(" ")
                shifts[int(n)] = [float(v) for v in body.split(",")]
        for kind, rest in rows:
            if kind == "NOT":
                yield dict(meta=meta, clock=ck, ok=False, why=rest)
            if kind != "X":
                continue
            parts = [p.strip() for p in rest.split("|")]
            n, lane, stance, method, aid, hide, enemy, rep, *more = parts[0].split()
            n = int(n)
            inside, face, mirror = (float(more[0]), float(more[1]), int(more[2])) if len(more) >= 3 else (None, None, 1)
            lst = lambda text: [v.strip().strip('"') for v in text.strip("[]").split(",")]
            past = float(more[3]) if len(more) > 3 else None
            know = lst(parts[3])
            back = lst(parts[5])
            t_hidden, t_out, t_reached, t_back, t_done = marks.get(n, [-1] * 5)
            mine, cells = shots.get(n, []), seen.get(n, [])
            t = dict(meta=meta, clock=ck, ok=True, n=n, lane=lane, stance=stance, method=method, aid=aid, hide=float(hide), enemy=enemy, why=parts[8],
                     inside=inside, face=face, out=past, side="R" if mirror > 0 else "L",
                     acquired=float(parts[1]), age=float(know[0]), believed=float(know[1]), target=know[2] == "true", knows=float(know[3]),
                     command=know[4] if len(know) > 4 else "?", taken=int(parts[6]), cross=float(parts[7]), back_error=float(back[1]), back_s=float(back[0]),
                     reach=float(parts[4]), came_out=t_out >= 0 and "no lean" not in parts[8] and "step in" not in parts[8])
            moved = shifts.get(n, [-9, -9])
            t["place_shift"], t["eye_shift"] = (moved[0], moved[1]) if moved[0] > -9 else (None, None)
            if t_out >= 0:
                end = t_back if t_back >= 0 else t_out + 7
                window = [s for s in mine if t_out <= s[0] <= end]
                t["blind"] = sum(1 for s in mine if t_hidden + 0.3 <= s[0] < t_out)
                t["shots"], t["hits"] = len(window), sum(1 for s in window if s[1] > 0)
                t["first_shot"] = min((s[0] - t_out for s in window), default=None)
                t["first_hit"] = min((s[0] - t_out for s in window if s[1] > 0), default=None)
                hidden = [c[1] for c in cells if t_hidden + 0.5 <= c[0] < t_out]
                t["hidden_cells"] = median(hidden) if hidden else None
                level = (max(hidden) if hidden else 0)
                out = [c[1] for c in cells if (t_reached if t_reached >= 0 else t_out + 1) <= c[0] <= end]
                t["out_cells"] = median(out) if out else None
                t["exposed_s"] = sum(0.4 for c in cells if c[0] >= t_out and c[1] > level + 1)
                t["first_exposed"] = min((c[0] - t_out for c in cells if c[0] >= t_out and c[1] > level + 1), default=None)
                t["rehidden"] = min((c[0] - t_back for c in cells if t_back >= 0 and c[0] >= t_back and c[1] <= level), default=None) if t_back >= 0 else None
            yield t


def resight(args):
    trials = list(resight_trials(args.dirs))
    good = [t for t in trials if t["ok"]]
    print(f"{len(trials)} lanes, {len(trials) - len(good)} never fired two rounds at the start; most a soldier knew of another lane's enemy: "
          f"{max((t['cross'] for t in good), default=0):.2f}; missions that kept their clock: {sorted({t['clock']['ok'] for t in good if t['clock']})}")
    keys = [k for k in args.by.split(",") if k]
    cells = defaultdict(list)
    for t in good:
        cells[tuple(t[k] for k in keys)].append(t)
    head = keys + ["lanes", "order at the time: STOP", "came out", "his place moved m", "his eye moved m", "age of the sighting s", "rounds into the wall", "first round s", "lanes that fired", "first hit s", "lanes that hit",
                   "rounds", "hits", "cells hidden", "cells out", "first shown s", "shown for s", "hidden again s", "hits taken", "back: error m", "what went wrong"]
    print("\t".join(head))
    for key, ts in sorted(cells.items(), key=lambda kv: [str(v) if isinstance(v, str) else f"{v:09.2f}" for v in kv[0]]):
        out = [t for t in ts if t["came_out"]]
        wrong = defaultdict(int)
        for t in ts:
            if t["why"] != "ok":
                wrong[t["why"][:28]] += 1
        print("\t".join([str(v) for v in key] + [str(len(ts)), str(sum(1 for t in ts if t["command"] == "STOP")), str(len(out)), med([t["place_shift"] for t in out], 3), med([t["eye_shift"] for t in out], 3), med([t["age"] for t in ts]),
                         med([t.get("blind") for t in out], 0), span([t.get("first_shot") for t in out]), f"{sum(1 for t in out if t.get('first_shot') is not None)}/{len(out)}",
                         span([t.get("first_hit") for t in out]), f"{sum(1 for t in out if t.get('first_hit') is not None)}/{len(out)}",
                         med([t.get("shots") for t in out], 0), med([t.get("hits") for t in out], 0), med([t.get("hidden_cells") for t in out], 0),
                         med([t.get("out_cells") for t in out], 0), med([t.get("first_exposed") for t in out]), med([t.get("exposed_s") for t in out], 1),
                         med([t.get("rehidden") for t in out]), med([t["taken"] for t in out], 0), span([t["back_error"] for t in out if t["back_error"] >= 0]),
                         "; ".join(f"{k} {v}" for k, v in wrong.items())]))


# --- the same corner fought three ways --------------------------------------------------------------------------------------

def rows_of(rows, kind, sep=";"):
    """Rows of text by lane number, in order."""
    out = defaultdict(list)
    for k, rest in rows:
        if k == kind:
            n, _, body = rest.partition(" ")
            # What a grenade's row says may hold the separator itself: there a new one begins with a time.
            parts = re.split(re.escape(sep) + r"(?=[\d.]+,)", body) if kind == "K" else body.split(sep)
            out[int(n)] += [r.split(",") for r in parts if r]
    return out


def arms_trials(dirs):
    for meta, rows in missions(dirs):
        ck = clock(meta, rows)
        panel = next((rest for kind, rest in rows if kind == "PANEL"), "")
        seen, turns, fired, bangs = paths(rows, "E"), rows_of(rows, "Y"), paths(rows, "R"), rows_of(rows, "K")
        lean = "lean=true" in panel
        mode = re.search(r"mode=(\w+)", panel)
        squad = re.search(r"squad=(\w+)", panel)
        for kind, rest in rows:
            if kind == "NOT":
                yield dict(ok=False, clock=ck, why=rest)
            if kind != "A":
                continue
            p = [x.strip() for x in rest.split("|")]
            n, lane, mirror, stance, arm, enemy, know, rep = p[0].split()
            n = int(n)
            begun, done = [int(v) for v in p[2].split()]
            shots, hits, first, first_hit = [float(v) for v in p[3].split()]
            end = p[5].split()
            left, away, far, kept = [float(v) for v in p[8].split()]
            later = p[9].split()
            cells = seen.get(n, [])
            # A round counts as blind when the samples on either side of it show nothing of him.
            blind = 0
            for shot in fired.get(n, []):
                near = [c[1] for c in cells if abs(c[0] - shot[0]) <= 0.45]
                blind += bool(near) and max(near) == 0
            log = [dict(method=t[0], at=float(t[1]), out=float(t[2]), first=float(t[3]), rounds=int(float(t[4])), word=float(t[5]), why=t[6], back=float(t[7]),
                        error=float(t[8]), facing=float(t[9])) for t in turns.get(n, []) if len(t) == 10]
            yield dict(ok=True, clock=ck, n=n, kind=lane, side="R" if int(mirror) > 0 else "L", stance=stance, arm=arm + ("+lean setting" if lean and arm == "mod" else ""), enemy=enemy, know=know,
                       mode=mode[1] if mode else "?", squad=squad[1] if squad else "?", offer=p[1], begun=begun, done=done, shots=int(shots), hits=int(hits), first=first, first_hit=first_hit,
                       taken=int(p[4]), end_m=float(end[0]) if end[0] != "-" else None, end_order=end[1], ended=p[6], cross=float(p[7]), left=left, away=away, far=far, kept=int(kept),
                       later_m=float(later[0]) if later[0] != "-" else None, later_order=later[1], later_mode=later[2],
                       shown=sum(c[1] for c in cells) / len(cells) if cells else None, open_share=100 * sum(1 for c in cells if c[1] > 1) / len(cells) if cells else None,
                       seconds=0.4 * len(cells), blind=blind, log=log,
                       threw=sum(1 for b in bangs.get(n, []) if b[1].startswith("threw")), burst=sum(1 for b in bangs.get(n, []) if b[1].startswith("burst")),
                       worst_burst=max((float(b[2]) for b in bangs.get(n, []) if b[1].startswith("burst")), default=0))


def arms(args):
    trials = list(arms_trials(args.dirs))
    good = [t for t in trials if t["ok"]]
    print(f"{len(trials)} lanes, {len(trials) - len(good)} never began; most a soldier knew of another lane's enemy: {max((t['cross'] for t in good), default=0):.2f}; "
          f"missions that kept their clock: {sorted({t['clock']['ok'] for t in good if t['clock']})}")
    never = defaultdict(int)
    for t in trials:
        if not t["ok"]:
            head, _, why = t["why"].partition("|")
            never[" ".join(head.split()[3:5]) + ":" + re.sub(r"[\d.]+", "", why)] += 1
    for why, n in never.items():
        print(f"  never began: {n} lanes, {why}")
    keys = [k for k in args.by.split(",") if k]
    groups = defaultdict(list)
    for t in good:
        groups[tuple(t[k] for k in keys)].append(t)
    count = lambda vs: "; ".join(f"{k} {v}" for k, v in sorted(((k, vs.count(k)) for k in set(vs)), key=lambda kv: -kv[1]))
    print("\t".join(keys + ["lanes", "offered", "turns begun, done a lane", "rounds a minute", "of them while nothing of him shows", "hits a minute", "lanes that hit", "first hit s", "cells shown, mean of the time", "% of the time shown",
                            "hits taken a minute", "his order left STOP: lanes", "after s", "s more than 1.5 m off", "farthest m", "acts to keep him", "at the end: m off", "order", "ended", "8 s later: m off", "order", "mode", "grenades he threw", "lanes in which one burst by him", "its damage to him: worst"]))
    for key, ts in sorted(groups.items()):
        minutes = sum(t["seconds"] for t in ts) / 60 or 1
        print("\t".join([str(v) for v in key] + [str(len(ts)), str(sum(1 for t in ts if t["offer"] not in ("-",) and not t["offer"].startswith("none"))),
              f"{med([t['begun'] for t in ts], 0)}, {med([t['done'] for t in ts], 0)}", f"{sum(t['shots'] for t in ts) / minutes:.1f}", f"{sum(t['blind'] for t in ts) / minutes:.1f}", f"{sum(t['hits'] for t in ts) / minutes:.1f}",
              f"{sum(1 for t in ts if t['hits'])}/{len(ts)}", span([t["first_hit"] for t in ts if t["first_hit"] >= 0], 1), med([t["shown"] for t in ts]), med([t["open_share"] for t in ts], 0),
              f"{sum(t['taken'] for t in ts) / minutes:.1f}", str(sum(1 for t in ts if t["left"] >= 0)), med([t["left"] for t in ts if t["left"] >= 0], 1), med([t["away"] for t in ts], 1), span([t["far"] for t in ts], 1),
              med([t["kept"] for t in ts], 0), span([t["end_m"] for t in ts]), count([t["end_order"] for t in ts]), count([re.sub(r"[\d.]+", "", t["ended"])[:24] for t in ts]),
              med([t["later_m"] for t in ts]), count([t["later_order"] for t in ts]), count([t["later_mode"] for t in ts]),
              str(sum(t["threw"] for t in ts)), str(sum(1 for t in ts if t["burst"])), f"{max(t['worst_burst'] for t in ts):.1f}"]))
    offers = defaultdict(int)
    for t in good:
        if t["offer"] != "-":
            offers[(t["kind"], re.sub(r" [\d.]+$", "", t["offer"]))] += 1
    print("\noffers:", "; ".join(f"{k}: {o} {v}" for (k, o), v in sorted(offers.items())))
    turns = defaultdict(list)
    for t in good:
        for i, turn in enumerate(t["log"]):
            turns[tuple(t[k] for k in keys)].append(dict(turn, nth=i + 1))
    if turns:
        print("\nthe turns\n" + "\t".join(keys + ["turns", "s until out", "s until the first round", "turns without a round", "rounds", "s out until the word back", "why", "s from the word until at the anchor",
                                                  "m from it: median", "worst", "of the tenth and later: median", "degrees off his facing: median", "worst"]))
        for key, ts in sorted(turns.items()):
            tenth = [t["error"] for t in ts if t["nth"] >= 10]
            print("\t".join([str(v) for v in key] + [str(len(ts)), span([t["out"] for t in ts if t["out"] >= 0]), span([t["first"] for t in ts if t["first"] >= 0]), str(sum(1 for t in ts if t["first"] < 0)),
                  med([t["rounds"] for t in ts], 0), med([t["word"] for t in ts], 1), count([t["why"] for t in ts]), span([t["back"] for t in ts]), med([t["error"] for t in ts], 3), fmt(max(t["error"] for t in ts)),
                  med(tenth, 3), med([abs(t["facing"]) for t in ts], 1), fmt(max(abs(t["facing"]) for t in ts), 1)]))


# --- the recogniser checked with bodies ----------------------------------------------------------------------------------

def bodies(args):
    things, moved, none = defaultdict(list), [], defaultdict(int)
    for meta, rows in missions(args.dirs):
        for kind, rest in rows:
            if kind == "PANEL":
                moved = re.findall(r"\[(-?\d+),(-?\d+)\]", rest)
            if kind == "T":
                print("cost:", rest)
            if kind != "O":
                continue
            head = rest.split("|")[0].split()
            if head[-1] == "none":
                none[head[1]] += 1
                continue
            p = [x.strip() for x in rest.split("|")]
            things[head[1]].append(dict(side=head[3], hidden=int(p[1]), moved=[int(v) for v in p[2].split()], shown=int(p[3]), sees=[float(v) for v in p[4].split()],
                                      leaned=[float(v) for v in p[6].split()[:5]] if len(p) > 6 else None))
    every = [t for ts in things.values() for t in ts]
    print("\t".join(["thing", "threat bearings without a corner", "corners", "cells the threat sees at the anchor: none", "1 or 2", "more", "cells at the place out: median", "out and he does not see the threat"]))
    for name, ts in list(things.items()) + [("all", every)]:
        print("\t".join([name, str(none[name] if name != "all" else sum(none.values())), str(len(ts)), str(sum(1 for t in ts if t["hidden"] == 0)), str(sum(1 for t in ts if 1 <= t["hidden"] <= 2)),
                         str(sum(1 for t in ts if t["hidden"] > 2)), med([t["shown"] for t in ts], 0), str(sum(1 for t in ts if min(t["sees"]) < 0.5))]))
    leaned = [t for t in every if t["leaned"]]
    if leaned:
        for says, words in ((1, "a lean sees the threat"), (0, "a lean does not")):
            ts = [t for t in leaned if t["leaned"][0] == says]
            print(f"the recogniser says {words}: {len(ts)} corners, his eye did in {sum(1 for t in ts if t['leaned'][1] >= 0.5)}, cells shown while leaned {med([t['leaned'][2] for t in ts], 0)}")
    print("\nthe threat is not where he believes it: corners still hidden (at most 2 cells), of those hidden before\n" + "\t".join(["across m, along m", "towards his open side", "away from it"]))
    base = [t for t in every if t["hidden"] <= 2]
    for i, (across, along) in enumerate(moved):
        toward = [t for t in base if int(t["side"]) * int(across) > 0]
        away = [t for t in base if int(t["side"]) * int(across) < 0]
        cell = lambda ts: f"{sum(1 for t in ts if t['moved'][i] <= 2)}/{len(ts)}"
        print(f"{across}, {along}\t" + (f"{cell(base)}" if int(across) == 0 else f"{cell(toward)}\t{cell(away)}"))


# --- seating him, and the word to stop -------------------------------------------------------------------------------------

def seat(args):
    trials = []
    for meta, rows in missions(args.dirs):
        for kind, rest in rows:
            if kind != "J":
                continue
            p = [x.strip() for x in rest.split("|")]
            n, lane, mirror, stance, dist, bearing, off = p[0].split()
            took, result, error, facing, cells = [v.strip() for v in p[2].split(";")]
            turn = p[3].split()
            hidden, over, end, ended = [v.strip() for v in p[4].split(";")]
            trials.append(dict(kind=lane, side="R" if int(mirror) > 0 else "L", stance=stance, dist=float(dist), bearing=int(float(bearing)), off=int(float(off)), offer=p[1],
                               took=float(took), result=result, error=float(error), facing=abs(float(facing)), cells=float(cells),
                               method=turn[0], word=float(turn[1]) if len(turn) == 4 else None, state=turn[2] if len(turn) == 4 else p[3],
                               hidden=float(hidden), over=float(over), end=float(end)))
    print(f"{len(trials)} lanes")
    for keys in (["dist"], ["bearing"], ["stance", "off"]):
        groups = defaultdict(list)
        for t in trials:
            groups[tuple(t[k] for k in keys)].append(t)
        print("\n" + "\t".join(keys + ["lanes", "a corner offered", "seated", "s", "m from the anchor: median", "90%", "worst", "degrees off: worst", "lanes the threat still sees", "not offered or not seated, and why"]))
        for key, ts in sorted(groups.items()):
            ok = [t for t in ts if t["result"] in ("arrived", "there")]
            why = defaultdict(int)
            for t in ts:
                if t not in ok:
                    why[t["offer"] if t["offer"].startswith(("none", "never")) else t["result"]] += 1
            print("\t".join([str(k) for k in key] + [str(len(ts)), str(sum(1 for t in ts if not t["offer"].startswith(("none", "never")))), str(len(ok)), span([t["took"] for t in ok]),
                  med([t["error"] for t in ok], 3), fmt(pct([t["error"] for t in ok], 0.9) if ok else None), fmt(max((t["error"] for t in ok), default=None) if ok else None),
                  fmt(max((t["facing"] for t in ok), default=0), 1), str(sum(1 for t in ok if t["cells"] > 0)), "; ".join(f"{k} {v}" for k, v in why.items())]))
    print("\nthe word to stop\n" + "\t".join(["method", "stance", "state at the word", "lanes", "s until hidden: median", "worst", "s until the routine is over: median", "worst", "m from the anchor then: median", "worst"]))
    groups = defaultdict(list)
    for t in trials:
        if t["word"] is not None:
            groups[(t["method"], t["stance"], t["state"])].append(t)
    for key, ts in sorted(groups.items()):
        hid, over = [t["hidden"] for t in ts if t["hidden"] >= 0], [t["over"] for t in ts if t["over"] >= 0]
        print("\t".join(list(key) + [str(len(ts)), med(hid), fmt(max(hid, default=None) if hid else None, 2) + ("" if len(hid) == len(ts) else f" ({len(ts) - len(hid)} never)"), med(over), fmt(max(over) if over else None, 2),
              med([t["end"] for t in ts if t["end"] >= 0], 3), fmt(max((t["end"] for t in ts if t["end"] >= 0), default=0))]))


# --- a wall ahead of a lean --------------------------------------------------------------------------------------------------

def leanwall(args):
    """By cover, weapon, stance and side: the nearest distance from which his place moves as in the open."""
    cells = defaultdict(list)
    for meta, rows in missions(args.dirs):
        for kind, rest in rows:
            if kind == "Q":
                p = [x.strip() for x in rest.split("|")]
                n, stance, side, cover, weapon, dist, rep = p[0].split()
                aside, ahead, eye, up = [float(v) for v in p[2].split()]
                face = [float(v) for v in p[1].split()]
                held, length = p[4].split()
                cells[(cover, weapon, float(length), stance, side)].append((float(dist), face, aside, eye, float(p[3]), held))
    print("\t".join(["cover", "weapon", "its length m", "stance", "side", "m from the face: his place moved aside m, his eye m"]))
    for key, ts in sorted(cells.items(), key=lambda kv: (kv[0][0], kv[0][2], kv[0][1], kv[0][3], kv[0][4])):
        print("\t".join([str(k) for k in key] + ["  ".join(f"{d:.1f}: {aside:.2f}, {eye:.2f}" for d, face, aside, eye, reached, held in sorted(ts))]))


# --- what a driven step must read for itself ---------------------------------------------------------------------------------

def guards(args):
    cells, squad = {}, defaultdict(list)
    for meta, rows in missions(args.dirs):
        for kind, rest in rows:
            if kind == "F":
                head, orders, places = [x.strip() for x in rest.split("|")]
                _, case, stance = head.split()
                squad[case, stance].append((orders, [float(v) for v in places.split()]))
            if kind != "G":
                continue
            p = [x.strip() for x in rest.split("|")]
            n, what, case, stance, rep = p[0].split()
            moved, after, first = [float(v) for v in p[3].split()]
            weapon, err, rest_s = p[5].split()
            a = cells.setdefault((what, case, stance), dict(cmd=set(), res=defaultdict(int), moved=[], after=[], first=[], weapon=set(), err=[], rest=[]))
            a["cmd"].add(p[1] or "none")
            a["res"][p[2]] += 1
            a["moved"].append(moved)
            a["after"].append(after)
            if first >= 0:
                a["first"].append(first)
            a["weapon"].add(weapon.split("_")[0])
            if float(err) >= 0:
                a["err"].append(float(err))
            if float(rest_s) >= 0:
                a["rest"].append(float(rest_s))
    print("\t".join(["kind", "case", "stance", "lanes", "his order before", "the tool's answer", "moved m", "of it after the hand-back m: median", "worst", "began s after it",
                     "the tool's error m", "at rest s after the event", "weapon in hand"]))
    for (what, case, stance), a in cells.items():
        print("\t".join([what, case, stance, str(len(a["moved"])), ",".join(sorted(a["cmd"])), "; ".join(f"{k} {v}" for k, v in a["res"].items()), med(a["moved"]),
                         med(a["after"]), fmt(max(a["after"]), 2), med(a["first"]), med(a["err"]), med(a["rest"]), ",".join(sorted(a["weapon"]))]))
    if squad:
        print("\na man of a squad\n" + "\t".join(["case", "stance", "lanes", "orders he was seen under", "m from his place in the formation: before the step", "at the end"]))
        for (case, stance), ts in squad.items():
            orders = sorted({o.split(":")[1] for text, _ in ts for o in text.split(",")})
            print("\t".join([case, stance, str(len(ts)), ",".join(orders), span([v[0] for _, v in ts]), span([v[1] for _, v in ts])]))


# --- recognising a corner by rays ------------------------------------------------------------------------------------------

def detect(args):
    lanes, things = defaultdict(list), defaultdict(list)
    for meta, rows in missions(args.dirs):
        for kind, rest in rows:
            p = [x.strip() for x in rest.split("|")]
            if kind == "C":
                lane, mirror, threat, stance = p[0].split()
                found = []
                # Each corner found: side, kind, [what is missing or ok], anchor x y, out x y, room, angle, rays | body places seen, the place out sees.
                for part in " | ".join(p[3:-1]).split(" ; "):
                    if "[" not in part:
                        continue
                    f = part.split()
                    why = part[part.index("[") + 1:part.index("]")]
                    tail = part[part.index("]") + 1:].replace("|", " ").split()
                    found.append(dict(side=f[0], kind=f[1], why=why, tail=tail))
                lanes[(lane, threat, stance)].append(dict(mirror=mirror, found=found, ms=float(p[-1])))
            if kind == "B":
                kinds = [int(v) for v in p[5].split()]
                bad = [int(v) for v in p[7].split()]
                things[p[0]].append(dict(places=int(p[2]), with_=int(p[3]), corners=int(p[4]), kinds=kinds, angles=[int(v) for v in p[6].split()], bad=bad,
                                         rays=int(p[9])))
    print("\t".join(["lane", "threat", "stance", "places asked from", "places with a corner offered", "its anchor x", "its anchor y", "its place out x", "y", "angle deg",
                     "body places the threat reaches there: worst", "places out that do not see", "refused, and why", "rays a call"]))
    for (lane, threat, stance), calls in lanes.items():
        ok = [f for c in calls for f in c["found"] if f["why"] == "ok" and len(f["tail"]) >= 9]
        refused = defaultdict(int)
        for c in calls:
            if not any(f["why"] == "ok" for f in c["found"]):
                refused[", ".join(sorted({f["why"] for f in c["found"]})) or "nothing found"] += 1
        num = lambda i: [float(f["tail"][i]) for f in ok if f["tail"][i] != "-"]
        print("\t".join([lane, threat, stance, str(len(calls)), str(sum(1 for c in calls if any(f["why"] == "ok" for f in c["found"]))),
                         span([abs(v) for v in num(0)]), span(num(1)), span([abs(v) for v in num(2)]), span(num(3)), span(num(5), 0),
                         str(int(max([float(f["tail"][7]) for f in ok], default=0))), str(sum(1 for f in ok if f["tail"][8] != "true")),
                         "; ".join(f"{k}: {v}" for k, v in refused.items()), med(num(6), 0)]))
    print()
    print("\t".join(["thing", "threat bearings", "places asked from", "places with a corner", "corners", "corner", "end", "edge", "angles within 70 to 110",
                     "anchors the threat reaches", "places out that do not see", "rays a call"]))
    for cls, bs in things.items():
        angles = [a for b in bs for a in b["angles"]]
        print("\t".join([cls, str(len(bs)), str(sum(b["places"] for b in bs)), str(sum(b["with_"] for b in bs)), str(sum(b["corners"] for b in bs)),
                         str(sum(b["kinds"][0] for b in bs)), str(sum(b["kinds"][1] for b in bs)), str(sum(b["kinds"][2] for b in bs)),
                         f"{sum(1 for a in angles if 70 <= a <= 110)}/{len(angles)}", str(sum(b["bad"][0] for b in bs)), str(sum(b["bad"][1] for b in bs)),
                         med([b["rays"] for b in bs], 0)]))


def clocks(args):
    for meta, rows in missions(args.dirs):
        print(meta["file"], clock(meta, rows))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="what", required=True)
    for name, fn in (("survey", survey), ("fire", fire), ("stop", stop), ("clock", clocks), ("step", step), ("lean", lean), ("resight", resight), ("arms", arms), ("seat", seat), ("bodies", bodies), ("leanwall", leanwall), ("guards", guards), ("detect", detect)):
        p = sub.add_parser(name)
        p.add_argument("dirs", nargs="+")
        p.add_argument("--tsv")
        if name == "stop":
            p.add_argument("--by", choices=["stance", "stride"], default="stance")
        if name == "arms":
            p.add_argument("--by", default="arm,enemy,know")
        if name == "resight":
            p.add_argument("--by", default="method,aid,hide,enemy")
        if name == "step":
            p.add_argument("--by", choices=["dist", "bearing", "stance"], default="dist")
            p.add_argument("--min-dist", type=float, default=0)
            p.add_argument("--max-dist", type=float, default=99)
        p.set_defaults(fn=fn)
    args = parser.parse_args()
    args.fn(args)
    return 0


if __name__ == "__main__":
    sys.exit(main())
