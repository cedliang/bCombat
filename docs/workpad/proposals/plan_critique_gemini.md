# The round as planned: Gemini's critique after the first designs

**Unreviewed proposal.** Written by Gemini (neon, xhigh) on 26 December 2026, reading `master` at `0adbd219` without running anything. Nobody has checked it against the code or a run. Treat every statement as a claim to be tested, and its file and line numbers as of that commit. Filed for the builder who takes the work up. [Index](README.md)

**The question put to it:** What the plan for the round gets wrong or leaves out now that ten outside designs and two checks of them exist: agreements, contradictions and which side the code supports, missing dependencies, how the round could end with corners still rare, what to cut, and the first three build tasks.

---

## Summary for the coordinator

The round's single aim — a squad in an Altis town fighting from its corners — is right, and its two-distance shape fits the evidence. Three corrections are needed before any mod code starts:

1. **Re-baseline against v1.30 and fix the measurement plumbing first.** All filed proposals predate v1.30 (`docs/plans/dev_adoption.md`), which dissolved `bcombat_dev_body` and `bcombat_dev_cover`, repaired eight release defects, and already ran a 12-fight Altis village baseline showing an 11% offer rate (54% no line past the edge, 39% no edge). Two bugs in the funnel tooling distort those figures: `tools/action_records.py` drops emerged corner turns (`result == "up"`), and `docs/research/probes/routine_use/use.py` compares relative hit timestamps against raw mission-time action logs while misclassifying own-sight looks (`report == -1` is truthy in Python). Repair those before R1 runs.
2. **Reorder Stream P and add an explicit H–P interface.** Exposure scoring (P3) must land before or atomically with exterior house and wall-end candidates (P2), or P2 will repeat the flank-hit mortality spike that disabled `bcombat_corner_aim`. P3 cannot call `bcombat_fnc_corner_offer` "as it stands": it is too heavy for cover selection and fails on 84% of screened Altis house corners.
3. **Clear the code blockers in H2 before judging H3.** On v1.30, cross-slope flat-Z rays in `addons/main/lib/corner.sqf`, lean-sized standoffs for step-only corners, `"stay"` and waypointless-leader hold gaps, `"squad stopped"`, eight `is_player_led` vetoes, and 30 s hold expiry starve corners before a watching corner can help.

**Three things most likely to go wrong:**
- **Upstream starvation:** stationary covered soldiers, sloped streets, and enterable houses keep corner admission near 10% regardless of H3.
- **Exposure-vs-occlusion deadlock:** watching corners either bleed flank casualties or get vetoed into rare dry turns by exposure guards and Arma's 20 s sight retest.
- **Broken telemetry and Altis CPU saturation:** faulty funnel scripts and 60 fps 24v24 frame collapse hide whether corners work.

---

## 1. The plan in ten lines, as you understand it, and the one figure it says it will stand on

1. Ship v1.30 as the baseline, then build the next round behind re-created `bcombat_dev_body` and `bcombat_dev_cover` switches.
2. Focus the entire round on one aim: a squad in a town on a real map fights from its corners, stopping after the first two distances (where he stands, and a few metres).
3. Start with Stream R (no mod code): decompose Altis town corner losses by cause (R1), add town scenes and routine funnels to `tools/panel.py` (R2), and gather ride-along real-ground counts plus the step-vs-lean retest probe (R3).
4. Let R1 and two probes decide whether Stream H's watching corner (H3) or Stream P's cover candidates (P2) takes priority.
5. In Stream H (`bcombat_dev_body`), merge a small dated threat memory first (H1) because Stream P also reads it.
6. Next in H, give stationary covered soldiers in-place holds and remove squad/player-led blockers (H2), then add watching corners with information looks (H3), leaderless holds (H4), and real-ground recogniser fixes sized by R1.
7. In Stream P (`bcombat_dev_cover`), write one unified plan from the filed designs (P1), add exterior house corners and wall ends as cover candidates (P2), and add multi-threat plus unknown-arc exposure scoring (P3).
8. Connect P to H through one query function estimating routine value at a candidate spot (calling the current corner recogniser until H3 exists), while H owns `addons/main/lib/task.sqf`.
9. Run P4 (moving from a blind hold to a routine place, within a larger formation-slot radius up to ~20 m by trial) only if the standing figure still demands it; defer cover-to-cover (P5), low-top posture (H5), short rushes, and routine refactoring to the following round.
10. Fold `claude/handback_keeps_order` and interrupted-run order repairs (C7) in when a session is free before P4 multiplies moves, checking each branch with one test-suite pass on the merged tip.

**The one standing figure (`docs/workpad/workplan.md`):** *"the share of soldiers in contact in a town who are at a place they can fight from and what they do there, with no more dead."*

---

## 2. Where the filed designs agree with each other and with the plan

