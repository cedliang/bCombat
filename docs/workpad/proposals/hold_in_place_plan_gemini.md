# A hold begun where he stands: Gemini's build plan

**Unreviewed proposal.** Written by Gemini (neon, xhigh) on 26 December 2026, reading `master` at `0adbd219` without running anything. Nobody has checked it against the code or a run. Treat every statement as a claim to be tested, and its file and line numbers as of that commit. Filed for the builder who takes the work up. [Index](README.md)

**The question put to it:** How a hold begins and ends today, the situations that begin none and should, what such a hold may ask of the engine, player-led squads, a stopped squad against one that moves on, the end of the hold, and the first playable step.

---

## Summary for the coordinator

Build **hold in place** as one small, unscheduled entry point in `addons/main/lib/owner.sqf` (`bcombat_fnc_cover_hold_in_place`) behind a re-registered `bcombat_dev_body` switch (isolated by a script variable `bcombat_hold_in_place`), feeding the existing `"move"` claim, `bcombat_fnc_cover_hold_begin`, `bcombat_fnc_corner_consider`, and `bcombat_fnc_task_rejoin`—with no second controller and no new task script.

Ship four bounded causes in Step 1: (1) reactive `"stay"` behind full cover (or a corner-hopeful edge) in `addons/main/lib/suppression.sqf`, using `bcombat_fnc_cover_lock` when leaderless; (2) waypointless or static-waypoint stationary leaders taking reactive cover in `addons/main/lib/task.sqf`; (3) already-covered soldiers at a settled halt (where `bcombat_fnc_cover_collect` exits early) via a small hook in `addons/main/lib/maintenance.sqf` so stream H stays out of `addons/main/lib/halt.sqf`; and (4) unblocking `bcombat_fnc_raise_in_cover_free` and `addons/main/lib/corner.sqf` for player-led soldiers in owned holds (without attack pulsing) and for `"squad stopped"` followers whose leader holds bCombat cover.

Disagree with `docs/workpad/workplan.md` on sequencing: do not wait for the long-memory step or bundle the first merge with the watching corner. Reactive `"stay"` and settled halts already have live contact, and mixing new `STOP` creation with watching-corner geometry hides which change caused any firepower drop or stall.

**Three things most likely to go wrong:**
1. **Prone duck cutting firepower behind low barriers:** giving `doStop` to a `"stay"` behind low cover flips `currentCommand` off `"MOVE"`, activating `bcombat_fnc_stance_set`'s prone duck (the exact 1.95 → 0.71 rounds/s loss seen in `docs/plans/leaderless_cover.md`). Gate reactive `"stay"` holds off low cover unless already stationary and corner-eligible.
2. **Low urban corner conversion without watching corners:** on Altis, 84% of blind holds are screened by another house (`docs/research/holds_and_places.md`); Step 1 will create more holds and some more turns, but alone will not cure corner rarity.
3. **Stalling active `MOVE` routes or yanking player-placed men:** starting a long halt hold on a moving leader or holding a player-detached soldier (`formLeader == self`) will stall advances or undo a player's `Move` order.

---

## 1. Every way a hold begins today and every way it ends

Every active hold on `master` (v1.30) is owned by one `"move"` claim in `bcombat_owner` (`addons/main/lib/owner.sqf`). There are only **three** call sites of `bcombat_fnc_cover_hold_begin` across `addons/main/`.

### How a hold begins today

| Path | Code site | Preconditions | Commands issued by bCombat |
| --- | --- | --- | --- |
| **Arrival of a cover move** (reactive `"incoming fire"` / `"hit"` / `"request"`, Halt `"halt"`, Contact `"contact"`, voluntary free positioning `"halt"` + `"sighting"`, or hold-to-hold transfer `"position"`) | `bcombat_fnc_task_move_to_cover` and `_hopOnEnd` (`addons/main/lib/task.sqf`) → `bcombat_fnc_cover_hold_begin` (`addons/main/lib/owner.sqf`) | `_arrived` and `_shouldHold` (`!isNull _anchor || _priorMove isNotEqualTo []`). `bcombat_fnc_cover_claim_move` already took `"move"` at launch (`bcombat_fnc_cover_launch`). | **Led squad:** `doStop _unit` via `bcombat_fnc_owner_move_order` (installs group `CommandChanged` EH via `bcombat_fnc_owner_watch_group`), optional `doWatch _perceivedPos` if `isNull assignedTarget _unit`; starts `bcombat_fnc_cover_attack_watch` and `bcombat_fnc_corner_consider`.<br>**Leaderless AI (`bcombat_fnc_cover_unled`):** `setDestination [ASLToAGL getPosASL _unit, "DoNotPlan", true]` + `forceSpeed 0.01` via `bcombat_fnc_cover_lock`; starts `bcombat_fnc_cover_lock_check` and `bcombat_fnc_corner_consider` (though `bcombat_fnc_corner_barred` currently blocks locked holds). |
| **Preempted Contact Cover walk choosing `"stay"`** | `bcombat_fnc_evasive_cover` (`addons/main/lib/suppression.sqf`) → `bcombat_fnc_task_hold_here` (`addons/main/lib/task.sqf`) → `bcombat_fnc_cover_hold_begin` | Only when `_contactLeg` is true (`bcombat_fnc_task_move_to_cover` running with `trigger == "contact"`). | `bcombat_fnc_task_clear` (`_handoff = true`) → `bcombat_fnc_task_move_to_cover_cleanup` issues `doStop _unit` via `bcombat_fnc_owner_move_order` if the walk `MOVE` is intact; if `bcombat_fnc_cover_owns_stop` holds, `bcombat_fnc_cover_adopt` + `bcombat_fnc_cover_hold_begin` (`maxHold = 30 s`); else `bcombat_fnc_owner_release` (no command, no hold). |
| **Contact hold upgraded in place to a Halt hold** | `bcombat_fnc_cover_exit_reason` (`addons/main/lib/task.sqf`) → `bcombat_fnc_cover_adopt` + `bcombat_fnc_cover_hold_begin` | Existing `"contact"` hold when `bcombat_allow_halt_cover` is true and `bcombat_fnc_group_halt_state` becomes halted. | None (keeps existing `STOP`). Updates `maxHold` to `300 s`, sets halt epoch, spends `"review"`; because `count _hold >= 8`, does not reset `holdAt` or re-run `bcombat_fnc_corner_consider`. |

*State transition (not a new hold):* When Arma names a new AI leader for a `bcombat_fnc_cover_lock` hold, `bcombat_fnc_cover_lock_review` (`addons/main/lib/owner.sqf`) issues `doStop _unit` via `bcombat_fnc_owner_move_order`, restores `forceSpeed` via `bcombat_fnc_cover_unpause`, starts `bcombat_fnc_cover_attack_watch`, and schedules `bcombat_fnc_task_rejoin` after `0.3 s` (forcing immediate rejoin if `bcombat_leaderless_cover == 2`).

### How a hold ends today

All ordinary releases call `bcombat_fnc_owner_release` (`addons/main/lib/owner.sqf`), which runs `bcombat_fnc_cover_unpause` (restoring `forceSpeed` from `bcombat_cover_pause` if set) and `bcombat_fnc_corner_release` (ending any corner routine, `step.sqf` stride, lean handoff, weapon hush, and weak kneel).

