#!/usr/bin/env python3
"""Where ATTACK meets a bCombat cover claim, by stage, on loaded encounter logs (aa_fight.sqf).

Usage: stages.py LOG_OR_DIR...

For each west claim: ATTACK already running at the claim; ATTACK starting during the move; during the hold
(bCombat's holding row to its release); and in the 20 s after release. For the move it also compares what Arma
reported (expectedDestination within 2 m of the claimed point) with what happened (arrival within 2 m).
"""
import sys
from collections import defaultdict

import aa_read
from fight_summary import ATTACK, ARRIVE, claim_records, dist


def main(paths):
    out = defaultdict(lambda: defaultdict(int))
    for m in aa_read.load(paths):
        if not m.case.startswith("fight") or not m.loaded:
            continue
        arm = m.case.split("_")[1]
        owner = defaultdict(list)
        for r in m.kind("o"):
            if r[2][1] == "w" and r[3][0] == "cover":
                owner[tuple(r[2])].append(r)
                out[arm]["requests"] += r[3][1] == "requested"
        for rec in claim_records(m, arm):
            o = out[arm]
            o["issued: doMove"] += rec["doMove"]
            o["issued: moveTo"] += rec["moveTo"]
            o["issued: direct hop"] += rec["hop"]
            o["issued: yielded to a buried order"] += rec["yielded"]
            o["issued: ATTACK released first"] += rec["pulsesMove"] > 0
            how = ("hop only" if not (rec["doMove"] or rec["moveTo"]) else "hop, then a walk") if rec["hop"] else (
                "`moveTo`" if rec["moveTo"] else "`doMove`" if rec["doMove"] else "none")
            side = "atk" if rec["cmdAtClaim"] in ATTACK else "clear"
            o[f"method {how} {side}"] += 1
            o[f"method {how} {side} arrived"] += rec["arrived"]
            uid = rec["uid"]
            smp = [(t, st) for t, st in m.samples.get((uid[0], uid[2]), []) if st["alive"]]
            claim = next(r for r in m.kind("claim") if tuple(r[2]) == uid and r[1] == rec["t"])
            pos = claim[3]
            o["claims"] += 1
            at_claim = rec["cmdAtClaim"] in ATTACK
            o["atk at claim"] += at_claim
            started = rec["atkMove"] and not at_claim
            o["atk starts in move"] += started
            # Arma's report during the move: did expectedDestination name the cover?
            t_end = rec["t"] + (rec["tArrive"] if rec["arrived"] else 30)
            mv = [st for t, st in smp if rec["t"] <= t <= t_end]
            named = any(dist(st["dest"], pos) <= ARRIVE for st in mv)
            o["dest named cover"] += named
            o["dest named, not arrived"] += named and not rec["arrived"]
            o["dest named, not arrived, atk"] += named and not rec["arrived"] and rec["atkMove"]
            o["arrived"] += rec["arrived"]
            if "holdDisp" in rec:
                o["holds"] += 1
                hold_row = next(r for r in owner[uid] if r[1] >= rec["t"] and r[3][1] == "holding")
                hs = [(t, st) for t, st in smp if hold_row[1] <= t <= hold_row[1] + rec["holdS"]]
                at_start = bool(hs) and hs[0][1]["cmd"] in ATTACK
                o["hold: atk at start"] += at_start
                o["hold: atk starts"] += (rec["holdAtk"] > 0 and not at_start)
                o["hold: displaced >3 m"] += rec["holdDisp"] > 3
                o["hold: displaced >3 m with atk"] += rec["holdDisp"] > 3 and rec["holdAtk"] > 0
                rel = rec["holdRelease"]
                o["hold: release " + rel] += 1
                after = [st for t, st in smp if hold_row[1] + rec["holdS"] < t <= hold_row[1] + rec["holdS"] + 20]
                o["after release: atk within 20 s"] += any(st["cmd"] in ATTACK for st in after)
    return out


def show(out):
    keys = sorted({k for o in out.values() for k in o}, key=lambda k: (not k.startswith(("claims", "atk", "dest", "arrived")), k))
    arms = sorted(out)
    print("\t".join(["measure"] + arms))
    for k in keys:
        print("\t".join([k] + [str(out[a][k]) for a in arms]))


if __name__ == "__main__":
    show(main(sys.argv[1:]))
