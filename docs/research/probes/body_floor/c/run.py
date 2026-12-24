"""Replay the prone starts in eight separate VR missions, then recount the logs."""
import argparse
import csv
import json
import statistics
import subprocess
import sys
from collections import Counter, defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent
COMMAND = "python3 docs/research/probes/body_floor/c/run.py"
HEADER = "part|action|arm|stance|method|server fps|machine|valid|attempted|median s|min s|max s|build|replay command"
CASES = [("switch", "crouch"), ("switch", "upright"), ("switch", "sprint"),
         ("queue", "crouch"), ("queue", "upright"), ("native", "crouch"), ("native", "upright"),
         ("copy", "crouch"), ("ready", "crouch"), ("double", "sprint")]


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--read", action="store_true", help="recount existing logs only")
    p.add_argument("--resume", action="store_true", help="skip launches with an existing log")
    p.add_argument("--out", type=Path, default=Path(".hemttout/test/body-c"))
    args = p.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    cells = []
    for mod in (False, True):
        for fps in (30, 60):
            for hc in (False, True):
                log = args.out / f"{'mod' if mod else 'plain'}-{fps}-{'hc' if hc else 'server'}.rpt"
                if not args.read and not (args.resume and log.exists()):
                    cmd = [sys.executable, HERE.parent / "launch.py", HERE / "probe.sqf", log, "--fps", str(fps)]
                    if hc:
                        cmd.append("--hc")
                    if mod:
                        cmd.append("--mod")
                    subprocess.run(cmd, check=True)
                lines = log.read_text().splitlines()
                assert any("SUITE_DONE total=1 passed=1 failed=0 skipped=0" in s for s in lines)
                first = next(i for i, s in enumerate(lines) if "[BCOMBAT_TEST] SUITE_START" in s)
                assert not any("Warning Message:" in s for s in lines[first:])
                rows = [json.loads(s.split("BODY_FLOOR ", 1)[1]) for s in lines if "BODY_FLOOR [" in s]
                boot, = [r for r in rows if r[0] == "boot"]
                assert boot[1][2:4] == [222, 154089] and boot[2:6] == [not hc, False, fps, mod]
                elapsed, = [r for r in rows if r[0] == "elapsed"]
                waves = [r for r in rows if r[0] == "wave"]
                assert len(waves) == (2 if mod else 3) and all(r[1] == r[2] for r in waves)
                server = next(r for r in rows if r[0] == "server") if hc else elapsed
                print(log.name, "actor", round(elapsed[1]/elapsed[2], 2), "server", round(server[1]/server[2], 2),
                      "waves", [round(r[1]/r[3], 2) for r in waves], flush=True)
                rise = {tuple(r[1]): r[2:] for r in rows if r[0] == "rise"}
                cases = [("hop", "crouch"), ("hop", "upright")] if mod else CASES
                assert len(rise) == sum(r[0] == "rise" for r in rows)
                assert set(rise) == {(m, g, i) for m, g in cases for i in range(18)}
                states = defaultdict(list)
                for r in rows:
                    if r[0] == "state":
                        states[tuple(r[1])].append(r[2])
                assert states.keys() == rise.keys()
                for method, gait in cases:
                    sample = [(rise[method, gait, i], states[method, gait, i]) for i in range(18)]
                    cells.extend(measure(method, gait, sample, fps, hc))
    with (args.out / "cells.tsv").open("w") as f:
        csv.writer(f, delimiter="\t", lineterminator="\n").writerows([HEADER.split("|"), *cells])


def measure(method, gait, sample, fps, hc):
    arm = {"native": "arma", "hop": "bcombat"}.get(method, "floor")
    build = "58724f7 2.22.154089" if arm == "bcombat" else "plain 2.22.154089"
    base = "crouch" if method == "ready" else "prone"
    label = {"native": "setUnitPos + doMove", "hop": "hop_start",
             "switch": "switchMove rise + playMove", "copy": "switchMove rise + playMove duplicate",
             "queue": "playMoveNow run", "ready": "playMoveNow run control",
             "double": "switchMove rise + explicit _2 + playMove"}[method]
    pose = "pknl" if gait == "crouch" else "perc"
    stop = "amov" + pose + "mstpsraswrfldnon"
    prone = "amovppnemstpsraswrfldnon"
    run = "amov" + pose + ("meva" if gait == "sprint" else "mrun")
    clips = Counter()
    exits = Counter()
    bad = Counter()
    cells = {"run state": [], "0.5 m": [], "2 m": []}
    if arm != "arma":
        cells["brake to stop state"] = []
    slide, eye_step, back, side = [], [], [], []
    for (initial, mark, checks, brake, end, after), states in sample:
        before, local, stance, anim, facing, speed, rifle, eye, goal, active = initial
        expected = "CROUCH" if method == "ready" else "PRONE"
        if not (before[0] == stance == expected and anim == (stop if method == "ready" else prone)
                and abs(before[2] - eye) < 0.05 and speed < 0.1 and rifle.startswith("arifle_")
                and min(abs(facing), abs(360 - facing)) < 1 and local and checks[0]
                and active == (method == "hop") and abs(goal[0] - mark[1][0]) < 0.02
                and abs(goal[1] - mark[1][1] - 6) < 0.02):
            bad["setup"] += 1
            continue
        if method == "hop" and end[-2] != "arrived":
            bad["hop " + end[-2]] += 1
        moving = (run, "amovpercmeva") if method == "native" and gait == "upright" else (run,)
        start = next((s for s in states if s[1].startswith(moving)), None)
        clips.update(s[1] for s in states if s[1].startswith(prone + "_"))
        if start is None:
            bad["no run"] += 1
        else:
            cells["run state"].append(start[0])
            if start[2] != ("CROUCH" if pose == "pknl" else "STAND"):
                bad["wrong run posture"] += 1
            if start[4] < (0.9 if pose == "pknl" else 1.2):
                bad["low eyes at run"] += 1
        for key, value in zip(("0.5 m", "2 m"), mark[2:]):
            if value < 0:
                bad["miss " + key] += 1
            else:
                cells[key].append(value)
        if arm != "arma":
            stopped = next((s for s in states if brake and s[0] >= brake[0] and s[1] == stop), None)
            if stopped:
                cells["brake to stop state"].append(stopped[0] - brake[0])
                slide.append(end[0][1] - brake[1])
            else:
                bad["no brake or stop"] += 1
        eye_step.append(checks[5])
        back.append(checks[2])
        side.append(checks[4])
        if end[0][1] < 5 or end[0][1] > 7:
            bad["outside 5 to 7 m"] += 1
        exits[end[2]] += 1
        if not (all(end[5:8]) and end[3] < 0.1 and abs(after[0] - after[1]) < 0.1
                and end[-1] != "STOP" and len(after) == 3):
            bad["release"] += 1
    print(" ", method, gait, dict(clips), "exit", dict(exits), "issues", dict(bad),
          "slide", extent(slide), "eye step", extent(eye_step), "back", extent(back), "lateral", extent(side))
    for action, values in cells.items():
        summary = [statistics.median(values), min(values), max(values)] if values else []
        yield ["C", "rise " + action, arm, base + " to " + gait, label + ", 0 deg", fps,
               "headless client" if hc else "server", len(values), len(sample),
               *([f"{v:.4f}" for v in summary] if summary else [""]*3), build, COMMAND]


def extent(values):
    return f"{min(values):.3f}..{max(values):.3f}" if values else "-"


if __name__ == "__main__":
    main()