| End path | Code site | Trigger / condition | Commands issued by bCombat |
| --- | --- | --- | --- |
| **External order during `STOP`** | `bcombat_fnc_owner_on_command_changed` (`addons/main/lib/owner.sqf`) | Group `CommandChanged` fires `> 3` frames (`bcombat_owner_own_frames`) after bCombat's `STOP`, not `cover_locked`, and `!(currentCommand in ["STOP","ATTACK","ATTACKFIRE","ATTACK AND FIRE"])`. | **None** (drops claim and cover blacklist only; avoids issuing commands inside `CommandChanged`). |
| **Leaderless lock exit** | `bcombat_fnc_cover_lock_review` (`addons/main/lib/owner.sqf`, 0.2 s loop & `task_rejoin`) | Grenade, out of scope, driven movement / `bcombat_leaderless_cover` off, changed `forceSpeed`, `!is_ai_unit`, `!can_reposition`, `> 3 m` from `holdAt`, new leader is a player (`"player leads"`), or new order after promotion (`!cover_lock_free`). | **Speed restore only** (`forceSpeed` restored via `bcombat_fnc_cover_unpause`); no movement order. |
| **Ordinary rejoin — hard release** | `bcombat_fnc_task_rejoin` (`addons/main/lib/task.sqf`, called by `maintenance_tick` every 3 s, `maintenance_release_out_of_scope`, `task_self_clear`/`task_clear`, `cover_expire`, `voluntary_commit`, `position_landing`, `cover_lock_review`) | Dead/remote; `"grenade"`; `"move ended"` (`_holdUntil < 0`); `"out of scope"`; `"STOP replaced by ..."`; `"max hold reached"` (`30 s` anchor / `15 s` priorMove / `300 s` halt member / `120 s` halt leader, unless `bcombat_fnc_cover_reassess` grants one `+10 s` extension); `"player-led"` (setting off); `"nothing to return to"`; `"anchor too far"` (`> 80 m`); `"not eligible"`; `"cannot reposition"`; `"order replaced"`; `"resume duty"`; `"duty changed"`. | Releases claim first, then issues one of: `doFollow _anchor`, `doFollow _leader`, `doFollow _unit` (`doFollow self`, including editable shared `routeGroup`), or `doMove _priorMove` (via `bcombat_fnc_owner_move_order`, preserving valid `bcombat_search_move`); **none** if dead/remote, `STOP` already replaced, or ineligible.<br>*Retention (does not end hold):* kept as `"retained"` while `_hasBuriedStop` and ineligible/locked/leaderless, or as `"squad stopped"` when `_inScope` and `bcombat_fnc_cover_handback_target` returns `objNull` (except `"grenade"`, which uses `bcombat_fnc_grenade_follow_target`).<br>*Existing bug noted in `docs/plans/dev_adoption.md`:* if `!_inScope` and `_nobodyToFollow`, the claim drops with `"none"`, leaving `STOP` unowned. |
| **Ordinary rejoin — threat/duty exit** | `bcombat_fnc_cover_exit_reason` → `bcombat_fnc_task_rejoin` (`addons/main/lib/task.sqf`) | `"contact or slot lost"`; `"squad moving"` (halt epoch changed while suppression `<= 25`); `"combat over"` (halt hold left `COMBAT`); `"threat lost"` (quiet + no fresh own threat in `10 s` / `60 s` halt + no squadmate contact in `10 s` via `bcombat_fnc_squad_contact`; may defer once to `bcombat_fnc_initiative_try` in waypointless free holds); `"order resumed"` (quiet + `priorMove` only); `"covered"` (leader `+5 m` quiet / `+10 m` under fire + firing squadmate within `100 m`); `"leader moved off"` (unexposed or `4 s` covering-fire wait expired). | Same hand-back as ordinary rejoin (`doFollow anchor/leader/self`, `doMove priorMove`, or retained `"squad stopped"`). |
| **Replacement cover move** | `bcombat_fnc_cover_claim_move` (`addons/main/lib/owner.sqf`) via `bcombat_fnc_cover_launch` (`addons/main/lib/task.sqf`) | New `bcombat_fnc_task_move_to_cover` commits (reactive cover or voluntary `"position"` transfer). If launch vetoes before claiming, prior hold survives via `heldPolicy`. | `bcombat_fnc_cover_unpause`, then `doMove` / `moveTo` (`bcombat_fnc_cover_travel`) or direct hop (`playMoveNow` + `disableAI MOVE/TARGET/AUTOTARGET` in `addons/main/lib/hop.sqf`). |
| **Locality loss** | `bcombat_fnc_on_unit_local` (`addons/main/lib/unit.sqf`) | Unit ceases to be local. | **None** (`task_clear`, `hop_stop`, `corner_release`, `step_stop`, `cover_blacklist_release`, `cover_lock_forget`, `owner_clear`, `owner_unwatch_group`; engine drops `doStop`/`doMove` on `setGroupOwner`, recorded in `docs/command_ownership.md` §4.6). |
| **Preempted move / hop order loss** | `bcombat_fnc_task_move_to_cover_cleanup` → `bcombat_fnc_cover_end_leg` (`addons/main/lib/task.sqf`); `hop_end` (`addons/main/lib/hop.sqf`) | Move interrupted with foreign order uncovered under `ATTACK`, or hop ended `"order"`. | `bcombat_fnc_attack_pulse` (`setUnitCombatMode "BLUE"` and back) in `cover_end_leg`, then `owner_release` with no movement command. |

---

## 2. Situations that begin no hold today and should

1. **Reactive `"stay"` under incoming fire (`bcombat_fnc_evasive_cover` in `addons/main/lib/suppression.sqf`, `bcombat_fnc_cover_held` in `addons/main/lib/utility.sqf`).**
   - *Who meets it:* Any stationary soldier (`!inMotion`) already behind close hard cover (`<= 3 m`, or inside a `House`) when bullets arrive. `"stay"` gets `45` (low) or `55` (full) plus `bcombat_cover_stay_bonus` (`20`) and beats moving. Outside an active `"contact"` walk, it records `bcombat_cover_meta` and `bcombat_evasive_cover` (`3 s` duck) and starts **no hold**, so `bcombat_fnc_corner_consider` never runs.
   - *Repository figures:* In `docs/plans/funnel_logging.md` (24v24 fights on `ab1-1b265939d21c`, west scene), reactive cover chose `"stay"` **236.0 times per mission** (plus **54.0** `"protected cache"` hits) against **103.5** chosen cover runs—more than double the cover runs. (Caveat: `"stay"` counts repeated incoming-bullet windows on the same soldier, not distinct soldiers.) In `docs/plans/leaderless_cover.md`, `"stay"` behind low barriers fired 69–71 times under `STOP` and 89 times under `MOVE` across 4 ambush missions.

