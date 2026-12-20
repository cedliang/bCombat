#!/usr/bin/env python3
"""Markdown tables for the report, straight from the logs.

Usage: tables.py TMPDIR

TMPDIR is tmp/attack_authority_claude. Reads incid/, incid3/ (incidence), mech/ and pilot/ (mechanisms), fight/ and
fight_aa/ (encounters). Intervals are 95% percentile bootstraps over sites (10,000 resamples, seed 913 for each
estimate, so an interval does not depend on what was computed before it), sites resampled within each condition so
every resample keeps the condition mix. Sites in one mission share a server.
"""
import random
import statistics
import sys
from collections import defaultdict
from pathlib import Path

import aa_read
import fight_summary as fs
import incid_summary as ins
import stages

ATTACK = aa_read.ATTACK
SEED = 913
B = 10000


def logs(d):
    return sorted(Path(d).glob("*.rpt")) if Path(d).is_dir() else []


def ci(groups, stat):
    """groups: list of per-condition lists. stat: function of the pooled list."""
    pooled = [x for g in groups for x in g]
    if not pooled:
        return float("nan"), float("nan"), float("nan")
    est = stat(pooled)
    rng = random.Random(SEED)
    reps = []
    for _ in range(B):
        sample = [rng.choice(g) for g in groups if g for _ in g]
        reps.append(stat(sample))
    reps.sort()
    return est, reps[int(0.025 * B)], reps[int(0.975 * B) - 1]


def diff_ci(a_groups, b_groups, stat):
    est = stat([x for g in a_groups for x in g]) - stat([x for g in b_groups for x in g])
    rng = random.Random(SEED)
    reps = []
    for _ in range(B):
        sa = [rng.choice(g) for g in a_groups if g for _ in g]
        sb = [rng.choice(g) for g in b_groups if g for _ in g]
        reps.append(stat(sa) - stat(sb))
    reps.sort()
    return est, reps[int(0.025 * B)], reps[int(0.975 * B) - 1]


def f2(x):
    return "–" if x != x else f"{x:.2f}"


def incidence(tmp):
    agg = defaultdict(list)
    for d in ("incid", "incid3"):
        for m in aa_read.load(logs(tmp / d)):
            arm = m.mode if "_" not in m.case else m.mode + ":" + m.case.split("_", 1)[1]
            for r in m.kind("site"):
                site, base, cond = r[1], r[2], tuple(r[3])
                agg[(arm, cond)].append(ins.site_metrics(m, site, cond, base))
    arms = ["native", "detail", "noReveal", "excluded", "detail:notgt"]
    arms = [a for a in arms if any(k[0] == a for k in agg)]
    conds = sorted({k[1] for k in agg}, key=lambda c: (c[0] != "YELLOW", not c[1], c[2], c[3]))
    print("| Condition | " + " | ".join(arms) + " |")
    print("| --- | " + " | ".join("---:" for _ in arms) + " |")
    for c in conds:
        label = f"{c[0]}, enableAttack {'on' if c[1] else 'off'}, {'MOVE waypoint' if c[2] else 'no waypoint'}{', AWARE lock' if c[3] else ''}"
        cells = []
        for a in arms:
            rows = agg.get((a, c), [])
            if not rows:
                cells.append("")
                continue
            sub = statistics.mean(r["sub"] for r in rows)
            lead = statistics.mean(r["lead"] for r in rows)
            anyatk = sum(1 for r in rows if r["ever"] > 0 or r["lead"] > 0)
            shots = sum(1 for r in rows if r["shots"] > 0)
            cells.append(f"{sub:.2f} / {lead:.2f} ({anyatk}/{len(rows)}, fire {shots})")
        print(f"| {label} | " + " | ".join(cells) + " |")
    print()
    print("Cells: subordinate / leader share of samples in ATTACK, (sites with any ATTACK / sites, sites where the west squad fired).")
    print()


