"""Analyzer for Part 3 native posture, AdjustL/R, vertical peek and small-step probes.

Supports both:
  - posture_neutral (20 Hz stationary/neutral pose, eye-vs-feet displacement, drift,
    multi-cycle accumulation, doMove interruption, PATH/MOVE/doStop locks)
  - posture_combat  (10 Hz combat challenge behind full and raised walls: personal
    targetKnowledge lastSeen updates, eye visibility, actual shots past cover,
    cover hold & mission lock behaviour, post-action doMove interruption)
"""
from __future__ import annotations

import argparse
from collections import defaultdict
import csv
import json
from math import hypot
from pathlib import Path
from statistics import mean, median
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from launch import validate_rpt  # noqa: E402


def iter_rpts(inputs: list[Path]) -> list[Path]:
    out: list[Path] = []
    for root in inputs:
        if root.is_file() and root.suffix == ".rpt":
            out.append(root)
        elif root.is_dir():
            out.extend(sorted(root.rglob("*.rpt")))
    return out


def write_csv(path: Path, rows: list[dict]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    if not rows:
        path.write_text("")
        return
    keys = list(rows[0].keys())
    with path.open("w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=keys)
        w.writeheader()
        w.writerows(rows)


def _r3(x: float | None) -> float | str:
    return "" if x is None else round(x, 3)


def analyze_neutral_rpt(rpt: Path) -> list[dict]:
    meta, records = validate_rpt(rpt)
    if meta["panel"] != "posture_neutral":
        return []
    lanes = {}
    inits = {}
    poses = defaultdict(list)
    evs = defaultdict(list)
    for rec in records:
        k = rec[0]
        if k == "lane":
            lanes[rec[1]] = rec
        elif k == "laneInit":
            inits[rec[1]] = rec
        elif k == "pose":
            poses[rec[1]].append(rec)
        elif k == "ev":
            evs[rec[1]].append(rec)

    rows = []
    for lid, lane in sorted(lanes.items()):
        # lane: ["lane", id, label, initPos, lock, method, arg, evKind]
        label = lane[2]
        init_pos = lane[3]
        lock = lane[4]
        method = lane[5]
        arg = lane[6]
        ev_kind = lane[7]
        ps = poses[lid]
        if not ps:
            continue
        # pose: ["pose", id, step, t, stance, unitPos, anim, lean, dir, spd, disp, eyeLoc, eyeWld, cmd, ready]
        base_ps = [p for p in ps if p[3] < 0.48]
        if not base_ps:
            base_ps = [ps[0]]
        b_eye_loc = [mean(p[11][i] for p in base_ps) for i in range(3)]
        b_eye_wld = [mean(p[12][i] for p in base_ps) for i in range(3)]
        b_dir = base_ps[-1][8]

        # Active window: between 0.50 s and first restore/domove event (or 3.5 s / end).
        ev_ts = [e[3] for e in evs[lid] if e[4] != "start"]
        act_end = ev_ts[0] if ev_ts else ps[-1][3]
        act_ps = [p for p in ps if 0.50 <= p[3] <= act_end]
        if not act_ps:
            act_ps = ps

        # Peak displacement during active window
        peak_eye_loc_x = max(act_ps, key=lambda p: abs(p[11][0] - b_eye_loc[0]))[11][0] - b_eye_loc[0]
        peak_eye_loc_z = max(act_ps, key=lambda p: abs(p[11][2] - b_eye_loc[2]))[11][2] - b_eye_loc[2]
        peak_eye_wld_x = max(act_ps, key=lambda p: abs(p[12][0] - b_eye_wld[0]))[12][0] - b_eye_wld[0]
        peak_eye_wld_z = max(act_ps, key=lambda p: abs(p[12][2] - b_eye_wld[2]))[12][2] - b_eye_wld[2]
        peak_feet_act = max(hypot(p[10][0], p[10][1]) for p in act_ps)
        peak_feet_x_act = max(act_ps, key=lambda p: abs(p[10][0]))[10][0]
        peak_lean = max(abs(p[7]) for p in act_ps)
        peak_spd_act = max(p[9] for p in act_ps)

        # Settled state right before event (last 0.5 s of active window)
        pre_ps = [p for p in act_ps if p[3] >= max(0.5, act_end - 0.5)]
        if not pre_ps:
            pre_ps = [act_ps[-1]]
        set_eye_loc_x = pre_ps[-1][11][0] - b_eye_loc[0]
        set_eye_loc_z = pre_ps[-1][11][2] - b_eye_loc[2]
        set_eye_wld_x = pre_ps[-1][12][0] - b_eye_wld[0]
        set_eye_wld_z = pre_ps[-1][12][2] - b_eye_wld[2]
        set_feet_x = pre_ps[-1][10][0]
        set_feet_2d = hypot(pre_ps[-1][10][0], pre_ps[-1][10][1])
        act_anim = pre_ps[-1][6]
        act_stance = pre_ps[-1][4]

        # End state (last frame at ~14 s)
        end_p = ps[-1]
        end_feet_x = end_p[10][0]
        end_feet_y = end_p[10][1]
        end_feet_2d = hypot(end_feet_x, end_feet_y)
        end_eye_loc_x = end_p[11][0] - b_eye_loc[0]
        end_eye_wld_x = end_p[12][0] - b_eye_wld[0]
        end_anim = end_p[6]
        end_stance = end_p[4]
        end_cmd = end_p[13]
        end_ready = int(bool(end_p[14]))
        end_dir_diff = ((end_p[8] - b_dir + 180) % 360) - 180

        # For domove interruption cases, measure post-event travel & whether unit broke out of Aadj.
        post_move_dist = ""
        domove_moved = ""
        domove_broke_anim = ""
        domove_t_move = ""
        if ev_kind == "domove" and ev_ts:
            t_mv = ev_ts[0]
            post_ps = [p for p in ps if p[3] >= t_mv]
            if post_ps:
                p0 = post_ps[0][10]
                post_move_dist = round(hypot(end_p[10][0] - p0[0], end_p[10][1] - p0[1]), 3)
                domove_moved = int(post_move_dist >= 2.0)
                domove_broke_anim = int(not end_anim.lower().startswith("aadj"))
                first_mv = next(
                    (p[3] - t_mv for p in post_ps
                     if hypot(p[10][0] - p0[0], p[10][1] - p0[1]) >= 0.5),
                    None,
                )
                domove_t_move = _r3(first_mv)

        # For cycle3, record foot drift after cycle 1, cycle 2, cycle 3.
        cyc_drifts = []
        if ev_kind == "cycle3":
            for t_chk in (4.8, 8.8, 13.8):
                near = [p for p in ps if p[3] <= t_chk]
                if near:
                    cyc_drifts.append(round(hypot(near[-1][10][0], near[-1][10][1]), 3))

        rows.append(dict(
            run=meta["run"], mode=meta["mode"], seed=meta["seed"],
            lane=lid, label=label, init_pos=init_pos, lock=lock,
            method=method, arg=arg, ev_kind=ev_kind,
            act_stance=act_stance, act_anim=act_anim,
            set_eye_loc_x=_r3(set_eye_loc_x), set_eye_loc_z=_r3(set_eye_loc_z),
            set_eye_wld_x=_r3(set_eye_wld_x), set_eye_wld_z=_r3(set_eye_wld_z),
            set_feet_x=_r3(set_feet_x), set_feet_2d=_r3(set_feet_2d),
            peak_eye_loc_x=_r3(peak_eye_loc_x), peak_eye_wld_x=_r3(peak_eye_wld_x),
            peak_feet_act=_r3(peak_feet_act), peak_lean=_r3(peak_lean),
            peak_spd_act=_r3(peak_spd_act),
            end_stance=end_stance, end_anim=end_anim, end_cmd=end_cmd, end_ready=end_ready,
            end_feet_x=_r3(end_feet_x), end_feet_2d=_r3(end_feet_2d),
            end_eye_loc_x=_r3(end_eye_loc_x), end_eye_wld_x=_r3(end_eye_wld_x),
            end_dir_diff=_r3(end_dir_diff),
            post_move_dist=post_move_dist, domove_moved=domove_moved,
            domove_broke_anim=domove_broke_anim, domove_t_move=domove_t_move,
            cyc_drifts=json.dumps(cyc_drifts) if cyc_drifts else "",
        ))
    return rows


def analyze_combat_rpt(rpt: Path) -> list[dict]:
    meta, records = validate_rpt(rpt)
    if meta["panel"] != "posture_combat":
        return []
    lanes = {}
    starts = {}
    obs_by = defaultdict(list)
    shots_by = defaultdict(list)
    evs_by = defaultdict(list)
    eps = {}
    for rec in records:
        k = rec[0]
        if k == "lane":
            lanes[rec[1]] = rec
        elif k == "laneStart":
            starts[rec[1]] = rec
        elif k == "obs":
            obs_by[rec[1]].append(rec)
        elif k == "shot":
            shots_by[rec[1]].append(rec)
        elif k == "actEv":
            evs_by[rec[1]].append(rec)
        elif k == "endpoint":
            eps[rec[1]] = rec

    rows = []
    for lid, lane in sorted(lanes.items()):
        # lane: ["lane", id, label, wClass, sRel, setup, act]
        label = lane[2]
        wclass = lane[3]
        srel = lane[4]
        setup = lane[5]
        act = lane[6]
        os_ = obs_by[lid]
        shs = [s for s in shots_by[lid] if not s[3]]
        if not os_:
            continue

        # Baseline window: 0..2.9 s
        base = [o for o in os_ if o[3] < 2.95]
        # Peek window: 3.0..13.95 s (before restore at 14 s and mission doMove at 17 s)
        peek = [o for o in os_ if 3.0 <= o[3] < 13.95]
        # Restore window: 14.0..16.95 s
        rest = [o for o in os_ if 14.0 <= o[3] < 16.95]
        # Order/mobility window: 17.0..24.0 s
        ordw = [o for o in os_ if o[3] >= 17.0]

        base_x = base[-1][5][0] if base else srel[0]
        base_y = base[-1][5][1] if base else srel[1]
        base_eye_vis = max((o[21] for o in base), default=0.0)
        base_u_knows = int(any(o[19][1] for o in base))
        base_torso_prot = round(mean(o[18][1] for o in base), 3) if base else ""

        # Peek metrics
        peek_dx = max((o[5][0] - base_x for o in peek), key=abs, default=0.0)
        peek_feet_max = max((hypot(o[5][0] - base_x, o[5][1] - base_y) for o in peek), default=0.0)
        peek_vis_max = max((o[21] for o in peek), default=0.0)
        peek_vis_s = round(sum(0.1 for o in peek if o[21] > 0.05), 2)
        peek_muz_clr_s = round(sum(0.1 for o in peek if o[22] == 1), 2)
        peek_uknows = int(any(o[19][1] for o in peek))
        # Fresh personal sighting: unitKnows=True and seenAge >= 0 and seenAge <= 2.0
        fresh_samples = [o for o in peek if o[19][1] and 0 <= o[19][2] <= 2.0]
        peek_fresh_s = round(len(fresh_samples) * 0.1, 2)
        t_first_sight = _r3(fresh_samples[0][3] - 3.0) if fresh_samples else ""
        peek_low_prot_s = round(sum(0.1 for o in peek if o[18][0] == 1), 2)
        peek_torso_prot_s = round(sum(0.1 for o in peek if o[18][1] == 1), 2)
        peek_head_prot_s = round(sum(0.1 for o in peek if o[18][2] == 1), 2)
        peek_shots = [s for s in shs if 3.0 <= s[2] < 14.0]
        peek_shots_clear = [s for s in peek_shots if s[9] > 0.05 and s[10] == 1]
        t_first_shot = _r3(peek_shots[0][2] - 3.0) if peek_shots else ""
        peek_anim = peek[len(peek) // 2][12] if peek else ""
        peek_stance = peek[len(peek) // 2][10] if peek else ""

        # Restore state (right before 17 s order)
        rest_dx = round(rest[-1][5][0] - base_x, 3) if rest else ""
        rest_torso_prot = rest[-1][18][1] if rest else ""
        rest_anim = rest[-1][12] if rest else ""

        # Order/mobility response (17..24 s)
        ord_start = ordw[0][5] if ordw else os_[-1][5]
        ord_end = ordw[-1][5] if ordw else os_[-1][5]
        ord_travel = round(hypot(ord_end[0] - ord_start[0], ord_end[1] - ord_start[1]), 2)
        ord_moved = int(ord_travel >= 2.0)
        end_anim = os_[-1][12]
        end_cmd = os_[-1][14]
        end_holds = int(bool(os_[-1][17][3]))

        rows.append(dict(
            run=meta["run"], mode=meta["mode"], seed=meta["seed"],
            lane=lid, label=label, wall=wclass, setup=setup, act=act,
            base_vis=_r3(base_eye_vis), base_uknows=base_u_knows, base_torso_prot=base_torso_prot,
            peek_dx=_r3(peek_dx), peek_feet_max=_r3(peek_feet_max),
            peek_stance=peek_stance, peek_anim=peek_anim,
            peek_vis_max=_r3(peek_vis_max), peek_vis_s=peek_vis_s, peek_muz_clr_s=peek_muz_clr_s,
            peek_uknows=peek_uknows, peek_fresh_s=peek_fresh_s, t_first_sight=t_first_sight,
            peek_shots=len(peek_shots), peek_shots_clear=len(peek_shots_clear),
            t_first_shot=t_first_shot, total_shots=len(shs),
            peek_low_prot_s=peek_low_prot_s, peek_torso_prot_s=peek_torso_prot_s,
            peek_head_prot_s=peek_head_prot_s,
            rest_dx=rest_dx, rest_torso_prot=rest_torso_prot, rest_anim=rest_anim,
            ord_travel=ord_travel, ord_moved=ord_moved, end_anim=end_anim,
            end_cmd=end_cmd, end_holds=end_holds,
        ))
    return rows


def summarize(rows: list[dict], group_keys: list[str], num_cols: list[str]) -> list[dict]:
    groups = defaultdict(list)
    for r in rows:
        groups[tuple(r[k] for k in group_keys)].append(r)
    out = []
    for gk, grp in sorted(groups.items()):
        rec = {k: v for k, v in zip(group_keys, gk)}
        rec["n"] = len(grp)
        for c in num_cols:
            vals = [float(r[c]) for r in grp if r.get(c, "") != ""]
            rec[f"{c}_mean"] = round(mean(vals), 3) if vals else ""
            rec[f"{c}_med"] = round(median(vals), 3) if vals else ""
            rec[f"{c}_n"] = len(vals)
        out.append(rec)
    return out


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("out_dir", type=Path)
    ap.add_argument("inputs", nargs="+", type=Path)
    args = ap.parse_args()

    rpts = iter_rpts(args.inputs)
    if not rpts:
        raise SystemExit("No .rpt files found")

    neutral_rows = []
    combat_rows = []
    for rpt in rpts:
        neutral_rows.extend(analyze_neutral_rpt(rpt))
        combat_rows.extend(analyze_combat_rpt(rpt))

    args.out_dir.mkdir(parents=True, exist_ok=True)
    if neutral_rows:
        write_csv(args.out_dir / "neutral_lanes.csv", neutral_rows)
        nsum = summarize(
            neutral_rows,
            ["mode", "lane", "label", "init_pos", "lock", "method", "ev_kind"],
            [
                "set_eye_loc_x", "set_eye_loc_z", "set_eye_wld_x", "set_eye_wld_z",
                "set_feet_x", "set_feet_2d", "peak_feet_act", "end_feet_2d",
                "post_move_dist", "domove_moved", "domove_broke_anim",
            ],
        )
        write_csv(args.out_dir / "neutral_summary.csv", nsum)
        print(f"\n=== POSTURE NEUTRAL ({len(neutral_rows)} lane-runs) ===")
        for r in nsum:
            print(
                f"  [{r['mode']}] {r['lane']:2d} {r['label']:20s} n={r['n']} "
                f"eyeLocX={r['set_eye_loc_x_mean']:>6} eyeWldX={r['set_eye_wld_x_mean']:>6} "
                f"feetAct={r['set_feet_2d_mean']:>5} endFeet={r['end_feet_2d_mean']:>5} "
                f"mvDist={r['post_move_dist_mean']} moved={r['domove_moved_mean']}"
            )

    if combat_rows:
        write_csv(args.out_dir / "combat_lanes.csv", combat_rows)
        csum = summarize(
            combat_rows,
            ["mode", "lane", "label", "setup", "act"],
            [
                "base_vis", "peek_dx", "peek_feet_max", "peek_vis_max", "peek_vis_s",
                "peek_muz_clr_s", "peek_uknows", "peek_fresh_s", "t_first_sight",
                "peek_shots", "peek_shots_clear", "t_first_shot",
                "peek_low_prot_s", "peek_torso_prot_s", "ord_travel", "ord_moved",
            ],
        )
        write_csv(args.out_dir / "combat_summary.csv", csum)
        print(f"\n=== POSTURE COMBAT ({len(combat_rows)} lane-runs) ===")
        for r in csum:
            print(
                f"  [{r['mode']}] {r['lane']:2d} {r['label']:20s} n={r['n']} "
                f"dx={r['peek_dx_mean']:>5} visMax={r['peek_vis_max_mean']:>5} "
                f"uKnows={r['peek_uknows_mean']:>4} fresh={r['peek_fresh_s_mean']:>4}s "
                f"shots={r['peek_shots_mean']:>4} clr={r['peek_shots_clear_mean']:>4} "
                f"ordMv={r['ord_travel_mean']:>4}m"
            )

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
