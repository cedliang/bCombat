"""Run and recount the wounded-rifleman probe. Keep independent outputs separate."""
import argparse
import csv
import json
from collections import Counter, defaultdict
from pathlib import Path
from statistics import median
import subprocess
import sys

HERE = Path(__file__).resolve().parent
OUT = Path(".hemttout/test/body-e")
REPLAY = "python3 docs/research/probes/body_floor/e/run.py"
HEADER = "part|action|arm|stance|method|server fps|machine|valid|attempted|median s|min s|max s|build|replay command"
DAMAGE = {"leg": (0, 0.7), "both": (0.7, 0.7), "body": (0.7, 0),
          "cut": (0, 0.5), "well": (0, 0), "below": (0, 0.49)}
POSE = {"UP": ("STAND", "perc"), "MIDDLE": ("CROUCH", "pknl"), "DOWN": ("PRONE", "ppne")}


def describe(values):
    return [round(f(values), 4) for f in (median, min, max)] if values else ["", "", ""]


def inspect_log(log, fps, mod, details):
    rows = defaultdict(list)
    paths = {}
    for line in log.read_text().splitlines():
        if "BODY_FLOOR [" not in line:
            continue
        tag, *data = json.loads(line.split("BODY_FLOOR ")[1])
        if tag == "boot":
            engine, server, ui, cap, loaded, _ = data
            assert server and not ui and cap == fps and loaded == mod
            assert engine[2:4] == [222, 154089]
            build = f"Arma {engine[2]/100:.2f}.{engine[3]}" + (" + CBA + 58724f7" if mod else " plain")
        if tag == "settings":
            print("settings", data)
        if tag == "elapsed":
            frames, real, mission = data
            print(log, build, "fps", round(frames/real, 2), "mission/real", round(mission/real, 4))
        if tag == "trial":
            rows[tuple(data[0][:-1])].append(data)
        if tag == "path":
            paths[tuple(data[0])] = data[1]
    assert len(rows) == (6 if mod else 18) and frames > 0
    for key, trials in rows.items():
        injury, pose, motion, label = key
        assert sorted(x[0][-1] for x in trials) == list(range(20))
        stance, pose_code = POSE[pose]
        arm = "floor" if motion else ("bcombat" if mod else "arma")
        method = f"{injury} 0deg " + (motion or ("cover doMove" if mod else "doMove"))
        if label:
            method += " " + label
        half, two, steady, speed, slide, delay = [], [], [], [], [], []
        misses, gaits = Counter(), Counter()
        heal = 0
        idle = 0
        jumps, back, sides = [], [], []
        for attempt in trials:
            (row_key, start, mark, local, brake, first, second, jump, reverse,
             side, quiet, end, healed, orders) = attempt
            trace = paths[tuple(row_key)]
            if not start or not end:
                misses["incomplete"] += 1
                continue
            st, state, bearing, damage, leg, life, mobile, mine, scheduled, queue = start
            failure = ""
            if (damage, leg) != DAMAGE[injury] or tuple(end[5:7]) != DAMAGE[injury]:
                failure = "damage"
            elif not (mobile and mine and local and not scheduled):
                failure = "actor or scheduler"
            elif st != stance or state != "amov" + pose_code + "mstpsraswrfldnon" or min(bearing, 360-bearing) >= 1:
                failure = "unready"
            elif mod and ["doMove", "10 m, no hop (wounded)"] not in orders:
                failure = "cover order"
            elif motion and motion not in {entry[1] for entry in trace}:
                failure = "no clip"
            if failure:
                misses[failure] += 1
                continue
            delay.append(queue)
            jumps.append(jump)
            back.append(reverse)
            sides.append(side)
            heal += healed
            idle += any(anim.startswith("aidl") and t <= brake for t, anim, _ in trace)
            if mark[2] >= 0 and first[0] >= 0.45:
                half.append(mark[2])
            else:
                misses["half"] += 1
            gaits[second[1]] += 1
            if mark[3] >= 0 and second[0] >= 1.95:
                two.append(mark[3])
                if mark[2] >= 0 and first[0] >= 0.45 and mark[3] > mark[2]:
                    speed.append((second[0] - first[0]) / (mark[3] - mark[2]))
                if motion:
                    slide.append(end[0] - second[0])
                    if (0 <= quiet <= 1.4 and end[3] == stance and end[7] and
                            end[2] == "" and end[8] < 0.10 and "mstp" in end[1]):
                        steady.append(quiet)
                    else:
                        misses["brake"] += 1
            else:
                misses["two"] += 1
        details.append([fps, arm, stance, method, len(speed), *describe(speed), len(steady),
                        *describe(slide), *describe(delay), max(jumps, default=""), max(back, default=""),
                        max(sides, default=""), heal, idle, dict(misses), dict(gaits)])
        print(key, "half", describe(half), "two", describe(two), "speed", describe(speed),
              "quiet", describe(steady), "slide", describe(slide), "delay", describe(delay),
              "jump/back/side", max(jumps, default=""), max(back, default=""), max(sides, default=""), "heal", heal, "miss", dict(misses),
              "gaits", dict(gaits))
        for action, numbers in [("Wounded 0.5 m", half), ("Wounded 2 m", two)] + (
                [("Wounded stop after 2 m", steady)] if motion else []):
            yield ["E", action, arm, stance, method, fps, "server", len(numbers),
                   len(trials), *describe(numbers), build, REPLAY]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--read", action="store_true", help="only recount existing logs")
    args = parser.parse_args()
    cells, details = [], []
    for mod in (False, True):
        for fps in (60, 30):
            log = OUT / (("mod" if mod else "plain") + str(fps) + ".rpt")
            if not args.read:
                subprocess.run([sys.executable, HERE.parent / "launch.py", HERE / "probe.sqf",
                                log, "--fps", str(fps)] + (["--mod"] if mod else []), check=True)
            cells.extend(inspect_log(log, fps, mod, details))
    with (OUT / "cells.tsv").open("w", newline="") as f:
        writer = csv.writer(f, delimiter="\t", lineterminator="\n")
        writer.writerow(HEADER.split("|"))
        writer.writerows(cells)

    with (OUT / "details.tsv").open("w", newline="") as f:
        writer = csv.writer(f, delimiter="\t", lineterminator="\n")
        writer.writerow("fps arm stance method speeds median_mps min_mps max_mps stops median_slide_m min_slide_m max_slide_m median_request_to_issue_s min_request_to_issue_s max_request_to_issue_s max_step_m max_reverse_m max_side_m self_heal idle_before_brake misses gait_at_2m_or_timeout".split())
        writer.writerows(details)


if __name__ == "__main__":
    main()