MECH_LABELS = {
    "none_doMove": "`doMove` alone", "none_moveTo": "`moveTo` alone", "none_none": "nothing (control)",
    "c_none_stay": "nothing (control, 30 s)", "d_none": "nothing (control, 30 s)",
    "grp_noAttack": "group `enableAttack false`", "unit_yellow": "unit mode YELLOW for 9 s",
    "unit_green": "unit mode GREEN for 9 s", "unit_blue": "unit mode BLUE for 9 s",
    "c_hold3_stay": "unit mode BLUE for 3 s, no command", "c_white_pulse": "unit mode WHITE for one frame",
    "d_none_grpYellow": "group mode YELLOW at +3 s", "target_off": "`disableAI` TARGET and AUTOTARGET",
    "follow": "`doFollow`", "stop": "`doStop`", "aware": "AWARE and `disableAI` AUTOCOMBAT",
    "fsm_off": "`disableAI` FSM", "tgt_null": "`doTarget objNull`", "cmd_stop": "`commandStop`",
    "cmd_follow": "`commandFollow`", "join_temp": "join a temporary group and back",
    "blue_pulse": "BLUE for one frame", "blue_pulse_follow": "BLUE for one frame and `doFollow`",
    "c_pulse_stay": "BLUE for one frame, no command (30 s)", "d_pulse_stay": "BLUE for one frame, no command (30 s)",
    "c_pulse_moveTo": "BLUE for one frame, `moveTo` at +1 s",
    "c_hidden_pulse": "`doMove` under ATTACK, then BLUE for one frame",
    "d_hidden_pulse": "`doMove` under ATTACK, then BLUE for one frame",
    "c_hidden_none": "`doMove` under ATTACK alone",
    "d_pulse_doMove": "BLUE for one frame with a same-frame `doMove`",
    "d_pulse_doMove_far": "BLUE for one frame with a same-frame `doMove` 40 m away",
    "d_pulse_watch": "BLUE for one frame at every ATTACK onset for 30 s",
    "d_pulse_grpYellow": "BLUE for one frame, group YELLOW at +3 s", "d_leader_pulse": "BLUE for one frame on the leader",
    "c_prior_none": "`doStop` before contact", "c_prior_pulse": "`doStop` before contact, then BLUE for one frame",
}


def mechanisms(tmp):
    import mech_summary as ms
    paths = logs(tmp / "mech") + logs(tmp / "pilot")
    rows = defaultdict(list)
    for m in aa_read.load(paths):
        if not m.case.startswith("mech_rel"):
            continue
        head, out = ms.rel(m, False)
        for r in out:
            if len(r) < 5:
                rows[r[2]].append(None)
                continue
            d = dict(zip(head, r))
            d["mode"] = m.mode
            rows[d["plan"]].append(d)
    print("| Intervention on an established ATTACK | Runs | Ended within 9 s | ATTACK back (s after) | Shots in next 9 s | Knowledge kept |")
    print("| --- | ---: | ---: | --- | --- | ---: |")
    for plan in sorted(rows, key=lambda p: (-sum(1 for d in rows[p] if d and float(d["atk_on"]) < 0.2), p)):
        ds = [d for d in rows[plan] if d]
        n_q = len(rows[plan]) - len(ds)
        ended = sum(1 for d in ds if float(d["atk_on"]) < 0.2)
        back = ", ".join(d["atkBack"] for d in ds if float(d["atk_on"]) < 0.2) or "–"
        shots = ", ".join(str(d["shots_on"]) for d in ds)
        know = sum(1 for d in ds if float(d["know"]) >= 0.9)
        modes = {d["mode"] for d in ds}
        note = "" if modes <= {"native"} else " (incl. bCombat)"
        label = MECH_LABELS.get(plan, plan)
        print(f"| {label} (`{plan}`){note} | {len(ds)}{f' (+{n_q} unqualified)' if n_q else ''} | {ended} | {back} | {shots} | {know}/{len(ds)} |")
    print()
    print("Cases named without a `c_` or `d_` prefix, other than `none_none`, also order a `doMove` to a point about 20 m to the side of "
          "the soldier 1 s after the intervention (`moveTo` for `none_moveTo`). Their intervention is undone at 9 s and "
          "they are observed for 18 s. `c_` and `d_` cases issue no other command unless named and are observed for 30 s. "
          "\"Ended\": under 20 % of the samples from 0.3 s to 9 s in ATTACK. \"ATTACK back\": seconds from the "
          "intervention to the first ATTACK sample from 1.5 s on, for the runs where it ended; `-` = none by the end of "
          "the observation. \"Knowledge kept\": the soldier's knowledge of the contact stayed at 1.5 or more in at least "
          "90 % of the samples over the next 9 s. \"Unqualified\": the subject never held ATTACK for 1 s.")
    print()


