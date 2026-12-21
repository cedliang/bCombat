# bCombat command & claim ownership inventory — December 2026

> **Maintained reference.** Consult the relevant entries when planning a change under the [decision roadmap](decision_roadmap.md). Update the inventory whenever a command issuer, resource claim, retained state or cleanup path changes. The initial audit and gap analysis below describe the original baseline. Check later notes and current code before treating an old gap as open.
>
> **Baseline**: `master` @ `aaefa23`. Line numbers refer to that commit.
>
> **Since B3a step 1** (branch `b3a_step1`), the cover activity's state lives in the owner record `bcombat_owner` (`lib/owner.sqf`). The sections below keep the baseline names and line numbers; the renames are:
> - `bcombat_cover_handoff` → the `"move"` claim plus the `hold` field, checked with `bcombat_fnc_owner_holds [_unit, "move"]` and read with `bcombat_fnc_cover_hold`
> - `bcombat_cover_pos` → the `movingTo` field (`bcombat_fnc_cover_moving`, `bcombat_fnc_cover_target`)
> - `bcombat_cover_move` → the `issuedMove` field (`bcombat_fnc_cover_issued_move`)
> - `bcombat_fnc_task_cover_order_intact` → `bcombat_fnc_owner_move_intact`, unchanged
>
> **Since B3a step 2** (branch `b3a_step2`), every system in §2.2 that issues commands asks the owner's admission rule, `bcombat_fnc_owner_may_act [unit, priority, resource]`, instead of its own mix of `!has_task`, `!is_stopped`, hold, scout and burst checks. `task_check_priority` is gone: `task_set` asks the same rule. The §2.2 gate column shows the call as *owner: priority, resource*. `bcombat_investigate_until` became the owner record's `"scout"` entry (`bcombat_fnc_scout_active`).
>
> **Method**:
> - Grepped `addons/main` for every command that changes a unit or its group: movement, speed, AI features, target and watch, fire, stance, animation, weapon, skill, behaviour and knowledge.
> - Read each call site to find its caller, its guard and what undoes it.
> - Ran a temporary VR probe for the claims in §4 marked *confirmed (probe)*. The probe ran 3 copies at once (`--repeat 3`), with the same outcome in every copy, and is not part of the suite.
> - Claims marked *by reading* have not been run.

---

## 1. Summary

1. **bCombat decides whether a soldier is free from a running script, not from what it is holding.**
   - `bcombat_fnc_has_task` and `task_check_priority` (`task.sqf:10-20`, `63-83`) answer "is a task script still running" (`!scriptDone`).
   - Any engine state that outlives the script lives in a side record that other modules have to know about (§3).
   - The cover hold is the main case. `bcombat_cover_handoff` is read at 18 sites in 9 files. B3a step 1 moved it onto the owner record; the sites now ask `bcombat_fnc_owner_holds`.
2. **Many commands are issued outside the task registry.**
   - Maintenance unstuck, chase and formation refresh, hearing scouts, standalone suppressive fire and the initiative handback all issue commands directly (§2.2).
   - Each relied on `!has_task` (or `!has_reactive_task`) plus its own list of exceptions. Since B3a step 2 each asks the owner's admission rule (`owner_may_act`), which knows every holder: the running task, the cover hold, a scout and a running burst.
   - `addons/main/AGENTS.md` invariant 4 used to say the handback was the only one. It now names them all.
3. **Engine resources are each held separately.**
   - Movement orders, forced speed, AI features, target, watch direction, stance and the cover reservation all have their own writers and their own release paths (§2.3).
   - Only forced speed and AI features go through a shared save/restore primitive (`save_ai_state`/`restore_ai_state`).
   - Watch direction has no owner at all: most writers never release it.
4. **The probe checked three cases in the cover hold** (§4):
   - a mission `doStop` issued during the hold was overridden when the hold ended (**fixed** in B3a step 1, §4.1)
   - `bcombat_enable = false` kept the hold's `STOP` in place until bCombat was re-enabled (**fixed**, §4.2)
   - a mission `doMove` during the hold is obeyed correctly (control case)
5. **`bcombat_fnc_stop`/`stop_loop` are removed** (B3a step 1, commit 1). They had had no production caller since T3, when the fire task's pause replaced them. That pause is now bCombat's only stop: `is_stopped` reads `bcombat_fire_stopped`, and `stop_clear` ends the pause.

---

## 2. Inventory

### 2.1 Inside the task registry

**[Individual ATTACK during cover travel and holds](plans/attack_tactical_authority_synthesis.md).** The cover task can synchronously interrupt an AI attack at the first planner leg after a hit, a new decision following confirmed attack drag, or incoming fire with suppression above 25 or over 12 m remaining. `cover_travel` runs unscheduled, including at a launch hop's handoff. It spends any expiry review, remembers the local individual mode, sets BLUE, reads the underlying command and restores the original mode immediately if still local, living and BLUE. There is no deferred or remote write. A surfaced order, even MOVE with DoNotPlan, releases the claim and reservation without movement or rejoin. An empty command permits the ordinary doMove. A hop spends the reactive cooldown at launch. Native travel spends it just before issuing movement, after any hidden-order veto. An ATTACK observed before cleanup can qualify an already displaced leg for the delayed retry check. The check still requires a live ATTACK. ATTACK still present, already issued travel, an inherited hold or an ineligible intervention keeps the existing moveTo path. A pulse can change focus and inhibit a new native engagement long after restoration.

At the first `cover_hold_begin`, the existing owner may schedule `cover_attack_check` for that exact hold array, carrying actual entry position, group, leader, waypoint and deadlines locally. It watches through one ATTACK opportunity and can spend the review for one physical pause. `bcombat_cover_pause` is an independent local speed snapshot. It records the old unrestricted speed and a single `forceSpeed 0.01`. A newly admitted non-fire task, an actual fire pause, a new movement claim or release relinquishes it. A stationary reactive fire task can use cover timing on an active cover pause without borrowing speed twice. Losing the physical position retires reopening and expiry benefits when the owner observes more than 3 m from the entry position (`holdAt`). The STOP remains the original owner’s cleanup obligation. The callback also checks continuing permissions, displacement, duty, evidence and time. Only the matching cap is restored. Killed drops the snapshot. Locality loss discards the hold. On return `on_unit_local` restores matching speed on the original machine. There is no target or STOP replay from this callback. A mission setting exactly the same cap is indistinguishable. The buried-order conflict in §4.9 remains at ordinary hand-back.

**[Experimental expiry review](plans/cover_reassessment.md).** The cover owner can record `review = [duty, plan]` on a first incoming claim with witnessed return orders. Only `task_rejoin` grants time. It keeps the same movement claim and the original `hold` array. A grant can admit an ordinary initiative look until the original maximum plus ten seconds. It never allows an edge walk. Maintenance checks a granted stop even during a fire task. A single delayed wake-up calls the same rejoin at the cutoff if the identical local review still exists. A changed order, group, leader, locality, adopted policy, repeated hold initialization, superseding move or deferred rejoin can retire the review. Only a new qualifying claim can create one. Ordinary hand-back and independent locks can still outlast that opportunity.

**[Looking from a hold](plans/fighting_from_cover.md).** Initiative requests the existing fire task at its lowest priority. Admission starts the ordinary backoff. The fire task records the hold order and waypoint. A rise adds the selected pose, estimate and incoming timestamp. Only a successful weak request stamps that focus in the cover owner’s local `looks` list. A new voluntary look at the same target requires later personal sight. Replacing or releasing the stop clears that list. The normal fire loop rechecks the order, movement and permission. A reactive refresh discards the voluntary plan. Maintenance checks rejoin even during the voluntary look. It never extends a deadline.

