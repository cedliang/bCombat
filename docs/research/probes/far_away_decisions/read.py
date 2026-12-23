"""Read the logs of run.py.

    python3 -I read.py diff ARM REFERENCE SCENE DIR [DIR ...] [--lanes 0,2] [--all]
    python3 -I read.py verdict ON OFF DIR [DIR ...]
    python3 -I read.py states SCENE ARM[,ARM...] DIR [...] [--lanes 0,2] [--from 0] [--to 47]
    python3 -I read.py standing SCENE ARM[,ARM...] DIR [...] [--lanes 0,2] [--from 0] [--to 24]
    python3 -I read.py stance SCENE ARM[,ARM...] DIR [...] [--lanes 0,2] [--from 24] [--to 47]
    python3 -I read.py events SCENE ARM[,ARM...] DIR [...] [--lanes 0,2] [--from 0] [--to 47]

diff: ARM minus REFERENCE, paired by block. Copies of an arm (ARM#2) are averaged, the lanes asked for are averaged within a
mission. `copies` is the second copy of the reference minus the first, in its own standard errors: what one build gives
against itself. ** marks 3 standard errors.
verdict: the report's criteria on ground, for the feature that ON has and OFF has not. Ground is the gain before the turn and east
after it on bare and on walled lanes, and wAdvance in the two advance scenes. `worst` is the loss two standard errors leave open,
as a share of the level without the feature. The control is the arm of the two that ran twice, or `on`.
states: where the seconds and the metres north of a soldier go, by what he was doing.
standing: share of a soldier's time, by the definitions of larger_fights_baseline/who_stands.py.
stance: the seconds a soldier moves standing, crouched and prone, the metres north and the speed.
events: decision log entries and tasks a soldier, by kind.
The measures up to `eastPlan` (stride) and `eAlive` (advance) are the benchmark's own. The others come from the half-second trace:
still = below 0.3 m/s, stop = still for 4 s or more without a break. Contact is 0 to 24 s in the stride scenes.
"""
import argparse
from collections import Counter, defaultdict
import json
import math
from pathlib import Path
import re
import statistics as st

ROW = re.compile(r"\[BCOMBAT_BENCH\] (.*?)\"?$")
SAMPLE = re.compile(r"\[FAD\] s (\d+) ([\d.]+) (\S+)")
EVENT = re.compile(r"\[FAD\] ([otr]) (\d+) ([\d.]+) (\d+) (.*?)\"?$")
START = re.compile(r"\[FAD\] start ([\d.]+)")
STATES = ["walk to cover", "hold", "fire task", "other task", "fallback stop", "attack order", "route: stands", "route: prone, moving",
          "route: upright, moving", "no order or STOP"]


def state(s):
    _, _, speed, task, command, flags, stance, _, _ = s
    if task == 1:
        return "walk to cover"
    if task == 2:
        return "hold"
    if task == 3:
        return "fire task"
    if task:
        return "other task"
    if flags & 2:
        return "fallback stop"
    if command == 3:
        return "attack order"
    if command == 1:
        return "route: stands" if speed < 3 else "route: prone, moving" if stance == 2 else "route: upright, moving"
    return "no order or STOP"


def load(path):
    lines = path.read_text(errors="replace").splitlines()
    m = json.loads(lines[0])
    m["rows"], m["trace"], m["events"], start = [], defaultdict(list), [], None
    for line in lines[1:]:
        if "[FAD]" in line:
            if hit := SAMPLE.search(line):
                m["trace"][int(hit[1])].append((float(hit[2]), [None if x == "x" else tuple(map(int, x.split(","))) for x in hit[3].rstrip('"').split(";")]))
            elif hit := EVENT.search(line):
                m["events"].append((hit[1], int(hit[2]), float(hit[3]), int(hit[4]), hit[5].split()))
            elif hit := START.search(line):
                start = float(hit[1])
        elif hit := ROW.search(line):
            m["rows"].append(dict(p.split("=", 1) for p in hit[1].split()))
    if start is None:
        raise SystemExit(f"{path}: the benchmark's clock was not logged")
    m["trace"] = {lane: [(t - start, team) for t, team in samples if t >= start] for lane, samples in m["trace"].items()}
    m["events"] = [(k, lane, t - start, who, items) for k, lane, t, who, items in m["events"]]
    return m