STAGES = [
    ("1. Chosen", [("requests", "cover requests"), ("atk at claim", "… with ATTACK as the soldier's command")]),
    ("2. Permitted", [("claims", "launched (claimed)")]),
    ("3. Command issued", [("issued: doMove", "`doMove`"), ("issued: moveTo", "`moveTo` (beside the ATTACK)"),
                           ("issued: direct hop", "direct hop"), ("issued: ATTACK released first", "ATTACK ended first"),
                           ("issued: yielded to a buried order", "nothing: a buried order surfaced")]),
    ("4. Arma's report", [("dest named cover", "`expectedDestination` named the point"),
                          ("dest named, not arrived", "… and the soldier did not arrive"),
                          ("dest named, not arrived, atk", "… with ATTACK during the move")]),
    ("5. Body", [("arrived", "within 2 m of the point inside 30 s"), ("atk starts in move", "ATTACK began during the move")]),
    ("6. Tactical result", [("holds", "holds"), ("hold: atk at start", "ATTACK at the hold's start"),
                            ("hold: atk starts", "ATTACK began during the hold"),
                            ("hold: displaced >3 m", "displaced > 3 m from the point"),
                            ("hold: displaced >3 m with atk", "… with ATTACK during the hold"),
                            ("after release: atk within 20 s", "ATTACK within 20 s after the hold")]),
]
RELEASES = ["threat lost", "max hold reached", "order resumed", "covered", "STOP replaced by MOVE", "dead",
            "anchor too far", "window"]


def stage_table(out):
    arms = [a for a in LOADED if a in out]
    print("| Stage | Measure | " + " | ".join(arms) + " |")
    print("| --- | --- | " + " | ".join("---:" for _ in arms) + " |")
    for stage, rows in STAGES:
        for i, (key, label) in enumerate(rows):
            print(f"| {stage if i == 0 else ''} | {label} | " + " | ".join(str(out[a][key]) for a in arms) + " |")
    print()
    print("Why the holds ended (bCombat's release reason; `window` = still holding at the end of the run or 120 s):")
    print()
    print("| Reason | " + " | ".join(arms) + " |")
    print("| --- | " + " | ".join("---:" for _ in arms) + " |")
    other = {a: out[a]["holds"] - sum(out[a]["hold: release " + r] for r in RELEASES) for a in arms}
    for r in RELEASES:
        print(f"| {r} | " + " | ".join(str(out[a]["hold: release " + r]) for a in arms) + " |")
    print("| other | " + " | ".join(str(other[a]) for a in arms) + " |")
    print()
    print("Arrivals by how the soldier travelled (arrived / claims; a hop can be followed by a walk):")
    print()
    print("| Travel | ATTACK at the claim | " + " | ".join(arms) + " |")
    print("| --- | --- | " + " | ".join("---:" for _ in arms) + " |")
    for how in ["hop only", "hop, then a walk", "`doMove`", "`moveTo`"]:
        for side, label in [("atk", "yes"), ("clear", "no")]:
            cells = [f"{out[a][f'method {how} {side} arrived']}/{out[a][f'method {how} {side}']}"
                     if out[a][f"method {how} {side}"] else "–" for a in arms]
            if any(c != "–" for c in cells):
                print(f"| {how} | {label} | " + " | ".join(cells) + " |")
    print()


def encounter_sites(tmp, dirs=("fight",)):
    rows = []
    fs.CLAIMS.clear()
    for d in dirs:
        rows += fs.load_sites(logs(tmp / d))
    return rows


