# Fighting from an existing cover position

[Decision roadmap](../decision_roadmap.md#p5a) · [Shared design](using_cover.md#from-arrival-to-the-next-opening) · Branch candidate awaiting playtest, 18 December 2026 · Base `4a6fe43` · Work `codex/fighting_from_cover` (`5ee3608`, docs follow-up) · Separate prototype `codex/fighting_from_cover_high_kneel` (`cdaa941`)

## Decision and scope

**Problem.** A soldier already holding cover behind a waist-high obstacle (`Land_HBarrier_3_F` lowered by 0.23 m or similar) frequently stays blind while crouched until the hold expires on `"threat lost"`, then leaves shelter into open ground—or rises under active suppression only to drop back before firing. Meanwhile, existing posture checks tested hypothetical higher stances against ground-truth `aimPos _enemy`, and a pre-existing `suppression.sqf` write unconditionally set `bcombat_stance = _st` after `setUnitPosWeak`, letting a mission's strong `setUnitPos "MIDDLE"` be mistaken for bCombat's own crouch.

**Outcome.** During an existing cover hold, evaluate one perceived situation snapshot and compare three stationary alternatives together on bCombat's existing cover-score scale:

1. **`continue`** — keep the current posture when it already has a working opening (preserving effective crouched/edge engagement without needless standing).
2. **`recover`** — remain protected in the current posture while recovering from suppression or recent incoming fire.
3. **`rise`** — raise to the lowest permitted higher ordinary stance (`Middle` or `Up`) through the existing `task_fire` + `bcombat_peek_stance` executor to observe and engage a perceived contact, ducking back on renewed pressure, loss of hold, new orders, reload, or after inspecting an empty perceived anchor.

**Out of scope (unchanged).** Choosing a new physical cover destination during a hold, chaining cover moves, general cover-release policy, hold durations, the 80 m cohesion limit, formation redesign, reachable-cover selector J, lateral animation-driven relocation, and Halt position-value scoring (`bcombat_fnc_halt_choice` / `bcombat_fnc_cover_opening` semantics unchanged). No new CBA settings were added; the behaviour is active by default wherever `bcombat_allow_initiative` is enabled.

## Evidence before implementation

- **Confirmed (prior research & code audit at `4a6fe43`)** — [cover_departures.md](../research/cover_departures.md) showed 40/94 releases in waypointless groups were followed within 10 s by >3 m displacement and a fresh incoming cover claim; 39/40 of those preceding holds had neither corroborated personal sight nor a linked shot, and 29 ended on threat loss. [cover_participation.md](../research/cover_participation.md#can-the-existing-task-use-the-high-kneel) showed ordinary rising produced 25/32 linked responses on `-0.23 m` `Land_HBarrier_3_F` vs `0/32` for high kneel inside `task_fire` (`14/32` only when retained past task completion, with `8/16` opposed actors missing the return check and replacement `Move` orders delayed to `9.26 s` / `12.42–13.81 s` while staying adjusted in `32/32`).
- **Confirmed (pre-existing code defects found during audit)** —
  1. `bcombat_fnc_task_fire_update_peek` (`addons/main/lib/task.sqf`) and the non-hold branch of `bcombat_fnc_initiative_try` (`addons/main/lib/initiative.sqf`) read `aimPos _enemy` when testing visibility from hypothetical higher postures.
  2. `bcombat_fnc_suppression_step` and `bcombat_fnc_suppression_refresh_stance` (`addons/main/lib/suppression.sqf`) wrote `bcombat_stance = _st` unconditionally after `setUnitPosWeak _st`, hijacking a mission's strong `setUnitPos "MIDDLE"` when `_st` was also `"Middle"`.
  3. `bcombat_fnc_initiative_try` checked `_cmd == "ATTACK"` instead of `bcombat_fnc_in_engine_attack` (`["ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"]`).
  4. `bcombat_fnc_task_fire_cleanup` and `bcombat_fnc_task_fire_update_peek` did not cancel a direct `doFire` order when dropping a cover-hold peek back behind a barrier whose lower muzzle was blocked, causing soldiers in early A/B run `ab1-1cc509b0087c` to empty 17–21 remaining rounds straight into the barrier while crouched.
- **Confirmed (engine facts verified in Arma 3 2.22.154089 VR)** —
  1. Under a strong mission `setUnitPos "MIDDLE"`, calling `setUnitPosWeak "Up"` leaves `unitPos _unit` equal to `"Middle"` **synchronously** in the same statement (`test_fighting_from_cover_guards` `guard1b`, 10/10 repeats).
  2. `unit forgetTarget target` is **group-scoped** in Arma 3 2.22; `disableAI "TARGET"` / `"AUTOTARGET"` does not stop group vision sharing.
  3. After `reveal [_target, 4]` or spawning a wall in `COMBAT` with `FSM` active, `targetKnowledge` `S` (last seen timestamp) kept ticking for ~10 s even with all `VIEW` rays (`eye`, `aim`, `feet`) at `0`. Natural acquisition at 34–38 m in `AWARE` with `FSM`/`HEARING`/`MOVE`/`PATH`/`COVER` off and `CHECKVISIBLE`/`ANIM`/`WEAPONAIM` on, followed by spawning cover, freezes `S` within ~0.25 s.
  4. As already documented in [command_ownership.md §4.10](../command_ownership.md#410-under-an-engine-attack-domove-does-not-move-a-soldier--confirmed-probe--handled-roadmap-a12), scripted `doMove` does not move a subordinate actively executing a native `ATTACK`.

## Proposed change

### Trigger and maintenance ordering

No separate peek controller or polling loop was added. The decision runs inside the existing `bcombat_fnc_maintenance_tick` → `bcombat_fnc_initiative_try` opportunity (`addons/main/lib/maintenance.sqf`, default `bcombat_features_clock = 3 s`).

For a `COMBAT`, AI-led unit holding cover (`bcombat_fnc_owner_holds [_unit, "move"]`) with no active task and `bcombat_allow_initiative` enabled:
1. `[_unit, true] call bcombat_fnc_task_rejoin` runs first, executing **all** hard, order, max-hold, 80 m cohesion, `"squad moving"`, `"combat over"`, `"leader moved off"` and `"order resumed"` exits immediately, while deferring only `"threat lost"` (`_deferThreatLost = true`) within the same tick.
2. `bcombat_fnc_initiative_try` runs.
3. If the unit is still holding cover and still has no task immediately afterwards, `[_unit, false] call bcombat_fnc_task_rejoin` runs in the **same tick**, releasing `"threat lost"` with zero added hold time when no rise started.

### Perceived situation and knowledge discipline

`bcombat_fnc_cover_hold_situation` (`addons/main/lib/cover.sqf`) builds one synchronous HashMap snapshot from information legitimately available to the soldier:
- Separates **engagement focus** (`focus`, `assigned = assignedTarget`, `attackTarget = getAttackTarget`), **screening threat** (`screenThreat`, preferring `holdThreat` then recent suppression threat, then passed `_enemy`, then `focus`, then `bcombat_cover_meta`), **current command** (`cmd`, `engineAttack = in_engine_attack`, `ownsStop`), and **physical motion** (`stationary = speed < 0.5`).
- Resolves `focusASL` via `bcombat_fnc_knowledge_from_raw` + `bcombat_fnc_anchor_from_knowledge`, plus `sightFix = bcombat_fnc_sight_fix`.
- Measures current hard cover at `0.60 m` (`lowScreen`), `1.00 m` (`midScreen`), `1.35 m` (`fullScreen`) and animated 3-point torso screening via the extracted mechanical helper `bcombat_fnc_torso_screen_hits` (`<= bcombat_cover_opening_range = 8 m`).
- Tests the current stance's muzzle clearance (`2.5 m`) and eye `VIEW` against **`focusASL` only** (never `aimPos _enemy` or `eyePos _enemy`).
- If the current posture is blocked, checks the lowest permitted higher ordinary stance from `bcombat_fnc_permitted_fire_stances` against **`focusASL` only**.
- Distinguishes four stages:
  1. **Credible observation opportunity** — `focusASL` exists, age `< bcombat_initiative_memory_seconds`, and a permitted higher stance clears muzzle + `VIEW` to `focusASL`.
  2. **Actual visual reacquisition** — `bcombat_fnc_reacquired_target` (`addons/main/lib/geometry.sqf`) requires `VIEW > bcombat_visibility_threshold` from the **current physical pose** AND either a fresh `bcombat_fnc_sight_fix` or the target inside a forward cone (`dot >= 0.70`, ~45° half-angle) around the watched anchor/gaze (preventing omnidirectional `checkVisibility` leaks against an opponent who moved unseen behind the soldier).
  3. **Eligible firing opportunity** — hard guards (`bcombat_allow_initiative`, `may_open_fire`, `canFire`, `!fire_locked_by_mission`, `FIREWEAPON`/`TARGET`/`AUTOTARGET` enabled, `!bcombat_lof_blocked`, not reloading, not wound-locked, distance `8 m..weapon_max_range`).
  4. **Successful response** — measured independently in benchmarks via `FiredMan` → `HitPart` projectile linkage.
- **Empty-anchor inspection lock** — if a `holdObservation` peek reaches its stance and fails to reacquire within `1.2 s` (outside an active suppressive burst), it records `["inspected", [enemy, anchorASL, time]]` on `bcombat_owner`'s `"cover"` map via `bcombat_fnc_cover_note_inspected`, clears the peek, and exits immediately (`peekEmpty = true`). The lock suppresses repeated peeks against the same enemy within `2.5 m` until a newer sight or danger timestamp arrives (`lastSeen > inspAt || lastEnd > inspAt`), and is cleared on `owner_release`, `cover_claim_move`, and locality loss.

### Common utility comparison (`bcombat_fnc_cover_hold_choice`)

Scored in `addons/main/lib/utility.sqf` using bCombat's existing hard-cover units (`bcombat_cover_hard_low = 45`, `bcombat_cover_hard_full = 55`, `bcombat_cover_fight_engage_bonus = 15`), evaluated via `bcombat_fnc_utility_best` with tie rule **`continue > recover > rise`**:

- `pressure = ramp(suppression, 15, 60)`, `recentIncoming = 1 - ramp(sinceIncoming, 0, 2.5)`.
- `curProt = 55` if `fullScreen && lowScreen`; else `45` if `lowScreen && curStance != "Up" && screenCount >= 2`; else `45 * (screenCount / 3)`.
- **`continue`** (eligible when `_hasLiveOpening && !_laneBlocked`): `curProt + (canEngageNow ? 15 * contFresh : 0)`, where `contFresh = 1` on fresh fix/age `<= 4 s`, ramping down to `0.60` at `24 s`. On win, starts `task_fire` only if silent `>= 2.5 s`, last try `>= 2.5 s`, and currently reacquired (avoiding churn on an already firing soldier).
- **`recover`** (always eligible): `curProt + 30 * pressure + 18 * recentIncoming`. Never increments initiative failure backoff. Allows a standard suppressive burst fallback only when `suppression <= 25`, `sinceIncoming >= 2.5 s`, `!alreadyInspected`, past the initiative lull, and with an open burst line from the current posture.
- **`rise`** (eligible when `canEngageNow && stationary && !curOpen && riseStance != "" && !riseLaneBlocked && !alreadyInspected && suppression <= min(30 + 30*bold, 60) && sinceTask >= 1.5 && sinceFire >= 2.0 && time - lastTry >= 2.5 * (1 + min(fails, 2))`):
  - `riseProt`: for `Middle`, `45` if `midScreen || fullScreen` else `25` if `lowScreen` else `0`; for `Up`, `45` if `fullScreen` else `30` if `lowScreen || midScreen` else `0`.
  - `surrendered = max(0, curProt - riseProt)`.
  - `gain = 28 * freshFactor * precFactor + 6 * bold + (engineAttack || assigned == focus ? 6 : 0)`, where `freshFactor` ramps `1.0 → 0.70` over `4..24 s` and `precFactor` ramps `1.0 → 0.65` over `2..14 m` error.
  - `transCost = 4` (1 stance step) or `7` (2 steps).
  - `expCost = surrendered * (0.8 * pressure + 0.6 * recentIncoming)`.
  - `score = riseProt + gain - transCost - expCost`.

| Situation | Expected result | Reason |
| --- | --- | --- |
| Crouched behind 0.71 m barrier or wall edge, clear opening, low suppression | `continue` (no peek) | `curOpen` excludes `rise`; `continue` adds up to `+15` over `recover` and preserves posture without task churn while firing. |
| Crouched behind `-0.23 m` H-barrier, fresh fix, `sup = 0`, `sinceIncoming > 5 s`, `bold = 0.5` | `rise` (`Up`) | `recover = 45`; `rise = 30 + 31 - 4 - 0 = 57 > 45` (even stronger at `+6` under `ATTACK`). |
| Same spot, renewed heavy fire (`sup = 55`, `sinceIncoming = 0.5 s`) | `recover` | `sup` exceeds threshold for default `bold`, and `recover = 45 + 26.7 + 14.4 = 86.1` dominates any rise. |
| Same spot, enemy moved unseen behind distant wall, anchor frozen at old spot | `rise` once → 0 shots → `peekEmpty` → `recover` | Never cheats via `aimPos`; rises to inspect perceived anchor, records `"inspected"`, refuses second rise. |
| Crouched behind 2.6 m stone wall (`Land_Stone_8m_F`) | `recover` (no peek) | `riseStance = ""` excludes `rise`. |
| Strong mission `setUnitPos "MIDDLE"` (pre-hold or mid-hold) | `recover` (no peek) | `suppression.sqf` preserves non-`AUTO` mission `unitPos`; synchronous post-`setUnitPosWeak` check records `bcombat_mission_unitpos`. |
| Replacement `Move`, `Stop`, hold-fire or hold release during active peek | Immediate task yield + `peek_clear` | `task_fire` loop checks `!owner_holds \|\| currentCommand == "MOVE"`; `CommandChanged` releases the hold claim. |

### Ownership, execution and cleanup

See updated entries in [command_ownership.md](../command_ownership.md).
- **Executor:** Existing `bcombat_fnc_task_fire` (at `bcombat_task_prio_initiative`) and `bcombat_fnc_task_fire_update_peek`. When `startedInHold && cover_owns_stop && !in_engine_attack && currentCommand != "MOVE"`, skips stacking a redundant `forceSpeed 0` fire pause, instead setting `engageUntil = time + 3.0` and `holdFireHardEnd = time + 6.0` (kept alive up to `holdFireHardEnd` only while actively firing with `sinceFire < 1.5`).
- **Peek-drop fire cancellation (`5ee3608`):** When a `startedInHold` task drops a direct-fire peek (`task_fire_update_peek` on abort/sight-loss with blocked base, or `task_fire_cleanup` when the lower `peekBaseStance` muzzle is blocked) and the unit is not in `ATTACK*`, calls `bcombat_fnc_lof_cancel_fire_order` so leftover `doFire` does not empty the remaining magazine into the barrier. `task_fire_engage` also skips `suppressFor` during `startedInHold` if the current stance's muzzle is blocked toward `_watchASL`.
- **State and locality:** `"inspected"` lives inside `bcombat_owner`'s `"cover"` map (deleted in `owner_release`, `cover_claim_move`, and `owner_clear` on locality loss). `bcombat_mission_unitpos` (observed strong `setUnitPos` pin; owns no command) and `bcombat_hold_decision` (debug-only snapshot) are cleared on locality loss in `bcombat_fnc_on_unit_local` (`addons/main/lib/unit.sqf`). `bcombat_mission_unitpos` also auto-clears whenever `unitPos` returns to `AUTO` or changes.
- **Debug logging:** `bcombat_fnc_cover_hold_choice` emits `hold posture unit=... stance=... sup=... choice=... (...)` at debug level `7` or `30` (plain-word prefix, no roadmap codes).

### Rejected / deferred alternatives

1. **Separate periodic peek controller** — rejected to avoid competing authorities and duplicated ownership.
2. **High kneel (`AdjustF` / `AdjustB`)** — prototyped and evaluated separately on `codex/fighting_from_cover_high_kneel` (`e0b6ec8` and `cdaa941`). **Not included** in `codex/fighting_from_cover` (see results below).
3. **Relaxing `_sinceFire >= 2.0` when `!_curMuzzleClear`** — tested in `ab1-d394c025f63a` and **reverted** before `5ee3608`. Because `Land_BagFence_Long_F` (~0.88 m) sits just above `Middle`'s 0.82 m muzzle probe (which includes a 0.10 m margin), relaxing `_sinceFire` caused soldiers already firing cleanly over the bag fence to cycle into standing (`peekChanges` `2.00 → 6.00`, `standFrac` `0.25 → 0.42`, `screen2Hits` `22.75 → 15.62`). Restoring `_sinceFire >= 2.0` returned `Land_BagFence_Long_F` to neutral while keeping the `5ee3608` peek-drop fire-cancel fix.
4. **Lateral animated relocation / timed steps** — excluded by scope and prior evidence in [cover_participation.md](../research/cover_participation.md#the-animated-step-after-an-actual-approach).

## Implementation and verification

| Step | Commit / branch | Files | Purpose |
| --- | --- | --- | --- |
| 1. Tests & benchmark | `2e5e208` | `test_fighting_from_cover.sqf`, `test_fighting_from_cover_guards.sqf`, `bench_fighting_from_cover.sqf`, `test_hc_locality.sqf`, `initServer.sqf`, `run_tests.py` | Regression cases, HC locality round-trip, and A/B benchmark fixture with 0.5 s trace logging. |
| 2. Mechanical prep | `1035879` | `addons/main/lib/cover.sqf`, `addons/main/lib/task.sqf` | Extract `bcombat_fnc_torso_screen_hits`; add optional `_deferThreatLost` param (default `false`) to `bcombat_fnc_task_rejoin`. |
| 3. Fixture refinements | `692274a` | `bench_fighting_from_cover.sqf`, `test_fighting_from_cover*.sqf` | Pin setup `PATH`, isolate `unseen_mover` anchor leader, add natural-acquisition frozen-knowledge helper `_makeFrozenHold`, measure unscheduled probe cost inside `isNil`. |
| 4. Core behaviour | `b0e3fea` | 9 files in `addons/main/lib/` (`cover`, `geometry`, `initiative`, `maintenance`, `owner`, `suppression`, `task`, `unit`, `utility`) | Shared situation/utility comparison, strict perceived-knowledge checks, `inspected` lock, mission `setUnitPos` protection, native `ATTACK*` support, same-tick deferred `"threat lost"`. |
| 5. Benchmark cleanup | `d0a99c6` | `bench_fighting_from_cover.sqf` | Disable `FIREWEAPON` during deferred-barrier setup to eliminate pre-barrier bursts, port frozen-knowledge setup to `unseen_mover`, add `screen2Shots`/`screen2Hits` (≥2 torso points screened). |
| 6. Peek-drop fire cancel | `5ee3608` | `addons/main/lib/task.sqf` | Cancel blocked `doFire` via `lof_cancel_fire_order` on cover-hold peek drop (outside `ATTACK*`) and skip `suppressFor` when current muzzle is blocked. |
| 7. High-kneel prototype *(separate branch)* | `e0b6ec8`, `cdaa941` (`codex/fighting_from_cover_high_kneel`) | `movement`, `suppression`, `grenade_evade`, `owner`, `unit`, `task` | Owned `AdjustF`/`AdjustB` prototype with `bcombat_fnc_peek_adjust_clear` tested at `[1.00, 1.26]` and `[1.10, 1.26]`. |

### Regression coverage

- **`test_fighting_from_cover.sqf`:** `case1`/`1b` (productive crouched opening → `continue`, no churn), `case2` (heavy pressure → `recover` → `rise` → visual reacquisition → renewed fire clears peek → deferred `"threat lost"` vs immediate max-hold release), `case3` (2.6 m stone wall → never rises), `case4a` (unseen move behind occlusion → rises once to inspect perceived spot, 0 shots, marks `inspected`, refuses second rise), `case4b` (unseen move to open rear outside gaze cone), `case4c` (destroyed target yields no rise; changed bearing clears `inspected`), `case5` (native `ATTACK*` family, target-role separation, unscheduled CPU cost `0.500–0.700 ms/call`).
- **`test_fighting_from_cover_guards.sqf`:** `guard1a`–`1d` (pre-hold and mid-hold strong `setUnitPos "MIDDLE"`, `"DOWN"`, restore to `"AUTO"`), `guard2` (feature locks, hold-fire modes, LOF block, dry weapon, disabled initiative), `guard3a`–`3c` (replacement `Move` yield + ≥3 m progress + no `adj` gait, hold release yield, replacement `doStop`), `guard4` (locality loss & `bcombat_enable = false` cleanup).
- **`test_hc_locality.sqf`:** Live Server → HC1 → Server round-trip verifying cover-hold peek and `"inspected"` cleanup across `setGroupOwner`.

### Automated test runs (all preserved, zero assertions weakened)

| Run ID | Ref | Command / scope | Result | Script errors | Notes |
| --- | --- | --- | --- | ---: | --- |
| — | `5ee3608` | `hemtt check`, `hemtt build --no-bin` | PASS | 0 | Deterministic main PBO SHA-256 `1a217003b7cc7084aaa0f64168333e6a826882b015426289b43f45d4c6b77beb`. |
| — | `5ee3608` | `python3 tools/run_tests.py self-test` | PASS | 0 | 140 files + manifest byte-for-byte equal. |
| — | `5ee3608` | `python3 tools/test_analyze_benchmarks.py` | PASS (55/55) | 0 | Offline analyzer suite. |
| `0b8b340e` | `b0e3fea` (pre-commit) | `--no-build -k test_fighting_from_cover --repeat 10 --timeout 500` | PASS (10/10 each) | 0 | 10 parallel containers; probe cost `0.600–0.700 ms/call`. |
| `719e1edf` | `b0e3fea` (pre-commit) | 13 targeted tests (`--hc`) | 10/13 PASS | 0 | Included one intermittent `test_attack_cover` K2 failure under load (passed in rerun `4b5b6dfb`); other 2 were pre-fix `test_fighting_from_cover*`. |
| `87dc82f1` | `5ee3608` (pre-revert) | 9 targeted peek/LOF/initiative tests | 8/9 PASS | 0 | `test_peek_arrival` `step3` failed once (`watch=false, fire=true`); passed 1/1 in `87e70620` and 5/5 in `958714f4`. |
| `87e70620` | `5ee3608` | Full Tier 3 `--hc -j auto --no-build` (18 shards, 80 tests, 179.7 s) | **78/80 PASS** | 0 | **`test_hc_locality` PASS**, both new tests PASS. Two failures: `test_attack_cover` K1 (`moveTo` timeout at 3.8 m, known live behaviour per [§4.10](../command_ownership.md#410-under-an-engine-attack-domove-does-not-move-a-soldier--confirmed-probe--handled-roadmap-a12)) and `test_cover_launch_waypoints` (`hop` fell back to `walk` on S12; matching `test_hc_cover_launch` passed on S1). |
| `958714f4` | `5ee3608` | `--no-build -k test_attack_cover,test_cover_launch_waypoints,test_peek_arrival --repeat 5 --timeout 400` | **PASS (5/5 each)** | 0 | Confirms the three single-run failures above were intermittent. |

## Results and handoff

### Build & environment digests

- **Engine / CBA:** Linux dedicated Arma 3 `2.22.154089`, CBA `3.20.0.261124`.
- **Baseline `4a6fe4336d0e0695b73343c70dcf0ae17a2f56c3`:** mod SHA-256 `2a152c4073a6…`, main PBO SHA-256 `cf8ce7ddbc1322fe34dda80ac00b94ff90bb226ae8ac2bb65a68989c5f4b58e4`.
- **Candidate `5ee3608a0fecbf03e1357d815a0e8c60aa6af6d2`:** mod SHA-256 `8664f6b76ef6…`, main PBO SHA-256 `1a217003b7cc7084aaa0f64168333e6a826882b015426289b43f45d4c6b77beb` (verified byte-identical between `ab1-34a2e1c2547b` `--no-build` head and clean git-ref builds of `5ee3608` in `ab1-0795d26883ff` and `ab1-a8b4b12d07b4`).
- **Focused benchmark mission SHA-256:** `5bd2f7f4e5154da96c78fac6c36270b5a39324616a17510da2d6a029e095e11e` (identical in `ab1-34a2e1c2547b` and A/A `ab1-b764e76a8b40`).
- **Early diagnostic runs (retained, superseded by fixture/fix commits):** `ab1-1cc509b0087c` (on `b0e3fea`, exposed post-peek wall-dump and pre-barrier setup bursts); `ab1-d394c025f63a` (with reverted `|| !_curMuzzleClear` on `sinceFire`, exposed `Land_BagFence_Long_F` `peekChanges` `2 → 6`).

### Focused A/B (`ab1-34a2e1c2547b`) vs baseline A/A (`ab1-b764e76a8b40`)

Commands (clean checkout `5ee3608`, 4 repeats per build, 16 containers, 0 fixture failures, 0 script errors, 62/62 metrics with comparable coverage, no exclusions):
- A/B: `python3 tools/run_tests.py ab --base 4a6fe43 --head . --no-build -k fighting_from_cover --repeat 4 --timeout 900`
- A/A: `python3 tools/run_tests.py ab --base 4a6fe43 --head 4a6fe43 -k fighting_from_cover --repeat 4 --timeout 900`
- Analyzer: `python3 tools/analyze_benchmarks.py .hemttout/test/ab/ab1-34a2e1c2547b --noise .hemttout/test/ab/ab1-b764e76a8b40 --top 15 --report .hemttout/test/ab/ab1-34a2e1c2547b-review.md`

#### `approach_and_recover` (16/16 measured trials per side unless noted; real approach under fire + renewed fire at 16 s + replacement `Move` at 30 s)

| Metric | Base | Head (`5ee3608`) | Δ (repeat −/=/+, range) | Baseline A/A Δ |
| --- | ---: | ---: | --- | ---: |
| `exposed` | 0.727 | 0.500 | **−0.227** (4−/0=/0+, [−0.233, −0.225]) | −0.007 |
| `screen` (3-pt torso) | 0.199 | 0.366 | **+0.168** (0−/0=/4+, [+0.147, +0.181]) | +0.004 |
| `shoulders` | 0.195 | 0.361 | **+0.166** (0−/0=/4+, [+0.144, +0.180]) | +0.003 |
| `stationaryOpen` | 0.719 | 0.604 | **−0.116** (4−/0=/0+, [−0.139, −0.098]) | −0.015 |
| `holdFrac` | 0.715 | 0.998 | **+0.284** (0−/0=/4+, [+0.282, +0.287]) | +0.000 |
| `standFrac` | 0.172 | 0.250 | +0.078 (0−/0=/4+, [+0.059, +0.102]) | −0.010 |
| `proneFrac` | 0.214 | 0.000 | −0.214 (4−/0=/0+, [−0.224, −0.202]) | −0.011 |
| `stanceChanges` | 4.00 | 4.00 | 0.00 (1−/2=/1+, [−0.25, +0.25]) | −0.06 |
| `screen2Shots` (≥2 torso pts) | 22.25 | 33.31 | **+11.06** (0−/0=/4+, [+3.75, +16.75]) | +1.56 |
| `screen2Hits` | 12.00 | 13.94 | +1.94 (1−/1=/2+, [−0.50, +5.25]) | +1.94 |
| `firstRise` (s) | 6.41 (15/16) | 4.81 (16/16) | **−1.60** (4−/0=/0+, [−2.47, −1.36]) | +0.20 |
| `firstShot` (s) | 11.54 (16/16) | 5.30 (14/16) | **−6.23** (4−/0=/0+, [−7.42, −5.55]) | −0.09 |
| `orderProgress` (m) | 6.81 | 9.47 | **+2.66** (1−/0=/3+, [−1.59, +6.66]) | −0.27 |
| `adjustedEnd` | 0.00 | 0.00 | 0.00 | 0.00 |
| `blindActionable` *(trade-off)* | 0.171 | 0.352 | +0.180 (0−/0=/4+, [+0.156, +0.196]) | +0.004 |
| `screenShots` *(3-pt, trade-off)* | 0.06 | 7.38 | +7.31 (0−/0=/4+, [+4.75, +9.75]) | +0.13 |
| `otherHits` *(trade-off)* | 20.56 | 17.25 | −3.31 (4−/0=/0+, [−5.00, −2.25]) | +0.13 |

Per-barrier split (`8/8` each side):
- **`Land_HBarrier_3_F` (−0.23 m):** `screen` `0.40 → 0.73` (A/A `+0.01`), `exposed` `0.45 → 0.00` (A/A `−0.01`), `screen2Hits` `0.00 → 5.38` (A/A `0.00`), `firstShot` `20.03 → 8.19 s (6/8)` (A/A `−0.16`), `orderProgress` `5.77 → 10.87 m` (A/A `−0.32`), `screenShots` `0.00 → 14.50` (`0` hits; residual native shots firing while crouched after `doTarget objNull`).
- **`Land_BagFence_Long_F`:** `standFrac` `0.20 → 0.22`, `peekChanges` `1.75 → 2.00`, `screen2Hits` `24.00 → 22.50` (A/A `+3.88`), `otherHits` `29.50 → 29.12` (A/A `+3.38`), `orderProgress` `7.86 → 8.06 m` — **neutral**.

#### `hold_geometry` (4/4 measured trials per role per side; 28/28 total)

| Role | `screen` (B → H) | `exposed` (B → H) | `standFrac` | `peekChanges` | `screen2Hits` | `otherHits` | `firstShot` (s) | Notes (A/A noise in parens) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| `rise_sustained` | 0.28 → 0.31 | 0.64 → 0.59 | 0.08 → 0.14 | 2.00 → 3.50 | 0.00 → 1.25 | 22.00 → 17.75 | 18.98 → 19.91 | High A/A (`scr +0.26`, `exp −0.33`, `oh −10.25`). In `ab1-0795d26883ff` base `5ee3608` also hit `sc2h 3.33`, `fs 11.44 s`. |
| `low_productive` | 0.00 → 0.00 | 1.00 → 1.00 | 0.00 → 0.01 | 0.00 → 0.00 | 0.00 → 0.00 | 45.25 → 46.50 | 0.08 → 0.04 | Preserves crouched engagement (0 peeks). |
| `edge_productive` | 0.77 → 0.99 | 0.23 → 0.00 | 0.02 → 0.00 | 0.00 → 0.00 | 33.75 → 17.25 | 9.00 → 0.00 | 0.65 → 1.66 (3/4) | Zero needless rises; 1/4 quiet trial shifted left after hold release (A/A `sc2h +6.00`, `sc3s +16.75`; head led in `ab1-0795d26883ff` at `36.0`). |
| `tall_blocked` | 0.49 → 0.40 | 0.51 → 0.60 | 0.00 → 0.00 | 0.00 → 0.00 | 0.00 → 0.00 | 16.75 → 26.00 | 23.91 → 19.96 | Zero rises, `0.00` shots into the wall. |
| `rise_short_window` | 0.39 → 0.31 | 0.21 → 0.39 | 0.23 → 0.15 | 5.00 → 4.00 | 8.00 → 1.25 | 12.00 → 16.25 | 2.66 → 19.64 | Trade-off: head waits for initial `sup = 32` to drop (`recover`) before rising, missing the early window before the 14 s shutter, whereas base popped up immediately at `sup = 32`. |
| `unseen_mover` | 0.00 → 0.00 | 0.00 → 0.00 | 0.02 → 0.09 | 0.00 → 4.00 | 0.00 → 0.00 | 0.00 → 0.00 | na → na | **0.00 shots** on all 4/4 repeats. Rises once to inspect frozen `(0, 38)`, drops back, does not repeat during hold (`hd = 1`); one ordinary non-hold peek after hold expires (`hd = 0`). |
| `attack_and_order` | 0.24 → 0.17 | 0.55 → 0.69 | 0.21 → 0.19 | 2.00 → 3.00 | 6.00 → 2.50 | 17.25 → 17.25 | 2.27 → 2.85 | `orderProgress` `−0.13 → +1.19 m` (A/A `+1.13`); both sides stay largely in place because Arma ignores `doMove` during native `ATTACK` ([§4.10](../command_ownership.md#410-under-an-engine-attack-domove-does-not-move-a-soldier--confirmed-probe--handled-roadmap-a12)). |

*Contrary results preserved:*
- In `approach_and_recover`, `blindActionable` rose (`0.171 → 0.352`), `otherHits` fell (`20.56 → 17.25`), and `firstShot` availability moved `16/16 → 14/16` (`−12.5 pp`). This reflects soldiers staying screened behind `Land_HBarrier_3_F` (`exposed 0.45 → 0.00`) between peeks instead of abandoning cover into the open; in `2/8` H-barrier trials, the soldier rose, observed, and ducked back without getting a first shot off within the 3.0 s `engageUntil` window.
- Residual `screenShots` on `Land_HBarrier_3_F` dropped from `17.00` (pre-`5ee3608`) to `14.50` (`0` hits) in `ab1-34a2e1c2547b` (`6.88` in `ab1-d394c025f63a`). Calling `doTarget objNull` stops `assignedTarget` immediately, but Arma's native engine can still squeeze off residual crouched shots mid-volley after `peek_clear`.
- In `rise_short_window`, waiting for suppression to decay from `32` to `~26` delayed the first shot (`2.66 → 19.64 s`) when a shutter closed at `14 s`.

### Separate high-kneel evaluation (`codex/fighting_from_cover_high_kneel`)

Two 3-repeat A/B runs vs `5ee3608` (0 fixture failures, 0 script errors, `62/62` metrics, `adjustedEnd = 0.00` across every trial on both builds):
- **`ab1-0795d26883ff`** (`5ee3608` → `e0b6ec8`, `HighKneel` `[1.00, 1.26]`, PBO `2f817b645a26…`): `HighKneel` triggered on `Land_BagFence_Long_F` (`standFrac` `0.21 → 0.02`, `orderProgress` `8.23 → 10.61 m`), lowering `shots` `56.33 → 48.17` and `otherHits` `32.50 → 24.83` (`screen2Hits` `25.50 → 24.83`, `screen` `0.00 → 0.00`). Did not trigger on `-0.23 m` `Land_HBarrier_3_F` (`0` occurrences in `hold_geometry` traces) because `1.00 m` was below the barrier top.
- **`ab1-740b50496698`** (`5ee3608` → `cdaa941`, `HighKneel` `[1.10, 1.26]`, PBO `f6a153ed2c44…`): `HighKneel` again triggered on `Land_BagFence_Long_F` (`standFrac` `0.19 → 0.02`, `orderProgress` `6.84 → 8.31 m`), lowering `shots` `56.33 → 47.50` and `otherHits` `31.00 → 22.00` (`screen2Hits` `24.83 → 22.00`, `screen` `0.00 → 0.00`). Still did not clear `-0.23 m` `Land_HBarrier_3_F` (`0` `HighKneel` trace entries; `approach_and_recover` `firstShot` availability fell `11/12 → 9/12`, `otherHits` `17.50 → 12.75`, 3/3 repeats down).

**Decision:** Keep `codex/fighting_from_cover_high_kneel` (`cdaa941`) preserved as a separately reviewable branch, and **retain ordinary postures** on `codex/fighting_from_cover`. While `bcombat_fnc_peek_adjust_clear` cleanly solved the adjusted-gait leak (`adjustedEnd = 0.00` and no `orderProgress` penalty), the `-0.23 m` vs `-0.17 m` H-barrier firing band is only 6 cm wide—narrower than bCombat's `0.10 m` muzzle safety margin—and where high kneel did activate it reduced linked hits with zero gain in torso screening, consistent with [prior research](../research/cover_participation.md#can-the-existing-task-use-the-high-kneel) (`0/32` in-task responses vs `25/32` ordinary).

### Broader gameplay A/B (`ab1-a8b4b12d07b4`)

Command: `python3 tools/run_tests.py ab --base 4a6fe43 --head 5ee3608 -k halt_cover,cover_hold,lull,attack,advance,peek_return --repeat 2 --timeout 1200` (24 containers, 318 s, 0 fixture failures, 0 script errors, `521/521` metrics; note manifest `checkout.dirty = true` only from unstaged edits to `docs/command_ownership.md`, `changelog.txt` and `readme.md` — both mounted PBOs are exact cached Git builds `4a6fe43` and `5ee3608`; no broader A/A run was executed).

- **`bench_cover_hold`:** No regressions. `endStop = 0.00`, `releasedUnderFire = 0.00`, `squad_leader_moves` `releaseReason = threat_lost×8` on both builds, `tRelease` `13.38 → 13.38 s`, `squad_gap_during_travel` `tRelease` `7.21 → 6.39 s`.
- **`bench_peek_return`:** Unchanged across all 9 lanes (`returning` and `waiting`): `resumed = 1.00 (10/10)`, `endStop = 0.00`, `endClaim = 0.00`.
- **`bench_halt_cover`:** `halt_hold_60s` `exposedHold = 0.00 → 0.00`; `halt_then_move` `tFollow` `6.33 → 3.73 s` (`−2.60 s`, 2/2 repeats); `halt_player_off` `0.00` holds; `halt_player_on` `claimsEnd = 0.00`, `tFollow` availability `6/8 → 8/8`; `halt_openings` `joint` `0.273 → 0.225` (`−0.048`), `earlyJoint` `0.410 → 0.315` (`−0.096`), `progress` `16.81 → 17.26` (`+0.45`). Per-trial inspection showed `trial 0` (`edge`, `haltRequests = 0`, never held cover) matched in repeat 1 (`0.996` vs `0.993`, `30` vs `32` hits) and dipped in repeat 2 (`0.583`, `ej = 0.446`) within the published P4a A/A range (`−3.9 to +26.1` pp in [halt_position_value.md](halt_position_value.md#focused-comparison)).
- **`bench_lull`:** `teams_200m_yellow` `wIniFire` `0.12 → 0.88`, `wIniNone` `0.31 → 0.00`, `eIniFire` `0.00 → 0.25`, `eIniNone` `0.44 → 0.06`, `wExposed` `0.59 → 0.48`, `wFirstShot` `7.50 → 6.83 s` (`wIdle` `0.50 → 0.66`, `eIdle` `0.60 → 0.51`); `teams_150m_red` `wExposed` `0.68 → 0.57`, `wIniFire` `0.06 → 0.19`, `wIniNone` `0.19 → 0.06`.
- **`bench_advance`:** `advance_normal` `wShots` `11.85 → 18.23`, `eShots` `10.20 → 6.17`, `wAdvance` `56.23 → 50.12`; `advance_full` `wLeadAdv` `57.40 → 92.53`, `wScreened` `0.61 → 0.76`, `wExposed` `0.21 → 0.12`; `advance_normal_damage` `wAdvance` `43.15 → 68.17`, `wAlive` `5.50 → 4.00` (2 repeats, no A/A).
- **`bench_attack`:** `attack_red` `wAdvance` `25.77 → 47.60`, `wCovArr` `0.46 → 0.67`, `wShots` `17.95 → 21.75`; `attack_red_damage` `wAlive` `5.00 → 5.00`, `eAlive` `4.00 → 4.00`, `wExposed` `0.25 → 0.22`; `attack_red_heavy` `wAdvance` `14.83 → 26.55`, `wExposed` `0.42 → 0.35`, `wAlive` `4.00 → 4.75`, `eAlive` `3.75 → 3.25`.

### Interactive trace viewer & PBO artifacts (local ignored paths)

- **Playable PBO:** `.hemttout/release_candidate/bcombat_main.pbo` (copy of `.hemttout/build/addons/bcombat_main.pbo`, SHA-256 `1a217003b7cc7084aaa0f64168333e6a826882b015426289b43f45d4c6b77beb`).
- **Interactive HTML comparison viewer:** `.hemttout/test/fighting_from_cover_viewer/timeline.html` (4 shards, 4,641 trace samples from `ab1-34a2e1c2547b`, scenario selector for all 7 `hold_geometry` lanes, shard selector, time slider, play/pause, 2D near/overview plans separating perceived anchor `○` from observer ground truth `◆`, and posture/peek/suppression/hold/ATTACK/screen/joint/blind/winner/shot strips).

### Human playtest guide

**Setup:** Load `bcombat_main.pbo` with CBA on Arma 3 ≥ 2.22 (SP, hosted MP, or dedicated + HC). Under **bCombat Advanced → Diagnostics**, enable **Debug Logging** with levels `4,6,7,30,70` (or `7,30` for hold-posture decisions only: filter RPT for `hold posture` and `peek enter`/`peek clear`).

1. **Waist-high wall under fire (`Land_HBarrier_3_F` lowered or low stone wall, 60–100 m):** Suppress a rifleman crouched behind cover, then pause firing. *Expect:* stays crouched (`recover`) under fire, rises cleanly to `STAND` (`rise`) once suppression drops, fires a sustained burst (up to ~6 s), then ducks back down without dumping the rest of its magazine into the wall.
2. **Low concrete barrier / wall edge:** Place a crouched AI behind `Land_CncBarrier_F` or the corner of `Land_CncWall4_F` with a clear shot. *Expect:* stays crouched (`continue`), keeps firing, does not stand up needlessly.
3. **Unseen enemy relocation (Zeus):** Let an AI spot an enemy, force it behind a waist-high wall, then teleport/move the enemy unseen behind a building 40 m to the side while the AI is crouched. *Expect:* AI rises **once** to inspect the old spot, fires nothing, drops back, and stays down rather than bobbing repeatedly or snapping toward the new hidden position.
4. **High wall (`Land_Stone_8m_F`):** *Expect:* stays crouched behind the wall (`recover`), never rises or fires into the wall.
5. **Mission locks & replacement orders:** In Zeus, set `this setUnitPos "MIDDLE"` before and during a hold, issue a `Move` order mid-peek, toggle hold-fire (`BLUE`), and transfer the squad across HC/Zeus locality. *Expect:* pinned soldier never stands; replacement `Move` cancels the peek and moves promptly in a normal gait; `BLUE` drops the peek immediately; no stranded `STOP` or permanent stance lock.

**Failure signs:** Repeated up-down bobbing against an empty or occluded spot; emptying a magazine into a barrier immediately after ducking back; standing up while heavily suppressed or while pinned with `setUnitPos "MIDDLE"`; refusing a replacement `Move` or staying stuck in `STOP` after the fight ends.

### Remaining uncertainties & risks

- **No human playtest yet** — all evidence above is automated dedicated-server/HC VR with damage disabled on the focused fixture.
- **Residual native crouched shots after peek drop** — `5ee3608` cancels `assignedTarget` via `doTarget objNull`, reducing `Land_HBarrier_3_F` crouched shots from `17.00` to `14.50` (`0` hits) in `ab1-34a2e1c2547b`, because Arma's native firing can still discharge rounds already queued during the crouch transition. If noticeable in play, investigate `suppressFor 0` / brief `FIREWEAPON` inhibit during the drop transition (or raising `engageUntil` slightly).
- **2/8 H-barrier `firstShot` misses** — in `ab1-34a2e1c2547b`, 2 of 8 soldiers on `Land_HBarrier_3_F` stood and observed without firing inside `engageUntil = 3.0 s` before dropping back.
- **Broader A/B repeat count** — `ab1-a8b4b12d07b4` ran 2 repeats without a matching broader A/A; the `advance_normal_damage` `wAlive 5.50 → 4.00` and `halt_openings` `r=2` dip should be watched if the coordinator runs a wider integration A/B.
- **Natural player-led and Zeus transitions** — `test_hc_locality` covers `setGroupOwner`, and `test_fighting_from_cover_guards` covers scripted `setUnitPos`/`doMove`/`doStop`, but interactive human player orders and live multi-unit town terrain remain for human playtest.

**Next action** — Branch `codex/fighting_from_cover` (code tested at `5ee3608`, PBO `1a217003b7cc7084aaa0f64168333e6a826882b015426289b43f45d4c6b77beb`) is ready for coordinator review and human playtest. Recommend evaluating the ordinary-posture candidate (`codex/fighting_from_cover`) over the separate high-kneel prototype (`codex/fighting_from_cover_high_kneel` at `cdaa941`).
