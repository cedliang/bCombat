"""Run or recount one fresh VR mission per build, owner and frame cap."""
import argparse
import csv
import json
import statistics
import subprocess
import sys
from pathlib import Path

here = Path(__file__).resolve().parent
out = Path(".hemttout/test/body-b")
out.mkdir(parents=True, exist_ok=True)
command = "python3 docs/research/probes/body_floor/b/run.py"
header = "part|action|arm|stance|method|server fps|machine|valid|attempted|median s|min s|max s|build|replay command"
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--read", action="store_true", help="only recount existing logs")
opts = parser.parse_args()


def mission(mod, hc, fps):
    key = f"{'mod' if mod else 'plain'}-{'hc' if hc else 'server'}-{fps}"
    log = out / f"{key}.rpt"
    if not opts.read:
        args = [sys.executable, here.parent / "launch.py", here / "probe.sqf", log, "--fps", str(fps)]
        if hc:
            args.append("--hc")
        if mod:
            args.append("--mod")
        subprocess.run(args, check=True)
    lines = log.read_text().splitlines()
    assert any("SUITE_DONE total=1 passed=1 failed=0 skipped=0" in l for l in lines)
    rows = [json.loads(l.split("BODY_FLOOR ")[1]) for l in lines if "BODY_FLOOR [" in l]
    boot, = [r for r in rows if r[0] == "boot"]
    assert boot[1][2:4] == [222, 154089] and boot[2:6] == [not hc, False, fps, mod]
    elapsed, = [r for r in rows if r[0] == "elapsed"]
    server, = [r for r in rows if r[0] == ("server" if hc else "elapsed")]
    print(key, "fps server/owner", round(server[1]/server[2], 2), round(elapsed[1]/elapsed[2], 2))
    return rows


runs = {}
for mod in (False, True):
    for hc in (False, True):
        for fps in (30, 60):
            runs[mod, hc, fps] = mission(mod, hc, fps)

cells = []
checks = [["build", "server fps", "machine", "scene", "attempts", "qualified",
           "idle at reveal", "idle 3-7 s", "raised throughout 3-7 s", "end prone", "end screened",
           "first upright", "first crouched", "hop arrived", "still at end", "AI restored"]]
for (mod, hc, fps), rows in runs.items():
    if mod:
        assert [r for r in rows if r[0] == "settings"] == [["settings", 1250, True]]
    build = "2.22.154089 " + ("CBA + 58724f7" if mod else "plain")
    machine = "headless client" if hc else "server"
    arm = "bcombat" if mod else "arma"

    def record(action, who, method, attempted, values):
        stats = [statistics.median(values), min(values), max(values)] if values else []
        seconds = [f"{v:.4f}" for v in stats] if stats else [""]*3
        cells.append(["B", action, who, "standing", method, fps, machine,
                      len(values), attempted, *seconds, build, command])

    contact = [r for r in rows if r[0] == "contact"]
    assert sorted(r[1] for r in contact) == list(range(64))
    for group in ("aware", "safe", "report", "prompt"):
        trials = [r for r in contact if r[2] == group]
        assert len(trials) == 16
        screened = group in ("report", "prompt")
        expected = "SAFE" if group == "safe" else "AWARE"
        qualified = [r for r in trials if r[3] and r[5][1] == "STAND" and r[5][3] == expected
                     and r[5][4] == 0 and (r[5][5] <= .5) == screened and r[6] and r[13] > 0]
        idle = [r for r in qualified if r[5][0].startswith("aidl")]
        method = expected + (" screened" if screened else " open")
        if group == "prompt":
            method += " + one raised stop"
        record("first aidl from spawn", arm, method, len(trials), [r[4] for r in qualified if r[4] >= 0])
        if group != "safe":
            record("first non-aidl after reveal", arm, method, len(trials), [r[9] for r in idle if r[9] >= 0])
        checks.append([build, fps, machine, method, len(trials), len(qualified), len(idle),
                       sum(r[7] for r in qualified), sum(r[8] for r in qualified),
                       sum(r[11] == "PRONE" for r in qualified), sum(r[15] <= .5 for r in qualified),
                       *(["-"] * 5)])

    moves = [r for r in rows if r[0] == "move"]
    assert sorted(r[1] for r in moves) == list(range(96 if mod else 192))
    for cmd, pose, crouch in sorted({(r[2], r[3], r[18]) for r in moves}):
        trials = [r for r in moves if (r[2], r[3], r[18]) == (cmd, pose, crouch)]
        assert len(trials) == 24
        source = "aidlpercmstpsraswrfldnon_ai" if pose == "idle" else "amovpercmstpsraswrfldnon"
        qualified = [r for r in trials if r[4] and r[8][0] == source and r[8][1] == "STAND"
                     and r[8][3] <= 0.1 and (cmd != "hop" or r[19])]
        method = f"{'crouched' if crouch else 'upright'} {cmd} 0 deg"
        for i, end in enumerate(["0.5", "2"]):
            hits = [r[5][i+2] for r in qualified if r[5][i+2] >= 0 and r[12][i] >= .9*float(end)]
            record(f"{pose} start {end} m", "floor" if cmd == "direct" else arm, method, len(trials), hits)
        checks.append([build, fps, machine, pose + " " + method, len(trials), len(qualified), *(["-"] * 5),
                       sum(r[10].startswith("amovperc") for r in qualified),
                       sum(r[10].startswith("amovpknl") for r in qualified),
                       sum(r[7] == "arrived" for r in qualified) if cmd == "hop" else "-",
                       sum(r[16] < .1 for r in qualified),
                       sum(r[15] and r[21] == -1 and r[22] and r[23] for r in qualified)])

for filename, data in [("cells", [header.split("|"), *cells]), ("counts", checks)]:
    with (out / f"{filename}.tsv").open("w") as f:
        csv.writer(f, delimiter="\t", lineterminator="\n").writerows(data)
    print(out / f"{filename}.tsv")