def encounter_block(by, arms, metrics, wipes):
    print("| Arm | Sites | " + " | ".join(m[1] for m in metrics) + (" | East wiped |" if wipes else " |"))
    print("| --- | ---: | " + " | ".join("---:" for _ in metrics) + (" | ---: |" if wipes else " |"))
    for a in arms:
        groups = list(by[a].values())
        cells = []
        for key, _ in metrics:
            vals = [[r[key] for r in g if r[key] == r[key]] for g in groups]
            est, lo, hi = ci(vals, statistics.mean)
            cells.append(f"{est:.2f} [{lo:.2f}, {hi:.2f}]" if abs(est) < 10 else f"{est:.0f} [{lo:.0f}, {hi:.0f}]")
        n = sum(len(g) for g in groups)
        tail = ""
        if wipes:
            tail = f" | {sum(1 for g in groups for r in g if r['wipe'] is not None)}/{n}"
        print(f"| {a} | {n} | " + " | ".join(cells) + tail + " |")
    print()
    print("Differences from the loaded baseline (arm minus base, same conditions):")
    print()
    print("| Arm | " + " | ".join(m[1] for m in metrics) + " |")
    print("| --- | " + " | ".join("---:" for _ in metrics) + " |")
    pairs = [(a, "base", a) for a in arms if a not in ("base", "native", "native_noatk")]
    if "native_noatk" in by and "native" in by:
        pairs.append(("native_noatk", "native", "native_noatk − native"))
    for a, b, label in pairs:
        cells = []
        for key, _ in metrics:
            ga = [[r[key] for r in by[a][c] if r[key] == r[key]] for c in sorted(by[a])]
            gb = [[r[key] for r in by[b][c] if r[key] == r[key]] for c in sorted(by[a])]
            est, lo, hi = diff_ci(ga, gb, statistics.mean)
            cells.append(f"{est:+.2f} [{lo:+.2f}, {hi:+.2f}]" if abs(est) < 10 else f"{est:+.0f} [{lo:+.0f}, {hi:+.0f}]")
        print(f"| {label} | " + " | ".join(cells) + " |")
    print()


def cluster_share(recs, den, num):
    """Share of records passing den that also pass num, with a 95% bootstrap interval that resamples sites (all
    claims of one site together) within each condition. Returns (share, low, high, denominator)."""
    by = defaultdict(lambda: defaultdict(list))
    for r in recs:
        by[r["cond"]][(r["run"], r["uid"][0])].append(r)
    groups = [list(d.values()) for d in by.values()]

    def stat(clusters):
        d = [r for c in clusters for r in c if den(r)]
        return sum(1 for r in d if num(r)) / len(d) if d else float("nan")

    pooled = [c for g in groups for c in g]
    est = stat(pooled)
    rng = random.Random(SEED)
    reps = sorted(x for x in (stat([rng.choice(g) for g in groups for _ in g]) for _ in range(B)) if x == x)
    n = sum(1 for c in pooled for r in c if den(r))
    if not reps:
        return est, float("nan"), float("nan"), n
    return est, reps[int(0.025 * len(reps))], reps[int(0.975 * len(reps)) - 1], n


# Movement authority per cover claim: (label, denominator, numerator).
AUTHORITY = [
    ("Arrived at the claimed point", lambda r: True, lambda r: r["arrived"]),
    ("Arrived, when ATTACK ran during the move", lambda r: r["atkMove"], lambda r: r["arrived"]),
    ("Abandoned as \"order replaced\"", lambda r: True, lambda r: r["outcome"] == "abandoned: order replaced"),
    ("Holds with ATTACK in them", lambda r: "holdS" in r, lambda r: r["holdAtk"] > 0),
    ("Holds displaced > 3 m", lambda r: "holdS" in r, lambda r: r["holdDisp"] > 3),
]
LOADED = ["base", "noatk", "pulse", "commit", "lease", "proto"]


def authority(tmp):
    encounter_sites(tmp)
    by = defaultdict(list)
    for r in fs.CLAIMS:
        by[r["arm"]].append(r)
    arms = [a for a in LOADED if a in by]
    print("| Arm | " + " | ".join(a[0] for a in AUTHORITY) + " |")
    print("| --- | " + " | ".join("---:" for _ in AUTHORITY) + " |")
    for a in arms:
        cells = []
        for _, den, num in AUTHORITY:
            est, lo, hi, n = cluster_share(by[a], den, num)
            cells.append(f"{est:.2f} [{lo:.2f}, {hi:.2f}] (n {n})")
        print(f"| {a} | " + " | ".join(cells) + " |")
    print()
    print("Shares with 95% intervals resampling sites within each condition; n is the denominator (claims, claims "
          "with ATTACK during the move, or holds).")


