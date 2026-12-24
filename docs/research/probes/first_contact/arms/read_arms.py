"""Read the logs of run.py: rounds per soldier by arm, where the time goes, and the rate of fire in each state.

    python3 -I read_arms.py DIR [DIR ...] [--ref N] [--base B] [--window 10] [--dump FILE]

The unit is the squad (one field, one wave). Arms are compared inside each mission, and the standard error is that
of the per-mission differences, so ground and machine load cancel. All times count from the ambushers' first round.
Launches other than "mixed" hold one arm; they are listed as native:N and off:X with the standard error over missions.
"""
import argparse
from collections import defaultdict
import json
from pathlib import Path
from statistics import mean, stdev

FIELDS = ("idx t stance upos speed sees know err age aim target attack cmd ac sd sup forced feat beh ammo reload anim "
          "task level base flags dstate px py dir seen via hop plan lead").split()
NUM = {"idx", "t", "speed", "sees", "know", "err", "age", "aim", "target", "attack", "ac", "sd", "sup", "forced", "ammo",
       "reload", "level", "base", "flags", "px", "py", "dir", "seen", "hop", "lead"}


def read(path):
    """One dict per squad."""
    lines = Path(path).read_text(errors="replace").splitlines()
    meta = json.loads(lines[0])
    squads, perf = {}, {}
    for line in lines[1:]:
        if "[FCA] " not in line:
            continue
        kind, _, rest = line.split("[FCA] ", 1)[1].partition(" ")
        rest = rest.rstrip('"')
        if kind == "PERF":
            f = dict(p.split("=") for p in rest.split())
            perf[int(f["wave"])] = (float(f["fps"]), float(f["simPerWall"]))
        elif kind == "LANE":
            m, w, l, arm, *_ = rest.split()
            squads[w, l] = dict(meta=meta, mission=int(m), wave=int(w), lane=int(l), arm=arm, rows=[], ev=defaultdict(list),
                                asup=[], notes=defaultdict(list), n=rest.partition(" n=")[2])
        elif kind == "S":
            m, w, l, row = rest.split(" ", 3)
            v = dict(zip(FIELDS, row.split(",")))
            for k in NUM & v.keys():
                v[k] = float(v[k])
            v["idx"] = int(v["idx"])
            squads[w, l]["rows"].append(v)
        elif kind == "Q":
            m, w, l, _, row = rest.split(" ", 4)
            for e in row.split(","):
                each = [float(x) for x in e.split("/")]
                foes = 6 if len(each) > 4 else 3
                alive, t = [x for x in each[:foes] if x >= 0], each[foes:]
                # The first runs logged no time here: their samples are about 0.3 s apart.
                squads[w, l]["asup"].append((t[0] if t else 0.3 * len(squads[w, l]["asup"]), mean(alive or [0])))
        elif kind == "O":
            m, w, l, idx, start, row = rest.split(" ", 5)
            for note in row.split(";"):
                at, _, text = note.partition("~")
                if at:
                    squads[w, l]["notes"][int(idx)].append((float(at) - float(start), text))
        elif kind == "E":
            m, w, l, idx, what, row = rest.split(" ", 5)
            squads[w, l]["ev"][what, int(idx)] += [float(x) for x in row.split(",")]
    for s in squads.values():
        s["perf"] = perf[s["wave"]]
    return list(squads.values())


def foes_of(s):
    """Numbers of the ambushers: three, or six in the scene with as many as the squad."""
    return range(10, 16 if s["meta"]["scene"].startswith("six") else 13)


def state(r):
    """What keeps a living soldier from firing at this moment, first reason that applies. The rest can fire."""
    if r["task"] == "move_to_cover" or r["speed"] >= 0.5:
        return "moving"
    if r["know"] < 1.5:
        return "still, does not know"
    if r["sees"] == 0:
        return "still, cannot see"
    if r["know"] < 3.9:
        return "still, sees, knows part"
    if r["feat"][0] == "0":
        return "still, knows, held by line of fire"
    return "still, knows and sees"


