"""Analyzer for Part 4 bounded A vs J participation diagnostic on e98f9f6.

Computes per-actor and paired-team (J - A within mission & mirror hand) comparisons
across all Part 1 dimensions:
  - Non-person 3-height protection vs legacy BCB_isExposed (quantifying meat-shield bias)
  - Exposed stationary time & time to first real protection
  - Simultaneous protection + personal eye freshness vs group-shared targetKnowledge
  - Actual projectile-clear shots from shelter & during cover holds
  - Phase breakdown: active fire (0-26 s), controlled lull (26-36 s),
    shifted contact (36-46 s), and post-encounter recovery/advance (46-56 s)
  - J-addition actor cohort audit (exact before/after outcomes on soldiers who actually got J)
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


def analyze_mission(rpt: Path) -> tuple[list[dict], list[dict]]:
    meta, records = validate_rpt(rpt)
    if meta["panel"] not in ("aj_diag", "aj_diag_aa"):
        return [], []

    lanes = {}
    obs_by = defaultdict(list)
    shots_by = defaultdict(list)
    sups_by = defaultdict(list)
    owners_by = defaultdict(list)
    jadds_by = defaultdict(list)
    jrejs_by = defaultdict(list)
    eps = {}

    for r in records:
        k = r[0]
        if k == "lane":
            lanes[r[1]] = r
        elif k == "obs":
            obs_by[r[1]].append(r)
        elif k == "shot":
            shots_by[r[1]].append(r)
        elif k == "sup":
            sups_by[r[1]].append(r)
        elif k == "owner":
            owners_by[r[1]].append(r)
        elif k == "jAdd":
            jadds_by[r[1]].append(r)
        elif k == "jReject":
            jrejs_by[r[1]].append(r)
        elif k == "endpoint":
            eps[r[1]] = r

    light = int(meta["light"])
    actor_rows = []
    hold_rows = []

    for aid, lr in sorted(lanes.items()):
        # lane: ["lane", aid, label, tIdx, arm, set, role, class]
        label, team, arm, mirror_set, role = lr[2], lr[3], lr[4], lr[5], lr[6]
        ep = eps.get(aid)
        shs = [s for s in shots_by[aid] if not s[3]]
        sups = sups_by[aid]
        owns = owners_by[aid]
        jadds = jadds_by[aid]
        jrejs = jrejs_by[aid]
        os_ = obs_by[aid]

        if light or not os_:
            # endpoint: ["endpoint", aid, label, arm, alive, pRel, goalDist, gap, stance, cmd, shots, holds, ownerLog]
            end_y = ep[5][1] if ep and len(ep) > 5 else ""
            end_gap = ep[7] if ep and len(ep) > 7 else ""
            actor_rows.append(dict(
                run=meta["run"], panel=meta["panel"], seed=meta["seed"], light=light,
                team=team, arm=arm, mirror_set=mirror_set, role=role, aid=aid, label=label,
                shots=len(shs), sups=len(sups), j_adds=len(jadds), j_rejs=len(jrejs),
                end_y=end_y, end_gap=end_gap,
            ))
            continue

        shot_ts = sorted(s[2] for s in shs)
        sup_ts = sorted(s[2] for s in sups)

        dts = [max(0.0, os_[i + 1][3] - os_[i][3]) if i + 1 < len(os_) else 0.1 for i in range(len(os_))]
        t0_o = os_[0]
        t0_nonperson_prot = int(t0_o[18][1] == 1)
        t0_legacy_prot = int(t0_o[18][3] == 1)

        rel_t = 0.0
        low_p_s = torso_p_s = head_p_s = leg_p_s = 0.0
        exp_still_s = exp_move_s = cur_exp_still = max_exp_still = 0.0
        torso_tk5_s = torso_eye5_s = torso_live_eye_s = 0.0
        torso_sup_wait_s = torso_qblind_eye_s = torso_qblind_tk_s = 0.0
        hold_s = hold_prot_s = 0.0
        t_first_low = t_first_torso = t_first_sust = None
        sust_start = None
        last_eye_t = -1e6

        ph_t = defaultdict(float)
        ph_tp = defaultdict(float)
        ph_qb = defaultdict(float)
        ph_eye = defaultdict(float)
        ph_exp_st = defaultdict(float)

        y_at_26 = y_at_36 = y_at_46 = y_end = None
        for idx, o in enumerate(os_):
            if not o[4]:
                continue
            t = o[3]
            dt = dts[idx]
            pos = o[5]
            y_end = pos[1]
            if y_at_26 is None and t >= 26.0:
                y_at_26 = pos[1]
            if y_at_36 is None and t >= 36.0:
                y_at_36 = pos[1]
            if y_at_46 is None and t >= 46.0:
                y_at_46 = pos[1]

            spd = o[8]
            bc = o[17]
            holds = bool(bc[3])
            sup_lvl = bc[7]
            prot = o[18]
            low_p, torso_p, head_p, leg_p, live_opps = prot[0], prot[1], prot[2], prot[3], prot[4]
            tk = o[19]
            u_knows, seen_age = tk[1], tk[2]
            eye_vis = o[21]
            opp_phase = o[25][2]

            if live_opps <= 0:
                continue

            rel_t += dt
            ph_t[opp_phase] += dt
            if eye_vis > 0.5:
                last_eye_t = t
                ph_eye[opp_phase] += dt
            tk5 = bool(u_knows and 0 <= seen_age <= 5.0)
            eye5 = (t - last_eye_t) <= 5.0
            recent_shot = any(abs(st_t - t) <= 2.0 for st_t in shot_ts)
            recent_sup = any(0.0 <= (t - sp_t) <= 3.0 for sp_t in sup_ts)
            under_press = recent_sup

            if low_p == 1:
                low_p_s += dt
                if t_first_low is None:
                    t_first_low = t
            if torso_p == 1:
                torso_p_s += dt
                ph_tp[opp_phase] += dt
                if t_first_torso is None:
                    t_first_torso = t
                if sust_start is None:
                    sust_start = t
                elif t_first_sust is None and (t - sust_start) >= 0.999:
                    t_first_sust = sust_start
                if tk5:
                    torso_tk5_s += dt
                if eye5:
                    torso_eye5_s += dt
                if eye_vis > 0.5:
                    torso_live_eye_s += dt
                if recent_sup:
                    torso_sup_wait_s += dt
                if not eye5 and eye_vis <= 0.3 and not recent_shot and not recent_sup:
                    torso_qblind_eye_s += dt
                    ph_qb[opp_phase] += dt
                if not tk5 and eye_vis <= 0.3 and not recent_shot and not recent_sup:
                    torso_qblind_tk_s += dt
                cur_exp_still = 0.0
            else:
                sust_start = None
                if spd < 0.3:
                    exp_still_s += dt
                    ph_exp_st[opp_phase] += dt
                    cur_exp_still += dt
                    max_exp_still = max(max_exp_still, cur_exp_still)
                else:
                    exp_move_s += dt
                    cur_exp_still = 0.0

            if head_p == 1:
                head_p_s += dt
            if leg_p == 1:
                leg_p_s += dt
            if holds:
                hold_s += dt
                if torso_p == 1:
                    hold_prot_s += dt

        # Shots breakdown
        sh_low = sum(1 for s in shs if s[5] == 1)
        sh_torso = sum(1 for s in shs if s[6] == 1)
        sh_clr = sum(1 for s in shs if s[9] > 0.5 and s[10] == 1)
        sh_sh_clr = sum(1 for s in shs if s[5] == 1 and s[9] > 0.5 and s[10] == 1)
        sh_hold = sum(1 for s in shs if s[11])
        ph_shots = Counter()
        ph_sh_clr = Counter()
        for s in shs:
            near = min(os_, key=lambda r: abs(r[3] - s[2]))
            if near[4] and near[18][4] > 0:
                p = near[25][2]
                ph_shots[p] += 1
                if s[5] == 1 and s[9] > 0.5 and s[10] == 1:
                    ph_sh_clr[p] += 1

        # Reconstruct cover holds from owner events
        cur_h = None
        rel_reasons = []
        for ow in owns:
            st = ow[3][2]
            t_ev = ow[2]
            if st == "holding":
                cur_h = [t_ev, ow[4]]
            elif st == "released" and cur_h is not None:
                h_shots = sum(1 for s in shs if cur_h[0] <= s[2] <= t_ev)
                rel_reasons.append(ow[3][5])
                hold_rows.append(dict(
                    run=meta["run"], panel=meta["panel"], arm=arm, aid=aid,
                    start_s=round(cur_h[0], 2), end_s=round(t_ev, 2),
                    dur_s=round(t_ev - cur_h[0], 2), shots=h_shots, reason=ow[3][5],
                ))
                cur_h = None
        if cur_h is not None:
            h_shots = sum(1 for s in shs if cur_h[0] <= s[2])
            rel_reasons.append("censored")
            hold_rows.append(dict(
                run=meta["run"], panel=meta["panel"], arm=arm, aid=aid,
                start_s=round(cur_h[0], 2), end_s=56.0,
                dur_s=round(56.0 - cur_h[0], 2), shots=h_shots, reason="censored",
            ))

        # Check J-addition post-add shots
        first_j_t = jadds[0][2] if jadds else None
        post_j_shots = sum(1 for s in shs if first_j_t is not None and s[2] >= first_j_t) if first_j_t is not None else ""

        start_y = os_[0][5][1]
        end_y_val = ep[5][1] if ep and len(ep) > 5 else (y_end if y_end is not None else start_y)
        end_gap = ep[7] if ep and len(ep) > 7 else -1

        actor_rows.append(dict(
            run=meta["run"], panel=meta["panel"], seed=meta["seed"], light=light,
            team=team, arm=arm, mirror_set=mirror_set, role=role, aid=aid, label=label,
            t0_nonperson_prot=t0_nonperson_prot, t0_legacy_prot=t0_legacy_prot,
            rel_s=round(rel_t, 2),
            low_prot_s=round(low_p_s, 2), torso_prot_s=round(torso_p_s, 2),
            head_prot_s=round(head_p_s, 2), legacy_prot_s=round(leg_p_s, 2),
            exp_still_s=round(exp_still_s, 2), max_exp_still_s=round(max_exp_still, 2),
            exp_move_s=round(exp_move_s, 2),
            t_first_low_s="" if t_first_low is None else round(t_first_low, 2),
            t_first_torso_s="" if t_first_torso is None else round(t_first_torso, 2),
            t_first_sust_s="" if t_first_sust is None else round(t_first_sust, 2),
            torso_eye5_s=round(torso_eye5_s, 2),
            torso_tk5_s=round(torso_tk5_s, 2),
            torso_live_eye_s=round(torso_live_eye_s, 2),
            torso_sup_wait_s=round(torso_sup_wait_s, 2),
            torso_qblind_eye_s=round(torso_qblind_eye_s, 2),
            torso_qblind_tk_s=round(torso_qblind_tk_s, 2),
            hold_s=round(hold_s, 2), hold_prot_s=round(hold_prot_s, 2),
            holds_n=len(rel_reasons),
            shots=len(shs), shots_low_prot=sh_low, shots_torso_prot=sh_torso,
            shots_clear=sh_clr, shots_shelter_clear=sh_sh_clr, shots_hold=sh_hold,
            act_tp_s=round(ph_tp["active_fire"], 2),
            act_qb_s=round(ph_qb["active_fire"], 2),
            act_exp_st_s=round(ph_exp_st["active_fire"], 2),
            act_shots=ph_shots["active_fire"],
            act_sh_clr=ph_sh_clr["active_fire"],
            lull_tp_s=round(ph_tp["lull_silent"], 2),
            lull_qb_s=round(ph_qb["lull_silent"], 2),
            lull_shots=ph_shots["lull_silent"],
            lull_adv_m="" if (y_at_26 is None or y_at_36 is None) else round(y_at_36 - y_at_26, 2),
            shift_tp_s=round(ph_tp["contact_shifted"], 2),
            shift_eye_s=round(ph_eye["contact_shifted"], 2),
            shift_shots=ph_shots["contact_shifted"],
            shift_sh_clr=ph_sh_clr["contact_shifted"],
            post_end_adv_m="" if y_at_46 is None else round(end_y_val - y_at_46, 2),
            total_adv_m=round(end_y_val - start_y, 2),
            end_gap_m=end_gap,
            j_adds=len(jadds), j_rejs=len(jrejs),
            post_j_shots=post_j_shots,
            rel_reasons=";".join(rel_reasons),
        ))
    return actor_rows, hold_rows


def summarize_paired(actor_rows: list[dict], hold_rows: list[dict]) -> dict:
    out = {}
    by_panel = defaultdict(list)
    for r in actor_rows:
        by_panel[(r["panel"], r["light"])].append(r)

    metrics = [
        "low_prot_s", "torso_prot_s", "legacy_prot_s", "exp_still_s",
        "torso_eye5_s", "torso_tk5_s", "torso_live_eye_s",
        "torso_sup_wait_s", "torso_qblind_eye_s", "hold_s",
        "shots", "shots_low_prot", "shots_shelter_clear", "shots_hold",
        "act_tp_s", "act_qb_s", "act_exp_st_s", "act_shots", "act_sh_clr",
        "lull_tp_s", "lull_qb_s", "lull_shots", "lull_adv_m",
        "shift_tp_s", "shift_eye_s", "shift_shots", "shift_sh_clr",
        "post_end_adv_m", "total_adv_m", "j_adds",
    ]
    for (panel, light), rows in sorted(by_panel.items()):
        key = f"{panel}_light{light}"
        arm_means = {}
        # Group by (run, mirror_set, team_parity) so aj_diag pairs J(team 1,3) - A(team 0,2)
        # and aj_diag_aa pairs A2(team 1,3) - A1(team 0,2) on identical geometry!
        side_a = [r for r in rows if r["team"] in (0, 2)]
        side_b = [r for r in rows if r["team"] in (1, 3)]

        # Paired by (run, mirror_set)
        pairs = defaultdict(lambda: {"A": [], "B": []})
        for r in rows:
            side = "A" if r["team"] in (0, 2) else "B"
            pairs[(r["run"], r["mirror_set"])][side].append(r)

        comp = {}
        for m in metrics:
            va = [float(r[m]) for r in side_a if isinstance(r.get(m), (int, float))]
            vb = [float(r[m]) for r in side_b if isinstance(r.get(m), (int, float))]
            if not va or not vb:
                continue
            pdiffs = []
            for pk, pv in sorted(pairs.items()):
                pa = [float(r[m]) for r in pv["A"] if isinstance(r.get(m), (int, float))]
                pb = [float(r[m]) for r in pv["B"] if isinstance(r.get(m), (int, float))]
                if pa and pb:
                    pdiffs.append(mean(pb) - mean(pa))
            comp[m] = dict(
                a_mean=round(mean(va), 2),
                b_mean=round(mean(vb), 2),
                diff_mean=round(mean(pdiffs), 2) if pdiffs else "",
                diff_med=round(median(pdiffs), 2) if pdiffs else "",
                diff_min=round(min(pdiffs), 2) if pdiffs else "",
                diff_max=round(max(pdiffs), 2) if pdiffs else "",
                pairs_n=len(pdiffs),
            )

        # Meat-shield audit at t=0
        ms = {}
        if not light:
            front = [r for r in rows if r["role"] in (0, 1)]
            rear = [r for r in rows if r["role"] in (2, 3, 4, 5)]
            ms = dict(
                front_n=len(front),
                front_nonperson_t0=sum(r["t0_nonperson_prot"] for r in front),
                front_legacy_t0=sum(r["t0_legacy_prot"] for r in front),
                rear_n=len(rear),
                rear_nonperson_t0=sum(r["t0_nonperson_prot"] for r in rear),
                rear_legacy_t0=sum(r["t0_legacy_prot"] for r in rear),
            )

        # J-addition cohort
        j_cohort = [r for r in side_b if r.get("j_adds", 0) > 0]
        j_info = dict(
            actors_with_j=len(j_cohort),
            total_j_adds=sum(r.get("j_adds", 0) for r in side_b),
            total_j_rejs=sum(r.get("j_rejs", 0) for r in side_b),
            zero_post_j_shots=sum(1 for r in j_cohort if r.get("post_j_shots") == 0),
        )
        if j_cohort and not light:
            j_info["j_cohort_qblind_mean"] = round(mean(r["torso_qblind_eye_s"] for r in j_cohort), 2)
            j_info["j_cohort_shots_mean"] = round(mean(r["shots"] for r in j_cohort), 2)
            j_info["j_cohort_sh_clr_mean"] = round(mean(r["shots_shelter_clear"] for r in j_cohort), 2)
            j_info["j_cohort_adv_mean"] = round(mean(r["total_adv_m"] for r in j_cohort), 2)

        # Holds summary
        pholds = [h for h in hold_rows if h["panel"] == panel]
        hold_sum = {}
        for arm_lbl in ("A", "J"):
            hs = [h for h in pholds if h["arm"] == arm_lbl]
            if hs:
                hold_sum[arm_lbl] = dict(
                    n=len(hs),
                    dur_med_s=round(median(h["dur_s"] for h in hs), 2),
                    fired_gt0=sum(1 for h in hs if h["shots"] > 0),
                    reasons=dict(Counter(h["reason"] for h in hs)),
                )

        out[key] = dict(
            n_a=len(side_a), n_b=len(side_b),
            meat_shield_t0=ms, j_cohort=j_info, holds=hold_sum, metrics=comp,
        )
    return out


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("out_dir", type=Path)
    ap.add_argument("inputs", nargs="+", type=Path)
    args = ap.parse_args()

    rpts = iter_rpts(args.inputs)
    if not rpts:
        raise SystemExit("No .rpt files found")

    actors, holds = [], []
    for rpt in rpts:
        a, h = analyze_mission(rpt)
        actors.extend(a)
        holds.extend(h)

    args.out_dir.mkdir(parents=True, exist_ok=True)
    write_csv(args.out_dir / "actors.csv", actors)
    write_csv(args.out_dir / "holds.csv", holds)
    summary = summarize_paired(actors, holds)
    (args.out_dir / "summary.json").write_text(json.dumps(summary, indent=2) + "\n")

    for k, s in summary.items():
        print(f"\n=== {k} (A={s['n_a']}, B={s['n_b']}) ===")
        if s["meat_shield_t0"]:
            ms = s["meat_shield_t0"]
            print(f"  t=0 meat-shield: front nonP={ms['front_nonperson_t0']}/{ms['front_n']} leg={ms['front_legacy_t0']}/{ms['front_n']} | rear nonP={ms['rear_nonperson_t0']}/{ms['rear_n']} leg={ms['rear_legacy_t0']}/{ms['rear_n']}")
        print(f"  J cohort: {s['j_cohort']}")
        print(f"  Holds:    {s['holds']}")
        for m in ("torso_prot_s", "legacy_prot_s", "exp_still_s", "torso_eye5_s", "torso_tk5_s",
                  "torso_sup_wait_s", "torso_qblind_eye_s", "shots", "shots_shelter_clear",
                  "shots_hold", "lull_qb_s", "lull_adv_m", "shift_shots", "post_end_adv_m", "total_adv_m"):
            if m in s["metrics"]:
                v = s["metrics"][m]
                print(f"    {m:20s}: A={v['a_mean']:6.2f}  B={v['b_mean']:6.2f}  diff={v['diff_mean']:+6.2f} (med={v['diff_med']:+6.2f}, [{v['diff_min']:+.2f}, {v['diff_max']:+.2f}])")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
