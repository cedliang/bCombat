"""Analyze controlled and natural-occurrence contact-opportunity RPT logs."""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
import statistics
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from evidence import read

CAUSE_NAMES = {
    0: "EnemyDetected",
    1: "Fire",
    2: "Hit",
    3: "EnemyNear",
    4: "Explosion",
    5: "DeadBodyGroup",
    6: "DeadBody",
    7: "Scream",
    8: "CanFire",
    9: "BulletClose",
    10: "VehicleThreat",
}

FIREABLE_CAUSES = {0, 3, 8}
VIS_THRESHOLD = 0.5


def simulate_process_queue(entries, prior_targets, sup_active):
    """Mirror process_danger_queue stage-by-stage on pre-batch snapshot (read-only).

    Returns per-entry fate:
      filtered_cause9 / filtered_cause_1_6 / filtered_other / dedup /
      c0_unseen / c0_first_contact / processed_selected / processed_outranked
    """
    processed = set()
    detected_c0 = {e[2] for e in entries if e[0] == 0 and e[2]}
    had_contact = None
    sel_prio = -1
    sel_idx = -1
    fates = []

    for idx, e in enumerate(entries):
        cause, prio, eid, _alive, _hostile, _dpd, filter_reason = e[:7]
        kn = e[8]  # [gKnows, uKnows, seenGE0, seenGT0, seenT, seenAge, side, err, ign, inTargets]
        if filter_reason != "pass":
            fates.append(f"filter:{filter_reason}")
            continue
        key = f"{eid}-{cause}"
        if key in processed:
            fates.append("dedup")
            continue
        if cause == 0:
            if not kn[2]:  # lastSeen >= 0
                fates.append("c0_unseen")
                continue
            if had_contact is None:
                other_live = [t for t in prior_targets if t not in detected_c0]
                had_contact = bool(sup_active or other_live)
            if had_contact:
                fates.append("c0_first_contact")
                continue
            had_contact = True
        processed.add(key)
        if prio > sel_prio:
            sel_prio = prio
            sel_idx = idx
            fates.append("processed_candidate")
        else:
            fates.append("processed_outranked")

    for idx in range(len(fates)):
        if fates[idx] == "processed_candidate":
            fates[idx] = "selected" if idx == sel_idx else "processed_outranked"
    return fates, sel_idx


def reassemble_batches(rows):
    """Support both inline batch entries and split ["batch",...,n] + ["bEnt",seq,i,entry] rows."""
    ents_by_seq = defaultdict(list)
    for r in rows:
        if r[0] == "bEnt":
            ents_by_seq[r[1]].append((r[2], r[3]))
    out = []
    for r in rows:
        if r[0] != "batch":
            continue
        r2 = list(r)
        if isinstance(r2[8], int):
            seq = r2[2]
            expected_n = r2[8]
            items = sorted(ents_by_seq.get(seq, []), key=lambda x: x[0])
            if len(items) != expected_n:
                raise ValueError(f"Batch {seq}: expected {expected_n} bEnt rows, found {len(items)}")
            r2[8] = [x[1] for x in items]
        out.append(r2)
    return out


def reassemble_obs(rows):
    """Support both legacy ["obs",t,f,uRows,pRows] and split ["obsU",t,f,uRow,uPairs] rows."""
    by_tf = defaultdict(lambda: [[], []])
    order = []
    legacy = []
    for r in rows:
        if r[0] == "obs":
            legacy.append(r)
        elif r[0] == "obsU":
            t, f, urow, upairs = r[1], r[2], r[3], r[4]
            key = (t, f)
            if key not in by_tf:
                order.append(key)
            by_tf[key][0].append(urow)
            uid = urow[0]
            for p in upairs:
                by_tf[key][1].append([uid] + p)
    if legacy:
        return legacy
    return [["obs", t, f, by_tf[(t, f)][0], by_tf[(t, f)][1]] for (t, f) in order]


