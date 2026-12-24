"""Run or recount the point-watch probe with fresh, sequential VR missions."""
import argparse
from collections import namedtuple
import csv
import json
from pathlib import Path
from statistics import median
import subprocess
import sys

HERE = Path(__file__).resolve().parent
OUT = Path(".hemttout/test/body-g")
COMMAND = "python3 docs/research/probes/body_floor/g/run.py"
HEADER = "part|action|arm|stance|method|server fps|machine|valid|attempted|median s|min s|max s|build|replay command"
Turn = namedtuple("Turn", """wave lane pos angle watch initial open local stand distance
    onset sector residual aligned at_aligned aligned_state gaze seen stamp shot at_shot
    end final_dir final_state start_error sector_state changed""")


def angular_error(bearing):
    return abs((bearing + 180) % 360 - 180)


def span(values):
    return [f"{f(values):.6g}" for f in (median, min, max)] if values else [""] * 3


def valid(r, mod):
    heading, stance, state, behaviour, _, known, initialized, ammo, mode = r.initial
    return (r.local and r.stand and r.distance < .5 and angular_error(heading + r.angle) < 1
            and stance == "STAND" and state == "amovpercmstpsraswrfldnon"
            and behaviour == "COMBAT" and mode == "YELLOW" and known == 0
            and initialized == mod and ammo > 0
            and (r.wave < 0 or (r.open[0] and r.open[1] > .5 and abs(r.open[2] - 80) < .5))
            and (r.shot < 0 or (r.at_shot[1] == "STAND" and r.at_shot[4])))


def read(log, fps, mod):
    lines = log.read_text().splitlines()
    assert any("SUITE_DONE total=1 passed=1 failed=0 skipped=0" in line for line in lines)
    rows = [json.loads(line.split("BODY_FLOOR ")[1]) for line in lines if "BODY_FLOOR [" in line]
    boot, = [r for r in rows if r[0] == "boot"]
    assert boot[1][2:4] == [222, 154089] and boot[2:6] == [True, False, fps, mod]
    if mod:
        settings, = [r for r in rows if r[0] == "settings"]
        assert settings[1:] == [True, 1250] and ["isolation", [0] * 4] in rows
        print("mod settings", settings[1:])
    elapsed, = [r for r in rows if r[0] == "elapsed"]
    print(log.stem, "achieved", round(elapsed[1] / elapsed[2], 2), "fps, sim/real", elapsed[3] / elapsed[2])
    return rows


def summarize(log, arm, fps):
    mod = arm == "bcombat"
    build = "58724f7" if mod else "plain 2.22.154089"
    rows = read(log, fps, mod)
    turns = [Turn(*r[1:]) for r in rows if r[0] == "turn"]
    assert sorted((r.wave, r.lane) for r in turns) == [
        (wave, lane) for wave in range(-1, 6) for lane in range(64 if wave == -1 else 9)]
    print("changed states", sorted({r.changed for r in turns}), "max drift", max(r.distance for r in turns))
    live_turns = [r for r in turns if r.wave >= 0 and r.angle and valid(r, mod)]
    print("nonzero watches reaching 10 deg", sum(r.aligned >= 0 for r in live_turns),
          "fired", sum(r.shot >= 0 for r in live_turns), "of", len(live_turns))
    for r in turns:
        if not valid(r, mod):
            print("fixture exclusion", r)
    for live in (False, True):
        for angle in ([0, 90, 180] if live else [0, 90, 180, None]):
            group = [r for r in turns if (r.wave >= 0) == live and (r.angle if r.watch else None) == angle]
            assert len(group) == (18 if live else 16)
            ok = [r for r in group if valid(r, mod)]
            method = ("doWatch " + str(angle) + " deg" if angle is not None else "no order 90 deg")
            method += " at 80 m" if live else " empty"
            metrics = {
                "body within 35 deg": [r.sector for r in ok],
                "body within 10 deg": [r.aligned for r in ok],
                "eyes within 10 deg": [r.gaze for r in ok],
            }
            if angle != 0:
                metrics["body turns 3 deg"] = [r.onset for r in ok]
            if live:
                metrics["watch to first personal sight sample"] = [r.seen for r in ok]
                metrics["body within 35 deg to sight sample"] = [r.seen - r.sector for r in ok if r.sector >= 0]
                metrics["watch to first shot"] = [r.shot for r in ok]
                metrics["body within 35 deg to first shot"] = [r.shot - r.sector for r in ok if r.sector >= 0]
                metrics["personal sight sample to first shot"] = [r.shot - r.seen for r in ok if r.seen >= 0]
            print(method)
            for action, raw in metrics.items():
                values = [x for x in raw if x >= 0]
                print(" ", action, f"{len(values)}/{len(group)}", *span(values))
                yield ["G", action, arm, "standing", method, fps, "server", len(values),
                       len(group), *span(values), build, COMMAND]
            if angle:
                rates = [(r.start_error - r.residual) / (r.sector - r.onset)
                         for r in ok if r.sector > r.onset >= 0]
                print("  measured deg/s", len(rates), *span(rates))
            if live:
                errors = [angular_error(r.at_shot[0]) for r in ok if r.shot >= 0]
                shots = [angular_error(r.at_shot[2]) for r in ok if r.shot >= 0]
                print("  error at shot, body", *span(errors), "bullet", *span(shots),
                      "within 5 deg", sum(x <= 5 for x in shots))
            else:
                print("  final body error", *span([angular_error(r.final_dir) for r in ok]))


