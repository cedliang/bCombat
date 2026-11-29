# bCombat Modernization & Refactor Roadmap

> **Baseline**: Branch `test_setup` (mod code at `8465095`, headless test harness at `c3a40b1`). Every refactor is calibrated against commit `8465095` — cohesive, reviewable PRs with clear responsibilities and full compatibility across **SP, Hosted Server, Dedicated Server, Clients, Headless Clients (HC), Zeus/Curator, and JIP**.

---

## 1. Locked-In Design Decisions

1. **Remove `bDetect`, Formalize Native Path (R1)**: Delete `bdetect.sqf`, `bdetect_fnc_benchmark`, and `bcombat_ballistics_native_handler`, formalizing Arma 3's native `danger.fsm` Cause-9 (`DCBulletClose`) path as the sole close-bullet detection mechanism.
2. **Module Layout — Option B (R9/R10)**: Use `XEH_preInit.sqf` + `XEH_postInit.sqf` compiling cohesive multi-function `addons/main/lib/*.sqf` domain modules (plain readable `bcombat_fnc_*` SQF, incremental PRs, no ACE3 macro boilerplate).
3. **Config Modernization — Two-Step (R4 → R16)**: First consolidate duplicated defaults into single-source `config.sqf`, fix HC role detection, and add lightweight `publicVariable` MP sync (P0); then migrate gameplay settings to **CBA Settings** (`isGlobal = 1`) in Phase 3.
4. **Damage Handlers vs Fleeing (R15)**: Remove `bcombat_fnc_eh_handledamage`, `bcombat_fnc_eh_killed`, and the 3 damage-multiplier / friendly-fire cap config flags (outside an AI mod's remit and incompatible with Antistasi Ultimate / revive mods). Keep `bcombat_allow_fleeing` / `bcombat_fnc_unit_handle_fleeing` and fix its bugs cleanly.
5. **Maintenance Tick Range Parity (R9)**: Keep `bcombat.sqf`'s 3s tactical maintenance tick **ungated** by `bcombat_fnc_is_in_detail_range` in the initial refactor (optimize `nearestObjects ["house"]` → `nearestTerrainObjects` and avoid spawning no-op `cqb` threads out of detail range).
6. **Dead First-Contact Ambush Bonus (R11)**: Drop the unreachable lines 62–65 in `bcombat_fnc_bullet_incoming` to preserve current gameplay balance (can be intentionally designed and reintroduced later if desired).
7. **Compatibility & Naming Policy**:
   - Keep existing `bcombat_*` configuration variable names stable across R4 → R16 so existing configs and mission scripts continue to work.
   - When normalizing legacy function names to `bcombat_fnc_*` (`bcombat_surrender`, `bcombat_is_on_foot`, `bcombat_is_targetable`, `bcombat_weapon_max_range`), keep thin one-line compatibility aliases (e.g. `bcombat_surrender = bcombat_fnc_surrender;`) unless explicitly retired later.

---

## 2. Verification & Definition of Done

Before implementing any item, load the repo skill [`.agents/skills/bcombat-testing/SKILL.md`](../.agents/skills/bcombat-testing/SKILL.md) and follow its workflow.

Every PR/commit implementing a roadmap item must satisfy:
1. **Static checks & build**: `hemtt check` and `hemtt build --no-bin` exit `0` with no new warnings in touched files.
2. **Offline harness self-test**: `python3 tools/run_tests.py self-test` exits `0`.
3. **Live headless Dedicated + HC suite**: `python3 tools/run_tests.py --hc` exits `0` (`Verdict: PASS`, `Script Errors: 0`, `test_hc_locality` passed).
4. **Regression tests**: Add or update focused VR contract tests in `tools/test_harness/bcombat_test.VR/tests/` covering the new invariants (see per-item **Tests** notes below).

---

## 3. Current State of the Branch

Recent commits (`8e828d7`, `e0bdc10`, `4f6ce64`, `8465095`, `c3a40b1`) established a strong modern foundation:
- **Build, Packaging & Testing**: Formalized HEMTT project (`.hemtt/project.toml`), `$PBOPREFIX$`, `requiredVersion = 2.14` (`addons/main/config.cpp`), and Dockerized headless Arma 3 Dedicated + HC test harness (`tools/run_tests.py`).
- **Degradation Policy & Caching (`8465095`)**: Centralized LOD gating behind `bcombat_fnc_is_in_detail_range`, separated `bcombat_danger_max_distance` from `bcombat_degradation_distance`, added TTL-cached ASL player positions with `distanceSqr`, and began eliminating `player`/`hasInterface` assumptions (`in_player_group`, `isPlayer (leader _unit)`, null-safe stat counters).

### Key Gaps Remaining for Canonical MP/Modern Support
1. **Unnecessary Legacy Ballistics Surface**: `bdetect.sqf` (~609 LOC + benchmark/config/init wiring) is superseded by Arma 3's native `DCBulletClose` path, introduces a startup `spawn` race in `bcombat.sqf`, forces a bloated 6-arg `bcombat_fnc_bullet_incoming` signature, and carries severe MP/memory-leak bugs (`find objNull`).
2. **Broken Dedicated / HC / Zeus Locality Model**: Polling `allUnits` on every machine without locality splits, local-only `setVariable` baselines that corrupt on Server ↔ HC ↔ Zeus transfers, `isDedicated` checks that misclassify Headless Clients, missing `remoteControlled` Zeus guards, and `eh_fired` dropping remote player shots so Dedicated/HC AI never hear players shoot.
3. **Split-Brain & Duplicated Configuration**: `config.sqf` overrides load only on `isServer` (leaving HC/Clients/JIP on packed defaults), while `bcombat.sqf` duplicates ~60 `isNil` fallbacks with inverted/conflicting values.
4. **State Leaks & FSM/Task Races**: `task_clear` and `suppression.fsm` leak skills, `forceSpeed`, weapon selection, and locks on preemption or locality transfer; `danger.fsm` replays events on loop-back and raycasts against `objNull`.
5. **Monolithic God-Files & Thick FSMs**: `lib/common.sqf` (2,008 LOC, 56 functions across 9 domains), `bcombat.sqf` (535 LOC mixing init, config, and a 255-line inline tactical loop), `bcombat_fnc_bullet_incoming` (406 LOC), 70–75 line escaped-string SQF blocks inside `danger.fsm` and `suppression.fsm`, 2013 hardcoded classnames, un-privatized local variables across 20+ functions, and MP-unsafe global debug objects/chat.

---

## 4. Refactor Sequencing & Dependencies

```mermaid
flowchart TD
    subgraph P0["Phase 1: P0 Foundation (Surface Cut, MP/Locality & Correctness)"]
        R1["R1: Remove bDetect & Formalize Native Path"]
        R4["R4: Single-Source Config, MP Sync & HC Role"]
        R2["R2: AI Predicate & InitPost/Local Lifecycle"]
        R3["R3: MP Hearing, Grenade Alerts & danger/investigate"]
        R5["R5: Suppression Skill/Stance Invariants & spotDistance"]
        R6["R6: danger.fsm Queue & Native Cause-9 Fixes"]
        R7["R7: Task Lifecycle, Cleanup & Stop Coordination"]
        R8["R8: MP Surrender & Active Logic Bug Sweep"]
    end

    subgraph P1["Phase 2: P1 Architecture & Performance"]
        R9["R9: XEH_preInit/postInit & Maintenance Tick"]
        R10["R10: Decompose lib/common.sqf into lib/*.sqf"]
        R11["R11: Thin FSMs & Decompose bullet_incoming"]
        R12["R12: Unify Throwables/Fire Tasks & Cache Weapons"]
        R13["R13: Hot-Path Cover, Predicates, LOS & CQB Opt"]
        R14["R14: MP-Safe Debug & Diagnostics Isolation"]
    end

    subgraph P2["Phase 3: P2 Hygiene, Fleeing & CBA Settings"]
        R15["R15: Dead Code, Suppress & Fleeing Repair"]
        R16["R16: CBA Settings, HEMTT & Docs Hygiene"]
    end

    R1 --> R4
    R1 --> R6
    R1 --> R9
    R1 --> R14
    R4 --> R9
    R2 --> R3
    R2 --> R5
    R2 --> R8
    R2 --> R9
    R5 --> R11
    R6 --> R11
    R7 --> R10
    R7 --> R12
    R8 --> R10
    R9 --> R10
    R10 --> R13
    R4 --> R14
    R4 --> R16
    R9 --> R16
    R10 --> R15
```

---

## 5. P0 — Surface Reduction, MP/Locality & Correctness

### R1. Remove `bDetect` & Formalize Native Close-Bullet Detection (`DCBulletClose`)
- **Files**: `addons/main/bdetect.sqf` *(delete)*, `addons/main/bcombat.sqf:190-255`, `addons/main/config.sqf:10-12`, `addons/main/lib/fsm.sqf:123-128`, `addons/main/lib/suppression.sqf:1-35,401`, `addons/main/lib/debug.sqf:447-484`, `config.sqf.example:16-32`, `readme.md:29-39,125`
- **Why First**: Removes ~660+ LOC and dozens of `bdetect_*` globals upfront, eliminates `bcombat.sqf`'s secondary bDetect startup `spawn` race, and simplifies `bcombat_fnc_bullet_incoming`'s interface before R6/R9/R11/R14.
- **Proposed Refactor**:
  - Delete `addons/main/bdetect.sqf` and `bdetect_fnc_benchmark` (`lib/debug.sqf:447-484`).
  - Remove `bcombat_ballistics_native_handler`, `bdetect_enable`, and all `bdetect_*` config/init/logging branches from `bcombat.sqf`, `config.sqf`, `lib/fsm.sqf`, `config.sqf.example`, and `readme.md`.
  - Simplify `bcombat_fnc_bullet_incoming` from 6 legacy `bDetect` args `[_unit, _shooter, _bullet, _bpos, _pos, _time]` to `[_unit, _shooter, _dangerPos]` — computing proximity from `_dangerPos distance _unit` and shooter distance from `_unit distance _shooter`, updating the debug log at `suppression.sqf:401`.
- **Behavioral Impact**: Exact equivalence with current default (`bcombat_ballistics_native_handler = true`).
- **Tests**: Verify `test_smoke_init` and `test_danger_queue` (Cause-9 dispatch with 3-arg `bcombat_fnc_bullet_incoming`) pass with zero script errors and `isNil "bdetect_fnc_init"`.

---

### R2. AI Control Predicate & Locality-Aware Unit Lifecycle (`InitPost` + `Local` Class EHs)
- **Files**: `addons/main/bcombat.sqf:292-300`, `addons/main/config.cpp:17-23`, `addons/main/lib/common.sqf:114-152,853-893,945-1014`
- **Problems**:
  - `bcombat.sqf` polls `allUnits` every 3s on **every machine** without checking `local _unit`, `alive _unit`, `!isPlayer _unit`, or excluding `VirtualMan_F`. Remote/JIP machines run global loadout removals (`remove_nvg` stripping players' NVGs), silently fail AL commands (`setSkill`, `enableFatigue`), and leave a 0–3s uninitialized blind spot on spawned/Zeus units.
  - `bcombat_init_done` and `bcombat_skill_orig` are stored with **local-only** `setVariable` (`common.sqf:862,983`). On Server ↔ HC ↔ Zeus handoffs, the new owner either skips re-init or snapshots *suppressed* skills permanently as `bcombat_skill_orig`.
  - **Zeus remote-control gap**: `isPlayer _unit` is `false` for Zeus remote-controlled AI; AI control paths still force prone/rolls/tasks/surrender onto Zeus-controlled units.
  - **Bugs in `unit_initialize`**: Key typo at `common.sqf:968-970` checks `bcombat_fnc_eh_hit` but writes `bcombat_eh_hit` (duplicate `"Hit"` EHs); grenade loops (`L989,L999`) iterate `from 0 to N` adding `N + 1`; `remove_nvg` (`L1006-1014`) hardcodes 3 vanilla 2013 classnames instead of `hmd _unit`.
- **Proposed Refactor**:
  - Introduce `bcombat_fnc_is_ai_unit` (`[_unit] call bcombat_fnc_is_active && { !isPlayer _unit } && { isNull (remoteControlled _unit) } && { isNull (_unit getVariable ["BIS_fnc_moduleRemoteControl_owner", objNull]) }`) using `requiredVersion = 2.14`.
  - Replace the 3s polling init in `bcombat.sqf` with CBA class EHs on `"CAManBase"` (excluding `"VirtualMan_F"`):
    - **`InitPost`** (`bcombat_fnc_onUnitInitPost`): When `local _unit && !isPlayer _unit`, perform **one-time authoritative init** guarded by public `bcombat_initialized` — publish `bcombat_skill_orig` via `setVariable [..., true]`, apply one-time NVG removal (`hmd _unit`) and additional grenades (`from 1 to N`), then invoke locality-bound setup.
    - **`Local`** (`bcombat_fnc_onUnitLocal`): On locality loss, clean up transient local handles (`task_clear`, `stop_clear`, `suppression_end`); on locality gain, apply AL settings (`enableFatigue`, baseline skill restoration, surrendered state re-application if `bcombat_surrendered`).
    - **`FiredMan` & `Hit`** class EHs: Registered once per class via CBA XEH (`"Hit"` short-circuits on `!local _unit`; `"FiredMan"` splits local throw override vs global hearing per R3).
- **Behavioral Impact**: Broadly equivalent for SP/Server AI; fixes HC/Zeus/JIP transfers, stops mutating player fatigue/NVGs, fixes +1 grenade off-by-one, eliminates 0–3s spawn delay.
- **Tests**: Expand `test_smoke_init` and `test_hc_locality` to assert public `bcombat_initialized` & `bcombat_skill_orig`, exact grenade count (`N`, not `N+1`), `VirtualMan_F` skipped, and `bcombat_skill_orig` preserved across `setGroupOwner` Server → HC mid-suppression.

---

### R3. MP/Dedicated/HC Hearing, Grenade Detonation Alerts, `danger` & `investigate`
- **Files**: `addons/main/lib/common.sqf:675-768,1021-1044,1349-1361,1449-1531,1953-2008`
- **Problems**:
  - **Dedicated/HC AI cannot hear players or remote AI shoot**: `eh_fired:688` gates on `bcombat_fnc_is_active` (which requires `local _unit`), dropping all remote player/AI shots on Server/HC.
  - **Hearing never triggers `COMBAT`**: `soundalert:1498` calls `[_x, objNull] call bcombat_fnc_danger`, where `_unit distance objNull` (`1e+10`) always fails `< bcombat_danger_distance`. `_leader setBehaviour "COMBAT"` (`L1041`) lacks a `local` guard.
  - **Grenade alerts fire at throw origin via polling**: `eh_fired:743` captures `getPosATL _bullet` at throw time and spawns a per-frame `waitUntil { isNull _grenade }`; `L738` checks `typeOf _bullet == "GrenadeHand"` (missing `MiniGrenade`/modded).
  - **`investigate` orders remote/player subordinates**: `L1972-2007` calls `_x doMove` across `units _group` without `local _x && [_x] call bcombat_fnc_is_ai_unit`.
- **Proposed Refactor**:
  - Split `bcombat_fnc_eh_fired` (`"FiredMan"` class EH): (1) local-only block (`local _unit && is_active`) for throw velocity override, grenade `"Explode"` hook, and `bcombat_fire_time`; (2) machine-local hearing block for *any* shooter (short-circuiting if this machine owns 0 local AI or shooter is out of detail range / within local 1s throttle), alerting only local AI leaders with zero network traffic.
  - For `_bullet isKindOf "GrenadeHand"` on `local _bullet`, attach `"Explode"` EH emitting `["bcombat_grenadeExploded", [_shooter, _posASL]] call CBA_fnc_globalEvent` so every machine alerts local AI at the true blast site.
  - Update `bcombat_fnc_danger` to skip distance check when `isNull _enemy` (or accept position/range), guard `(group _unit) setBehaviour "COMBAT"`, guard `investigate` loop with `local _x && [_x] call bcombat_fnc_is_ai_unit`, and replace `BIS_fnc_sortBy` with `apply`/`sort` + `distanceSqr`.
- **Behavioral Impact**: Restores Dedicated/HC hearing against players/remote AI; grenades alert at detonation; fixes dead `danger` escalation.
- **Tests**: Add `test_mp_hearing.sqf` verifying `bcombat_fnc_danger` with `objNull` escalates to `"COMBAT"`, and firing from an HC-owned unit alerts a Server-owned AI unit (under `--hc`).

---

### R4. Single-Source Config, MP/HC/JIP Sync & Headless Client Role Detection
- **Files**: `addons/main/config.sqf:1-289`, `addons/main/bcombat.sqf:16-204,268-271`, `config.sqf.example:1-38`
- **Problems**:
  - **Server/HC/Client/JIP split-brain**: `\@bcombat\config.sqf` loads only on `isServer`.
  - **Headless Client misclassified by `isDedicated`**: On HC (`!isDedicated && !isServer && !hasInterface`), `config.sqf:17,19` sets `bcombat_debug_chat = true` (broadcasting HC `globalChat` to all players), `bcombat.sqf:196` skips startup RPT logs, and `L268-271` calls `hintSilent` on headless machines.
  - **Drifting duplicated defaults & copy-paste bugs**: `bcombat.sqf:45-190` duplicates ~60 `isNil` fallbacks with conflicting defaults vs `config.sqf`; `L134-135` checks `bcombat_grenades_*` instead of `bcombat_smoke_grenades_*`.
  - **Permanent disable lock**: `bcombat.sqf:204` (`if (!bcombat_enable) exitWith {}`) exits before compiling libraries.
- **Proposed Refactor** *(Step 1 — prepares for CBA Settings in R16)*:
  - Delete `bcombat.sqf:45-190`; make `addons/main/config.sqf` the single authoritative defaults file (keeping all `bcombat_*` variable names intact).
  - **Explicit MP sync protocol (pre-R16)**: On `isServer`, snapshot all `bcombat_*` keys before and after loading `\@bcombat\config.sqf`, store changed key/value pairs in `bcombat_config_overrides` (`createHashMap`), and broadcast via `publicVariable "bcombat_config_overrides"`. On non-server machines (HC/Clients/JIP), apply `bcombat_config_overrides` on init (and via `addPublicVariableEventHandler`) before runtime loops start.
  - Replace `isDedicated` checks with `hasInterface` (UI/chat/hints) and `!hasInterface` (headless debug defaults), logging machine role (`SP`/`HOST`/`DEDICATED`/`HC`).
  - Always compile libraries in `PreInit` regardless of `bcombat_enable`.
- **Behavioral Impact**: Exact equivalence for SP/Dedicated defaults; fixes HC/Client/JIP config drift and HC chat/logging bugs.
- **Tests**: Assert `bcombat_debug_chat` is `false` on Dedicated/HC, `bcombat_smoke_grenades_*` defaults match `config.sqf`, and `bcombat_config_overrides` propagates to `HC1` under `--hc`.

---

### R5. Suppression Skill/Stance Invariants & `spotDistance` Unification
- **Files**: `addons/main/fsm/suppression.fsm:56-93,178-187`, `addons/main/lib/suppression.sqf:409-460`, `addons/main/bcombat.sqf:304`
- **Problems**:
  - `suppression.fsm` `END` (`:82-88`) never restores `aimingAccuracy`/`spotDistance`/`courage` (permanent skill leak on vehicle mount, `bcombat_enable = false`, Zeus control, or HC offload), and calls strong `_unit setUnitPos "Auto"` without `alive`/`local`/`!isPlayer` guards.
  - `spotDistance` oscillates between `bcombat_skill_sd * _k` (1s in `suppression.sqf:428`) and `bcombat_skill_sd * visibility_multiplier` (3s in `bcombat.sqf:304`).
  - Captive units keep cycling `suppression.fsm`.
- **Proposed Refactor**:
  - Add `bcombat_fnc_suppression_apply_skills` composing `bcombat_skill_sd * visibility_multiplier * _k` with safe defaults, used by both `bcombat_fnc_suppression` and the maintenance tick.
  - Add `bcombat_fnc_suppression_end` called from `suppression.fsm` `END` and `Local` EH locality loss: restores baseline skills + `setUnitPosWeak "AUTO"` only when `local _unit && alive _unit && [_unit] call bcombat_fnc_is_ai_unit`, clearing transient suppression vars.
  - Exclude `captive _unit` from `suppression.fsm`.
- **Behavioral Impact**: Preserves suppression feel; fixes permanent skill leaks, `spotDistance` flicker, and mission `setUnitPos` clobbering.
- **Tests**: Expand `test_suppression_fsm.sqf` to verify baseline skill restoration on early exit (`bcombat_enable = false` or `setCaptive true`) and consistent `spotDistance`.

---

### R6. `danger.fsm` Queue Re-Processing, Null-Enemy Raycasts & Native Cause-9 Fixes
- **Files**: `addons/main/fsm/danger.fsm:532-637`, `addons/main/lib/fsm.sqf:81-208`
- **Problems**:
  - `check_queue__bCo` overwrites `_dangerCause.._dangerCausedBy` and clears `_queue = []`; on `Next_cause_bComb` loop-back, `:541` re-prepends and re-processes the previous cycle's top event.
  - `bcombat_fnc_process_danger_queue:93` returns `[-1, [1,1,1], 0, objNull]` (length 4 > 0), causing `danger.fsm:549-558` to run `is_visible` raycasts against `objNull`.
  - `:137` omits Cause `0` from the null-enemy filter (`!(_cause in [3,8]) || !isNull(_enemy)`).
  - Cause `9` `spawn`s `bcombat_fnc_bullet_incoming` before deduplication and still flows into `_ret`; Arma 3 Cause `10` (`DCVehicleThreat`) is unmapped.
- **Proposed Refactor**:
  - Clear `_dangerCause = -1` after consuming the initial engine event so loop-backs process only new `_queue` entries.
  - Return `[]` when no actionable event is selected; gate LOS/bearing checks behind `_dangerCause in [0,3,8] && { !isNull _dangerCausedBy } && { alive _dangerCausedBy }`.
  - Fix `:137` to `!(_cause in [0,3,8]) || { !isNull _enemy }`, call `[_unit, _enemy, _dangerPos] call bcombat_fnc_bullet_incoming` synchronously post-dedup (excluding Cause 9 from open-fire `_ret`), and map Cause `10` (`DCVehicleThreat`).
- **Behavioral Impact**: Broadly equivalent AI reaction; eliminates double-processed ticks, `objNull` raycasts, and Cause-9 scheduler races.
- **Tests**: Expand `test_danger_queue.sqf` for empty queue returning `[]`, Cause-0 `objNull` filtering, Cause-9 dedup, and Cause-10 mapping.

---

### R7. Task Lifecycle, Cleanup Guarantees & Stop/Task Coordination
- **Files**: `addons/main/lib/task.sqf:1-491`, `addons/main/lib/common.sqf:155-166,1151-1347,1705-1891`
- **Problems**:
  - `task_clear` never restores `forceSpeed`, saved weapon (`"Throw"` lock), `bcombat_grenade_lock`/`bcombat_smoke_grenade_lock`, `bcombat_rotating`, or `bcombat_stop_handle`.
  - `has_task` and `task_check_priority` never check `!scriptDone`; `task_set` runs `call compile format` and returns nothing (burning throw cooldowns on rejection); `task_fire:131` calls `disableAI "autotarget"` before validating preconditions.
  - `bcombat_fnc_stop` spawns an untracked frameless `waitUntil` (polls every frame, fights tasks, runs `forceSpeed -1`/`doFollow` on remote units after locality loss). Yielding loops in `task_*`/`lookat`/`cqb` lack `local _unit` guards across `sleep`s.
- **Proposed Refactor**:
  - Static task registry `createHashMap` (`taskId -> [runCode, cleanupCode]`) + named priority constants (`BCOMBAT_TASK_PRIO_*`), `!scriptDone` liveness check, `task_get_name` accessor, boolean return from `task_set`.
  - Invoke task cleanup in `task_clear` and self-clear on normal exit only if handle matches `_thisScript && alive _unit && local _unit`.
  - Track `bcombat_fnc_stop` handle, add `bcombat_fnc_stop_clear`, add `sleep 0.25` to `stop`'s `waitUntil`, guard all yielding loops with `local _unit && alive _unit`, and validate `task_fire` preconditions before `disableAI`.
- **Behavioral Impact**: Eliminates stuck speed/weapon/rotation/grenade states, stop-vs-task conflicts, premature cooldown burn, and per-frame polling.
- **Tests**: Expand `test_tasks.sqf` to verify `task_set` boolean return, `!scriptDone` detection, and `task_clear` restoring `forceSpeed -1` / locks / weapon state.

---

### R8. MP-Safe Surrender (`bcombat_fnc_surrender`) & Active Logic Bug Sweep
- **Files**: `addons/main/lib/suppression.sqf:246-269,462-533`, `addons/main/lib/common.sqf:334-345,593,770-795,1103-1235,1598-1605`, `addons/main/bcombat.sqf:358`
- **Problems**:
  - **Surrender**: EL `addWeaponCargo`/`addMagazineCargo` (invisible to MP clients, strips attachments), `setPos [x,y,0]` drops gear through building floors, double-`spawn` with no lock or post-sleep `alive`/`local`/`isAI` check, never calls `task_clear`, EL flags lost on HC transfer, inverted `L261` (`_shooter` suppression `>= 50` blocks surrendering to players!), duplicate skill roll (`L255,L262`), legacy `count allGroups < 100`.
  - **Active bugs**: `reveal:1602` checks `combatMode` instead of `behaviour`; `is_enemy:339` returns `true` for `objNull` (causing `eh_hit` to dispatch `task_fire` against `objNull`); `grenade_throwable:593` uses `getPosATL` instead of `getPosASL` for `_hdiff`; div-by-zero in `bcombat.sqf:358` & `suppression.sqf:82`; locality/nil hazards in `fast_move`, `move_team`, `stop`, `stance_set`; leaked locals across 15+ functions.
- **Proposed Refactor**:
  - Rename `bcombat_surrender` → `bcombat_fnc_surrender` (keeping `bcombat_surrender = bcombat_fnc_surrender;` compat alias): immediate public lock `bcombat_surrendered`, `task_clear`, single scheduled step re-validating `alive && local && is_ai_unit`, `CAN_COLLIDE` `GroundWeaponHolder` at `getPosATL` with `addWeaponWithAttachmentsCargoGlobal` + `addMagazineCargoGlobal`, `createGroup [side _unit, true]`, re-applied in `Local` EH, fix `L261` (`< 50`) + per-side group cap (`< 250`).
  - Fix all concrete bugs above and enforce `params` + `private _var` across touched functions.
- **Behavioral Impact**: Fixes surrender in MP and against players, stops `objNull` fire tasks, fixes slope grenades and `behaviour`/`combatMode` mismatch, eliminates leaked locals.
- **Tests**: Add surrender assertions (`captive`, `bcombat_surrendered`, `GroundWeaponHolder` cargo at `ATL` height) and `is_enemy` `objNull == false` assertion.

---

## 6. P1 — Structural Decomposition, Modern Architecture & Performance

### R9. `XEH_preInit` / `XEH_postInit` Lifecycle & Extracted Maintenance Tick *(Option B)*
- **Files**: `addons/main/config.cpp:17-23`, `addons/main/bcombat.sqf:1-535`
- **Proposed Refactor**:
  - Split startup into `addons/main/XEH_preInit.sqf` (loads `config.sqf` + compiles all `lib/*.sqf` deterministically, setting `bcombat_init_done = true` with zero 1s delay) and `addons/main/XEH_postInit.sqf` (registers CBA class EHs, startup RPT/hint diagnostics, dev tools, and periodic maintenance tick).
  - Extract the 255-line inline loop into `addons/main/lib/maintenance.sqf` (`fnc_maintenance_tick` iterating `allUnits select { local _x }`, `fnc_unstuck_unit`, `fnc_try_chase_target`, `fnc_update_leader_attack`, `fnc_try_cqb_radar`, `fnc_try_combat_actions`), keeping the tick **ungated** by `is_in_detail_range` (except gating `cqb` spawn itself), replacing `nearestObjects ["house"]` with `nearestTerrainObjects`, guarding `local group _unit`, and removing dead code.
- **Behavioral Impact**: Functionally equivalent (fixing div-by-zero, dead code, and 1s startup gap).
- **Tests**: Existing suite passes with zero startup delay and zero RPT errors on Server + HC.

---

### R10. Decompose `lib/common.sqf` (2,008 LOC) into Cohesive `lib/*.sqf` Domain Modules *(Option B)*
- **Files**: `addons/main/lib/common.sqf:1-2008`, loader in `addons/main/XEH_preInit.sqf`
- **Proposed Refactor**: Incrementally split `common.sqf` into plain `addons/main/lib/*.sqf` modules (keeping `bcombat_fnc_*` names):
  1. `lib/predicates.sqf` — Player LOD (`8465095`), `is_active`, `is_ai_unit`, `in_player_group`, `is_enemy`, `is_friendly`, `in_formation`, `is_on_foot`.
  2. `lib/geometry.sqf` — LOS (`is_visible*`), bearings (`relativeDirTo*`), `speed`, perception (`knprec`, `visibility_multiplier`, `reveal`), `random_pos`.
  3. `lib/weapons.sqf` — Cached weapon/silencer/MG/range/throwable-muzzle queries.
  4. `lib/unit.sqf` — `onUnitInitPost`, `onUnitLocal`, `unit_skill_set`, `set_min_group_skill`, `remove_nvg`.
  5. `lib/cover.sqf` — `building_position`, `find_cover_pos`, encapsulated group blacklist (`cover_blacklist_add`/`has`/`purge`, lazy-purging on read/add).
  6. `lib/movement.sqf` — `stance_get`, `fall_into_formation`, `fast_move`, `move_team`, `lookat`, `stop`/`stop_clear`/`is_stopped`, waypoint/destination queries.
  7. `lib/hearing.sqf` — `danger`, `soundalert`, explosion-based grenade alert, `investigate`.
  8. `lib/grenades.sqf` — `grenade_throwable`, unified throwable handlers, velocity override helper.
  9. `lib/cqb.sqf` — `cqb`, `targets`.
  10. `lib/event_handlers.sqf` — `eh_fired`, `eh_hit`, `eh_local`.
  *(Move `stance_set` → `lib/suppression.sqf` alongside its sole caller.)*
- **Behavioral Impact**: Pure structural decomposition (zero behavior change).
- **Tests**: Full `--hc` suite green after each split PR.

---

### R11. Thin FSMs (`danger.fsm` & `suppression.fsm`) & Decompose `bcombat_fnc_bullet_incoming`
- **Files**: `addons/main/fsm/danger.fsm:104-638`, `addons/main/fsm/suppression.fsm:37-266`, `addons/main/lib/fsm.sqf:2-208`, `addons/main/lib/suppression.sqf:1-406`
- **Proposed Refactor**:
  - Reduce `danger.fsm` `check_queue__bCo` to `[_this, _q] call bcombat_fnc_danger_handle_queue;`, remove 5 dead empty vanilla states, fix `Signal_enemy` and `Stop_to_fire` (`forceSpeed -1` / exit on death or vehicle mount).
  - Reduce `suppression.fsm` to a single lazy `bcombat_fnc_suppression_can_run` exit guard + `bcombat_fnc_suppression_step` + `bcombat_fnc_suppression_end`, split recovery (`_level > 0`) from stance-timeout refresh (eliminating ~95% of idle cooldown raycasts), guard rifle prone dive with `currentWeapon _unit == primaryWeapon _unit`, and fix deterministic penalty accumulation + event priority in `bcombat_fnc_fsm_trigger`.
  - Extract `bcombat_fnc_is_command_busy` (shared across `suppression.sqf` and `danger.fsm`) and decompose `bullet_incoming` into cohesive helpers (`calc_bullet_penalty` — dropping dead `L62-65` first-contact branch — `react_safe_ambush`, `react_smoke`, `react_cover`, `react_surrender`, `react_return_fire`, `react_watch_six`), fixing group-locality guards and Watch-My-Six (`bcombat_fnc_speed`, `bcombat_fire_back_group_max_enemy_distance`, `bcombat_return_fire_checktime`).
- **Behavioral Impact**: Preserves current balance (dead ambush bonus dropped); cleaner deterministic suppression and fixed Watch-My-Six/rifle-dive/fallback bugs.
- **Tests**: Verify `test_danger_queue` and `test_suppression_fsm` (including multi-event accumulation and idle cooldown stability).

---

### R12. Collapse Duplicated Throwable & Fire-Task Branches + Weapon/Config Caching
- **Files**: `addons/main/lib/task.sqf:188-236,385-492`, `addons/main/lib/common.sqf:282-310,403-437,631-643,691-734,1533-1556,1705-1773`
- **Proposed Refactor**:
  - Unify frag/smoke throw tasks into `bcombat_fnc_task_throw` + single `bcombat_throw_override` tuple, dynamically resolving throwable muzzles from `CfgWeapons >> "Throw" >> "muzzles"` + unit magazines; check cooldowns before `grenade_throwable` and only write timestamps when `task_set` returns `true`.
  - Collapse `task_fire` mode 1/2 branches (`private _maxSpeed = [3, 3.5] select (_mode == 2);`).
  - Add lazy `createHashMap` caches (`bcombat_cache_mgun`, `bcombat_cache_weapon_range`, `bcombat_cache_silencer`), detect suppressors via `weaponAccessories` + `soundTypeIndex`/`audibleFire` config, derive weapon range from `CfgWeapons >> _weapon >> "modes"`, and use `hmd _unit != ""` in `visibility_multiplier`.
- **Behavioral Impact**: Vanilla-equivalent behavior with full DLC/mod compatibility (suppressors, NVGs, MiniGrenades, colored smokes, custom firemodes) and faster hot paths.
- **Tests**: Assert cached weapon queries return consistent values and `hmd` NVG detection works.

---

### R13. Hot-Path Performance Pass (Cover, Predicates, LOS, CQB & Danger Queue)
- **Files**: `addons/main/lib/common.sqf:114-152,179-331,439-628,1775-1951`, `addons/main/lib/fsm.sqf:94`
- **Proposed Refactor**:
  - Replace `find_cover_pos`'s broken array subtractions (`nearTargets`/`_blacklist` subtracted from objects) with `nearestTerrainObjects` + `nearestObjects [_p, ["HOUSE"], _r2]` (when `_r2 > 0`) and `_building buildingPos -1` + `distanceSqr`.
  - Compute `nearTargets 500` lazily in `process_danger_queue` only when Cause `0` is present.
  - Reorder fast checks in `is_active` + `side _unit != civilian`, switch to `getRelDir`, `vectorMagnitude`, `nearEntities`, cached `eyePos`/`aimPos` + `distanceSqr`, and hoist loop-invariant checks in `targets`/`cqb`.
- **Behavioral Impact**: Functionally equivalent with substantial CPU savings in dense firefights.
- **Tests**: Full `--hc` suite green + verify `relativeDirTo*` and `speed` outputs match previous contract.

---

### R14. MP-Safe Debug, Telemetry & Diagnostics Isolation (`lib/debug.sqf`)
- **Files**: `addons/main/lib/debug.sqf:1-446`, `addons/main/bcombat.sqf:246-257`
- **Proposed Refactor**:
  - Delete `bcombat_fnc_is_active = {true};` from `bcombat_fnc_fps` (`debug.sqf:425`).
  - Switch `bcombat_fnc_debug` to `diag_log` + `if (hasInterface) then { systemChat ... }` with lazy level gating.
  - Replace `player`-attached stats with a `missionNamespace` `createHashMap` (`bcombat_stats`) guarded by `bcombat_dev_mode`.
  - Replace global debug spheres/markers & per-unit threads with a single `hasInterface`-only `Draw3D` MissionEH + `*Local` markers.
- **Behavioral Impact**: Zero AI behavior change; makes debug/dev tools safe on Dedicated/HC/MP.
- **Tests**: Verify `bcombat_fnc_increment_player_stat` / `bcombat_stats` works on Dedicated/HC without `player` errors.

---

## 7. P2 — Dead Code, Fleeing Repair, CBA Settings & Packaging Hygiene

### R15. Dead Code Removal, `bcombat_fnc_suppress` & `bcombat_fnc_unit_handle_fleeing` Repair
- **Files**: `addons/main/lib/misc.sqf` *(delete)*, `addons/main/lib/common.sqf:655-668,797-850`, `addons/main/lib/suppression.sqf:535-611`, `addons/main/config.sqf:30,124,229-231`
- **Proposed Refactor**:
  - Delete `lib/misc.sqf`, `eh_handledamage`, `eh_killed`, `bcombat_damage_multiplier`, `bcombat_allow_friendly_capped_damage`, `bcombat_friendly_fire_max_damage`, `set_firemode`, and unused write-only vars (`bcombat_skill_sh`/`st`/`cm`, `bcombat_formleader`, `bcombat_grenade_h`).
  - Rebuild `bcombat_fnc_unit_handle_fleeing` as non-blocking `spawn` (with `bcombat_fleeing_active` lock), auto-deleting temp group (`createGroup [side _unit, true]`), rallying on `bcombat_suppression_level < 25` instead of raw `courage < 0.25`, guarding `local && is_ai_unit` across yields, and restoring `allowFleeing 0`, `forceSpeed -1`, and original combat mode on rally; wire behind `bcombat_allow_fleeing` (default `false`).
  - Update `bcombat_fnc_suppress` to issue `doSuppressiveFire (getPosASL _enemy)` (or ensure target assignment) and align `combatMode _unit`.
  - Normalize naming to `bcombat_fnc_*` (keeping compat aliases per Section 1 #7), sweep `params` / `private _var` / `pushBack` / `findIf`, and remove `WEST`-only debug bias in `fsm.sqf:40`.
- **Behavioral Impact**: Removes incompatible damage handlers and dead code; makes `bcombat_allow_fleeing` safe when enabled; fixes `bcombat_fnc_suppress`.
- **Tests**: Verify `bcombat_fnc_unit_handle_fleeing` rallies cleanly without deadlock or state leak when triggered.

---

### R16. CBA Settings Migration, HEMTT, `config.cpp` & Docs Hygiene
- **Files**: `addons/main/config.cpp:1-33`, `addons/main/config.sqf:1-289`, `.hemtt/project.toml`, `.gitignore`, `mod.cpp`, `readme.md`
- **Proposed Refactor**:
  - Migrate `config.sqf` settings to `CBA_fnc_addSetting` (`isGlobal = 1`) in `XEH_preInit.sqf`, keeping existing `bcombat_*` variable names and adding clean change callbacks (e.g., invalidating `bcombat_degradation_cache` on `bcombat_degradation_distance` changes), retiring the temporary R4 `bcombat_config_overrides` sync.
  - Depend on `"cba_main"` in `requiredAddons[]`, fix deprecated `author[]` string and `class Man;` forward declaration, centralize version macros via HEMTT/`script_version.hpp`, add `*.hemttprivatekey` and `*.biprivatekey` to `.gitignore`, and update `mod.cpp`/`readme.md` for modern MP/HC/HEMTT/native usage.
- **Behavioral Impact**: Exact equivalence with native CBA Settings MP/HC/JIP sync and zero HEMTT warnings.
- **Tests**: `hemtt check` with zero warnings + full `--hc` suite green.