def encounters(tmp):
    rows = encounter_sites(tmp)
    by = defaultdict(lambda: defaultdict(list))
    for r in rows:
        by[r["arm"]][r["cond"]].append(r)
    order = ["native", "native_noatk", "base", "noatk", "pulse", "commit", "lease", "proto"]
    arms = [a for a in order if a in by]
    blocks = [
        [("atk", "ATTACK share"), ("shots", "West shots"), ("eastDead", "East killed (of 4)"),
         ("westDead", "West killed (of 6)"), ("exposed", "Exposed share"), ("advance", "Advance (m)"),
         ("cohesion", "Spread from leader (m)")],
        [("hitsOnEast", "Hits on east"), ("hitsOnWest", "Hits on west"), ("stillExposed", "Exposed and still"),
         ("observing", "Observing, body hidden"), ("fireProtected", "Shots fired while body hidden"),
         ("claims", "Cover claims"), ("arrived", "Arrivals at the claimed point")],
    ]
    for bi, metrics in enumerate(blocks):
        encounter_block(by, arms, metrics, wipes=bi == 0)
    # By condition, the arms side by side on two outcomes.
    conds = sorted({c for a in arms for c in by[a]})
    for key, name in (("eastDead", "East killed"), ("shots", "West shots"), ("atk", "ATTACK share")):
        print(f"{name} by condition (mean over sites, n):")
        print()
        print("| Condition | " + " | ".join(arms) + " |")
        print("| --- | " + " | ".join("---:" for _ in arms) + " |")
        for c in conds:
            cells = []
            for a in arms:
                g = by[a].get(c, [])
                cells.append(f"{statistics.mean(r[key] for r in g):.2f} ({len(g)})" if g and abs(statistics.mean(r[key] for r in g)) < 10
                             else (f"{statistics.mean(r[key] for r in g):.0f} ({len(g)})" if g else ""))
            print(f"| {c} | " + " | ".join(cells) + " |")
        print()
    return rows


def claims(tmp):
    encounter_sites(tmp)
    recs = list(fs.CLAIMS)
    by = defaultdict(list)
    for r in recs:
        by[r["arm"]].append(r)
    order = LOADED
    print("| Arm | Claims | ATTACK at claim | Arrived | Arrived, ATTACK during move | Arrived, no ATTACK | `moveTo` legs | Abandoned: order replaced | Holds | Holds with ATTACK | Displaced > 3 m in hold | … of those with ATTACK |")
    print("| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |")
    for a in [x for x in order if x in by]:
        g = by[a]
        n = len(g)
        atk = [r for r in g if r["atkMove"]]
        no = [r for r in g if not r["atkMove"]]
        holds = [r for r in g if "holdDisp" in r]
        hatk = [r for r in holds if r["holdAtk"] > 0]
        disp = [r for r in holds if r["holdDisp"] > 3]
        print(f"| {a} | {n} | {sum(r['cmdAtClaim'] in ATTACK for r in g)} | {sum(r['arrived'] for r in g)} ({sum(r['arrived'] for r in g) / n:.0%}) | "
              f"{sum(r['arrived'] for r in atk)}/{len(atk)} | {sum(r['arrived'] for r in no)}/{len(no)} | {sum(r['moveTo'] for r in g)} | "
              f"{sum('order replaced' in r['outcome'] for r in g)} | {len(holds)} | {len(hatk)} | {len(disp)} | {sum(1 for r in disp if r['holdAtk'] > 0)} |")
    print()


def noise(tmp):
    a = encounter_sites(tmp, ("fight_aa",))
    b = [r for r in encounter_sites(tmp) if r["arm"] == "base" and r["cycle"] in {x["cycle"] for x in a}]
    if not a:
        return
    print("Same-build repeat (base, same cycles; repeat minus original):")
    print()
    labels = {"atk": "ATTACK share", "shots": "west shots", "eastDead": "east killed", "westDead": "west killed",
              "exposed": "exposed share", "advance": "advance (m)"}
    for key in labels:
        ga = defaultdict(list)
        gb = defaultdict(list)
        for r in a:
            ga[r["cond"]].append(r[key])
        for r in b:
            gb[r["cond"]].append(r[key])
        conds = sorted(set(ga) & set(gb))
        est, lo, hi = diff_ci([ga[c] for c in conds], [gb[c] for c in conds], statistics.mean)
        print(f"- {labels[key]}: {est:+.2f} [{lo:+.2f}, {hi:+.2f}] (n {len(a)} vs {len(b)})")
    print()


def main(argv):
    tmp = Path(argv[0])
    which = argv[1:] or ["incidence", "mechanisms", "encounters", "claims", "authority", "noise", "stages"]
    for w in which:
        print(f"### {w}\n")
        if w == "stages":
            stage_table(stages.main([str(p) for p in logs(tmp / "fight")]))
        else:
            globals()[w](tmp)


if __name__ == "__main__":
    main(sys.argv[1:])