| Topic | Filing designs in agreement | Agreement with `docs/workpad/workplan.md` | Verified in v1.30 code |
| --- | --- | --- | --- |
| **Keep corner routine inside holds and Driven Movement** | `next_round_opinion_gemini.md`, `watching_corner_gemini.md`, `routine_architecture_gemini.md`, `cover_to_cover_no_order_gemini.md` | Yes: hold owns routine, orders > formation > initiative | `addons/main/lib/corner.sqf` (`bcombat_fnc_corner_judge`, `bcombat_fnc_corner_allowed`), `addons/main/lib/step.sqf` |
| **Do not re-enable `bcombat_corner_aim` at 0.35 m** | `exposure_term_codex.md`, `exposure_term_gemini.md`, `cover_candidates_gemini.md`, `next_round_opinion_gemini.md` | Yes (decision 14): 0.35 m inside edge tripled flank hits | `addons/main/lib/corner.sqf` (`bcombat_corner_aim = false`) |
| **Raw `targetKnowledge` is unusable past short holds** | `memory_gemini.md`, `look_for_information_gemini.md`, `watching_corner_gemini.md`, `next_round_opinion_gemini.md` | Yes (H1/B5): Arma extrapolates 31–45 m (`docs/research/engine_knowledge.md`, not read directly, cited in workplan) | `addons/main/lib/geometry.sqf` (`bcombat_fnc_anchor_from_knowledge`, `bcombat_fnc_position_sight`), `addons/main/lib/corner.sqf` (`bcombat_fnc_corner_threats`) |
| **Cover selection starves town corners** | `next_round_opinion_gemini.md`, `cover_candidates_gemini.md`, `real_ground_plan_gemini.md`, `exposure_term_gemini.md` | Yes (P2): enterable houses go interior-only; long walls inset 1.5 m | `addons/main/lib/cover.sqf` (`bcombat_fnc_cover_collect`, `bcombat_fnc_cover_eval_outdoor`) |
| **Multi-threat + unknown-arc exposure is needed before raising corner rate** | `exposure_term_codex.md`, `exposure_term_gemini.md`, `cover_candidates_gemini.md`, `cover_to_cover_no_order_gemini.md` | Yes (P3/Q2): finalists only, no `calculatePath` during selection | `addons/main/lib/cover.sqf` (`bcombat_fnc_cover_evaluate`, `bcombat_fnc_cover_terms`) |
| **Stationary covered soldiers (`"stay"`) and `"squad stopped"` followers miss routines** | `next_round_opinion_gemini.md`, `watching_corner_gemini.md`, `cover_to_cover_no_order_gemini.md` | Yes (H2): in-place hold + remove squad-stopped bar | `addons/main/lib/suppression.sqf` (`bcombat_fnc_evasive_cover`), `addons/main/lib/task.sqf` (`bcombat_fnc_task_hold_here`), `addons/main/lib/predicates.sqf` (`bcombat_fnc_raise_in_cover_free`) |
| **No squad planner; coordinate via reservations and shared sightings** | `watching_corner_gemini.md`, `cover_to_cover_no_order_gemini.md`, `look_for_information_gemini.md`, `memory_gemini.md` | Yes: charter and maintainer decision | `addons/main/lib/corner.sqf` (`bcombat_fnc_corner_reserve`, `bcombat_fnc_corner_unreserve`), `addons/main/lib/blind_hold.sqf` (`bcombat_fnc_squad_eyes`) |
| **Measure real Altis ground before tuning behaviour** | `real_ground_plan_gemini.md`, `next_round_opinion_gemini.md`, `cover_candidates_gemini.md`, `watching_corner_gemini.md` | Yes (R1–R3): count causes before building | `docs/plans/dev_adoption.md` confirms VR-only tests missed 89% Altis refusal rate |
| **Interrupted direct runs can clobber mission orders** | `interrupted_run_repairs.md`, `ship_risk_gemini.md`, `ship_risk_check_codex.md` | Yes (C7): recorded, deferred beside streams | `addons/main/lib/hop.sqf` not read directly; confirmed in `docs/workpad/workplan.md` |

---

## 3. Where they contradict each other or the plan, and which side the code supports