def summarize_controlled(paths):
    """Print and return the stage-by-stage summary of controlled cases."""
    missions = []
    for path in paths:
        meta, rows = read(path)
        if meta["scene"] not in ("controlled", "controlled_lof"):
            raise ValueError(f"{path}: expected a controlled mission")
        cases = []
        missions.append({"file": path.name, "scene": meta["scene"], "cycle": meta["cycle"], "cases": cases})
        print(f"\n=== CONTROLLED: {Path(path).name} (scene={meta['scene']}, base={meta['baseline'][:7]}, pbo={meta['pbo'][:12]}) ===")
        batches_by_case = defaultdict(list)
        for b in reassemble_batches(rows):
            batches_by_case[b[1]].append(b)
        engages_by_case = defaultdict(list)
        preconfirm_by_case = {}
        results = []
        for r in rows:
            tag = r[0]
            if tag == "fireEngage":
                engages_by_case[r[1]].append(r)
            elif tag == "preConfirmCheck":
                preconfirm_by_case[r[1]] = r
            elif tag == "caseResult":
                results.append(r)

        if not results:
            raise ValueError(f"{path}: no controlled results")
        hdr = f"{'Case':26s} | {'Batch':14s} | {'Selected':9s} | {'SyncTask':11s} | {'MidTask':11s} | {'Shots':5s} | {'Alert':5s} | {'Rev':3s} | {'Stage / Lost Alternative'}"
        print(hdr)
        print("-" * len(hdr))
        for res in results:
            _, cname, pre_c, sync_r, mid_r, end_r, post_c = res
            bs = batches_by_case.get(cname, [])
            case = dict(case=cname, batch_count=len(bs), before=pre_c, sync=sync_r,
                        mid=mid_r, end=end_r, after=post_c)
            cases.append(case)
            if not bs:
                print(f"{cname:26s} | NO BATCH RECORDED")
                continue
            b = bs[0]
            _, _, seq, t, frame, uid, pre_u, prior_t, entries, sel, reveals, alerts, escs, trigs, tasks, post_u, post_kn, stats_d, ms = b
            fates, sel_idx = simulate_process_queue(entries, prior_t, pre_u[16])
            batch_desc = ",".join(f"C{e[0]}({e[2] or '-'})" for e in entries) or "empty"
            sel_desc = f"C{sel[0]}({sel[1] or '-'})" if sel else "none"
            sync_task = f"{sync_r[0].replace('bcombat_fnc_task_', '')}:{sync_r[1]}" if sync_r[0] else "-"
            mid_task = f"{mid_r[0].replace('bcombat_fnc_task_', '')}:{mid_r[1]}" if mid_r[0] else "-"
            shots = end_r[2]
            alert_val = sync_r[2]
            rev_cnt = sum(1 for rv in reveals if rv[3])

            # Describe what happened to each non-selected fireable alternative
            notes = []
            if sel_idx >= 0:
                se = entries[sel_idx]
                sel_elig = se[13]
                # Check if reveal changed knprec for preconfirm Cause 0
                if sel_elig == "knprec_c03" and post_kn[sel_idx] < 2 and se[11] > VIS_THRESHOLD:
                    sel_elig = "eligible_after_reveal"
                if tasks:
                    notes.append(f"sel->{tasks[0][4]}({tasks[0][2]})")
                else:
                    notes.append(f"sel_veto:{sel_elig}")
            else:
                notes.append("none_selected")

            for i, e in enumerate(entries):
                if i == sel_idx:
                    continue
                if e[0] in FIREABLE_CAUSES:
                    elig = e[13]
                    # For preconfirm Cause 0, check if it would have been eligible after reveal
                    if elig == "knprec_c03" and e[11] > VIS_THRESHOLD and e[8][2] and e[10] < 75:
                        elig = "eligible_if_revealed"
                    notes.append(f"alt[{e[2]}:{fates[i]},elig={elig},admit={e[14]}]")
            if cname in preconfirm_by_case:
                pc = preconfirm_by_case[cname]
                notes.append(f"preConfirm={pc[4]}")
            engs = engages_by_case.get(cname, [])
            if engs and engs[0][5] != engs[0][6]:
                notes.append(f"execSub:{engs[0][5]}->{engs[0][6]}")
            elif sync_r[1] and mid_r[1] and sync_r[1] != mid_r[1]:
                notes.append(f"execSub:{sync_r[1]}->{mid_r[1]}")

            case.update(entries=entries, selected=sel, fates=fates, tasks=tasks,
                        shots=shots, reveals=reveals, notes=notes)
            print(
                f"{cname:26s} | {batch_desc:14s} | {sel_desc:9s} | {sync_task:11s} | {mid_task:11s} | {shots:5d} | {alert_val:5.1f} | {rev_cnt:3d} | {'; '.join(notes)}"
            )
    return missions


