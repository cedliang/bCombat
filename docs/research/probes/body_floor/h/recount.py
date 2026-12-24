"""Recount BODY_FLOOR events at the instant the rifle fired. No behavioural assumptions."""
from collections import Counter, defaultdict
import csv
import json
from pathlib import Path
from statistics import median
import sys

out = Path(sys.argv[1])
command = "python3 docs/research/probes/body_floor/h/run.py"
header = "part|action|arm|stance|method|server fps|machine|valid|attempted|median s|min s|max s|build|replay command"
cells = [header.split("|")]
names = {"static": "still trigger", "duplicate": "still trigger duplicate", "trigger": "Mrun trigger",
         "tacTrigger": "Mtac trigger", "native": "doMove auto", "still": "still auto",
         "auto": "Mrun auto", "order": "Mrun doFire", "tacAuto": "Mtac auto", "tacOrder": "Mtac doFire"}


def stats(seq):
    return [f"{v:.4f}" for v in (median(seq), min(seq), max(seq))] if seq else [""] * 3


def recount(mod, fps):
    arm = "mod" if mod else "plain"
    log = (out / f"{arm}{fps}.rpt").read_text()
    assert "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0" in log
    rows = [json.loads(line.split("BODY_FLOOR ", 1)[1]) for line in log.splitlines() if "BODY_FLOOR [" in line]
    boot, = [r for r in rows if r[0] == "boot"]
    assert boot[1][2:4] == [222, 154089] and boot[2:6] == [True, False, fps, mod]
    settings, = [r for r in rows if r[0] == "settings"]
    assert settings[1:] == [mod, mod, 1250 if mod else -1, []]
    elapsed, = [r for r in rows if r[0] == "elapsed"]
    waves = [r[2]/r[3] for r in rows if r[0] == "wave"]
    print(arm, fps, "actual", round(elapsed[1]/elapsed[2], 2), "waves", stats(waves),
          "settings", settings[1:], "states", [r[1:] for r in rows if r[0] == "state"])
    lanes = {r[1]: r[2:] for r in rows if r[0] == "lane"}
    assert len(lanes) == (96 if mod else 144) == sum(r[0] == "lane" for r in rows)
    events = defaultdict(list)
    for row in rows:
        if row[0] == "shot":
            assert row[1] in lanes
            events[row[1]].append(row[2:])
    build = "58724f7 + CBA 3.20.0.261124 on 2.22.154089" if mod else "plain 2.22.154089"
    for method in sorted({r[0] for r in lanes.values()}):
        ids = [i for i, r in lanes.items() if r[0] == method]
        assert len(ids) == 16
        static = method in ("static", "duplicate", "still")
        driven = not static and method != "native"
        role = "bcombat" if mod else ("arma" if method == "native" else "floor")
        desc = ("hop " if mod and driven else "") + names[method] + " 0deg"
        bad, end, postures = Counter(), Counter(), Counter()
        obs = defaultdict(list)
        for i in ids:
            _, init, mark, cue, state, final, count, stride = lanes[i]
            shots = events[i]
            assert count == len(shots)
            assert all(s[0] >= 0 and s[-1][-1] for s in shots), i
            if not init[0] or not state[0] or state[1]:
                bad["locality/life/target"] += 1
                continue
            if (init[1:3] != ["CROUCH", "amovpknlmstpsraswrfldnon"] or abs((init[3]+180) % 360-180) > 1
                    or init[4:6] != ["YELLOW", "arifle_MX_ACO_pointer_F"]
                    or init[6] != 30 or init[7][3] or init[8] != mod or not cue[5][3]):
                bad["readiness"] += 1
                continue
            if static and (cue[5][0] or mark[2] >= 0):
                bad["static moved"] += 1
                continue
            if i < 100 and (init[9] < 3 or abs(init[10]-50) > .5 or init[11] < .9):
                bad["target"] += 1
                continue
            end[final[6]] += 1
            if state[6]:
                obs["moved"].append(state[4])
            if driven:
                if cue[2] != stride or cue[3] < .5 or cue[4] <= 1:
                    bad["cue outside stride"] += 1
                    continue
                if cue[5][:3] != [False, not mod, not mod]:
                    bad["cue locks"] += 1
                    continue
                obs["speed"].append(cue[4])
                if mod and all(final[5]):
                    obs["restored"].append(i)
                obs["gain"].append(cue[3])
                obs["settled"].append(abs(final[3]) < .25 and final[0] != stride)
            if method == "native" and cue[6] == "MOVE":
                obs["MOVE"].append(i)
            if i < 100 and cue[7]:
                obs["assigned"].append(i)
            if count != init[6] - final[8]:
                bad["ammo mismatch"] += 1
                continue
            during, walking = [], []
            for dt, y, before, after, shot in shots:
                assert shot[6] == init[5] and shot[9] > 100 and shot[10][3], (i, shot)
                postures[shot[1]] += 1
                motion = shot[2] == "CROUCH" and y >= .5 and shot[5][1] > 1 and min(before, after) > .1
                if method == "native" and shot[1] == "amovpknlmwlksraswrfldf" and motion:
                    walking.append(dt)
                unbraked = shot[11:13] == ["", False] if mod else dt + cue[1] < state[5]
                active = not driven or (shot[10][:3] == cue[5][:3] and unbraked)
                if shot[1] == stride and motion and active:
                    during.append(dt)
                    obs["bullet"].append(shot[9])
                    obs["before"].append(before)
                    obs["after"].append(after)
            if shots:
                obs["any"].append(shots[0][0])
            if during:
                obs["stride"].append(during[0])
            if walking:
                obs["walking"].append(walking[0])
        endpoints = {"any": "anywhere"}
        if not static:
            endpoints["stride"] = "in " + ("Mtac" if method.startswith("tac") else "Mrun")
        if method == "native":
            endpoints["walking"] = "in Mwlk"
        for key, label in endpoints.items():
            action = "cue to first shot " + label
            seq = obs[key]
            cells.append(["H", action, role, "crouched", desc, fps, "server", len(seq), len(ids), *stats(seq), build, command])
        print(method, "excluded", dict(bad), "end", dict(end), "shots", dict(postures),
              {k: (len(v), stats(v)) for k,v in obs.items() if k not in ["MOVE", "assigned", "settled", "restored"]},
              "MOVE", len(obs["MOVE"]), "assigned", len(obs["assigned"]), "settled", sum(obs["settled"]),
              "restored", len(obs["restored"]))


for loaded in (False, True):
    for cap in (30, 60):
        recount(loaded, cap)
with (out / "cells.tsv").open("w") as f:
    csv.writer(f, delimiter="\t", lineterminator="\n").writerows(cells)
