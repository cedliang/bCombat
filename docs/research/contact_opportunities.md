# Same-batch competing contact opportunities

[Research queue](README.md) · Last updated 2026-12-16 · Tested executable ref `e98f9f6` · Branch start `cfe2799` · [Fixtures and replay](probes/contact_opportunities/README.md)

## Answer

**Recommendation: Defer or close this item because meaningful opportunities are too rare or adequately handled already.**

On default gameplay settings (`e98f9f6`, Arma 3 Console `2.22.154089` Stable Linux x64, CBA `3.20.0.261124`, bCombat `1.26`), the architectural weakness described in [P3 (`contact_responses.md`)](../plans/contact_responses.md) is **100% reproducible in synthetic single-batch tests**, yet produced **0 genuinely missed usable opportunities across 48 calibrated natural missions** (`3,442` raw danger batches across `37` instrumented missions, `429` independent 10 Hz visibility windows, and `123` geometric multi-contact overlap episodes totaling `1,545.4` unit-seconds, plus `11` uninstrumented `quiet` controls).

| Question | Direct observation (`e98f9f6`, default settings) | Interpretation |
| --- | --- | --- |
| Does single-event selection drop an eligible same-batch alternative in synthetic batches? | **Yes, deterministically** across `36` default cases × `2` repeats (`c8_pair_AB/BA`, swapped-wall controls, `c0_pair_AB/BA`, `c0_preconfirm_AB/BA`, `c5_c3_pair_53/35`, `act_ignored_pair_AB/BA`) and `6` optional LOF-safety controls × `2` repeats. | The selection-before-eligibility pipeline genuinely discards eligible same-batch entries at first-contact (`_hadContact`), prioritisation (`_priority > _selectedPriority`), eligibility (`visibility`, `non_fire_cause`, `knprec_c03`, optional `lof_blocked`), and admission (`ignoreTarget` at `< 50 m`). |
| Do natural `0.1 s` Arma 3 danger batches actually deliver the competing pairs? | **Almost never.** `3,009 / 3,431` (`87.7%`) server batches and `11 / 11` HC batches contain a single event. Across `3,442` calibrated raw batches (plus `374` exploratory pilot batches): **`0` batches** had `2+ Cause 8`, **`0` batches** had `2+ Cause 0`, and **`0 / 100`** `Cause 5` batches co-occurred with `Cause 3`. Only `21 / 3,442` (`0.61%`) contained `2+` distinct fireable enemies (`Cause 0, 3, 8`). | Arma emits `Cause 8` (`DCCanFire`) for one current aim target, staggers `Cause 0` (`DCEnemyDetected`) across sensor ticks even on simultaneous two-target reveals (`sudden_pair`), and keeps `Cause 5` separate from `Cause 3`. |
| When multi-contact or non-fire-outranking batches do occur (`20 / 2,231` full batches), are usable opportunities missed? | **`0 / 2,231` batches (`0 / 26` full missions).** Of the `20` batches: `10` had an ineligible alternative (`8` occluded `vis = 0`, `1` dead, `1` angle `167°`), `2` admitted/refreshed the winner while `_hadContact` dropped a stale `Cause 0`, `5` were blocked by an active task (`move_to_cover` prio 100 or active `task_fire`), and `3` were already adequately handled (active prio-11 return fire or active native targeting). | A bounded same-batch selector on the current `0.1 s` danger queue would have admitted **zero** additional useful responses across all calibrated missions while carrying side-effect risks around first-contact `_hadContact`, pre-confirmation `reveal`, and single-roll suppression. |
| Did observation distort batch delivery or hide failures? | **No.** `full` vs `minimal` vs `quiet` matched on multi-event share (`12.3%` vs `12.3%`), multi-fireable-enemy rate (`0.63%` vs `0.58%`), cause mix, first-shot times (`2.11 / 2.51 / 2.30 s` in `cqb_team`; `7.21 / 6.18 / 7.29 s` in `team_open`; `5.21 / 5.51 / 5.52 s` in `overlap`), and median wrapper cost (`1.0 ms`). | The scarcity of same-batch conflicts is an engine delivery property, not a measurement artifact. |
| Does the full-detail path run on a Headless Client owner? | **Yes.** `hc_overlap` (`2/2` runs) confirmed `HC1` owned the observer (`local = true`, `is_ai_unit = true`, `is_in_detail_range = true`), executed `danger_handle_queue` with `0` vanilla fallback calls, and delivered the same single-event batches (`6` and `5`). | Empty-server degradation did not confound the server runs; HC ownership behaves identically. |

