# AGENTS.md — `addons/main` (mod code)

Read the root `AGENTS.md` first for the charter and workflow. This file covers the rules that keep bCombat correct in multiplayer and fair to missions.

## Module layout

All libraries are plain SQF files that define global `bcombat_fnc_*` code variables. `XEH_preInit.sqf` compiles them **in order**. When you add a file, register it there and respect its dependencies.

| File | Owns |
| --- | --- |
| `lib/debug.sqf` | `bcombat_fnc_debug` (lazy, level-gated), stats, dev overlay. A routine registers itself for the overlay with `bcombat_fnc_routine_register`: a name and one function that returns the step a soldier is at and the routine's places. The overlay then shows it with nothing more to write |
| `lib/predicates.sqf` | **The guards**: `in_scope` (master toggle + allowed lists), `is_active`, `is_ai_unit`, `can_reposition`, `may_open_fire`, `fire_locked_by_mission`, `can_escalate`, `is_player_led`, `in_formation`, `is_command_busy`, detail-range LOD |
| `lib/geometry.sqf` | Visibility (`checkVisibility`), `targetKnowledge` wrappers, threat anchor, incoming-fire bearing, FIRE-LOD occlusion, LOF helpers |
| `lib/memory.sqf` | What a soldier remembers of enemies he or his squad has seen: the place and the time of each sighting as they were, for 180 s, on the soldier and on his squad (only with `bcombat_dev_body`). `bcombat_fnc_memory_note` writes where a sighting is confirmed anyway, `bcombat_fnc_memory_known` is the one way to read, and gives a direction and no place once a sighting is older than `bcombat_initiative_memory_seconds`, except to a look, which asks for the old place. Also when the squad last had an enemy in view or began a look, and what a look at an old sighting is worth by that (`bcombat_fnc_memory_worth`). An entry's enemy may be dead without the soldier knowing: do not ask the object ([plan](../../docs/plans/watching_corner.md#the-memory)) |
| `lib/weapons.sqf` | Cached config lookups (range, MG, silencer, throwables) |
| `lib/unit.sqf` | `save_ai_state` / `restore_ai_state`, skill snapshot, init and locality lifecycle |
| `lib/owner.sqf` | The per-soldier owner record `bcombat_owner`: claims on engine resources, the admission rule every action asks (`owner_may_act`), the cover activity's move and hold, the hearing scout's hold, and the decision log (`bcombat_owner_log`, debug level 70) |
| `lib/action.sqf` | Action records: one record per action from the choice to its effect, for benchmarks. Off unless `bcombat_action_record` is raised ([design and record](../../docs/plans/funnel_logging.md)) |
| `lib/blind_hold.sqf` | A holder without a view of the enemy. What his squad saw keeps the threat alive (`bcombat_blind_squad_clock`), and he weighs waiting, a look over or round his cover and going back to his duty in the common comparison (`bcombat_blind_compare`). Both only with Initiative in Lulls on. With `bcombat_dev_body` also a look at where an enemy was seen up to 180 s ago (`bcombat_look_memory`) and more than one look at a sighting (`bcombat_look_again`, [plan](../../docs/plans/look_on_memory.md)). Another module adds an option through `bcombat_blind_offers`. Also the trace at level 2 of the action records, which changes nothing ([plan](../../docs/plans/blind_hold_return.md)) |
| `lib/cover.sqf` | Cover solver, scoring, building slots, defilade, reservations, lateral peek spots |
| `lib/utility.sqf` | Cover situation, eligible responses, score comparison, search bounds and decision diagnostics |
| `lib/movement.sqf` | Stance helpers and measured stance heights, waypoint/leash queries (`leash_area`, `group_halt_state`), `can_move_to_cover`, team moves |
| `lib/hearing.sqf` | Gunshot and grenade alerts, escalation, investigation |
| `lib/grenades.sqf` | Throw eligibility and queuing |
| `lib/event_handlers.sqf` | `FiredMan`, `Hit`, `Suppressed` handlers |
| `lib/grenade_evade.sqf` | Temporary release of bCombat restrictions for native grenade evasion |
| `lib/stride.sqf` | Long strides: a stopped soldier on the squad's MOVE route plans his next stretch in AWARE, without an order |
| `lib/combat_order.sqf` | The record of bCombat's own escalation and its hand-back once Arma's alarm has lapsed |
| `lib/hop.sqf` | Direct cover hops, clearance and return to normal movement |
| `lib/route.sqf` | The way round obstacles that a hop follows to cover, from a clear lane or a hidden planning agent |
| `lib/step.sqf` | One short driven walk that ends where it was asked to, for the corner routine. Asks for Driven Movement |
| `lib/suppression.sqf` | Incoming-fire reactions, suppression PFH, recovery, stance resolver |
| `lib/fsm.sqf` | Danger-queue processing, suppression accumulate/react |
| `lib/task.sqf` | Task registry (`fire`, `move_to_cover`, `throw`, `peek`), priorities, cleanup, rejoin |
| `lib/initiative.sqf` | Initiative in lulls: per-soldier disposition, the one-action picker (fire, suppress, shift, handback) |
| `lib/contact.sqf` | Experimental voluntary cover on fresh contact, admission costs and ongoing eligibility |
| `lib/corner.sqf` | Fighting from a corner: recognises one beside a holder, seats him inside its edge and takes turns out of it (only while Driven Movement is on; `bcombat_corner_routine`). Also against the other enemies his squad has seen (`bcombat_corner_ask_squad`), as an option of the blind holder's comparison ([plan](../../docs/plans/corner_known_enemies.md)) |
| `lib/corner_watch.sqf` | Watching from a corner: for a holder refused one for its line, a lane towards a sighting under 30 s old, past the end of his cover (only with `bcombat_dev_body`; up to 180 s old with `bcombat_look_corner`, which also lets him back into the routine in a hold that lasts). Gives `corner.sqf` a point in the lane in place of an enemy, and its state "look" ([plan](../../docs/plans/watching_corner.md)) |
| `lib/halt.sqf` | Halt posture (and its opt-in for player squads): when a halted squad's soldiers take cover near their slots (the move and hold are `task_move_to_cover`'s) |
| `lib/maintenance.sqf` | Periodic sweep (chase, combat actions, halt posture, initiative) |