1. **Pre-v1.30 proposals vs v1.30 `master` (`ship_risk_gemini.md`, `ship_risk_check_codex.md`, `real_ground_plan_gemini.md` vs `docs/plans/dev_adoption.md`).**
   Every filed proposal was written against pre-v1.30 commits (`bcd22aca`/`4860348d`) when both dev switches existed. On v1.30 `master`, `addons/main/config.sqf` registers neither `bcombat_dev_body` nor `bcombat_dev_cover`; corner routine and blind hold ship enabled by default (`bcombat_corner_routine`, `bcombat_corner_ask_squad`, `bcombat_blind_compare`, `bcombat_blind_look`, `bcombat_blind_squad_clock`). Eight defects flagged by Gemini/Codex are already repaired on `master`: silent-handler watchdogs (`bcombat_fnc_corner_rescue` in `addons/main/lib/corner.sqf`, `bcombat_fnc_step_silent` in `addons/main/lib/step.sqf`), distant observer weapon-range bug (`bcombat_fnc_corner_threats` checks `{ !_any && { _far > _range } }`), muzzle cache key (`[_weapon, _muzzle]` in `bcombat_fnc_corner_hush_frame`), Initiative-off gate (`bcombat_fnc_corner_allowed`), abandoned/null reservation cleanup (`bcombat_fnc_corner_unreserve`), lower blind rise (`bcombat_fnc_blind_rises` and `bcombat_fnc_opening_to_fire` in `addons/main/lib/blind_hold.sqf`), once-per-hold corner tally (`bcombat_fnc_corner_count`), and forced-walk hop checks (confirmed in `docs/plans/dev_adoption.md`; `addons/main/lib/hop.sqf` not read). Any P1 plan or R1 run must strip solved items and re-register both dev switches.

2. **Contact Cover absorption (`docs/workpad/workplan.md` "B4 in a few lines" vs `cover_to_cover_no_order_gemini.md`).**
   The plan says P's no-order cover-to-cover mechanism absorbs Halt Cover, Contact Cover, and voluntary positioning (and leaves Gemini's objection "Not checked"). **The code supports Gemini.** In `addons/main/lib/contact.sqf`, `bcombat_fnc_contact_valid` explicitly requires `vectorMagnitude velocity _leader >= 0.5` and `!(([_grp] call bcombat_fnc_group_halt_state) select 0)` — a moving leader who is *not* halted. A stationary/free-squad cover mover never activates in that state. Contact Cover must stay separate or be retired independently.

3. **How `"stay"` and waypointless leaders miss holds (`docs/workpad/workplan.md` vs `next_round_opinion_gemini.md` vs `cover_to_cover_no_order_gemini.md`).**
   The plan says `"stay"` begins a hold only when a mod walk is under way. **The code is even stricter than the plan thinks.** In `addons/main/lib/suppression.sqf`, `bcombat_fnc_evasive_cover` calls `bcombat_fnc_task_hold_here` (`addons/main/lib/task.sqf`) only when `_contactLeg` is true — meaning only during an experimental, default-OFF Contact Cover walk. For ordinary soldiers already behind cover, `"stay"` writes `bcombat_cover_meta` and `bcombat_evasive_cover` and starts *no hold at all*. A second gap none of the proposals caught sits in `addons/main/lib/task.sqf` (`bcombat_fnc_task_move_to_cover`): `_shouldHold = _arrived && { !isNull _anchor || { _priorMove isNotEqualTo [] } }`. A stationary, waypointless squad leader who runs to cover under reactive fire has `_anchor = objNull` and `_priorMove = []`, so `_shouldHold` is false — he gets no hold and no corner routine either.

4. **Why corners are rare on Altis: screened sightlines vs cover candidates vs real-ground geometry (`docs/workpad/workplan.md` & `watching_corner_gemini.md` vs `next_round_opinion_gemini.md` & `cover_candidates_gemini.md`).**
   **The code and v1.30's own 12-fight Altis village baseline (`docs/plans/dev_adoption.md`) show both causes are large and compound each other:** of 69 holds/fight, 41 looked for a corner, only 4.7 (11%) were offered, and refusals split **54% "no line past the edge"** and **39% "no edge"**.
   - `addons/main/lib/corner.sqf` (`bcombat_fnc_corner_hope`, `bcombat_fnc_corner_at_edge`) requires an unobstructed `bcombat_fnc_corner_line_open` to `_point`, explaining the 54%.
   - `addons/main/lib/cover.sqf` (`bcombat_fnc_cover_collect`) excludes enterable houses from `_hardObjs` (`!(_x isKindOf "House") || { ((_x buildingPos 0) select 0) == 0 }`) and omits `"HOUSE"`/`"BUILDING"` from `nearestTerrainObjects`; `bcombat_fnc_cover_eval_outdoor` insets walls `>= 5 m` by `_endMargin = 1.5` m, samples blocky objects radially (`[0, 30, -30]`) with an 8 m `_boxExit` cap, and keeps only one winner per object before finalists, explaining the 39%.
   - **Missed by all proposals except `real_ground_plan_gemini.md`:** `bcombat_fnc_corner_at_edge` omits `getTerrainHeightASL` in its first bisection, `_mine`, and `_along` (second bisection and `_room` loop), and `bcombat_fnc_corner_hope` omits it on lateral `_eye ± _aside` rays. On sloped Altis towns, flat-Z rays dig into the hill or shoot over low walls; `bcombat_fnc_corner_offer` also rejects `abs(z - terrainZ) > 0.35` (`"off terrain"`) and enforces lean-sized `bcombat_corner_standoffs = [1.3, 1.6, 1.9]` even for step-only corners, while `bcombat_corner_nearest = 10` m drops urban CQB.