**Confidence and primary limits.** High confidence for the specific design question asked by the first P3 experiment ("does the current `0.1 s` danger queue lose meaningful same-batch contact opportunities often enough on default gameplay settings to justify a same-batch selector?"). Results are bounded by VR flat-terrain scenes up to `4v4`, scripted non-lethal crossing loops (`allowDamage false` in `overlap`/`staggered`/`sudden_pair`), default-off `bcombat_allow_lof_safety = false`, and the absence of dense real-terrain (`Altis`/`Stratis`) `12v12+` urban firefights or live human/Zeus/JIP sessions. See [Sampling limits and revisit triggers](#sampling-limits-and-revisit-triggers).

## Question and scope

In `e98f9f6`, [`danger.fsm`](../../addons/main/fsm/danger.fsm) collects danger entries over `bcombat_danger_fsm_timeout = 0.1 s` and passes the raw `_queue` to [`bcombat_fnc_danger_handle_queue`](../../addons/main/lib/fsm.sqf#L349-L416), which calls [`bcombat_fnc_process_danger_queue`](../../addons/main/lib/fsm.sqf#L186-L346). That function applies per-entry side effects (alertness, suppression, timeouts, `bcombat_fnc_reveal`) and returns a **single** winning entry `_ret` chosen strictly by cause priority (`[20, 4, 8, 3, 5, 12, 1, 0, 15, -1, 6]` for Causes `0..10`) with first-arrival tie-breaking (`_priority > _selectedPriority`). Only after `_ret` is returned does `danger_handle_queue` test whether `_ret` is a fireable cause (`0, 3, 8`), within angle, precision (`knprec < 2`), visibility (`> 0.5`), range, suppression roll, and optional LOF safety, and then request [`bcombat_fnc_task_set`](../../addons/main/lib/task.sqf) for `bcombat_fnc_task_fire` (priority `1`, mode `1`).

This investigation executes **only the first bounded experiment** specified in [the P3 plan](../plans/contact_responses.md):

1. **Controlled stage isolation**: prove where competing same-batch alternatives disappear on default gameplay settings (plus the optional `bcombat_allow_lof_safety` control) without altering production code or adding duplicate knowledge/alert/random side effects.
2. **Natural-occurrence measurement**: observe raw pre-filter danger batches, independent 10 Hz visibility windows, geometric overlaps, tasks, admission/refusal, and actual responses across team firefights, duels, staggered vs overlapping crossings, simultaneous reveals, observer-interference controls, and HC ownership.
3. **Decision**: recommend whether to proceed with a bounded same-batch selector, narrow it, defer/close it, or run one further discriminating experiment.

Out of scope: implementing any selector, persistent contact list, wider queue window, proximity sensor, attention controller, or production gameplay/harness changes.

## Prior evidence

- **Code inspection (`e98f9f6`)**:
  - [`addons/main/fsm/danger.fsm`](../../addons/main/fsm/danger.fsm): checks `bcombat_enable && ([_this] call bcombat_fnc_is_in_detail_range)` before calling `bcombat_fnc_danger_handle_queue`; otherwise falls back to vanilla gesture/danger paths (`bcombat_fnc_danger_signal_enemy`). On an empty dedicated server, `bcombat_fnc_is_in_detail_range` requires `bcombat_degradation_distance = -1` (or a nearby player) to stay on the full-detail path.
  - [`addons/main/lib/fsm.sqf`](../../addons/main/lib/fsm.sqf#L211-L416): `Cause 9` (`DCBulletClose`) is skipped at line 218; `Cause 1` and `6` are filtered at line 228; `(enemy, cause)` pairs are deduplicated via `_processed` at line 232; `Cause 0` (`DCEnemyDetected`) requires `lastSeen >= 0` (line 235) and skips all further `Cause 0` entries once `_hadContact` becomes `true` (lines 240–249); `bcombat_fnc_reveal` runs on every surviving `Cause 0, 3, 8` entry (lines 283–285); `_priority > _selectedPriority` keeps the first entry on ties (lines 301–304); `danger_handle_queue` exits immediately if `_topCause` fails any eligibility gate (lines 361–406), and invokes `bcombat_fnc_task_set` (and `bcombat_stats_fire` in dev mode) at lines 413–414 without checking `bcombat_fnc_is_target_ignored`.
  - [`addons/main/lib/task.sqf`](../../addons/main/lib/task.sqf): `bcombat_fnc_task_set` checks `bcombat_fnc_is_target_ignored`, same-enemy fire refresh, priority preemption (`prio > curPrio`), and `bcombat_fnc_owner_may_act`. Inside `bcombat_fnc_task_fire` (mode 1), a visible `assignedTarget` overrides the passed `_enemy` on the first execution frame.
  - [`addons/main/config.sqf`](../../addons/main/config.sqf): `bcombat_allow_lof_safety` and `bcombat_allow_lof_sidestep` both default `false`; `bcombat_danger_fsm_timeout` defaults `0.1`; `bcombat_visibility_threshold` defaults `0.5`.
- **Existing tests and benchmarks**: [`test_lof_safety.sqf`](../../tools/test_harness/bcombat_test.VR/tests/test_lof_safety.sqf) demonstrates LOF blocking under explicit `bcombat_allow_lof_safety = true`; [`test_danger_queue.sqf`](../../tools/test_harness/bcombat_test.VR/tests/test_danger_queue.sqf) verifies cause filtering and priority; [`bench_contact.sqf`](../../tools/test_harness/bcombat_test.VR/bench/bench_contact.sqf) supplies the `team_open` (`4v4` at 200 m) and `duel_open` (`1v1` at 120 m) geometries adapted here.
- **Earlier research**: [Event delivery](event_delivery.md) and its raw queue observer [`watch.sqf`](probes/events/watch.sqf) showed how Arma batches danger events (`Cause 3` quadruplets, `Cause 9` floods, HC locality); [Engine knowledge](engine_knowledge.md) established the `targetKnowledge` pre-confirmation window (`lastSeen > 0` before `groupKnows`/`unitKnows` turn `true`) and `knowsAbout` behaviour.

## Reproduction

Full step-by-step replay commands and script inventory live in [`probes/contact_opportunities/README.md`](probes/contact_opportunities/README.md).

### Revisions, environment, and settings

- **Executable baseline**: `e98f9f6af9529748967afd24addce7d7419d985a` (bCombat `1.26`, built via the harness commit cache; main PBO SHA-256 `11c2aa2e07a97ce0d05c8f4e567b1acaf8f60a658caefb018ac568f403e35ec1`).
- **Research branch**: `codex/contact_opportunity_research`, branched from `cfe279992dcd8304f523191efba15fa5abc588da` (`git diff --stat e98f9f6 -- addons tools` empty; `cfe2799` differs from `e98f9f6` in documentation only).
- **Runtime**: Arma 3 Console `2.22.154089` Stable Linux x64, CBA `[3,20,0,261124]`, danger FSM `x\bcombat\addons\main\fsm\danger.fsm`, Docker image `ghcr.io/brettmayson/arma3server/arma3server:latest` (`sha256:9eaf989c200df82dc316cae3ac416f01ef0ad721ac44e13d23dd341cd5076d41`), read-only seeded volume `bcombat_arma3_test`, Python `3.14.10`, HEMTT `1.22.0`, 12-thread Linux host, strictly serial execution (`-j 1`; 1-min host loadavg range `0.00–1.50` across runs).
- **Gameplay settings**: Every CBA setting left at its production default (`bcombat_danger_fsm_timeout = 0.1`, `bcombat_danger_max_distance = 1250`, `bcombat_visibility_threshold = 0.5`, `bcombat_allow_lof_safety = false`, `bcombat_allow_lof_sidestep = false`, `bcombat_dev_mode = false`, etc.) except `bcombat_degradation_distance = -1` so full-detail `danger_handle_queue` runs on empty servers and HC1. The separate `controlled_lof` arm sets `bcombat_allow_lof_safety = true` and `bcombat_allow_lof_sidestep = false` for its five LOF-enabled cases while keeping a default-off control (`lof_default_off_AB`).
- **Instrumentation discipline**: [observe.sqf](probes/contact_opportunities/observe.sqf) wraps `danger_handle_queue`, `process_danger_queue`, `reveal`, `alert_raise`, `danger`, `fsm_trigger`, `task_set`, `task_fire_engage`, `task_self_clear`, and `task_clear` strictly as pass-through observers with `canSuspend` -> `CBA_fnc_directCall` guards (preventing double-logging) and split `bEnt`/`obsU` rows (`< 1020` bytes per `diag_log` line). [common.sqf](probes/contact_opportunities/common.sqf) evaluates eligibility and admission purely read-only: it never calls `reveal`, `alert_raise`, `random`, or any mutating command. `minimal` records only raw pre-filter `(cause, enemy)` pairs; `quiet` installs zero wrappers and attaches only passive `FiredMan`/`Hit`/`Killed` EHs.

### Dataset and validation summary

- **Accepted runs (`52` missions)**: `4` controlled missions (`controlled` ×2, `controlled_lof` ×2) + `48` calibrated natural/HC missions (`26` server `full`, `9` server `minimal`, `11` server `quiet`, `2` `hc_overlap` with `--hc`). Every accepted log passed [evidence.py](probes/contact_opportunities/evidence.py) (`1/1` `test_probe` pass, exact engine/CBA/bCombat/FSM headers, `< 1020`-byte line guard, exact row counts, clean stock roster removal, and **`0`** vanilla fallback calls on in-scope AI) and manual review of [`records.py`](probes/records.py) (`54` Arma processes = `52` servers + `2` HCs, showing only stock Linux/HC startup lines and zero SQF errors or warnings).
- **Excluded pilot and rejected runs (`12` missions, archived separately)**:
  - `rejected_pilot_01/controlled-full-01.rpt`: early controlled pilot rejected because `c0_unseen_A_seen_B` spawned `_eA` before placing its screen (fixed by pre-placing the screen).
  - `rejected_pilot_02/team_open-full-01.rpt`: early natural pilot rejected when multi-entry `batch`/`obs` rows hit Arma's 1023-byte `diag_log` truncation (fixed by splitting `bEnt` and `obsU` rows and enforcing `< 1020` bytes in `evidence.py`).
  - `pilot_natural/` (`6` runs: `5` early natural pilots + `1` pre-fix `hc_overlap` rejected on unescaped `\` in `fsmDanger` JSON) and `pilot_verify/` (`4` post-fix verification pilots, including `overlap-full-01` which captured a rare `[C0(E0), C8(E1)]` batch analyzed below). None of these `10` exploratory runs are pooled into the `48`-mission calibrated denominators.

## Controlled experiment results

All `36` default-setting cases (`controlled-full-01`, `controlled-full-02`) and `6` optional LOF controls (`controlled_lof-full-01`, `controlled_lof-full-02`) ran in isolated VR cells with fresh actors (`S` at `[0, 0]`, `A` at `[-12, 36]` (`37.9 m`, `-18.4°`), `B` at `[+12, 36]` (`37.9 m`, `+18.4°`); wall placed at `12 m` toward occluded target after personal sight was acquired, reducing `visibility` to `0.000` while preserving `knowsAbout = 4` and `knprec < 0.1`). Every stage attribution reproduced identically across both repeats (`2/2`), with one instructive timing nuance on the transient pre-confirmation window (`c0_preconfirm_AB`/`BA`).

### Stage-by-stage attribution (`controlled`, default settings, `2` independent repeats)

| Group | Case | Raw batch | Selected | Sync task | Mid task (`+0.3 s`) | Alert Δ | Rev confirm | Disappearance / outcome stage |
| --- | --- | --- | --- | --- | --- | ---: | ---: | --- |
| Cause 8 (equal prio 15) | `c8_sole_A_closed` | `C8(A)` | `C8(A)` | — | — | `0` | `0` | Eligibility veto: `visibility` (`0.000`) |
| | `c8_sole_B_clear` | `C8(B)` | `C8(B)` | `fire:B` | `fire:B` | `0` | `0` | Admitted (`B`) |
| | `c8_pair_AB` | `C8(A), C8(B)` | `C8(A)` | — | — | `0` | `0` | **Prioritisation** drops eligible `B` (first-arrival tie); `A` fails `visibility` |
| | `c8_pair_BA` | `C8(B), C8(A)` | `C8(B)` | `fire:B` | `fire:B` | `0` | `0` | Admitted (`B`); `A` outranked (ineligible) |
| | `c8_pair_AB_swapwall` | `C8(A), C8(B)` | `C8(A)` | `fire:A` | `fire:A` | `0` | `0` | Geometry-swapped control (`B` walled): admitted (`A`) |
| | `c8_pair_BA_swapwall` | `C8(B), C8(A)` | `C8(B)` | — | — | `0` | `0` | Geometry-swapped control (`B` walled): **Prioritisation** drops eligible `A`; `B` fails `visibility` |
| | `c8_both_closed` | `C8(A), C8(B)` | `C8(A)` | — | — | `0` | `0` | Both ineligible (`visibility`); `0` shots |
| | `c8_dup_A` / `c8_dup_B` | `C8(A)×2` / `C8(B)×2` | `C8(A)` / `C8(B)` | — / `fire:B` | — / `fire:B` | `0` / `0` | `0` / `0` | **Deduplication** collapses duplicate `(enemy, 8)` cleanly |
| | `c8_empty` | `[]` | none | — | — | `0` | `0` | Empty control: no selection, no task |
| Cause 0 (equal prio 20, first-contact) | `c0_sole_A_closed` | `C0(A)` | `C0(A)` | — | — | `+25` | `0` | First-contact alert applied; `A` fails `visibility` |
| | `c0_sole_B_clear` | `C0(B)` | `C0(B)` | `fire:B` | `fire:B` | `+25` | `0` | First-contact alert applied; admitted (`B`) |
| | `c0_pair_AB` | `C0(A), C0(B)` | `C0(A)` | — | — | `+25` | `0` | **First-contact (`_hadContact`)** drops eligible `B` before reveal/priority; `A` fails `visibility` |
| | `c0_pair_BA` | `C0(B), C0(A)` | `C0(B)` | `fire:B` | `fire:B` | `+25` | `0` | Admitted (`B`); `A` dropped by `_hadContact` (ineligible) |
| | `c0_both_closed` | `C0(A), C0(B)` | `C0(A)` | — | — | `+25` | `0` | Single `+25` alert; both fail `visibility`; `0` shots |
| | `c0_dup_B` | `C0(B), C0(B)` | `C0(B)` | `fire:B` | `fire:B` | `+25` | `0` | **Deduplication**: single `+25` alert, admitted (`B`) |
| | `c0_unseen_A_seen_B` | `C0(A), C0(B)` | `C0(B)` | `fire:B` | `fire:B` | `+25` | `0` | **Event filtering** drops unseen `A` (`lastSeen < 0`) before consuming `_hadContact`; `B` succeeds |
| | `c0_prior_known_A_sole_B` | `C0(B)` | none | — | — | `0` | `0` | **First-contact**: prior live enemy in `targets [true, 500]` sets `_hadContact = true`, skipping `B` |
| | `c0_preconfirm_AB` | `C0(A), C0(B)` | `C0(A)` | — | — | `+25` | `0` | **First-contact** before `reveal`: `A` fails `knprec_c03` (`1000 >= 2`); in Run 2 (both unconfirmed), `B` loses both `reveal` (`knowsAbout` stays `0`) and fire |
| | `c0_preconfirm_BA` | `C0(B), C0(A)` | `C0(B)` | `fire:B` | `fire:B` | `+25` | `1` (R1) / `0` (R2) | Reversed order: in Run 1 (both unconfirmed), `B` gets `reveal` (`0 -> 4`, `gKnows` false -> true) and admits `fire:B` |
| Cause 5 (prio 12) vs Cause 3 (prio 3) / 8 (prio 15) | `c5_sole` | `C5(M)` | `C5(M)` | — | — | `+25` | `0` | Eligibility veto: `non_fire_cause` (`casualty` alert `+25`) |
| | `c3_sole_B_clear` | `C3(B)` | `C3(B)` | `fire:B` | `fire:B` | `0` | `0` | Admitted (`B`) |
| | `c5_c3_pair_53` | `C5(M), C3(B)` | `C5(M)` | — | — | `+25` | `0` | **Prioritisation** (`12 > 3`): `C5` wins, exits at `non_fire_cause`, drops eligible `C3(B)` |
| | `c5_c3_pair_35` | `C3(B), C5(M)` | `C5(M)` | — | — | `+25` | `0` | **Order-independent prioritisation** (`12 > 3`): `C5` still wins and drops eligible `C3(B)` |
| | `c5_dup_c3` | `C5(M)×2, C3(B)` | `C5(M)` | — | — | `+25` | `0` | **Deduplication** keeps single `+25` alert; `C5` drops `C3(B)` |
| | `c5_c3_closed` | `C5(M), C3(A)` | `C5(M)` | — | — | `+25` | `0` | `C3(A)` was ineligible (`visibility`) |
| | `c5_c8_pair_58` | `C5(M), C8(B)` | `C8(B)` | `fire:B` | `fire:B` | `+25` | `0` | Priority bracket control: `C8` (`15 > 12`) beats `C5`, preserving `+25` casualty alert AND admitting `fire:B` |
| Active task, assignment, restrictions | `act_fire_running_diff` | `C8(B)` | `C8(B)` | `fire:C` | `fire:C` | `0` | `0` | **Task admission** refuses (`owner_may_act`: equal prio 1 on different enemy `C`) |
| | `act_fire_running_same` | `C8(B)` | `C8(B)` | `fire:B` | `fire:B` | `0` | `0` | **Task admission** refreshes existing `task_fire(B)` (`refreshed_same`) |
| | `act_init_fire_running` | `C8(B)` | `C8(B)` | `fire:B` | `fire:B` | `0` | `0` | **Task admission** preempts prio-0 initiative fire (`refreshed_switch`, `1 > 0`) |
| | `act_cover_running` | `C8(B)` | `C8(B)` | `cover` | `cover` | `0` | `0` | **Task admission** refuses (`owner_may_act`: `move_to_cover` prio 100) |
| | `act_assigned_visible` | `C8(B)` | `C8(B)` | `fire:B` | `fire:C` | `0` | `0` | **Execution** (`task_fire` mode 1): admitted `B` on frame `F`, substituted visible `assignedTarget = C` on frame `F+1` |
| | `act_assigned_occluded` | `C8(B)` | `C8(B)` | `fire:B` | `fire:B` | `0` | `0` | **Execution**: occluded `assignedTarget = C` is not substituted; keeps `B` |
| | `act_hold_fire` | `C8(B)` | `C8(B)` | — | — | `0` | `0` | Eligibility veto: `hold_fire` (`GREEN`/`BLUE` combat mode); `0` shots |
| | `act_ignored_pair_AB` | `C8(A), C8(B)` | `C8(A)` | — | — | `0` | `0` | **Task admission** discovery: `< 50 m` `ignoreTarget` `A` passes all `danger_handle_queue` gates, refused in `task_set` (`is_target_ignored`), dropping clear `B` |
| | `act_ignored_pair_BA` | `C8(B), C8(A)` | `C8(B)` | `fire:B` | `fire:B` | `0` | `0` | Reversed order: admitted (`B`); ignored `A` outranked |

### Optional experimental friendly-obstruction control (`controlled_lof`, `2` repeats)

| Case | `allow_lof_safety` | Raw batch | Selected | Sync task | Mid task | Outcome / stage |
| --- | --- | --- | --- | --- | --- | --- |
| `lof_default_off_AB` | `false` (default) | `C8(A), C8(B)` | `C8(A)` | `fire:A` | `fire:A` | Default setting does **not** block friendly-obstructed `A`; admits `A` (`4–5` shots) |
| `lof_sole_A_blocked` | `true` | `C8(A)` | `C8(A)` | — | — | Eligibility veto: `lof_blocked` |
| `lof_sole_B_clear` | `true` | `C8(B)` | `C8(B)` | `fire:B` | `fire:B` | Admitted (`B`) |
| `lof_pair_AB` | `true` | `C8(A), C8(B)` | `C8(A)` | — | — | **Prioritisation** drops clear `B`; `A` fails `lof_blocked` |
| `lof_pair_BA` | `true` | `C8(B), C8(A)` | `C8(B)` | `fire:B` | `fire:B` | Admitted (`B`); blocked `A` outranked |
| `lof_both_blocked` | `true` | `C8(A), C8(B)` | `C8(A)` | — | — | Both `lof_blocked`; `0` shots |

### Key controlled findings beyond the expected order flips

1. **Native AI still engaged clear `B` promptly after batch rejection.** Even when `danger_handle_queue` rejected `A` and admitted no `task_fire`, Arma's native combat AI engaged and fired at known visible `B` within `0.67–0.70 s` in `c8_pair_AB` (`+0.67 s`, `2–3` shots), `c0_pair_AB` (`+0.67 s`, `3` shots), `c5_c3_pair_35` (`+0.63–0.77 s`, `2–3` shots), `act_ignored_pair_AB` (`+0.70 s`, `1–2` shots), and even `c8_empty` (`+0.80 s`, `2–3` shots) — virtually indistinguishable from admitted `task_fire(B)` first-shot latency (`+0.50–0.80 s` in `c8_pair_BA`/`c0_pair_BA`). The two exceptions were `c0_preconfirm_AB` Run 2 (where `B` remained unconfirmed at `knowsAbout = 0` after `A` consumed `_hadContact`, `0` shots) and `c5_c3_pair_53` Run 1 (where `B` had `groupKnows = true, unitKnows = false`, `0` shots). Under optional `lof_pair_AB`, rejecting `task_fire` left native AI firing at friendly-obstructed `A` (`atk = A` in Run 1) or switching to `B` (`Run 2`).
2. **Pre-confirmation `Cause 0` effect coupling (`c0_preconfirm_AB`/`BA`).** Because `bcombat_fnc_reveal` is invoked *inside* `process_danger_queue` only after `_hadContact` lets a `Cause 0` entry through, any selector that defers `_hadContact` must avoid double-applying `+25` contact alert or confirming multiple contacts with extra `reveal` writes. In Run 2 `c0_preconfirm_AB` and Run 1 `c0_preconfirm_BA`, both contacts were simultaneously in the brief `lastSeen > 0, gKnows/uKnows = false` window, proving both halves of the order flip (`Rev = 0, no task` vs `Rev = 1, fire:B`).
3. **Late admission refusal on `< 50 m` `ignoreTarget` (`act_ignored_pair_AB`).** At `< 50 m`, `danger_handle_queue` skips `knprec < 2` (line 384) and never checks `bcombat_fnc_is_target_ignored`, so `Cause 8` on an ignored enemy passes every queue gate and only fails inside `task_set`, discarding clear `B` and still reaching line 414 (`bcombat_stats_fire` in dev mode).

## Natural occurrence results

### Scene design

- **`team_open`** (`5 full`, `3 minimal`, `3 quiet`): 4v4 open-ground firefight at `200 m` adapted from [`bench_contact.sqf`](../../tools/test_harness/bcombat_test.VR/bench/bench_contact.sqf), `50 s` window, normal lethal damage.
- **`cqb_team`** (`5 full`, `3 minimal`, `3 quiet`): 4v4 close-quarters firefight (`35–55 m`) across staggered concrete walls with frequent line-of-sight breaks, cover moves, explosions, and casualties, `45 s` window, normal lethal damage.
- **`duel_open`** (`3 full`): 1v1 open duel at `120 m` adapted from `bench_contact.sqf`, zero-overlap single-contact control, `45 s` window, normal lethal damage.
- **`overlap`** (`5 full`, `3 minimal`, `3 quiet`): 1 West observer (`W0`) vs 2 East walkers (`E0` crossing a short `~1.4 s` left-lane gap overlapping `E1` crossing a `~7.6 s` right-lane gap at `42 m`, `3` cycles over `40 s`, East `allowDamage false`, `bcombat_allowed_sides = [west]`).
- **`staggered`** (`4 full`, `2 quiet`): same geometry as `overlap`, phased so `E0` and `E1` never overlap (`0` geometric overlaps, `2` cycles over `40 s`).
- **`sudden_pair`** (`4 full`): 1 West observer vs `E0` (`[-12, 42]`) and `E1` (`[+12, 42]`) initially screened by concrete walls that delete on the **exact same frame**, uncovering both simultaneously (`2` cycles over `30 s`).
- **`hc_overlap`** (`2 full`, `--hc`): transfers West observer `W0` to `HC1`, verifies `local`, `is_ai_unit`, `is_in_detail_range`, and logs HC-side full-detail `danger_handle_queue` batches (`0` fallback).

### Per-mission denominators (all 48 calibrated missions)

Every independent mission is reported below, including the `7` full-mode zero-overlap control missions (`duel_open` ×3, `staggered` ×4). Columns: `Bat` = total raw danger batches; `2+Ev` = batches with `>= 2` raw entries; `2+En` = batches with `>= 2` distinct enemies (any cause); `2+Fi` = batches with `>= 2` distinct enemies in fireable causes (`0, 3, 8`); `5+3` = batches with `Cause 5` and `Cause 3`; `GeoOv` = independent 10 Hz episodes where a living soldier had `vis > 0.5` to `>= 2` living enemies simultaneously; `Inel` = multi-event batches with an ineligible discarded alternative; `Elig` = multi-event batches with an eligible discarded alternative (total); `WinF` = subset of `Elig` where the selected winner failed/exited without admitting; `Prev` = `WinF` prevented by existing task/assignment; `Ans` = `WinF` adequately answered natively or subsequently; `Miss` = genuinely missed usable opportunity.

| Mission log | Scene | Obs | Bat | 2+Ev | 2+En | 2+Fi | 5+3 | GeoOv | Inel | Elig | WinF | Prev | Ans | Miss | W Sh/Ht | E Sh/Ht |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `team_open-full-01.rpt` | `team_open` | `full` | 99 | 22 | 4 | 0 | 0 | 8 | 0 | 1 | 1 | 0 | 1 | **0** | 40/17 | 12/0 |
| `team_open-full-02.rpt` | `team_open` | `full` | 265 | 28 | 7 | 2 | 0 | 8 | 0 | 2 | 1 | 0 | 1 | **0** | 85/16 | 72/2 |
| `team_open-full-03.rpt` | `team_open` | `full` | 226 | 24 | 5 | 1 | 0 | 8 | 1 | 0 | 0 | 0 | 0 | **0** | 55/11 | 102/8 |
| `team_open-full-04.rpt` | `team_open` | `full` | 306 | 29 | 9 | 4 | 0 | 8 | 1 | 4 | 3 | 2 | 1 | **0** | 110/20 | 64/2 |
| `team_open-full-05.rpt` | `team_open` | `full` | 348 | 29 | 6 | 1 | 0 | 8 | 0 | 1 | 1 | 1 | 0 | **0** | 97/12 | 84/5 |
| `team_open-minimal-01..03` (3) | `team_open` | `min` | 154 / 208 / 261 | 19 / 26 / 33 | 7 / 8 / 12 | 1 / 1 / 3 | 0 / 0 / 0 | — | — | — | — | — | — | — | 55/14, 74/21, 82/19 | 26/0, 35/3, 48/6 |
| `team_open-quiet-01..03` (3) | `team_open` | `quiet` | — | — | — | — | — | — | — | — | — | — | — | — | 63/9, 61/24, 57/1 | 92/8, 28/0, 97/19 |
| `cqb_team-full-01.rpt` | `cqb_team` | `full` | 157 | 29 | 2 | 1 | 0 | 10 | 1 | 0 | 0 | 0 | 0 | **0** | 16/5 | 27/10 |
| `cqb_team-full-02.rpt` | `cqb_team` | `full` | 145 | 30 | 7 | 2 | 0 | 17 | 2 | 1 | 1 | 1 | 0 | **0** | 5/1 | 26/18 |
| `cqb_team-full-03.rpt` | `cqb_team` | `full` | 205 | 28 | 3 | 1 | 0 | 5 | 2 | 1 | 1 | 1 | 0 | **0** | 24/6 | 57/9 |
| `cqb_team-full-04.rpt` | `cqb_team` | `full` | 194 | 27 | 10 | 1 | 0 | 20 | 2 | 0 | 0 | 0 | 0 | **0** | 23/2 | 48/20 |
| `cqb_team-full-05.rpt` | `cqb_team` | `full` | 128 | 20 | 2 | 1 | 0 | 8 | 1 | 0 | 0 | 0 | 0 | **0** | 28/11 | 0/0 |
| `cqb_team-minimal-01..03` (3) | `cqb_team` | `min` | 138 / 218 / 193 | 21 / 28 / 21 | 4 / 4 / 1 | 1 / 1 / 0 | 0 / 0 / 0 | — | — | — | — | — | — | — | 16/11, 56/19, 39/9 | 18/3, 16/3, 7/6 |
| `cqb_team-quiet-01..03` (3) | `cqb_team` | `quiet` | — | — | — | — | — | — | — | — | — | — | — | — | 1/0, 25/0, 20/9 | 26/13, 35/12, 9/3 |
| `duel_open-full-01..03` (3) | `duel_open` | `full` | 23 / 17 / 10 | 3 / 2 / 3 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 | 0 | 0 | 0 | 0 | 0 | **0** | 13/6, 12/5, 6/5 | 9/0, 9/0, 0/0 |
| `overlap-full-01..05` (5) | `overlap` | `full` | 8 / 7 / 11 / 8 / 10 | 0 | 0 | 0 | 0 | 3 each (15) | 0 | 0 | 0 | 0 | 0 | **0** | 56, 50, 41, 50, 50 / 0 | 0/0 |
| `overlap-minimal-01..03` (3) | `overlap` | `min` | 10 / 8 / 10 | 0 | 0 | 0 | 0 | — | — | — | — | — | — | — | 40, 52, 35 / 0 | 0/0 |
| `overlap-quiet-01..03` (3) | `overlap` | `quiet` | — | — | — | — | — | — | — | — | — | — | — | — | 37, 50, 38 / 0 | 0/0 |
| `staggered-full-01..04` (4) | `staggered` | `full` | 8 / 8 / 8 / 9 | 0 | 0 | 0 | 0 | 0 each (0) | 0 | 0 | 0 | 0 | 0 | **0** | 30, 32, 36, 34 / 0 | 0/0 |
| `staggered-quiet-01..02` (2) | `staggered` | `quiet` | — | — | — | — | — | — | — | — | — | — | — | — | 32, 30 / 0 | 0/0 |
| `sudden_pair-full-01..04` (4) | `sudden_pair` | `full` | 7 / 8 / 7 / 9 | 0 | 0 | 0 | 0 | 2 each (8) | 0 | 0 | 0 | 0 | 0 | **0** | 36, 39, 40, 27 / 0 | 0/0 |
| `hc_overlap-full-01..02` (2) | `hc_overlap` | `HC` | 6 / 5 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | — | — | — | — | — | — | — | — (HC batch verify) | — |
| **Totals** (`26 full` / `9 min` / `2 HC` / `11 quiet`) | | | **2,231 / 1,200 / 11** | **274 / 148 / 0** | **55 / 36 / 0** | **14 / 7 / 0** | **0 / 0 / 0** | **123** (`1,545.4 s`) | **10** | **10** | **8** | **5** | **3** | **0** | — | — |

### Seven-category distinction across the `26` full-mode missions (`429` visibility windows, `2,231` batches)

| Required distinction | Denominator & observed count | Breakdown from logs |
| --- | --- | --- |
| **1. No relevant cue delivered** | **`176 / 429` visibility windows (`41.0%`)** (`team_open`: `28/160`, `cqb_team`: `124/201`, `overlap`: `13/30`, `staggered`: `9/16`, `sudden_pair`: `2/16`, `duel_open`: `0/6`) | Dominant reason an opening goes without a danger-queue fire task. In `team_open`, `6/28` were already natively engaged and `22/28` were busy on another enemy (`0` idle untargeted). In `cqb_team` (median window `1.02 s`), `29/124` were natively engaged, `58/124` busy on another enemy/cover, and `37/124` idle untargeted (brief glances faster than Arma's sensor tick). |
| **2. Contacts delivered in separate batches** | **`234 / 429` windows (`54.5%`)**; **`3,009 / 3,431` (`87.7%`)** single-event server batches (`11/11` HC) | Even across `123` geometric multi-contact overlaps (`1,545.4` unit-seconds), Arma separated contacts across ticks (`0 / 3,442` batches had `2+ C8` or `2+ C0`; `0 / 100` `C5` batches contained `C3`). In `sudden_pair` (`8` simultaneous reveals), `E0` and `E1` cues arrived `1.9–3.2 s` apart in separate batches. |
| **3. Same-batch alternative that was ineligible** | **`10 / 2,231` full batches (`0.45%`)** (`cqb_team`: `8`, `team_open`: `2`) | `8` occluded (`vis = 0.000`), `1` dead (`enemy_null_or_dead` in `team_open-full-03 seq=34`), `1` rear-arc angle (`167.0°`, `team_open-full-04 seq=30`). |
| **4. Same-batch eligible alternative discarded by selector** | **`10 / 2,231` full batches (`0.45%`)** (`team_open`: `8`, `cqb_team`: `2`) | `2` where the selected winner *succeeded* (`admitted` / `refreshed_same`, while `_hadContact` dropped a stale `C0`: `team_open-full-02 seq=16`, `team_open-full-04 seq=181`), plus **`8`** where the winner failed or exited (`5` in Category 5 + `3` in Category 6 below). |
| **5. Response prevented by an existing task or assignment** | **`5 / 8` winner-failed eligible-alt batches** (`team_open`: `3`, `cqb_team`: `2`) | `2` blocked by active `task_move_to_cover` (prio `100`: `cqb_team-full-02 seq=46`, `cqb_team-full-03 seq=30`); `3` blocked by active `task_fire` on another enemy (`prio 1` in `team_open-full-04 seq=22` and `team_open-full-05 seq=63`; `prio 10` in `team_open-full-04 seq=254`). Respecting `owner_may_act` / task priority refuses the alternative identically. |
| **6. Adequate native or subsequent response before opportunity closed** | **`3 / 8` winner-failed eligible-alt batches** (`team_open`: `3`) | `2` had `C2` (`Hit`, prio 8) outranking `C3` (prio 3) on the **same enemy** already under prio-11 hit return fire (`team_open-full-01 seq=79`, `team_open-full-04 seq=29`; soldiers fired at that enemy `+0.80 s` and `+0.30 s` later). `1` (`team_open-full-02 seq=86`) had `[C0(W3), C8(W0)]` where `C0(W3)` was post-first-contact (`_hadContact = true`), `C8(W0)` failed the `sup = 18` suppression roll at `196.9 m`, and `E2` was already natively targeting `W3` (`assignedTarget = W3`), gained `task_fire(2:W3)` `+0.73 s` later, and fired at `W3` inside its `8.94 s` window. |
| **7. Genuinely missed usable opportunity** | **`0 / 2,231` full batches (`0 / 26` missions, `0 / 429` windows, `0 / 123` overlaps)** | Zero instances where an idle, eligible same-batch alternative was discarded by a failing winner and went unanswered before the opportunity closed. |

### Complete composition of raw batches and `Cause 5` / `Cause 3` co-occurrence

Across all `3,431` instrumented calibrated server batches (`2,231 full` + `1,200 minimal`):

- **Batch sizes**: size `1` = `3,009` (`87.7%`), size `2` = `224` (`6.5%`), size `3` = `61` (`1.8%`), size `4` = `98` (`2.9%`, predominantly Arma's `4× Cause 3` quadruplet for a single enemy), size `5–7` = `26` (`0.8%`), size `8–13` = `13` (`0.4%`, two `4× Cause 3` quadruplets or noise bursts).
- **Empty / post-filter batches in `full` mode**: `1,395 / 2,231` (`62.5%`) produced no selected event at all (`786` `Cause 9`-only, `534` post-first-contact `Cause 0`, `56` unseen `Cause 0`, `45` other filtered).
- **Every `Cause 5` (`DCDeadBodyGroup`) batch (`100` batches containing `101` `Cause 5` entries; `62` in `full`, `39` in `minimal`, plus `7` in pilots)**:
  - `79 / 100` arrived completely alone.
  - `16 / 100` co-occurred only with non-fire causes (`4`, `7`, `9`).
  - `1 / 100` (`cqb_team-full-03 seq=112`) co-occurred with an occluded (`vis = 0.000`), post-first-contact `Cause 0` on the same enemy.
  - `4 / 100` (all in `team_open-minimal-01..03`) co-occurred with `Cause 8`, which **already outranks `Cause 5`** (`15 > 12`, confirmed in `c5_c8_pair_58`).
  - **`0 / 100`** (`0 / 107` including pilots) co-occurred with `Cause 3`.
- **Every `2+` fireable-enemy batch (`21 / 3,431`, `0.61%`: `14` `full` + `7` `minimal`)**: `13 / 21` were `Cause 3` quadruplets for two enemies in the same `0.1 s` tick (none of the `7` full-mode ones had an unblocked eligible alternative behind a failing winner), `7 / 21` were post-first-contact `Cause 0` + `Cause 3`/`8` (where `_hadContact` already dropped `Cause 0` cleanly), and `1 / 21` (`team_open-full-04 seq=30`) was `C8(W3) + C3(W2)` with both enemies behind the soldier (`171°` and `167°`).

### Staggered vs overlapping vs simultaneous-reveal comparison (`full` mode)

| Scene (`n`) | `E0` windows (dur med) | `E0` cued / answered | `E1` windows (dur med) | `E1` cued / `task_fire` / shot at | `E1` unanswered | `2+Ev` batches | Geo overlaps (total dur) |
| --- | --- | --- | --- | --- | ---: | ---: | --- |
| `staggered` (`4`) | `8` (`1.42 s`) | `0/8` / `0/8` | `8` (`7.37 s`) | `7/8` / `7/8` (`1.27 s` med) / `8/8` (`0.99 s` med) | **`0 / 8`** | **`0 / 33`** | `0` (`0.0 s`) |
| `overlap` (`5`) | `15` (`1.41 s`) | `5/15` / `4/15` | `15` (`7.62 s`) | `12/15` / `9/15` (`1.97 s` med) / `15/15` (`2.14 s` med) | **`0 / 15`** | **`0 / 44`** | `15` (`17.5 s`) |
| `sudden_pair` (`4`) | `8` (`4.83 s`) | `6/8` / `5/8` | `8` (`9.78 s`) | `8/8` / `6/8` (`7.47 s` med) / `8/8` (`4.66 s` med) | **`0 / 8`** | **`0 / 31`** | `8` (`38.6 s`) |

Two mechanisms explain these crossing results cleanly:

1. **Overlapping geometry did not create same-batch loss.** Across all `31` `E1` openings (`15` overlapping, `8` staggered, `8` simultaneous reveal), `W0` engaged and fired at `E1` in **`31 / 31` windows (`0` unanswered)**. Even in `sudden_pair`, where both concrete walls vanished on the exact same frame (`t ≈ 2.41–2.45 s`), Arma acquired `E0` first (`t ≈ 6.81–7.13 s`) and delivered `E1`'s `Cause 0`/`8` `1.9–3.2 s` later (`t ≈ 8.91–10.17 s`) in separate batches.
2. **Short `1.4 s` crossings fail at sensor cue delivery, not batch selection.** `E0`'s `1.4 s` dashes went unanswered `8/8` times in `staggered` (zero overlap!) and `11/15` times in `overlap` because Arma delivered **no danger cue** during those brief openings (`no_cue_in_window`), not because `E0` lost a same-batch tie.

### Observer interference comparison (`full` vs `minimal` vs `quiet`)

| Scene | Mode (`n`) | W shots med `[min–max]` | W hits med | W 1st shot med | E shots med | Batches/mission med | `2+Ev`/m med | `2+Fi`/m med | Wrapper ms med (max) |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| `team_open` | `full` (`5`) | `85.0` `[40–110]` | `16.0` | `7.21 s` | `72.0` | `265.0` `[99–348]` | `28.0` | `1.0` | `1.00` (`3.00`) |
| | `minimal` (`3`) | `74.0` `[55–82]` | `19.0` | `6.18 s` | `35.0` | `208.0` `[154–261]` | `26.0` | `1.0` | — |
| | `quiet` (`3`) | `61.0` `[57–63]` | `9.0` | `7.29 s` | `92.0` | — | — | — | — |
| `cqb_team` | `full` (`5`) | `23.0` `[5–28]` | `5.0` | `2.11 s` | `27.0` | `157.0` `[128–205]` | `28.0` | `1.0` | `1.00` (`8.00`) |
| | `minimal` (`3`) | `39.0` `[16–56]` | `11.0` | `2.51 s` | `16.0` | `193.0` `[138–218]` | `21.0` | `1.0` | — |
| | `quiet` (`3`) | `20.0` `[1–25]` | `0.0` | `2.30 s` | `26.0` | — | — | — | — |
| `overlap` | `full` (`5`) | `50.0` `[41–56]` | `0.0` | `5.21 s` | `0.0` | `8.0` `[7–11]` | `0.0` | `0.0` | `1.00` (`3.00`) |
| | `minimal` (`3`) | `40.0` `[35–52]` | `0.0` | `5.51 s` | `0.0` | `10.0` `[8–10]` | `0.0` | `0.0` | — |
| | `quiet` (`3`) | `38.0` `[37–50]` | `0.0` | `5.52 s` | `0.0` | — | — | — | — |
| `staggered` | `full` (`4`) | `33.0` `[30–36]` | `0.0` | `11.85 s` | `0.0` | `8.0` `[8–9]` | `0.0` | `0.0` | `1.00` (`4.00`) |
| | `quiet` (`2`) | `31.0` `[30–32]` | `0.0` | `13.39 s` | `0.0` | — | — | — | — |

Cause distributions (`full` vs `minimal`) remained proportional across both `team_open` (`Cause 0`: `260` vs `136`, `Cause 3`: `158` vs `96`, `Cause 5`: `30` vs `19`, `Cause 8`: `187` vs `108`) and `cqb_team` (`Cause 0`: `270` vs `184`, `Cause 3`: `154` vs `95`, `Cause 5`: `32` vs `20`, `Cause 8`: `68` vs `41`), and overall multi-event share was identical (`274 / 2,231 = 12.3%` in `full` vs `148 / 1,200 = 12.3%` in `minimal`). In `overlap`, `full` shot totals were slightly higher (`50` vs `38–40` median) with overlapping ranges (`41–56` vs `35–52` / `37–50`) and identical `0/72` multi-event batches.

### Headless Client full-detail verification (`hc_overlap`)

Both `hc_overlap-full-01.rpt` (`36.2 s`) and `hc_overlap-full-02.rpt` (`36.3 s`) transferred West observer `2:100` to `HC1` (`clientOwner = 4`), confirmed `hcReady = [4, 4, true, -1, "x/bcombat/addons/main/fsm/danger.fsm"]` and `hcOwned = [4, "2:100", local=true, is_ai=true, in_detail=true, alive=true]`, logged `6` and `5` single-event full-detail `danger_handle_queue` batches (`Cause 0` and `Cause 8` against `2:106` and `2:112`), and recorded **`0`** vanilla fallback calls (`fallback = [0, 0]`).

## Representative traces

### Controlled traces (`controlled-full-01.rpt`, `controlled-full-02.rpt`, `controlled_lof-full-01.rpt`)

1. **Equal-priority `Cause 8` order flip (`controlled-full-01.rpt`, `seq=3` vs `seq=4`)**:
   - `c8_pair_AB` (`t=9.195, f=360`): raw `[C8(A) vis=0.000 kn=[1,1,1,1] elig=visibility, C8(B) vis=1.000 kn=[1,1,1,1] elig=eligible]`. Both receive `reveal` (`4 -> 4`); `C8(A)` selected (`15 > -1`); `C8(B)` outranked (`15 > 15` false); `danger_handle_queue` exits at `visibility <= 0.5`; `taskReq = []`. Native AI still fires at `B` at `t=9.863` (`+0.668 s`, `3` shots).
   - `c8_pair_BA` (`t=12.379, f=455`): reversed `[C8(B), C8(A)]` selects `C8(B)` -> `taskReq: admitted, True` -> `fireEngage` at `f=456` (`S -> B`) -> `2` shots at `B` starting `t=13.150` (`+0.771 s`).
2. **Pre-confirmation `Cause 0` reveal loss (`controlled-full-02.rpt seq=19` vs `controlled-full-01.rpt seq=20`)**:
   - `c0_preconfirm_AB` (Run 2, `t=58.913, f=1847`): raw `[C0(A) gK/uK=0/0 vis=0.000, C0(B) gK/uK=0/0 vis=1.000]`. `A` consumes `_hadContact = true`, gains `+25` alert, calls `reveal(A)` (`0 -> 0`), drops `B` before `reveal(B)`, then fails `knprec_c03`. Post-case `B` remains `knowsAbout = 0, gK/uK = 0/0`, `0` shots.
   - `c0_preconfirm_BA` (Run 1, `t=65.674, f=2049`): raw `[C0(B) gK/uK=0/0 vis=1.000, C0(A) gK/uK=0/0 vis=0.000]`. `B` consumes `_hadContact = true`, calls `reveal(B)` (`0 -> 4, gK: false -> true`), passes `knprec_c03`, admits `task_fire(B)` (`fireEngage` at `f=2050`).
3. **Casualty `Cause 5` masking `Cause 3` (`controlled-full-01.rpt`, `seq=23` & `seq=24`)**:
   - `c5_c3_pair_53` (`t=75.308, f=2337`) and reversed `c5_c3_pair_35` (`t=78.476, f=2432`): both select `C5(M)` (`prio 12 > 3`), apply `+25` `casualty` alert, call `reveal(B)` (`4 -> 4`), and exit at `non_fire_cause`, admitting no task.
4. **`< 50 m` `ignoreTarget` admission-stage loss (`controlled-full-01.rpt`, `seq=35` vs `seq=36`)**:
   - `act_ignored_pair_AB` (`t=112.221, f=3442`): raw `[C8(A) dist=36.87 vis=1.000 ign=true elig=eligible admit=refuse_ignored, C8(B) dist=36.87 vis=1.000 ign=false elig=eligible admit=admit_new]`. `C8(A)` passes every gate in `danger_handle_queue`, requests `task_set(task_fire, prio=1, A)`, and is `refused` inside `task_set`, discarding `B`. Reversed `act_ignored_pair_BA` (`seq=36`) admits `task_fire(B)`.
5. **Mode-1 execution substitution (`controlled-full-01.rpt`, `seq=32`)**:
   - `act_assigned_visible` (`t=103.299, f=3175`): `C8(B)` admits `task_fire(B)` synchronously, then on frame `3176` (`t=103.332`) `task_fire` substitutes visible `assignedTarget = C` (`fireEngage: target = C`).
6. **Optional LOF-safety control (`controlled_lof-full-01.rpt`, `seq=4` vs `seq=5`)**:
   - `lof_pair_AB` (`t=12.74`): `C8(A)` selected, vetoed at `lof_blocked`, discarding clear `C8(B)`; native AI fires at `A` at `13.449 s`. Reversed `lof_pair_BA` (`t=15.99`) admits `task_fire(B)`.

### Live natural traces (`calibrated/` and exploratory `pilot_verify/`)

1. **Multi-enemy `Cause 3` quadruplet blocked by existing `task_fire` (`team_open-full-04.rpt`, `seq=22`, `t=9.891, f=381`, unit `W1`)**:
   - State: running `task_fire(prio=1, enemy=E3)`, `assignedTarget = E3`, `sup = 0`.
   - Raw batch (`8` entries): `4× C3(E2)` (`dist=202.4 m, vis=1.000, elig=eligible`) + `4× C3(E1)` (`dist=199.5 m, vis=0.691, elig=eligible`).
   - Result: dedup collapses to `C3(E2)` (selected) and `C3(E1)` (outranked); `task_set(E2, prio=1)` is `refused` (`owner_may_act` busy on `E3`); `E1` would equally be refused (`refuse_owner_busy`). Native AI switches `assignedTarget` to `E2` by `t=9.991` and fires three shots at `E2` (`t=10.126, 11.332, 12.507`).
2. **Non-fire `Cause 4` outranking `Cause 3` while moving to cover (`cqb_team-full-02.rpt`, `seq=46`, `t=10.968, f=414`, unit `W0`)**:
   - State: running `task_move_to_cover(prio=100)`, `sup = 3`.
   - Raw batch (`5` entries): `4× C3(E2)` (`dist=42.2 m, vis=1.000, elig=eligible`) + `C4(E1)` (`dist=51.1 m, vis=0.000, non_fire_cause`).
   - Result: `C4(E1)` wins (`prio 5 > 3`) and exits at `non_fire_cause`; `C3(E2)` (`0.37 s` remaining window) was already blocked by `task_move_to_cover(100)` (`refuse_owner_busy`).
3. **Post-first-contact `Cause 0` + `Cause 8` failing suppression roll while natively targeting alternative (`team_open-full-02.rpt`, `seq=86`, `t=15.251, f=542`, unit `E2`)**:
   - State: idle (`task = ""`), `assignedTarget = W3`, `getAttackTarget = W3`, `sup = 18`, prior targets `['W3', 'W1', 'W0']`.
   - Raw batch (`2` entries): `C0(W3)` (`dist=203.7 m, vis=0.691`) + `C8(W0)` (`dist=196.9 m, vis=0.691`).
   - Result: `C0(W3)` skipped by `_hadContact = true`; `C8(W0)` selected, fails `random 100 > 18` suppression check (`tasks = []`). `E2` remains natively on `W3`, gains `task_fire(prio=2, W3)` at `t=15.984`, and fires at `W3` at `t=16.750` inside its `8.94 s` window.
4. **Non-fire `Cause 2` outranking `Cause 3` on the same enemy already under hit return-fire (`team_open-full-04.rpt`, `seq=29`, `t=10.092, f=387`, unit `E3`)**:
   - State: running `task_fire(prio=11, enemy=W3)`, `assignedTarget = W3`, `sup = 37`.
   - Raw batch (`7` entries): `C2(W3)`, `C7(W3)`, `C2(W3)`, `4× C3(W3)` (`vis = 0.691`).
   - Result: `C2(W3)` (`prio 8 > 3`) exits at `non_fire_cause`; `E3` continues prio-11 return fire on `W3` and shoots `W3` at `t=10.395` (`+0.303 s`).
5. **Exploratory pilot natural overlap collision (`pilot_verify/overlap-full-01.rpt`, `seq=6`, `t=21.696, f=735`, unit `W0`)**:
   - State: idle (`task = ""`), `assignedTarget = E0`, prior targets `['E0', 'E1']`.
   - Raw batch (`2` entries): `C0(E0)` (`dist=45.4 m, vis=0.000`, stale behind wall) + `C8(E1)` (`dist=44.0 m, vis=1.000`).
   - Result: `_hadContact = true` filters out stale `C0(E0)` automatically; `C8(E1)` wins (`sel = [8, E1]`), admits `task_fire(1, E1)`, and `W0` fires five shots at `E1` starting `+0.168 s` later (`t=21.864`).

## Implications

### Recommendation

**Defer or close this item (a bounded same-batch danger-queue response selector) because meaningful opportunities are too rare or adequately handled already.**

- Implementing a same-batch fallback selector on the existing `0.1 s` danger queue would target a failure mode observed **0 times across 48 calibrated natural missions (`3,442` raw batches, `429` visibility windows, `123` multi-contact overlaps)**.
- Doing so would add non-trivial state and effect-preservation complexity (guarding `_hadContact`, pre-confirmation `reveal` coupling, single-roll `random 100 > _supLevel` semantics, and `owner_may_act` checks) for negligible or zero gameplay gain on default settings.
- The dominant real-world reason a brief visual opening receives no bCombat `task_fire` (`41.0%` of visibility windows, including `11/15` short `E0` crossings in `overlap` and `8/8` in `staggered`) is **absence of a danger cue during the window** (`no_cue_in_window`), not same-batch selection loss — a completely different mechanism that a same-batch selector cannot touch.
- Minor separate hygiene observation (not sufficient on its own to reopen P3): `danger_handle_queue` currently passes `< 50 m` `ignoreTarget` contacts to `task_set` (and increments `bcombat_stats_fire` in dev mode) before `task_set` refuses them via `bcombat_fnc_is_target_ignored`.

### Sampling limits and revisit triggers

- **Limits**: All missions ran on VR flat terrain at up to `4v4` (`team_open`, `cqb_team`) or `1v2` scripted loops (`overlap`, `staggered`, `sudden_pair` with `allowDamage false` on targets), with `bcombat_allow_lof_safety = false` (production default), no human players, Zeus, JIP, vehicles, or dense `12v12+` Altis/Stratis urban clutter. Small sample sizes (`n = 3–5` per scene/mode) leave wide ranges on stochastic firefight shot/hit counts (`team_open`, `cqb_team`), though the structural zeros (`0 / 3,442` for `2+ C8`, `2+ C0`, and `C5 + C3`; `0 / 2,231` genuinely missed opportunities) are consistent across every scene and observation mode.
- **What would justify revisiting this decision**:
  1. **Wider aggregation / persistent contact set**: if a future design intentionally widens the decision horizon beyond `0.1 s` or compares across multiple simultaneously tracked contacts, common utility selection belongs in that architecture rather than a `0.1 s` single-batch fallback.
  2. **Promoting `bcombat_allow_lof_safety` to default-on**: if experimental friendly-LOF blocking becomes default-on and friendly-packed CQB telemetry shows frequent `Cause 3` collisions where an LOF-blocked enemy starves an idle soldier's clear alternative (and leaves native AI firing through friendlies, as seen in `lof_pair_AB`).
  3. **Large-scale real-terrain urban evidence**: if a future `12v12+` Altis/Stratis urban probe demonstrates non-trivial rates of idle-soldier (`owner_may_act == true`) multi-fireable batches where an ineligible winner starves an eligible alternative that native AI fails to engage.

## Verification

- **Baseline integrity**: `git diff --stat e98f9f6af9529748967afd24addce7d7419d985a -- addons tools` -> empty (zero production or harness changes).
- **Tier 1 & Tier 2 checks**: `hemtt check && hemtt build --no-bin` -> PASS; `python3 tools/run_tests.py self-test` -> PASS.
- **Log validation**: `python3 -B docs/research/probes/records.py tmp/contact_opportunity_research/controlled/*.rpt tmp/contact_opportunity_research/calibrated/*.rpt` -> `54` processes (`52` servers + `2` HCs), `52/52` `[BCR CONFIG]` matches (`Arma 3 2.22.154089 Stable Linux x64 | x\bcombat\addons\main\fsm\danger.fsm | [3,20,0,261124] | 1.26`), zero SQF errors or warnings; `evidence.py` verified `0` vanilla fallback calls and `< 1020`-byte lines across all `52` accepted logs.

## Artifact index

Raw RPT logs and generated JSON summaries are stored outside Git in the main checkout's ignored directory `tmp/contact_opportunity_research/`:

| Path (under `tmp/contact_opportunity_research/`) | Files | Status & contents |
| --- | ---: | --- |
| `controlled/` | `4` RPTs | **Accepted**: `controlled-full-01..02.rpt` (`36` default cases × `2`), `controlled_lof-full-01..02.rpt` (`6` optional LOF controls × `2`). |
| `calibrated/` | `48` RPTs | **Accepted**: `team_open` (`5 full, 3 min, 3 quiet`), `cqb_team` (`5 full, 3 min, 3 quiet`), `overlap` (`5 full, 3 min, 3 quiet`), `staggered` (`4 full, 2 quiet`), `sudden_pair` (`4 full`), `duel_open` (`3 full`), `hc_overlap` (`2 full` with `--hc`). |
| `controlled_summary.json`, `calibrated_summary.json`, `hc_summary.json` | `3` JSONs | Machine-readable outputs from `analyze.py` covering all `52` accepted logs. |
| `pilot_natural/` | `6` RPTs | **Archived exploratory pilots** (excluded from calibrated totals): `5` passing initial pilots + `1` pre-fix `hc_overlap` rejected on unescaped JSON backslash. |
| `pilot_verify/` | `4` RPTs | **Archived verification pilots** (excluded from calibrated totals): post-fix verification of `overlap`, `staggered`, `sudden_pair`, and `hc_overlap`. |
| `rejected_pilot_01/` | `1` RPT | **Rejected**: early `controlled-full-01.rpt` (screen placement before `_eA` creation fixed). |
| `rejected_pilot_02/` | `1` RPT | **Rejected**: early `team_open-full-01.rpt` (1023-byte `diag_log` truncation fixed via split `bEnt`/`obsU` rows). |