Put new code in the domain that owns it. Do not create grab-bag files such as `common.sqf`; one was deliberately decomposed.

## Changing a decision

Use the [decision model](../../docs/decision_roadmap.md#1-decision-model) when extending or unifying behaviour. Characterise what the existing callers do before changing their ranking. For each new alternative, test a case where it should win, a case where it should lose and a mandatory constraint that excludes it.

Keep candidate evaluation free of commands, new claims, reservations and action cooldowns. Charge expensive probes to a bounded budget. Recheck pruning bounds, stable ties, cached decisions and fallback validity when adding a score term or rival. Revalidate permissions at dispatch. Use task priority for preemption and the existing owner for release. Record changes to issuers and retained state in the [command inventory](../../docs/command_ownership.md).

## Hard invariants (violations are bugs)

1. **Locality.** Every command that mutates a unit (`doMove`, `forceSpeed`, `disableAI`, `setUnitPos*`, `setSkill`, …) must run where `local _unit` is true. Re-check `local`/`alive` after any `sleep`/`waitUntil`. Handle locality loss in `bcombat_fnc_on_unit_local`: clear every transient variable you add there.
2. **Guard every entry point** with the right predicate:
   - `is_ai_unit` before acting at all (excludes players, Zeus remote control, captive, fleeing, incapacitated).
   - `can_reposition` before any move: respects `PATH`/`MOVE`/`ANIM`, mission `STOP`, `forceSpeed 0` and garrison.
   - `body_claimed` before any animation: a captive's or animation-locked soldier's body belongs to the mission. Scripted animations ignore the `ANIM` lock, and never switch `ANIM` off yourself: `restore_ai_state` reads it as the mission's.
   - `may_open_fire` before any forced fire or frag: group **and** unit combat mode.
   - `can_escalate`/`group_can_escalate` before changing behaviour (`AUTOCOMBAT`, `CARELESS`).
   - `checkAIFeature "<FEATURE>"` for any feature you emulate (`COVER`, `SUPPRESSION`, `HEARING`, …).
   - Player-led units only act within the player-order rules in `can_move_to_cover`.

   Add a new predicate to `predicates.sqf` rather than inlining a variant.
3. **Every AI override has an owner and a restore path.** Use `bcombat_fnc_save_ai_state` / `bcombat_fnc_restore_ai_state` with a named state key for `disableAI` and `forceSpeed`. Never disable a feature the mission already disabled, and never re-enable one you did not disable. Every exit path must restore: task cleanup, preemption, death, locality loss and `bcombat_enable = false`. Leaving bCombat's scope (`bcombat_fnc_in_scope` false: the master toggle or the mission's allowed lists) is permanent from bCombat's point of view, so release at once. Temporary ineligibility (unconscious, captive, Zeus, a `PATH` or `ANIM` lock) may keep a hold until the unit is eligible again. Stranded `STOP`, `forceSpeed 0` or `FIREWEAPON` states are the most common class of bug in this codebase's history.
4. **One action owner.** New unit actions go through the task registry (`bcombat_fnc_task_set`, with priorities in `lib/task.sqf`). Same-target escalation refreshes the running task in place and must not tear it down. Initiative tasks run at `bcombat_task_prio_initiative`, below every reaction: gate reactions on `bcombat_fnc_has_reactive_task`, not `has_task`, and call `bcombat_fnc_task_yield_initiative` before a reaction that issues its own commands.
   - **One admission rule**: `bcombat_fnc_owner_may_act [unit, priority, resource]` (`lib/owner.sqf`) decides for tasks and side systems alike. It is false while bCombat is already acting on the soldier in the way: a running task at the same or a higher priority, or an activity that holds the resource beyond its task. The cover hold and a hearing scout hold `"move"`; a running suppressive burst holds `"fire"`. When you add something that holds a resource beyond its task, teach `owner_may_act` about it, not the side systems.
   - **The registry is not the only issuer.** These existing side systems command units outside any task, each after asking `owner_may_act`, at `bcombat_owner_prio_background` (yields to every task) or `bcombat_owner_prio_reaction` (yields to reactive tasks only):
     - maintenance unstuck and chase/team moves (`doMove`/`doFollow`)
     - hearing scouts (`doMove`)
     - standalone suppressive return fire (`doTarget`/`doWatch`/`suppressFor`)
     - the initiative handback (`doTarget`)
     - long strides (`setCombatBehaviour` for up to a second, never an order)
     - the COMBAT hand-back (`setBehaviour`/`setCombatBehaviour`), the restore path of bCombat's own escalation, only while `owner_may_act` admits every living member at background priority for `"move"` and `"fire"`

     `docs/command_ownership.md` lists every site with its owner call, guard and release. Do not add another one; if one is unavoidable, it asks the owner before it acts. If you touch one, keep it on that list's terms and update the inventory.
   - **A cover hold outlives its task.** After `task_move_to_cover` ends, bCombat still owns the soldier's `STOP` through the `"move"` claim in the owner record (`lib/owner.sqf`) until `bcombat_fnc_task_rejoin` releases it, or until someone else gives the soldier an order: the group's `CommandChanged` handler then releases the claim at once, without commands. The handler knows bCombat's own commands only through the claim, and the event can fire inside the command. So a bCombat command to a soldier whose claim records a `STOP` must re-take the claim first (`cover_claim_move`) or release it first (`task_rejoin`). `has_task` is false during the hold, so anything that moves or stops a soldier outside a task asks `owner_may_act` with `"move"`, which checks it. Read and write the record only through `owner.sqf`'s functions, never with `getVariable "bcombat_owner"` (tests excepted). Log every transition of an activity on the record with `bcombat_fnc_owner_log`, with the reason taken from the decision itself, so the decision log can answer "why did he do that?".