5. **Exposure weights and pruning (`exposure_term_codex.md` vs `exposure_term_gemini.md` vs `cover_candidates_gemini.md` vs `cover_to_cover_no_order_gemini.md`).**
   Codex proposes tiny penalties (`-2.5` known / `-1.5` arc, 4 pts max) on 2–3 close finalists with strict delivery guards (`<= 1 m` farther, `<= 0.25 s` slower) and 12 arc rays. `exposure_term_gemini.md` proposes `-18` known / `-10` arc (28 pts) on 4 finalists using a pessimistic prior with shelter refunds and 6 slope-adjusted arc rays. `cover_candidates_gemini.md` proposes `-12` known / `-7` arc with a `+6` corner bonus; `cover_to_cover_no_order_gemini.md` proposes `-18` / `-8` with `+14` routine value. **The code (`addons/main/lib/cover.sqf`, `addons/main/lib/utility.sqf`) rules out naive parts of both extremes:**
   - `"exposure"` is already a named term in `bcombat_fnc_cover_terms` (for travel > 14 m under incoming fire) — reuse or rename carefully.
   - `bcombat_fnc_cover_evaluate` uses optimistic upper-bound pruning assuming deferred terms (`path`, `engage`) are `>= 0` and unmeasured spots stay at `0`. A naive negative penalty on 4 finalists breaks this invariant because unmeasured candidate #5 (at `0`) beats penalized #1–4. Either Gemini's prior-plus-refund formulation (`+shelter <= M`) or Codex's explicit abstention when unmeasured rivals lie within `M` is mandatory; Gemini's refund is cleaner because it preserves pruning without abstaining on cluttered town streets.
   - In `addons/main/lib/utility.sqf` (`bcombat_fnc_cover_choose`, `bcombat_fnc_cover_move_bound`), `Stay` scores `65` (or `75` already in cover) against move bounds of `63..74`, skipping collection altogether; `bcombat_fnc_evasive_cover` also caches for 1 s. Codex's 4-pt cap cannot overcome a `+6` corner bonus or move a soldier 5 m off an exposed edge (`-5 * 1.4 = -7` travel cost), while Gemini's `-28` cap risks sending suppressed soldiers 10+ m across open streets unless capped by transit safety. A bounded middle range (roughly `-10` to `-14` known, `-5` to `-7` arc, with a flank check on `Stay` and transit guard) matches the existing score scale.
   - Because `bcombat_fnc_cover_eval_outdoor` keeps only one spot per wall before finalists, neither Codex nor Gemini lets exposure choose wall-end vs wall-middle until P2 retains two slots per elongated wall.

6. **Where cover runs should land (`docs/workpad/workplan.md` A5 vs `cover_candidates_gemini.md` vs `watching_corner_gemini.md`).**
   `bcombat_corner_aim` (`addons/main/lib/corner.sqf`) sent runs to 0.35 m inside the edge and caused flank deaths (decision 14). `cover_candidates_gemini.md` proposes a `1.25 m` lateral shadow staging spot (`1.0 m` behind the face), keeping ~51° flank protection while staying inside `bcombat_corner_catchment = 2.2 m` so one driven step still seats the soldier. **The code supports `cover_candidates_gemini.md`:** it avoids re-enabling `bcombat_corner_aim` while bringing corner arrival inside catchment.

7. **Memory architecture: raw Arma vs per-soldier (`memory_gemini.md`, 180 s) vs per-group (`look_for_information_gemini.md`, 150 s).**
   **The code refutes relying on raw `targetKnowledge`:** `bcombat_fnc_anchor_from_knowledge` (`addons/main/lib/geometry.sqf`) drops `_age > 60` while silently accepting undated `_age = -1` (`-1 > 60` is false); `bcombat_fnc_position_sight` keeps only one target slot (`bcombat_position_sight`); and `bcombat_fnc_corner_threats` (`addons/main/lib/corner.sqf`) filters out `(_knowledge select 1) >= 30` *before* `bcombat_fnc_corner_age` can substitute a fresh squadmate sight time — a live bug on v1.30. Between per-soldier (`memory_gemini.md`, 8 contacts + 4 acoustic cues) and per-group (`look_for_information_gemini.md`, `bcombat_squad_memory` + look cooldowns), **the code favors per-soldier records read across local living `bcombat_fnc_squad_eyes`** (with a lightweight local-only group map for recent look timestamps cleared on locality loss), avoiding stale group-variable ghosts after HC handovers (`AGENTS.md` §4 records locality quirks from `docs/plans/locality_audit.md`, not read). Crucially, **neither memory design helps ordinary holds until `addons/main/lib/task.sqf` is changed:** `bcombat_fnc_cover_exit_reason` ends reactive holds at 10 s (`bcombat_cover_threat_lost_age`) and caps holds at 30 s (`bcombat_cover_hold_max_anchor`), while `bcombat_fnc_cover_reassess` demands live `checkVisibility > 0.5` from the seated spot (which a soldier behind a wall fails).

