#!/usr/bin/env python3
"""Summarise damage-enabled encounter logs (aa_fight.sqf) by arm and condition.

Usage: fight_summary.py LOG_OR_DIR... [--sites] [--json OUT]

Per west squad (site): ATTACK share, bCombat pulses, fire and hits, casualties, progress, cohesion, exposure and
cover outcomes. Exposure comes from the observer's "x" rows: per west soldier, the best line from any living east
soldier's eyes to the soldier's eyes and to its aim point. Classes per living soldier-second:
  exposed     aim point visible (>= 0.5)
  observing   eyes visible, aim point hidden (protected observation)
  hidden      neither visible
A cover claim arrives when the soldier comes within ARRIVE m of the claimed point within 30 s. Displacement is the
largest distance from the claimed point during the 20 s after arrival (or until the next claim).
"""
import json
import math
import statistics
import sys
from collections import defaultdict
from pathlib import Path

import aa_read

ATTACK = aa_read.ATTACK
ARRIVE = 2.0
EXPOSED = 0.5


def dist(a, b):
    return math.hypot(a[0] - b[0], a[1] - b[1])


def nearest(samples, t):
    best = None
    for ts, st in samples:
        if ts > t + 0.6:
            break
        best = st
    return best


def site_metrics(m, site, meta):
    out = {"site": site, "arm": meta["arm"], "mode": m.mode, "cycle": m.cycle, "cond": meta["cond"]}
    west = sorted(i for (s, i) in m.samples if s == site)
    smp = {i: m.samples[(site, i)] for i in west}
    alive_smp = {i: [(t, st) for t, st in smp[i] if st["alive"]] for i in west}
    n_all = sum(len(v) for v in alive_smp.values())
    out["atk"] = sum(1 for i in west for _, st in alive_smp[i] if st["cmd"] in ATTACK) / max(1, n_all)
    lead = alive_smp.get(0, [])
    out["leadAtk"] = sum(1 for _, st in lead if st["cmd"] in ATTACK) / max(1, len(lead))
    out["everAtk"] = sum(1 for i in west if any(st["cmd"] in ATTACK for _, st in alive_smp[i]))
    pulses = [r for r in m.kind("p") if r[2][0] == site]
    out["pulses"] = len(pulses)
    by = defaultdict(int)
    for r in pulses:
        by[r[3]] += 1
    out["pulseBy"] = dict(by)
    ends = [r for r in m.kind("end") if r[1] == site]
    w_end = [r for r in ends if r[2] == "w"]
    e_end = [r for r in ends if r[2] == "e"]
    out["shots"] = sum(r[5] for r in w_end)
    out["eShots"] = sum(r[5] for r in e_end)
    hits = [r for r in m.kind("hit") if r[2][0] == site]
    out["hitsOnEast"] = sum(1 for r in hits if r[2][1] == "w" and r[3] and r[3][1] == "e")
    out["hitsOnWest"] = sum(1 for r in hits if r[2][1] == "e" and r[3] and r[3][1] == "w")
    out["eastDead"] = sum(1 for r in e_end if not r[4])
    out["westDead"] = sum(1 for r in w_end if not r[4])
    kills = [r for r in m.kind("kill") if r[2] and r[2][0] == site]
    e_kills = sorted(r[1] for r in kills if r[2][1] == "e")
    out["wipe"] = e_kills[-1] if len(e_kills) == len(e_end) and e_end else None
    out["firstEastKill"] = e_kills[0] if e_kills else None
    w_kills = sorted(r[1] for r in kills if r[2][1] == "w")
    out["firstWestLoss"] = w_kills[0] if w_kills else None
    # Progress: northward advance of the squad's living members at the end, and the furthest member.
    starts = {i: smp[i][0][1]["pos"] for i in west if smp[i]}
    last = {i: alive_smp[i][-1][1]["pos"] for i in west if alive_smp[i]}
    adv = [last[i][1] - starts[i][1] for i in last]
    out["advance"] = statistics.mean(adv) if adv else float("nan")
    # Cohesion: mean distance from each living subordinate to the living leader, over the leader's samples.
    coh = []
    for t, st in lead:
        for i in west[1:]:
            s2 = nearest(alive_smp[i], t)
            if s2 is not None and s2["alive"]:
                coh.append(dist(st["pos"], s2["pos"]))
    out["cohesion"] = statistics.mean(coh) if coh else float("nan")
    # Exposure classes and fire by class.
    cls = defaultdict(int)
    fire = defaultdict(int)
    still_exposed = 0
    prev_shots = {}
    xs = [r for r in m.kind("x") if r[2] == site]
    for r in xs:
        t, row = r[1], r[3]
        for i, v in enumerate(row):
            if v == -1 or not isinstance(v, list):
                continue
            eye, body = v
            c = "exposed" if body >= EXPOSED else ("observing" if eye >= EXPOSED else "hidden")
            cls[c] += 1
            st = nearest(smp.get(i, []), t)
            if st is None:
                continue
            if c == "exposed" and st["speed"] < 0.5:
                still_exposed += 1
            sh = st["shots"]
            if i in prev_shots:
                fire[c] += max(0, sh - prev_shots[i])
            prev_shots[i] = sh
    tot = sum(cls.values())
    for c in ("exposed", "observing", "hidden"):
        out[c] = cls[c] / max(1, tot)
        out["fire_" + c] = fire[c]
    out["stillExposed"] = still_exposed / max(1, tot)
    out["fireProtected"] = fire["observing"] / max(1, sum(fire.values()))
    # Cover claims (loaded arms only).
    claims = [r for r in m.kind("claim") if r[2][0] == site and r[2][1] == "w"]
    travel = [r for r in m.kind("tr") if r[2][0] == site and r[2][1] == "w"]
    owner = [r for r in m.kind("o") if r[2][0] == site and r[2][1] == "w"]
    out["claims"] = len(claims)
    out["travelMoveTo"] = sum(1 for r in travel if r[4] == "moveTo")
    out["travelDoMove"] = sum(1 for r in travel if r[4] == "doMove")
    out["hops"] = sum(1 for r in owner if r[3][0] == "cover" and r[3][1] == "moving" and "hop" in str(r[3][2]))
    out["abandoned"] = sum(1 for r in owner if r[3][0] == "cover" and r[3][1] == "abandoned")
    arrived = 0
    atk_move = []
    disp = []
    claim_atk = 0
    for k, r in enumerate(claims):
        t, uid, pos = r[1], r[2], r[3]
        i = uid[2]
        nxt = next((c[1] for c in claims[k + 1:] if c[2] == uid), float("inf"))
        u = [(ts, st) for ts, st in alive_smp.get(i, []) if t <= ts <= min(t + 30, nxt)]
        hit = next((ts for ts, st in u if dist(st["pos"], pos) <= ARRIVE), None)
        moving = [st for ts, st in u if hit is None or ts <= hit]
        if any(st["cmd"] in ATTACK for st in moving):
            claim_atk += 1
        if hit is not None:
            arrived += 1
            after = [st for ts, st in alive_smp.get(i, []) if hit <= ts <= min(hit + 20, nxt)]
            if after:
                disp.append(max(dist(st["pos"], pos) for st in after))
    out["arrived"] = arrived
    out["claimsUnderAtk"] = claim_atk
    out["holdDisp>3"] = sum(1 for d in disp if d > 3)
    out["holdDispMax"] = max(disp) if disp else float("nan")
    reveals = [r for r in m.kind("rv") if r[2][0] == site and r[2][1] == "w"]
    out["reveals"] = len(reveals)
    return out


