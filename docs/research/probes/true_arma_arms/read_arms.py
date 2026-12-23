"""Read the logs of run.py.

    python3 -I read_arms.py holds RUN_DIR [RUN_DIR ...]     how often and how long each side is held at forced speed 0
    python3 -I read_arms.py arms  RUN_DIR [RUN_DIR ...]     each measure by scene and arm, ± one standard error over missions
    python3 -I read_arms.py pooled RUN_DIR [RUN_DIR ...]    the same with the two copies of an arm averaged in each block
    python3 -I read_arms.py diff  ARM_A ARM_B RUN_DIR [...] B minus A by scene, paired by block, repeats of an arm pooled
    python3 -I read_arms.py cross ARM_A ARM_B RUN_DIR [...] the same for A in a hand-back scene and B in its `_vanilla` twin,
                                                            with the ratio A / B, its 95% interval over blocks, and A minus three quarters of B

`diff` takes ARM#2 to compare an arm with its own second copy, ARM+seq for a mission of several scenes, and `ARM/side` to read another side of the scene.
The unit is the mission. A hit is one round that struck an enemy (the engine reports one event for each part struck).
A mission that failed or ran below 90% of its frame cap is named and left out.
"""
from collections import defaultdict
import json
import math
from pathlib import Path
import random
import re
import statistics as st
import sys

UNIT = re.compile(r"\[TAA\] unit (\S+) (\d+) ([we]) (\d+) born=(\S+) died=(\S+) end=(\S+) signals=(\d+)")
LIST = re.compile(r"\[TAA\] (shots|hits|holds|path) (\S+) (\d+) ([we]) (\d+) (\S+)")
ROW = re.compile(r"\[BCOMBAT_BENCH\] (.+?)\"?\s*$")
FPS = re.compile(r"PERF (\S+) .*? fps=(\S+) .*?ratiomin=(\S+)")
# The side whose soldiers are Arma's in the plain arm of each scene.
PLAIN = {"after_contact_vanilla": "w", "lull_ambush_vanilla": "w", "vanilla_200m": "e", "vanilla_180m_damage": "e"}


def load(path):
    lines = path.read_text(errors="replace").splitlines()
    meta = json.loads(lines[0])
    units, rows, fps = {}, [], []
    for line in lines[1:]:
        if m := UNIT.search(line):
            scene, trial, side, uid, *nums = m.groups()
            born, died, end, signals = map(float, nums)
            units[scene, uid] = dict(scene=scene, trial=int(trial), side=side, born=born, died=died if died >= 0 else None, end=end,
                                     signals=int(signals), shots=[], hits=[], holds=[], path=[])
        elif m := LIST.search(line):
            kind, scene, _, _, uid, text = m.groups()
            units[scene, uid][kind] += text.split(",")
        elif m := ROW.search(line):
            rows.append(dict(p.split("=", 1) for p in m[1].split()))
        elif m := FPS.search(line):
            fps.append((float(m[2]), float(m[3])))
    for u in units.values():
        u["shots"] = [float(x) for x in u["shots"]]
        u["hits"] = sorted({float(x) for x in u["hits"]})
        u["holds"] = [(k, float(a), float(b), float(v)) for k, a, b, v in (x.split("/") for x in u["holds"])]
        u["path"] = [tuple(map(int, x.split(":"))) for x in u["path"]]
    meta.update(units=list(units.values()), rows=rows, rate=min((f for f, _ in fps), default=0), ratio=min((r for _, r in fps), default=0))
    return meta


def missions(dirs):
    for d in dirs:
        for path in sorted(Path(d).glob("*.rpt")):
            m = load(path)
            if not m["ok"] or m["rate"] < 0.9 * m["fps"]:
                print(f"left out: {m['run']} {m['tag']} ok={m['ok']} fps={m['rate']}")
                continue
            m["key"] = (m["run"], m["block"])
            if len(m["scenes"]) > 1:
                m["arm"] += "+seq"  # a scene that followed another one in its mission is an arm of its own
            yield m


def start_of(units, scene, trial):
    """The moment a trial's fight starts: the ambushers' first round after they appear, or the first round of either side."""
    mine = [u for u in units if u["scene"] == scene and u["trial"] == trial]
    if scene.startswith("lull_ambush"):
        late = max(u["born"] for u in mine)
        firsts = [t for u in mine if u["born"] == late for t in u["shots"]]
    else:
        firsts = [t for u in mine for t in u["shots"]]
    return (min(firsts) if firsts else None), mine