A held ATTACK can actually move. The voluntary look under that command skips the AUTOTARGET lock, `doTarget`, the position watch and the speed pause. Ordinary safety checks still apply to engagement. On STOP a physical opening can lead to the existing fire pause and its cleanup. The local `bcombat_peek_restore` contains only the matching stance name. After transfer back, the old owner consumes it once and issues weak AUTO only on a local living non-player still showing that posture. It restores no STOP, target or movement authority. An unrelated weak request for the identical posture is ambiguous.

**[Reactive fire from an established stop](plans/fire_pause_ownership.md).** At the first eligible pause, a stationary soldier under a visible owned cover STOP can keep full engagement timing without an extra speed lock. This includes sight gained after the task begins. The original priority excludes a voluntary opening even when promoted before its script starts. A physical pause already spent leaves its `pauseKind` through a sidestep. A visible ATTACK, a lean, overwatch and a short pause retain their existing rules. The fire record’s `coverTiming` survives refresh, retarget and loss of the cover claim within that task. It grants no movement authority. The soldier has no fire stop flag or stop snapshot to restore. The ordinary task snapshot can still own AUTOTARGET. Cleanup, preemption or locality loss drops the timing with the fire record. A later engagement decides independently.

Ignore orders are rechecked after admission on fire, peek and throw startup, while walking or loading, by the burst owner and before initiative hand-back. Cleanup uses the existing task or burst release path. Issued engine commands may persist.

These commands are issued by a task script or its cleanup. Ownership ends when the script ends, except where the last column says otherwise.