def measure(s, window):
    first = min((min(v) for (k, i), v in s["ev"].items() if k == "shot" and i >= 10 and v), default=None)
    if first is None:
        return None
    lo, hi = first, first + window
    out = defaultdict(float)
    rows = defaultdict(list)
    for r in s["rows"]:
        rows[r["idx"]].append(r)
    out["first ambush"] = first
    for i in range(6):
        shots = [t for t in s["ev"]["shot", i] if t >= lo]
        out["rounds"] += sum(t < hi for t in shots) / 6
        out["fired"] += any(t < hi for t in shots) / 6
        out["first round"] += (min(shots) - lo if shots and min(shots) < hi else window) / 6
        out["deaths"] += any(lo <= t < hi for t in s["ev"]["death", i]) / 6
        out["hits taken"] += sum(lo <= t < hi for t in s["ev"]["taken", i]) / 6
        out["passes"] += sum(lo <= t < hi for t in s["ev"]["pass", i]) / 6
        rs = rows[i]
        for a, b in zip(rs, rs[1:] + [None]):
            end = b["t"] if b else a["t"] + 0.25
            x, y = max(a["t"], lo), min(end, hi)
            if y <= x:
                continue
            dt, st = y - x, state(a)
            k = sum(x <= t < y for t in shots)
            out["living s"] += dt / 6
            out["s|" + st] += dt / 6
            out["r|" + st] += k / 6
            if a["speed"] < 0.5 and a["know"] >= 3.9 and a["sees"]:
                out["s|ready"] += dt / 6
                out["r|ready"] += k / 6
                out["s|ready " + a["stance"]] += dt / 6
                out["r|ready " + a["stance"]] += k / 6
                out["ac|ready"] += dt * a["ac"] / 6
                tk = "task" if a["task"] else "no task"
                out["s|ready " + tk] += dt / 6
                out["r|ready " + tk] += k / 6
            if not a["sees"]:
                out["r|unseen"] += k / 6
                out["s|unseen"] += dt / 6
            for st2 in "SCP":
                out["s|" + st2] += dt / 6 * (a["stance"] == st2)
            out["level"] += dt * a["level"] / 6
            out["s|stopped"] += dt / 6 * (a["forced"] == 0)
    foes = foes_of(s)
    for i in foes:
        out["enemy hits"] += sum(lo <= t < hi for t in s["ev"]["taken", i])
        out["enemy passes"] += sum(lo <= t < hi for t in s["ev"]["pass", i])
        out["enemy rounds"] += sum(lo <= t < hi for t in s["ev"]["shot", i])
        out["kills"] += any(lo <= t < hi for t in s["ev"]["death", i])
    out["cleared"] = float(out["kills"] == len(foes))
    out["enemy suppression"] = mean([v for t, v in s["asup"] if lo <= t < hi] or [0])
    return out


def se(xs):
    return stdev(xs) / len(xs) ** 0.5 if len(xs) > 1 else float("nan")