def spans(m, lane, lo, hi):
    """(seconds, metres north, state, still, in a stop of 4 s or more, sample) for each soldier's half second"""
    samples = m["trace"][lane]
    for who in range(len(samples[0][1])):
        mine = [(t, team[who]) for t, team in samples if team[who]]
        run, stops = [], set()
        for i, (t, s) in enumerate(mine + [(1e9, None)]):
            if s and s[2] < 3:
                run.append(i)
            else:
                if run and mine[run[-1]][0] - mine[run[0]][0] >= 4:
                    stops.update(run)
                run = []
        for i, ((t, s), (u, v)) in enumerate(zip(mine, mine[1:])):
            if lo <= t < hi:
                yield u - t, (v[1] - s[1]) / 10, state(s), s[2] < 3, i in stops, s


def measures(m, lanes):
    out = defaultdict(list)
    for row in m["rows"]:
        if lanes and int(row["trial"]) not in lanes:
            continue
        for k, v in row.items():
            if k not in ("bench", "scenario", "trial"):
                try:
                    out[k].append(float(v))
                except ValueError:
                    pass
    windows = {"contact": (0, 24), "after": (24, 47)} if m["scene"] in ("stride", "contact") else {"fight": (0, 75)}
    for lane in m["trace"]:
        if lanes and lane not in lanes:
            continue
        for name, (lo, hi) in windows.items():
            total, still, stop, north, held, walks = 0, 0, 0, 0, 0, 0
            for dt, dy, what, is_still, in_stop, _ in spans(m, lane, lo, hi):
                total += dt
                north += dy
                still += dt * is_still
                stop += dt * in_stop
                held += dt * (what == "hold")
                walks += dt * (what == "walk to cover")
            out[f"{name}: north, m"].append(north / 6)
            out[f"{name}: still, share"].append(still / total)
            out[f"{name}: stops of 4 s, share"].append(stop / total)
            out[f"{name}: hold, share"].append(held / total)
            out[f"{name}: walk to cover, share"].append(walks / total)
    return {k: st.mean(v) for k, v in out.items()}


def missions(dirs, scene):
    for d in dirs:
        for path in sorted(Path(d).glob("*.rpt")):
            m = json.loads(path.open().readline())
            if m["scene"] == scene:
                if not m["ok"]:
                    print(f"left out: {m['run']} {m['tag']}")
                    continue
                yield load(path)


def mean_se(v):
    return st.mean(v), (st.stdev(v) / math.sqrt(len(v)) if len(v) > 1 else float("nan"))


def cmd_diff(args):
    data = defaultdict(lambda: defaultdict(dict))
    for m in missions(args.dirs, args.scene):
        for k, v in measures(m, args.lanes).items():
            data[k][m["arm"]][m["run"], m["block"]] = v

    def pooled(arms, arm):
        out = defaultdict(list)
        for label, by in arms.items():
            if label.partition("#")[0] == arm:
                for key, v in by.items():
                    out[key].append(v)
        return {k: st.mean(v) for k, v in out.items()}
    print(f"{args.scene}, lanes {args.lanes or 'all'}: {args.arm} minus {args.reference}")
    print(f"{'measure':34}{args.reference:>12}{args.arm:>12}{'diff':>9}{'SE':>7}{'t':>6}   higher     copies: diff, t")
    for k, arms in data.items():
        a, b = pooled(arms, args.arm), pooled(arms, args.reference)
        common = sorted(a.keys() & b.keys())
        if len(common) < 2:
            continue
        d, se = mean_se([a[x] - b[x] for x in common])
        t = d / se if se else 0.0
        one, two = arms.get(args.reference, {}), arms.get(args.reference + "#2", {})
        both = [two[x] - one[x] for x in one.keys() & two.keys()]
        control = ""
        if len(both) > 1:
            c, cse = mean_se(both)
            control = f"{c:+8.2f}{c / cse if cse else 0:+6.1f}"
        print(f"{k:34}{st.mean(b[x] for x in common):12.2f}{st.mean(a[x] for x in common):12.2f}{d:+9.2f}{se:7.2f}{t:+6.1f}"
              f"{sum(a[x] > b[x] for x in common):5} of {len(common)}   {control}{'  **' if abs(t) >= 3 else ''}")


GROUND = [("contact", [0, 1], "meanNorth"), ("contact", [0, 1], "meanEast"), ("contact", [2, 3], "meanNorth"), ("contact", [2, 3], "meanEast"),
          ("advance", [], "wAdvance"), ("advance_damage", [], "wAdvance")]