8. **Watching corner vs Look for information (`watching_corner_gemini.md` vs `look_for_information_gemini.md`).**
   `look_for_information_gemini.md` keeps `bcombat_fnc_corner_line_open` to the remembered spot (failing 84% of Altis town holds), rejects `doWatch` (citing the `report_target` probe where `doWatch` hurt at 150 m — probe not read), and insists on deterministic `emptyLooks` backoff with no random jitter. `watching_corner_gemini.md` merges screened street-edge watching and stale visible looks into one `"watch"` mode in `addons/main/lib/corner.sqf`, proposes `doWatch` when `assignedTarget` is null, and uses `0.7–1.3x` jitter. **The code supports unifying them in `corner.sqf`** (which already uses `random 0.6` in `bcombat_fnc_corner_pause`), **but leaves `doWatch` vs `setVectorDir` unverified** — a direct VR probe is required before coding H3. Code reading also uncovered three live bugs affecting both designs:
   - `bcombat_fnc_corner_blind_offer` (`addons/main/lib/corner.sqf`) adds `+0.55 * _recover` into `bcombat_fnc_blind_offer` (`addons/main/lib/blind_hold.sqf`), which zeroes `"recover"` when `blind_may_leave` is true — so higher suppression *helps* `"corner"` outscore `"resume"`.
   - `bcombat_fnc_try_combat_actions` (`addons/main/lib/maintenance.sqf`) skips `bcombat_fnc_initiative_try` whenever `bcombat_fnc_corner_seated` is true, excluding seated holders from common-scale decisions.
   - `bcombat_fnc_raise_in_cover_free` (`addons/main/lib/predicates.sqf`) checks `currentCommand _unit in ["STOP", "ATTACK"]`, omitting `"ATTACKFIRE"` and `"ATTACK AND FIRE"` even though `bcombat_fnc_owner_on_command_changed` (`addons/main/lib/owner.sqf`) and `bcombat_fnc_corner_commands` accept them.

9. **Player-led squads (decision 32 vs pre-decision proposals).**
   Most proposals still assume player-led squads are barred, and `ship_risk_check_codex.md` flagged `bcombat_fnc_squad_eyes` (`addons/main/lib/blind_hold.sqf`) including local `isPlayer` subordinates (creating MP locality asymmetry). On v1.30, eight separate `is_player_led` vetoes block player-led routines: `bcombat_fnc_raise_in_cover_free` (`addons/main/lib/predicates.sqf`), `bcombat_fnc_corner_judge` and `bcombat_fnc_corner_may_pulse` (`addons/main/lib/corner.sqf`), `bcombat_fnc_squad_contact` (`addons/main/lib/blind_hold.sqf`), `bcombat_fnc_initiative_try` (`addons/main/lib/voluntary.sqf`), `bcombat_fnc_maintenance_tick` (`addons/main/lib/maintenance.sqf`, which skips `bcombat_fnc_try_combat_actions`), `bcombat_fnc_position_observe` and `bcombat_fnc_observe_focus` (`addons/main/lib/geometry.sqf`), and `bcombat_fnc_cover_claim_move` / `bcombat_fnc_cover_attack_watch` (`addons/main/lib/owner.sqf`). Decision 32 requires auditing every one of these while keeping player orders supreme.

10. **Knowledge audit deferral (`docs/workpad/workplan.md` Q13 vs `knowledge_audit_gemini.md` and `knowledge_audit_check_codex.md`).**
    Deferring unrelated older leaks (`bcombat_fnc_task_throw`, not read; incoming-fire shooter height/silencer, not read) is fine, **except where this round actively amplifies them:**
    - `bcombat_fnc_cover_is_occupied` (`addons/main/lib/cover.sqf`) checks all living `CAManBase` including unseen enemies. Expanding P2 to every Altis house corner turns that into a wall-hack radar around buildings.
    - `!alive _enemy` in `bcombat_fnc_cover_exit_reason`, `bcombat_fnc_blind_offer`, and `bcombat_fnc_corner_threats` turns H1's 150–180 s memory into an omniscient killfeed unless gated by whether the soldier/squad perceived the death (engine behaviour of `targetKnowledge` on unseen death is **unverified**).
    - `bcombat_fnc_task_fire_update_peek` (`addons/main/lib/task.sqf`) still tests live `aimPos _enemy` when `!_held`; bringing unheld soldiers into holds (H2) reduces this path, whereas letting them stay unheld widens it.

---

## 4. What the plan is missing

### Dependencies not named