def claim_records(m, arm):
    """One record per bCombat cover claim by a west soldier: what ran, whether ATTACK was present, the outcome
    bCombat logged, physical arrival, and what happened to the position while bCombat held it."""
    recs = []
    owner = defaultdict(list)
    for r in m.kind("o"):
        if r[2][1] == "w" and r[3][0] == "cover":
            owner[tuple(r[2])].append(r)
    claims = [r for r in m.kind("claim") if r[2][1] == "w"]
    pulses = defaultdict(list)
    for r in m.kind("p"):
        pulses[tuple(r[2])].append(r)
    for k, r in enumerate(claims):
        t, uid, pos = r[1], tuple(r[2]), r[3]
        smp = [(ts, st) for ts, st in m.samples.get((uid[0], uid[2]), []) if st["alive"]]
        nxt = next((c[1] for c in claims[k + 1:] if tuple(c[2]) == uid), float("inf"))
        rows = [o for o in owner[uid] if t - 0.2 <= o[1] < nxt]
        methods = [o[3][2] for o in rows if o[3][1] == "moving"]
        end = next((o for o in rows if o[3][1] in ("holding", "arrived", "abandoned") or
                    (o[3][1] == "released" and o[3][3] == "dead")), None)
        t_end = end[1] if end else min(t + 30, nxt)
        move = [(ts, st) for ts, st in smp if t <= ts <= t_end]
        hit = next((ts for ts, st in smp if t <= ts <= min(t + 30, nxt) and dist(st["pos"], pos) <= ARRIVE), None)
        rec = {"arm": arm, "t": t, "uid": uid, "cmdAtClaim": r[4],
               "atkMove": any(st["cmd"] in ATTACK for _, st in move),
               "hop": any("hop" in str(x) for x in methods), "moveTo": any(x == "moveTo" for x in methods),
               "doMove": any(x == "doMove" for x in methods), "yielded": any(x == "yielded" for x in methods),
               "outcome": "none" if end is None else (end[3][1] + (": " + end[3][3] if end[3][1] == "abandoned" or
                                                                     end[3][1] == "released" else "")),
               "arrived": hit is not None, "tArrive": None if hit is None else hit - t,
               "pulsesMove": sum(1 for p in pulses[uid] if t <= p[1] <= t_end)}
        # The hold: from bCombat's holding row to the next release, abandonment or claim.
        hold = end if end is not None and end[3][1] == "holding" else None
        if hold is not None:
            # By log order, not time: a hold can be released in the frame it began ("anchor too far").
            after = owner[uid][owner[uid].index(hold) + 1:]
            rel = next((o for o in after if o[3][1] in ("released", "abandoned")), None)
            t_rel = min(rel[1] if rel else float("inf"), nxt, hold[1] + 120)
            hs = [(ts, st) for ts, st in smp if hold[1] <= ts <= t_rel]
            rec["holdS"] = (hs[-1][0] - hs[0][0]) if hs else 0
            rec["holdDisp"] = max((dist(st["pos"], pos) for _, st in hs), default=0)
            rec["holdAtk"] = sum(1 for _, st in hs if st["cmd"] in ATTACK) / max(1, len(hs))
            rec["holdRelease"] = rel[3][3] if rel else "window"
            rec["pulsesHold"] = sum(1 for p in pulses[uid] if hold[1] <= p[1] <= t_rel)
            rec["holdShots"] = (hs[-1][1]["shots"] - hs[0][1]["shots"]) if hs else 0
        recs.append(rec)
    return recs