5. **Perceived knowledge only.** Threat positions come from `bcombat_fnc_get_threat_anchor`, `bcombat_fnc_get_target_knowledge` or `getHideFrom`; for a shooter the soldier cannot place, a direction and a rough range come from `bcombat_fnc_get_fire_bearing` (the reversed velocity of its rounds and a noisy crack-thump range), for cover tests only. `getPos` of an enemy is allowed only after a visibility or knowledge check justifies it.
6. **Mission settings are read-only.** Never write group speed mode, attack enabled state, formation, skills (other than bCombat's own suppression skill composition from the snapshot baseline), loadouts or fatigue.

## Driving the body

bCombat may start, steer, turn and change the posture of a soldier itself where a player's soldier could do the same at normal speed ([charter](../../AGENTS.md#1-charter-what-bcombat-is-and-is-not)). `lib/hop.sqf` is the pattern: one owner, a cleared lane, mission locks respected, a brake and a clean hand-back.

- **Turn a body that is drawn with `setVectorDir`, never with `setDir`.** Arma moves a soldier on only 5 to 10 times a second and draws him in between. `setDir` drops the drawn frames in between, so he stutters on every machine. `setVectorDir`, given once right after each of his own steps, keeps them ([study](../../docs/research/movement_execution.md#turning-on-the-run), `bcombat_fnc_hop_steer`). `setDir` is for placing a soldier nobody is watching, as tests do.
- **Playing a turn animation turns nobody.** The body study played them 64 times with no change of heading ([part G](../../docs/research/body_floor.md)).
- **Keep to normal speed.** A turn rate, a gait and a transition are those of the animation. `setAnimSpeedCoef` stays out.

## Concurrency patterns

- Synchronous entry points that may be called from scheduled code begin with `if (canSuspend) exitWith { [fnc, _this] call CBA_fnc_directCall };`.
- Shared read-modify-write state, such as group cover reservations, is wrapped in `isNil { … }` so it runs atomically.
- Prefer CBA per-frame handlers that stop themselves when idle (see the suppression and LOF PFHs) over new `spawn`+`while` loops. New per-unit spawned threads need a justification.
- Judge a decision and wake it by the same clock. A frame adds at most 0.1 s to `time`, while `CBA_fnc_waitAndExecute` runs on real time and comes early after a long frame. For anything compared with `time`, use `CBA_fnc_waitUntilAndExecute` with a condition on `time`. A wake-up that comes early must wait on, never drop the decision.
- Store task-local state in one HashMap (as `bcombat_fire_state` does), not in a dozen loose `setVariable` keys. Name every new unit variable with the `bcombat_` prefix and clear it on cleanup and locality loss.

## Performance

- `bcombat_fnc_bullet_incoming` and the `Suppressed`/`FiredMan` handlers run **per bullet** across every AI. Treat them as hot paths:
  - cheap checks first
  - `distanceSqr`
  - cached config lookups via the `bcombat_cache_*` HashMaps
  - bounded candidate lists
  - few `lineIntersectsSurfaces`/`checkVisibility` calls, since raycasts are main-thread
- Gate non-essential work with `bcombat_fnc_is_in_detail_range`.
- Debug calls use the lazy code form so formatting costs nothing when disabled: `[{ format [...] }, LEVEL] call bcombat_fnc_debug;`. Levels are listed at the top of `lib/debug.sqf`. Stats go through `bcombat_fnc_increment_player_stat` (only active in dev mode).

## Settings (`config.sqf`)

- Gameplay settings use `isGlobal = 1`. Machine-local diagnostics use `isGlobal = 0` with headless-safe defaults.
- Follow the [root pre-2.0 policy](../../AGENTS.md#3-workflow-for-any-change). Document setting renames and removals in `changelog.txt` and `readme.md`, update tests and remove leftover references.
- Scalar settings that feed legacy array globals must be synced both in their change callback and in `XEH_preInit.sqf`.
- Prefer fewer, intent-named settings. Experimental behaviour ships opt-in, labelled `Experimental:`.
- Work in progress sits behind a [dev feature](../../AGENTS.md#3-workflow-for-any-change): one `bcombat_dev_<line>` checkbox for a line of work, in the section `bCombat Dev`, labelled `Dev:`, off by default and gone before a release. Add to the line's switch, do not add a second one. Parts of a line that a benchmark must tell apart use a script variable, not a setting.

## Style

- Use `params` with types and defaults, `private` for every local, and `isEqualTo`/`isNotEqualTo` for array comparisons.
- Write short comments that explain *why*: the mission or engine constraint, or the bug avoided. Do not narrate code.
- Do not leave dead code or compatibility aliases unless something external depends on them. Say which in a comment.