def direct(log, fps):
    rows = read(log, fps, False)
    ready = "amovpercmstpsraswrfldnon"
    samples = [r for r in rows if r[0] == "direct"]
    assert sorted(r[1] for r in samples) == list(range(64))
    for state in [ready + "_turnl", ready + "_turnr", ready, "watch"]:
        group = [r for r in samples if r[2] == state]
        assert len(group) == 16
        ok = [r for r in group if r[12] and r[10] < .5 and angular_error(r[3][0]) < 1
              and r[3][1:] == ["STAND", ready]]
        method = "doWatch east 90 deg" if state == "watch" else "switchMove " + state
        arm = "arma" if state == "watch" else "floor"
        print(method, "peak degrees", *span([r[7] for r in ok]),
              "ready before release", sum(r[11][2] == ready for r in ok),
              "ready after release", sum(r[14:] == [ready, "STAND"] for r in ok),
              "heading after release", *span([r[13] for r in ok]))
        for r in group:
            if r not in ok:
                print("fixture exclusion", r)
        metrics = {"body turns 3 deg": [r[8] for r in ok], "body within 35 deg": [r[9] for r in ok]}
        if arm == "floor":
            metrics["state observed"] = [r[4] for r in ok]
            metrics["state duration field"] = [r[6][2] for r in ok if len(r[6]) == 9]
            metrics["time in first state"] = [r[5] - r[4] for r in ok if r[4] >= 0]
        for action, raw in metrics.items():
            values = [x for x in raw if x >= 0]
            print(" ", action, f"{len(values)}/{len(group)}", *span(values))
            yield ["G", action, arm, "standing", method, fps, "server", len(values),
                   len(group), *span(values), "plain 2.22.154089", COMMAND]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--read", action="store_true", help="recount the six existing logs only")
    args = parser.parse_args()
    OUT.mkdir(exist_ok=True, parents=True)
    cells = []
    for fps in (30, 60):
        log = OUT / f"direct{fps}.rpt"
        if not args.read:
            subprocess.run([sys.executable, HERE.parent / "launch.py", HERE / "direct.sqf", log,
                            "--fps", str(fps)], check=True)
        cells.extend(direct(log, fps))
    for arm in ("arma", "bcombat"):
        for fps in (30, 60):
            log = OUT / f"{arm}{fps}.rpt"
            if not args.read:
                subprocess.run([sys.executable, HERE.parent / "launch.py", HERE / "probe.sqf", log,
                                "--fps", str(fps)] + (["--mod"] if arm == "bcombat" else []), check=True)
            cells.extend(summarize(log, arm, fps))
    with (OUT / "cells.tsv").open("w") as f:
        csv.writer(f, delimiter="\t", lineterminator="\n").writerows([HEADER.split("|"), *cells])


if __name__ == "__main__":
    main()
