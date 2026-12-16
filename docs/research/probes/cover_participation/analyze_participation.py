"""Multi-dimensional participation analyzer for cover_participation research RPTs.

Computes simultaneous protection, personal-observation freshness, useful sheltered
responses, lost-participation streaks, re-engagement after sight loss, phase
adaptation (active fire, lull, shifted contact, ended/order), landing precision,
and per-object candidate funnel loss. Never collapses outcomes into one scalar.
"""
from __future__ import annotations

import argparse
from collections import Counter, defaultdict
import csv
import json
from math import dist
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
    keys: list[str] = []
    seen: set[str] = set()
    for r in rows:
        for k in r.keys():
            if k not in seen:
                seen.add(k)
                keys.append(k)
    with path.open("w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=keys, extrasaction="ignore")
        w.writeheader()
        w.writerows(rows)


def analyze_lane(meta: dict, lane_row: list, obs: list[list], shots: list[list],
                 sups: list[list], owners: list[list], chooses: list[list],
                 funnels: list[list], endpoint: list | None, dispatched: list | None,
                 orders: list[list], phases: list[list]) -> dict:
    lid = lane_row[1]
    label = lane_row[2]
    run_id = meta["run"]
    panel = meta["panel"]
    hops = int(meta["hops"])
    light = int(meta["light"])
    seed = meta["seed"]

    # Light mode has endpoint & shots/sups only.
    if light or not obs:
        non_throw_shots = [s for s in shots if not s[3]]
        return dict(
            run=run_id, panel=panel, seed=seed, hops=hops, light=light,
            lane=lid, label=label,
            samples=len(obs), max_gap_s="",
            shots=len(non_throw_shots), shots_low_prot="", shots_torso_prot="",
            shots_clear_vis="", shots_shelter_clear="", shots_hold="",
            sups=len(sups),
            end_pos=endpoint[4] if endpoint and len(endpoint) > 4 else "",
            end_shots=endpoint[-3] if endpoint and len(endpoint) >= 3 else len(non_throw_shots),
        )

    shot_ts = sorted(s[2] for s in shots if not s[3])
    sup_ts = sorted(s[2] for s in sups)

    # Compute sampling intervals and max gap.
    dts = []
    for i in range(len(obs)):
        if i + 1 < len(obs):
            dts.append(max(0.0, obs[i + 1][3] - obs[i][3]))
        else:
            dts.append(0.1)
    max_gap = max(dts) if dts else 0.0

    # Restrict encounter metrics to samples where at least one opponent is alive & not captive.
    rel_t = 0.0
    low_prot_s = 0.0
    torso_prot_s = 0.0
    head_prot_s = 0.0
    partial_peek_s = 0.0
    legacy_prot_s = 0.0
    exp_still_s = 0.0
    exp_move_s = 0.0
    cur_exp_still = 0.0
    max_exp_still = 0.0

    prot_fresh5_s = 0.0
    prot_fresh10_s = 0.0
    low_fresh5_s = 0.0
    prot_eye_fresh5_s = 0.0
    low_eye_fresh5_s = 0.0
    prot_live_eye_s = 0.0
    low_live_eye_s = 0.0
    prot_blind_s = 0.0
    prot_sup_wait_s = 0.0
    prot_quiet_blind_s = 0.0
    prot_quiet_blind_eye_s = 0.0
    cur_blind = 0.0
    max_blind = 0.0
    cur_qblind = 0.0
    max_qblind = 0.0
    last_eye_t = -1e6
    hold_s = 0.0
    hold_prot_s = 0.0
    hold_fresh5_s = 0.0
    peek_task_s = 0.0
    fire_task_s = 0.0
    cover_move_s = 0.0

    t_first_low = None
    t_first_torso = None
    t_first_sust_torso = None
    sust_start = None

    # Sight-loss & re-engagement tracking.
    had_sight = False
    lost_sight_at = None
    sight_losses = 0
    reengaged_count = 0
    reengage_latencies = []

    # Brief peek cycles: torso protected -> briefly head/torso exposed (<=4 s) with sight/shot -> back to torso protected.
    in_excursion = False
    exc_start = None
    exc_useful = False
    brief_peeks = 0

    # Per-phase counters.
    phase_stats = defaultdict(lambda: {
        "t": 0.0, "low_prot": 0.0, "torso_prot": 0.0, "exp_still": 0.0,
        "low_fresh5": 0.0, "torso_fresh5": 0.0, "eye_vis_gt5": 0.0,
        "quiet_blind": 0.0, "shots": 0, "clear_shots": 0,
        "first_seen_update_s": None, "min_seen_age": 999.0,
    })
    prev_seen_abs = -1.0
    phase_start_t = {}

    stances = Counter()
    post_order_disp3_s = None
    order_t = orders[0][2] if orders else None
    order_pos0 = None
    if order_t is None:
        # Check if ended_and_leader_moved phase exists.
        for ph in phases:
            if ph[2] in ("ended_and_leader_moved", "order_issued"):
                order_t = ph[1]
                break

    for idx, o in enumerate(obs):
        if not o[4]:
            continue
        t = o[3]
        dt = dts[idx]
        pos = o[5]
        spd = o[8]
        st = o[10]
        bc = o[17]
        task_name = bc[0]
        cov_move = bool(bc[2])
        holds = bool(bc[3])
        peek_st = bc[5]
        sup_lvl = bc[7]
        prot = o[18]
        low_p, torso_p, head_p, leg_p, live_opps = prot[0], prot[1], prot[2], prot[3], prot[4]
        tk = o[19]
        u_knows, seen_age, end_age = tk[1], tk[2], tk[3]
        eye_vis = o[21]
        opp_out = o[25]
        opp_phase = opp_out[2]

        stances[st] += 1

        if order_t is not None and t >= order_t:
            if order_pos0 is None:
                order_pos0 = pos
            elif post_order_disp3_s is None and dist(order_pos0[:2], pos[:2]) >= 3.0:
                post_order_disp3_s = round(t - order_t, 2)

        if live_opps <= 0:
            continue

        rel_t += dt
        if opp_phase not in phase_start_t:
            phase_start_t[opp_phase] = t
        ps = phase_stats[opp_phase]
        ps["t"] += dt

        seen_abs = (t - seen_age) if (u_knows and seen_age >= 0) else -1.0
        if seen_abs > prev_seen_abs + 0.05 and prev_seen_abs >= -0.5:
            if ps["first_seen_update_s"] is None and t > phase_start_t[opp_phase] + 0.15:
                ps["first_seen_update_s"] = round(t - phase_start_t[opp_phase], 2)
        if seen_abs > prev_seen_abs:
            prev_seen_abs = seen_abs
        if u_knows and seen_age >= 0:
            ps["min_seen_age"] = min(ps["min_seen_age"], seen_age)

        if eye_vis > 0.5:
            last_eye_t = t
        fresh5 = bool(u_knows and 0 <= seen_age <= 5.0)
        fresh10 = bool(u_knows and 0 <= seen_age <= 10.0)
        eye_fresh5 = (t - last_eye_t) <= 5.0
        recent_shot = any(abs(st_t - t) <= 2.0 for st_t in shot_ts)
        recent_sup = any(0.0 <= (t - sp_t) <= 3.0 for sp_t in sup_ts)

        if low_p == 1:
            low_prot_s += dt
            ps["low_prot"] += dt
            if t_first_low is None:
                t_first_low = t
            if fresh5:
                low_fresh5_s += dt
                ps["low_fresh5"] += dt
            if eye_fresh5:
                low_eye_fresh5_s += dt
            if eye_vis > 0.5:
                low_live_eye_s += dt
        if torso_p == 1:
            torso_prot_s += dt
            ps["torso_prot"] += dt
            if t_first_torso is None:
                t_first_torso = t
            if sust_start is None:
                sust_start = t
            elif t_first_sust_torso is None and (t - sust_start) >= 0.999:
                t_first_sust_torso = sust_start
            if fresh5:
                prot_fresh5_s += dt
                ps["torso_fresh5"] += dt
            if fresh10:
                prot_fresh10_s += dt
            if eye_fresh5:
                prot_eye_fresh5_s += dt
            if eye_vis > 0.5:
                prot_live_eye_s += dt
            cur_exp_still = 0.0

            if in_excursion:
                if (t - exc_start) <= 4.0 and exc_useful:
                    brief_peeks += 1
                in_excursion = False
                exc_start = None
                exc_useful = False
        else:
            sust_start = None
            if spd < 0.3:
                exp_still_s += dt
                ps["exp_still"] += dt
                cur_exp_still += dt
                max_exp_still = max(max_exp_still, cur_exp_still)
            else:
                exp_move_s += dt
                cur_exp_still = 0.0
            if t_first_torso is not None:
                if not in_excursion:
                    in_excursion = True
                    exc_start = t
                    exc_useful = False
                if eye_vis > 0.5 or recent_shot or (u_knows and 0 <= seen_age <= 0.3):
                    exc_useful = True

        if head_p == 1:
            head_prot_s += dt
        if (low_p == 1 or torso_p == 1) and head_p == 0:
            partial_peek_s += dt
        if leg_p == 1:
            legacy_prot_s += dt
        if eye_vis > 0.5:
            ps["eye_vis_gt5"] += dt

        # Blind / quiet-blind / active-suppression-wait while torso-protected.
        is_blind = (torso_p == 1) and (not fresh5) and (eye_vis <= 0.3) and (not recent_shot)
        is_eye_blind = (torso_p == 1) and (not eye_fresh5) and (eye_vis <= 0.3) and (not recent_shot)
        under_press = recent_sup
        if torso_p == 1 and (recent_sup or sup_lvl > 25):
            prot_sup_wait_s += dt
        if is_eye_blind and not under_press:
            prot_quiet_blind_eye_s += dt
        if is_blind:
            prot_blind_s += dt
            cur_blind += dt
            max_blind = max(max_blind, cur_blind)
            if not under_press:
                prot_quiet_blind_s += dt
                ps["quiet_blind"] += dt
                cur_qblind += dt
                max_qblind = max(max_qblind, cur_qblind)
            else:
                cur_qblind = 0.0
        else:
            cur_blind = 0.0
            cur_qblind = 0.0

        if holds:
            hold_s += dt
            if torso_p == 1:
                hold_prot_s += dt
            if fresh5 and low_p == 1:
                hold_fresh5_s += dt
        if cov_move:
            cover_move_s += dt
        if peek_st != "" or task_name == "bcombat_fnc_task_peek":
            peek_task_s += dt
        if task_name == "bcombat_fnc_task_fire":
            fire_task_s += dt

        # Sight loss -> re-engagement tracking.
        if eye_vis > 0.5:
            if lost_sight_at is not None and (t - lost_sight_at) >= 1.0:
                reengaged_count += 1
                reengage_latencies.append(round(t - lost_sight_at, 2))
            had_sight = True
            lost_sight_at = None
        elif eye_vis <= 0.2 and had_sight:
            if lost_sight_at is None:
                lost_sight_at = t
                sight_losses += 1

    # Classify shots.
    non_throw = [s for s in shots if not s[3]]
    shots_low = sum(1 for s in non_throw if s[5] == 1)
    shots_torso = sum(1 for s in non_throw if s[6] == 1)
    shots_clear = sum(1 for s in non_throw if s[9] > 0.5 and s[10] == 1)
    shots_shelter_clear = sum(1 for s in non_throw if s[5] == 1 and s[9] > 0.5 and s[10] == 1)
    shots_torso_clear = sum(1 for s in non_throw if s[6] == 1 and s[9] > 0.5 and s[10] == 1)
    shots_hold = sum(1 for s in non_throw if s[11])
    t_first_shot = round(non_throw[0][2], 2) if non_throw else ""
    t_first_clear_shot = next((round(s[2], 2) for s in non_throw if s[9] > 0.5 and s[10] == 1), "")
    t_first_shelter_shot = next((round(s[2], 2) for s in non_throw if s[5] == 1 and s[9] > 0.5 and s[10] == 1), "")

    # Map shots to opponent phase via nearest obs sample.
    for s in non_throw:
        st_t = s[2]
        near = min(obs, key=lambda r: abs(r[3] - st_t))
        if near[4] and near[18][4] > 0:
            ph_name = near[25][2]
            phase_stats[ph_name]["shots"] += 1
            if s[9] > 0.5 and s[10] == 1:
                phase_stats[ph_name]["clear_shots"] += 1

    # Landing precision & owner lifecycle (first hold entry + release).
    first_req = next((o for o in owners if o[3][2] == "requested"), None)
    first_mov = next((o for o in owners if o[3][2] == "moving"), None)
    first_hold = next((o for o in owners if o[3][2] == "holding"), None)
    first_rel = next((o for o in owners if o[3][2] == "released"), None)
    first_ab = next((o for o in owners if o[3][2] == "abandoned"), None)
    dest_rel = None
    if dispatched:
        dest_rel = dispatched[4]
    elif first_req and first_req[5]:
        dest_rel = first_req[5]
    stop_err_m = ""
    stop_pos = ""
    stop_stance = ""
    stop_torso_p = ""
    stop_eye_vis = ""
    if first_hold:
        stop_pos = first_hold[4]
        if dest_rel:
            stop_err_m = round(dist(stop_pos[:2], dest_rel[:2]), 2)
        near_h = min(obs, key=lambda r: abs(r[3] - first_hold[2]))
        if near_h[4]:
            stop_stance = near_h[10]
            stop_torso_p = near_h[18][1]
            stop_eye_vis = near_h[21]

    # Candidate funnel summary (first wallFunnel record if present).
    funnel_lost_engage = 0
    funnel_margin_lost = 0
    funnel_win_engage = ""
    if funnels:
        fn = funnels[0]
        win_pos = fn[7]
        win_sc = fn[8]
        audit = fn[9]
        stock_pts = [p for p in audit if p[0].startswith("stock_")]
        probe_pts = [p for p in audit if p[0].startswith("probe_")]
        win_entry = next((p for p in stock_pts if win_pos and dist(p[1][:2], win_pos[:2]) < 0.05), None)
        win_eng_total = win_entry[12] if win_entry else win_sc
        funnel_win_engage = win_entry[11] if win_entry else ""
        # Did another stock candidate on the same wall have engage capability & beat winner after engage bonus?
        for p in stock_pts:
            if p is not win_entry and p[4] and p[5] and p[6] and p[7] and p[11] != "" and p[12] > win_eng_total:
                funnel_lost_engage = 1
        # Did an excluded near-end probe point have protection + engage capability?
        for p in probe_pts:
            if p[4] and p[5] and p[6] and p[7] and p[11] != "":
                funnel_margin_lost = 1

    lull_ps = phase_stats.get("lull_silent", {})
    shift_ps = phase_stats.get("contact_shifted", {})
    act_ps = phase_stats.get("active_fire", {})

    return dict(
        run=run_id, panel=panel, seed=seed, hops=hops, light=light,
        lane=lid, label=label,
        samples=len(obs), max_gap_s=round(max_gap, 3), rel_s=round(rel_t, 2),
        low_prot_s=round(low_prot_s, 2),
        torso_prot_s=round(torso_prot_s, 2),
        head_prot_s=round(head_prot_s, 2),
        partial_peek_s=round(partial_peek_s, 2),
        legacy_prot_s=round(legacy_prot_s, 2),
        exp_still_s=round(exp_still_s, 2),
        max_exp_still_s=round(max_exp_still, 2),
        exp_move_s=round(exp_move_s, 2),
        t_first_low_s="" if t_first_low is None else round(t_first_low, 2),
        t_first_torso_s="" if t_first_torso is None else round(t_first_torso, 2),
        t_first_sust_torso_s="" if t_first_sust_torso is None else round(t_first_sust_torso, 2),
        low_fresh5_s=round(low_fresh5_s, 2),
        torso_fresh5_s=round(prot_fresh5_s, 2),
        torso_fresh10_s=round(prot_fresh10_s, 2),
        low_eye_fresh5_s=round(low_eye_fresh5_s, 2),
        torso_eye_fresh5_s=round(prot_eye_fresh5_s, 2),
        low_live_eye_s=round(low_live_eye_s, 2),
        torso_live_eye_s=round(prot_live_eye_s, 2),
        torso_blind_s=round(prot_blind_s, 2),
        torso_sup_wait_s=round(prot_sup_wait_s, 2),
        torso_quiet_blind_s=round(prot_quiet_blind_s, 2),
        torso_qblind_eye_s=round(prot_quiet_blind_eye_s, 2),
        max_blind_s=round(max_blind, 2),
        max_qblind_s=round(max_qblind, 2),
        hold_s=round(hold_s, 2),
        hold_prot_s=round(hold_prot_s, 2),
        hold_fresh5_s=round(hold_fresh5_s, 2),
        cov_move_s=round(cover_move_s, 2),
        fire_task_s=round(fire_task_s, 2),
        peek_task_s=round(peek_task_s, 2),
        shots=len(non_throw),
        shots_low_prot=shots_low,
        shots_torso_prot=shots_torso,
        shots_clear_vis=shots_clear,
        shots_shelter_clear=shots_shelter_clear,
        shots_torso_clear=shots_torso_clear,
        shots_hold=shots_hold,
        t_first_shot_s=t_first_shot,
        t_first_clear_shot_s=t_first_clear_shot,
        t_first_shelter_shot_s=t_first_shelter_shot,
        brief_peeks=brief_peeks,
        sight_losses=sight_losses,
        reengaged=reengaged_count,
        reengage_med_s=round(median(reengage_latencies), 2) if reengage_latencies else "",
        act_shots=act_ps.get("shots", 0),
        act_clear_shots=act_ps.get("clear_shots", 0),
        lull_shots=lull_ps.get("shots", 0),
        lull_clear_shots=lull_ps.get("clear_shots", 0),
        lull_seen_upd_s="" if lull_ps.get("first_seen_update_s") is None else lull_ps["first_seen_update_s"],
        lull_qblind_s=round(lull_ps.get("quiet_blind", 0.0), 2),
        shift_shots=shift_ps.get("shots", 0),
        shift_clear_shots=shift_ps.get("clear_shots", 0),
        shift_seen_upd_s="" if shift_ps.get("first_seen_update_s") is None else shift_ps["first_seen_update_s"],
        shift_eye_vis_s=round(shift_ps.get("eye_vis_gt5", 0.0), 2),
        move_method=first_mov[3][4] if first_mov else "",
        hold_at_s=round(first_hold[2], 2) if first_hold else "",
        abandoned_why=first_ab[3][5] if first_ab else "",
        rel_at_s=round(first_rel[2], 2) if first_rel else "",
        rel_why=first_rel[3][5] if first_rel else "",
        stop_err_m=stop_err_m,
        stop_x=stop_pos[0] if stop_pos else "",
        stop_y=stop_pos[1] if stop_pos else "",
        stop_stance=stop_stance,
        stop_torso_prot=stop_torso_p,
        stop_eye_vis=stop_eye_vis,
        post_order_disp3_s="" if post_order_disp3_s is None else post_order_disp3_s,
        dom_stance=stances.most_common(1)[0][0] if stances else "",
        funnel_lost_engage=funnel_lost_engage,
        funnel_margin_lost=funnel_margin_lost,
        funnel_win_engage=funnel_win_engage,
        sups=len(sups),
    )


def process_mission(path: Path) -> tuple[list[dict], list[dict]]:
    meta, rows = validate_rpt(path)
    lanes = [r for r in rows if r[0] == "lane"]
    obs_by = defaultdict(list)
    shots_by = defaultdict(list)
    sups_by = defaultdict(list)
    owners_by = defaultdict(list)
    chooses_by = defaultdict(list)
    funnels_by = defaultdict(list)
    end_by = {}
    disp_by = {}
    orders_by = defaultdict(list)
    phases = []

    for r in rows:
        t = r[0]
        if t == "obs":
            obs_by[r[1]].append(r)
        elif t == "shot":
            shots_by[r[1]].append(r)
        elif t == "sup":
            sups_by[r[1]].append(r)
        elif t == "owner":
            owners_by[r[1]].append(r)
        elif t == "choose":
            chooses_by[r[1]].append(r)
        elif t == "wallFunnel":
            funnels_by[r[1]].append(r)
        elif t == "endpoint":
            end_by[r[1]] = r
        elif t == "dispatched":
            disp_by[r[1]] = r
        elif t in ("order", "leaderMove"):
            orders_by[r[1]].append(r)
        elif t == "phase":
            phases.append(r)

    out = []
    funnel_details = []
    for lr in lanes:
        lid = lr[1]
        out.append(analyze_lane(
            meta, lr, obs_by[lid], shots_by[lid], sups_by[lid], owners_by[lid],
            chooses_by[lid], funnels_by[lid], end_by.get(lid), disp_by.get(lid),
            orders_by[lid], phases
        ))
        for fn in funnels_by[lid]:
            funnel_details.append(dict(
                run=meta["run"], panel=meta["panel"], seed=meta["seed"], hops=int(meta["hops"]),
                lane=lid, label=lr[2], t=fn[2], wall=fn[3], maxDim=fn[4], endMargin=fn[5],
                maxTravel=fn[6], winPos=fn[7], winScore=fn[8], candidates=fn[9],
            ))
    return out, funnel_details


def aggregate(rows: list[dict]) -> list[dict]:
    groups = defaultdict(list)
    for r in rows:
        groups[(r["panel"], r["hops"], r["light"], r["lane"], r["label"])].append(r)
    agg = []
    num_cols = [
        "rel_s", "low_prot_s", "torso_prot_s", "head_prot_s", "partial_peek_s",
        "exp_still_s", "max_exp_still_s", "low_fresh5_s", "torso_fresh5_s",
        "low_eye_fresh5_s", "torso_eye_fresh5_s",
        "low_live_eye_s", "torso_live_eye_s", "torso_blind_s", "torso_sup_wait_s",
        "torso_quiet_blind_s", "torso_qblind_eye_s", "max_qblind_s", "hold_s",
        "shots", "shots_low_prot", "shots_torso_prot", "shots_clear_vis",
        "shots_shelter_clear", "shots_torso_clear", "shots_hold",
        "brief_peeks", "act_clear_shots", "lull_clear_shots", "shift_clear_shots",
        "stop_err_m", "post_order_disp3_s", "funnel_lost_engage", "funnel_margin_lost",
    ]
    for (panel, hops, light, lid, label), grp in sorted(groups.items()):
        entry = dict(panel=panel, hops=hops, light=light, lane=lid, label=label, n=len(grp))
        for col in num_cols:
            vals = [x[col] for x in grp if col in x and isinstance(x[col], (int, float))]
            entry[col] = round(mean(vals), 2) if vals else ""
        if not light:
            entry["holds_n"] = sum(1 for x in grp if x.get("hold_at_s", "") != "")
            entry["rel_n"] = sum(1 for x in grp if x.get("rel_at_s", "") != "")
            entry["disp3_n"] = sum(1 for x in grp if x.get("post_order_disp3_s", "") != "")
            entry["stop_x_med"] = round(median([x["stop_x"] for x in grp if isinstance(x.get("stop_x"), (int, float))]), 2) if any(isinstance(x.get("stop_x"), (int, float)) for x in grp) else ""
        agg.append(entry)
    return agg


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("inputs", type=Path, nargs="+")
    args = parser.parse_args()
    rpts = iter_rpts(args.inputs)
    if not rpts:
        raise SystemExit("No RPTs found.")
    all_rows, all_funnels = [], []
    for p in rpts:
        r, f = process_mission(p)
        all_rows.extend(r)
        all_funnels.extend(f)
    args.out.mkdir(parents=True, exist_ok=True)
    write_csv(args.out / "lanes.csv", all_rows)
    agg = aggregate(all_rows)
    write_csv(args.out / "summary.csv", agg)
    if all_funnels:
        (args.out / "funnels.json").write_text(json.dumps(all_funnels, indent=2) + "\n")
    for row in agg:
        print(
            f"{row['panel']:22s} h={row['hops']} l={row['light']} "
            f"[{row['lane']}:{row['label']:20s}] n={row['n']} | "
            f"lowP={str(row['low_prot_s']):>5s} torsoP={str(row['torso_prot_s']):>5s} expSt={str(row['exp_still_s']):>5s} | "
            f"eyeF5={str(row['torso_eye_fresh5_s']):>5s} tkF5={str(row['torso_fresh5_s']):>5s} qBldE={str(row['torso_qblind_eye_s']):>5s} | "
            f"sh={str(row['shots']):>5s} shShClr={str(row['shots_shelter_clear']):>5s} lull={str(row['lull_clear_shots']):>4s} shft={str(row['shift_clear_shots']):>4s} | "
            f"err={str(row['stop_err_m']):>4s} d3={str(row['post_order_disp3_s']):>4s}"
        )


if __name__ == "__main__":
    main()