2. **Stationary soldier already in cover when the squad halts or fights without a waypoint (`addons/main/lib/halt.sqf`, `addons/main/lib/cover.sqf`, `addons/main/lib/voluntary.sqf`, `addons/main/lib/position.sqf`).**
   - *Who meets it:* A settled soldier in `COMBAT` who knows a fresh enemy and already stands behind close hard cover (`<= 3 m`). `bcombat_fnc_cover_collect` (`addons/main/lib/cover.sqf`) runs `bcombat_fnc_unit_in_cover` (0.60 m probe within 3 m) and immediately returns `[]`, so `bcombat_fnc_halt_try` never starts a move or hold; even if open at 0.60 m, `bcombat_halt_min_travel` (`3 m` in `addons/main/lib/halt.sqf`) rejects nearby spots. `bcombat_fnc_voluntary_free` (`addons/main/lib/voluntary.sqf`, `addons/main/lib/position.sqf`) demands waypointless + `currentCommand == ""` + `unitReady` + unspent personal sighting + a direct shot from the static spot, which tall corners fail.
   - *Repository figures:* In `docs/plans/cover_to_cover.md` (22 `waypointless_shift_24v24` fights), free soldiers spent **58% of living seconds with no command at all** (vs 26% in a hold, 10% in `ATTACK`, 6% in formation) and **66% screened and seeing nobody**; Halt Cover ran **3 times per fight** and voluntary positioning **6 times**, vs **107** incoming-fire runs. In `docs/plans/alarm_renewal.md` (170 24v24 fights), **28–29%** of late free-standing follower time was within 8 m of a stationary formation slot. No figure yet isolates how many of those free seconds sit within `2.2 m` of a corner on Altis (the real-ground count has not run).

3. **Waypointless or static-waypoint stationary leader arriving at reactive cover (`bcombat_fnc_cover_launch` and `bcombat_fnc_task_move_to_cover` in `addons/main/lib/task.sqf`).**
   - *Who meets it:* A group leader with no active `MOVE` command (no waypoint, completed waypoint, or `HOLD`/`GUARD`/`SENTRY`) who runs to cover under `"incoming fire"`, `"hit"`, or `"request"`. `bcombat_fnc_cover_launch` sets `_anchor = _unit` only when `_trigger == "halt"`; under reactive triggers `_anchor` stays `objNull` and `_priorMove` stays `[]`, so `_shouldHold` is false, the leader logs `"arrived / nothing to return to"`, and no hold or corner routine starts.
   - *Repository figures:* `docs/plans/funnel_logging.md` records **3.0 `"arrived: nothing to return to"` per 24v24 fight** against **77.0 `"holding"`** (~3.7% of arrivals; 34 of 149 in the test suite).

4. **Follower retained in `"squad stopped"` while his leader holds cover (`bcombat_fnc_task_rejoin` in `addons/main/lib/task.sqf`, `bcombat_fnc_raise_in_cover_free` in `addons/main/lib/predicates.sqf`, `bcombat_fnc_corner_judge` in `addons/main/lib/corner.sqf`).**
   - *Who meets it:* Strictly, this soldier *already has* a hold (`STOP` retained), so this is a **hold-blocking bug rather than a missing hold**—worth separating clearly. When a follower's 30 s reactive hold reaches `maxHold` (or `"threat lost"`) while his leader holds bCombat cover, `bcombat_fnc_cover_handback_target` returns `objNull`, `task_rejoin` retains his `STOP` as `"squad stopped"`, and both `bcombat_fnc_raise_in_cover_free` (which rejects `retained == "squad stopped"` and `time >= _maxHold`) and `bcombat_fnc_corner_judge` (which ends the routine at `_maxHold`) shut off his corner routine and blind looks for the rest of the leader's hold. Unlike a `"contact"` hold, a reactive hold never upgrades to a halt hold when `bcombat_fnc_group_halt_state` turns true.
   - *Repository figures:* No direct count of `"squad stopped"` seconds exists in the repository; individual cases are documented in `docs/research/cover_departures.md`, and `docs/plans/alarm_renewal.md` measures 28–29% late free-standing follower time near a stopped leader's slot.

5. **Leaderless AI soldier standing in cover (`bcombat_fnc_cover_lock` in `addons/main/lib/owner.sqf`, `bcombat_fnc_evasive_cover` in `addons/main/lib/suppression.sqf`, `bcombat_fnc_corner_barred` in `addons/main/lib/corner.sqf`).**
   - *Who meets it:* A soldier whose squad leader just died while he already stands behind cover. Because `"stay"` starts no hold, `bcombat_fnc_cover_lock` never runs, and Arma walks him toward the dead leader's slot (`30/30` walked toward the dead man in `docs/research/leaderless_squad.md`). Even when a leaderless soldier *does* reach a locked hold, `bcombat_fnc_corner_barred` refuses `"no leader"`.
   - *Repository figures:* `docs/research/leaderless_squad.md` (32 24v24 fights, 284 men, 3,955 leaderless man-seconds): **11%** of leaderless time is `"Free, standing"` and **12%** `"Free, firing or moving"` (vs **22%** active hold, **39%** expired hold); leaderless intervals last `>= 30 s` for a third of squads and `> 60 s` for a tenth. In 80 m ambushes (`docs/plans/leaderless_cover.md`), 16–18% of cover requests occur under a dead leader (~1–3% in 24v24).

6. **Player-led squad soldier standing at cover (`addons/main/lib/maintenance.sqf`, `addons/main/lib/predicates.sqf`, `addons/main/lib/corner.sqf`).**
   - *Who meets it:* Every subordinate in a player's squad. Already-covered men get no hold on `"stay"` or halt (and `bcombat_allow_player_group_halt_cover` defaults off); even when a reactive cover move *does* start a hold (on by default via `bcombat_allow_player_group_cover`), `bcombat_fnc_raise_in_cover_free` and `bcombat_fnc_corner_judge` exclude `is_player_led`. As `docs/plans/dev_adoption.md` notes, a player-led holder currently polls `bcombat_fnc_corner_tick_ask` at 5 Hz only to fail `"not permitted"`.
   - *Repository figures:* None from real fights (automated fights have no human players; `tools/test_harness/bcombat_test.VR/tests/test_halt_player_squad.sqf` and `docs/plans/player_squad_halt_cover.md` are synthetic).

7. **Post-hold soldier still standing beside cover (`docs/research/holds_and_places.md`).**
   - *Who meets it:* A soldier whose blind hold ended `"threat lost"` or at cap and who stays within `3 m` of the wall (21–24% of exits in `docs/research/holds_and_places.md`; 25% of those who walked away were back within `3 m` in 20 s). Until shot at again, he sits free beside cover with no hold.

---

## 3. What a hold where he stands may ask of the engine

The hold where he stands must use the **exact same engine primitives and ownership record** as an arrival hold—nothing heavier, and zero `disableAI` locks.

### Engine commands, locks, and owners