1. **Re-registering the dev switches and updating the settings test.** Neither `bcombat_dev_body` nor `bcombat_dev_cover` exists in `addons/main/config.sqf` on v1.30. The first H and P commits must re-register them and adjust the settings-count / release-guard tests (`test_settings_init.sqf`, not read, noted in `docs/plans/dev_adoption.md`), or Tier 2 self-tests fail immediately.
2. **A real H–P join function.** The plan states *"Until H3 exists P asks the corner recogniser as it stands."* Calling `bcombat_fnc_corner_offer` (~200 rays) inside `bcombat_fnc_cover_evaluate` would burn 400–800 rays per cover solve and still return "no line past the edge" on 84% of screened Altis house corners, blinding P3. P needs a cheap 4-ray geometric corner-staging check (`cover_candidates_gemini.md`) or H3's lightweight hope test — never full `corner_offer`.
3. **Hold-lifetime, `"squad stopped"`, and command-string prerequisites.** H1 (2–3 minute memory) and H3 (watching corners) cannot run in ordinary fights while `bcombat_fnc_cover_exit_reason` kills reactive holds after 10 s, `bcombat_fnc_cover_reassess` kills working corners at 30 s because seated soldiers fail `checkVisibility` into their wall, `bcombat_fnc_raise_in_cover_free` rejects `"ATTACKFIRE"`, `"ATTACK AND FIRE"`, and `"squad stopped"` (so whenever a leader holds a corner, his followers lose routines), and `bcombat_fnc_cover_at_hold` (`addons/main/lib/owner.sqf`) checks 2D distance (failing on multi-storey Altis buildings).
4. **Unverified engine probes blocking H1 and H3.** Five engine facts are unverified in `AGENTS.md` §4 and `docs/research/`:
   - How quickly a soldier acquires a previously *unknown* enemy during a 2–3.5 s watch peek (`docs/research/sight_retest.md`, recorded in `AGENTS.md` §4, tested *known* enemies only).
   - Whether `setVectorDir` holds gaze down a watched street or Arma pulls the head back toward a wall-screened `targetKnowledge` point (versus `doWatch` hurting acquisition at 150 m).
   - What `targetKnowledge` and `targetsQuery` report when a known enemy dies unseen behind a wall (needed so H1 obeys the perceived-knowledge charter).
   - Whether `targets [true, R]` filters by ground-truth or perceived distance (flagged unverified by `knowledge_audit_check_codex.md`; passing `R = 0` avoids it).
   - Whether a 0.7 m step reliably beats a 0.25 m lean on random `sight_retest` phases after 35–150 s hidden, and whether thin-GEOM walls (such as `Land_CncWall4_F`) remain safe with `_boxes = false` in `bcombat_fnc_step_lane` (`addons/main/lib/step.sqf`).
5. **Altis CPU and frame-queue scaling.** `docs/workpad/workplan.md` notes Altis 24v24 already runs below 90% of 60 fps in 33 of 42 servers when only 1.3 holds/fight are seated. Raising town occupancy to 20–30 seated soldiers multiplies per-frame `bcombat_fnc_corner_judge`, 5 Hz `bcombat_fnc_corner_guard` (up to 8 viewers × 2 rays), and `bcombat_corner_frame` (capped at 1 look/frame, risking recognition starvation), plus P2/P3 rays. A frame-budget check and viewer/offer throttling belong in the plan.
6. **Clean order-safety dependency (`C7`).** Putting C7 "when a session is free, before P4" ignores that H2 (in-place holds + player-led routines) and P2/P3 already multiply holds and cover moves.

### Steps in the wrong order

1. **P2 before P3 is backwards.** Putting soldiers onto exterior house corners and wall ends (P2) without multi-threat and unknown-arc exposure scoring (P3) repeats the `bcombat_corner_aim` mortality spike from decision 14. Land P3 first (or ship P2 behind `bcombat_dev_cover` with zero corner bonus only after P3 is active).
2. **R1 before fixing funnel telemetry is backwards.** `tools/action_records.py`, `addons/main/lib/action.sqf`, `tools/test_harness/bcombat_test.VR/bench/teamfight_observer.sqf`, and `docs/research/probes/routine_use/use.py` all have verified defects (below) that corrupt R1's baseline unless fixed first.
3. **H3 before real-ground corner repairs and H2 blockers is backwards.** Testing watching corners on Altis while `bcombat_fnc_corner_at_edge` fails on slopes, `1.3 m` standoffs reject step-only corners, and `"stay"` / `"squad stopped"` / `maxHold` block holds will misread geometry bugs as decision failure.
4. **Coding H3 before its two engine probes (unknown-enemy acquisition and gaze hold) is backwards.** Both can invalidate H3's dwell time and facing command before a line of mod code is written.

### Measurements that cannot decide what they are meant to decide