def build_visibility_windows(obs_rows):
    """Reconstruct geometric opportunity windows per (unit, enemy) from 10 Hz observer rows.

    Returns dict[(uId, eId)] -> list of dicts {t_open, t_close, duration, samples, ever_fire_los, max_vis}.
    """
    # Track active open interval per (u, e)
    active = {}
    windows = defaultdict(list)
    last_t = None

    for r in obs_rows:
        t = r[1]
        pairs = r[4]
        present_open = set()
        for p in pairs:
            uid, eid, vis, fire_los, dist, ang, knows, seen, kerr = p
            key = (uid, eid)
            if vis > VIS_THRESHOLD:
                present_open.add(key)
                if key not in active:
                    active[key] = {
                        "t_open": t,
                        "t_last": t,
                        "samples": 1,
                        "ever_fire_los": bool(fire_los),
                        "max_vis": vis,
                        "min_dist": dist,
                        "min_ang": ang,
                        "ever_seen": bool(seen),
                        "ever_knows": knows > 0,
                    }
                else:
                    w = active[key]
                    w["t_last"] = t
                    w["samples"] += 1
                    w["ever_fire_los"] = w["ever_fire_los"] or bool(fire_los)
                    w["max_vis"] = max(w["max_vis"], vis)
                    w["min_dist"] = min(w["min_dist"], dist)
                    w["min_ang"] = min(w["min_ang"], ang)
                    w["ever_seen"] = w["ever_seen"] or bool(seen)
                    w["ever_knows"] = w["ever_knows"] or (knows > 0)
        # Close any previously open intervals not open at this sample
        for key in list(active.keys()):
            if key not in present_open:
                w = active.pop(key)
                w["t_close"] = t
                w["duration"] = round(max(0.05, t - w["t_open"]), 3)
                windows[key].append(w)
        last_t = t

    # Close remaining open intervals at end of observation window
    if last_t is not None:
        for key, w in active.items():
            w["t_close"] = last_t
            w["duration"] = round(max(0.05, last_t - w["t_open"]), 3)
            w["censored_end"] = True
            windows[key].append(w)

    return windows


def find_enclosing_window(windows, uid, eid, t):
    for w in windows.get((uid, eid), []):
        if w["t_open"] - 0.15 <= t <= w["t_close"] + 0.15:
            return w
    return None