def cmd_verdict(args):
    loaded = {scene: list(missions(args.dirs, scene)) for scene in dict.fromkeys(g[0] for g in GROUND)}
    print(f"{args.on} minus {args.off}")
    print(f"{'ground, m':32}{'off':>8}{'on':>8}{'diff':>8}{'SE':>6}{'t':>6}{'halves':>15}{'copies':>9}{'worst':>8}  n   reading")
    for scene, lanes, name in GROUND:
        by = defaultdict(dict)
        for m in loaded[scene]:
            by[m["arm"]][m["run"], m["block"]] = measures(m, lanes)[name]

        def pooled(arm):
            both = [v for label, v in by.items() if label.partition("#")[0] == arm]
            return {k: st.mean(v[k] for v in both if k in v) for k in set().union(*both)}
        on, off = pooled(args.on), pooled(args.off)
        blocks = sorted(on.keys() & off.keys())
        if len(blocks) < 4:
            continue
        diff = [on[k] - off[k] for k in blocks]
        d, se = mean_se(diff)
        halves = [st.mean(diff[i::2]) for i in (0, 1)]
        twice = next((a for a in (args.on, args.off, "on") if a + "#2" in by), None)
        copies = st.mean(by[twice + "#2"][k] - by[twice][k] for k in by[twice].keys() & by[twice + "#2"].keys()) if twice else float("nan")
        level = st.mean(off[k] for k in blocks)
        worst = (d - 2 * se) / abs(level)
        sure = halves[0] * halves[1] > 0 and not abs(d) <= abs(copies)
        reading = "LOSS" if d <= -3 * se and sure else "gain" if d >= 3 * se and sure else "no loss of a fifth" if worst > -0.2 else "open"
        print(f"{scene + ' ' + {0: 'bare', 2: 'walls'}.get((lanes or [9])[0], '') + ' ' + name:32}{level:8.1f}{st.mean(on[k] for k in blocks):8.1f}{d:+8.2f}{se:6.2f}"
              f"{d / se:+6.1f}{halves[0]:+8.1f}{halves[1]:+7.1f}{copies:+9.2f}{worst:+8.0%}{len(blocks):4}   {reading}")
    for arm in (args.on, args.off):
        plans = [r["eastPlan"] for m in loaded["contact"] if m["arm"].partition("#")[0] == arm for r in m["rows"]]
        print(f"edits kept, {arm}: {sum(float(p) == 1 for p in plans)} of {len(plans)}")


def cmd_states(args):
    arms = args.arms.split(",")
    seconds, metres, soldiers = defaultdict(Counter), defaultdict(Counter), Counter()
    for m in missions(args.dirs, args.scene):
        arm = m["arm"].partition("#")[0]
        for lane in m["trace"]:
            if arm in arms and (not args.lanes or lane in args.lanes):
                soldiers[arm] += len(m["trace"][lane][0][1])
                for dt, dy, what, *_ in spans(m, lane, args.lo, args.hi):
                    seconds[arm][what] += dt
                    metres[arm][what] += dy
    print(f"{args.scene}, lanes {args.lanes or 'all'}, {args.lo:g} to {args.hi:g} s. Seconds and metres north a soldier")
    print(f"{'':26}" + "".join(f"{a + f' ({soldiers[a]})':>24}" for a in arms))
    for what in STATES:
        print(f"{what:26}" + "".join(f"{seconds[a][what] / max(soldiers[a], 1):12.1f} s {metres[a][what] / max(soldiers[a], 1):+8.1f} m" for a in arms))
    print(f"{'all':26}" + "".join(f"{sum(seconds[a].values()) / max(soldiers[a], 1):12.1f} s {sum(metres[a].values()) / max(soldiers[a], 1):+8.1f} m" for a in arms))