| Site | Task / function | Command | Undone by | Outlives the task? |
| --- | --- | --- | --- | --- |
| [task.sqf](../addons/main/lib/task.sqf) | `task_set` (except contact, before spawn) | `setUnitPosWeak "Up"` + `bcombat_stance` | Cover cleanup clears its own travel stance tag even on locality loss. Only a local living unit receives `AUTO`. | No |
| [Cover launch](plans/cover_launch_integrity.md#editable-routes-and-overlapping-cover-moves) | `cover_launch` for all cover tasks | Recheck task, unit and group locality, permissions, group, leader and non-formation MOVE. Decline an unchanged self-led AI plan if its match to the active MOVE changes. Claim movement in the same unscheduled call as the first `cover_travel` or the first stride via `hop_start`. A refused hop gets a fresh check before native travel. | A veto releases the reservation and startup stance without stopping or rejoining. [owner.sqf](../addons/main/lib/owner.sqf) keeps a prior owned STOP under observation and restores its trigger, contact group and halt epoch if it survives. The [movement cooldown](plans/cover_launch_integrity.md#cooldown-correction) is pending on the live task until that first claim. Only a started dispatch publishes admission time plus ten seconds. The search charge survives a veto. | Prior hold, probe budgets and any already committed cooldown |
| `task.sqf` | `cover_launch` on issue, except contact | `disableAI TARGET, AUTOTARGET` (+ saved speed) | `move_to_cover_cleanup` | No |
| `task.sqf` | `cover_launch` on issue, except contact | `doWatch objNull` | — (clears any watch) | — |
| `task.sqf:1139-1140` | `task_move_to_cover` | `doMove` cover spot, `forceSpeed 20` | arrival `doStop` `:1180`, or `move_to_cover_cleanup` `doStop` `:876`; speed via `task_ai_state` | — |
| `task.sqf` `bcombat_fnc_cover_travel` (roadmap A4) | `task_move_to_cover` with trigger `contact` at initiative priority | Ordinary owned `doMove` only. No direct hop, travel watch, forced speed or travel stance. Leaves TARGET and AUTOTARGET intact. | Normal arrival `doStop`, bounded hold and rejoin. A change of group, slot, order, attack, mission eligibility or contact releases the claim. A hit, pass or explicit request can promote the existing task to cover priority in place, replace it with the original anchor, or hold the current spot on an owned STOP. Continue updates the threat and trigger without relaunching the walk or adding a sprint. It commits adoption time plus ten seconds immediately on an issued walk, or at first issue if still pending. An eligible halt inherits the STOP and records its epoch on hold review. The travel loop never updates the group halt clock. | Same as the ordinary cover claim |
| `task.sqf` `bcombat_fnc_cover_travel` (roadmap A12) | `task_move_to_cover`, for a soldier whose command reads `ATTACK*` (at the start, after a hop, or when an `ATTACK` arrives during the `doMove`) | `doWatch` the cover spot + `moveTo` cover spot, given again (at most 8 times, 1.5 s apart, not in its first 2 s) when the classifier recommends a replacement retry or after 3 s without headway (9.5 s startup grace for a stationary stall only). Ends on `moveToFailed`, a short completion, or confirmed displacement under a changed plan (§4.10) | arrival `doStop` (buried under the `ATTACK`, §4.9), or `move_to_cover_cleanup` `doStop` (if not completed, and only under the `ATTACK` or no command) + `doWatch objNull` only if still unassigned. The `ATTACK` itself is never touched. On eligible failure the live local leg replaces the movement stamp with time plus one second. The existing one-shot retry remains separate. | Same as the `doMove` row (§4.10) |
| [task.sqf](../addons/main/lib/task.sqf) → [hop.sqf](../addons/main/lib/hop.sqf) | `task_move_to_cover` owns the whole short move, first leg of a longer move or last metres of an engine walk. `hop_start` rechecks eligibility before taking control. A runner keeps engine travel if the turn would leave the lane or there is at most one second of travel left. | `bcombat_hop_ai_state` temporarily disables enabled MOVE, PATH, TARGET and AUTOTARGET. `forceSpeed 20` only if uncapped. `setUnitPosWeak` and `bcombat_stance` track the gait through `hopStance`. | `hop_end` holds MOVE and PATH off for 0.35–0.75 s during normal braking to prevent a jump back onto a stale path. `hop_order_replaced` checks in flight and again just before hand-back. A new order releases the claim. Otherwise `_hopOnEnd` can issue the arrival `doStop` or continue through `cover_travel` with `doMove` or `moveTo` before the snapshot is restored. Short follow-on legs keep crouch. Cover cleanup releases the stance or passes crouch to active suppression. | No. `hop_stop` finalises immediately on cleanup or locality loss. The departing machine retains its snapshot until ownership returns. |
| [hop.sqf](../addons/main/lib/hop.sqf) | `hop_start` and `hop_tick` call `hop_steer` and `hop_play` unscheduled. `AnimDone` chains the active run. | `playMoveNow` blends into the chosen run. `playMove` continues a matching stride. `setDir` corrects a projected miss. The turn advances from the last requested heading through the initial blend. When `hop_check` sees the requested run, steering resumes from actual heading. Rates are 300°/s from rest and 170°/s moving, with a 12° maximum step. The last diagonal step through a corner keeps its own heading. Once running, steering stops within 1 m of the corner or 1.2 m of the goal. | `hop_end` removes `AnimDone`, brakes with `playMoveNow` when the body is still available, and removes the per-frame handler when finished. The movement owner, suppression and peek cleanup defer to `hop_active`. | No |
| [task.sqf](../addons/main/lib/task.sqf) | `task_move_to_cover` (arrival) | `doStop` (the **hold**) | `task_rejoin` checks [distance to the anchor](plans/cover_cohesion.md) (>80 m) separately from leader departure. It can issue `doFollow` to the anchor, leader or self, or `doMove` to a prior point. If a new order replaces the owned STOP, release without issuing a command (§4.1). A [superseded voluntary search](#local-observation) can resume a newly active route through the same hand-back. | **Yes**, through the `move` claim and its cover hold (§3) |
| `task.sqf` | `task_move_to_cover` (arrival) | `doWatch` perceived threat position only if unassigned and the actor is not ignored | nothing | **Yes** (watch residue) |
| `task.sqf:916` | `task_fire` | `disableAI AUTOTARGET` | `task_fire_cleanup` `:747` | No |
| `task.sqf` | `task_fire_engage` | `glanceAt`/`doWatch` enemy | `lof_cancel_fire_order` (`geometry.sqf`) on a blocked or no-longer-permitted order. Spares a different assignment | Usually yes (watch residue) |
| `task.sqf:589` | `task_fire_engage` | `doTarget` enemy | as above | Usually yes (the engine's own target) |
| [task.sqf](../addons/main/lib/task.sqf) | `task_fire_engage` when it takes a physical pause | `disableAI TARGET` for overwatch only, `forceSpeed 0` via `bcombat_stop_ai_state`. Only this path sets `paused` and `bcombat_fire_stopped` to true. | `task_fire_cleanup`, `task_fire_try_sidestep`, `stop_clear` | No |
| `task.sqf:646` | `task_fire_engage` | `doFire` | engine | — |
| `task.sqf` | `task_fire_engage` (sight lost) | `doWatch` perceived position only while unassigned | nothing | Yes (watch residue) |
| [task.sqf](../addons/main/lib/task.sqf) | `task_fire_update_peek` through `task_fire_raise` | `setUnitPosWeak`, `bcombat_peek_stance`, `bcombat_stance` and the base stance on the fire task. A [voluntary look](plans/fighting_from_cover.md) leaves gaze alone until actual sight. Withdraw a refused weak request with weak AUTO so it cannot surface when the strong order ends. | [peek_clear](../addons/main/lib/suppression.sqf) on interruption, loss or fire cleanup. Return to suppression or release the weak stance. On locality loss keep only a matching weak pose for [one local restoration](../addons/main/lib/unit.sqf). | No active pose owner beyond the task. Ordinary fire can leave a watch after engagement. |
| [lean.sqf](../addons/main/lib/lean.sqf) | [Native lean](plans/native_lateral_adjustment.md) through `task_fire_raise`, chosen by `opening_choice` for a voluntary look, for the round-stopped look or by `task_fire_update_peek` when no rise clears. The round-stopped look: `lean_watch_shot`, from `FiredMan`, adds projectile `HitPart` and `Penetrated` handlers to a cover holder's round. A first strike within 3 m of the muzzle that does not penetrate runs `initiative_try` with its struck flag on the next frame (`lean_struck`). It issues nothing itself. Every path needs bCombat's own STOP and animation permission (`lean_permitted`) | `playMoveNow` of the kneeling lean's entry transition. `bcombat_peek_stance` holds the lean, `bcombat_lean` (public) records it, the cover field `leans` counts it. The stance request stays Middle. | `lean_exit` from `peek_clear`, the suppression drop, grenade evasion and the guard. One command per exit: `playActionNow "PlayerCrouch"`, `playMoveNow` of the neutral kneel before the transition has started, or the opposite Adjust action from a standing or prone lean. The record stays, with the local `bcombat_lean_restore`, until the animation leaves the adjusted states (`lean_confirm`). After 2.5 s one more command, then the record is released (`lean_unconfirmed`). No command over a dead, incapacitated, player or remote-controlled soldier or a pose that is no longer the lean: the record is released. Under an ANIM lock the restore waits, with no command, for the guard. An order or an ATTACK in place of the STOP ends the fire task at once. The peek keeps a lean only while `lean_permitted` holds, with the hold's permissions and a seeing eye. The maintenance `lean_guard` restores a lean without its peek, permission, fire task or scope, also on the new owner after a locality change and when the switch is turned off. | No pose outlives the fire task, except a restore deferred by an ANIM lock until the lock lifts. A native residual of 0.17 m (right) or 0.22 m (left) remains. `leans` caps two per hold until release or a new claim. |
| `task.sqf:427, 492` | `task_fire_try_sidestep` / `step_sidestep` (T7) | `doMove` sidestep spot | `task_fire_sidestep_release_move` `:346-369` (`doFollow` anchor or self) | No. Note that the LOF PFH also starts a sidestep (`suppression.sqf:1374`), from outside the task script |
| `task.sqf:1236-1237` | `task_throw` | `disableAI TARGET, AUTOTARGET, FSM` + `forceSpeed 0` | `task_throw_cleanup` `:897` | No |
| `task_throw` (`task.sqf`) | `task_throw` | `selectThrowable` magazine, `doWatch` the fixed perceived point for smoke only when unassigned, or the target for frag, one `setDir`, `forceWeaponFire` on the throw muzzle (no weapon swap, F1) | `task_throw_cleanup` (selects the primary only if the Throw weapon is somehow held) | Watch and throwable selection may persist. Both recheck ignore. Smoke checks the current task, order, fire permission, inventory, personal sight and safety before launch and issue. Only a matching local FiredMan consumes cooldowns. An issued override can survive cleanup for up to two seconds on that owner. |
| [Held walk](plans/cover_edge_response.md) | Task `task_peek` under the existing cover STOP, at initiative priority | `owner_edge_move` issues one `moveTo`. Retain the original issue frame, claim, epoch, return and deadlines. Reserve the edge separately while walking. | Task cleanup releases only the extra reservation. On the same local STOP and exact outstanding plan `owner_edge_stop` cancels the leg with `doStop`, including on interruption by a movement lock. It leaves the lock intact. A completed walk needs no command. Defer to ATTACK and external replacements. No inherited authority on transfer. | A spent `edge` flag until release or a new claim. Rejoin remains active. |
| [task.sqf](../addons/main/lib/task.sqf) and [owner.sqf](../addons/main/lib/owner.sqf) | `task_peek`, on a revalidated free order | Walking stance if permitted, `owner_peek_move` issues `doMove` to the peek spot | `task_peek_stop_walk` can consume the script handle once for self-follow or a Move to the current location. `task_peek_cleanup` frees the reservation even before issue and releases only an issued walking stance. | A surviving leader step can leave [local evidence](#local-observation) until the first cover claim or invalidation. No movement claim. |
| `task.sqf` | `task_peek` | Recheck authority after the walk, `doWatch` threat anchor only while unassigned | `task_peek_cleanup` clears only while still unassigned | No |

### 2.2 Outside the task registry (side systems)

| Site | Function (caller) | Command | Gate against tasks | Released by |
| --- | --- | --- | --- | --- |
| [owner.sqf](../addons/main/lib/owner.sqf) | `search_rejoin` at the maintenance tick | `doFollow` self or original leader | Background movement admission. Requires the still-live local search and a superseding MOVE as described [below](#local-observation). | Forget before issue. No claim, retry or new search. Skip ordinary recovery and pursuit on this hand-back pass. |
| `maintenance.sqf` | `unstuck_unit` (maintenance tick) | `doFollow` squadmate or formation leader, `doMove` waypoint destination | owner: background, `"move"`; local AI-led formation leader with empty command and LEADER PLANNED only. No retry on a live MOVE or residue in DoNotPlan; skipped in the tick that released a cover hold, so the hand-back's `doMove` is not taken for a stuck soldier (C5) | nothing (hands the engine a new order) |
| `maintenance.sqf` | `try_refresh_formation` after `fast_move` | `doFollow` the same native group leader, follower only | Background move admission for both local AI. COMBAT and MOVE, no forced speed or control lock. Both native follower leader queries agree, FORMATION PLANNED over 20 m away, no target and suppression ≤25. Leader speed >1 m/s and LEADER PLANNED within 3 m of a current MOVE beyond 40 m and its radius. Skip the follower's cover hand-back pass. | No claim or later release. Recheck and issue unscheduled, once per eligible maintenance pass. Never refresh the leader. |
| `movement.sqf` | `move_team` from `try_chase_target` | `doMove` initiator, `doFollow` formation followers | Background move admission, local AI group, group and unit modes, no competing order, assignment and strict order check. A current MOVE waypoint reserves the group leader even before the individual command appears. Requires three quiet seconds since the soldier last fired. Recheck formation and order after the initiator command. Skip a sweep that handed back cover. | Consume the matching dated observation before the single command. No claim. A waypointless initiator can leave [local search evidence](#local-observation). |
| ~~`movement.sqf:59-60`~~ | ~~`fall_into_formation`~~ *(removed on `combat_mode_consolidation`)* | ~~`doWatch objNull`, `doFollow`~~ | — | — |
| `movement.sqf:87` | `fast_move` (`try_combat_actions`) | `setUnitPosWeak "AUTO"` (ends an expired suppression prone) | owner: background, `"stance"`; its caller skips holds | — (it is itself a release) |
| `hearing.sqf` | `investigate` (`soundalert`, from the hearing event) | `doMove` scout to the heard position | Background move admission, search order, mode, leash and attributed source revalidated at dispatch. A leader on a MOVE waypoint may send free members but cannot volunteer. Ignored actors cannot send a scout | [Local search evidence](#local-observation) can outlast the reservation. The owner record's `"scout"` entry reserves movement for 20 s. Admission and initiative read this deadline. A probe confirmed that a subordinate can return to formation by itself after `doMove` completes. |
| `geometry.sqf` | `bcombat_fnc_reveal`, visual danger callback | `reveal` only while the precise personal sight precedes both knowledge flags | Local eligible observer, hostile report and actor, no ignore, fresh timestamp, clear VIEW, light, angle and range | No watch, no claim |
| `suppression.sqf` | `bcombat_fnc_suppress`, standalone from `react_return_fire` `:374` (also called inside `task_fire_engage`) | `doTarget` or `doWatch` only while unassigned, `suppressFor` | owner: reaction, `"fire"` (no reactive task, no burst running), then `task_yield_initiative` | `suppressFor 0` via `lof_retire_suppress` (`geometry.sqf:461`), from the burst PFH or the LOF PFH. The `doTarget`/`doWatch` is released only by the LOF post-task path (`suppression.sqf:1292-1316`) |
| `suppression.sqf:1387` | LOF PFH | `suppressFor` (re-arm after an inhibit) | runs only for a unit with a LOF watch | as above |
| `geometry.sqf:480` | `lof_inhibit_set` (fire task, LOF PFH, sidestep) | `disableAI FIREWEAPON` via `bcombat_lof_ai_state` | — | `lof_inhibit_clear` `:496`: from the LOF PFH (including a post-task hold of up to 6 s), `lof_watch_stop`, or the maintenance self-heal (`maintenance.sqf:188-200`) |
| `suppression.sqf:677, 727-729` | `suppression_step` | `playMoveNow` prone, evasive rolls | rolls: `can_reposition`, no handoff, not moving to cover | — (animation) |
| `suppression.sqf:680, 772, 1518` | `suppression_step`, `refresh_stance`, `peek_clear` | `setUnitPosWeak` + `bcombat_stance` | not while throwing; respects `bcombat_cover_pos` | `suppression_end` `:945-951` (`AUTO`, unless moving to cover or peeking) |
| `suppression.sqf:907-908` | `suppression_apply_skills` (incl. the maintenance tick) | `setSkill aimingAccuracy, spotDistance` | — | composed from the snapshot baseline; `suppression_end` re-applies level 0 |
| `hearing.sqf:39, 76`, `suppression.sqf:74` | `danger`, `soundalert`, `react_safe_ambush` | group `setBehaviour COMBAT`/`AWARE` | `group_can_escalate` | not restored (escalation by design, as with `AUTOCOMBAT`) |
| `initiative.sqf:259` | `initiative_try` handback | `doTarget` | no task at all; owner: background, `"move"` (the engine's attack moves the soldier) | nothing (gives the engine its own target back) |
| `unit.sqf:89` | `unit_setup_local` | `selectWeapon` primary (repairs a unit left on `Throw`) | — | not restored. The `enableFatigue false` call went with G4 |
| `fsm.sqf:321` | `danger_signal_enemy` (vanilla fallback) | `playAction "gestureFreeze"` | — | — |
| `danger.fsm:127, 149` | `Stop_to_fire` / `Continue_after_stop` (vanilla fallback, only for units bCombat is not handling) | `forceSpeed 0`, then `forceSpeed -1` | entered only with `getForcedSpeed < 0` | Not through `save_ai_state`. *By reading*: the resume clears any `forceSpeed 0` that a mission sets during the 4–8 s pause |

### 2.3 By engine resource

| Resource | Writers | Shared release mechanism | Notes |
| --- | --- | --- | --- |
| **Movement order** (`doMove`/`moveTo`/`doStop`/`doFollow`) | cover, sidestep and peek tasks, `task_rejoin`, `search_rejoin`, unstuck, chase, formation refresh, hearing scouts, `stop_clear` overwatch exit | none. Each task stops its own walk; the cover hold relies on the handoff record (since B3a step 1, the `"move"` claim in the owner record) | Ownership is inferred from `currentCommand`/`expectedDestination` (`task_cover_order_intact`, `task.sqf:849-857`; now `owner_move_intact`). bCombat cannot tell its own `STOP` from a mission's (§4.1) |
| **Forced speed** | fire pause, throw, cover sprint, direct hop, vanilla `Stop_to_fire` | `save_ai_state`/`restore_ai_state` with `bcombat_task_ai_state`, `bcombat_stop_ai_state`, `bcombat_lof_ai_state` and `bcombat_hop_ai_state` | Restores only if the speed is still the value bCombat set (`unit.sqf:30`). The danger-FSM fallback bypasses this |
| **AI features** (`TARGET`, `AUTOTARGET`, `FSM`, `FIREWEAPON`, plus `MOVE` and `PATH` for a direct hop) | cover, fire, throw, fire pause, LOF inhibit, direct hop | same keys | Never disables a feature the mission already disabled. Locality loss keeps the snapshot on the departing machine, and it is restored if locality comes back (`unit.sqf:149-163`) |
| **Engine target** (`doTarget`) | fire engage, standalone suppress, initiative handback | `lof_cancel_fire_order` (some paths) | Last writer wins |
| **Watch direction** (`doWatch`/`glanceAt`/`lookAt`/`setDir`) | cover move (clear) and arrival, fire engage, sight loss, throw, peek, standalone suppress | none | Last writer wins; most writers never clear it. The checkpoint TL;DR lists `doWatch objNull` blindness as a self-inflicted stall |
| **Fire** (`doFire`, `suppressFor`, `forceWeaponFire`) | fire engage, standalone and task suppress, LOF re-arm, throw | `bcombat_suppress_burst` + `bcombat_lof_suppress_until`, the burst PFH and the LOF PFH | Never cancels a `suppressFor` that a mission issued |
| **Stance** (`setUnitPosWeak`, `playMoveNow`) | cover move, T6 peek, E6 peek walk, suppression step and refresh, `peek_clear`, `fast_move`, evasive posture | the variable `bcombat_stance` (20 sites) acts as an ownership tag: a writer releases to `AUTO` only if the tag still holds its value | Writers also consult `bcombat_cover_pos`, `bcombat_peek_stance` and `bcombat_evasive_cover` to defer to each other |
| **Cover spot reservation** | evasive cover (TTL 25/45 s), free peek (12 s), temporary held edge (6 s alongside the original reservation) | `cover_blacklist_release` (`cover.sqf:147`) on rejoin, preemption, early exit and locality loss | Group-level, read-modify-write inside `isNil` |
| **Group behaviour** | danger, sound alert, ambush | — | Escalation only, guarded by `group_can_escalate` |
| **Skills** | suppression composition | snapshot baseline (`bcombat_skill_orig`, published) | |
| **Knowledge** (`reveal`) | Visible contact confirmation | — | Engine-owned and potentially shared |

---

## Local observation

Maintenance and committed fire sight checks can record one qualified sight on the observing owner. `bcombat_last_sight` holds the actor, group, personal sight time, a copy of the raw ASL point, reported error and consumption flag. Order, group, eligibility or focus loss invalidates the opportunity. Locality loss and death discard it. Local setup and gain fence off earlier timestamps. This state owns no commands or resources and never transfers.

**[Walk inside a hold](plans/cover_edge_response.md).** Keep the existing STOP through one `moveTo`. The edge task carries the original hold reference and a separate six-second reservation. When cancelling its own live leg, the owner masks the recorded STOP only within the unscheduled `doStop` call to allow its synchronous command clear. Keep the original issue frame. On a visible external Stop or Move the usual watcher releases both footprints. Require the original local actor, group, leader, STOP, hold and planned destination for a cancellation. The free peek's origin and movement handoff never apply here.

**[Free initiative peek](plans/peek_ownership.md).** Only a locally issued step gets a `peek` entry on the owner. Group CommandChanged examines the actual actor. A command clear permanently removes the right to stop or transfer the step, even if a replacement uses the same point. MOVE can be reported before the first plan settles. During the six-second walk, an initial DoNotPlan is pending even at a maintenance sweep. It cannot authorise a stop, transfer or watch. A task ending before confirmation discards the pending issue. Cleanup and capture require the original local actor, group and leader, current movement authority and a matching personal plan. After a JOIN a new MOVE can detach all observed followers without a visible command clear on the leader. This ambiguity withdraws authority too, including when the followers received independent orders. Shared LeaderChanged and UnitLeft callbacks, death, scope and locality cleanup discard the evidence.

The peek executor stops a verified walk and decides on a watch or immediate fire handoff in one unscheduled call. A nonleader's own cleanup can still show MOVE inside that call. Only a pending or matching cleanup result qualifies. After a sleep a member MOVE bars further action. Only a leader can keep evidence for a future cover handoff.

A confirmed step can also finish without a cleanup command. When DoNotPlan still names the step within 0.1 m and the soldier is within 1.25 m, the owner can keep a task-bound observation of the final stride. The task waits at most 0.5 s within its existing walk for an empty, ready command within 0.8 m. Only then can a free soldier look or hand off to fire. This observation cannot regain movement authority. It ends on task cleanup or loss of eligibility, including a replacement during the watch. A group MOVE event can spare a soldier whose command has already cleared and remains empty and ready while another member has MOVE.

A leader's self-follow can leave the step planned. At the first actual `cover_launch` claim only, a still-matching spent step on that self-led AI leader supplies no private return point. A previous hold, formation and matching editable waypoint keep their existing treatment. The free leader can release on arrival. A preempted or refused launch discards the handoff. There is no retry command.

**[Voluntary movement](plans/voluntary_move_ownership.md).** At a waypointless investigation or pursuit, `search_move` records a local `bcombat_search_move` with the issuing path, soldier, group, leader, point, generation, source, observation and issue times. The dispatch frame tracks the latest order. This confers no reservation. The existing scout record expires independently. The owner watches group CommandChanged, UnitLeft and LeaderChanged. For a voluntary search, only `owner_move_order` can excuse one synchronous command clear during an actual issue. The exception opens and closes inside the unscheduled command and claim update. Scheduled travel fallbacks also enter `cover_travel` unscheduled, including the native ATTACK path. An observed external clear, ATTACK, group or leader change, loss of control, scope, life or locality invalidates the evidence. A group's departure or loss of its last local member retires the watches and discards any remaining local evidence.

When cover captures the still-planned personal point, its existing movement claim records the search generation. A second detour can inherit it. A permitted personal replay preserves the issue without spending another sight or renewing the scout deadline. Once a distinct MOVE waypoint is active beyond its completion radius, an eligible original AI leader can resume it. A member additionally needs an out-of-bounds search point, no GREEN or BLUE group restriction and a safe original leader actually leading that route. At an owned settled STOP, `task_rejoin` can then follow instead of replaying. Without a cover claim, `search_rejoin` requires a still-matching personal plan and free movement under background admission. A running task, scout reservation, direct hop or grenade evasion bars that command. If provenance fails the released order and buried STOP rules continue to apply.

## 3. Claims that outlive their task

`has_task` is false during each of these, yet bCombat still holds engine state. Every module that might act on the soldier has to recognise each one.

[Halt Cover for Player Squads](plans/player_squad_halt_cover.md) uses the ordinary cover claim. When enabled, maintenance can offer Halt to a player-led subordinate after checking existing holds. It skips that offer on a tick that just handed movement back. A new order still goes through the group's `CommandChanged` handler.

| Claim | Engine state held | Record | Released by | Read by |
| --- | --- | --- | --- | --- |
| **Cover hold** | `STOP` | `bcombat_cover_handoff` `[anchor, destination, priorMove, holdUntil, maxHold]` (`task.sqf:1130`, `1197-1200`). Since B3a step 1: the `"move"` claim and the cover `hold` field of `bcombat_owner`, the same array. Since roadmap A8 it also records the quiet window, the threat, the anchor's distance at arrival and the covered rejoin's deadline, and the hold ends on the threat (`bcombat_fnc_cover_exit_reason`) rather than after 3–6 s. Since roadmap A5 the halt posture (`bcombat_fnc_halt_try`, `halt.sqf`) also starts cover moves, through `task_set` like every other caller, so it adds no command site: its hold records the group's halt epoch (the cover record's `"halt"` field) and also ends on "squad moving" or "combat over"; a halted leader holds with itself as anchor. Roadmap A10's halt cover (opt-in) admits a player's squad to the same path, anchored to the player | `task_rejoin` (`task.sqf:754-847`), called from `task_self_clear`/`task_clear` and from the maintenance tick (`maintenance.sqf:209-211`, every `bcombat_features_clock`, default 3 s). Since §4.2's fix, also from `maintenance_release_out_of_scope` for units bCombat no longer manages. Since §4.1's fix, also by the group's `CommandChanged` handler when someone else gives the soldier an order | 18 sites in 9 files. Decisions: `predicates.sqf:141` (`can_reposition` treats a handoff `STOP` as bCombat's own), `maintenance.sqf:209, 217` (rejoin; skips unstuck and chase; passes "holding cover" to combat actions and initiative), `initiative.sqf:144` (via that flag: the one `STOP` initiative may act from), `hearing.sqf:129` (no scouts), `movement.sqf:152` (no team-move followers), `movement.sqf:186` (no overwatch `doFollow`), `movement.sqf:366` (lets a player-led soldier take cover again), `geometry.sqf:533` (no T7 sidestep), `suppression.sqf:696` (no evasive rolls). Bookkeeping: `task.sqf` (7 sites), `unit.sqf:139`, `debug.sqf:120` |
| **LOF post-task hold** | `FIREWEAPON` disabled | `bcombat_lof_watch` + `bcombat_lof_ai_state` | LOF PFH (≤ 6 s after the task), `lof_watch_stop`, maintenance self-heal | `initiative.sqf:155`, `task.sqf:228, 286, 1019`, `maintenance.sqf:189` |
| **Standalone suppressive burst** | `suppressFor`, plus a `doTarget`/`doWatch` | `bcombat_suppress_burst`, `bcombat_lof_suppress_until` | burst PFH (`suppression.sqf:1097`), LOF PFH | the owner's admission rule as `"fire"` (since B3a step 2; standalone suppression asks it), `task_fire` |
| **Hearing scout** | `doMove` | `bcombat_investigate_until` (20 s); since B3a step 2 the owner record's `"scout"` entry, logged *moving* and *released* | time only (the maintenance tick drops the ended entry) | the owner's admission rule as `"move"` (since B3a step 2; unstuck, chase, formation tightening, team moves, further scouting and the initiative shift and handback ask it), initiative |
| **Stance** | `setUnitPos` | `bcombat_stance`, `bcombat_peek_stance`, `bcombat_evasive_cover` | `suppression_end`, `peek_clear`, cover and peek cleanups, `fast_move` | 20 sites |
| **Cover reservation** | none (group data) | group blacklist with TTL | release paths above, or TTL | cover solver |

---

## 4. Gaps found

### 4.1 A mission `doStop` during a cover hold is overridden — *confirmed (probe)*, ✅ fixed

- **Probe**: a subordinate reaches cover and holds; the mission then issues `doStop`. In all three copies the soldier left `STOP` 6.1–6.4 s later, when the hold expired. The handoff was cleared, and the soldier was planned back into formation (`currentCommand ""`, `FORMATION PLANNED` or `DoNotPlan`).
- **Cause (by reading)**: both stops show up as `currentCommand "STOP"`, so nothing tells bCombat that ownership changed hands.
  - `task_rejoin`'s hold test, `can_reposition` (`predicates.sqf:139-143`) and `task_cover_order_intact` all accept any `STOP` while a handoff exists.
  - The release path then `doFollow`s the anchor (`task.sqf:811-818`).
- **Violates** the charter's "mission `doStop`" rule and invariant 2 (`can_reposition` respects mission `STOP`).
- **Engine facts (VR probe, December 2026, two copies)**: `CommandChanged` is a group EH. A `STOP` issued to a soldier already in `STOP` fires it as `"NO CMD"`, then `"STOP"` in the next frame, and the soldier's `currentCommand` is `""` in the `"NO CMD"` event. A leader-radio `commandStop` during a hold was overridden the same way, 3.2 s later.
  - The `"NO CMD"` event can fire inside the command call itself (found while testing the fix).
  - A `doStop` issued on the server to a soldier local to an HC does nothing: no event, no change of command (probe, two copies).
- **Fix (B3a step 1, commit 4)**: when bCombat records its own `STOP` under the `"move"` claim, the soldier's group gets one `CommandChanged` handler on that machine (`lib/owner.sqf`).
  - An event that finds a local, living member whose claim last recorded bCombat's `STOP`, whose command is no longer `"STOP"`, and more than 3 frames after bCombat's command, means someone else gave an order.
  - The handler then releases the claim and the cover reservation at once, issues nothing, and logs *released* ("new order"). The new `STOP` stands, and `can_reposition` no longer takes it for bCombat's.
  - `task_rejoin` releases the claim before it issues its own hand-back, so its `doFollow` is not taken for a new order.
  - A machine that gives the group away removes its handler, so a group that comes back is watched afresh.
  - A probe of engine-side events during a hold (leader killed, `selectLeader`, formation, combat mode, behaviour, a new waypoint, a leader `doMove`) found none that touched the holding soldier's `STOP`, so none ends a hold as a new order.
  - Limit: an order given within 3 frames of bCombat's `STOP` is still taken for bCombat's own. A `STOP` given then is overridden at expiry as before; any other command is still caught by the rejoin's polling.
- **Test**: `test_ownership` O1 (mission `doStop`) and O2 (leader-radio `commandStop`) take a real hold and check that it ends at the order, that the `STOP` outlives the hold's expiry and the next maintenance cycle, that the soldier stays at the cover spot and that the reservation is freed. `test_hc_locality` checks the handler on HC1 for HC1's own group. O5 checks that an order to one soldier leaves a squadmate's hold alone. O1 and O2 fail on `8ae468c`.

### 4.2 `bcombat_enable = false` kept the hold's `STOP` until re-enabled — *confirmed (probe)*, ✅ fixed

- **Probe**: in all three copies the `STOP` stayed in place for the full 15 s after `bcombat_enable` went false, with the handoff intact. It was released 0.3–0.6 s after re-enabling.
- **Cause**:
  - The maintenance loop skips the whole tick while bCombat is disabled (`maintenance.sqf:239`).
  - `task_rejoin` deliberately keeps the `STOP` while `is_ai_unit` is false (`task.sqf:798-809`), expecting the unit to become eligible again.
- **Conflicts with invariant 3**, which says every exit path, including `bcombat_enable = false`, must restore AI state. Today a mission that switches bCombat off mid-fight leaves any holding soldiers in `STOP` indefinitely.
- **Decision (maintainer, December 2026)**: disabling bCombat releases its holds at once. The other ineligible states (unconscious, captive, fleeing, Zeus remote control, a vehicle mount, a `PATH` lock, a dead leader awaiting promotion) are temporary and the unit returns from them, so they still keep the hold.
- **Fix**:
  - New predicates in `predicates.sqf`:
    - `bcombat_fnc_in_scope`: the master toggle plus the mission's allowed lists
    - `bcombat_fnc_in_allowed_lists`
    - `is_active`/`is_ai_unit` take an optional `_ignoreScope`
  - `task_rejoin` no longer holds or keeps a `STOP` for a unit outside that scope. It releases the hold through the normal rejoin path instead: `doFollow` the anchor, `doMove` the prior move, or `doFollow` the leader.
  - The maintenance loop runs `bcombat_fnc_maintenance_release_out_of_scope` whenever bCombat is off or an allowed list is set, because the main tick skips those units.
  - The same rule covers a mission that drops a holding soldier from `bcombat_allowed_sides`/`groups`/`units`.
  - A cover *move* cut short by leaving the scope also returns the soldier through the rejoin path. Before the fix, the engine finished bCombat's walk to the cover spot first.
- **Test**: `test_task_invariants` Lead2c (`bcombat_enable = false`) and Lead2d (`bcombat_allowed_units`). Each takes a real cover hold, leaves the scope, and checks three things:
  - the `STOP` and the handoff are gone within one maintenance cycle
  - the reservation is freed
  - taking the unit back does not restore the `STOP`

  Both cases failed on `aaefa23`, with five assertions failing across them, and pass 10/10 at `--repeat 10`.

### 4.3 A mission `doMove` during a cover hold is obeyed — *confirmed (probe), control case*

- **Probe**: in all three copies the soldier walked to the mission's destination (within 0.11 m) and was never pulled back to formation in the 15 s window. The handoff was dropped, and the engine returned the soldier to formation afterwards.
- `task_cover_order_intact` sees the new `MOVE` and the different destination, so the rejoin drops the handoff instead of issuing `doFollow`.
- This is the acceptance test the B3 discussion proposed. It already passes, so B3a must keep it passing.
- Since §4.1's fix the hold ends at the `doMove` itself ("new order") rather than at the next rejoin. `test_ownership` O3 checks that the soldier still walks to the mission's destination.

### 4.4 Watch residue

- Four writers leave a `doWatch` behind when their activity ends:
  - cover arrival
  - fire engage on sight loss
  - throw
  - standalone suppression
- Position watches and even clearing a watch can immediately drop an assignment (dedicated VR). Cover arrival, fire fallback, smoke and standalone suppression now omit a position watch when assigned. A frag throw retains its object watch. Fire cancellation spares a different assignment. The travel commands used to execute cover still control their own watch.
- Nothing releases them except the next writer. *Verify*: how long an engine `doWatch` on a position persists, and whether it overrides formation watch sectors.
- Low risk, but it is the kind of residue a claim model would make visible.

### 4.5 Danger-FSM fallback speed — *confirmed (probe); unconscious case fixed*

- `Stop_to_fire` and `Continue_after_stop` (`danger.fsm:125-149`) set `forceSpeed` directly, outside `save_ai_state`.
- They run only for units bCombat is not handling, and only when the speed is unforced on entry. Those units are the ones out of detail range, unconscious, captive or fleeing, or outside bCombat's scope.
- A mission `forceSpeed 0` issued during the 4–8 s window is cleared by the resume.
- **Probe** (B3a step 1, commit 3): an unconscious soldier is one of these units.
  - The case: the fire task exits because its soldier went down during a fire pause. Its cleanup restores the speed to -1. The fallback can then pick a queued "can fire" event (cause 8) and stop the soldier again.
  - Frequency: seen in 3 of 200 runs of `test_task_invariants` Lead2b's sequence.
  - Evidence:
    - `bcombat_debug_danger_state` read `"stop/fire"` right after the exit.
    - No bCombat speed snapshot was set.
    - The speed came back by itself after 4.3–7.5 s.
  - Effect: a soldier revived inside that window keeps a cover hold (*retained*, "speed lock") until the resume, and the next rejoin releases it. This is the cause of Lead2b's rare failure, which waits only 2 s for the release.
- **Fixed** (B3a step 1, after commit 4): the Cause 8 link now calls `bcombat_fnc_danger_fallback_may_stop` (`lib/fsm.sqf`), which refuses an incapacitated soldier, who cannot fire. Its other checks are the link's old ones plus `alive`.
  - Test: `test_danger_queue` §10 checks the predicate for a conscious, an unconscious and a revived soldier, and for a forced speed. Lead2b passed 20 of 20 copies afterwards; at the probe's 3-in-200 rate that is evidence, not proof.
- The mission `forceSpeed 0` case above remains; note it for B2, which replaces this FSM.

### 4.6 Locality transfer during a cover move or hold

- The original subordinate checks below concern the receiving machine. In the [held walk comparison](plans/cover_edge_response.md#verification-and-contrary-evidence), a movement plan could stall after a full round trip, even without a walk. Inspect both group and unit locality and physical travel. Ten transfers during a visible crouched stride passed. Keep the pre-stride case open.

- **Test**: `test_hc_locality` "cover moving" and "cover holding" (B3a step 1). A subordinate is moving to cover 60 m out, or holding at cover 8 m out with the hold stretched past the transfer, when its group goes to HC1. 6/6 runs agreed.
- The departing server drops the owner record and the task without issuing commands (`task_rejoin`'s `!local` branch, then `owner_clear`).
- **Engine fact**: the movement order does not cross `setGroupOwner`. On HC1 `currentCommand` was `""` on arrival in both phases, and `"STOP"` was never seen in the following 12 s. The soldier walked away from the cover spot (39–42 m from the 60 m spot, 8–13 m from the 8 m one), consistent with rejoining formation.
- So HC1 starting without a record is safe: there is no `STOP` for it to release. Transfers took 6.6–9.1 s on the harness (once 15.7 s).

---

### 4.7 Firing from a cover hold keeps the hold — *confirmed (probe and test)*

- The question (outside review R1): does a fire command during a hold change `currentCommand`, so that the `CommandChanged` handler (§4.1) takes it for a new order?
- **Probe** (December 2026, temporary VR test): `doFire`, `doTarget`, a bCombat fire task and standalone `suppress`, in YELLOW and RED on a formation member, and `doTarget` in RED on a leader with an ordered move. `currentCommand` stayed `STOP` and no `CommandChanged` fired until bCombat's own release. The soldier fired from the hold (10–30 rounds) and the hold ended by expiry.
- **Exception**: in RED, an engine `ATTACK` can stack on top of `STOP` before expiry (see §4.9). Because Arma keeps the underlying `doStop` buried beneath `ATTACK` and restores `STOP` once the target dies, bCombat keeps the `"move"` claim across `ATTACK` until its normal hand-back (`doFollow`/`doMove`) clears the buried `STOP` without interrupting the attack.
- Units outside the detail range use the vanilla fallback (§4.5), whose `Stop_to_fire` can add a 4–8 s `forceSpeed 0` during the hold. The release then waits (*retained*, "speed lock") until the resume.
- Test: `test_ownership_fight` O8, `test_cover_hold` H14b.

### 4.8 A hand-back that followed a stopped squadmate left the soldier in `STOP` — *confirmed (probe)*, ✅ fixed

- Seen in a C1 playtest (December 2026): after a firefight some soldiers stayed in `STOP`, which the overlay labelled "source unknown".
- **Probe 1** (temporary VR test, two six-man squads fighting across 150 m, the enemy deleted after 60 s, 4 copies, run twice): 17 soldiers in 32 squad fights were still in `STOP` 75 s after the fight. Every one had been handed back by `task_rejoin` with `doFollow anchor`, after a timed-out cover move or a hold's end. The anchor was the soldier's `formationLeader` at the start of its cover move: often a squadmate, not the group leader, and at the hand-back that squadmate was holding cover in `STOP` of its own. They chained: one soldier followed a second, the second followed a third, and the third was holding cover. `doMove prior move` hand-backs and `doFollow` to a moving anchor all worked (about 100 cases).
- **Engine facts (probe 2, a four-man squad on a MOVE waypoint, two copies)**:
  - `doFollow X` puts the soldier under X's own command. If X is in `STOP`, the soldier reads `STOP` with `formationLeader` X.
  - When X then rejoins (`doFollow` leader), the follower is left behind: `STOP`, `formationLeader` itself, `DoNotPlan`, and nothing releases it. This is the stranded state.
  - Following a squadmate on its own `doMove` makes the follower trail it. When that squadmate is stopped, the follower returns to the leader by itself.
  - `doStop` on the group leader does not stop the squad: the next soldier leads the march (`LEADER PLANNED`). A member that then follows the stopped leader reads `STOP`. In this case `doFollow` self on the leader did not clear its `STOP` while the squad marched on (on a waypointless squad with no march, a December 2026 probe confirmed `doFollow` self does clear the leader's `STOP`).
- **Fix**: `bcombat_fnc_cover_handback_target` (`lib/task.sqf`) picks whom the soldier follows:
  - the anchor while it is free: not in `STOP`, with no cover hold and no cover walk of its own;
  - else the group leader while it is not in `STOP` and holds no cover;
  - a leader follows itself.

  With nobody free to follow, the soldier's prior personal move is resumed if there is one. Otherwise the hold stands (*retained*, "squad stopped"), and the maintenance tick hands back once the squad moves again.
- **Follow-up (December 2026, Zeus waypointless playtest)**: the four non-cover `doFollow` callers (`bcombat_fnc_stop_clear` in `movement.sqf`, `bcombat_fnc_unstuck_unit` in `maintenance.sqf`, `bcombat_fnc_fall_into_formation` in `movement.sqf`, and `bcombat_fnc_task_fire_sidestep_release_move` in `task.sqf`) still called `doFollow` without checking if the target was in `STOP` (confirmed in VR: `stop_clear` onto a stopped leader immediately flipped the subordinate into `STOP (source unknown)` and stranded it after the leader moved on). All four now route through `bcombat_fnc_cover_handback_target` (or skip stopped/cover-holding squadmates in `unstuck_unit`), and `debug.sqf` labels any `STOP` while bCombat still holds the `"move"` claim (e.g. a preempted halt walk during `task_fire`) `"cover move ended"` instead of `"source unknown"`. Covered by `test_cover_hold` H14a.
- **Verified**: probe 1 on the fix (6 copies, 24 squad fights) left no soldier in `STOP`. `test_cover_hold` H13 and H14a cover both cover hand-backs and non-cover `doFollow` sites.

**Starting together.** After preemption cleanup, `task_set` captures the order, existing STOP ownership and waypoint alignment. The scheduled cover task can yield up to 0.25 s for a direct local follower's independently admitted task before the normal launch checks. It observes that task's original handle and pending deadline array. First issue empties the array, ending the wait even if the follower keeps travelling. No new task, command, movement claim or timer is created by the wait. Halt and Contact skip it. A follower whose formation leader is also moving to cover uses the validated native first leg instead of an initial hop. A later dash from owned travel remains eligible.

**Shared routes after cover.** At first issue, `cover_waypoint_alignment` uses the same active objective as the area guard. For a self-led AI in an AI-led group, a LEADER PLANNED move matching the current MOVE within 0.1 m horizontally takes the editable route even if all followers leave. The pending comparison checks whether the same planned XY gained or lost that match. The claim stores `routeGroup` alongside the prior point, which still governs hold timing. A second cover walk inherits the route when it keeps the point. Replacing the point with an anchor or releasing the claim clears the route. Locality loss drops the entire record.

At the existing unscheduled release, `bcombat_fnc_task_rejoin` issues `doFollow` self for an editable route in the original AI-led group. Distinct private points keep the ordinary replay path. Group changes or player takeover use the usual free-leader and stopped-squad checks. Never replay the old group's coordinates. A new Stop, a different Move or a lock still takes precedence when detected. A personal or team Move to the waypoint itself can yield to a later edit, even if newly issued during admission. See [the accepted trade](plans/cover_launch_integrity.md#editable-routes-and-overlapping-cover-moves), `test_cover_convention`, `test_cover_followers`, `test_cover_launch_waypoints` and `bench_cover_waypoint`. [Orders hidden under ATTACK](plans/perceived_evidence/release.md#attack-can-hide-a-later-order) remain a separate limitation.

### 4.9 Engine `ATTACK` stacks on top of `doStop` without clearing it — *confirmed (probe)*, ✅ fixed

- Seen in a C3 Zeus waypointless playtest (December 2026) and reproduced in VR: a subordinate with an active engine `ATTACK` took cover via a direct hop (which never issued `doMove` to replace `ATTACK`). On arrival `doStop` planted `STOP` underneath `ATTACK`, `task_rejoin` immediately saw `currentCommand == "ATTACK" != "STOP"`, logged `"STOP replaced by ATTACK"` and dropped the `"move"` claim; seconds later when the enemy died, `ATTACK` ended and uncovered the unowned `STOP`, stranding the soldier in `STOP (source unknown)`.
- **Pure-engine VR probe (`bcombat_enable = false`, December 2026)**:
  - Calling `doStop` on subordinates (`currentCommand == "STOP"`), then revealing an enemy so the leader stacks `ATTACK` on top (`currentCommand == "ATTACK"`), then killing the enemy: **3/3 subordinates returned directly to `STOP` (`formationLeader == self`)** once `ATTACK` ended.
  - Calling `doFollow leader` while `currentCommand == "ATTACK"` leaves `ATTACK` uninterrupted AND clears the buried `STOP`, so once the enemy dies the subordinate returns cleanly to formation (`currentCommand == ""`, `formationLeader != self`).
- **Fix**: `bcombat_fnc_owner_on_command_changed` (`owner.sqf`) and `bcombat_fnc_task_rejoin` (`task.sqf`) treat `["STOP", "ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"]` as still carrying bCombat's `STOP`, keeping the `"move"` claim alive across `ATTACK` until `task_rejoin`'s normal hand-back (`doFollow`/`doMove`) clears the buried `STOP`.
- **Verified**: 8 concurrent waypointless 6v6 fights with direct hops + halt cover enabled produced 0 `STOP (source unknown)` samples and 0 stranded `STOP`s after the enemy died; covered permanently by `test_cover_hold` H14b and `test_ownership_fight` O8 (post-kill check).

### 4.10 Under an engine `ATTACK`, `doMove` does not move a soldier — *confirmed (probe)*, ✅ handled (roadmap A12)

- Before A12 a cover `doMove` given to a soldier whose command read `ATTACK*` was abandoned within about 0.1 s as "order replaced" (`owner_move_intact` counted the `ATTACK`'s destination as someone else's), and evasive cover's 10 s cooldown stood.
- **Pure-engine VR probe (December 2026, bCombat off for the side, RED four-man squads, harmless invulnerable enemy 90 m off; TARGET/AUTOTARGET disabled as the cover move does)**: with a subordinate in `ATTACK`, none of `doMove`, `doStop` + `doMove` (same frame or next frame), `doTarget objNull` + `doMove`, `commandMove`, `doFollow` + `doMove`, `doMove` + `setDestination`, or `setUnitCombatMode "YELLOW"` + `doMove` moved it in 9 s; `currentCommand` stayed `ATTACK`. `moveTo` did, 20/20, starting 0.7–9.2 s after it was given (faster with `doWatch` toward the spot), and completing 0.7–3.7 m short. `doStop` stops a running `moveTo`; the `STOP` stays buried under the `ATTACK` as in §4.9. The `ATTACK` outlives the move, so it resumes by itself.
- **The `ATTACK`'s own planning competes**: in fights where the attack replans, `expectedDestination` jumps from the `moveTo` point to the attack's own and the soldier turns back (`test_attack_cover` traces). The cover move gives the `moveTo` again (bounded).
- **Handling**: `bcombat_fnc_cover_travel` picks `moveTo` under `ATTACK*`; `owner_move_intact` takes `_attackKeeps` (cover move only) so an `ATTACK` is not an order that replaced the move; a `moveTo` near the spot that completes or stands counts as arrival; cleanup `doStop`s a `moveTo` that has not completed, unless another command (a player's Move) has replaced the `ATTACK`. A failed or short `moveTo` ends the move and its spot stays group-blacklisted for 15 s. A matched leg has up to 9.5 s to start before a stationary stall retry. Repeating sooner can queue another leg. The stall guard checks the closest approach and current distance against the starting distance with a 1.5 m threshold. A classifier recommendation of `reissue` bypasses the stall timers while retaining the issue spacing and retry cap. A recommendation of `wait` blocks both paths. A 5 m bend alone is compatible with a successful building entry (`bench_detour`). After an initial match and 2 s grace per issue, require either a return to a distinct prior attack destination for 1 s with 5 m lost from closest approach, or a divergent plan over 5 m from the spot for 2 s with another 5 m lost during divergence and at least 2.5 m gained toward the latest reported destination. This excludes an already passed corner behind the soldier. Both require a second without recovery in cumulative 0.4 m steps. Defer reissue while moving away under a suspect replacement. A confirmed loss frees the reservation. After hand-back, only a hit or incoming-fire leg can leave a local `bcombat_cover_retry` token. Scheduling explicitly installs the group order watcher. A single delayed callback consumes it and may ask for a fresh decision, subject to the 2 s cooldown, a 4 s expiry, current ownership, orders and knowledge. It owns no commands. The other failure paths retain their shorter search cooldown under attack. Player squads are included: cover overrides a player's Engage, which resumes after. Note: `expectedDestination` keeps a stopped `moveTo`'s point after `doStop`.
- **Checks.** `test_attack_cover` covers classification, preemption, holds and retry. Repeated live runs can still time out or reach the previous point after a logged stop and hand-back, including runs with no reissue. Command logs alone cannot confirm cancellation. Use the interruption trace, `bench_attack` and `bench_detour` when checking this in play.

## 5. What B3a should take from this

- **The claim list** is the resource table in §2.3, restricted to the resources bCombat holds across time: movement order, forced speed, AI features, fire and stance. Target and watch are fire-and-forget today. Decide in B3a whether they become claims or stay "last writer wins".
  - *Decided (B3a step 2)*: they stay fire-and-forget. The engine rewrites both all the time, so a recorded value cannot tell a supersession from the engine's own update, and releasing them would add commands that change play. Their writers outside a task ask the owner as `"watch"`.
- **The first activity to migrate** is cover move → hold → release. It owns the only movement claim that outlives its task (§3), and §4.1–4.3 are its acceptance tests.
- **The side systems to route through the owner next** are the rows of §2.2 that issue movement or target commands (*done in B3a step 2*, through `owner_may_act`):
  - unstuck
  - chase/team move
  - formation refresh on the existing leader
  - hearing scouts
  - standalone suppression
  - handback

  Step 2 also routed fast move (`"stance"`). The reveal watch has since been removed.
- **The rest of §2.2 stays outside the owner by design** (*decided in B3a step 2*). None of these rows starts an action that another bCombat action could be in the way of:
  - the vanilla FSM fallback (`danger_signal_enemy`, `Stop_to_fire`), which runs only for units bCombat is not handling
  - knowledge from `reveal` (no glance or watch)
  - group escalation (`setBehaviour`), behind `group_can_escalate`
  - skills (`suppression_apply_skills`) and unit setup (`unit_setup_local`)
  - the LOF inhibit, a safety veto that never starts an action and has its own release paths, and the LOF PFH's re-arm of a running burst, which the owner reads as holding `"fire"`
  - the suppression reflexes (prone drop, evasive rolls) and the stance writers. They run alongside any task, already defer to the cover activity through the owner's queries, and keep their stance tags (`bcombat_stance`)
