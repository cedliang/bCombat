"""Run eight fresh queued missions, one at a time. Keep results separate from the author panel."""
from collections import Counter, defaultdict
import csv
import json
import math
from pathlib import Path
from statistics import median
import subprocess
import sys

here = Path(__file__).resolve().parent
out = Path(".hemttout/test/body-d")
out.mkdir(parents=True, exist_ok=True)
if "--read" not in sys.argv:
    for mod in (False, True):
        for hc in (False, True):
            for fps in (60, 30):
                log = out / f"{int(mod)}-{int(hc)}-{fps}.rpt"
                flags = (["--mod"] if mod else []) + (["--hc"] if hc else [])
                subprocess.run([sys.executable, here.parent / "launch.py", here / "probe.sqf",
                                log, "--fps", str(fps), *flags], check=True)


command = "python3 docs/research/probes/body_floor/d/run.py"
heading = "part|action|arm|stance|method|server fps|machine|valid|attempted|median s|min s|max s|build|replay command"
stances = {"perc": "upright", "pknl": "crouch", "ppne": "prone"}
labels = {
    "doMove": "doMove 14m", "moveTo": "moveTo 14m", "stopped": "moveTo 14m under STOP",
    "direct": "direct Mrun 14m", "hop": "hop 5m", "launch": "launch 8m toward 14m",
    "duplicate": "repeat doMove 14m", "still": "no order",
}
actions = ["0.5 m displacement", "2 m displacement", "0.5 m closer", "2 m closer"]
cells = []


def summarize(mod, hc, fps):
    log = out / f"{int(mod)}-{int(hc)}-{fps}.rpt"
    lines = log.read_text().splitlines()
    rows = [json.loads(line.split("BODY_FLOOR ")[1]) for line in lines if "BODY_FLOOR [" in line]
    boot, = [r for r in rows if r[0] == "boot"]
    assert boot[1][2:4] == [222, 154089] and boot[2:6] == [not hc, False, fps, mod]
    settings, = [r for r in rows if r[0] == "settings"]
    assert settings[1:4] == [mod, mod, 1250 if mod else -1]
    assert any("PASS test_body_floor" in line for line in lines)
    if mod:
        assert any("cba_main.pbo - 3.20.0.261124" in line for line in lines)
    print("players", settings[4])
    elapsed, = [r for r in rows if r[0] == "elapsed"]
    waves = [r for r in rows if r[0] == "wave"]
    assert sorted(r[1] for r in waves) == list(range(5))
    server, = [r for r in rows if r[0] == "server"] if hc else [elapsed]
    machine = "headless client" if hc else "server"
    print(log.name, machine, "server %.2f local %.2f windows %.2f" % (
        server[1]/server[2], elapsed[1]/elapsed[2], sum(r[2] for r in waves)/sum(r[3] for r in waves)))
    methods = {"hop", "launch", "doMove"} if mod else {"doMove", "moveTo", "stopped", "direct"}
    expected = {(w, i) for w in range(5) for i in range(116 if mod else 152)}
    walks = [r for r in rows if r[0] == "walk"]
    states = [r for r in rows if r[0] == "states"]
    for records in (walks, states):
        assert len(records) == len(expected) and {tuple(r[1][:2]) for r in records} == expected
    assert [r[1] for r in walks] == [r[1] for r in states]
    groups = defaultdict(list)
    failures = Counter()
    counts = Counter()
    extra = defaultdict(list)
    for record, state in zip(walks, states):
        _, key, init, goal, mark, stride, sample, end = record
        _, _, pose, angle, method = key
        assert method in methods or (pose, angle, method) in {("perc", 0, "still"), ("perc", 0, "duplicate")}
        assert angle in (0, 90, 180)
        vector = {0: (0, 1), 90: (1, 0), 180: (0, -1)}[angle]
        length = 5 if method == "hop" else 14
        assert all(abs(goal[i] - mark[1][i] - length * vector[i]) < .02 for i in (0, 1))
        assert end[0] >= 5.49
        # Reject setup failures before examining outcomes.
        reason = ""
        if not init[5] or not sample[9]:
            reason = "died or remote"
        elif init[6] != mod:
            reason = "wrong initialization"
        elif init[0] != {"perc": "STAND", "pknl": "CROUCH", "ppne": "PRONE"}[pose] or init[1] != f"amov{pose}mstpsraswrfldnon":
            reason = "wrong ready pose"
        elif min(abs(init[2]), abs(360 - init[2])) > 1 or init[3] >= .1:
            reason = "off axis or moving"
        elif init[8][0] != init[0]:
            reason = "pose not established"
        elif init[4] != ("STOP" if method == "stopped" else "") or init[9].upper() != "AUTO":
            reason = "wrong initial order"
        if reason:
            failures[method, reason] += 1
            groups[pose, angle, method].append([-1]*4)
            continue
        times = mark[2:] + sample[:2]
        groups[pose, angle, method].append(times)
        counts[method, "setup"] += 1
        if method in ("doMove", "duplicate", "stopped", "moveTo"):
            counts[method, "point"] += init[11] < .6 or sample[4] >= 0
            counts[method, "immediate point"] += init[11] < .6
            counts[method, "MOVE at issue"] += init[10] == "MOVE"
        if method in ("hop", "launch", "direct"):
            if sample[5] >= 0:
                assert any(t == sample[5] and name == stride for t, name in state[2])
                counts[method, "stride"] += 1
            counts[method, "clean"] += (sample[6] >= 0 and sample[7] > sample[6]
                and end[0] - sample[7] >= .35 and sample[8] <= .25 and end[2] <= .25
                and all(end[6:9]) and end[9] == init[7] and end[5] == ""
                and (method == "direct" or end[10] == "arrived"))
            if method != "direct":
                counts[method, end[10] or "unfinished"] += 1
                counts[method, "planned length"] += abs(end[11] - (5 if method == "hop" else 8)) < .01
                # Use the 8 m leg endpoint for a launch, not the final 14 m walk goal.
                dx, dy = (v * (6 if method == "launch" else 0) for v in vector)
                miss = math.dist((goal[0] - dx, goal[1] - dy), end[1][:2])
                extra[method, "leg endpoint error"].append(miss)
            counts[method, "side/back within 5 deg of goal direction"] += angle != 0 and sample[10] >= 0
            if angle:
                counts[method, "off axis, idle before stride"] += any(
                    t < sample[5] and name.startswith("aidl") for t, name in state[2])
            counts[method, "release observed for <0.35 s"] += end[0] - sample[7] < .35
            counts[method, "slow at end"] += end[2] <= .25
            counts[method, "restored"] += all(end[6:9]) and end[9] == init[7] and end[5] == ""
            if sample[6] >= 0:
                extra[method, "slide"].append(end[13])
            if sample[7] >= 0:
                extra[method, "after release"].append(sample[8])
        counts[method, "half metre"] += times[0] >= 0
        counts[method, "2 m gain"] += times[3] >= 0
        for k in range(2):
            counts[method, f"lag {k}"] += times[k] >= 0 and times[k+2] > times[k]
    assert len(groups) == 9*len(methods) + 2
    for (pose, angle, method), records in sorted(groups.items()):
        assert len(records) == 20
        arm = "bcombat" if mod else ("floor" if method == "direct" else "arma")
        build = "2.22.154089 CBA 3.20.0.261124 bCombat 58724f7" if mod else "plain 2.22.154089"
        for name, values in zip(actions, zip(*records)):
            valid = [t for t in values if t >= 0]
            stats = [f"{x:.4f}" for x in (median(valid), min(valid), max(valid))] if valid else [""]*3
            cells.append(["D", name, arm, stances[pose], f"{labels[method]} {angle}deg", fps, machine,
                          len(valid), len(values), *stats, build, command])
    print("  exclusions", dict(failures))
    for method in sorted(methods | {"still", "duplicate"}):
        print(" ", method, {k:v for (m,k),v in counts.items() if m == method})
    for key, vals in extra.items():
        print(" ", key, "median %.3f range %.3f..%.3f m" % (median(vals), min(vals), max(vals)))