def cmd_standing(args):
    arms = args.arms.split(",")
    names = ["hold", "fire pause", "free MOVE", "other"]
    part, total = defaultdict(Counter), Counter()
    for m in missions(args.dirs, args.scene):
        arm = m["arm"].partition("#")[0]
        for lane in m["trace"]:
            if arm in arms and (not args.lanes or lane in args.lanes):
                for dt, _, _, still, stop, s in spans(m, lane, args.lo, args.hi):
                    total[arm] += dt
                    what = "hold" if s[3] == 2 else "fire pause" if s[3] == 3 else "free MOVE" if s[3] == 0 and s[4] == 1 else "other"
                    part[arm]["still", what] += dt * still
                    part[arm]["stop", what] += dt * stop
    print(f"{args.scene}, lanes {args.lanes or 'all'}, {args.lo:g} to {args.hi:g} s. Share of a soldier's time")
    print(f"{'':34}" + "".join(f"{a:>16}" for a in arms))
    for kind, title in (("still", "below 0.3 m/s"), ("stop", "the same for 4 s or more")):
        print(f"{title:34}" + "".join(f"{sum(part[a][kind, w] for w in names) / max(total[a], 1e-9):16.2f}" for a in arms))
        for what in names:
            print(f"{'  ' + what:34}" + "".join(f"{part[a][kind, what] / max(total[a], 1e-9):16.2f}" for a in arms))


def cmd_stance(args):
    arms = args.arms.split(",")
    seconds, metres, soldiers = defaultdict(Counter), defaultdict(Counter), Counter()
    for m in missions(args.dirs, args.scene):
        arm = m["arm"].partition("#")[0]
        for lane in m["trace"]:
            if arm in arms and (not args.lanes or lane in args.lanes):
                soldiers[arm] += len(m["trace"][lane][0][1])
                for dt, dy, _, still, _, s in spans(m, lane, args.lo, args.hi):
                    what = "still" if still else {0: "moving, standing", 1: "moving, crouched", 2: "moving, prone"}.get(s[6], "moving, other")
                    seconds[arm][what] += dt
                    metres[arm][what] += dy
    print(f"{args.scene}, lanes {args.lanes or 'all'}, {args.lo:g} to {args.hi:g} s. Seconds, metres north and m/s a soldier")
    print(f"{'':20}" + "".join(f"{a:>26}" for a in arms))
    for what in ("still", "moving, standing", "moving, crouched", "moving, prone", "moving, other"):
        print(f"{what:20}" + "".join(f"{seconds[a][what] / max(soldiers[a], 1):10.1f} s{metres[a][what] / max(soldiers[a], 1):+7.1f} m"
                                     f"{metres[a][what] / max(seconds[a][what], 1e-9):5.1f}" for a in arms))


def cmd_events(args):
    arms = args.arms.split(",")
    count, soldiers = defaultdict(Counter), Counter()
    for m in missions(args.dirs, args.scene):
        arm = m["arm"].partition("#")[0]
        if arm not in arms:
            continue
        soldiers[arm] += sum(6 for lane in m["trace"] if not args.lanes or lane in args.lanes)
        for kind, lane, t, _, items in m["events"]:
            if (not args.lanes or lane in args.lanes) and args.lo <= t < args.hi:
                if kind == "o":  # activity, phase, trigger, command, reason. Distances and times make every reason its own.
                    items = [re.sub(r"_?-?\d+(\.\d+)?(_[ms](?=_|$))?", "", x) for x in items[:3] + items[4:]]
                count[arm][" ".join([kind, *items])] += 1
    print(f"{args.scene}, lanes {args.lanes or 'all'}, {args.lo:g} to {args.hi:g} s. Entries a soldier")
    print(f"{'':74}" + "".join(f"{a:>12}" for a in arms))
    for key, _ in sum((count[a] for a in arms), Counter()).most_common(45):
        print(f"{key[:72]:74}" + "".join(f"{count[a][key] / max(soldiers[a], 1):12.2f}" for a in arms))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="cmd", required=True)
    d = sub.add_parser("diff")
    d.add_argument("arm")
    d.add_argument("reference")
    d.add_argument("scene")
    v = sub.add_parser("verdict")
    v.add_argument("on")
    v.add_argument("off")
    for name in ("states", "standing", "stance", "events"):
        s = sub.add_parser(name)
        s.add_argument("scene")
        s.add_argument("arms")
        s.add_argument("--from", dest="lo", type=float, default=0)
        s.add_argument("--to", dest="hi", type=float, default=47)
    for s in sub.choices.values():
        s.add_argument("dirs", nargs="+")
        s.add_argument("--lanes", type=lambda v: [int(x) for x in v.split(",")], default=[])
    args = parser.parse_args()
    {"diff": cmd_diff, "verdict": cmd_verdict, "states": cmd_states, "standing": cmd_standing, "stance": cmd_stance, "events": cmd_events}[args.cmd](args)


if __name__ == "__main__":
    main()