def claims_table(recs):
    by = defaultdict(list)
    for r in recs:
        by[r["arm"]].append(r)
    print("## cover claims (west, all sites)")
    head = ["arm", "claims", "atkAtClaim", "atkInMove", "arrived", "arr|atk", "arr|noAtk", "moveTo", "hopOnly",
            "dragged", "timedOut", "holds", "holdS", "holdDisp>3", "holdAtk>0", "disp>3|atk", "holdShots/min"]
    print("\t".join(head))
    for arm in sorted(by):
        g = by[arm]
        n = len(g)
        atk = [r for r in g if r["atkMove"]]
        no = [r for r in g if not r["atkMove"]]
        holds = [r for r in g if "holdDisp" in r]
        hatk = [r for r in holds if r["holdAtk"] > 0]
        hs = sum(r["holdS"] for r in holds)
        row = [arm, n, f"{sum(r['cmdAtClaim'] in ATTACK for r in g) / max(1, n):.2f}", f"{len(atk) / max(1, n):.2f}",
               f"{sum(r['arrived'] for r in g) / max(1, n):.2f}",
               f"{sum(r['arrived'] for r in atk) / max(1, len(atk)):.2f} ({len(atk)})",
               f"{sum(r['arrived'] for r in no) / max(1, len(no)):.2f} ({len(no)})",
               sum(r["moveTo"] for r in g), sum(r["hop"] and not r["moveTo"] and not r["doMove"] for r in g),
               sum("dragged" in r["outcome"] for r in g), sum("timed out" in r["outcome"] for r in g), len(holds),
               f"{hs / max(1, len(holds)):.1f}",
               f"{sum(r['holdDisp'] > 3 for r in holds) / max(1, len(holds)):.2f}",
               f"{len(hatk) / max(1, len(holds)):.2f}",
               f"{sum(r['holdDisp'] > 3 for r in hatk) / max(1, len(hatk)):.2f} ({len(hatk)})",
               f"{sum(r['holdShots'] for r in holds) / max(1e-9, hs / 60):.1f}"]
        print("\t".join(str(x) for x in row))
    print()
    outs = defaultdict(lambda: defaultdict(int))
    for r in recs:
        outs[r["arm"]][r["outcome"]] += 1
    print("## claim outcomes logged by bCombat")
    for arm in sorted(outs):
        print(arm, "\t", "; ".join(f"{k} {v}" for k, v in sorted(outs[arm].items(), key=lambda kv: -kv[1])))
    print()