def measures(m):
    """{(scene, side, measure): [one value per trial]}"""
    out = defaultdict(list)
    for scene in {u["scene"] for u in m["units"]}:
        for trial in sorted({u["trial"] for u in m["units"] if u["scene"] == scene}):
            t0, mine = start_of(m["units"], scene, trial)
            for side in "we":
                team = [u for u in mine if u["side"] == side]
                if scene.startswith(("lull_ambush", "after_contact")) and side == "e":
                    continue
                n = len(team)
                put = lambda name, value: out[scene, side, name].append(value)
                put("held_s", sum(b - a for u in team for k, a, b, _ in u["holds"] if k == "f") / n)
                put("signals", sum(u["signals"] for u in team) / n)
                if t0 is None:
                    continue
                for w in (5, 10, 20, 45):
                    put(f"shots{w}", sum(t0 <= t < t0 + w for u in team for t in u["shots"]) / n)
                    put(f"hits{w}", sum(t0 <= t < t0 + w for u in team for t in u["hits"]) / n)
                put("dead20", sum(u["died"] is not None and u["died"] < t0 + 20 for u in team) / n)
                put("dead", sum(u["died"] is not None for u in team) / n)
                gone = []
                for u in team:
                    spots = [(x, y) for t, x, y in u["path"] if t0 <= u["born"] + t <= t0 + 20]
                    gone.append(sum(math.dist(a, b) for a, b in zip(spots, spots[1:])))
                put("walked20", st.mean(gone))
                first = [min(ts) - t0 for u in team if (ts := [t for t in u["shots"] if t >= t0])]
                put("fired", len(first) / n)
                if first:
                    put("squad_first", min(first))
    for r in m["rows"]:
        for k, v in r.items():
            if k in ("bench", "scenario", "trial"):
                continue
            try:
                value = float(v)
            except ValueError:
                continue
            side = PLAIN.get(r["scenario"], "w")
            if r["scenario"] in ("vanilla_200m", "vanilla_180m_damage"):
                side, k = k[0], k[1:]
            out[r["scenario"], side, "b." + k].append(value)
    return out


def table(dirs):
    data = defaultdict(dict)
    for m in missions(dirs):
        for (scene, side, name), values in measures(m).items():
            data[scene, side, name].setdefault(m["arm"], {}).setdefault(m["key"], []).extend(values)
    return {k: {a: {b: st.mean(v) for b, v in blocks.items()} for a, blocks in arms.items()} for k, arms in data.items()}


def mean_se(values):
    return st.mean(values), (st.stdev(values) / math.sqrt(len(values)) if len(values) > 1 else float("nan"))


def cmd_holds(dirs):
    cells = defaultdict(lambda: defaultdict(float))
    for m in missions(dirs):
        for u in m["units"]:
            c = cells[u["scene"], m["arm"], u["side"]]
            c["soldiers"] += 1
            c["signals"] += u["signals"]
            spells = [h for h in u["holds"] if h[0] == "f"]
            c["held"] += bool(spells)
            c["spells"] += len(spells)
            c["seconds"] += sum(b - a for _, a, b, _ in spells)
            c["walking"] += sum(v >= 1 for *_, v in spells)
            c["alive_s"] += (u["died"] or u["end"]) - u["born"]
            c["other"] += sum(b - a for k, a, b, _ in u["holds"] if k == "o")
    print(f"{'scene':24}{'arm':14}side soldiers  held  stops  s/stop  s/soldier  %alive  walking when stopped  signals/soldier  other hold s/soldier")
    for (scene, arm, side), c in sorted(cells.items()):
        n = c["soldiers"]
        print(f"{scene:24}{arm:14}{side:>4}{n:9.0f}{c['held']:6.0f}{c['spells']:7.0f}{c['seconds'] / max(c['spells'], 1):8.1f}{c['seconds'] / n:11.1f}"
              f"{100 * c['seconds'] / c['alive_s']:8.1f}{c['walking']:22.0f}{c['signals'] / n:17.2f}{c['other'] / n:22.1f}")