def analyze_natural_mission(path):
    """Analyze one independent natural-occurrence mission."""
    meta, rows = read(path)
    scene = meta["scene"]
    obs_mode = meta["obs"]
    cycle = meta["cycle"]

    batches = reassemble_batches(rows)
    min_batches = [r for r in rows if r[0] == "minBatch"]
    obs_rows = reassemble_obs(rows)
    shots = [r for r in rows if r[0] == "shot"]
    hits = [r for r in rows if r[0] == "hit"]
    kills = [r for r in rows if r[0] == "kill"]
    task_reqs = [r for r in rows if r[0] == "taskReq"]
    task_rels = [r for r in rows if r[0] == "taskRel"]
    summaries = [r for r in rows if r[0] == "summary"]
    if len(summaries) != 1 or summaries[0][1:4] != [scene, obs_mode, cycle]:
        raise ValueError(f"{path}: expected one matching natural mission summary")
    summary = summaries[0]

    result = {
        "file": Path(path).name,
        "scene": scene,
        "obs": obs_mode,
        "cycle": cycle,
        "elapsed": meta.get("seconds"),
        "w_shots": summary[5][0],
        "w_hits": summary[5][1],
        "w_first_shot": summary[5][2],
        "w_first_hit": summary[5][3],
        "w_alive": summary[5][4],
        "e_shots": summary[6][0],
        "e_hits": summary[6][1],
        "e_first_shot": summary[6][2],
        "e_first_hit": summary[6][3],
        "e_alive": summary[6][4],
        "hits_by_pair": dict(summary[7]),
    }

    if obs_mode == "quiet":
        return result

    if obs_mode == "minimal":
        cause_counts = Counter()
        multi_event = 0
        multi_distinct_enemy = 0
        multi_fireable_enemy = 0
        casualty_plus_c3 = 0
        for mb in min_batches:
            raw = mb[8]
            for c, _e in raw:
                cause_counts[c] += 1
            if len(raw) >= 2:
                multi_event += 1
            enemies = {e for c, e in raw if e}
            if len(enemies) >= 2:
                multi_distinct_enemy += 1
            f_enemies = {e for c, e in raw if c in FIREABLE_CAUSES and e}
            if len(f_enemies) >= 2:
                multi_fireable_enemy += 1
            causes_here = {c for c, _e in raw}
            if 5 in causes_here and 3 in causes_here:
                casualty_plus_c3 += 1
        result.update(
            total_batches=len(min_batches),
            multi_event_batches=multi_event,
            multi_enemy_batches=multi_distinct_enemy,
            multi_fireable_batches=multi_fireable_enemy,
            casualty_plus_c3_batches=casualty_plus_c3,
            cause_counts=dict(cause_counts),
        )
        return result

    # Full observation mode analysis
    windows = build_visibility_windows(obs_rows)
    # Build per-unit geometric multi-contact overlap episodes:
    # Intervals where a living unit has vis > 0.5 to >= 2 living enemies simultaneously.
    geo_overlap_ticks = defaultdict(int)
    geo_overlap_episodes = []
    open_ep = {}
    for r in obs_rows:
        t = r[1]
        by_u = defaultdict(list)
        for p in r[4]:
            if p[2] > VIS_THRESHOLD:
                by_u[p[0]].append(p[1])
        all_u = set(by_u.keys()) | set(open_ep.keys())
        for uid in all_u:
            vis_list = sorted(by_u.get(uid, []))
            if len(vis_list) >= 2:
                geo_overlap_ticks[uid] += 1
                if uid not in open_ep:
                    open_ep[uid] = {"unit": uid, "t_start": t, "t_last": t, "enemies": set(vis_list)}
                else:
                    open_ep[uid]["t_last"] = t
                    open_ep[uid]["enemies"].update(vis_list)
            else:
                if uid in open_ep:
                    ep = open_ep.pop(uid)
                    ep["t_end"] = t
                    ep["duration"] = round(max(0.05, t - ep["t_start"]), 3)
                    ep["enemies"] = sorted(ep["enemies"])
                    geo_overlap_episodes.append(ep)
    for uid, ep in open_ep.items():
        ep["t_end"] = ep["t_last"]
        ep["duration"] = round(max(0.05, ep["t_end"] - ep["t_start"]), 3)
        ep["enemies"] = sorted(ep["enemies"])
        geo_overlap_episodes.append(ep)

    # Index responses for checking whether a discarded contact received a response before its window closed.
    # A subsequent admission, shot with matching assignment/attack target,
    # hit, or matching target/task sample counts as a response.
    def first_response_in_window(uid, eid, t_after, t_close):
        cands = []
        # 1. Subsequent task_fire admitted/refreshed on eid
        for tr in task_reqs:
            # ["taskReq", case, batchSeq, t, frame, uId, tName, prio, targetId, mode, ..., outcome, ok]
            if tr[5] == uid and tr[6] == "bcombat_fnc_task_fire" and tr[8] == eid and tr[14] and t_after < tr[3] <= t_close:
                cands.append((tr[3], "subsequent_task_fire"))
        # 2. Shot while assigned/attack target == eid
        for sh in shots:
            # ["shot", t, frame, uId, asg, atk, dir]
            if sh[3] == uid and (sh[4] == eid or sh[5] == eid) and t_after <= sh[1] <= t_close:
                cands.append((sh[1], "shot_at_target"))
        # 3. Direct hit on eid
        for ht in hits:
            # ["hit", t, frame, sId, vId]
            if ht[3] == uid and ht[4] == eid and t_after <= ht[1] <= t_close:
                cands.append((ht[1], "hit_target"))
        # 4. Native engine targeting observed at 10 Hz
        for ob in obs_rows:
            t_ob = ob[1]
            if t_after < t_ob <= t_close:
                for urow in ob[3]:
                    if urow[0] == uid and (urow[8] == eid or urow[9] == eid or urow[7] == eid):
                        cands.append((t_ob, "native_or_task_target"))
                        break
        if not cands:
            return None
        cands.sort(key=lambda x: x[0])
        return cands[0]

    cause_counts = Counter()
    batch_size_counts = Counter()
    multi_event = 0
    multi_enemy = 0
    multi_fireable_enemy = 0
    casualty_plus_c3 = 0
    batch_ms = []

    # Detailed batch-level classification counts
    cat_counts = Counter()
    discarded_traces = []

    # Also track per-window delivery taxonomy (top-down from geometric openings)
    window_taxonomy = Counter()
    total_geo_windows = 0

    # Index batches by (unit, enemy) for top-down lookup
    batches_by_unit = defaultdict(list)
    for b in batches:
        batches_by_unit[b[5]].append(b)

    for (uid, eid), wlist in windows.items():
        # Skip East units in overlap/staggered/sudden_pair (only West observer is active bCombat)
        if scene in ("overlap", "staggered", "sudden_pair") and not uid.startswith("W"):
            continue
        for w in wlist:
            total_geo_windows += 1
            # Check which batches for uid mention eid during [t_open - 0.15, t_close + 0.15]
            matching = []
            for b in batches_by_unit[uid]:
                bt = b[3]
                if w["t_open"] - 0.15 <= bt <= w["t_close"] + 0.15:
                    fire_entries = [e for e in b[8] if e[0] in FIREABLE_CAUSES and e[2] == eid]
                    if fire_entries:
                        matching.append(b)
            if not matching:
                window_taxonomy["no_cue_in_window"] += 1
            else:
                # Did any matching batch also contain a DIFFERENT enemy or a casualty?
                has_competing = False
                for b in matching:
                    other_cues = [
                        e for e in b[8]
                        if (e[0] in FIREABLE_CAUSES and e[2] and e[2] != eid) or e[0] == 5
                    ]
                    if other_cues:
                        has_competing = True
                        break
                if has_competing:
                    window_taxonomy["same_batch_competing_cue"] += 1
                else:
                    window_taxonomy["separate_batch_cue"] += 1

    for b in batches:
        _, _case, seq, t, frame, uid, pre_u, prior_t, entries, sel, reveals, alerts, escs, trigs, tasks, post_u, post_kn, stats_d, ms = b
        batch_ms.append(ms)
        batch_size_counts[len(entries)] += 1
        for e in entries:
            cause_counts[e[0]] += 1
        if len(entries) >= 2:
            multi_event += 1
        distinct_enemies = {e[2] for e in entries if e[2]}
        if len(distinct_enemies) >= 2:
            multi_enemy += 1
        fireable_enemies = {e[2] for e in entries if e[0] in FIREABLE_CAUSES and e[2]}
        if len(fireable_enemies) >= 2:
            multi_fireable_enemy += 1
        causes_here = {e[0] for e in entries}
        if 5 in causes_here and 3 in causes_here:
            casualty_plus_c3 += 1

        fates, sel_idx = simulate_process_queue(entries, prior_t, pre_u[16])
        sel_admitted = bool(tasks and tasks[0][5])
        sel_dispatched_task = bool(tasks)

        # Track single-event batches separately from multi-event same-batch competition.
        if len(entries) < 2:
            if len(entries) == 1:
                if sel_admitted:
                    cat_counts["single_batch_admitted"] += 1
                elif fates[0] == "c0_first_contact":
                    cat_counts["single_batch_c0_prior_contact"] += 1
                else:
                    cat_counts["single_batch_no_admit"] += 1
            continue

        # Multi-event batch: count non-fire cause outranking a fireable cause
        if sel and sel[0] not in FIREABLE_CAUSES:
            if any(e[0] in FIREABLE_CAUSES and e[2] for e in entries):
                cat_counts["multi_nonfire_outranked_fireable"] += 1

        # Inspect every non-selected fireable alternative in this multi-event batch
        seen_alt_eids = set()
        for i, e in enumerate(entries):
            if i == sel_idx:
                continue
            cause, prio, eid = e[0], e[1], e[2]
            if cause not in FIREABLE_CAUSES or not eid:
                continue
            # Ignore duplicate fireable event for the exact same enemy that was ALREADY selected on a fireable cause
            if sel and sel[0] in FIREABLE_CAUSES and sel[1] == eid:
                continue
            # If nothing was selected in a multi-event batch (e.g. Cause 9 + Cause 0 prior-contact),
            # distinguish whether there was actually a competing non-ignored event or only Cause 9/filtered noise!
            has_real_competitor = any(
                j != i
                and not fates[j].startswith("filter:")
                and (entries[j][0] not in FIREABLE_CAUSES or entries[j][2] != eid)
                for j in range(len(entries))
            )
            if not has_real_competitor:
                cat_counts["multi_only_filtered_noise_plus_single_contact"] += 1
                continue
            if eid in seen_alt_eids:
                continue
            seen_alt_eids.add(eid)

            elig = e[13]
            admit_pred = e[14]
            # Account for pre-confirm Cause 0 that was dropped at _hadContact before reveal could run
            if elig == "knprec_c03" and fates[i] == "c0_first_contact" and e[11] > VIS_THRESHOLD and e[8][2] and e[10] < 75:
                elig = "eligible_if_revealed"

            if elig not in ("eligible", "eligible_if_revealed"):
                cat_counts["same_batch_alt_ineligible"] += 1
                continue

            # It WAS an eligible same-batch alternative!
            cat_counts["same_batch_alt_eligible_total"] += 1
            winner_rejected = not sel_dispatched_task
            winner_refused = sel_dispatched_task and not sel_admitted

            if sel_admitted:
                cat_counts["same_batch_alt_eligible_while_winner_admitted"] += 1
                continue

            # Winner did NOT produce an admitted fire task -> candidate discarded-contact failure.
            cat_counts["same_batch_alt_eligible_winner_failed"] += 1

            # Check whether an existing task or protected assignment would have blocked it anyway
            existing_task_blocker = admit_pred in ("refuse_owner_busy", "refuse_grenade", "refuse_hold_fire", "refuse_ignored", "refuse_not_ai")
            # Also check visible assignedTarget (different from eid) which mode-1 would keep
            cur_asg = pre_u[13]
            visible_other_asg = False
            if cur_asg and cur_asg != eid:
                w_asg = find_enclosing_window(windows, uid, cur_asg, t)
                if w_asg is not None:
                    visible_other_asg = True

            w_alt = find_enclosing_window(windows, uid, eid, t)
            t_close = w_alt["t_close"] if w_alt else (t + 0.1)
            rem_window = round(max(0.0, t_close - t), 3)
            resp = first_response_in_window(uid, eid, t, t_close)

            if existing_task_blocker or visible_other_asg:
                cat_counts["prevented_by_existing_task_or_assignment"] += 1
                outcome_label = "prevented_existing_task_or_assignment"
            elif resp is not None:
                cat_counts["adequate_subsequent_or_native_response"] += 1
                outcome_label = f"answered:{resp[1]}@{round(resp[0] - t, 3)}s"
            else:
                cat_counts["genuinely_missed_usable_opportunity"] += 1
                outcome_label = "GENUINELY_MISSED"

            discarded_traces.append(
                {
                    "file": Path(path).name,
                    "scene": scene,
                    "cycle": cycle,
                    "batch_seq": seq,
                    "t": t,
                    "frame": frame,
                    "unit": uid,
                    "raw_batch": [(x[0], x[2], x[11], x[13]) for x in entries],
                    "selected": sel,
                    "winner_veto": entries[sel_idx][13] if sel_idx >= 0 else "none",
                    "winner_refused": winner_refused,
                    "alt_enemy": eid,
                    "alt_cause": cause,
                    "alt_fate": fates[i],
                    "alt_vis": e[11],
                    "alt_dist": e[9],
                    "alt_ang": e[10],
                    "alt_admit_pred": admit_pred,
                    "cur_task": pre_u[10],
                    "cur_task_prio": pre_u[11],
                    "cur_task_enemy": pre_u[12],
                    "cur_assigned": cur_asg,
                    "rem_window_s": rem_window,
                    "outcome": outcome_label,
                }
            )

    result.update(
        total_batches=len(batches),
        batch_sizes=dict(batch_size_counts),
        multi_event_batches=multi_event,
        multi_enemy_batches=multi_enemy,
        multi_fireable_batches=multi_fireable_enemy,
        casualty_plus_c3_batches=casualty_plus_c3,
        cause_counts=dict(cause_counts),
        geo_windows=total_geo_windows,
        geo_overlap_episodes=len(geo_overlap_episodes),
        geo_overlap_dur_s=round(sum(ep["duration"] for ep in geo_overlap_episodes), 2),
        window_taxonomy=dict(window_taxonomy),
        cat_counts=dict(cat_counts),
        discarded_traces=discarded_traces,
        median_wrapper_ms=round(statistics.median(batch_ms), 3) if batch_ms else 0.0,
        max_wrapper_ms=round(max(batch_ms), 3) if batch_ms else 0.0,
    )
    return result


