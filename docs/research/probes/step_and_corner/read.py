"""Readers for the logs of the step-and-corner study.

    python3 -I docs/research/probes/step_and_corner/read.py survey DIR [DIR ...] [--tsv FILE]
    python3 -I docs/research/probes/step_and_corner/read.py fire DIR [DIR ...] [--tsv FILE]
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


def clocks(args):
    for meta, rows in missions(args.dirs):
        print(meta["file"], clock(meta, rows))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="what", required=True)
    for name, fn in (("survey", survey), ("fire", fire), ("clock", clocks)):
        p = sub.add_parser(name)
        p.add_argument("dirs", nargs="+")
        p.add_argument("--tsv")
        p.set_defaults(fn=fn)
    args = parser.parse_args()
    args.fn(args)
    return 0


if __name__ == "__main__":
    sys.exit(main())