for mod in (False, True):
    for hc in (False, True):
        for fps in (60, 30):
            summarize(mod, hc, fps)
with (out / "cells.tsv").open("w") as f:
    csv.writer(f, delimiter="\t", lineterminator="\n").writerows([heading.split("|"), *cells])

# Sensitivity to the case mix. Keep every cap and role separate.
for machine in ("server", "headless client"):
    for fps in (60, 30):
        for action in actions[2:]:
            subset = {(arm, pose, method): float(mid)
                      for _, endpoint, arm, pose, method, cap, owner, _, _, mid, *_ in cells
                      if mid and (endpoint, cap, owner) == (action, fps, machine)}
            for mode, runs in [("doMove", 1748), ("launch", 1558), ("hop", 1558)]:
                gaps = []
                for pose in stances.values():
                    for angle in (0, 90, 180):
                        current = subset.get(("bcombat", pose, f"{labels[mode]} {angle}deg"))
                        direct = subset.get(("floor", pose, f"{labels['direct']} {angle}deg"))
                        if None not in (current, direct):
                            gaps.append(current - direct)
                if len(gaps) == 9:
                    delta = sum(gaps) / 9
                    print(machine, fps, action, mode, f"mean gap {delta:.3f}, weighted {delta*runs/4481:.3f}")

for endpoint in actions[2:]:
    standard = {(r[2], r[5], r[6]): float(r[9]) for r in cells
                if r[1] == endpoint and r[3] == "upright" and r[4] == "doMove 14m 0deg" and r[9]}
    noise = [abs(float(r[9]) - standard[r[2], r[5], r[6]]) for r in cells
             if r[1] == endpoint and r[4] == "repeat doMove 14m 0deg" and r[9]
             and (r[2], r[5], r[6]) in standard]
    if len(noise) == 8:
        print(endpoint, "maximum duplicate median difference", round(max(noise), 4))
