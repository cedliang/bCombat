"""Run four fresh VR missions in sequence, or recount the ignored logs with --read."""
import argparse
import collections
import csv
import json
import statistics
import subprocess
import sys
from pathlib import Path

here = Path(__file__).resolve().parent
out = Path(".hemttout/test/body-f")
command = "python3 docs/research/probes/body_floor/f/run.py"
header = "part|action|arm|stance|method|server fps|machine|valid|attempted|median s|min s|max s|build|replay command"
stances = ["STAND", "CROUCH", "PRONE"]
arms = {"drive": "floor", "through": "floor", "step": "floor", "over": "arma", "order": "arma", "hop": "bcombat"}
methods = {"drive": "playMoveNow", "through": "run through", "step": "playMoveNow", "over": "GetOver", "order": "forceSpeed 20 doMove 50m", "hop": "8m direct hop"}
cells = []
details = []


def summary(data):
    if not data:
        return [""] * 3
    return [f"{n:.5f}".rstrip("0").rstrip(".") for n in (statistics.median(data), min(data), max(data))]


def recount(log, fps, mod):
    text = log.read_text()
    records = [json.loads(line.split("BODY_FLOOR ")[1]) for line in text.splitlines() if "BODY_FLOOR [" in line]
    boot, = [r for r in records if r[0] == "boot"]
    assert boot[1][2:4] == [222, 154089] and boot[2:6] == [True, False, fps, mod]
    if mod:
        assert "v3.20.0.261124" in text
    assert "SUITE_DONE total=1 passed=1 failed=0 skipped=0" in text
    elapsed, = [r for r in records if r[0] == "elapsed"]
    waves = [r for r in records if r[0] == "wave"]
    print(log.name, "observed fps", round(elapsed[1] / elapsed[2], 2), "waves",
          [round(w[2] / w[3], 2) for w in waves])
    groups = collections.defaultdict(list)
    for r in records:
        if r[0] == "trial":
            groups[tuple(r[3:8])].append(r)
    assert len(groups) == (2 if mod else 24)
    for key, rows in groups.items():
        assert sorted(r[2] for r in rows) == list(range(1, 17))
        measure(key, rows, fps, mod)


def measure(key, rows, fps, mod):
    act, pose, move, cut, wall = key
    stance = stances[pose]
    method = f"{methods[act]} {move} 0deg"
    if wall >= 0:
        method += f" wall {wall}m"
    if cut > 0 and not mod:
        method += f" brake {cut}m"
    build = "2.22.154089 CBA 3.20.0.261124 bCombat 58724f7" if mod else "plain 2.22.154089"
    prefix = [arms[act], stance, method, fps, "server"]
    times = collections.defaultdict(list)
    metrics = collections.defaultdict(list)
    crossing = 0
    for r in rows:
        geom, mark, start, seen, travel, energy, feet, restored, cap, cmd, result = r[8:]
        local, first, state, during, north_half, north_two, drift, forward, reverse = seen
        t1, d1, brake, distance, stop, stop_at, final, velocity, direction, end_stance, end_state = travel
        assert local and start[0] == stance and start[1].endswith("mstpsraswrfldnon")
        assert start[2] == 0 and start[4] == 0 and start[5]
        assert first >= 0 and during == stance and state == move
        assert restored and cap == -1 and cmd == ("STOP" if act == "order" else "")
        assert result == ("arrived" if mod else "-")
        times["first matching state"].append(first)
        if mark[2] >= 0 and north_half > 0:
            times["first 0.5m"].append(mark[2])
        metrics["final north m"].append(final)
        metrics["max lateral m"].append(drift)
        metrics["max reverse m"].append(reverse)
        at_rest = stop >= 0 and end_stance == stance and velocity < 0.05 and abs(final - stop_at) < 0.05
        if wall < 0:
            metrics["starting stamina"].append(start[3])
            if mark[3] >= 0 and north_two > 0:
                times["first 2m"].append(mark[3])
                metrics["north at 2m"].append(north_two)
            if brake > t1 >= 0:
                metrics["forward m/s"].append((distance - d1) / (brake - t1))
            if at_rest and brake >= 0:
                times["brake to rest"].append(stop)
                times["issue to rest"].append(brake + stop)
                metrics["slide m"].append(final - distance)
            for name, value in zip(("peak stamina spent", "peak fatigue", "stamina spent +1s", "fatigue +1s",
                                    "stamina spent +3s", "fatigue +3s"), energy):
                if value >= 0:
                    metrics[name].append(value)
        else:
            h, front, back = geom
            assert abs(h-wall) < 0.002 and abs(front-.623) < .002 and abs(back-.883) < .002
            if at_rest and final > back and all(f[0][1] > back and f[1] < 9 for f in feet):
                crossing += 1
                times["land beyond slab"].append(brake + stop)
                low = min(f[1] for f in feet)
                metrics["lower foot m"].append(low)
                metrics["largest foot step m"].append(max(f[2] for f in feet))
                if low > h:
                    times["both foot points above slab"].append(brake + stop)
    fields = ["first matching state", "first 0.5m"]
    if wall < 0:
        fields += ["first 2m", "brake to rest", "issue to rest"]
    else:
        fields += ["land beyond slab", "both foot points above slab"]
        print("wall", wall, act, "landed", crossing, "above", len(times[fields[-1]]))
    for field in fields:
        values = times[field]
        cells.append(["F", field, *prefix, len(values), len(rows), *summary(values), build, command])
    for field, values in metrics.items():
        details.append([field, *prefix, len(values), len(rows), *summary(values)])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--read", action="store_true")
    args = parser.parse_args()
    out.mkdir(parents=True, exist_ok=True)
    for mod in (False, True):
        for fps in (30, 60):
            log = out / f"{'mod' if mod else 'plain'}{fps}.rpt"
            if not args.read:
                subprocess.run([sys.executable, here.parent / "launch.py", here / "probe.sqf", log,
                                "--fps", str(fps)] + (["--mod"] if mod else []), check=True)
            recount(log, fps, mod)
    with (out / "cells.tsv").open("w") as f:
        csv.writer(f, delimiter="\t", lineterminator="\n").writerows([header.split("|"), *cells])
    with (out / "motion.tsv").open("w") as f:
        labels = "measure|arm|stance|method|server fps|machine|valid|attempted|median|min|max"
        csv.writer(f, delimiter="\t", lineterminator="\n").writerows([labels.split("|"), *details])


if __name__ == "__main__":
    main()