def cmd_arms(dirs, pool=False):
    for (scene, side, name), arms in sorted(table(dirs).items()):
        if pool:
            both = defaultdict(lambda: defaultdict(list))
            for label, blocks in arms.items():
                for k, v in blocks.items():
                    both[label.partition("#")[0]][k].append(v)
            arms = {a: {k: st.mean(v) for k, v in blocks.items()} for a, blocks in both.items()}
        cells = [f"{a} {mean_se(list(b.values()))[0]:.2f}±{mean_se(list(b.values()))[1]:.2f} ({len(b)})" for a, b in sorted(arms.items())]
        print(f"{scene:22}{side} {name:14}" + "  ".join(cells))


def cmd_diff(a, b, dirs):
    a, _, side_a = a.partition("/")
    b, _, side_b = b.partition("/")
    data = table(dirs)
    for scene, side, name in sorted(data):
        if side_a and side != side_a:
            continue
        def pooled(arm, where):
            both = "#" not in arm and (a.partition("#")[0] != b.partition("#")[0] or side_a != side_b)
            out = defaultdict(list)
            for label, blocks in data.get((scene, where, name), {}).items():
                if label == arm or both and label.partition("#")[0] == arm:
                    for k, v in blocks.items():
                        out[k].append(v)
            return {k: st.mean(v) for k, v in out.items()}
        x, y = pooled(a, side), pooled(b, side_b or side)
        common = sorted(x.keys() & y.keys())
        if len(common) < 2:
            continue
        d = [y[k] - x[k] for k in common]
        mean, se = mean_se(d)
        flag = "***" if se and abs(mean) >= 3 * se else "**" if se and abs(mean) >= 2 * se else ""
        print(f"{scene:22}{side} {name:14}{st.mean(x[k] for k in common):9.2f} -> {st.mean(y[k] for k in common):9.2f}"
              f"  {mean:+8.2f} ±{se:.2f}  up {sum(v > 0 for v in d)} of {len(d)} {flag}")


def cmd_cross(a, b, dirs):
    data = table(dirs)
    rng = random.Random(1)
    for scene, side, name in sorted(data):
        def pooled(arm, where):
            out = defaultdict(list)
            for label, blocks in data.get((where, side, name), {}).items():
                if label.partition("#")[0] == arm:
                    for k, v in blocks.items():
                        out[k].append(v)
            return {k: st.mean(v) for k, v in out.items()}
        x, y = pooled(a, scene), pooled(b, scene + "_vanilla")
        common = sorted(x.keys() & y.keys())
        if len(common) < 2 or not sum(y[k] for k in common):
            continue
        mean, se = mean_se([x[k] - y[k] for k in common])
        part, part_se = mean_se([x[k] - 0.75 * y[k] for k in common])
        ratios = []
        for _ in range(4000):
            pick = rng.choices(common, k=len(common))
            if bottom := sum(y[k] for k in pick):
                ratios.append(sum(x[k] for k in pick) / bottom)
        ratios.sort()
        print(f"{scene:15}{name:14}{a} {st.mean(x[k] for k in common):8.2f}  {b} {st.mean(y[k] for k in common):8.2f}  {mean:+8.2f} ±{se:.2f}"
              f"  A higher in {sum(x[k] > y[k] for k in common)} of {len(common)}  ratio {sum(x[k] for k in common) / sum(y[k] for k in common):.2f}"
              f" ({ratios[int(.025 * len(ratios))]:.2f} to {ratios[int(.975 * len(ratios))]:.2f})"
              f"  A - 0.75 B {part:+.2f} ±{part_se:.2f}{'  ***' if se and abs(mean) >= 3 * se else ''}")


if __name__ == "__main__":
    if len(sys.argv) < 3 or sys.argv[1] not in ("holds", "arms", "pooled", "diff", "cross"):
        sys.exit(__doc__)
    if sys.argv[1] in ("diff", "cross"):
        {"diff": cmd_diff, "cross": cmd_cross}[sys.argv[1]](sys.argv[2], sys.argv[3], sys.argv[4:])
    else:
        {"holds": cmd_holds, "arms": cmd_arms, "pooled": lambda dirs: cmd_arms(dirs, True)}[sys.argv[1]](sys.argv[2:])