1. **R1 on flat Sofia with `use.py` and `action_records.py` cannot decide H3 vs P2 or measure the standing figure:**
   - **Dropped turns:** `addons/main/lib/corner.sqf` (`bcombat_fnc_corner_tick_fix`) closes emerged corner turns with `"up"` (`addons/main/lib/action.sqf` registers `"up"` in `bcombat_action_table`), but `tools/action_records.py` omits `"up"` from `RESULTS` and checks `result == "arrived"` in `summarise()`. Every emerged turn is silently dropped.
   - **Broken turn-hit matching:** `teamfight_observer.sqf` logs `[BTF_EVT]` hit times as relative `time - BTF_t0` (and `BTF_META` does not log `BTF_t0`), whereas `action.sqf` logs `[BC_ACT]` times as raw mission `time`. `use.py` compares them directly, shifting every turn-hit window by `BTF_t0`.
   - **Misclassified looks:** `bcombat_fnc_action_look` writes `_report = -1` for own-sight looks and `>= 0` for report looks. `use.py` checks `if look["report"]`, and `-1` is truthy in Python, turning own-sight looks into `"report"`.
   - **Dropped/corrupted `PEEK` logs:** `bcombat_fnc_action_look_end` uses real-time `CBA_fnc_waitAndExecute` (diverging from capped mission `time`, recorded in `AGENTS.md` §4 via `docs/plans/clock_margins.md`, not read), is skipped by `bcombat_fnc_action_flush`, and overwrites `bcombat_look_record` if two looks fall within 10 s.
   - **Selection bias and flat terrain:** `use.py` counts only holds that *started*, staying blind to `"stay"`, free soldiers, and waypointless leaders; `bench_teamfight_altis` is flat Sofia (missing cross-slope flat-Z failures); and `"no edge"` (39%) lumps house exclusion, `_endMargin`, slopes, `0.35 m` off-terrain slabs, and `1.3 m` lean standoffs into one bucket.
2. **The standing figure is not operationally defined in `tools/panel.py`.** `tools/panel.py` has no `world` field in `MEMBERS`, runs VR scenes with 45–50 m spacing, prints no routine funnel in `verdict_lines()`, and 24v24 Altis at 60 fps saturates CPU. Furthermore, 10–20 pair whole-fight panels have wide casualty intervals; "with no more dead" needs paired coin tosses inside fights for quality and a 12v12 sloped Altis town panel member for net harm.

---

## 5. The three ways this round is most likely to end with corners still rare in Altis towns, and what would show each early

