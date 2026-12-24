"""Readers for the logs of the step-and-corner study.

    python3 -I docs/research/probes/step_and_corner/read.py survey DIR [DIR ...] [--tsv FILE]
    python3 -I docs/research/probes/step_and_corner/read.py fire DIR [DIR ...] [--tsv FILE]
    python3 -I docs/research/probes/step_and_corner/read.py step DIR [DIR ...] [--by dist|bearing|stance] [--min-dist M] [--max-dist M]
    python3 -I docs/research/probes/step_and_corner/read.py lean DIR [DIR ...]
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


# --- fire during a driven stride ---------------------------------------------------------------------------------------

def fire_trials(dirs):
    for meta, rows in missions(dirs):
        ck = clock(meta, rows)
        nm = names(rows)
        shots = paths(rows, "R")
        trace = paths(rows)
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
                       in_stride=len(stride), hits_in_stride=sum(1 for s in stride if s[2] > 0),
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
            "first round after the order, s", "first round after the stop, s", "rounds in 3.5 s after", "turned by, deg", "moved, m"]
    print("\t".join(head))
    out = open(args.tsv, "w", encoding="utf-8") if args.tsv else None
    if out:
        print("\t".join(head), file=out)
    for (stance, anim, arm), ts in cells.items():
        row = [stance, anim, arm, str(len(ts)), med([t["before"] for t in ts]), str(sum(t["during"] for t in ts)), str(sum(t["in_stride"] for t in ts)),
               f"{sum(1 for t in ts if t['in_stride'])}/{len(ts)}", span([t["next_shot"] for t in ts]), span([t["after_brake"] for t in ts]),
               med([t["after"] for t in ts], 1), span([t["turned"] for t in ts], 1), med([t["dist"] for t in ts])]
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


def clocks(args):
    for meta, rows in missions(args.dirs):
        print(meta["file"], clock(meta, rows))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="what", required=True)
    for name, fn in (("survey", survey), ("fire", fire), ("clock", clocks), ("step", step), ("lean", lean)):
        p = sub.add_parser(name)
        p.add_argument("dirs", nargs="+")
        p.add_argument("--tsv")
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