def summarize_natural(paths, show_traces=False):
    missions = [analyze_natural_mission(p) for p in paths]
    by_group = defaultdict(list)
    for m in missions:
        by_group[(m["scene"], m["obs"])].append(m)

    print("\n=== PER-MISSION DENOMINATORS ===")
    hdr = (
        f"{'File':30s} | {'Scene':9s} | {'Obs':7s} | {'Bat':4s} | {'2+Ev':4s} | {'2+En':4s} | "
        f"{'2+Fi':4s} | {'5+3':3s} | {'GeoOv':5s} | {'Inel':4s} | {'Elig':4s} | {'WinF':4s} | "
        f"{'Prev':4s} | {'Ans':3s} | {'Miss':4s} | {'WSh/Ht':8s} | {'ESh/Ht':8s}"
    )
    print(hdr)
    print("-" * len(hdr))
    for m in sorted(missions, key=lambda x: (x["scene"], x["obs"], x["cycle"])):
        cc = m.get("cat_counts", {})
        print(
            f"{m['file']:30s} | {m['scene']:9s} | {m['obs']:7s} | "
            f"{m.get('total_batches', '-'):>4} | {m.get('multi_event_batches', '-'):>4} | "
            f"{m.get('multi_enemy_batches', '-'):>4} | {m.get('multi_fireable_batches', '-'):>4} | "
            f"{m.get('casualty_plus_c3_batches', '-'):>3} | {m.get('geo_overlap_episodes', '-'):>5} | "
            f"{cc.get('same_batch_alt_ineligible', '-' if m['obs']!='full' else 0):>4} | "
            f"{cc.get('same_batch_alt_eligible_total', '-' if m['obs']!='full' else 0):>4} | "
            f"{cc.get('same_batch_alt_eligible_winner_failed', '-' if m['obs']!='full' else 0):>4} | "
            f"{cc.get('prevented_by_existing_task_or_assignment', '-' if m['obs']!='full' else 0):>4} | "
            f"{cc.get('adequate_subsequent_or_native_response', '-' if m['obs']!='full' else 0):>3} | "
            f"{cc.get('genuinely_missed_usable_opportunity', '-' if m['obs']!='full' else 0):>4} | "
            f"{m['w_shots']:3d}/{m['w_hits']:<4d} | {m['e_shots']:3d}/{m['e_hits']:<4d}"
        )

    print("\n=== AGGREGATED BY SCENE x OBSERVATION MODE ===")
    for (scene, obs), ms in sorted(by_group.items()):
        n = len(ms)
        w_shots = [m["w_shots"] for m in ms]
        w_hits = [m["w_hits"] for m in ms]
        w_fs = [m["w_first_shot"] for m in ms if m["w_first_shot"] >= 0]
        e_shots = [m["e_shots"] for m in ms]
        e_hits = [m["e_hits"] for m in ms]
        line = (
            f"{scene:10s} [{obs:7s}] n={n}: "
            f"W shots med={statistics.median(w_shots):.1f} ({min(w_shots)}-{max(w_shots)}), "
            f"W hits med={statistics.median(w_hits):.1f}, "
            f"W 1stShot med={(f'{statistics.median(w_fs):.2f}s' if w_fs else 'na')}, "
            f"E shots med={statistics.median(e_shots):.1f}, E hits med={statistics.median(e_hits):.1f}"
        )
        if obs != "quiet":
            tot_b = sum(m["total_batches"] for m in ms)
            tot_me = sum(m["multi_event_batches"] for m in ms)
            tot_mf = sum(m["multi_fireable_batches"] for m in ms)
            tot_53 = sum(m["casualty_plus_c3_batches"] for m in ms)
            causes = Counter()
            for m in ms:
                causes.update(m["cause_counts"])
            line += f" | batches={tot_b} (2+ev={tot_me}, 2+fireEn={tot_mf}, 5+3={tot_53}) causes={dict(sorted(causes.items()))}"
        if obs == "full":
            tot_geo = sum(m["geo_windows"] for m in ms)
            tot_ov = sum(m["geo_overlap_episodes"] for m in ms)
            wt = Counter()
            cc = Counter()
            for m in ms:
                wt.update(m["window_taxonomy"])
                cc.update(m["cat_counts"])
            line += f"\n   windows={tot_geo} {dict(wt)} | geoOverlaps={tot_ov} | cats={dict(cc)}"
            line += f" | wrapperMs med={statistics.median([m['median_wrapper_ms'] for m in ms]):.3f} max={max(m['max_wrapper_ms'] for m in ms):.3f}"
        print(line)

    if show_traces:
        print("\n=== DISCARDED ELIGIBLE ALTERNATIVE TRACES ===")
        any_tr = False
        for m in missions:
            for tr in m.get("discarded_traces", []):
                any_tr = True
                print(json.dumps(tr))
        if not any_tr:
            print("(none)")
    return missions


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=["controlled", "natural", "hc"])
    parser.add_argument("logs", nargs="+", type=Path)
    parser.add_argument("--traces", action="store_true")
    parser.add_argument("--json-out", type=Path)
    args = parser.parse_args()

    if args.mode == "controlled":
        data = summarize_controlled(args.logs)
    elif args.mode == "natural":
        data = summarize_natural(args.logs, show_traces=args.traces)
    else:
        data = []
        for p in args.logs:
            meta, rows = read(p)
            if meta["scene"] != "hc_overlap":
                raise ValueError(f"{p}: expected an HC mission")
            print(f"\n=== HC VERIFY: {p.name} ===")
            mission = {"file": p.name, "scene": meta["scene"], "cycle": meta["cycle"]}
            for r in rows:
                if r[0] in ("hcReady", "hcOwned", "hcSummary", "fallback"):
                    print(" ", r)
                    mission[r[0]] = r[1] if r[0] in ("hcReady", "hcOwned") else r[1:]
            mission["batches"] = [r[1] for r in rows if r[0] == "hcBatch"]
            if (not all(k in mission for k in ("hcReady", "hcOwned", "hcSummary"))
                    or len(mission["batches"]) != mission["hcSummary"][4]):
                raise ValueError(f"{p}: missing or inconsistent HC batch summary")
            data.append(mission)
    if args.json_out:
        args.json_out.write_text(json.dumps(data, indent=2) + "\n")


if __name__ == "__main__":
    main()