1. **Upstream starvation and hold-wall attrition.** Soldiers remain outside holds (`"stay"`, waypointless leaders, Halt's `unit_in_cover`), choose interior house slots that take 20+ s or mid-wall spots beyond `2.2 m`, fail flat-Z rays on sloped streets or `0.35 m` porches or `1.3 m` lean standoffs, or get shut off by `"squad stopped"` and 30 s `maxHold`.
   - *Early signal:* R1 decomposed static + live count across flat Sofia and a sloped Altis town (Kavala/Oreokastro) measuring the share of *all* stationary in-contact soldiers — not just existing holds — lost at each gate before mod coding begins.
2. **Second-building occlusion meets exposure-veto deadlock.** Watching corners open onto screened streets, where either (a) unknown flankers down streets recreate `bcombat_corner_aim`'s death spike and force tighter vetoes, or (b) exposure/viewer guards, `bcombat_fnc_corner_blind_offer`'s recovery bug, `"waiting is better"`, and Arma's 20 s sight retest (`AGENTS.md` §4) reduce turns to rare, dry peeks.
   - *Early signal:* A read-only Stage-0 watching-corner trace on two Altis towns (logging 15 s sector occupancy vs unwatched flank lines) paired with the VR unknown-enemy acquisition and gaze-hold probes before coding H3.
3. **Instrumentation blind spots, squad crowding, and Altis CPU collapse.** Broken funnel tools hide whether changes fire; at 20–30 seated soldiers on Altis, 60 fps servers drop below real time while `bcombat_corner_frame` (1 look/frame) starves offers, and squadmates crowd the same 2–3 corners or block each other's line of fire.
   - *Early signal:* Fixed `action_records.py`/`use.py` plus a 12v12 sloped Altis town panel member reporting `fpsMean`, `ftP99`, `corner_guard` ms/s, offers per minute, distinct corners per squad, and LOF-blocked turns right in R2.

---

## 6. What to cut if only half the round's work can be done

Keep the core that directly attacks both halves of the 89% Altis refusal rate safely: **fixed telemetry + decomposed R1 + 12v12 Altis town panel (R1–R2)**, **real-ground corner fixes + in-place holds + squad/player-led/leaderless blocker removal (H2 + H4)**, and **exposure scoring + exterior house/wall-end staging candidates (P3 + P2)**.

Cut in this order:
1. **Cut P4 (blind-hold relocation, B8) completely.** Five prior move-under-contact prototypes closed negative (`docs/workpad/workplan.md`), and if H2 + P2 + P3 already seat soldiers at corners when they enter cover, relocation buys little for high casualty risk.
2. **Cut full 180 s multi-cue acoustic memory and standalone stale information looks (most of H1/B6).** Replace with a minimal 45–60 s dated squad-sighting store (fixing `bcombat_fnc_corner_threats`'s 30 s filter and `bcombat_fnc_anchor_from_knowledge`'s `-1` bug) and narrow H3 to watching a close screened street edge only if R1 + the VR acquisition probe prove screened sightlines remain the main bottleneck after P2/P3/H2.
3. **Cut R3 ride-along counts** (short-rush spacing, past-spot free ground) and non-intersecting Q13 audits (keep only `bcombat_fnc_cover_is_occupied` and the unseen-death guard where H1/P2 touch them).
4. **Keep player-led routine support minimal:** admit player-led soldiers to holds and routines when no explicit player move/order conflicts, without opening voluntary repositioning for them.

---

## 7. The first three bounded build tasks

**Task 1: Fix funnel telemetry and run the decomposed Altis town baseline**
**Aim:** Repair routine-funnel logging/analysis bugs, add a 12v12 sloped Altis town scene to the panel, run the decomposed flat+sloped real-ground count (including non-hold stationary soldiers), and run the VR unknown-enemy acquisition and gaze-hold probes.
**Files:** `tools/action_records.py`, `tools/panel.py`, `addons/main/lib/action.sqf`, `tools/test_harness/bcombat_test.VR/bench/teamfight_observer.sqf`, `docs/research/probes/routine_use/use.py`, and new town/probe mission scripts under `tools/test_harness/` and `docs/research/probes/`.
**Must show:** Emerged `"up"` turns counted in `tools/action_records.py`, matched mission-time hit windows and fixed own-vs-report look classification in `use.py`, flushed mission-time `PEEK` records, a decomposed cause table (non-hold stationary, house exclusion, wall inset, cross-slope Z, off-terrain, lean standoff, screened line) across flat and sloped Altis towns, and VR probe data on unknown-enemy peek acquisition and `setVectorDir` vs `doWatch` gaze hold.
**Must not touch:** Any AI behaviour or decision code under `addons/main/lib/` outside `action.sqf` instrumentation.

**Task 2: Re-register Body dev switch, fix real-ground corner geometry, and clear hold/squad blockers**
**Aim:** Re-create `bcombat_dev_body` and remove the confirmed geometry, hold-admission, and squad blockers that prevent stationary town soldiers from taking corners.
**Files:** `addons/main/config.sqf`, `addons/main/lib/corner.sqf`, `addons/main/lib/suppression.sqf`, `addons/main/lib/task.sqf`, `addons/main/lib/predicates.sqf`, `addons/main/lib/blind_hold.sqf`, `addons/main/lib/owner.sqf`, `addons/main/lib/maintenance.sqf`, and VR tests under `tools/test_harness/`.
**Must show:** Behind `bcombat_dev_body`, zero-regression with switch off, cross-slope `getTerrainHeightASL` in `bcombat_fnc_corner_at_edge`/`corner_hope`, step-only standoff fallback, `corner_threats` squad-age ordering fixed, `corner_blind_offer` recovery bias fixed, `"ATTACKFIRE"`/`"ATTACK AND FIRE"`/`"squad stopped"`/leaderless/player-led routine admission, in-place holds for covered `"stay"` and waypointless leaders, and working-corner survival past 30 s — verified by VR tests (`test_corner_real_ground`, `test_hold_in_place`, `test_player_led_corner`) and one clean suite pass.
**Must not touch:** `addons/main/lib/cover.sqf`, `addons/main/lib/utility.sqf`, watching-corner street scanning, or long-horizon memory stores.

**Task 3: Re-register Cover dev switch, add refund-based exposure scoring, and unlock safe town corner candidates**
**Aim:** Re-create `bcombat_dev_cover`, score candidate cover and `"stay"` for multi-threat and unknown-arc exposure first, fix the unseen-enemy occupancy leak, and then add exterior house lee/corner-staging candidates and two-slot long-wall endpoints.
**Files:** `addons/main/config.sqf`, `addons/main/lib/cover.sqf`, `addons/main/lib/utility.sqf`, `addons/main/lib/geometry.sqf`, and VR tests under `tools/test_harness/`.
**Must show:** Behind `bcombat_dev_cover`, zero-regression with switch off, shelter-refund exposure (`known_shelter` with 0.25 s local group cache + 6-ray slope-adjusted `arc_shelter`) preserving `bcombat_fnc_cover_evaluate`'s optimistic pruning, flank-exposed `Stay` check, perceived-only `bcombat_fnc_cover_is_occupied`, exterior house staging spots (~1.25 m lateral shadow) and dual long-wall slots landing inside corner catchment without raising flank hits on the 12v12 Altis town scene — verified by VR tests (`test_cover_exposure`, `test_cover_town_candidates`) and one clean suite pass.
**Must not touch:** `addons/main/lib/corner.sqf`, `addons/main/lib/task.sqf`, `addons/main/lib/position.sqf`, blind-hold relocation, or `bcombat_corner_aim`.
