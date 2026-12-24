# bCombat Next-Generation Tactical AI Audit & Roadmap

> **Historical tactical roadmap.** The [project charter](../AGENTS.md#1-charter-what-bcombat-is-and-is-not) carries the scope forward. Use the [decision roadmap](decision_roadmap.md) for current priorities.

> **Baseline**: Audited against `v1.19` (`3a3d831`, post-[`refactor_roadmap.md`](./refactor_roadmap.md) completion). With MP/HC locality contracts, CBA Settings, modular `addons/main/lib/*.sqf` domains, thin FSM wrappers, and the Dockerized Dedicated + HC VR test harness in place, bCombat is ready to evolve from a stabilized 2014 port into a modern, decisive, mission-friendly **individual infantry tactical AI** for Arma 3 (`2.22+`).
>
> **Progress**: **Phase 1 (`T1`–`T3`)**, **Phase 2 (`T4`–`T6` + player-led micro-cover)**, **`T7`**, **`T8`**, and **`T9`** are **Complete** (verified 20/20 passing on Dedicated Server + Headless Client with zero RPT errors). Remaining phases: **Phase 3 (`T10`)** and **Phase 4 (`T11`–`T12`)**.

---

## 1. Design Charter, Core Pillars & Anti-Goals

Every behavioral change and architectural simplification in this roadmap is governed by four principles:

### 1.1 Focus on the Individual Soldier
bCombat's remit is **individual infantry tactical behavior** on foot:
- **Firing**: target acquisition, return fire, line-of-fire (LOF) safety, optic/weapon-appropriate engagement, and purposeful suppressive fire.
- **Cover**: directional, threat-aware cover selection, hard-cover vs. soft-concealment distinction, and cover-aware posture/peeking.
- **Suppression & Morale**: realistic reaction to close ballistic fire, flanks, ambushes, and casualties, with cover-sensitive recovery.
- **Micro-Movement**: decisive combat pauses, crisp cover bounds, CQB responsiveness, and clean return to formation/mission orders once an immediate engagement action ends.

Group-level emergent behavior (such as fire-and-maneuver when one soldier is pinned/smoking while an unsuppressed squadmate with clear LOF returns fire) is a **welcome byproduct of smart individual decisions**, not a top-down squad choreography system.

### 1.2 Mission Tangentiality (Minimize Conflict with Missions)
bCombat should operate **tangentially** to mission scripts, Eden Editor attributes, Zeus, and large dynamic frameworks (Antistasi, Liberation, campaigns, custom COOPs):
- Respect engine AI feature locks (`checkAIFeature "PATH"`, `"MOVE"`, `"AUTOCOMBAT"`, `"COVER"`, `"SUPPRESSION"`).
- Respect mission waypoint semantics (`HOLD`, `GUARD`, `SENTRY`, `GET IN`, `LOITER`, scripted `doStop` garrisons) rather than pulling defenders off posts.
- Preserve mission-configured group settings (`speedMode`, `enableAttack`, per-subskill ratios, `allowFleeing`, `combatMode`).

### 1.3 Behavioral Intelligence Over Artificial Cheats
Tactical problems should be solved by making the soldier's decision-making smarter, never by overriding game rules or cheating with omniscient state:
- Prevent friendly fire by checking **muzzle-to-target friendly clearance** before firing or suppressing — not by capping `HandleDamage`.
- Evaluate cover and fire against the unit's **perceived threat state** (`targetKnowledge` / `getHideFrom` / incoming-bullet bearing) — never ground-truth coordinates of unspotted shooters.
- Respect **visual concealment** (smoke screens, foliage, darkness) consistently across both engine AI and bCombat's scripted raycasts.

### 1.4 Explicit Anti-Goals (Out of Scope)
To prevent feature sprawl and mission interference, bCombat will **not** implement:
- Vehicle piloting, crew/turret AI, or autonomous vehicle mounting/dismounting.
- Static weapon mounting, backpack weapon assembly, mortar/artillery deployment, or drone/support call-ins.
- Squad-level operational planners, synthetic waypoint creation/modification, autonomous squad-splitting/flanking waypoints, or building-garrison assignment scripts.
- Custom damage handlers, custom medical/revive logic, custom captive/surrender states, or forced group fleeing overrides.

### 1.5 Locked-In Scoping & Experimentation Decisions
1. **Group Speed & `enableAttack` Policy (`T1` — Done)**: Removed `_grp setSpeedMode "FULL"` and all urban `enableAttack` overrides (`bcombat_allow_urban_attack_control`, `bcombat_fnc_update_leader_attack`, and the 4-building check) completely so mission/waypoint speeds and group attack orders are never overwritten.
2. **Waypoint-Guarded Target & Chase (`T2` — Done)**: Keep `bcombat_allow_targeting` enabled by default (`[100, 250]`), strictly guarded by `bcombat_fnc_can_reposition` and active waypoint bounds (protecting `HOLD`/`SENTRY`/`GUARD` and non-combat waypoints like `GET IN`/`LOAD`/`UNLOAD`). For AI-led groups with no active waypoint, permit investigation (`bcombat_investigate_max_distance`, default `250m`) and pursuit (`bcombat_waypointless_chase_radius`, default `500m`) under one default-on CBA toggle (`bcombat_allow_waypointless_chase`). When a formation leader pursues a lost contact, free formation followers accompany them via `doFollow`.
3. **Pure-SQF Suppression State (`T3` — Done)**: Retired `addons/main/fsm/suppression.fsm` in favor of pure unscheduled SQF (`lib/suppression.sqf` + CBA Per-Frame Handler), leaving `danger.fsm` as the sole engine `.fsm` file and eliminating FSM/SQF race conditions and split state variables.
4. **Safe Building Cover Enabled by Default (`T5` — Done)**: Enabled `bcombat_cover_radius_building` by default (`25m`) alongside occlusion-scored, floor-aware, multi-unit safe building cover selection (`bcombat_cover_radius = [40, 25]`).
5. **Experimental Friendly LOF Safety & Micro-Sidestep (`T7`)**: Keeps friendly Line-of-Fire safety (`bcombat_allow_lof_safety = false`) and the `~2m` lateral sidestep (`bcombat_allow_lof_sidestep = false`) behind opt-in experimental CBA settings while simplifying and tuning LOF detection performance/sensitivity before enabling by default.
6. **Player-Led Squad Micro-Cover *(Done)* & Engage-at-Will *(Deferred)*:** Enabled individual cover for player-led subordinates (`bcombat_allow_player_group_cover = true`), sharing the exact same `bcombat_cover_radius` and cohesion limit as AI squads (including while executing `"ATTACK"` / `"ATTACKFIRE"` / `"FIRE"` under Engage at Will) while strictly honoring explicit player `STOP`, `Move`, busy orders (`GET IN`/`HEAL`/etc.), and `1-1` Return to Formation cancellations. Autonomous chase/pursuit (`try_chase_target`) remains AI-led only.

---

## 2. Codebase Investigation & Behavioral Audit (`v1.19`)

A line-by-line audit of `addons/main/` reveals why bCombat `v1.19` is structurally clean after the Phase 1–3 refactor, yet still exhibits legacy 2013–2014 behavioral quirks, occasional AI indecisiveness, cover pathologies, and subtle mission conflicts.

### 2.1 Control-Loop Friction & Sources of AI Indecisiveness

Today, a single soldier can be simultaneously manipulated by **five separate control loops** without a unified per-unit tactical state:
1. `danger.fsm` → `bcombat_fnc_danger_handle_queue` / `bcombat_fnc_bullet_incoming` (`addons/main/lib/fsm.sqf`, `addons/main/lib/suppression.sqf`)
2. `suppression.fsm` → `bcombat_fnc_suppression_step` / `stance_set` (`addons/main/lib/suppression.sqf`)
3. Per-unit task thread → `bcombat_fnc_task_fire` / `task_move_to_cover` / `task_throw` (`addons/main/lib/task.sqf`)
4. Per-unit stop thread → `bcombat_fnc_stop_loop` (`addons/main/lib/movement.sqf`)
5. Periodic maintenance & CQB threads → `bcombat_fnc_maintenance_tick` (`addons/main/lib/maintenance.sqf`) and `bcombat_fnc_cqb` (`addons/main/lib/cqb.sqf`)

Tracing their interactions exposes five concrete causes of indecisiveness and animation/facing thrash:

| Issue | Exact Location | Mechanical Cause & Observable Symptom |
| --- | --- | --- |
| **1. `task_fire` (2s) vs. `stop_loop` (3–50s) + `doFollow` tug-of-war** | `lib/task.sqf:146-148, 201, 245-250`<br>`lib/movement.sqf:262-281` | `task_fire` spawns `bcombat_fnc_stop` (`forceSpeed 0` for `3–10s` rifle / `10–50s` MG, plus `doStop` if overwatch), then exits after a fixed **2.0s** window and runs `task_fire_cleanup`, which calls `_unit doFollow (formationLeader _unit)`. Calling `doFollow` cancels `doStop` overwatch and turns the unit toward its leader while `stop_loop` still holds `forceSpeed 0`! Moments later `danger.fsm` or `cqb` re-fires `task_fire`, whipping the unit back toward the enemy in a 2s loop. |
| **2. Same-target priority preemption churn** | `lib/task.sqf:1-6, 124-128` | Priorities escalate across `fire_normal (1)` → `watch_six (2)` → `return_fire (10)` → `hit_return_fire (11)`. If a unit already firing at Enemy A (`prio 1`) takes a near-miss from Enemy A (`prio 10`) and then a graze (`prio 11`), `task_set` **terminates** `task_fire`, runs `task_clear` → `stop_clear` (briefly unpinning `forceSpeed -1` and restoring `AUTOTARGET`), sleeps, and restarts `task_fire` from scratch against the exact same enemy. |
| **3. Prone-dive before sprint-to-cover race** | `lib/suppression.sqf:316-335, 394-410, 620` | In `bcombat_fnc_bullet_incoming`, `bcombat_fnc_fsm_trigger` runs *before* `bcombat_fnc_react_cover`. On event `1`, `suppression_step` executes `_unit playMoveNow "AmovPpneMstpSrasWrflDnon"` (hard prone dive) and locks `_timeoutStanceWait = time + 3` *before* `react_cover` sets `task_move_to_cover`. Even though `stance_set` has a `"Up"` rule for `task_move_to_cover` (`L620`), the unit belly-flops in the open and crawls on the ground for up to 3 seconds before standing up to sprint. |
| **4. Post-cover permanent `doStop` stranding** | `lib/task.sqf:151-155, 325`<br>`lib/movement.sqf:28-51, 64` | `task_move_to_cover` calls `doStop _unit` (`L325`) and `moveTo _pos`, but `task_move_to_cover_cleanup` (`L151-155`) never restores formation following (`doFollow`). With `bcombat_allow_tightened_formation = false` by default (`config.sqf:747`), `fast_move` gated on `currentCommand == "MOVE"`, and `unstuck_unit` gated on `_unit == formLeader _unit`, squadmates who move to cover can remain stranded in `STOP` state indefinitely after their squad advances. |
| **5. `fast_move` 3s random-offset zig-zag** | `lib/movement.sqf:84-103` | Every 3s in `COMBAT`, if a moving subordinate's speed dips below `3.5 m/s` (which happens routinely while crouched under suppression or climbing slopes), `fast_move` picks a brand-new `[_expos, 15] call bcombat_fnc_random_pos`, calls `doStop`, wipes `doWatch objNull`, and issues a fresh `doMove` — causing path recalculation jitter and target amnesia. |

Additionally, `bcombat_fnc_task_throw` (`lib/task.sqf:388-415`) steps `setDir` in a scripted `0.03s` loop (`bcombat_fnc_lookat`) and then holds `forceSpeed 0` with `TARGET`/`AUTOTARGET`/`FSM` disabled for a hardcoded **`2.5s`** after `forceWeaponFire`, leaving soldiers frozen in CQB long after the grenade has left their hand.

---

### 2.2 Cover System Audit (`lib/cover.sqf`, `lib/suppression.sqf`, `lib/task.sqf`)

Cover selection is currently bCombat's largest gap between intent and execution:

1. **Center-of-Mass Destinations (`getPosATL _x`)**:
   - For all non-building cover (`cover.sqf:86`), `bcombat_fnc_find_cover_pos` returns `_r = getPosATL _x` — the **center of the object**.
   - Solid rocks, boulders, walls, and thick trees block the unit from reaching `< 2m` (`task.sqf:336`) and cause the soldier to stop on whichever face they approached from. If the soldier starts between the shooter and a wall, moving to `getPosATL _x` places them on the **exposed front face** of the wall with cover behind their back.
2. **Zero Threat-Direction or Occlusion Evaluation**:
   - `bcombat_fnc_find_cover_pos` receives `_enemy` (`cover.sqf:33`) and **never uses it** for terrain objects (`L70-97`).
   - It neither projects a leeward (away-from-threat) standoff point nor verifies raycast occlusion (`lineIntersectsSurfaces`), nor penalizes candidate objects that force the soldier to sprint *closer* to the shooter across open ground.
3. **Counter-Productive Object & Bounding-Box Filters (`cover.sqf:52, 78-85`)**:
   - **Walls rejected by aspect ratio**: `_max / _min < 3.5` (`L84`) rejects virtually every stone wall, concrete barrier, fence, and hedgerow segment in Arma 3 (where length-to-width ratios are typically `6:1` to `25:1`), despite `"WALL"` and `"FENCE"` being requested on `L52`.
   - **Crouch-height hard cover rejected**: `_dz > 1.5` (`L80`) rejects `0.8–1.4m` boulders, low stone walls, sandbags, and jersey barriers — ideal infantry firing cover.
   - **Bushes prioritized equally with hard cover**: `nearestTerrainObjects` (`L52`) sorts nearest-first and `breakTo`s on the first match (`L94`). A soldier `6m` from a `"BUSH"` (zero ballistic protection) and `9m` from a `"ROCK"` always sprints into the center of the bush.
   - **Early-abort `< 5m` bug (`cover.sqf:63-65, 88-90`)**: Because `scopeName "bcombat_fnc_find_cover_pos_loop"` sits *outside* the `forEach _objects` loop (`L55`), if the closest matching tree or bush is within `5m` (`distanceSqr < 25`) — even if the unit is standing on its exposed side — `breakTo` immediately aborts the **entire** search and returns `nil` instead of checking the next object!
   - **Blind to placed cover & terrain defilade**: `nearestTerrainObjects` ignores Eden/Zeus/mission-placed cover (`Land_HBarrier_*`, `Land_BagFence_*`, `Land_CncBarrier_*`, wrecks), and object-only queries ignore terrain micro-relief (reverse slopes, ditches, craters) when caught in open terrain.
4. **Building Cover Flaws (`cover.sqf:6-28, 59-69`)**:
   - `bcombat_fnc_building_position` (`L20-21`) selects the `buildingPos` **closest to `_enemy`** (`_distSqr < _bestDistSqr`), sending suppressed units to front-facing windows/balconies directly exposed to incoming fire (and degenerating when `isNull _enemy`).
   - Blacklist filtering (`L62`) happens *after* `building_position` returns a single slot: once one soldier blacklists that slot, `building_position` keeps returning the same slot for every squadmate and `find_cover_pos` skips the entire building regardless of how many free interior positions remain.
   - String-exact blacklisting (`str _r`, `L148`) breaks once cover positions become continuous directional standoff coordinates rather than discrete object origins.

---

### 2.3 Firing, Friendly LOF Safety, Visibility & Throwables Audit

1. **Zero Friendly Line-of-Fire (LOF) Clearance**:
   - Neither `danger_handle_queue` (`fsm.sqf:260-294`), `react_return_fire` (`suppression.sqf:175-211`), `react_watch_six` (`suppression.sqf:252-259`), `cqb` (`cqb.sqf:66-78`), `task_fire` (`task.sqf:252-270`), nor `bcombat_fnc_suppress` (`suppression.sqf:578-598`) checks whether a friendly unit stands in the firing corridor between shooter and target.
   - Because `task_fire` disables `"AUTOTARGET"` and forces `doFire` / `suppressFor` (especially from trailing units via `watch_six` and `stop_overwatch`), trailing soldiers can fire directly into advancing squadmates.
2. **Smoke Screens & Foliage Are Transparent to `bcombat_fnc_is_visible` (`lib/geometry.sqf:11-46`)**:
   - `bcombat_fnc_is_visible`, `is_visible_head`, and `is_visible_simple` rely on `terrainIntersectASL` + `lineIntersects`.
   - In Arma 3, `lineIntersects` tests the `FIRE` geometry LOD, which **completely ignores `SmokeShell` particle clouds and most bush/canopy `VIEW` occlusion**.
   - As a result, a unit can pop a defensive smoke grenade, and bCombat's own `reveal`, `cqb`, and `danger_handle_queue` routines still see straight through the smoke (`_visible == true`), immediately calling `_unit reveal [_enemy, 4]` and `_unit doFire _enemy`!
3. **Dead Cause 0 (`DCEnemyDetected`) in `bcombat_fnc_process_danger_queue` (`lib/fsm.sqf:175`)**:
   - Line 175 filters Cause 0 with: `_cause != 0 || { if (isNil "_targets") then { _targets = _unit nearTargets 500; }; _targets isEqualTo [] }`.
   - `nearTargets 500` includes **friendly squadmates, empty vehicles, and the newly detected enemy itself**. Thus `_targets isEqualTo []` is false in virtually every real scenario, silently dropping `DCEnemyDetected` (`bcombat_penalty_enemy_contact = 25` and priority-20 open-fire evaluation).
4. **Return Fire & Suppressive Fire Limitations (`lib/suppression.sqf:175-211, 578-598`, `config.sqf:257, 270`)**:
   - `react_return_fire` (`L179`) requires `isHidden _unit || [currentWeapon _unit] call bcombat_fnc_is_mgun` for direct return fire. An unsuppressed rifleman with clear LOS to an ambusher at 40m refuses direct return fire whenever engine `isHidden _unit` is `false`, falling through to `0.1s` `suppressFor` instead!
   - Default suppressive fire durations (`bcombat_suppressive_fire_duration_infantry = 0.1`, `_mg = 0.1`) are legacy 2013 workarounds too short (`100 ms`) to produce sustained suppressive bursts in Arma 3 `2.14`.
   - In `bcombat_fnc_suppress` (`L593-596`), if `assignedTarget _unit` is already Enemy A (or if `bcombat_allow_targeting = false` leaving `assignedTarget` null), calling `[_unit, _enemyB, _duration] call bcombat_fnc_suppress` calls `_unit suppressFor _duration` **without retargeting**, either suppressing the wrong target or doing nothing. (Note: replacing `suppressFor` with `doSuppressiveFire` must be avoided or handled carefully because `doSuppressiveFire` overwrites `currentCommand` with `"SUPPRESS"`.)
5. **Defensive Smoke Checked at Enemy Position (`75–250m`) Instead of Screen Position (`lib/grenades.sqf:17-51, 119-128`)**:
   - `bcombat_fnc_handle_smoke_grenade` calls `[_unit, _enemy, bcombat_smoke_grenades_distance, 5] call bcombat_fnc_grenade_throwable`.
   - Because `bcombat_smoke_grenades_distance` is `[75, 250, 0]`, `grenade_throwable` requires `abs (z_unit - z_enemy) < 5` (`< 1.5°` slope at 200m!) and an unobstructed `100m`-high raycast triangle all the way to the enemy 200m away! If a sniper 200m away is 6m uphill on a ridge or behind distant trees, the pinned soldier refuses to pop smoke at their own feet.
6. **Frag Grenade Arcs & Stale Target Knowledge (`lib/grenades.sqf:26, 33-48`, `lib/event_handlers.sqf:38-41`)**:
   - `_h < 0.5` (`grenades.sqf:26`) blocks throwing grenades at enemies standing on raised building foundations/porches (`0.5–1.2m` ATL).
   - `eh_fired` (`L40-41`) teleports thrown grenades `+0.5m` upward and forces a `45°` launch vector (`_vy = sqrt(_vx^2 + _vz^2)`), causing indoor/forest/window throws to clip ceilings or canopies.
   - Neither `handle_grenade` nor `suppress` checks `targetKnowledge` `lastSeenTime`, allowing AI to lob grenades or suppress based solely on `knprec` long after contact was stale.

---

### 2.4 Suppression, Perception & Stance Audit (`lib/suppression.sqf`)

1. **Close Near-Misses Ignored When Direct Eye-to-Eye `_visible` Is False (`suppression.sqf:6-31, 293`)**:
   - `bcombat_fnc_bullet_incoming` computes `_proximity = _dangerPos distance _unit` (`L293`) and **never passes it to `bcombat_fnc_calc_bullet_penalty`**.
   - Inside `calc_bullet_penalty` (`L18`), the entire penalty calculation is wrapped in `if (_visible) then { ... }`. Whenever a unit's eye-to-eye ray to the shooter is blocked by a low wall, window frame, bush, or smoke, incoming bullets (`DCBulletClose`) deal a flat **`1%`** penalty regardless of whether heavy MG rounds are snapping `0.2m` from their head or arriving from a flank! This severely blunts player and AI suppressive fire against targets in partial cover.
2. **Cover- & Slope-Blind Prone Forcing (`bcombat_fnc_stance_set`, `suppression.sqf:636-648`)**:
   - Whenever `time < _timeout_min` and nearest enemy > `50m`, `stance_set` forces `"Down"` (`PRONE`).
   - Behind `0.8–1.2m` walls, boulders, sandbags, or window sills — or on grassy slopes — going `PRONE` drops `eyePos` to `~0.18m` AGL, burying the AI's sightline and muzzle into solid cover or ground clutter so they can neither spot nor return fire.
3. **Context-Blind Recovery & Uncalibrated Dual Suppression (`suppression.sqf:485-521`)**:
   - `bcombat_fnc_suppression_recover` recovers at the exact same rate whether the soldier has reached hard cover out of LOS or is pinned in open ground, and clamps recovery with `max 1` (`L491`), overriding `bcombat_penalty_recovery = 0`.
   - Arma 3 `2.14` natively tracks per-unit suppression (`getSuppression` / `setSuppression`, added in `1.42`), which already adds weapon sway/aiming penalties; bCombat's `aimingAccuracy` reduction (`((100 - _level)/100)^1.33`) currently operates completely blind to native engine suppression.

---

### 2.5 Mission Tangentiality & Scope Audit (`lib/maintenance.sqf`, `lib/hearing.sqf`, `lib/movement.sqf`, `lib/unit.sqf`)

Even after removing `HandleDamage`, surrender, and custom fleeing in `v1.19`, six mission-conflict vectors remain:

1. **Missing `checkAIFeature "PATH"` & `"MOVE"` Guards (Lobotomizing Garrisoned AI)**:
   - `canMove _unit` only checks leg health — it returns **`true`** on units locked in place with `_unit disableAI "PATH"` or `disableAI "MOVE"` (standard across Eden garrisons, Zeus, Antistasi, Liberation, and campaign scripts).
   - When garrisoned defenders come under fire, `react_cover` dispatches `task_move_to_cover`, which disables `"TARGET"` and `"AUTOTARGET"` and calls `doWatch objNull` for **10–30 seconds** while waiting for a `PATH`-disabled soldier to walk to cover (`task.sqf:322-345`)! `investigate`, `try_chase_target`, `fast_move`, `unstuck_unit`, and `fall_into_formation` likewise ignore `PATH`/`MOVE`.
2. **Missing `checkAIFeature "AUTOCOMBAT"` Guards (`hearing.sqf:38, 75`, `suppression.sqf:41`)**:
   - `bcombat_fnc_danger`, `soundalert`, and `react_safe_ambush` force `_grp setBehaviour "COMBAT"` / `"AWARE"` even when a mission script explicitly ran `_unit disableAI "AUTOCOMBAT"` (or `setBehaviourStrong`) for stealth, insertion, or scripted sequences.
3. **Unconditional `_unit enableAttack true / false` (`maintenance.sqf:115-117`)**:
   - Overwrites mission/Eden `enableAttack false` settings on every group leader in `COMBAT` every 3 seconds.
4. **Unconditional `_grp setSpeedMode "FULL"` (`maintenance.sqf:190`, `suppression.sqf:299`)**:
   - Clobbers mission waypoint speed modes (`LIMITED` patrols, armor-infantry `NORMAL` advances, escorts).
5. **Invented `500–1000m` Chase/Investigate Radii (`movement.sqf:335-369`)**:
   - When a spawned defender group has no waypoints (`_wtype == ""`), `bcombat_fnc_group_get_waypoint` invents a `500m` (`1000m` in `RED`/`WHITE`!) radius (`100–200m` on `HOLD`/`SENTRY`), allowing `investigate` and `try_chase_target` (`move_team`) to pull base defenders hundreds of meters away from objectives.
6. **Scalar `setSkill` Overwriting Mission Subskills (resolved in T1)**
   - The audited version reset custom subskill profiles from Eden, Zeus, and `CfgAISkill` even at the default scaling values.

---

### 2.6 Scheduler & Network Efficiency Audit

1. **Ungated 3s Maintenance Spike (`maintenance.sqf:171-212`)**: Iterates all local `allUnits` in one burst every 3s without `bcombat_fnc_is_in_detail_range` gating, running `findNearestEnemy` and `nearObjects ["House", 75]` even on AI 4 km from any player.
2. **Spawned Per-Unit `cqb` & `stop_loop` Threads (`cqb.sqf:6-88`, `movement.sqf:206-238`)**: Dense urban fights spawn dozens of concurrent `while` / `waitUntil` SQF scheduler threads.
3. **Unfiltered `CBA_fnc_globalEvent` Gunshot Traffic (`event_handlers.sqf:88-95`, `XEH_postInit.sqf:42-52`)**:
   - Broadcasts `bcombat_gunshot` over the network to *every* connected player client (even 50+ pure-player clients owning zero AI), which then execute `nearEntities ["CAManBase", _maxdist]` locally for nothing.
   - `_bulletspeed > 360` (`event_handlers.sqf:88`) makes unsuppressed subsonic `.45 ACP` weapons, shotguns, 40mm grenade launchers, and RPG/AT launchers completely silent to bCombat's hearing system.

---

## 3. Target Architecture: Clean Division of Responsibilities

To make individual soldiers fast, decisive, and conflict-free, bCombat's internal responsibilities should separate cleanly into four layers where **only one controller owns unit action/posture at a time**:

```mermaid
flowchart TD
    subgraph Boundary["1. Mission Boundary & Predicates (Read-Only Guards)"]
        G1["is_ai_unit + is_in_detail_range"]
        G2["can_reposition (canMove + PATH + MOVE + waypoint hold guard)"]
        G3["can_escalate (AUTOCOMBAT guard)"]
    end

    subgraph Sensors["2. Perception & Event Sensors"]
        S1["danger.fsm Queue + Native Cause-9 (DCBulletClose)"]
        S2["Class EHs: Hit, FiredMan, Explode + Targeted MP Hearing"]
        S3["Engine Perception: checkVisibility (smoke/foliage) + targetKnowledge (freshness/posError)"]
    end

    subgraph State["3. Pure-SQF Individual Suppression & Morale State"]
        M1["Proximity + Visibility + Flank/Ambush Penalty Model"]
        M2["Cover-Aware Decay & Native getSuppression Calibration"]
        M3["Mission Skill Baselines for Temporary Suppression Effects"]
    end

    subgraph Controller["4. Unified Individual Tactical Controller (Single Action Owner)"]
        A1["Action: Engage / Tactical Pause-to-Fire (owns stop & in-place target refresh)"]
        A2["Action: Reposition to Directional Cover (leeward standoff + clean formation handoff)"]
        A3["Action: Deploy Throwable (local smoke screen / multi-segment frag arc)"]
        A4["Cover- & LOS-Aware Stance Resolver (Up / Middle / Down / Peek)"]
        A5["LOF Friendly Corridor Gate (blocks FF on direct & suppressive fire)"]
    end

    Boundary --> Sensors
    Sensors --> State
    State --> Controller
    Sensors --> Controller
```

### Key Architectural Shifts
1. **Pure-SQF Deterministic Suppression (`suppression.fsm` Retired)**: Replace per-unit `execFSM "suppression.fsm"` instances with unscheduled SQF state + CBA PFH ticking so suppression, stance timers, and active tasks share a single race-free source of truth (leaving `danger.fsm` as the sole `.fsm` entry point).
2. **Fold `stop` into Engagement**: Stopping to shoot (`forceSpeed 0` / overwatch pause) is part of the `Engage` state, not an orphan background thread fighting `task_fire_cleanup`'s `doFollow`.
3. **In-Place Action Refresh Instead of Self-Preemption**: Escalating from opportunity fire to return fire on the *same* threat updates priority and deadlines in place without tearing down AI state.
4. **Action-First, Stance-Second**: Decide *what* the soldier is doing (`Reposition to Cover` vs. `Engage from Cover` vs. `Pinned in Open`) *before* resolving stance/animations, eliminating prone-dive-before-sprint races.
5. **Individual Micro-Tactics In, Squad Macro-Overrides Guarded/Pruned**: Keep bCombat's core movement horizon focused on the individual soldier (`~5–40m` cover/peeking/CQB), removing group `setSpeedMode` overrides and strictly bounding any optional pursuit/urban helpers behind mission-safe guards.

---

## 4. Phased Evolution Roadmap (`T1`–`T12`)

```mermaid
flowchart TD
    subgraph Phase1["Phase 1: Mission Tangentiality, Streamlining & De-Thrashing"]
        T1["T1: Mission Boundary & AI Feature Respect"]
        T2["T2: Scope Streamlining & Macro-Movement Pruning"]
        T3["T3: Unified Action Lifecycle & Pure-SQF Suppression"]
    end

    subgraph Phase2["Phase 2: Directional Cover & Cover-Aware Stance"]
        T4["T4: Threat-Directional Cover Solver & Hard/Soft Scoring"]
        T5["T5: Occlusion-Scored Building & Threshold Cover"]
        T6["T6: Cover- & LOS-Aware Stance & Firing Posture"]
    end

    subgraph Phase3["Phase 3: Smart Firing, LOF Safety & Modern Perception"]
        T7["T7: Friendly Line-of-Fire (LOF) Corridor Gate"]
        T8["T8: checkVisibility, targetKnowledge & Cause-0 Fix"]
        T9["T9: Proximity Suppression, Cover Recovery & Suppress Rework"]
        T10["T10: Local Defensive Smoke & Multi-Segment Frag Arcs"]
    end

    subgraph Phase4["Phase 4: Time-Sliced Scheduler, MP Hearing & Benchmark Suite"]
        T11["T11: Time-Sliced CBA Scheduler & Targeted MP Hearing"]
        T12["T12: Config Consolidation & Tactical Scenario Benchmark Suite"]
    end

    T1 --> T2
    T1 --> T3
    T2 --> T3
    T3 --> T4
    T4 --> T5
    T4 --> T6
    T3 --> T7
    T3 --> T8
    T8 --> T6
    T8 --> T9
    T7 --> T9
    T8 --> T10
    T3 --> T11
    T6 --> T12
    T9 --> T12
    T10 --> T12
    T11 --> T12
```

---

### Phase 1 — Mission Tangentiality, Scope Streamlining & Decision-Loop De-Thrashing *(Complete)*

#### ✅ T1. Mission Boundary & AI Feature Respect (`PATH`, `MOVE`, `AUTOCOMBAT`, `COVER`, `SUPPRESSION`, Hold-Fire, `setSpeedMode`, `enableAttack`, Subskills)
- **Status**: **Complete** (`test_mission_compat.sqf`, `test_hold_fire.sqf`, `test_throwables.sqf`).
- **Goal**: Guarantee bCombat never fights mission scripts, Eden/Zeus garrisons, stealth sequences, individual hold-fire orders, waypoint speeds, defensive `enableAttack false` groups, or custom skill profiles.
- **Files**: `addons/main/lib/predicates.sqf`, `addons/main/lib/unit.sqf`, `addons/main/lib/hearing.sqf`, `addons/main/lib/suppression.sqf`, `addons/main/lib/maintenance.sqf`, `addons/main/lib/task.sqf`, `addons/main/lib/cqb.sqf`, `addons/main/lib/fsm.sqf`, `addons/main/fsm/danger.fsm`, `addons/main/config.sqf`
- **Implemented**:
  - Added `bcombat_fnc_can_reposition` (`canMove`, `!stopped`, `checkAIFeature "PATH"`, `"MOVE"`, `!bcombat_garrisoned`, mission `STOP` / `forceSpeed 0` ownership guards) plus `checkAIFeature "COVER"` and `"SUPPRESSION"` checks. Stationary/garrisoned defenders still return fire and throw frags/smoke in place without losing `TARGET`/`AUTOTARGET`.
  - Added `bcombat_fnc_may_open_fire` checking both group `combatMode` and subordinate `unitCombatMode` (`["YELLOW", "RED"]`) across `task_set`, `task_fire`, `danger_handle_queue`, `react_return_fire`, `react_watch_six`, `cqb`, `suppress`, frag dispatch, and `danger.fsm` fallback (allowing defensive smoke while honoring hold-fire orders including `"WHITE"`, `"GREEN"`, and `"BLUE"`).
  - Gated all `setBehaviour "COMBAT"` / `"AWARE"` escalations (`danger`, `soundalert`, `react_safe_ambush`) on leader `checkAIFeature "AUTOCOMBAT"` and `behaviour != "CARELESS"`, with a 30s per-group ambush cooldown when a mission holds a group `SAFE`.
  - Removed `_grp setSpeedMode "FULL"` completely and preserved mission `forceSpeed` caps across tasks and HC locality transfers.
  - Permanently removed urban `enableAttack` control (`bcombat_allow_urban_attack_control`, `bcombat_fnc_update_leader_attack`, `bcombat_fnc_release_urban_attack`, and the 4-building `nearObjects ["House", 75]` check) so group `enableAttack` orders are never modified by bCombat.
  - Removed the global skill multiplier, linearity exponent, and player-group skill floor. Unit setup reads the published mission skill snapshot on initialization and locality gain. The suppression system uses the original scalar skill, `aimingAccuracy`, and `spotDistance` as baselines.

#### ✅ T2. Scope Streamlining & Macro-Movement Pruning (`chase_target`, `investigate`, `fast_move`, Legacy Knobs)
- **Status**: **Complete** (`test_mission_compat.sqf`, `test_waypointless_movement.sqf`).
- **Goal**: Keep movement individual-focused and mission-safe while preserving bounded initiative for waypointless Zeus/Eden squads.
- **Files**: `addons/main/lib/movement.sqf`, `addons/main/lib/maintenance.sqf`, `addons/main/lib/hearing.sqf`, `addons/main/lib/cover.sqf`, `addons/main/config.sqf`
- **Implemented**:
  - Rewrote `bcombat_fnc_group_get_waypoint` to report the active engine waypoint directly without inventing synthetic radii.
  - Strictly blocked scripted pursuit and investigation on defensive/non-combat waypoints (`HOLD`, `SENTRY`, `GUARD`, `GET IN`, `LOAD`, `UNLOAD`, `LOITER`), while allowing local micro-cover on `HOLD`/`SENTRY`/`GUARD` anchored to the explicit completion radius (or `max(bcombat_cover_radius)` when completion radius is `0`).
  - Kept `bcombat_allow_targeting` (`[100, 250]`) using perceived `_unit getHideFrom _target` positions, respecting explicit `MOVE`/`SAD`/`DESTROY` radii and permitting on-route contacts ahead of advancing squads on default zero-radius `MOVE`/`SAD`/`DESTROY` waypoints.
  - Added unified default-on `bcombat_allow_waypointless_chase` ("Waypointless Investigation & Pursuit") with separate ranges (`bcombat_investigate_max_distance = 250m` for scouts, `bcombat_waypointless_chase_radius = 500m` for pursuit), fixed `investigate` to deterministically dispatch up to 2 closest eligible scouts (validating randomized destinations and respecting 20s scout cooldown), and restored safe `doFollow` for free formation followers when a formation leader pursues a lost contact.
  - Replaced `fast_move`'s 3s random-offset `doStop + doWatch objNull + doMove` loop with clean expired-prone stance release, and retired deprecated `bcombat_allow_fast_rotate` / `bcombat_slow_leaders`.

#### ✅ T3. Unified Action Lifecycle & Pure-SQF Suppression — Eliminate Indecisiveness & Retire `suppression.fsm`
- **Status**: **Complete** (`test_suppression_fsm.sqf`, `test_tasks.sqf`, `test_hc_locality.sqf`).
- **Goal**: Retire `suppression.fsm` into deterministic unscheduled SQF and make individual combat transitions crisp, smooth, and free of self-canceling commands.
- **Files**: `addons/main/fsm/suppression.fsm` *(deleted)*, `addons/main/lib/fsm.sqf`, `addons/main/lib/suppression.sqf`, `addons/main/lib/task.sqf`, `addons/main/lib/movement.sqf`, `addons/main/lib/debug.sqf`
- **Implemented**:
  - Deleted `addons/main/fsm/suppression.fsm` (leaving `danger.fsm` as the sole `.fsm` file). Split suppression into synchronous `bcombat_fnc_suppression_accumulate` + `bcombat_fnc_suppression_react`, driven by an auto-stopping `0.1s` CBA PFH (`bcombat_fnc_suppression_pfh_tick`) with clean exit restoration across captive, vehicle mount, HC transfer, and `bcombat_enable = false` (with atomic skill application in `maintenance_tick`).
  - Unified pause-to-fire / overwatch into `task_fire` with a named HashMap `bcombat_fire_state`, in-place same-target refresh and higher-priority target switching without `forceSpeed` unpinning, immediate exit on mid-engagement hold-fire, and removal of premature `doFollow` / overwatch `doStop`.
  - Replaced `task_move_to_cover` stranding with `bcombat_cover_handoff` + `bcombat_fnc_task_rejoin`: cancels cleanly on mission `doStop`, orients toward perceived threat on arrival, holds cover briefly (`3–6s`, max `12s` while heavily suppressed `> 25` within `<= 25m` of anchor or before resuming a leader's `_priorMove`) without starving CQB radar or grenades, and restores formation cleanly afterward.
  - Reordered `bullet_incoming` so suppression accumulates first, `react_smoke` / `react_cover` run before `suppression_react` prone dives, and `task_move_to_cover` clears stance locks immediately.
  - Added owner-reported MP/HC-safe developer overhead state overlay (`bcombat_diagnostic_overlays`) displaying command + `STOP` attribution, active task, danger FSM state, suppression level, cover/pause state, and recent scripted move breadcrumbs.

---

### Phase 2 — Directional Cover & Cover-Aware Stance / Peeking *(Complete)*

#### ✅ T4. Threat-Directional Cover Solver & Hard/Soft Cover Scoring (`lib/cover.sqf`, `lib/geometry.sqf`, `lib/suppression.sqf`, `lib/task.sqf`)
- **Status**: **Complete** (`test_phase2_cover_stance.sqf`, `test_cover_geometry.sqf`, `test_tasks.sqf`, `test_hc_locality.sqf`).
- **Goal**: Replace center-of-mass `getPosATL` cover with true directional, occlusion-verified cover positions on the safe side of hard obstacles.
- **Files**: `addons/main/lib/geometry.sqf`, `addons/main/lib/cover.sqf`, `addons/main/lib/suppression.sqf`, `addons/main/lib/task.sqf`, `addons/main/lib/unit.sqf`
- **Implemented**:
  - Added perceived threat anchor (`bcombat_fnc_get_threat_anchor`) using `bcombat_fnc_get_target_knowledge` without ever leaking ground-truth enemy coordinates or Arma's raw Cause-9 `_dangerPos` ATL on unknown contacts; clamps `targetKnowledge`'s torso-height ASL Z against underground noise without double-offsetting. When threat direction is unknown, falls back cleanly to position-free hard shelter (zero dependency on hidden shooter coordinates).
  - Unified ballistic occlusion onto `bcombat_fnc_hard_occlusion_hit` / `bcombat_fnc_is_hard_occluded` (`lineIntersectsSurfaces` `"FIRE"/"NONE"` ignoring `CAManBase` + `terrainIntersectASL` fallback), resolving the `T8 → T4` sequencing note by also backing `bcombat_fnc_is_visible_simple` with the same shared occlusion predicate.
  - Added `bcombat_fnc_unit_in_cover` checking nearby hard occlusion (`<= 3m` hugging an obstacle, inside an enterable `House`'s bounding box, or terrain defilade). Fixed the `< 5m` early-abort bug and `task_move_to_cover`'s `<= 5m` self-clear floor (lowered to `<= 1.2m` with occlusion-verified arrival): soldiers already behind hard cover stay put (and may return fire), while exposed soldiers `< 5m` in front of a rotated wall step around to its leeward side.
  - Broadened candidate gathering to combine intact map terrain (`ROCK`, `ROCKS`, `WALL`, `FENCE`, `TREE`, `SMALL TREE`, `HIDE`), placed `"Static"` obstacles, destroyed `"LandVehicle"`/`"Air"` wrecks, sizable `"ThingX"` props, and separate soft `"BUSH"` concealment (capped to bounded shortlists). Removed the `_max / _min < 3.5` wall-rejection rule and lowered minimum exposed hard-cover height to **`0.65m`** (covering `0.71m` `Land_CncBarrier_F` and `0.91m` `Land_BagFence_Long_F`).
  - Projected oriented model-space leeward standoff points (`+0.85m` clearance, nearest centerline + lateral sharing slots + far-end candidates on elongated walls so squadmates can line up along one wall), verified solid-geometry standing clearance (`bcombat_fnc_cover_pos_clear`), classified hard (`"FIRE"`) vs. soft (`"VIEW"` only / bush models) and `"full"` vs. `"low"` height, scored via unified utility (`bcombat_fnc_cover_score` penalizing travel and advancing toward the threat), and added an 8-ray radial `terrainIntersectASL` reverse-slope defilade fallback in open ground.
  - Enabled **player-led individual micro-cover** (`bcombat_allow_player_group_cover = true`) sharing the unified `bcombat_cover_radius` and cohesion limit with AI squads for player-led subordinates (including during `"ATTACK"` / `"ATTACKFIRE"` / `"FIRE"`) while strictly honoring explicit player `STOP`, `Move` (transit and assigned posts), busy orders, and immediate `1-1` Return to Formation cancellation mid-sprint or mid-hold.

#### ✅ T5. Occlusion-Scored Building & Threshold Cover (`bcombat_fnc_building_position`)
- **Status**: **Complete** (`test_phase2_cover_stance.sqf`, `test_cover_geometry.sqf`, `test_settings_init.sqf`, `test_hc_locality.sqf`).
- **Goal**: Make building cover viable, safe, and squad-friendly so `bcombat_cover_radius_building` can be usefully enabled.
- **Files**: `addons/main/lib/cover.sqf`, `addons/main/config.sqf`, `addons/main/lib/suppression.sqf`, `addons/main/lib/task.sqf`, `addons/main/lib/unit.sqf`
- **Implemented**:
  - Replaced string-exact blacklisting with atomic (`isNil {}`) floor-aware 3D ASL spatial reservations (`[_posASL, _expiry, _owner]`, `distanceSqr < 3.0`, separating vertically stacked floors) plus `bcombat_fnc_cover_is_occupied` physical occupancy filtering (`CAManBase` within `1.5m` 3D), with lifecycle-aligned TTLs (`25s` outdoor / `45s` building) and explicit release on cancellation, preemption, cover-hold rejoin, death, or HC locality loss.
  - Rewrote `bcombat_fnc_building_position` / `bcombat_fnc_building_position_eval` to filter area bounds, reservations, physical occupants, and threat occlusion (`+0.85m` / `+1.35m` `"FIRE"` occlusion keeping the building in the ray) *inside* the `buildingPos -1` loop, scoring slots on the same unified utility scale as outdoor cover (with `4.0 * deltaZ` vertical climb cost favoring ground-floor interior cover over exposed balconies/rooftops).
  - Enabled `bcombat_cover_radius_building` by default at **`25m`** (`bcombat_cover_radius = [40, 25]`), keeping `r2 = 0` strictly excluding enterable `House` objects.

#### ✅ T6. Cover- & LOS-Aware Stance & Firing Posture (`stance_set` Evolution)
- **Status**: **Complete** (`test_phase2_cover_stance.sqf`, `test_suppression_fsm.sqf`, `test_tasks.sqf`, `test_hc_locality.sqf`).
- **Goal**: Stop soldiers from blinding themselves by going prone behind low walls, window sills, or slopes, and introduce natural cover posture (duck when pinned/reloading, rise to crouch/stand to fire over low cover).
- **Files**: `addons/main/lib/geometry.sqf`, `addons/main/lib/suppression.sqf`, `addons/main/lib/task.sqf`, `addons/main/lib/unit.sqf`
- **Implemented**:
  - Added `bcombat_fnc_muzzle_probe_clear` (`2.5m` threat-directed `"FIRE"` probe from support floor) and separated the **low-cover prone guard** from active-fire peeking in `bcombat_fnc_stance_set`: whenever a ground-level soldier inside `_timeout_min` would go `"Down"` (`PRONE`), blocking at `+0.22m` selects `"Middle"` (`CROUCH`) instead — protecting soldiers behind `0.71m` `Land_CncBarrier_F`, `0.91m` `Land_BagFence_Long_F`, low walls, and crests while preserving open-ground prone behavior and zero-raycast idle cooldowns.
  - Added active-fire peeking (`bcombat_fnc_task_fire_update_peek` + `bcombat_fnc_peek_clear`): during `task_fire` with suppression `<= 60` and live weapon ammo (works for mobile and `PATH`-locked garrison defenders alike), steps stance up one notch (`Down -> Middle` at `0.80m` or `Middle -> Up` at `1.50m`) when current muzzle height is blocked, the higher stance clears, and `VIEW` `checkVisibility` clears from the peek eye height; holds through `<= 65` and drops immediately back to cover on heavy suppression (`> 65`), wounds (event `11`), magazine reload (`weaponState` `magazineReloadPhase > 0` or empty ammo), sight loss (e.g., smoke/obstruction), hold-fire, cover transit, `task_fire` completion, or locality loss.
  - Gated `bcombat_fancy_moves` prone rolls on `bcombat_fnc_can_reposition`, `!bcombat_cover_handoff`, `!unit_in_cover`, and `2.2m` lateral `"FIRE"` clearance so garrisoned or covered soldiers never roll off posts, out of cover, or into walls.

---

### Phase 3 — Smart Firing, Friendly LOF Safety, Perception & Suppression Modernization

#### ✅ T7. Friendly Line-of-Fire (LOF) Ray Check *(Experimental Opt-In)*
- **Status**: **Complete — Opt-In Experimental** (`test_lof_safety.sqf`, `test_hc_locality.sqf`, `test_settings_init.sqf`).
- **Goal**: Prevent friendly-fire casualties behaviorally by verifying friendly clearance before bCombat forces `doFire` or `suppressFor`.
- **Files**: `addons/main/XEH_preInit.sqf`, `addons/main/config.sqf`, `addons/main/lib/geometry.sqf`, `addons/main/lib/fsm.sqf`, `addons/main/lib/suppression.sqf`, `addons/main/lib/cqb.sqf`, `addons/main/lib/event_handlers.sqf`, `addons/main/lib/task.sqf`, `addons/main/lib/unit.sqf`, `addons/main/lib/debug.sqf`
- **Implemented**:
  - Added experimental opt-in `bcombat_allow_lof_safety` (default `false`) and `bcombat_allow_lof_sidestep` (default `false`) global CBA settings in `Combat & Fire` (targeting Arma 3 `2.22+` with unconditional native `"FIREWEAPON"` inhibit support).
  - Implemented `bcombat_fnc_lof_eval` / `bcombat_fnc_is_lof_clear` (`lib/geometry.sqf`) in ASL using native `"FIRE"`-LOD raycasts (4-hit `lineIntersectsSurfaces`): a full-range center ray from stance-adaptive muzzle to target plus two short parallel near-muzzle side rays (`±0.25m` lateral, capped at `15m`) to cover close-range right-shoulder barrel offset and moving crossers without any distance-expanding corridor, `nearEntities` sweep, or inflated vehicle bounding boxes, while protecting groupmates, allied infantry, players, civilians, captives, incapacitated soldiers, and vehicles carrying protected crew.
  - Integrated LOF gating across all firing callers and action boundaries: `danger_handle_queue`, `react_return_fire` (blocked direct lane never slips into `bcombat_fnc_suppress`), `react_watch_six`, `cqb` (preserves `reveal`/`glanceAt` and selects clear-LOF alternative targets), `eh_hit`, `bcombat_fnc_task_fire` (including mode-1 `assignedTarget` substitution, in-place refresh, T6 peek drop while blocked, and `4s` continuous-block bound), and `bcombat_fnc_suppress` (visible vs. fresh T8 remembered ASL endpoint plus resolved alternate `getAttackTarget` ray check without failing closed on unseen/stale/radio-only targets), monitored by a single unified `0.2s` owner-local per-unit LOF watcher (`bcombat_lof_watch` / `bcombat_fnc_lof_pfh_tick`) covering direct fire, post-VIEW-loss, remembered suppression, and blocked renewal with `0.2s` clear hysteresis.
  - Implemented dedicated `"bcombat_lof_ai_state"` inhibit ownership (`bcombat_fnc_lof_inhibit_set` / `bcombat_fnc_lof_inhibit_clear`) so `bcombat_lof_watch` retains `FIREWEAPON` inhibit across blocked task exits until the corridor clears, preserves pre-existing mission `"FIREWEAPON"` locks, cancels only bCombat-owned `suppressFor`, and preserves machine-local locks across Server ↔ Headless Client locality transfers.
  - Implemented opt-in `bcombat_allow_lof_sidestep` as a bounded `task_fire` substate for a sole stationary squadmate blocker within `3m` and an unsuppressed (`<= 10`) eligible shooter, validating floor support, standing space, occupancy, reservations, travel occlusion, waypoint/player-order bounds, destination LOF, and destination visibility while keeping fire inhibited until actual-position arrival LOF clears.

#### ✅ T8. Visibility & Perception Upgrade (`checkVisibility` + `targetKnowledge` + Cause-0 Fix)
- **Status**: **Complete** (`test_perception.sqf`).
- **Goal**: Make smoke screens, foliage, and target-memory decay work realistically without psychic AI behavior.
- **Files**: `addons/main/lib/geometry.sqf`, `addons/main/lib/fsm.sqf`, `addons/main/lib/cqb.sqf`, `addons/main/lib/grenades.sqf`, `addons/main/lib/suppression.sqf`, `addons/main/lib/task.sqf`
- **Implemented**:
  - **Smoke- & foliage-aware visibility (`checkVisibility`)**: Replaced `terrainIntersectASL` + `lineIntersects` in `bcombat_fnc_is_visible` / `bcombat_fnc_visibility` and `bcombat_fnc_is_visible_head` with `VIEW`-LOD `checkVisibility` (`bcombat_visibility_threshold = 0.5`, with `< 150m` `aimPos` fallback). Smoke clouds (`SmokeShell`) and dense foliage crowns now block `danger_handle_queue` direct fire, `reveal 4`, and `cqb` spotting, while gaps in foliage remain visible. Decoupled ballistic exposure (`_visible || { [_unit, _shooter] call bcombat_fnc_is_visible_simple }`) inside `bcombat_fnc_bullet_incoming` so incoming rounds through smoke, bushes, or tall grass still apply bullet suppression and trigger `react_cover` instead of being treated as hard cover.
  - **Adopted `targetKnowledge`**: Implemented `bcombat_fnc_get_target_knowledge` returning `[isKnown, ageSeconds, posError, perceivedPosASL]` using `lastSeen max lastEndangered` (with unknown-target safety returning `[false, -1, 1000, ...]`) and upgraded `bcombat_fnc_knprec` to read native `targetKnowledge` error directly. Gated `bcombat_fnc_suppress` and `bcombat_fnc_handle_grenade` on `ageSeconds < 12` (`bcombat_target_memory_seconds`), and updated `task_fire` to track live `_enemy` when visible, transition to perceived-position `doWatch` + managed `suppressFor` on sight loss, and resume direct fire if the target re-emerges.
  - **Fixed `process_danger_queue` Cause 0 (`fsm.sqf`)**: Replaced the broken `(_unit nearTargets 500) isEqualTo []` check with personal-sighting gating (`((_unit targetKnowledge _enemy) select 2) >= 0`) plus active-contact deduplication (`bcombat_fnc_suppression_is_active` or another live enemy in `_unit targets [true, 500]` minus the batch's Cause-0 targets), restoring genuine first-contact detection with squadmates nearby while preventing group-shared radio reports or repeated sightings from re-applying the `25%` first-contact penalty.
  - **Diagnostics**: Added lazy Debug Level `3` (`T8`) telemetry logging visibility scores, direct-fire vs. suppression decisions, memory age/error, and first-contact detection.

#### ✅ T9. Proximity-Driven Suppression, Cover Recovery & Suppressive Fire Rework
- **Status**: **Complete** (`test_t9_suppression.sqf`, `test_settings_init.sqf`, `test_suppression_fsm.sqf`, `test_hc_locality.sqf`).
- **Goal**: Make incoming fire and suppressive bursts feel tactically authentic for both riflemen and machinegunners.
- **Files**: `addons/main/lib/weapons.sqf`, `addons/main/lib/event_handlers.sqf`, `addons/main/XEH_postInit.sqf`, `addons/main/lib/geometry.sqf`, `addons/main/lib/suppression.sqf`, `addons/main/lib/fsm.sqf`, `addons/main/lib/task.sqf`, `addons/main/config.sqf`
- **Implemented**:
  - **Dual-source proximity (`Suppressed` EH + Cause-9 coalescing)**: Registered a receiver-local CBA `"CAManBase"` `"Suppressed"` class EH (`bcombat_fnc_eh_suppressed`) filtered to bullet ammo (`bcombat_fnc_is_bullet_ammo`, excluding grenades/smoke) that passes measured projectile pass distance to `bcombat_fnc_bullet_incoming` while leaving `danger.fsm` Cause 9 as an unknown-proximity (`-1`) fallback (its `_dangerPos` is the shooter's position, so it is never used as a pass distance). Same-window coalescing handles both callback orders (`Cause 9 <-> Suppressed`) without double-counting reactions or clobbering intervening ambush/wound penalties, and monotonically upgrades closer passes across shooters within `bcombat_incoming_bullet_timeout`.
  - **Callback-order-independent reaction choice**: Live 2.22 dedicated-server probes deliver Cause 9 one simulation frame *before* `Suppressed` for the same round. Suppression accumulates at once, but the window's single reaction (smoke -> cover -> return fire, stance dive, group support; `bcombat_fnc_bullet_react`) runs from the measured level: immediately for a measured pass, or for an unknown-proximity Cause 9 when the same window's `Suppressed` refinement arrives, falling back after `bcombat_bullet_proximity_grace` (`0.25s`). A per-window id makes stale or superseded deferrals no-ops.
  - **Unified three-tier cover classification & proximity curve**: Excluded `\bush\` models from `bcombat_fnc_hard_occlusion_hit`, added `bcombat_fnc_classify_cover` (`"hard"` FIRE-occluded `0.55x`, `"soft"` smoke/foliage `0.85x`, `"exposed"` `1.0x`), and updated `bcombat_fnc_calc_bullet_penalty` with a bounded inverse-distance proximity curve (`0.25 + 3.45 / (1 + 0.85 * min(proximity, 12))`, neutral `1.0` when unknown) so close passes behind walls/smoke still apply meaningful suppression (`> 1%` at `0.5m` and default settings).
  - **Cover-sensitive recovery & native `getSuppression` calibration**: Added `bcombat_fnc_suppression_recovery_factor` (`1.35x` hard cover, `1.0x` soft/unknown, `0.75x` exposed) verified against perceived threats (`findNearestEnemy`, 15s retained `bcombat_suppression_threat`, and fresh `bcombat_cover_meta`). Low cover only earns the hard bonus when the aim-height threat ray is occluded (`bcombat_fnc_recovery_cover_protects`), matching incoming-fire classification: standing behind a waist-high wall is exposed for both, prone behind it is hard for both. Recovery keeps pre-T9 pacing (proportional term floored at `bcombat_penalty_recovery min 1` points/s; 100 -> 0 in 100s at defaults) scaled only by that factor (~75s hard, ~134s exposed), with fractional accumulator `bcombat_suppression_recover_rem` and `bcombat_penalty_recovery == 0` freezing the level with zero idle-cooldown raycasts. Updated `bcombat_fnc_suppression_apply_skills` to compose scripted `aimingAccuracy` cleanly with `getSuppression _unit` (`-1` treated as neutral `0`, exact baseline restored at level `0`).
  - **Return fire & suppressive burst rework**: Relaxed `bcombat_fnc_react_return_fire` to let open riflemen at `bcombat_suppression_level <= 35` return direct fire immediately when clear of smoke/cover/LOF gates; raised shipped `bcombat_suppressive_fire_duration` defaults to `1.5s` (rifleman) and `4.0s` (MG); updated `bcombat_fnc_suppress` to resolve weapon-class defaults when omitted, reject `<= 0` durations, keep `currentCommand` intact via `doTarget`/`doWatch` + `suppressFor`. Each burst is recorded as owned (`bcombat_suppress_burst`) and watched by an always-on 0.1s owner-local monitor (independent of opt-in T7 LOF safety) that retires it as soon as `assignedTarget` changes, firing permission is withdrawn, or the target dies/becomes protected; the T7 watcher shares the same ownership predicate. `task_fire` mode-1 holds on the live burst record instead of copying the deadline into `engageUntil`/`hardEnd`, so a retired burst releases the task at once.
  - **Engine fire behind cover (measured)**: When a known enemy moves behind hard cover, the engine keeps firing at his last seen position for about 3-4s; a bCombat burst makes MG fire consistent (17-18 rounds over ~4s at 65m, vs 0-16 engine-only). `suppressFor` fires at the engine's attack target and needs a target it judges engageable: it does not fire at a bare position, and cover spawned in front of a stationary enemy draws no fire, so test fixtures must have the enemy move behind existing cover. Burst cadence follows the weapon's AI fire modes (e.g. MX SW `short`: 8-round bursts, ~0.2s between shots).

#### T10. Local Defensive Smoke & Multi-Segment Frag Arcs
- **Goal**: Make defensive smoke reliable on real sloped/wooded terrain and make frag throws fast and ceiling-safe in CQB.
- **Files**: `addons/main/lib/grenades.sqf`, `addons/main/lib/task.sqf`, `addons/main/lib/event_handlers.sqf`
- **Proposed Changes**:
  - **Screen-targeted defensive smoke**: Decouple smoke validation from `grenade_throwable` at `_enemy` (`75–250m`). Instead, compute a **screen landing point `12–18m` from `_unit` toward the perceived threat** (biased slightly upwind using Arma's `wind` vector!), verify local overhead/terrain clearance along that `15m` lob, and scale throw velocity to land the smoke screen between the pinned unit and the shooter — regardless of whether the shooter 200m away is on a hilltop!
  - **Multi-segment frag ballistic check & building porches**:
    - Relax `_h < 0.5` (`grenades.sqf:26`) to allow ground-floor building interiors/porches (`<= 2.0m` ATL when LOS/window/doorway arc clears) and sample 4 points along a realistic parabolic trajectory with `lineIntersectsSurfaces` (`"GEOM"`/`"FIRE"`) instead of a single `+dist/2` high apex + `+0.5m` teleport, computing exact launch velocity `(vx, vy, vz)` for shallow indoor/canopy throws vs. high outdoor lobs over walls.
  - **Snappy post-throw release (`task_throw`)**: Replace the scripted `0.03s` `setDir` loop and hardcoded `2.5s` post-fire freeze (`task.sqf:409`) with event-driven release (`bcombat_throw_override` consumption + brief `~0.6s` follow-through until weapon switches back), cutting CQB vulnerability window by >60%.
- **Tests**: Expand `test_throwables.sqf` to verify a suppressed unit can deploy defensive smoke against an enemy `25m` uphill at `180m` range, and verify `task_throw` releases control promptly after projectile spawn.

---

### Phase 4 — Time-Sliced Scheduler, MP Hearing & Tactical Benchmark Suite

#### T11. Time-Sliced CBA Scheduler & Targeted MP Hearing
- **Goal**: Eliminate 3s frame-time spikes, per-unit spawned `cqb` loops, and wasted client network/CPU work in 100–250 AI missions.
- **Files**: `addons/main/lib/maintenance.sqf`, `addons/main/lib/cqb.sqf`, `addons/main/lib/event_handlers.sqf`, `addons/main/XEH_postInit.sqf`
- **Proposed Changes**:
  - **Time-sliced CBA Per-Frame Handler (`CBA_fnc_addPerFrameHandler`)**:
    - Consolidate the monolithic `while { true } do { ... forEach allUnits; sleep 3; }` maintenance loop with `T3`'s pure-SQF suppression tick into a unified, frame-budgeted CBA scheduler using a rolling cursor over local AI, skipping tactical checks on out-of-detail-range (`!is_in_detail_range`) units while keeping lightweight initialization/cleanup intact.
    - Fold `cqb.sqf`'s target-of-opportunity scan into a fast-cadence (`0.5s`) CQB bucket inside the scheduler rather than spawning/terminating dozens of `bcombat_fnc_cqb` SQF threads.
  - **AI-Owner-Targeted Hearing & Audible Config**:
    - Route `bcombat_gunshot` / `bcombat_grenadeExploded` locally in SP, and in MP target only machines that own AI (`Server`, `HC`s, and players leading local AI units via `CBA_fnc_targetEvent`) rather than every connected player client.
    - Replace `_bulletspeed > 360` (`event_handlers.sqf:88`) with cached `CfgAmmo` `audibleFire` / `caliber` loudness scaling so unsuppressed subsonic SMGs, shotguns, UGLs, and launchers alert nearby AI appropriately while suppressed subsonic weapons remain quiet.
- **Tests**: Expand `test_mp_hearing.sqf` to verify unsuppressed subsonic fire alerts nearby AI while suppressed subsonic fire does not, and verify Dedicated ↔ HC hearing continues passing `--hc` with zero global client spam.

#### T12. Configuration Surface Consolidation & Tactical Scenario Benchmark Suite
- **Goal**: Keep CBA Settings clean and intuitive and complement unit contract tests with live tactical scenario tests.
- **Files**: `addons/main/config.sqf`, `tools/test_harness/bcombat_test.VR/tests/`
- **Proposed Changes**:
  - **Settings audit**: Group settings clearly under *Core*, *Suppression & Morale*, *Cover & Stance*, *Fire & LOF Safety*, *Grenades & Smoke*, *Awareness & Hearing*, and *Diagnostics*, deprecating removed legacy toggles cleanly with RPT notices if needed.
  - **Live Tactical Scenario Suite in `bcombat_test.VR`**: Add end-to-end multi-second combat tests measuring behavioral outcomes (not just isolated function outputs):
    1. *Directional Cover Duel*: AI caught in open near a wall + bush moves behind the leeward face of the wall, crouches (`Middle`), and returns fire.
    2. *Garrison Integrity*: `disableAI "PATH"` rooftop/window defender under fire stays put, retains `AUTOTARGET`, ducks/peeks, and returns fire.
    3. *Friendly Crossfire Hold*: Trailing AI with `watch_six` / `cqb` holds fire while a squadmate crosses its muzzle line, then engages once clear.
    4. *Smoke Concealment & Relocation*: Pinned AI deploys smoke `~15m` toward an elevated sniper; once smoke blooms, shooter LOS (`checkVisibility`) drops and pinned AI relocates cleanly.

---

## 5. Summary Priority Matrix

| Item | Status | Primary Pillar | Behavioral Impact | Mission-Conflict Reduction | Complexity |
| --- | --- | --- | --- | --- | --- |
| **T1. Mission Boundary & AI Feature Respect** | **Done** | Tangentiality | High (fixes garrison AI, hold-fire, drops `setSpeedMode` & `enableAttack` overrides) | **Critical** | Low |
| **T2. Scope Streamlining & Macro-Movement Pruning** | **Done** | Individual Focus | High (waypoint-guards chase/investigate, fixes scouts & ends 3s zig-zag) | **High** | Low–Med |
| **T3. Unified Action Lifecycle & Pure-SQF Suppression** | **Done** | Decisiveness | **Critical** (retires `suppression.fsm`, ends head-whip, crawl-before-sprint & cover stranding) | Medium | Medium |
| **T4. Threat-Directional Cover Solver** | **Done** | Cover | **Critical** (leeward hard cover + player-led micro-cover vs. center-of-mass/bush) | Low | High |
| **T5. Occlusion-Scored Building Cover** | **Done** | Cover | Medium–High (safe default multi-unit building cover) | Low | Medium |
| **T6. Cover- & LOS-Aware Stance / Peeking** | **Done** | Cover & Firing | **High** (ends prone-blindness behind low walls) | Low | Medium |
| **T7. Friendly Line-of-Fire (LOF) Gate** | Pending | Firing | **High** (prevents FF without damage caps + opt-in sidestep) | Medium | Medium |
| **T8. `checkVisibility`, `targetKnowledge` & Cause-0** | **Done** | Perception | **High** (smoke/foliage work; no stale-contact cheats) | Low | Medium |
| **T9. Proximity Suppression & Suppress Rework** | **Done** | Suppression | **High** (effective suppressive fire & cover recovery) | Low | Medium |
| **T10. Local Defensive Smoke & Frag Arcs** | Pending | Grenades & CQB | Medium–High (reliable uphill smoke & fast CQB throws) | Low | Medium |
| **T11. Time-Sliced Scheduler & Targeted Hearing** | Pending | Engine / Perf | Medium (smoother FPS + subsonic/launcher hearing) | Low | Medium |
| **T12. Config Polish & Scenario Benchmark Suite** | Pending | Quality / DX | High confidence for future tuning | Low | Low–Med |