CLAIMS = []


def load_sites(paths):
    rows = []
    for m in aa_read.load(paths):
        if not m.case.startswith("fight"):
            continue
        arm0 = m.case.split("_")[1]
        if m.loaded:
            conds = {r[1]: f"{r[3][0]} {'MOVE' if r[3][1] else 'none'}" for r in m.kind("site")}
            for rec in claim_records(m, arm0):
                # The run and site let readers resample claims by site, as the encounter intervals do.
                rec["run"], rec["cond"] = m.path.name, conds.get(rec["uid"][0], "")
                CLAIMS.append(rec)
        for r in m.kind("site"):
            site, base, cond, arm = r[1], r[2], r[3], r[4]
            meta = {"arm": arm if m.loaded else ("native" if arm == "base" else "native_" + arm),
                    "cond": f"{cond[0]} {'MOVE' if cond[1] else 'none'}"}
            rows.append(site_metrics(m, site, meta))
    return rows


COLS = ["n", "atk", "leadAtk", "pulses", "shots", "hitsOnEast", "hitsOnWest", "eastDead", "westDead", "advance",
        "cohesion", "exposed", "observing", "stillExposed", "fireProtected", "claims", "arrived", "claimsUnderAtk",
        "holdDisp>3", "travelMoveTo", "hops"]


def fmt(v):
    if isinstance(v, float):
        if math.isnan(v):
            return "-"
        return f"{v:.2f}" if abs(v) < 10 else f"{v:.0f}"
    return str(v)


def aggregate(rows, key):
    groups = defaultdict(list)
    for r in rows:
        groups[key(r)].append(r)
    out = []
    for k in sorted(groups):
        g = groups[k]
        agg = {"n": len(g)}
        for c in COLS[1:]:
            vals = [r[c] for r in g if isinstance(r[c], (int, float)) and not (isinstance(r[c], float) and math.isnan(r[c]))]
            agg[c] = statistics.mean(vals) if vals else float("nan")
        wipes = [r["wipe"] for r in g if r["wipe"] is not None]
        agg["wipes"] = f"{len(wipes)}/{len(g)}"
        out.append((k, agg))
    return out


def main(argv):
    paths = [a for a in argv if not a.startswith("--")]
    rows = load_sites(paths)
    if "--json" in argv:
        Path(argv[argv.index("--json") + 1]).write_text(json.dumps(rows, indent=1))
    if "--sites" in argv:
        head = ["arm", "cycle", "site", "cond"] + COLS[1:] + ["wipe"]
        print("\t".join(head))
        for r in sorted(rows, key=lambda r: (r["arm"], r["cond"], r["cycle"], r["site"])):
            print("\t".join(fmt(r[c]) for c in ["arm", "cycle", "site", "cond"] + COLS[1:] + ["wipe"]))
        print()
    if CLAIMS:
        claims_table(CLAIMS)
    for title, key in (("arm x condition", lambda r: (r["arm"], r["cond"])), ("arm", lambda r: (r["arm"],))):
        print(f"## {title}")
        print("\t".join(["group"] + COLS + ["wipes"]))
        for k, agg in aggregate(rows, key):
            print("\t".join([" ".join(k)] + [fmt(agg[c]) for c in COLS] + [agg["wipes"]]))
        print()
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
