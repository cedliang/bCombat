# bCombat Modernization & Refactor Roadmap

> **Historical refactor record.** See the [decision roadmap](decision_roadmap.md) for current work, the [project guide](../AGENTS.md) for current policy and the [test guide](../tools/AGENTS.md#manual-release-matrix) for release checks.

> **Baseline & Progress**: Calibrated against `master` (`8465095` mod code, `c3a40b1` headless test harness); **all of Phase 1 (P0 Foundation — R1–R7)** plus **R8–R11 & R13** are complete and merged to `master`, and **R12** (`0602113`) is complete on `refactor_r12` (completing all of **Phase 2 / P1**). Every refactor is structured as cohesive, reviewable PRs with clear responsibilities and full compatibility across **SP, Hosted Server, Dedicated Server, Clients, Headless Clients (HC), Zeus/Curator, and JIP**.

---

## 1. Locked-In Design Decisions

1. **Retire `bDetect`, Formalize Native Path (R1)**: Prove native `danger.fsm` Cause-9 (`DCBulletClose`) delivery with a live VR near-miss test, then delete `bdetect.sqf`, `bdetect_fnc_benchmark`, and `bcombat_ballistics_native_handler`. Document the compatibility break for servers that explicitly opted into `bcombat_ballistics_native_handler = false`.
2. **CBA Settings Early in Phase 1 (R2)**: CBA is already a dependency. Move `CBA_fnc_addSetting` (`isGlobal = 1`) directly into Phase 1 alongside minimal `XEH_preInit.sqf`/`XEH_postInit.sqf` rather than building a throwaway `publicVariable` sync layer, guaranteeing authoritative settings are ready in `PreInit` before unit `InitPost` alters loadouts or skills. Document precedence and migration for legacy `\@bcombat\config.sqf` users.
3. **Module Layout — Option B (R2/R8/R9)**: Use `XEH_preInit.sqf` + `XEH_postInit.sqf` compiling cohesive multi-function `addons/main/lib/*.sqf` domain modules (plain readable `bcombat_fnc_*` SQF, incremental PRs, no ACE3 macro boilerplate).
4. **Keep Extraction PRs Strictly Mechanical (R8/R9)**: Separate pure structural file/function extractions from behavior-affecting optimizations (e.g., switching `nearestObjects ["house"]` to `nearestTerrainObjects` changes whether Eden/Zeus-placed buildings count and belongs in its own evaluated optimization PR in R12).
5. **Out-of-Scope Mission/Framework Systems — Damage Handlers, Surrender & Custom Fleeing (R7/R14)**: Remove `bcombat_fnc_eh_handledamage`, `bcombat_fnc_eh_killed`, and the 3 damage-multiplier / friendly-fire cap config flags (outside an AI mod's remit and incompatible with Antistasi Ultimate / revive mods). Likewise remove custom surrender (`bcombat_surrender`, `bcombat_allow_surrender`) and custom fleeing (`bcombat_fnc_unit_handle_fleeing`, `bcombat_allow_fleeing`) because group-splitting (`joinSilent grpNull`), `setCaptive true`, weapon stripping, and forced `allowFleeing 0` interfere with mission triggers, ACE Captives, Antistasi POW/garrison scripts, and vanilla morale settings. Stop forcing `_unit allowFleeing 0`, remove the `if (fleeing _unit)` `forceSpeed`/`doWatch` override, and stop dynamically lowering `skill "courage"` under suppression (in vanilla Arma 3, `courage` is a static input controlling engine suppression recovery and group fleeing thresholds). Keep all read-only `!(fleeing _unit)` and `!(captive _unit)` guards so bCombat yields cleanly whenever a mission, mod, or the engine makes a unit flee or go captive.
6. **Maintenance Tick Range Parity (R8)**: Keep the 3s tactical maintenance tick **ungated** by `bcombat_fnc_is_in_detail_range` in the initial refactor (only gate spawning no-op `cqb` threads out of detail range).
7. **Dead First-Contact Ambush Bonus (R10)**: Drop the unreachable lines 62–65 in `bcombat_fnc_bullet_incoming` to preserve current gameplay balance (can be intentionally designed and reintroduced later if desired).
8. **Compatibility & Naming Policy**:
   - Keep existing `bcombat_*` configuration variable names stable across the CBA Settings migration so existing mission scripts continue to work.
   - When normalizing legacy helper names to `bcombat_fnc_*` (`bcombat_is_on_foot`, `bcombat_weapon_max_range`), keep thin one-line compatibility aliases (e.g., `bcombat_is_on_foot = bcombat_fnc_is_on_foot;`).

---

## 2. Verification & Definition of Done

Before implementing any item, load [`.agents/skills/bcombat-testing/SKILL.md`](../.agents/skills/bcombat-testing/SKILL.md) and follow its workflow.

### Automated Regression Gates (Every PR)
1. **Static checks & build**: `hemtt check` and `hemtt build --no-bin` exit `0` with no new warnings in touched files.
2. **Offline harness self-test**: `python3 tools/run_tests.py self-test` exits `0`.
3. **Live headless Dedicated + HC suite**: `python3 tools/run_tests.py --hc` exits `0` (`Verdict: PASS`, `Script Errors: 0`, `test_hc_locality` passed).
4. **Focused contract tests**: Add or extend VR tests in `tools/test_harness/bcombat_test.VR/tests/` covering each item's invariants (see per-item **Tests** notes below).

### Manual Release Matrix (Before Tagging / Merging Major Milestones)
Headless `arma3server_x64` cannot exercise client UI or human player interactions. Verify these manually before release:
- **Single-Player (SP)**: Mission start, suppression/cover/stance transitions, hearing, degradation distance toggle, no player fatigue/NVG mutation.
- **Hosted Multiplayer (Host + ≥1 Remote Client)**: Degradation LOD respects both host and remote client positions; AI react to remote client fire; no global debug chat/marker spam.
- **Human Join-In-Progress (JIP)**: JIP client receives authoritative CBA Settings, does not re-strip NVGs or corrupt skills on existing units, and incurs zero RPT errors.
- **Zeus Takeover & Release**: Remote-controlling an AI unit cleanly hands off control (no forced prone/rolls/tasks while controlled, baseline skills restored on exit/release) and resumes bCombat cleanly upon release.

---

## 3. Current State of the Branch

Recent commits (`8e828d7`, `e0bdc10`, `4f6ce64`, `8465095`, `c3a40b1`, `7b69a0e`, `a4603b9`, `2196def`, `40949ab`, `7fbf20f`, `9e60a7a`, `6fea062`, `0689864`, `ecac4bd`, `5fc05c7`, `3ccd8e6`, `40fa618`, `d7bf9ed`, `0602113`) established:
- Formalized HEMTT project (`.hemtt/project.toml`), `$PBOPREFIX$`, `requiredVersion = 2.14` (`addons/main/config.cpp`), and Dockerized headless Dedicated + HC test harness (`tools/run_tests.py`).
- Centralized LOD gating (`bcombat_fnc_is_in_detail_range`), separated `bcombat_danger_max_distance` from `bcombat_degradation_distance`, TTL-cached ASL player positions with `distanceSqr`, and initial `player`/`hasInterface` cleanups (`8465095`).
- **R1 (`7b69a0e`)**: Proved live engine `danger.fsm` Cause-9 (`DCBulletClose`) delivery in VR (`test_native_cause9.sqf`), retired `bdetect.sqf`, `bdetect_fnc_benchmark`, and `bcombat_ballistics_native_handler`, simplified `bcombat_fnc_bullet_incoming` to 3 args (`[_unit, _shooter, _dangerPos]`), and documented Cause-9 LOD/distance policy.
- **R2 (`2196def`)**: Wired `XEH_preInit.sqf` / `XEH_postInit.sqf` and `cba_main`, migrated all gameplay settings to `CBA_fnc_addSetting` (`isGlobal = 1`) with live cache-invalidation and scalar-to-array sync callbacks, compiled core libraries unconditionally and set `bcombat_init_done` deterministically before `InitPost`, added `bcombat_fnc_get_role` (`DEDICATED`/`HC`/`SP`/`HOST`/`CLIENT`) and `hasInterface` UI/chat guards, removed duplicated `bcombat.sqf` fallbacks and the 1s startup sleep, and added `test_settings_init.sqf` + HC1 live probe.
- **R3 (`40949ab`)**: Implemented `bcombat_fnc_is_ai_unit` (Zeus `remoteControlled` guard), once-per-class `CAManBase` `"InitPost"`/`"Local"`/`"Hit"`/`"FiredMan"` EHs excluding `"VirtualMan_F"`, public `bcombat_initialized` & `bcombat_skill_orig`, `hmd` NVG removal and exact `from 1 to N` additional grenades, exit-safe `bcombat_fnc_suppression_end` and composed `bcombat_fnc_suppression_apply_skills`, and expanded `test_smoke_init.sqf`, `test_suppression_fsm.sqf`, and Server ↔ HC1 ↔ Server round-trip `test_hc_locality.sqf`.
- **R4 (`9e60a7a`)**: Verified live HC `FiredMan` delivery on Dedicated Server at 300 m / 600 m, split `bcombat_fnc_eh_fired` into local AI combat handling + throttled ≤1 Hz `CBA_fnc_globalEvent` hearing relays (`bcombat_gunshot`, `Explode`-based `bcombat_grenadeExploded` matching `isKindOf "GrenadeHand"`, with Server-side fallback for `-serverMod` remote players), deleted `bcombat_fnc_soundalert_grenade`, fixed `bcombat_fnc_danger` (`objNull` + `local _grp`), updated `bcombat_fnc_soundalert` and `bcombat_fnc_investigate` (`local && is_ai_unit`, `bcombat_allow_investigate`, `apply`/`sort` + `distanceSqr`), and added `test_mp_hearing.sqf`.
- **R5 (`6fea062`)**: Fixed `danger.fsm` `Next_cause_bComb` loop-back re-processing by clearing `_dangerCause = -1` and `_queue = []` immediately upon consumption, switched empty `bcombat_fnc_process_danger_queue` return to `[]` with gated LOS/bearing checks, added Cause `0` to the null-enemy filter, switched Cause `9` to synchronous post-dedup dispatch excluded from open-fire `_ret`, mapped Cause `10` (`DCVehicleThreat`), and expanded `test_danger_queue.sqf` and `test_native_cause9.sqf`.
- **R6 (`a4603b9`)**: Replaced `call compile format` task dispatch with static `bcombat_task_registry` + `BCOMBAT_TASK_PRIO_*` constants, added `!scriptDone` liveness checks and `bcombat_fnc_task_get_name`, added per-task cleanup handlers + `bcombat_fnc_stop_clear`, throttled `bcombat_fnc_stop` to `0.25s`, added `alive && local` yield guards, fixed throw cooldown burn on rejection and `task_fire` precondition ordering, and expanded `test_tasks.sqf`.
- **R7 (`7fbf20f`)**: Removed out-of-scope custom surrender (`bcombat_surrender`, `bcombat_allow_surrender`), custom fleeing (`bcombat_fnc_unit_handle_fleeing`, `bcombat_allow_fleeing`), unconditional `_unit allowFleeing 0`, dynamic `skill "courage"` penalties (`bcombat_skill_cr`), and `bcombat_stats_surrender`; fixed `is_enemy`/`is_friendly` `objNull`, `grenade_throwable` `getPosASL`, `reveal` `behaviour`, div-by-zero hazards, locality/bounds guards, and leaked locals.
- **R13 (`0689864`)**: Removed `bcombat_fnc_is_active = {true};` from `bcombat_fnc_fps`, switched `bcombat_fnc_debug` to `diag_log` + local `systemChat` with lazy level gating, replaced `player`-attached telemetry with `missionNamespace` `bcombat_stats` HashMap guarded by `bcombat_diagnostic_overlays`, replaced global `Sign_Sphere25cm_F` / global markers / per-unit threads with a single `hasInterface`-only `Draw3D` MissionEH + `*Local` markers with live `bcombat_diagnostic_overlays` cleanup, and verified Dedicated + HC telemetry in `test_settings_init.sqf` and `test_hc_locality.sqf`.
- **R8 (`ecac4bd`)**: Extracted the 255-line inline maintenance loop from `addons/main/bcombat.sqf` into cohesive helpers in `addons/main/lib/maintenance.sqf` (`bcombat_fnc_unstuck_unit`, `bcombat_fnc_try_chase_target`, `bcombat_fnc_update_leader_attack`, `bcombat_fnc_try_cqb_radar`, `bcombat_fnc_try_combat_actions`, `bcombat_fnc_maintenance_tick`, `bcombat_fnc_maintenance_start`), compiled in `XEH_preInit.sqf`, started in `XEH_postInit.sqf`, deleted `addons/main/bcombat.sqf`, added `local (group _unit)` guard on `setSpeedMode "FULL"`, and gated `cqb` spawn on `is_in_detail_range` while keeping the maintenance tick ungated and `nearestObjects [_unit, ["house"], 75]` unchanged.
- **R9 (`5fc05c7`)**: Mechanically decomposed all 62 symbols from `addons/main/lib/common.sqf` into 10 domain modules (`lib/predicates.sqf`, `lib/geometry.sqf`, `lib/weapons.sqf`, `lib/unit.sqf`, `lib/cover.sqf`, `lib/movement.sqf`, `lib/hearing.sqf`, `lib/grenades.sqf`, `lib/cqb.sqf`, `lib/event_handlers.sqf`), moved `bcombat_fnc_stance_set` into `lib/suppression.sqf`, encapsulated cover blacklist helpers (`cover_blacklist_add`/`has`/`purge` with `blacklist_purge` alias), wired compilation in `XEH_preInit.sqf`, and deleted `addons/main/lib/common.sqf`.
- **R10 (`3ccd8e6`)**: Thinned `danger.fsm` (delegating `check_queue__bCo` to `bcombat_fnc_danger_handle_queue` and `Signal_enemy` to `bcombat_fnc_danger_signal_enemy`, removing 5 empty vanilla pass-through states, and fixing `Stop_to_fire` exit/reset on death/locality/vehicle mount), thinned `suppression.fsm` into a 7-state wrapper with dedicated `IDLE` + `stance_refresh` (eliminating idle 1 Hz recovery ticks and raycasts, guarding rifle prone dive with `currentWeapon == primaryWeapon`, and making `bcombat_fnc_fsm_trigger` penalty accumulation deterministic with event priority preservation), extracted `bcombat_fnc_is_command_busy`, decomposed `bcombat_fnc_bullet_incoming` into 6 cohesive helpers (`calc_bullet_penalty`, `react_safe_ambush`, `react_smoke`, `react_cover`, `react_return_fire`, `react_watch_six`) fixing group-locality guards and Watch-My-Six (`bcombat_fnc_speed`, `bcombat_fire_back_group_max_enemy_distance`, `bcombat_return_fire_checktime`), and expanded `test_suppression_fsm.sqf` & `test_danger_queue.sqf`.
- **R11 (`40fa618`..`d7bf9ed`)**: Unified frag/smoke throw tasks into `bcombat_fnc_task_throw` + `bcombat_fnc_task_throw_cleanup` + single `bcombat_throw_override` tuple, dynamically resolved throwable muzzles from `CfgWeapons >> "Throw" >> "muzzles"` (`bcombat_fnc_find_throwable_muzzle`, excluding `Chemlight_base`/`IRStrobeBase`/`GrenadeHand_stone`), checked cooldowns before `nearTargets`/`grenade_throwable`, collapsed duplicated `task_fire` mode 1/2 branches, added lazy `createHashMap` caches (`bcombat_cache_weapon_range`, `bcombat_cache_optic_type`, `bcombat_cache_silencer`, `bcombat_cache_mgun`, `bcombat_cache_throw_muzzles`) with dynamic optic-tier range scaling, `BIS_fnc_itemType` MG classification, `weaponAccessories`/`soundTypeIndex`/`audibleFire` suppressor detection, switched `bcombat_fnc_visibility_multiplier` to `hmd _this != ""`, fixed `bcombat_fnc_task_clear` nil `_task` debug logging, and expanded `test_tasks.sqf` with behavioral optic `maxRange` engagement gating.
- **R12 (`0602113`)**: Replaced `find_cover_pos`'s broken array subtractions and unfiltered `nearestObjects` scan with sorted `nearestObjects [_p, ["House"], _r2]` (when `_r2 > 0`, preserving Eden/Zeus/script-placed structures) + fast spatial-index `nearestTerrainObjects`, switched `bcombat_fnc_building_position` to `buildingPos -1` + `distanceSqr`, switched urban attack threshold (`maintenance.sqf`) to unsorted `nearObjects ["House", 75]`, made `nearTargets 500` lazy in `bcombat_fnc_process_danger_queue` (only when Cause `0` is present), reordered fast checks + `isNull objectParent` + `side _unit != civilian` in `predicates.sqf`, switched geometry helpers to native `getRelDir` / `vectorMagnitude` / `getDir` + cached `eyePos`/`aimPos` + `distanceSqr` (inlining `vectorMagnitude (velocity ...)` across internal hot paths), optimized `cqb.sqf` with `nearEntities [["CAManBase"], _effMaxDist]` + hoisted visibility/range checks, and added `test_cover_geometry.sqf`.

### Key Gaps Remaining
1. ~~**Legacy `bDetect` Surface**~~ *(Resolved in R1, `7b69a0e`)*: `bdetect.sqf`, `bdetect_fnc_benchmark`, and `bcombat_ballistics_native_handler` removed; `bcombat_fnc_bullet_incoming` simplified to 3 args.
2. ~~**Coupled Init, Locality & Cleanup Gaps**~~ *(Resolved in R2 `2196def`, R3 `40949ab`, R6 `a4603b9`)*: Class-level `InitPost`/`Local`/`Hit`/`FiredMan` EHs, public `bcombat_initialized`/`bcombat_skill_orig`, `bcombat_fnc_is_ai_unit` Zeus guards, exit-safe `bcombat_fnc_suppression_end` + composed `spotDistance`, and task/stop cleanup handoffs verified across Server ↔ HC1 ↔ Server round-trips.
3. ~~**Unverified MP Event Paths**~~ *(Resolved in R4 `9e60a7a`, R5 `6fea062`)*: Bidirectional Dedicated ↔ HC hearing verified live (`test_mp_hearing.sqf`), grenade alerts moved to `"Explode"` + `bcombat_grenadeExploded`, `bcombat_fnc_danger` `objNull` escalation fixed, and `danger.fsm` loop-back re-processing / Cause-9 dedup / Cause-10 mapping fixed.
4. ~~**Split-Brain & Duplicated Config**~~ *(Resolved in R2, `2196def`)*: Migrated to authoritative CBA Settings (`isGlobal = 1` for gameplay, `isGlobal = 0` headless-safe diagnostics) and removed duplicated `bcombat.sqf` fallbacks and server-only `\@bcombat\config.sqf` execution.
5. ~~**Monolithic Files, Thick FSMs & Hot-Path Bottlenecks**~~ *(Resolved across Phase 2: R8–R13)*: Maintenance loop (`ecac4bd`) & `lib/common.sqf` (`5fc05c7`) decomposed, FSMs & `bullet_incoming` thinned (`3ccd8e6`), throwables & weapon/optic/HMD lookups unified/cached (`40fa618`..`d7bf9ed`), hot-path terrain/geometry/CQB queries modernized (`0602113`), and MP debug isolated (`0689864`). Only **Phase 3 (P2)** dead-code removal + `bcombat_fnc_suppress` fix (R14) and HEMTT/`config.cpp`/docs hygiene (R15) remain.

---

## 4. Refactor Sequencing & Dependencies

```mermaid
flowchart TD
    subgraph P0["Phase 1: P0 Foundation (Native Path, Settings, Locality & MP Correctness)"]
        R1["✅ R1: Prove Native Cause-9 & Retire bDetect"]
        R2["✅ R2: Minimal XEH PreInit/PostInit, CBA Settings & HC Role"]
        R3["✅ R3: Unified Locality, Lifecycle & Cleanup Contract"]
        R4["✅ R4: Prove & Fix MP Hearing, Grenades, danger & investigate"]
        R5["✅ R5: danger.fsm Queue & Cause-9/10 Fixes"]
        R6["✅ R6: Task Registry, Cleanup & Stop Coordination"]
        R7["✅ R7: Remove Surrender/Fleeing & Active Logic Bug Sweep"]
    end

    subgraph P1["Phase 2: P1 Mechanical Decomposition & Evaluated Optimization"]
        R8["✅ R8: Mechanical Maintenance Tick Extraction"]
        R9["✅ R9: Mechanical lib/common.sqf Decomposition"]
        R10["✅ R10: Thin FSMs & Decompose bullet_incoming"]
        R11["✅ R11: Unify Throwables/Fire Tasks & Cache Weapons"]
        R12["✅ R12: Hot-Path Performance & Terrain Query Pass"]
        R13["✅ R13: MP-Safe Debug & Diagnostics Isolation"]
    end

    subgraph P2["Phase 3: P2 Hygiene, Suppress Fix & Packaging"]
        R14["R14: Dead Code, Suppress Fix & Naming Sweep"]
        R15["R15: HEMTT, config.cpp & Docs Hygiene"]
    end

    R1 --> R2
    R1 --> R5
    R2 --> R3
    R2 --> R13
    R3 --> R4
    R3 --> R6
    R3 --> R7
    R3 --> R8
    R5 --> R10
    R6 --> R9
    R6 --> R11
    R7 --> R9
    R8 --> R9
    R9 --> R12
    R9 --> R14
    R10 --> R12
    R8 --> R15
```

---

## 5. Phase 1 (P0) — Native Path, Settings, Locality Contract & MP Correctness

### R1. Prove Native Cause-9 Live & Retire `bDetect` ✅
- **Status**: **Done** (`7b69a0e`, merged to `master`) — verified with `hemtt check`, `hemtt build --no-bin`, `run_tests.py self-test`, and live `run_tests.py --hc` (7/7 passing, `Script Errors: 0`, including live near-miss `test_native_cause9.sqf`).
- **Files**: `addons/main/bdetect.sqf` *(delete)*, `addons/main/bcombat.sqf:190-255`, `addons/main/config.sqf:10-12`, `addons/main/lib/fsm.sqf:123-128`, `addons/main/lib/suppression.sqf:1-35,401`, `addons/main/lib/debug.sqf:447-484`, `config.sqf.example:16-32`, `readme.md:29-39,125`
- **Pre-removal Proof & Policy**:
  - Add a **live near-miss VR test** (spawn an enemy shooter firing past an AI target so Arma 3's engine emits real `danger.fsm` Cause 9 → `bcombat_suppression_level > 0`) *before* deleting `bDetect`, proving the native path end-to-end (not just synthetic queue calls).
  - Make the **Cause-9 distance policy explicit**: today `fsm.sqf:123` invokes `bcombat_fnc_bullet_incoming` before `bcombat_danger_max_distance` is checked. Keep Cause 9 gated by `bcombat_fnc_is_in_detail_range` (a bullet passing within meters of a unit is inherently local regardless of shooter distance) and document that policy clearly in `lib/fsm.sqf`.
- **Proposed Refactor**:
  - Delete `addons/main/bdetect.sqf` and `bdetect_fnc_benchmark` (`lib/debug.sqf:447-484`).
  - Remove `bcombat_ballistics_native_handler`, `bdetect_enable`, and all `bdetect_*` config/init/logging branches from `bcombat.sqf`, `config.sqf`, `lib/fsm.sqf`, `config.sqf.example`, and `readme.md` (with an explicit compatibility note that the legacy `bDetect` fallback is retired).
  - Simplify `bcombat_fnc_bullet_incoming` from 6 legacy `bDetect` args `[_unit, _shooter, _bullet, _bpos, _pos, _time]` to `[_unit, _shooter, _dangerPos]` (computing proximity from `_dangerPos distance _unit` and shooter distance from `_unit distance _shooter`).
- **Behavioral Impact**: Exact equivalence with the current default (`bcombat_ballistics_native_handler = true`); breaking change only for servers explicitly setting `bcombat_ballistics_native_handler = false`.
- **Tests**: Live Cause-9 near-miss test passes; `isNil "bdetect_fnc_init"` verified; zero script errors.

---

### R2. Minimal `XEH_preInit`/`XEH_postInit`, CBA Settings & HC Role Detection ✅
- **Status**: **Done** (`2196def`, merged to `master`) — verified with `hemtt check`, `hemtt build --no-bin`, `run_tests.py self-test`, and live `run_tests.py --hc` (8/8 passing, `Script Errors: 0`, including `test_settings_init.sqf` and live HC1 probe).
- **Files**: `addons/main/config.cpp:1-23`, `addons/main/XEH_preInit.sqf` *(new)*, `addons/main/XEH_postInit.sqf` *(new)*, `addons/main/config.sqf:1-289`, `addons/main/bcombat.sqf:1-285`, `config.sqf.example`
- **Problems**:
  - Server-only `\@bcombat\config.sqf` causes Server/HC/Client/JIP split-brain; `bcombat.sqf:45-190` duplicates ~60 conflicting `isNil` defaults and has `bcombat_smoke_grenades_*` copy-paste bugs (`L134-135`).
  - `isDedicated` misclassifies Headless Clients (`!isDedicated && !isServer && !hasInterface`), enabling `bcombat_debug_chat = true` on HC (`globalChat` spam), skipping HC startup RPT logs, and running unguarded `hintSilent` on headless machines.
  - `bcombat.sqf:204` (`if (!bcombat_enable) exitWith {}`) prevents runtime `false -> true` toggling; `bcombat.sqf:281` `sleep 1` creates a 1s post-init blind spot where `danger.fsm` skips bCombat.
- **Proposed Refactor**:
  - Add `"cba_main"` to `requiredAddons[]` and wire `Extended_PreInit_EventHandlers` (`XEH_preInit.sqf`) + `Extended_PostInit_EventHandlers` (`XEH_postInit.sqf`) in `config.cpp`.
  - In `XEH_preInit.sqf`: register all gameplay settings via `CBA_fnc_addSetting` (`isGlobal = 1`, keeping existing `bcombat_*` variable names, with live change callbacks such as invalidating `bcombat_degradation_cache` on `bcombat_degradation_distance` changes) and compile all `addons/main/lib/*.sqf` files unconditionally (setting `bcombat_init_done = true` deterministically before any unit `InitPost` runs).
  - Document migration & precedence clearly in `readme.md` / `config.sqf.example`: CBA Settings (`cba_settings.sqf` / Eden Addon Options) is authoritative across Server/HC/Clients/JIP; remove the duplicated `bcombat.sqf:45-190` fallback block.
  - Replace `isDedicated` with explicit role checks (`hasInterface` for chat/hints, `!hasInterface` for headless debug defaults, startup RPT role tag `SP`/`HOST`/`DEDICATED`/`HC`).
  - Keep `bcombat.sqf`'s maintenance loop launched from `XEH_postInit.sqf` (extraction of the loop body stays cleanly in R8).
- **Behavioral Impact**: Exact equivalence for default values; fixes HC/Client/JIP config sync, HC debug-chat leaks, and the 1s startup gap.
- **Tests**: Assert `bcombat_init_done` is true immediately at mission start, `bcombat_debug_chat == false` on Dedicated and HC, `bcombat_smoke_grenades_*` defaults match, and CBA settings are initialized before spawned units run `InitPost`.

---

### R3. Unified Locality, Lifecycle & Cleanup Contract (`InitPost` + `Local` + `suppression_end` + `stop_clear`) ✅
- **Status**: **Done** (`40949ab`, merged to `master`) — verified with `hemtt check`, `hemtt build --no-bin`, `run_tests.py self-test`, and live `run_tests.py --hc` (8/8 passing, `Script Errors: 0`, including expanded `test_smoke_init.sqf`, `test_suppression_fsm.sqf`, and round-trip Server ↔ HC1 ↔ Server `test_hc_locality.sqf`).
- **Files**: `addons/main/XEH_postInit.sqf`, `addons/main/bcombat.sqf:292-308`, `addons/main/lib/common.sqf:114-166,853-1014,1237-1347`, `addons/main/fsm/suppression.fsm:56-93,178-187`, `addons/main/lib/suppression.sqf:409-460`
- **Why Unified**: Initialization, locality transfer, and suppression/stop/task cleanup share one state contract (`bcombat_skill_orig`, EHs, active handles, and exit guards). Landing them together prevents half-wired handoffs.
- **Problems**:
  - `bcombat.sqf` polls `allUnits` every 3s on every machine without `local`/`alive`/`!isPlayer`/`VirtualMan_F` checks (stripping players' NVGs, failing AL commands remotely, 0–3s spawn delay).
  - Local-only `bcombat_init_done` / `bcombat_skill_orig` corrupt baselines across Server ↔ HC ↔ Zeus transfers (new owner captures suppressed skills permanently).
  - `unit_initialize` has the `bcombat_eh_hit` key typo (`L968-970`), `from 0 to N` grenade off-by-one (`L989,L999`), and hardcoded 2013 NVG classnames (`L1006-1014`).
  - `suppression.fsm` `END` never restores skills and calls strong `setUnitPos "Auto"` without guards; `spotDistance` oscillates between `suppression.sqf:428` (1s) and `bcombat.sqf:304` (3s); `captive` units keep cycling `suppression.fsm`; Zeus `remoteControlled` units are still manipulated by bCombat.
- **Explicit Ownership & Handoff Contract**:
  1. **Predicates**: Introduce `bcombat_fnc_is_ai_unit` (`[_unit] call bcombat_fnc_is_active && { !isPlayer _unit } && { isNull (remoteControlled _unit) } && { isNull (_unit getVariable ["BIS_fnc_moduleRemoteControl_owner", objNull]) }`) for *active AI control* decisions.
  2. **One-time authoritative init (`InitPost` class EH on `"CAManBase"`, excluding `"VirtualMan_F"`)**: When `local _unit && { !isPlayer _unit }` and `isNil { _unit getVariable "bcombat_initialized" }`: snapshot & publish baseline skills (`bcombat_skill_orig` via `setVariable [..., true]`), apply one-time NVG removal (`hmd _unit`) and additional grenades (`from 1 to N`), publish `bcombat_initialized = true`, then run locality-bound setup.
  3. **Old owner on locality loss (`Local` class EH when `!local _unit`)**: Cancel local script handles (`task_clear`, `stop_clear`) and clear local transient handles/vars without executing AL/EG unit mutations on the now-remote unit.
  4. **New owner on locality gain (`Local` class EH when `local _unit`)**: Apply AL settings (`enableFatigue`) and restore clean baseline skills from public `bcombat_skill_orig` via `bcombat_fnc_suppression_apply_skills`.
  5. **Exit-safe cleanup helpers (`bcombat_fnc_suppression_end` & `bcombat_fnc_stop_clear`)**:
     - `bcombat_fnc_suppression_end` restores baseline skills and `setUnitPosWeak "AUTO"` gated strictly on **`local _unit && { alive _unit } && { !isPlayer _unit }`** — intentionally **NOT** `bcombat_fnc_is_ai_unit` (which returns `false` on `bcombat_enable = false`, vehicle mount, `captive`, `fleeing`, and Zeus takeover — the exact exits that must still restore skills!).
     - `bcombat_fnc_suppression_apply_skills` composes `spotDistance = bcombat_skill_sd * visibility_multiplier * _k` (used by both `bcombat_fnc_suppression` and the maintenance tick, ending oscillation).
     - Exclude `captive _unit` and `fleeing _unit` from `suppression.fsm`.
     - Track `bcombat_fnc_stop`'s handle so `bcombat_fnc_stop_clear` terminates it cleanly on preemption or locality loss.
  6. **Class EHs for `"Hit"` / `"FiredMan"`**: Register once per class in `XEH_postInit.sqf` (eliminating per-unit EH bookkeeping and the `bcombat_eh_hit` typo; `"Hit"` short-circuits on `!local _unit`).
- **Behavioral Impact**: Preserves SP/Server AI feel; fixes HC/Zeus/JIP transfers, skill leaks, `spotDistance` flicker, mission `setUnitPos` clobbering, +1 grenade off-by-one, and 0–3s spawn delay.
- **Tests**:
  - Expand `test_smoke_init.sqf`: public `bcombat_initialized` & `bcombat_skill_orig`, exact grenade count, `VirtualMan_F` untouched.
  - Expand `test_suppression_fsm.sqf`: early exit via `bcombat_enable = false`, vehicle mount, and `setCaptive true` all restore baseline skills without errors; `spotDistance` consistent.
  - Expand `test_hc_locality.sqf`: suppress & task a unit on Server → `setGroupOwner` to `HC1` → assert `bcombat_skill_orig` intact, baseline restored on HC, old task/stop cleared → transfer back `HC1 -> Server` (`setGroupOwner 2`) → assert clean round-trip ownership and zero RPT errors.

---

### R4. Prove & Fix MP/Dedicated/HC Hearing, Grenade Detonation Alerts, `danger` & `investigate` ✅
- **Status**: **Done** (`9e60a7a`, merged to `master`) — verified with `hemtt check`, `hemtt build --no-bin`, `run_tests.py self-test`, and live `run_tests.py --hc` (9/9 passing, `Script Errors: 0`, including live `test_mp_hearing.sqf` covering `MiniGrenade` `Explode` alerts and bidirectional Server ↔ HC1 gunfire hearing).
- **Files**: `addons/main/lib/common.sqf:675-768,1021-1044,1349-1361,1449-1531,1953-2008`
- **Pre-implementation Engine Proof**:
  - Bohemia documents camera/relevance range limits for remote `FiredMan` events and notes remote-controlled units behave differently (`Fired` vs `FiredMan`). Before committing to a zero-relay hearing path, add a live `--hc` test firing an HC-owned shooter at varying distances from a Server-owned AI listener (e.g. 50 m, 300 m, 600 m) to empirically verify whether `FiredMan`/`Fired` reaches the Server reliably across the full hearing envelope — if remote events drop below hearing range, fall back cleanly to a throttled `CBA_fnc_globalEvent` (at most 1 Hz per shooter).
- **Problems**:
  - `eh_fired:688` gates hearing on `bcombat_fnc_is_active` (`local _unit`), dropping remote player/AI shots on Dedicated/HC.
  - `soundalert:1498` passes `objNull` to `bcombat_fnc_danger`, where `_unit distance objNull` (`1e+10`) always fails `< bcombat_danger_distance`.
  - `soundalert_grenade` alerts at throw origin via per-frame `waitUntil { isNull _grenade }`, and `L738` checks `typeOf _bullet == "GrenadeHand"` (missing `MiniGrenade`/modded).
  - `investigate:1972-2007` issues `doMove` without `local _x && [_x] call bcombat_fnc_is_ai_unit`.
- **Proposed Refactor**:
  - Split `eh_fired`: local-only block (`local _unit && is_active`) for throw velocity override, grenade `"Explode"` hook, and `bcombat_fire_time`; hearing block verified against the live `--hc` range test (zero-relay if engine delivers reliably at range, or throttled `CBA_fnc_globalEvent` relay if limited).
  - Replace `soundalert_grenade` polling with local `_bullet addEventHandler ["Explode", ...]` (matching `_bullet isKindOf "GrenadeHand"`) emitting `["bcombat_grenadeExploded", [_shooter, _posASL]] call CBA_fnc_globalEvent` so every machine alerts local AI at the true detonation site.
  - Fix `bcombat_fnc_danger` to skip distance check when `isNull _enemy` (or accept position/range) and guard `(group _unit) setBehaviour "COMBAT"`; guard `investigate` with `local _x && [_x] call bcombat_fnc_is_ai_unit`; replace `BIS_fnc_sortBy` with `apply`/`sort` + `distanceSqr`.
- **Behavioral Impact**: Restores Dedicated/HC hearing against players/remote AI; grenades alert at detonation; fixes dead `danger` escalation.
- **Tests**: Add `test_mp_hearing.sqf` verifying `bcombat_fnc_danger` with `objNull` escalates to `"COMBAT"` and live HC-owned shooter gunfire alerts Server-owned AI under `--hc`.

---

### R5. `danger.fsm` Queue Re-Processing, Null-Enemy Raycasts & Native Cause-9/10 Fixes ✅
- **Status**: **Done** (`6fea062`, merged to `master`) — verified with `hemtt check`, `hemtt build --no-bin`, `run_tests.py self-test`, and live `run_tests.py --hc` (9/9 passing, `Script Errors: 0`, including expanded `test_danger_queue.sqf` and `test_native_cause9.sqf`).
- **Files**: `addons/main/fsm/danger.fsm:532-637`, `addons/main/lib/fsm.sqf:81-208`
- **Problems**:
  - `check_queue__bCo` overwrites `_dangerCause.._dangerCausedBy` and clears `_queue = []`; on `Next_cause_bComb` loop-back, `:541` re-prepends and double-processes the previous cycle's top event.
  - `bcombat_fnc_process_danger_queue:93` returns `[-1, [1,1,1], 0, objNull]`, causing unconditional `is_visible` raycasts against `objNull`.
  - `:137` omits Cause `0` from the null-enemy filter; Cause `9` `spawn`s `bullet_incoming` before dedup and still flows into `_ret`; Cause `10` (`DCVehicleThreat`) is unmapped.
- **Proposed Refactor**:
  - Clear `_dangerCause = -1` after consuming the initial engine event so loop-backs process only new `_queue` entries.
  - Return `[]` when nothing is actionable; gate LOS/bearing checks behind `_dangerCause in [0,3,8] && { !isNull _dangerCausedBy } && { alive _dangerCausedBy }`.
  - Fix `:137` to `!(_cause in [0,3,8]) || { !isNull _enemy }`, call `[_unit, _enemy, _dangerPos] call bcombat_fnc_bullet_incoming` synchronously post-dedup (excluding Cause 9 from open-fire `_ret`), and map Cause `10` (`DCVehicleThreat`).
- **Behavioral Impact**: Broadly equivalent AI reaction; eliminates double-processed ticks, `objNull` raycasts, and Cause-9 scheduler races.
- **Tests**: Expand `test_danger_queue.sqf` for empty queue returning `[]`, Cause-0 `objNull` filtering, Cause-9 dedup, Cause-10 mapping, and verifying live Cause-9 near-miss does not double-apply penalties across FSM loop-back.

---

### R6. Task Registry, Cleanup Guarantees & Stop/Task Coordination ✅
- **Status**: **Done** (`a4603b9`, merged to `master`) — verified with `hemtt check`, `hemtt build --no-bin`, `run_tests.py self-test`, and live `run_tests.py --hc` (7/7 passing, `Script Errors: 0`). Implemented `bcombat_fnc_stop_clear` directly here so R3's `Local` EH can call it without overlap.
- **Files**: `addons/main/lib/task.sqf:1-491`, `addons/main/lib/common.sqf:155-166,1151-1347,1705-1891`
- **Problems**:
  - `task_clear` never restores `forceSpeed`, saved weapon (`"Throw"` lock), `bcombat_grenade_lock`/`bcombat_smoke_grenade_lock`, or `bcombat_rotating`.
  - `has_task`/`task_check_priority` ignore `scriptDone`; `task_set` runs `call compile format` and returns nothing (burning throw cooldowns on rejection); `task_fire:131` calls `disableAI "autotarget"` before validating preconditions.
  - `bcombat_fnc_stop` runs a frameless per-frame `waitUntil` that fights tasks; yielding loops in `task_*`/`lookat`/`cqb` lack `local _unit` guards across `sleep`s.
- **Proposed Refactor**:
  - Static task registry `createHashMap` (`taskId -> [runCode, cleanupCode]`) + named priority constants (`BCOMBAT_TASK_PRIO_*`), `!scriptDone` liveness check, `task_get_name` accessor, boolean return from `task_set`.
  - Invoke task cleanup in `task_clear` (calling `stop_clear` from R3 when preempting) and self-clear on normal exit only if handle matches `_thisScript && alive _unit && local _unit`.
  - Throttle `bcombat_fnc_stop`'s `waitUntil` (`sleep 0.25`), guard all yielding loops with `local _unit && alive _unit`, and validate `task_fire` preconditions before `disableAI`.
- **Behavioral Impact**: Eliminates stuck speed/weapon/rotation/grenade states, stop-vs-task conflicts, premature cooldown burn, and frameless per-frame polling.
- **Tests**: Expand `test_tasks.sqf` to verify `task_set` boolean return, `!scriptDone` detection, and `task_clear` restoring `forceSpeed -1` / locks / weapon state.

---

### R7. Remove Surrender & Custom Fleeing + Active Logic Bug Sweep ✅
- **Status**: **Done** (`7fbf20f`, merged to `master`) — verified with `hemtt check`, `hemtt build --no-bin`, `run_tests.py self-test`, and live `run_tests.py --hc` (8/8 passing, `Script Errors: 0`).
- **Files**: `addons/main/lib/suppression.sqf:237-265,425-528,554-607`, `addons/main/bcombat.sqf:218-231,358`, `addons/main/config.sqf:229-244`, `addons/main/lib/common.sqf:334-345,593,770-795,883,1103-1235,1598-1605`, `addons/main/lib/debug.sqf:60`, `config.sqf.example`, `readme.md`
- **Problems**:
  - **Out-of-scope surrender & custom fleeing**: `bcombat_surrender` splits groups (`joinSilent grpNull`), sets `captive true` (breaking side triggers, ACE Captives, and Antistasi POW/garrison tracking), strips weapons into untracked EL `GroundWeaponHolder`s, permanently disables AI (`ANIM`/`FSM`/`TARGET`/`AUTOTARGET`), and has been silently broken against players since 2014 (`L256` inverted shooter suppression check). `bcombat_fnc_unit_handle_fleeing` is commented-out dead code with the same group-splitting hazards, while `bcombat.sqf:231` unconditionally forces `_unit allowFleeing 0` every tick (overriding mission morale settings), `suppression.sqf:441-446` overrides `forceSpeed`/`doWatch` on fleeing units, and `suppression.sqf:425-439` dynamically tanks `skill "courage"` to `0.05` (which in modern Arma 3 would trigger hair-trigger vanilla fleeing and compounded engine suppression once `allowFleeing 0` is removed).
  - **Active bugs**: `reveal:1602` checks `combatMode` instead of `behaviour`; `is_enemy:339` returns `true` for `objNull` (causing `eh_hit` to dispatch `task_fire` against `objNull`); `grenade_throwable:593` uses `getPosATL` instead of `getPosASL` for `_hdiff`; div-by-zero in `bcombat.sqf:358` & `suppression.sqf:82`; locality/nil hazards in `fast_move`, `move_team`, `stop`, `stance_set`; leaked locals across 15+ functions.
- **Proposed Refactor**:
  - Remove `bcombat_surrender`, the surrender trigger block in `bcombat_fnc_bullet_incoming`, `bcombat_fnc_unit_handle_fleeing`, the commented fleeing block and unconditional `_unit allowFleeing 0` in `bcombat.sqf`, the `bcombat_allow_surrender` / `bcombat_allow_fleeing` CBA settings (plus `config.sqf.example` / `readme.md` mentions), and `bcombat_stats_surrender` in `lib/debug.sqf`.
  - Remove dynamic `skill "courage"` reduction (`bcombat_skill_cr`) and the `if (fleeing _unit)` `forceSpeed`/`doWatch` mutation from `bcombat_fnc_suppression`, leaving `courage` and `allowFleeing` entirely to mission/engine control while retaining all read-only `!(fleeing _unit)` and `!(captive _unit)` guards so bCombat yields cleanly when a unit flees or is made captive externally.
  - Fix all concrete active bugs above and enforce `params` + `private _var` across touched functions.
- **Behavioral Impact**: Eliminates mission/ACE/Antistasi conflicts from surrender, forced `allowFleeing 0`, and dynamic `courage` tanking; stops `objNull` fire tasks; fixes slope grenades and `behaviour`/`combatMode` mismatch; eliminates leaked locals.
- **Tests**: Assert `bcombat_surrender` and `bcombat_fnc_unit_handle_fleeing` are `nil`, suppression leaves `skill "courage"` and mission `allowFleeing` untouched, bCombat yields on `captive`/`fleeing` units, and `is_enemy` returns `false` for `objNull`.

---

## 6. Phase 2 (P1) — Mechanical Decomposition & Evaluated Optimization

### R8. Mechanical Maintenance Tick Extraction (`lib/maintenance.sqf`) *(Option B)* ✅
- **Status**: **Done** (`ecac4bd`, merged to `master`) — verified with `hemtt check`, `hemtt build --no-bin`, `run_tests.py self-test`, and live `run_tests.py --hc` (9/9 passing, `Script Errors: 0`).
- **Files**: `addons/main/bcombat.sqf:279-535`, `addons/main/lib/maintenance.sqf` *(new)*, `addons/main/XEH_preInit.sqf`, `addons/main/XEH_postInit.sqf`
- **Proposed Refactor** *(strictly mechanical — no behavior-changing query swaps)*:
  - Extract the 255-line inline maintenance loop out of `bcombat.sqf` into cohesive, `params`/`private`-scoped helpers in `lib/maintenance.sqf` (`fnc_maintenance_tick` iterating `allUnits select { local _x }`, `fnc_unstuck_unit`, `fnc_try_chase_target`, `fnc_update_leader_attack`, `fnc_try_cqb_radar`, `fnc_try_combat_actions`), removing `bcombat.sqf` once empty.
  - Fix only pure defects: guard `local (group _unit)` on `setSpeedMode "FULL"`, remove unused `_dist`/`_prec` before `!isNull _target` (`L430-433`), remove unreachable `isPlayer (leader _unit)` (`L515`), and gate `cqb` thread spawn on `is_in_detail_range` so no-op threads aren't spawned.
  - Keep the tick ungated by `is_in_detail_range` and keep `nearestObjects [_unit, ["house"], 75]` unchanged here (evaluated separately in R12 so mission-placed buildings aren't silently affected).
- **Behavioral Impact**: Pure structural extraction + dead-code cleanup.
- **Tests**: Full `--hc` suite green with zero script errors.

---

### R9. Mechanical Decomposition of `lib/common.sqf` into `lib/*.sqf` Domain Modules *(Option B)* ✅
- **Status**: **Done** (`5fc05c7`, merged to `master`) — verified with `hemtt check` (19 SQF files compiled, zero new warnings), `hemtt build --no-bin`, `run_tests.py self-test`, and live `run_tests.py --hc` (9/9 passing, `Script Errors: 0`).
- **Files**: `addons/main/lib/common.sqf:1-2008`, `addons/main/XEH_preInit.sqf`
- **Proposed Refactor** *(strictly mechanical, zero behavior change)*:
  Split `common.sqf` incrementally into cohesive `addons/main/lib/*.sqf` modules (keeping `bcombat_fnc_*` names):
  1. `lib/predicates.sqf` — Player LOD (`8465095`), `is_active`, `is_ai_unit`, `in_player_group`, `is_enemy`, `is_friendly`, `in_formation`, `is_on_foot`.
  2. `lib/geometry.sqf` — LOS (`is_visible*`), bearings (`relativeDirTo*`), `speed`, perception (`knprec`, `visibility_multiplier`, `reveal`), `random_pos`.
  3. `lib/weapons.sqf` — Weapon/silencer/MG/range/throwable-muzzle queries.
  4. `lib/unit.sqf` — `onUnitInitPost`, `onUnitLocal`, `unit_skill_set`, `set_min_group_skill`, `remove_nvg`.
  5. `lib/cover.sqf` — `building_position`, `find_cover_pos`, encapsulated group blacklist (`cover_blacklist_add`/`has`/`purge`, lazy-purging on read/add).
  6. `lib/movement.sqf` — `stance_get`, `fall_into_formation`, `fast_move`, `move_team`, `lookat`, `stop`/`stop_clear`/`is_stopped`, waypoint/destination queries.
  7. `lib/hearing.sqf` — `danger`, `soundalert`, explosion-based grenade alert, `investigate`.
  8. `lib/grenades.sqf` — `grenade_throwable`, throwable handlers, velocity override helper.
  9. `lib/cqb.sqf` — `cqb`, `targets`.
  10. `lib/event_handlers.sqf` — `eh_fired`, `eh_hit`, `eh_local`.
  *(Move `stance_set` → `lib/suppression.sqf` alongside its sole caller.)*
- **Behavioral Impact**: Pure structural decomposition.
- **Tests**: Full `--hc` suite green after each split PR.

---

### R10. Thin FSMs (`danger.fsm` & `suppression.fsm`) & Decompose `bcombat_fnc_bullet_incoming` ✅
- **Status**: **Done** (`3ccd8e6`, merged to `master`) — verified with `hemtt check` (both `FNL` warnings and all `help` hints in `fsm.sqf`/`suppression.sqf`/`maintenance.sqf` cleared), `hemtt build --no-bin`, `run_tests.py self-test`, and live `run_tests.py --hc` (9/9 passing, `Script Errors: 0`, including multi-event accumulation, event priority, and `IDLE` cooldown stability checks).
- **Files**: `addons/main/fsm/danger.fsm:104-638`, `addons/main/fsm/suppression.fsm:37-266`, `addons/main/lib/fsm.sqf:2-208`, `addons/main/lib/suppression.sqf:1-406`
- **Proposed Refactor**:
  - Reduce `danger.fsm` `check_queue__bCo` to `[_this, _q] call bcombat_fnc_danger_handle_queue;`, remove 5 dead empty vanilla states, fix `Signal_enemy` and `Stop_to_fire` (`forceSpeed -1` / exit on death or vehicle mount).
  - Reduce `suppression.fsm` to a single lazy `bcombat_fnc_suppression_can_run` exit guard + `bcombat_fnc_suppression_step` + `bcombat_fnc_suppression_end`, split recovery (`_level > 0`) from stance-timeout refresh (eliminating ~95% of idle cooldown raycasts), guard rifle prone dive with `currentWeapon _unit == primaryWeapon _unit`, and fix deterministic penalty accumulation + event priority in `bcombat_fnc_fsm_trigger`.
  - Extract `bcombat_fnc_is_command_busy` (shared across `suppression.sqf` and `danger.fsm`) and decompose `bullet_incoming` into cohesive helpers (`calc_bullet_penalty` — dropping dead `L62-65` first-contact branch — `react_safe_ambush`, `react_smoke`, `react_cover`, `react_return_fire`, `react_watch_six`), fixing group-locality guards and Watch-My-Six (`bcombat_fnc_speed`, `bcombat_fire_back_group_max_enemy_distance`, `bcombat_return_fire_checktime`).
- **Behavioral Impact**: Preserves current balance (dead ambush bonus dropped); cleaner deterministic suppression and fixed Watch-My-Six/rifle-dive/fallback bugs.
- **Tests**: Expand `test_suppression_fsm.sqf` for multi-event accumulation and idle cooldown stability; full `--hc` suite green.

---

### R11. Collapse Duplicated Throwable & Fire-Task Branches + Weapon/Config Caching ✅
- **Status**: **Done** (`40fa618`..`d7bf9ed`, merged to `master`) — verified with `hemtt check`, `hemtt build --no-bin`, `run_tests.py self-test`, and live `run_tests.py --hc` (9/9 passing, `Script Errors: 0`, including cached optic-aware weapon range/MG/Apex suppressor, dynamic `MiniGrenade`/`SmokeShellRed`/`Chemlight` exclusion, `hmd` NVG, and behavioral optic `maxRange` engagement gating).
- **Files**: `addons/main/lib/task.sqf`, `addons/main/lib/weapons.sqf`, `addons/main/lib/grenades.sqf`, `addons/main/lib/geometry.sqf`, `addons/main/lib/event_handlers.sqf`
- **Proposed Refactor**:
  - Unify frag/smoke throw tasks into `bcombat_fnc_task_throw` + single `bcombat_throw_override` tuple, dynamically resolving throwable muzzles from `CfgWeapons >> "Throw" >> "muzzles"` + unit magazines; check cooldowns before `grenade_throwable` and only write timestamps when `task_set` returns `true`.
  - Collapse `task_fire` mode 1/2 branches (`private _maxSpeed = [3, 3.5] select (_mode == 2);`).
  - Add lazy `createHashMap` caches (`bcombat_cache_mgun`, `bcombat_cache_weapon_range`, `bcombat_cache_silencer`), detect suppressors via `weaponAccessories` + `soundTypeIndex`/`audibleFire` config, derive weapon range from `CfgWeapons >> _weapon >> "modes"`, and use `hmd _unit != ""` in `visibility_multiplier`.
- **Behavioral Impact**: Vanilla-equivalent behavior with full DLC/mod compatibility (suppressors, NVGs, MiniGrenades, colored smokes, custom firemodes) and faster hot paths.
- **Tests**: Assert cached weapon queries return consistent values and `hmd` NVG detection works.

---

### R12. Hot-Path Performance & Terrain Query Pass (Cover, Urban Threshold, Predicates, LOS, CQB) ✅
- **Status**: **Done** (`0602113`, on `refactor_r12`) — verified with `hemtt check` (`warning[L-S18]` and all `help` hints in touched files cleared), `hemtt build --no-bin`, `run_tests.py self-test`, and live `run_tests.py --hc` (10/10 passing, `Script Errors: 0`, including `test_cover_geometry.sqf` covering script-placed `Land_Cargo_House_V1_F` cover/urban detection, cover blacklist filtering, `getRelDir`, visibility raycasts, and `nearEntities` CQB targets).
- **Files**: `addons/main/lib/cover.sqf`, `addons/main/lib/maintenance.sqf`, `addons/main/lib/predicates.sqf`, `addons/main/lib/geometry.sqf`, `addons/main/lib/cqb.sqf`, `addons/main/lib/fsm.sqf`
- **Proposed Refactor**:
  - **Cover & urban building queries (behavior-evaluated)**: Fix `find_cover_pos`'s broken array subtractions (`nearTargets`/`_blacklist` subtracted from objects), use `_building buildingPos -1` + `distanceSqr`, and evaluate `nearestTerrainObjects` vs `nearObjects ["House", ...]` carefully — note `nearestTerrainObjects` omits Eden/Zeus-placed buildings (e.g., Antistasi outposts), so either combine `nearestTerrainObjects` + `nearObjects ["House", ...]` or keep `nearObjects ["House", 75]` for urban threshold after testing on a real map with editor-placed structures.
  - Compute `nearTargets 500` lazily in `process_danger_queue` only when Cause `0` is present.
  - Reorder fast checks in `is_active` + `side _unit != civilian`, switch to `getRelDir`, `vectorMagnitude`, `nearEntities`, cached `eyePos`/`aimPos` + `distanceSqr`, and hoist loop-invariant checks in `targets`/`cqb`.
  - Remove unused `bcombat_fnc_speed` and `bcombat_fnc_is_alive`, the test-only `bcombat_fnc_cover_blacklist_has`, and the `bcombat_is_targetable` and `bcombat_fnc_blacklist_purge` wrappers. Call `bcombat_is_on_foot` and `bcombat_fnc_cover_blacklist_purge` directly.
- **Behavioral Impact**: Functionally equivalent (with explicit check on editor-placed buildings), substantial CPU savings in dense firefights.
- **Tests**: Full `--hc` suite green + explicit VR test verifying editor/script-placed `"House"` objects still register in cover/urban detection, blacklisted positions are skipped, and `relativeDirTo*` returns the expected bearings.

---

### R13. MP-Safe Debug, Telemetry & Diagnostics Isolation (`lib/debug.sqf`) ✅
- **Status**: **Done** (`0689864`, merged to `master`) — verified with `hemtt check` (zero warnings in `lib/debug.sqf`), `hemtt build --no-bin`, `run_tests.py self-test`, and live `run_tests.py --hc` (9/9 passing, `Script Errors: 0`, including Dedicated + HC1 `bcombat_stats` HashMap and lazy-gating checks).
- **Files**: `addons/main/lib/debug.sqf:1-446`, `addons/main/XEH_postInit.sqf`
- **Proposed Refactor**:
  - Delete `bcombat_fnc_is_active = {true};` from `bcombat_fnc_fps` (`debug.sqf:425`).
  - Switch `bcombat_fnc_debug` to `diag_log` + `if (hasInterface) then { systemChat ... }` with lazy level gating.
  - Replace `player`-attached stats with a `missionNamespace` `createHashMap` (`bcombat_stats`) guarded by `bcombat_diagnostic_overlays`.
  - Replace global debug spheres/markers & per-unit threads with a single `hasInterface`-only `Draw3D` MissionEH + `*Local` markers.
- **Behavioral Impact**: Zero AI behavior change; makes debug/dev tools safe on Dedicated/HC/MP.
- **Tests**: Verify `bcombat_fnc_increment_player_stat` / `bcombat_stats` works on Dedicated/HC without `player` errors.

---

## 7. Phase 3 (P2) — Dead Code, Suppress Fix & Packaging Hygiene

### R14. Dead Code Removal, `bcombat_fnc_suppress` Fix & Naming Sweep ✅
- **Status**: **Done** (`c5f7828`, merged to `master`) — removed `lib/misc.sqf` / damage handlers / unused globals, updated `bcombat_fnc_suppress` (per-unit `combatMode`, safe `doTarget` + `suppressFor`, busy-command check), normalized `bcombat_fnc_*` naming, and verified with HEMTT + full `--hc` suite.
- **Files**: `addons/main/lib/misc.sqf` *(delete)*, `addons/main/lib/event_handlers.sqf`, `addons/main/lib/suppression.sqf`, `addons/main/XEH_preInit.sqf`
- **Proposed Refactor**:
  - Delete `lib/misc.sqf`, `eh_handledamage`, `eh_killed`, `bcombat_damage_multiplier`, `bcombat_allow_friendly_capped_damage`, `bcombat_friendly_fire_max_damage`, `set_firemode`, and unused write-only vars (`bcombat_skill_sh`/`st`/`cm`, `bcombat_formleader`, `bcombat_grenade_h`).
  - Update `bcombat_fnc_suppress` to issue `doSuppressiveFire (getPosASL _enemy)` (or ensure target assignment) and align `combatMode _unit`.
  - Normalize naming to `bcombat_fnc_*` (keeping compat aliases per Section 1 #8), sweep `params` / `private _var` / `pushBack` / `findIf`, and remove `WEST`-only debug bias in `fsm.sqf:40`.
- **Behavioral Impact**: Removes incompatible damage handlers and dead code; fixes `bcombat_fnc_suppress`.
- **Tests**: Verify `bcombat_fnc_suppress` issues suppressive fire cleanly and legacy helper compat aliases resolve as expected.

---

### R15. HEMTT, `config.cpp`, `.gitignore` & Docs Hygiene ✅
- **Status**: **Done** (`refactor_r15`) — centralized version via `script_version.hpp` / `script_mod.hpp` and bumped to `1.19` (`1.19.0`), fixed `config.cpp` `author` and `class Man;`, updated `.gitignore`, resolved all HEMTT `L-S17`/`L-S13` diagnostics, stripped roadmap stage comments across code/tests, modernized `readme.md` / `features.txt` / `mod.cpp`, and added `v1.19` release notes in `changelog.txt`.
- **Files**: `addons/main/config.cpp`, `.hemtt/project.toml`, `.gitignore`, `mod.cpp`, `readme.md`
- **Proposed Refactor**:
  - Fix deprecated `author[] = {"fabrizio_T"};` string syntax and `class Man;` forward declaration in `config.cpp`.
  - Centralize version macros via HEMTT/`script_version.hpp`.
  - Add `*.hemttprivatekey` and `*.biprivatekey` to `.gitignore` (clearing recurring `hemtt check` warnings).
  - Bring `mod.cpp` and `readme.md` fully in line with modern MP/HC/HEMTT/native/CBA Settings usage.
- **Behavioral Impact**: Exact equivalence with zero HEMTT warnings.
- **Tests**: `hemtt check` with zero warnings + full `--hc` suite green + Manual Release Matrix sign-off.