def table(by, arms, keys, ref, ratio=()):
    """by[mission][arm] -> list of measures. Mean per arm (squads pooled) and the paired difference from ref."""
    width = max(len(k) for k in keys) + 2
    for arm in arms:
        squads = [m for ms in by.values() for m in ms.get(arm, [])]
        cells = []
        for key in keys:
            if key.startswith("rate "):
                name = key[5:]
                num = lambda ms: sum(m["r|" + name] for m in ms) / max(1e-9, sum(m["s|" + name] for m in ms))
            else:
                num = lambda ms, k=key: mean(m[k] for m in ms)
            value = num(squads)
            diffs = [num(ms[arm]) - num(ms[ref]) for ms in by.values() if ms.get(arm) and ms.get(ref)]
            text = f"{value:6.2f}"
            if arm != ref and len(diffs) > 1:
                text += f" ({mean(diffs):+.2f}±{se(diffs):.2f})"
            cells.append(f"{text:>{max(width, 21)}}")
        print(f"{arm:12s}{len(squads):5d}" + "".join(cells))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("dirs", nargs="+", type=Path)
    parser.add_argument("--ref", default="N")
    parser.add_argument("--base", default="B")
    parser.add_argument("--window", type=float, default=10)
    parser.add_argument("--minfps", type=float, default=0)
    args = parser.parse_args()
    by, single, perf, order, skipped = defaultdict(lambda: defaultdict(list)), defaultdict(lambda: defaultdict(list)), [], [], 0
    for d in args.dirs:
        for path in sorted(d.glob("*.rpt")):
            for s in read(path):
                if not s["meta"].get("ok", True) or s["perf"][0] < args.minfps:
                    skipped += 1
                    continue
                m = measure(s, args.window)
                if m is None:
                    skipped += 1
                    continue
                perf.append(s["perf"])
                key = (str(d), s["mission"])
                if s["meta"]["launch"] == "mixed":
                    by[key][s["arm"]].append(m)
                    if s["arm"] not in order:
                        order.append(s["arm"])
                else:
                    single[s["meta"]["launch"] + ":" + s["arm"]][key].append(m)
    print(f"{len(by)} mixed missions, {sum(len(v) for v in single.values())} single-arm missions, {skipped} squads left out; "
          f"fps {min(p[0] for p in perf):.1f}-{max(p[0] for p in perf):.1f}, simulated/real time {min(p[1] for p in perf):.3f}-{max(p[1] for p in perf):.3f}")
    order.sort(key=lambda a: (a != args.ref, a != args.base, a.startswith("B-"), a))
    groups = [
        ["rounds", "fired", "first round", "deaths", "hits taken", "passes", "living s"],
        ["s|moving", "s|still, does not know", "s|still, sees, knows part", "s|still, cannot see", "s|still, knows and sees"],
        ["r|moving", "r|still, does not know", "r|still, sees, knows part", "r|still, cannot see", "r|still, knows and sees"],
        ["rate ready", "rate ready no task", "rate ready task", "rate ready S", "rate ready C", "rate ready P", "s|ready", "s|ready P"],
        ["s|S", "s|C", "s|P", "s|stopped", "level", "ac|ready", "s|still, knows, held by line of fire"],
        ["enemy hits", "enemy passes", "enemy suppression", "enemy rounds", "r|unseen", "s|unseen"],
        ["kills", "cleared", "deaths", "hits taken", "enemy hits", "enemy rounds", "rounds"],
    ]
    for keys in groups:
        print(f"\n{'arm':12s}{'n':>5s}" + "".join(f"{k:>{max(21, max(len(x) for x in keys) + 2)}}" for k in keys))
        table(by, order, keys, args.ref)
        for name, missions in single.items():
            cells = []
            for key in keys:
                if key.startswith("rate "):
                    f = lambda ms, n=key[5:]: sum(m["r|" + n] for m in ms) / max(1e-9, sum(m["s|" + n] for m in ms))
                else:
                    f = lambda ms, k=key: mean(m[k] for m in ms)
                xs = [f(ms) for ms in missions.values()]
                cells.append(f"{f'{mean(xs):.2f} [±{se(xs):.2f}]':>{max(21, max(len(x) for x in keys) + 2)}}")
            print(f"{name:12s}{sum(len(ms) for ms in missions.values()):5d}" + "".join(cells))
    if args.base in order and args.ref in order:
        print(f"\nShare of the rounds {args.base} is short of {args.ref} that each arm gives back (per mission, ± standard error)")
        gap = [mean(m["rounds"] for m in ms[args.ref]) - mean(m["rounds"] for m in ms[args.base]) for ms in by.values() if ms.get(args.ref) and ms.get(args.base)]
        print(f"  gap {mean(gap):.2f}±{se(gap):.2f} rounds per soldier")
        for arm in order:
            if arm in (args.ref, args.base):
                continue
            d = [mean(m["rounds"] for m in ms[arm]) - mean(m["rounds"] for m in ms[args.base]) for ms in by.values() if ms.get(arm) and ms.get(args.base)]
            if len(d) > 1:
                print(f"  {arm:12s} {mean(d):+.2f}±{se(d):.2f} rounds = {mean(d) / mean(gap):+.0%}±{se(d) / abs(mean(gap)):.0%}")


if __name__ == "__main__":
    main()