| Mechanism | Command | Owner | Engine facts & repository record |
| --- | --- | --- | --- |
| **Stop & formation detach (led soldier)** | `doStop _unit` via `bcombat_fnc_owner_move_order` | `"move"` claim in `bcombat_owner` (`addons/main/lib/owner.sqf`), `value = ["STOP", _pos]` | Sets `currentCommand == "STOP"`, holds position against formation/waypoint pull without altering group formation or waypoints, allows turning and firing (`docs/command_ownership.md` §4.7: firing/`doTarget`/`suppressFor` keep `STOP` and fire no `CommandChanged`). Supports `step.sqf` strides (`setDestination [mark, "LEADER DIRECT", false]` + `playMoveNow`, ending with `setDestination [pos, "DoNotPlan", true]`), which never clear `STOP`. Deliberately does **not** call `bcombat_fnc_order_own` (`bcombat_fnc_order_reading` in `addons/main/lib/movement.sqf` already classifies owned `STOP` as `"own"`). |
| **External-order detection** | Group `CommandChanged` EH via `bcombat_fnc_owner_watch_group` / `bcombat_fnc_owner_on_command_changed` | `bcombat_owner_watch` on `group _unit` (`addons/main/lib/owner.sqf`) | Fires for any mission/leader/player `doStop`, `commandStop`, `doMove`, `doFollow`, or Return to Formation; changes `> 3` frames (`bcombat_owner_own_frames`) after bCombat's `STOP` drop the claim immediately with no command (`docs/command_ownership.md` §4.1, §4.3). Engine `ATTACK` stacks over `STOP` without clearing it (`docs/command_ownership.md` §4.9). |
| **Stop without a leader (leaderless AI)** | `setDestination [ASLToAGL getPosASL _unit, "DoNotPlan", true]` + `forceSpeed 0.01` (`bcombat_cover_pause_speed`) via `bcombat_fnc_cover_lock` | `"move"` claim with `lock = "hold"`, `lockOrder`, and `bcombat_cover_pause` snapshot (`addons/main/lib/owner.sqf`) | While leader is dead, Arma drops `doStop`/`doMove`/`doFollow` completely (`0/52` taken, `AGENTS.md` §4, `docs/research/leaderless_squad.md`). `forceSpeed 0.01` held `15/15` within `1 m` while leaving turning and firing intact, keeps mission `forceSpeed 0` distinguishable via `bcombat_fnc_speed_beneath`, and `setDestination DoNotPlan` stopped snap-back (`0/24` vs `9/24`, `docs/plans/leaderless_cover.md`). |
| **AI feature locks** | **None.** Do not call `disableAI "MOVE"`, `"PATH"`, `"ANIM"`, `"TARGET"`, or `"AUTOTARGET"`. | — | `disableAI "MOVE"` stopped `15/15` from turning or firing (`docs/plans/leaderless_cover.md`); `disableAI "PATH"` cannot be told from a mission `PATH` lock (`docs/plans/leaderless_cover.md`); `disableAI "ANIM"` breaks mission pose ownership (`addons/main/AGENTS.md`). |
| **Spot reservation** | `bcombat_fnc_cover_blacklist_add` (`[_unit, _pos, _ttl]`) | `bcombat_cover_blacklist` on `group _unit` (`addons/main/lib/cover.sqf`) | Prevents squadmates from picking the holder's standing spot; cleared on `bcombat_fnc_owner_release` via `bcombat_fnc_cover_blacklist_release`. |
| **Stance** | **None at hold entry.** Leave stance to native/suppression and later `bcombat_fnc_corner_kneel` (`setUnitPosWeak "Middle"`). | `bcombat_stance` (`addons/main/lib/suppression.sqf`, `addons/main/lib/corner.sqf`) | Unlike a cover run, he is not running anywhere; forcing `"Up"` would stand a crouched man behind a wall. |
| **Hand-back** | `doFollow _anchor` / `doFollow _leader` / `doFollow _unit` (`doFollow self`) / `doMove _priorMove` preceded by `bcombat_fnc_order_own` | `bcombat_fnc_task_rejoin` (`addons/main/lib/task.sqf`) after `bcombat_fnc_owner_release` | Claim is released *before* issuing hand-back because `CommandChanged` can fire synchronously inside `doFollow`/`doMove` (`addons/main/lib/owner.sqf`, `docs/command_ownership.md` §4.1). `doFollow self` clears a waypointless leader's `STOP` and preserves editable `MOVE` routes (`docs/command_ownership.md` §4.8, `49/49` in `docs/research/cover_departures.md`). Caveat recorded in `docs/command_ownership.md` §4.8: if the squad already marched past a stopped leader on `MOVE`, `doFollow self` failed to clear his `STOP` in one probe. |
| **Attack suppression while seated** | `bcombat_fnc_attack_pulse` (`setUnitCombatMode "BLUE"` and restore in one unscheduled frame) | `bcombat_fnc_corner_keep` (`addons/main/lib/corner.sqf`), AI-led only (`bcombat_fnc_corner_may_pulse`) | Already shipped for seated corners; **never** run on player-led squads. |

**Unverified engine interaction to keep out of Step 1:** Whether `step.sqf`'s `setDestination [mark, "LEADER DIRECT", false]` + `playMoveNow` carries a soldier cleanly while `forceSpeed 0.01` (`bcombat_fnc_cover_lock`) is active is **unverified**. Step 1 should give leaderless `"stay"` soldiers `bcombat_fnc_cover_lock` (so they stop walking to the dead leader and promote cleanly to `STOP` once a leader is named), while leaving `bcombat_fnc_corner_barred`'s `"no leader"` guard in place until a VR probe tests `step.sqf` under `forceSpeed 0.01` (matching the separate leaderless-corner step in `docs/workpad/workplan.md`).

### Single atomic entry helper

Add one unscheduled function `bcombat_fnc_cover_hold_in_place` in `addons/main/lib/owner.sqf` (wrapped with `if (canSuspend) exitWith { [bcombat_fnc_cover_hold_in_place, _this] call CBA_fnc_directCall }`):
1. Validate `bcombat_fnc_is_ai_unit`, `local group _unit`, `bcombat_fnc_can_reposition`, `bcombat_fnc_can_move_to_cover`, `!([_unit] call bcombat_fnc_grenade_evading)`, `!([_unit] call bcombat_fnc_cover_moving)`, `!([_unit, "move"] call bcombat_fnc_owner_holds)`, and `[_unit, _priority, "move"] call bcombat_fnc_owner_may_act`.
2. If an initiative task is running (for reactive `"stay"` at `bcombat_task_prio_cover`), yield only movement-owning initiative (`bcombat_fnc_task_peek`) via `bcombat_fnc_task_yield_initiative`; leave a running `bcombat_fnc_task_fire` undisturbed (consistent with `bcombat_fnc_task_fire` coexisting with an owned `STOP`).
3. Resolve `_anchor`, `_priorMove`, `_sharedRoute`, and `_duty` with the same rules as `bcombat_fnc_cover_launch`, plus `_anchor = _unit` for a stationary waypointless or `HOLD`/`GUARD`/`SENTRY` leader. Require `!isNull _anchor || _priorMove isNotEqualTo []` (never create an unreleasable `STOP`).
4. Clear any fire pause (`bcombat_fnc_stop_clear`), set `"trigger"` and optional `"halt"` epoch on `"cover"`, call `bcombat_fnc_cover_claim_move`, then issue `bcombat_fnc_cover_lock` (if `bcombat_fnc_cover_unled`) or `[_unit, _pos, "STOP"] call bcombat_fnc_owner_move_order`.
5. Reserve `_pos` via `bcombat_fnc_cover_blacklist_add`, compute `_quiet` and `_maxHold`, call `bcombat_fnc_cover_hold_begin`, and log `"holding"` via `bcombat_fnc_owner_log`.

No task script is spawned, avoiding the multi-frame scheduling gap between admission and launch.

---

## 4. Player-led squads

### What each player order means for a hold in place

From `addons/main/lib/movement.sqf` (`bcombat_fnc_player_order_free`, `bcombat_fnc_group_halt_state`), `addons/main/lib/predicates.sqf` (`bcombat_fnc_can_reposition`, `bcombat_fnc_can_auto_target`, `bcombat_fnc_may_open_fire`), `addons/main/lib/owner.sqf`, `addons/main/lib/corner.sqf`, and `docs/plans/player_squad_halt_cover.md`:

| Player order | Engine state visible to bCombat | Required effect on a hold in place |
| --- | --- | --- |
| **Move (`1-x` / map click)** | `currentCommand == "MOVE"`, `planMode` is `"LEADER PLANNED"` / `"DoNotPlan"` (not formation). | `player_order_free` is **false** → never start a hold. If already holding, `CommandChanged` releases the claim at once with no command; `corner_judge` / `step_locked` abort in the same frame. |
| **Arrived at player Move (detached)** | `currentCommand == ""`, `formLeader _unit == _unit` (self-led, detached from player's formation). | `player_order_free` is **false** (`_unit != formLeader _unit` fails) → **must NOT start a hold in Step 1.** Starting a hold and later calling `doFollow leader` in `task_rejoin` would undo the player's placement and yank him back to the player. (Whether `doFollow self` preserves detachment without rejoining formation is **unverified**.) |
| **Stop (`1-6`)** | `currentCommand == "STOP"` without `cover_owns_stop`. | `can_reposition` is **false** → never start a hold. If already holding, `CommandChanged` drops bCombat's claim so the player's `STOP` stands (`docs/command_ownership.md` §4.1). |
| **Return to Formation (`1-1`)** | Fires `CommandChanged` (`"JOIN"` / `""` / formation `"MOVE"`). | Immediately releases bCombat's `STOP` claim with no command (`owner_on_command_changed`); soldier rejoins player. *(Recorded in `docs/plans/player_squad_halt_cover.md` as **unverified** with a real human client in hosted MP—harness uses a pinned AI leader.)* |
| **Engage / Attack (`3-4` / `2-x`)** | `currentCommand in ["ATTACK","ATTACKFIRE","ATTACK AND FIRE","FIRE"]`. | `player_order_free` is **true** for reactive cover (`"stay"` may protect him briefly), **but** `bcombat_fnc_corner_may_pulse` (`addons/main/lib/corner.sqf`) **must stay false for `is_player_led`**: pulsing `setUnitCombatMode "BLUE"` would cancel the player's explicit Engage/Attack order. |
| **Target (`2-x`)** | Living `assignedTarget _unit`. | `bcombat_fnc_can_auto_target` never overwrites it. Inside `bcombat_fnc_corner_barred` (`addons/main/lib/corner.sqf`), `bcombat_corner_ask_squad` currently sets `_blind = true` to let AI-led holders look at another enemy when the assigned one is unseen; for a player-led soldier with a living `assignedTarget`, keep `_blind = false` so he never turns his corner away from the enemy the player told him to watch/shoot. |
| **Hold Fire / Never Fire (`3-1`/`3-2`)** | `combatMode` or `unitCombatMode` in `["BLUE","GREEN"]`. | `bcombat_fnc_may_open_fire` is false; `corner_judge` aborts turns (`"hold fire"`), returns him behind cover, and ends the routine. |
| **Stance (`7-6`/`7-7`/`7-8`)** | Strong `unitPos` (`"UP"` / `"MIDDLE"` / `"DOWN"`). | `corner_kneel` and `corner_judge` refuse or immediately abort on any mission/player stance other than `"AUTO"` / `"MIDDLE"`. |
| **Player walking away (implicit order)** | `group_halt_state` tracks player stillness (`< 0.5 m/s` for `bcombat_halt_player_settle = 10 s`, breaks at `bcombat_halt_player_break = 3 m`). | Halt hold releases on `"squad moving"` at `3 m`; reactive hold releases on `"leader moved off"` at `5 m` quiet / `10 m` under fire. |

### The least that must be true so a player does not feel his soldier was taken from him

1. **Instant yield to every explicit order:** `CommandChanged` drops the claim with zero bCombat commands; `corner_judge` checks `step_locked`, `step_sent`, stance, and `may_open_fire` every frame.
2. **Zero cancellation of player Engage or Target:** `bcombat_fnc_corner_may_pulse` remains false for `is_player_led`; no `doTarget` overwrite; no corner turn away from a live player `assignedTarget`.
3. **Settings hierarchy preserved:** Reactive `"stay"` holds and routines inside owned holds require `bcombat_allow_player_group_cover` (default ON); quiet/halt holds in place require `bcombat_allow_player_group_halt_cover` (default OFF) **plus** `player_order_free` and the `10 s` player settle.
4. **Prompt return when the player moves:** Never hold a player-led soldier under `"squad stopped"` or a `cover_reassess` extension; release within one `maintenance_tick` (3 s—already accepted in `docs/plans/player_squad_halt_cover.md`, though 0–3 s lag should be watched in play; shortening to 1 s on player departure is an easy follow-up if felt). Keep `bcombat_fnc_cover_lock_review` releasing on `"player leads"` when a player inherits a leaderless squad.
5. **Strict isolation from AI-only loops:** Never run `voluntary.sqf`, `position.sqf`, `stride.sqf`, `unstuck_unit`, or `combat_order_return` on player-led squads (preserving `test_halt_player_squad`'s zero-AI-calls guarantee).

---

## 5. A squad on a waypoint that has stopped, against one that moves on

A soldier may read only what his squad's engine state and his own state show—never future mission scripts or unperceived enemies. Research in `docs/research/native_formation.md` and `docs/research/movement_semantics.md` already ruled out naive single-tick signals:

- `formationTask` returned `"NOTHING"` on `73,160 / 73,160` samples (useless).
- `getUnitState` returned `"WAIT"` on `3,411 / 3,411` AWARE samples even at `5 m/s` (useless).
- Single-tick `velocity < 0.3` / `unitReady` / `currentCommand == ""` on followers: `21 / 24` native followers on a live `MOVE` waypoint paused up to `9–18 s` (matching endpoint state continuously for `4–8 s`) and resumed unaided; leaders on `MOVE` pause in `~2 s` pieces (`docs/research/closed_contact_prototypes.md`).
- Follower `expectedDestination` projects `5 × reference_velocity` (`16.67 m` at `0.67–3.33 m/s`) ahead of the slot (`docs/research/native_formation.md`), so a stationary follower can read a `FORMATION PLANNED` point `26 m` away while his leader moves.
- `currentWaypoint` index alone stays unchanged when a mission appends a new waypoint after completion (`32 / 32` groups in `docs/research/native_formation.md`).

### How the soldier tells stopped from moving on

Combine three checks already proven in `addons/main/lib/movement.sqf`:

1. **Squad waypoint record (`bcombat_fnc_group_get_waypoint` → `[_wpPos, _wpRadius, _wpType, _done]`):**
   - *Non-combat waypoint* (`GET IN`, `UNLOAD`, `LOITER`, `DISMISS`, `SUPPORT`, etc.): `bcombat_fnc_can_move_to_cover` returns false → never hold.
   - *Static waypoint* (`HOLD`, `GUARD`, `SENTRY`): squad is meant to hold the waypoint area (`bcombat_fnc_leash_area` clips to `_wpRadius`); still check leader motion so a squad walking *into* a `HOLD` waypoint is treated as moving on until settled.
   - *No active waypoint* (`_done == true`): stopped unless the leader is moving (`velocity >= 0.5`) or on a scripted `doMove` (`!unitReady`, `currentCommand == "MOVE"`, `LEADER PLANNED`).
   - *Active route waypoint* (`MOVE`, `SAD`, `DESTROY`, `_done == false`): decide from the leader's settled state below.

2. **Leader's settled state (`bcombat_fnc_group_halt_state`):**
   - Tracks `[currentWaypoint _grp, count waypoints _grp, waypointPosition]` (catching appended and moved waypoints) plus leader speed `< 0.5 m/s` and "nowhere to go": `unitReady _ldr || currentCommand _ldr in ["STOP","JOIN"] || in_engine_attack _ldr || [_ldr,"move"] call owner_holds || [_ldr] call cover_moving`, held continuously for `bcombat_halt_settle = 3 s` (AI) or `10 s` (player).
   - **Crucial engine fact recorded in `addons/main/lib/movement.sqf`:** a leader walking to a `MOVE` waypoint reads `!unitReady` through every COMBAT pause of the walk (VR probe). Therefore a marching leader who pauses for 2–10 s in COMBAT keeps `group_halt_state == [false, _epoch]`, preventing halt-in-place holds from slapping `STOP` onto a moving squad or blocking `stride.sqf` and `bcombat_fnc_combat_order_return` (`addons/main/lib/combat_order.sqf`, which waits while any local member holds `"move"`).
   - **Scripted `doMove` without waypoints** (`docs/research/cover_departures.md` "Script"): `_done == true`, yet leader has `currentCommand == "MOVE"` and `!unitReady`, so `group_halt_state` also returns `[false, _epoch]`.
   - **Critical trap on an active `MOVE` waypoint for the leader himself:** because `group_halt_state` treats `[_ldr, "move"] call owner_holds` as "still", a **leader** on an active `MOVE` waypoint must **never** take a 120 s halt-epoch in-place hold (it would self-sustain the halt epoch for 2 minutes). On an active `MOVE` waypoint, a leader may only take a **reactive** hold (`maxHold = 15 s`, releasing on `"order resumed"` once quiet), and only when not actively moving (`!inMotion` and not an explicit private move). When that leader's reactive hold ends and he resumes `MOVE`, `_still` flips false, `_epoch` increments, and every follower's halt-epoch hold immediately ends as `"squad moving"`.

3. **Soldier's own movement order (`bcombat_fnc_is_on_the_move`, `bcombat_fnc_cover_plan`, `bcombat_fnc_halt_block`):**
   - Even if the squad is halted, a soldier with a personal non-formation `MOVE` (`_explicitMove` in `addons/main/lib/utility.sqf`), `velocity >= 0.5` (halt) or `inMotion` (reactive), or `is_command_busy` is moving on and never stopped in place.

---

## 6. The end of such a hold and the way back to the formation, without a second controller

Every in-place hold uses the **single existing controller**: the `"move"` claim in `addons/main/lib/owner.sqf`, `CommandChanged` in `bcombat_fnc_owner_on_command_changed`, `bcombat_fnc_cover_lock_review` (when leaderless), and `bcombat_fnc_task_rejoin` + `bcombat_fnc_cover_exit_reason` in `addons/main/lib/task.sqf`.

### Return target and hand-back by soldier role

| Role at hold start | Recorded in `hold` / `cover` | How `bcombat_fnc_task_rejoin` hands back |
| --- | --- | --- |
| **Formation follower (AI-led or player-led)** | `_anchor = formationLeader _unit` (or `leader _unit` if idle/in `ATTACK`), `_priorMove = []`. | `doFollow _anchor` / `doFollow _leader` via `bcombat_fnc_cover_handback_target`. |
| **Leader on an editable `MOVE` route (reactive `"stay"` only, while stationary)** | `_priorMove = _planned`, `routeGroup = group _unit` (when `bcombat_fnc_cover_waypoint_alignment` matches). | `doFollow _unit` (`doFollow self`), preserving waypoint edits (`docs/command_ownership.md` §4.8, `49/49` in `docs/research/cover_departures.md`). |
| **Stationary waypointless or `HOLD`/`GUARD`/`SENTRY` leader** | `_anchor = _unit`, `_priorMove = []` (extending `cover_launch`'s `"halt"` rule to reactive cover and in-place holds). | `bcombat_fnc_cover_handback_target` returns `_unit` → `doFollow _unit` (`doFollow self`), which clears a waypointless leader's `STOP` (`docs/command_ownership.md` §4.8). |
| **Leaderless AI soldier (`bcombat_fnc_cover_unled`)** | `lock = "hold"`, `forceSpeed 0.01`, no `STOP`. | Before promotion: `bcombat_fnc_cover_unpause` restores `forceSpeed`, no order. On AI promotion: `bcombat_fnc_cover_lock_review` converts to `doStop` (or rejoins if `bcombat_leaderless_cover == 2`). On player promotion: `"player leads"` restores `forceSpeed`, no order. |

### Closing the `"squad stopped"` dead-end without a second controller

Today, when a follower's 30 s reactive hold hits `maxHold` while his leader holds bCombat cover, `task_rejoin` retains his `STOP` as `"squad stopped"` because issuing `doFollow` onto a stopped leader leaves the follower in an unowned `STOP` (`17 / 32` squad fights, `docs/command_ownership.md` §4.8). Yet `bcombat_fnc_raise_in_cover_free` and `bcombat_fnc_corner_judge` then cut off his routine.

Fix this inside the existing hold lifecycle in two lines, rather than inventing a second state:
1. In `bcombat_fnc_cover_exit_reason` (`addons/main/lib/task.sqf`), where `"contact"` holds already upgrade into `"halt"` holds when `group_halt_state` turns true, allow a **follower's** reactive hold (`_unit != leader _unit`, AI-led, `bcombat_allow_halt_cover` on, `isNull _priorMove` / `_priorMove isEqualTo []`) to adopt the group's settled halt epoch when `group_halt_state` is `[true, _epoch]` and `[leader _unit, "move"] call bcombat_fnc_owner_holds` (or the leader is in a mission `doStop` halt) and contact is still fresh. That naturally upgrades his cap to `bcombat_halt_hold_max select 0` (`300 s`) and ties his exit directly to `"squad moving"` the instant his leader walks off!
2. In `bcombat_fnc_raise_in_cover_free` (`addons/main/lib/predicates.sqf`), keep rejecting `"squad stopped"` *only* when the leader is **not** holding bCombat cover (`!([leader _unit, "move"] call bcombat_fnc_owner_holds)`), AND widen `currentCommand _unit in ["STOP", "ATTACK"]` to `["STOP"] + bcombat_engine_attack_commands` (fixing the missing `"ATTACKFIRE"` / `"ATTACK AND FIRE"` gap).

### Preventing re-entry ping-pong and protecting `COMBAT` hand-back

- **Per-soldier cooldown (`bcombat_hold_here_next`):** Whenever an in-place hold ends quietly (`"threat lost"`, `"max hold reached"`, `"resume duty"`, `"combat over"`), set `bcombat_hold_here_next = time + bcombat_halt_retry` (`12 s`, cleared on locality loss in `addons/main/lib/unit.sqf`), bypassed only by reactive incoming fire/hit. Without it, the next `maintenance_tick` (3 s later) would immediately re-hold a soldier standing by the same wall and starve `bcombat_fnc_combat_order_return` (which needs 45 s quiet + free `"move"` claims across the squad).
- **Same-tick guard:** Keep `maintenance_tick`'s `_releasedNow` gate so a soldier released in a tick never enters a halt-in-place hold in the same tick.
- **No blind-hold oscillation:** A halt-in-place hold requires a fresh threat (`< bcombat_halt_threat_fresh = 30 s`, or fresh squadmate sighting `< 10 s` via `bcombat_fnc_squad_contact`), and its exit requires `60 s` without own or squad contact (`bcombat_halt_threat_memory`) or `"squad moving"` or `"combat over"`.

---

## 7. The first playable step, behind `bcombat_dev_body`

### Disagreements with `docs/workpad/workplan.md` and `docs/workpad/proposals/cover_to_cover_no_order_gemini.md`

- **Against `docs/workpad/workplan.md`:**
  1. *Do not wait for the long-memory step.* On v1.30, reactive `"stay"` already has live fire, and `85–94%` of blind holders already have a squadmate sighting `< 10 s` old (`docs/research/holds_and_places.md`). Step 1 can be built, tested, and played immediately.
  2. *Do not bundle the first merge with the watching corner.* Adding `STOP` holds where none existed changes posture, suppression, route hand-back, and player orders. Measure hold-in-place alone on `bcombat_dev_body` before mixing in watching-corner geometry.
  3. *Respect stream file ownership.* `docs/workpad/workplan.md` assigns `addons/main/lib/halt.sqf` and `addons/main/lib/voluntary.sqf` to stream P, and `owner.sqf`, `task.sqf`, `suppression.sqf`, `corner.sqf` to stream H. Place the settled-halt in-place trigger in `addons/main/lib/maintenance.sqf` (right after `bcombat_fnc_halt_try` returns `""` or when `bcombat_fnc_unit_in_cover` is true) so stream H does not collide with stream P's edits to `halt.sqf` / `voluntary.sqf`.
  4. *Keep the switch rule clean.* Register `bcombat_dev_body` as stream H's one dev switch, and add a script variable `bcombat_hold_in_place = true` so benchmarks can isolate hold-in-place even after later stream-H features land behind `bcombat_dev_body`.
- **Against `docs/workpad/proposals/cover_to_cover_no_order_gemini.md`:**
  1. That proposal refused player-led routines and leaderless holds, contradicting maintainer decision row 32 (`docs/workpad/workplan.md`).
  2. It deferred `hold_here` behind a full `voluntary.sqf` + candidate-scoring rewrite, leaving 236/fight `"stay"` decisions and halted-in-cover soldiers unhandled when they require zero new candidate search.

### Contents of Step 1

Everything new runs only when `bcombat_dev_body && bcombat_hold_in_place` is true. With `bcombat_dev_body = false`, `master` is byte-for-byte identical in behaviour to v1.30.

1. **Dev switch (`addons/main/config.sqf`):** Re-register `bcombat_dev_body` under `["bCombat Dev", "Dev Features"]`, label `"Dev: Body & Fighting from Cover"`, default `false`, `isGlobal = 1`. Define `if (isNil "bcombat_hold_in_place") then { bcombat_hold_in_place = true; };` in `addons/main/lib/owner.sqf`.
2. **Owner entry (`addons/main/lib/owner.sqf`):** Add `bcombat_fnc_cover_hold_in_place` as specified in Section 3 (with `bcombat_hold_here_next` cleanup in `addons/main/lib/unit.sqf`).
3. **Entry site A — Reactive `"stay"` (`addons/main/lib/suppression.sqf`, `bcombat_fnc_evasive_cover`):**
   - When `_choice == "stay"` and `!_contactLeg` and `!([_unit, "move"] call bcombat_fnc_owner_holds)` and `currentCommand _unit != "MOVE"` (never slapping `STOP` onto a soldier with a live `MOVE` order):
   - **Prone-duck safeguard:** Only start an in-place hold if `(_payload select 3) get "height" == "full"` **OR** `([_unit, _baseASL, _point] call bcombat_fnc_corner_hope)` is true **OR** `[ _unit ] call bcombat_fnc_cover_unled` is true (holding a leaderless man behind low cover still prevents him walking to the dead leader; for led men behind low cover with no corner hope, skip `STOP` so `bcombat_fnc_stance_set` does not lay firing soldiers prone!).
   - Call `[_unit, "stay", _shooter, bcombat_task_prio_cover, -1] call bcombat_fnc_cover_hold_in_place`.
4. **Entry site B — Waypointless / static-waypoint leader on reactive cover (`addons/main/lib/task.sqf`, `bcombat_fnc_cover_launch`):**
   - Allow `_anchor = _unit` when `isNull _anchor && _priorMove isEqualTo [] && _unit == leader _unit && currentCommand _unit == ""` and the squad waypoint is done or `HOLD`/`GUARD`/`SENTRY` (not just `_trigger == "halt"`).
5. **Entry site C — Already-covered soldier at a settled halt (`addons/main/lib/maintenance.sqf`, plus helper in `addons/main/lib/owner.sqf`):**
   - In `maintenance_tick` (both AI-led and opt-in `bcombat_allow_player_group_halt_cover` player-led branches), when `!_releasedNow`, `!_holdingCover`, `time >= (_unit getVariable ["bcombat_hold_here_next", -1])`, `([_unit] call bcombat_fnc_halt_block) == ""`, `bcombat_fnc_group_halt_state` returns `[true, _epoch]`, `bcombat_fnc_can_move_to_cover` passes, within `"hold"` leash (`bcombat_fnc_leash_area`), and—for a leader—the waypoint is done or `HOLD`/`GUARD`/`SENTRY` (never a live `MOVE` waypoint!):
   - If the soldier has a fresh threat (`< bcombat_halt_threat_fresh`) or fresh squad contact (`bcombat_fnc_squad_contact`) with a valid perceived anchor `_threatASL`, **and** `([_unit, _threatASL, _threat] call bcombat_fnc_unit_in_cover) select 0` is true (the exact case `bcombat_fnc_cover_collect` rejects!), call `[_unit, "halt in place", _threat, bcombat_task_prio_initiative, _epoch] call bcombat_fnc_cover_hold_in_place` with `bcombat_halt_hold_max`. For player-led squads, additionally require `bcombat_fnc_player_order_free`.
6. **Entry site D — Unblocking routines on existing holds (`addons/main/lib/predicates.sqf`, `addons/main/lib/corner.sqf`, `addons/main/lib/task.sqf`):**
   - `bcombat_fnc_raise_in_cover_free`: admit `bcombat_engine_attack_commands` (fixing `"ATTACKFIRE"` / `"ATTACK AND FIRE"`); admit `is_player_led` when `bcombat_allow_player_group_cover` is true; admit `retained == "squad stopped"` while `[leader _unit, "move"] call bcombat_fnc_owner_holds`.
   - `bcombat_fnc_corner_judge` and `bcombat_fnc_corner_barred`: remove the `is_player_led` hard block when `bcombat_allow_player_group_cover` is true; keep `bcombat_fnc_corner_may_pulse` FALSE for `is_player_led`; keep `_blind = false` in `bcombat_fnc_corner_barred` when `is_player_led` and `alive assignedTarget _unit`.
   - `bcombat_fnc_cover_exit_reason`: upgrade an AI follower's reactive hold to the squad's halt epoch when his leader holds cover and `group_halt_state` is settled.
   - `bcombat_fnc_task_rejoin`: set `bcombat_hold_here_next = time + bcombat_halt_retry` on quiet/expiry/resume releases of holds whose trigger is `"stay"` or `"halt in place"`.

### Explicitly left out of Step 1

- Corner turns *inside* a leaderless `cover_lock` hold (needs VR probe of `step.sqf` under `forceSpeed 0.01`).
- Long threat memory (2–3 min) and watching-corner toward screened enemies.
- Exterior house corners, wall-end cover candidates, exposure scoring, and leash growth up to 20 m (stream P).
- Detached player-ordered soldiers (`formLeader == self` after player `Move`).
- Low-top routine and low-cover prone-posture rework.
- Pre-existing `bcombat_enable = false` + `"squad stopped"` unowned-`STOP` bug (`docs/plans/dev_adoption.md`; separate tiny bugfix).

### Tests to add or extend

1. **New VR test `tools/test_harness/bcombat_test.VR/tests/test_hold_in_place.sqf`** (plain behaviour names only, zero roadmap codes):
   - *Reactive stay behind full wall:* soldier fires `"stay"` → owns `STOP` (`cover_owns_stop`), `bcombat_fnc_corner_consider` seats him and takes a turn; releases cleanly on `"threat lost"`.
   - *Reactive stay behind low barrier on `MOVE`:* does NOT acquire `STOP` and does NOT trigger prone duck.
   - *Mission guards:* reactive `"stay"` or settled halt under foreign `doStop`, `MOVE` order, `PATH` lock, `COVER` lock, or `forceSpeed 0` starts no hold.
   - *Waypointless leader:* reactive cover move and reactive `"stay"` both create a hold with `_anchor == _leader` and release cleanly via `doFollow self`.
   - *Settled halt already in cover:* AI soldier behind wall enters `"halt in place"` with halt epoch, runs corner routine, releases on `"squad moving"` when leader moves or a `MOVE` waypoint is added, obeys 12 s re-entry cooldown, and does not block `bcombat_fnc_combat_order_return` on a quiet `MOVE` route.
   - *Follower of holding leader:* reactive follower upgrades to halt epoch while leader holds cover, keeps corner routine alive past 30 s, and rejoins when leader moves; mission `doStop` on leader still respects mission locks.
   - *Leaderless `"stay"`:* leaderless soldier behind cover acquires `bcombat_fnc_cover_lock` (`forceSpeed 0.01`), stays put instead of walking to the dead leader, promotes cleanly on new AI leader, releases on new player leader.
   - *Player-led squad:* reactive hold runs corner routine, yields within frames to Move / Stop / Return to Formation / Stance / Hold Fire, never pulses player Engage (`ATTACK`), never turns away from a live player `assignedTarget`, never holds a detached `Move`-placed soldier (`formLeader == self`), and calls zero AI-only maintenance functions (keep `test_halt_player_squad.sqf` green).
   - *Switch off:* with `bcombat_dev_body = false`, none of the above activates.
2. **Extend `tools/test_harness/bcombat_test.VR/tests/test_corner_permission.sqf`:** keep the `"led"` refusal asserted with `bcombat_dev_body = false` and add a player-led permission + no-pulse check with `bcombat_dev_body = true`.
3. **HC locality check:** extend `test_hc_locality` (or `test_hc_corner`, not read) with an active `"halt in place"` hold transferred server → HC → server, verifying zero stranded `STOP`, `forceSpeed`, or weak stance.
4. **Verification:** per maintainer decision row 39 (`docs/workpad/workplan.md`), Tier 1 (`hemtt check && hemtt build --no-bin`), Tier 2 (`self-test`), and one pass of Tier 3 (`run_tests.py --hc -j auto`) with zero script errors.

### Benchmark scenes and pre-registered harm rules (written before the run)

Compare one build against itself (`python3 tools/run_tests.py ab --base . --head . --head-setting bcombat_dev_body=true --action-records both`):

1. **Primary behaviour scenes (10 mirrored pairs each):**
   - `bench_close_fight` (`close_free_24v24_w/e`, `close_attack_24v24_w/e`) — dense tall cover with many free soldiers.
   - `bench_teamfight_altis` (`altis_village_24v24_w/e`, `--world Altis`) — real Sofia town ground (v1.30 baseline: 4.7 corner offers and 1.3 holds finishing turns per fight, `docs/plans/dev_adoption.md`).
2. **Harm panel (`tools/panel.py`, 10 mirrored pairs, checked against `docs/workpad/shelf_control.md`):**
   - `broken_ground_24v24`, `village_24v24` (60 and 30 fps), `bench_first_contact` (80 m and 200 m), `bench_steady_travel`.
3. **Funnel metrics reported:** holds begun in place by trigger (`"stay"`, `"halt in place"`, waypointless leader), fraction reaching `corner_consider` → corner offered → seated → turns → rounds → hits, time in hold, re-entry within 20 s, and `COMBAT` hand-back completion rate on `MOVE` routes.
4. **Pre-registered harm bars (stop/fix if triggered):**
   - `bench_steady_travel`: `travel_ambush` arrival share down `> 0.024` (shelf floor) or quiet arrival time up `> 0.5 s`.
   - 24v24 scenes (`broken_ground`, `village`, `close_attack`, `altis_village`): attackers or defenders alive 95% CI wholly below `0` (more dead) on two scenes, sustained stops up beyond shelf floor (`+0.020` / `+0.025`), ground gained down beyond shelf floor (`−14 m` / `−12 m`), or `COMBAT` hand-back failure/stall on `MOVE` routes.
   - `bench_first_contact` (80 m / 200 m): ambushers killed down `> 0.68` / `> 0.66` or own dead 95% CI wholly above `0` (direct check for low-cover prone firepower loss).
   - Frame time: `altis_village_24v24` `ftP99` up `> 5 ms` or mean FPS down `> 2%`.
   - Zero RPT script errors and zero stranded `STOP` / `forceSpeed` / claims at mission end.

---

## 8. What would close the idea

Close **hold in place** (or narrow it to only the parts that pass) if any of these hold after one clean repair pass:

1. **No urban fighting lift even after pairing with the watching corner:** If Step 1 raises holds reaching `corner_consider` by `< 10%` on `close_free_24v24` and `altis_village_24v24`—or if it adds `> 25%` more holds while corner turns and hits stay flat even once the watching corner lands—then men who already stand behind cover are mostly too deep along walls (`> 2.2 m` from ends) for in-place holds to pay for their `STOP` overhead. In that case keep only the leaderless `"stay"` lock, waypointless-leader fix, and player-led/`"squad stopped"` unblocks, and gate in-place holds strictly on a positive corner offer (`bcombat_fnc_corner_offer`) instead of holding blind wall-middles.
2. **Irreducible stalling on `MOVE` routes:** If in-place holds still lift sustained stops or cut ground gained past the `docs/workpad/shelf_control.md` floors on two scenes, or block `bcombat_fnc_combat_order_return`, despite restricting leaders off active `MOVE` waypoints and using the 12 s cooldown.
3. **Firepower loss behind low cover:** If ambush kills drop past the harm bar (95% CI wholly below `0`) even with low-cover `"stay"` excluded—meaning `STOP` itself suppresses native combat fire where no corner exists.
4. **Player-ownership failure in play:** If real playtesting in a player-led squad shows soldiers lagging behind player movement, ignoring Return to Formation, or having Engage/Target disrupted, close the player-led portion while keeping the AI-led portion if AI-led is clean.
5. **Server CPU overrun on Altis:** If the extra concurrent holds running `bcombat_fnc_corner_tick_ask` / `bcombat_fnc_corner_judge` push `altis_village_24v24` `ftP99` up `> 5 ms` or mean sim speed below 90% and throttling the ask cadence cannot bring it back.

*(Files referenced but not directly read in this checkout: `addons/main/lib/lean.sqf`, `addons/main/lib/route.sqf`, `addons/main/lib/action.sqf`, `docs/plans/corner_routine.md`, `docs/research/sight_retest.md`, `docs/research/step_and_corner.md`, and `tools/test_harness/bcombat_test.VR/tests/test_hc_corner.sqf`.)*
