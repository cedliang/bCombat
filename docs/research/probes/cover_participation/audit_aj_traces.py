"""Re-examine saved reachable-cover A/J formation traces for participation from shelter.

Reads the original verified RPTs (e.g. tmp/reachable_cover_research/openVerified and
field/gate) without mutating them. Produces mission-level, team-level, actor-level,
sheltered-episode and divergence timelines, while explicitly documenting what 4 Hz
chest-ray traces can and cannot establish.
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
RC_DIR = HERE.parent / "reachable_cover"
sys.path.insert(0, str(RC_DIR))
sys.path.insert(0, str(HERE.parent))

from evidence import read as rc_read  # noqa: E402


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


def extract_episodes(seq: list[list], shots_t: list[float], passes_t: list[float],
                     team_shots_t: list[float], window_end: float) -> list[dict]:
    """Identify contiguous screened stationary ('sheltered pause') and exposed stationary intervals.

    A sample s in seq has:
      s[2]=step, s[3]=t_rel, s[4]=alive, s[5]=pos_rel, s[6]=goal_dist, s[7]=speed,
      s[8]=cmd, s[9]=slot_gap, s[10]=exposed, s[11]=alive_east, s[12]=cover_moving,
      s[13]=owner_holds, s[14]=hop_active, s[15]=local, s[16]=stance.
    """
    episodes: list[dict] = []
    cur: dict | None = None

    def close(ep: dict, end_t: float, censored: bool) -> None:
        dur = end_t - ep["start_t"]
        ep["end_t"] = round(end_t, 3)
        ep["dur_s"] = round(dur, 3)
        ep["censored"] = int(censored)
        s0, s1 = ep["start_t"], end_t
        ep_shots = [t for t in shots_t if s0 - 0.001 <= t <= s1 + 0.001]
        adj_shots = [t for t in shots_t if s0 - 2.0 <= t <= s1 + 2.0]
        ep_passes = [t for t in passes_t if s0 - 0.001 <= t <= s1 + 0.001]
        lead_passes = [t for t in passes_t if s0 - 2.0 <= t <= s1 + 0.001]
        later_passes = [t for t in passes_t if s0 + 2.0 <= t <= s1 + 0.001]
        team_act = [t for t in team_shots_t if s0 <= t <= s1]
        ep["shots_in"] = len(ep_shots)
        ep["shots_adj2s"] = len(adj_shots)
        ep["passes_in"] = len(ep_passes)
        ep["passes_lead2s"] = len(lead_passes)
        ep["passes_after2s"] = len(later_passes)
        ep["team_shots_in"] = len(team_act)
        if ep["kind"] == "sheltered_pause":
            if ep["shots_in"] > 0:
                ep["class"] = "active_in_shelter"
            elif ep["shots_adj2s"] > 0:
                ep["class"] = "active_boundary"
            elif ep["passes_after2s"] > 0 or (dur <= 4.0 and ep["passes_lead2s"] > 0):
                ep["class"] = "silent_under_pressure"
            else:
                ep["class"] = "silent_unexplained"
        else:
            ep["class"] = "exposed_firing" if ep["shots_in"] > 0 else "exposed_silent"
        episodes.append(ep)

    for i, s in enumerate(seq):
        t = s[3]
        alive = s[4]
        if not alive or s[11] == 0:
            if cur is not None:
                close(cur, t, censored=True)
                cur = None
            continue
        exposed = bool(s[10])
        still = s[7] < 0.3
        kind = None
        if not exposed and still:
            kind = "sheltered_pause"
        elif exposed and still:
            kind = "exposed_pause"

        dt = (seq[i + 1][3] - t) if i + 1 < len(seq) else max(0.0, window_end - t)
        if kind is None:
            if cur is not None:
                close(cur, t, censored=False)
                cur = None
            continue
        if cur is not None and cur["kind"] != kind:
            close(cur, t, censored=False)
            cur = None
        if cur is None:
            cur = {
                "kind": kind,
                "start_t": round(t, 3),
                "samples": 0,
                "hold_samples": 0,
                "move_samples": 0,
                "stances": Counter(),
                "cmds": Counter(),
                "start_pos": s[5],
                "end_pos": s[5],
            }
        cur["samples"] += 1
        cur["hold_samples"] += int(bool(s[13]))
        cur["move_samples"] += int(bool(s[12]))
        cur["stances"][s[16]] += 1
        cur["cmds"][s[8] or "NONE"] += 1
        cur["end_pos"] = s[5]
        cur["_last_end"] = t + dt

    if cur is not None:
        close(cur, cur.get("_last_end", window_end), censored=True)

    for ep in episodes:
        ep["dominant_stance"] = ep["stances"].most_common(1)[0][0]
        ep["dominant_cmd"] = ep["cmds"].most_common(1)[0][0]
        ep["hold_frac"] = round(ep["hold_samples"] / max(1, ep["samples"]), 3)
        ep["move_frac"] = round(ep["move_samples"] / max(1, ep["samples"]), 3)
        ep["drift_m"] = round(dist(ep["start_pos"][:2], ep["end_pos"][:2]), 2)
        del ep["stances"], ep["cmds"], ep["start_pos"], ep["end_pos"], ep["_last_end"]
    return episodes


def analyze_mission(path: Path) -> tuple[list[dict], list[dict], list[dict], list[dict]]:
    meta, data = rc_read(path)
    scene = meta["params"][1]
    rotation = meta["params"][3]
    shadow = int(meta["design"][2])
    run_id = meta["run"]
    field_row = next(r for r in data if r[0] == "field")
    end_row = next(r for r in data if r[0] == "fieldEnd")
    zero = field_row[1]
    window_end = end_row[1] - zero

    # Partition rows by actor and site.
    live_by_actor: dict[int, list[list]] = defaultdict(list)
    shots_by_actor: dict[int, list[float]] = defaultdict(list)
    throws_by_actor: dict[int, list[float]] = defaultdict(list)
    passes_by_actor: dict[int, list[float]] = defaultdict(list)
    owner_by_actor: dict[int, list[list]] = defaultdict(list)
    choose_by_actor: dict[int, list[list]] = defaultdict(list)
    shadow_by_key: dict[tuple[int, int], list] = {}
    apply_by_key: dict[tuple[int, int], list] = {}
    options_by_key: dict[tuple[int, int], list[list]] = defaultdict(list)

    for r in data:
        tag = r[0]
        if tag == "live":
            live_by_actor[r[1]].append(r)
        elif tag == "fired" and r[2] >= zero:
            if r[3]:
                throws_by_actor[r[1]].append(r[2] - zero)
            else:
                shots_by_actor[r[1]].append(r[2] - zero)
        elif tag == "pass" and r[2] >= zero:
            passes_by_actor[r[1]].append(r[2] - zero)
        elif tag == "owner" and r[2][0] >= zero:
            owner_by_actor[r[1]].append(r)
        elif tag == "choose" and r[3] >= zero:
            choose_by_actor[r[1]].append(r)
        elif tag == "shadow":
            shadow_by_key[(r[1], r[2])] = r
        elif tag == "apply":
            apply_by_key[(r[1], r[2])] = r
        elif tag == "option":
            options_by_key[(r[1], r[2])].append(r)

    actor_rows: list[dict] = []
    episode_rows: list[dict] = []
    release_rows: list[dict] = []
    divergence_rows: list[dict] = []

    design = meta["design"][3]
    for site, arm, variant_set in design:
        group_idx = (site + rotation - 1) % 4
        contrast = ["A", "J", "J", "A"][group_idx] if scene in ("lots", "lotsAA") else arm
        team_actors = list(range(site * 10, site * 10 + 6))
        team_shots = sorted(t for a in team_actors for t in shots_by_actor[a])

        for actor in team_actors:
            seq = live_by_actor[actor]
            shots_t = sorted(shots_by_actor[actor])
            throws_t = sorted(throws_by_actor[actor])
            passes_t = sorted(passes_by_actor[actor])
            owners = owner_by_actor[actor]

            # Time-weighted totals using actual sample spacing.
            tot_t = 0.0
            exp_t = 0.0
            exp_still_t = 0.0
            exp_move_t = 0.0
            scr_t = 0.0
            scr_still_t = 0.0
            scr_move_t = 0.0
            hold_t = 0.0
            hold_scr_t = 0.0
            cov_move_t = 0.0
            t_first_scr = None
            t_first_sust_scr = None
            sust_start = None

            for i, s in enumerate(seq):
                if not s[4] or s[11] == 0:
                    sust_start = None
                    continue
                t = s[3]
                dt = (seq[i + 1][3] - t) if i + 1 < len(seq) else max(0.0, window_end - t)
                tot_t += dt
                exposed = bool(s[10])
                still = s[7] < 0.3
                if exposed:
                    exp_t += dt
                    if still:
                        exp_still_t += dt
                    else:
                        exp_move_t += dt
                    sust_start = None
                else:
                    scr_t += dt
                    if still:
                        scr_still_t += dt
                    else:
                        scr_move_t += dt
                    if t_first_scr is None:
                        t_first_scr = t
                    if sust_start is None:
                        sust_start = t
                    elif t_first_sust_scr is None and (t - sust_start) >= 0.999:
                        t_first_sust_scr = sust_start
                if s[13]:
                    hold_t += dt
                    if not exposed:
                        hold_scr_t += dt
                if s[12]:
                    cov_move_t += dt

            # Classify every shot by whether actor was screened at nearest <=0.25s live sample.
            shots_screened = 0
            shots_hold = 0
            shots_exposed = 0
            for st in shots_t:
                nearest = min(seq, key=lambda r: abs(r[3] - st)) if seq else None
                if nearest and nearest[4]:
                    if not nearest[10]:
                        shots_screened += 1
                    else:
                        shots_exposed += 1
                    if nearest[13]:
                        shots_hold += 1

            # Extract contiguous sheltered and exposed stationary episodes.
            eps = extract_episodes(seq, shots_t, passes_t, team_shots, window_end)
            sheltered_eps = [e for e in eps if e["kind"] == "sheltered_pause" and e["dur_s"] >= 1.0]
            exposed_eps = [e for e in eps if e["kind"] == "exposed_pause" and e["dur_s"] >= 1.0]

            for e in sheltered_eps + exposed_eps:
                episode_rows.append(dict(
                    run=run_id, scene=scene, rotation=rotation, shadow=shadow,
                    site=site, set=variant_set, arm=arm, contrast=contrast, actor=actor, **e
                ))

            # Track cover holds and post-release movement/re-engagement.
            holds_started = 0
            holds_released = 0
            holds_censored = 0
            for idx_o, o in enumerate(owners):
                phase = o[2][2]
                if phase == "holding":
                    holds_started += 1
                    t_hold = o[2][0] - zero
                    rel = next((x for x in owners[idx_o + 1:] if x[2][2] == "released"), None)
                    if rel is None:
                        holds_censored += 1
                        release_rows.append(dict(
                            run=run_id, scene=scene, rotation=rotation, shadow=shadow,
                            site=site, arm=arm, contrast=contrast, actor=actor,
                            t_hold=round(t_hold, 3), t_rel="", hold_dur=round(window_end - t_hold, 3),
                            rel_reason="censored", rel_outcome="",
                            shots_during_hold=sum(t_hold <= t <= window_end for t in shots_t),
                            passes_during_hold=sum(t_hold <= t <= window_end for t in passes_t),
                            post_disp3m_s="", post_goal_gain_m="", post_shots="",
                        ))
                    else:
                        holds_released += 1
                        t_rel = rel[2][0] - zero
                        next_req = next((x[2][0] - zero for x in owners[idx_o + 1:]
                                         if x[2][0] > rel[2][0] and x[2][2] == "requested"), window_end)
                        post_seq = [s for s in seq if s[4] and t_rel <= s[3] <= next_req]
                        disp3_s = ""
                        goal_gain = ""
                        if post_seq:
                            p0 = post_seq[0][5]
                            g0 = post_seq[0][6]
                            goal_gain = round(g0 - post_seq[-1][6], 2)
                            for ps in post_seq:
                                if dist(p0[:2], ps[5][:2]) >= 3.0:
                                    disp3_s = round(ps[3] - t_rel, 3)
                                    break
                        release_rows.append(dict(
                            run=run_id, scene=scene, rotation=rotation, shadow=shadow,
                            site=site, arm=arm, contrast=contrast, actor=actor,
                            t_hold=round(t_hold, 3), t_rel=round(t_rel, 3),
                            hold_dur=round(t_rel - t_hold, 3),
                            rel_reason=rel[2][5], rel_outcome=rel[2][4],
                            shots_during_hold=sum(t_hold <= t <= t_rel for t in shots_t),
                            passes_during_hold=sum(t_hold <= t <= t_rel for t in passes_t),
                            post_disp3m_s=disp3_s, post_goal_gain_m=goal_gain,
                            post_shots=sum(t_rel <= t <= next_req for t in shots_t),
                        ))

            # Record J-selected additions and their shadow alternative + subsequent actor history.
            for c in choose_by_actor[actor]:
                c_idx = c[2]
                opts = options_by_key.get((actor, c_idx), [])
                chosen_opt = next((o for o in opts if o[3] == "cover" and o[5] == c[19]), None)
                is_j_add = bool(chosen_opt and chosen_opt[8] >= 0)
                sh = shadow_by_key.get((actor, c_idx))
                ap = apply_by_key.get((actor, c_idx))
                if is_j_add or (sh and (c[17] != sh[4] or (c[19] and sh[6] and dist(c[19][:2], sh[6][:2]) > 0.15))):
                    t_dec = c[3] - zero
                    after_seq = [s for s in seq if s[4] and s[3] >= t_dec]
                    after_scr_s = sum(0.25 for s in after_seq if not s[10])
                    after_scr_still_s = sum(0.25 for s in after_seq if not s[10] and s[7] < 0.3)
                    after_exp_still_s = sum(0.25 for s in after_seq if s[10] and s[7] < 0.3)
                    after_shots = sum(t >= t_dec for t in shots_t)
                    after_passes = sum(t >= t_dec for t in passes_t)
                    after_gain = round(after_seq[0][6] - after_seq[-1][6], 2) if after_seq else 0.0
                    divergence_rows.append(dict(
                        run=run_id, scene=scene, rotation=rotation, shadow=shadow,
                        site=site, arm=arm, contrast=contrast, actor=actor,
                        choice_idx=c_idx, t_dec=round(t_dec, 3),
                        trigger=c[7], intent=c[9], source=c[10],
                        choice=c[17], score=round(c[18], 2),
                        is_j_add=int(is_j_add),
                        other_arm=sh[3] if sh else "",
                        other_choice=sh[4] if sh else "",
                        other_score=round(sh[5], 2) if sh else "",
                        applied=ap[4] if ap else "",
                        after_s=round(window_end - t_dec, 2),
                        after_scr_s=round(after_scr_s, 2),
                        after_scr_still_s=round(after_scr_still_s, 2),
                        after_exp_still_s=round(after_exp_still_s, 2),
                        after_shots=after_shots,
                        after_passes=after_passes,
                        after_gain_m=after_gain,
                    ))

            alive_seq = [s for s in seq if s[4]]
            goal_gain_total = round(alive_seq[0][6] - alive_seq[-1][6], 2) if alive_seq else 0.0
            silent_unexp_s = sum(e["dur_s"] for e in sheltered_eps if e["class"] == "silent_unexplained")
            silent_press_s = sum(e["dur_s"] for e in sheltered_eps if e["class"] == "silent_under_pressure")
            active_sh_s = sum(e["dur_s"] for e in sheltered_eps if e["class"] in ("active_in_shelter", "active_boundary"))
            longest_sh = max((e["dur_s"] for e in sheltered_eps), default=0.0)
            longest_silent_sh = max(
                (e["dur_s"] for e in sheltered_eps if e["class"] == "silent_unexplained"), default=0.0
            )
            longest_exp_still = max((e["dur_s"] for e in exposed_eps), default=0.0)

            actor_rows.append(dict(
                run=run_id, scene=scene, rotation=rotation, shadow=shadow,
                site=site, set=variant_set, arm=arm, contrast=contrast, actor=actor,
                role="TL" if actor % 10 == 0 else "AR" if actor % 10 == 1 else "R",
                tot_s=round(tot_t, 2),
                exp_s=round(exp_t, 2),
                exp_still_s=round(exp_still_t, 2),
                exp_move_s=round(exp_move_t, 2),
                scr_s=round(scr_t, 2),
                scr_still_s=round(scr_still_t, 2),
                scr_move_s=round(scr_move_t, 2),
                hold_s=round(hold_t, 2),
                hold_scr_s=round(hold_scr_t, 2),
                cov_move_s=round(cov_move_t, 2),
                t_first_scr="" if t_first_scr is None else round(t_first_scr, 2),
                t_first_sust_scr="" if t_first_sust_scr is None else round(t_first_sust_scr, 2),
                shots=len(shots_t),
                shots_screened=shots_screened,
                shots_hold=shots_hold,
                shots_exposed=shots_exposed,
                throws=len(throws_t),
                passes=len(passes_t),
                goal_gain_m=goal_gain_total,
                sh_active_s=round(active_sh_s, 2),
                sh_silent_press_s=round(silent_press_s, 2),
                sh_silent_unexp_s=round(silent_unexp_s, 2),
                longest_sh_s=round(longest_sh, 2),
                longest_silent_unexp_s=round(longest_silent_sh, 2),
                longest_exp_still_s=round(longest_exp_still, 2),
                holds_started=holds_started,
                holds_released=holds_released,
                holds_censored=holds_censored,
            ))

    return actor_rows, episode_rows, release_rows, divergence_rows


def summarize(actor_rows: list[dict], episode_rows: list[dict],
              release_rows: list[dict], divergence_rows: list[dict]) -> dict:
    summary: dict = {}
    groups = sorted({(r["scene"], r["shadow"]) for r in actor_rows})
    for scene, shadow in groups:
        sub = [r for r in actor_rows if (r["scene"], r["shadow"]) == (scene, shadow)]
        runs = sorted({r["run"] for r in sub})
        by_contrast = defaultdict(list)
        for r in sub:
            by_contrast[r["contrast"]].append(r)

        # Within-mission paired differences (J minus A).
        paired = defaultdict(list)
        for run in runs:
            ra = [r for r in sub if r["run"] == run and r["contrast"] == "A"]
            rj = [r for r in sub if r["run"] == run and r["contrast"] == "J"]
            if not ra or not rj:
                continue
            for col in [
                "exp_s", "exp_still_s", "exp_move_s", "scr_s", "scr_still_s",
                "hold_s", "hold_scr_s", "shots", "shots_screened", "shots_hold",
                "shots_exposed", "goal_gain_m", "sh_active_s", "sh_silent_press_s",
                "sh_silent_unexp_s", "longest_silent_unexp_s", "longest_exp_still_s",
                "holds_started", "holds_released", "holds_censored",
            ]:
                paired[col].append(mean(r[col] for r in rj) - mean(r[col] for r in ra))
            fa = [r["t_first_scr"] for r in ra if r["t_first_scr"] != ""]
            fj = [r["t_first_scr"] for r in rj if r["t_first_scr"] != ""]
            paired["ever_scr_share"].append(len(fj) / len(rj) - len(fa) / len(ra))

        ep_sub = [e for e in episode_rows if (e["scene"], e["shadow"]) == (scene, shadow) and e["kind"] == "sheltered_pause"]
        ep_counts = {
            c: dict(Counter(e["class"] for e in ep_sub if e["contrast"] == c))
            for c in sorted(by_contrast)
        }
        ep_dur_sum = {
            c: {
                k: round(sum(e["dur_s"] for e in ep_sub if e["contrast"] == c and e["class"] == k), 1)
                for k in ("active_in_shelter", "active_boundary", "silent_under_pressure", "silent_unexplained")
            }
            for c in sorted(by_contrast)
        }
        ep_censored = {
            c: {
                "total": sum(1 for e in ep_sub if e["contrast"] == c),
                "censored": sum(e["censored"] for e in ep_sub if e["contrast"] == c),
                "ge_15s": sum(1 for e in ep_sub if e["contrast"] == c and e["dur_s"] >= 15.0),
                "ge_15s_silent_unexp": sum(
                    1 for e in ep_sub
                    if e["contrast"] == c and e["dur_s"] >= 15.0 and e["class"] == "silent_unexplained"
                ),
            }
            for c in sorted(by_contrast)
        }

        rel_sub = [r for r in release_rows if (r["scene"], r["shadow"]) == (scene, shadow)]
        rel_stats = {}
        for c in sorted(by_contrast):
            rc = [r for r in rel_sub if r["contrast"] == c]
            released = [r for r in rc if r["rel_reason"] != "censored"]
            gains = [r["post_goal_gain_m"] for r in released if r["post_goal_gain_m"] != ""]
            disp3 = [r["post_disp3m_s"] for r in released if r["post_disp3m_s"] != ""]
            rel_stats[c] = {
                "holds": len(rc),
                "released": len(released),
                "censored": len(rc) - len(released),
                "reasons": dict(Counter(r["rel_reason"] for r in rc)),
                "hold_dur_median_s": round(median([r["hold_dur"] for r in rc]), 2) if rc else None,
                "shots_in_hold_nonzero": sum(1 for r in rc if r["shots_during_hold"] > 0),
                "post_disp3m_count": len(disp3),
                "post_disp3m_median_s": round(median(disp3), 2) if disp3 else None,
                "post_goal_gain_mean_m": round(mean(gains), 2) if gains else None,
            }

        arm_means = {}
        for c, rows in by_contrast.items():
            t_scr = [r["t_first_scr"] for r in rows if r["t_first_scr"] != ""]
            t_sust = [r["t_first_sust_scr"] for r in rows if r["t_first_sust_scr"] != ""]
            arm_means[c] = {
                "actors": len(rows),
                "exp_s": round(mean(r["exp_s"] for r in rows), 2),
                "exp_still_s": round(mean(r["exp_still_s"] for r in rows), 2),
                "exp_move_s": round(mean(r["exp_move_s"] for r in rows), 2),
                "scr_s": round(mean(r["scr_s"] for r in rows), 2),
                "scr_still_s": round(mean(r["scr_still_s"] for r in rows), 2),
                "hold_s": round(mean(r["hold_s"] for r in rows), 2),
                "shots": round(mean(r["shots"] for r in rows), 2),
                "shots_screened": round(mean(r["shots_screened"] for r in rows), 2),
                "shots_hold": round(mean(r["shots_hold"] for r in rows), 2),
                "shots_exposed": round(mean(r["shots_exposed"] for r in rows), 2),
                "goal_gain_m": round(mean(r["goal_gain_m"] for r in rows), 2),
                "sh_active_s": round(mean(r["sh_active_s"] for r in rows), 2),
                "sh_silent_press_s": round(mean(r["sh_silent_press_s"] for r in rows), 2),
                "sh_silent_unexp_s": round(mean(r["sh_silent_unexp_s"] for r in rows), 2),
                "ever_scr": len(t_scr),
                "t_first_scr_median_s": round(median(t_scr), 2) if t_scr else None,
                "ever_sust_scr": len(t_sust),
                "t_first_sust_scr_median_s": round(median(t_sust), 2) if t_sust else None,
            }

        key = f"{scene}_shadow{shadow}"
        summary[key] = {
            "missions": len(runs),
            "means": arm_means,
            "paired_J_minus_A": {
                k: round(mean(v), 3) for k, v in paired.items()
            },
            "paired_wins_J_less_exp_still": sum(1 for x in paired["exp_still_s"] if x < 0),
            "paired_wins_J_more_scr": sum(1 for x in paired["scr_s"] if x > 0),
            "paired_wins_J_more_sh_active": sum(1 for x in paired["sh_active_s"] if x > 0),
            "paired_wins_J_more_sh_silent_unexp": sum(1 for x in paired["sh_silent_unexp_s"] if x > 0),
            "sheltered_episodes_counts": ep_counts,
            "sheltered_episodes_dur_s": ep_dur_sum,
            "sheltered_episodes_censored": ep_censored,
            "releases": rel_stats,
        }

    # Summarize actual J additions selected in lots (with and without shadow).
    j_adds = [d for d in divergence_rows if d["is_j_add"] == 1 and d["arm"] == "J"]
    if j_adds:
        by_alt = defaultdict(list)
        for d in j_adds:
            k = d["other_choice"] or ("light_no_shadow" if not d["shadow"] else "none")
            by_alt[k].append(d)
        summary["j_additions"] = {
            k: {
                "count": len(v),
                "applied_move": sum(1 for x in v if x["applied"] == "move"),
                "after_scr_s_mean": round(mean(x["after_scr_s"] for x in v), 2),
                "after_scr_still_s_mean": round(mean(x["after_scr_still_s"] for x in v), 2),
                "after_exp_still_s_mean": round(mean(x["after_exp_still_s"] for x in v), 2),
                "after_shots_mean": round(mean(x["after_shots"] for x in v), 2),
                "after_shots_zero": sum(1 for x in v if x["after_shots"] == 0),
                "after_gain_mean_m": round(mean(x["after_gain_m"] for x in v), 2),
            }
            for k, v in sorted(by_alt.items())
        }
    return summary


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("inputs", type=Path, nargs="+")
    args = parser.parse_args()

    rpts = iter_rpts(args.inputs)
    if not rpts:
        raise SystemExit("No RPT files found.")

    all_actors, all_eps, all_rels, all_divs = [], [], [], []
    for p in rpts:
        a, e, r, d = analyze_mission(p)
        all_actors.extend(a)
        all_eps.extend(e)
        all_rels.extend(r)
        all_divs.extend(d)

    args.out.mkdir(parents=True, exist_ok=True)
    write_csv(args.out / "actors.csv", all_actors)
    write_csv(args.out / "episodes.csv", all_eps)
    write_csv(args.out / "releases.csv", all_rels)
    write_csv(args.out / "divergences.csv", all_divs)
    summary = summarize(all_actors, all_eps, all_rels, all_divs)
    (args.out / "summary.json").write_text(json.dumps(summary, indent=2) + "\n")
    print(json.dumps(summary, indent=2))


if __name__ == "__main__":
    main()
