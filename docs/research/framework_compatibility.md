# Framework compatibility: Antistasi Ultimate, ACE3, ZEN and CBA

[Research queue](README.md) · Last updated 2026-12-23 · Read against master `d7e1241` · No run: source and config reading only

## Answer

**Untested.** This is a source-reading study; every conclusion below waits for the runs listed under [Runs to schedule](#runs-to-schedule).

The conflict most likely to be real: **when Antistasi surrenders a soldier who is in a direct hop, bCombat's hop brake plays over the hands-up animation.** The garrison is surrendered as a body when its zone falls, so soldiers still fighting are caught mid-move. Antistasi plays the hands-up move once and locks animations. bCombat's next hop check finds the soldier captive and plays its stop animation, which `hop_may_brake` allows because it does not test `captive`. The soldier then stands unarmed without his hands up. A guard of one line is on this branch, in its own commit (`a2850f5`), **not run**.

The second most likely conflict is a design limit rather than a bug. When a bCombat action ends, it restores the AI features it switched off. A framework may have switched the same features off in the meantime (Antistasi's surrender, its own cover and smoke scripts, ACE's flashbang), and the restore turns them back on.

Most of what the brief asked to worry about holds up. bCombat never reveals or investigates a captive, so it does not expose an undercover player. It yields to every unconscious state that ACE and Antistasi produce. It respects Antistasi's garrison locks, and it never changes a group's speed mode, formation or combat mode.

For the planning helper, the sources predict nothing a player would notice from any of the three choices on a server like the maintainer's, where Antistasi makes its enemies on headless clients. The `VirtualMan_F` agent is the only one that ACE and ZEN handlers see at all. ACE already treats that class as a non-soldier.

## Question and scope

Where does what Antistasi Ultimate does to infantry on foot (surrender, capture, revive, garrisons, undercover, moving groups between machines), and what ACE3, ZEN and CBA do to newly created men, conflict with what bCombat does? Rank the conflicts by how likely each is to be real and how much a player would notice. Vehicles, statics as weapons, support and Antistasi's economy are out of scope.

## Prior evidence

- **Sources read**, as blobless clones under this worktree's `tmp/ext/`. Paths below are relative to each repository.

  | Source | Revision | Note |
  | --- | --- | --- |
  | Antistasi Ultimate (`SilenceIsFatto/A3-Antistasi-Ultimate`) | tag v13.4.1, `aeb786f7` | `unstable` `7beb0356` differs in the folders read only by `A3A/addons/core/functions/CREATE/fn_createAIMilAdmin.sqf` (9 lines) and `A3A/addons/patcom/config.cpp`. Antistasi paths below drop the `A3A/addons/` prefix |
  | ACE3 (`acemod/ACE3`) | tag v3.21.4, `5cac0697` | |
  | ZEN (`zen-mod/ZEN`) | tag v1.15.1, `93bfb226` | The latest tag dates from August 2024. `master` is 38 commits ahead |
  | CBA (`CBATeam/CBA_A3`) | tag v3.20.0, `c17fa019` | |

- **Game config** was read from the seeded volume `bcombat_arma3_test`: `addons/characters_f.pbo`, `curator/addons/functions_f_curator.pbo` and `dta/bin.pbo`, copied read-only into the worktree's `tmp/game/` and derapified there. The strings of `arma3server_x64` were also read.
- **bCombat**: [command ownership](../command_ownership.md), especially §4.6 on locality. The planner probe table under "Who plans the route" in `docs/research/movement_execution.md` on `claude/route_planner_agent` (`13f1b20`), counted there from VR runs. Engine timings in [engine knowledge](engine_knowledge.md).

bCombat lines are those of master `d7e1241`. The guard commit moves `hop.sqf` lines after 1022 down by two.

Labels: **code** means read in code or config at the file and line given. **counted** means taken from existing output with its denominator. **inferred** means reasoned from code without a run. **verify** means only a run can settle it.

## Reproduction

This is a literature study, so the method takes the place of a scene. For each kind of Antistasi infantry I read where it is created, on which machine, and every command given to it after creation. I then found the bCombat guard that meets each command or state. For ACE, ZEN, CBA and Antistasi I listed every handler that runs on a new man, and every sweep of the world that could see a man who lives for five frames. No Arma server was started.

## Results

### Conflicts, ranked

**1. Surrender in the middle of a direct hop. Likely, and visible.**
- *Antistasi*: when rebels take a zone, every soldier of the old garrison surrenders (`core/functions/Base/fn_markerChange.sqf:64-65`, **code**). That includes soldiers who are still fighting and who are not `fleeing`. `core/functions/AI/fn_surrenderAction.sqf:22-33` turns damage off, sets `setCaptive true` and `stop true`, and disables `MOVE`, `AUTOTARGET`, `TARGET` and `ANIM`. It sets strong `setUnitPos "UP"` and plays `AmovPercMstpSnonWnonDnon_AmovPercMstpSsurWnonDnon` once with `playMoveNow` (line 33). Nothing in the source plays that move again; the only other uses are a mission and an encounter (**code**). The other surrender triggers reach soldiers who are already fleeing or just waking, and a hop has ended by then: `AI/fn_AIreactOnKill.sqf:73-97` requires `fleeing`, and the paths through `Revive/fn_unconsciousAAF.sqf:75` and `init/fn_initACEUnconsciousHandler.sqf:87,100` start from unconsciousness.
- *bCombat*: a hop is checked on every frame, and the check returns "not eligible" for a captive (`addons/main/lib/hop.sqf:935`, **code**). `hop_end` then brakes with `playMoveNow` of the stop animation (`hop.sqf:1052-1060`). `bcombat_fnc_hop_may_brake` (`hop.sqf:1024-1032` before the fix) tests that the soldier is alive, local, not a player, not remote-controlled, on foot and not incapacitated, but not `captive`. Scripted animation commands ignore an `ANIM` lock (`lean.sqf:25`, nine of nine, **counted** there). The hop then restores `MOVE`, `TARGET` and `AUTOTARGET` (`hop.sqf:1098`, `unit.sqf:19-33`).
- *Seen in play* (**inferred**): an enemy who has surrendered but whose hands never go up. He keeps a rifle stance until Antistasi strips his weapons a moment later. Players use the pose to decide whether to shoot, and Antistasi charges city support for killing an unarmed soldier (`core/functions/EventHandler/fn_enemyUnitKilledEH.sqf`, around lines 59-70). ACE's own surrender puts its pose back on `AnimChanged` (`addons/captives/functions/fnc_setSurrendered.sqf:55-68`, `fnc_handleAnimChangedSurrendered.sqf`), so it heals itself. Antistasi's does not.
- *Confirm*: the [surrender probe](#runs-to-schedule), or on a server, take an outpost by assault with debug level 30 and look for `hop_end() ... result=not eligible` lines at the moment of capture.
- *Remedy*: on this branch, `a2850f5` adds `!captive _unit && { _unit checkAIFeature "ANIM" }` to `hop_may_brake`. A captive or animation-locked body now belongs to whoever locked it, as an incapacitated one already does. The commit also adds a "G4 captive" assertion to `test_c3_hop_guards.sqf` beside the existing "G4 unconscious" one. **Not run**; tier 1 (`hemtt check`, `hemtt build --no-bin`) and `run_tests.py self-test` pass.

**2. Restoring an action re-enables locks set after it started. Likely, mostly hidden.**
- *bCombat*: `bcombat_fnc_restore_ai_state` (`unit.sqf:19-33`) re-enables every feature that was on when its action began (**code**). The save sites switch off `MOVE`, `TARGET`, `AUTOTARGET`, `FSM` and `FIREWEAPON` (`geometry.sqf:678`, `hop.sqf:730`, `task.sqf:954,1313,1690,2128,2927`).
- *The other side* switches the same features off in the meantime (**code**). Antistasi surrender (above); `core/functions/AI/fn_unitGetToCover.sqf`, which switches off `AUTOTARGET`, `TARGET`, `FSM` and more for 30 s; `AI/fn_chargeWithSmoke.sqf:21-32` (`MOVE`); `AI/fn_hideInBuilding.sqf:28-49`. ACE's flashbang uses `addons/common/functions/fnc_disableAI.sqf` (`MOVE`, `TARGET`, `AUTOTARGET`, `FSM`).
- *Seen in play* (**inferred**): a surrendered soldier who turns to watch the fight, or a flashbanged one who recovers early. Antistasi's `stop true` and its own later `enableAI` calls hide most of it.
- *Remedy*: no one-line fix. Deferring the restore while the soldier is captive could leave `MOVE` off for good if the restore never comes. Recording which features bCombat itself switched off, and re-enabling a feature only if nobody has switched it off since, would need the engine to say who disabled a feature, and it does not. Leave this as a known limit and recheck it after item 1 is run.

**3. Antistasi's standing posts can drop prone once under fire. Plausible, brief.**
- *Antistasi*: garrison soldiers are held standing with strong `setUnitPos "UP"` (`patcom/functions/Patcom/fn_patrolGroupGarrison.sqf:67-72`, `core/functions/CREATE/fn_createAIOutposts.sqf:316-323`, `CREATE/fn_milBuildings.sqf:73-74`, **code**).
- *bCombat*: every stance write is `setUnitPosWeak`, which a strong order overrides, except one. On a high-priority suppression event, `suppression.sqf:651-665` plays prone with `playMoveNow` (**code**). That is gated by `is_ai_unit`, but not by a mission's strong stance or by `can_reposition`. Above 0.25 m ATL, `stance_set` picks the middle stance (`suppression.sqf:1653`), so only posts on the ground can drop.
- *Seen in play* (**verify**): a sentry drops prone and gets straight back up when strong `UP` reasserts.
- *Remedy*: skip the forced prone when `unitPos` reads anything but `"Auto"` and bCombat did not set it. Not done: it needs the run first.

**4. Skill snapshot taken before the framework sets skill. Certain in code, small in play.**
- *bCombat* snapshots skill at CBA `InitPost` (`unit.sqf:47-64,96-114`, **code**), which runs the frame after creation (`addons/xeh/fnc_init.sqf:38-44` in CBA, **code**).
- *The other side*: Antistasi sets skill in `core/functions/CREATE/fn_NATOinit.sqf:154-180` after `fn_spawnGroup` has created the whole group, with no sleep between them (**code**). Whether that lands before or after `InitPost` depends on the scheduler (**inferred**). ZEN's global AI skills, which are off by default, apply one frame after `InitPost` (`addons/ai/functions/fnc_initMan.sqf:22`, `fnc_applySkills.sqf:36-60`).
- *Who wins*: aim and spotting are adopted as the new baseline at the next tick (`suppression.sqf:902-920`, **code**). The scalar `bcombat_skill` stays at its creation-time value (`unit.sqf:82`). It scales the suppression penalty and recovery (`suppression.sqf:57,556,739,877`, `fsm.sqf:325`).
- *Remedy*: adopt a changed `skill _unit` as well, as is done for the two sub-skills.

**5. Group alertness overlaps Antistasi's own commander. Real overlap, low impact.**
- *bCombat* raises a group to COMBAT (`hearing.sqf:39`, `suppression.sqf:70`) or AWARE (`hearing.sqf:118`) and does not lower it again (**code**, as documented in [command ownership](../command_ownership.md)).
- *Antistasi*: its commander re-applies SAFE, LIMITED and WHITE, or COMBAT, FULL and RED, on every pass (`patcom/functions/Patcom/fn_patrolSetCombatModes.sqf`). A pass comes every `round(count allUnits / 2 * 1.2)` s (`fn_patrolLoop.sqf`), about two minutes with 200 units (**code**). Antistasi's own cover script runs only while the leader is not already COMBAT or STEALTH (`core/functions/Revive/fn_handleDamageAAF.sqf`).
- *Who wins*: the commander at its next pass. bCombat's escalation can pre-empt Antistasi's cover script, which is arguably the better outcome.

**6. There is no opt-out a framework knows to set. Convention, not a bug.**
- *Antistasi* switches LAMBS off on every unit it makes (`core/functions/init/fn_initServer.sqf:368-376`, `fn_initClient.sqf:61-69`). It warns about LAMBS, VCOM and ASR (`ultimate/functions/init/fn_checkMods.sqf:33-47`) and ends the mission under ASR AI3 (`core/functions/init/fn_modBlacklist.sqf:7`). It names no other danger mod (**code**).
- *bCombat* reads `bcombat_garrisoned` (`predicates.sqf:162,196`) but nothing sets it, and its exclusion lists are settings, not unit variables.
- *Remedy*: a documented per-unit or per-group variable (for example "leave this soldier to the mission"), checked in `is_active`.

**7. Antistasi's "control unit" turns the player's own body into an AI leader. Real, arguably correct.**
- *Antistasi*: `core/functions/REINF/fn_controlunit.sqf:48` and `fn_controlHCsquad.sqf:50` use `selectPlayer` for up to `aiControlTime` (**code**).
- *bCombat*: the fallback init adopts the vacated body (`maintenance.sqf:191-199`), which then fights, takes cover and moves as AI (**inferred**). When control returns, bCombat yields because the body is a player again. Whether leftover `forceSpeed` and `setUnitPosWeak` matter to a player is **verify**.

**8. A panicked runner may be steered into cover. Uncertain.**
- *Antistasi*: `scrt/Common/fn_common_panicFlee.sqf` drops the weapons, plays a panic sprint with `switchMove` and gives one `doMove` (`core/functions/AI/fn_fleeToSide.sqf:25`). It does not set `captive` (**code**).
- *bCombat*: whether the engine still reports `fleeing` after the runner joins a new group is **verify**. If it does not, bCombat sees an eligible unarmed soldier. Cover moves do not test for a weapon, although prone and rolls do (`suppression.sqf:658,689`). The cover hand-back would then replay the flee order as the prior move (`task.sqf:1535-1567`), so he would still leave in the end (**inferred**).

### What is fine

| Concern | Why it is fine | Evidence |
| --- | --- | --- |
| Undercover players exposed | Antistasi's undercover is `setCaptive true` on the player (`core/functions/Undercover/fn_goUndercover.sqf`). bCombat's reveal needs a non-captive, hostile, known-side enemy, the soldier's own sight less than 1 s old, an error under 2 and a range under 150 m. Hearing never investigates a captive source | `geometry.sqf:422-438`, `predicates.sqf:242-247` (**code**) |
| Reveal speeding up Antistasi's detection | Only for a non-captive enemy the soldier has just seen himself, about 1.5 s before the engine would ([engine knowledge](engine_knowledge.md)). This feeds the attack choice in Antistasi's commander (`patcom/functions/Patcom/fn_patrolGetEnemies.sqf`, `knowsAbout > 2`). The `knowsAbout > 1.4` checks for undercover (`fn_canGoUndercover.sqf:152-159`) see only captive players | **code** and **inferred** |
| Unconscious soldiers | Antistasi (`core/functions/Revive/fn_handleDamageAAF.sqf`, `fn_unconsciousAAF.sqf`) and ACE (`addons/medical_engine/functions/fnc_setUnconsciousAnim.sqf:26`) both use `setUnconscious`. `is_ai_unit` refuses the incapacitated, and `hop_may_brake` already did | `predicates.sqf:139-149` (**code**) |
| Revived or released captives | A cover hold that bCombat kept on a captive is released without a command once Antistasi's flee `doMove` replaces the STOP ("STOP replaced by", `task.sqf:1445`). An unconscious soldier's hold is kept until he wakes, then handed back | `task.sqf:1487-1500` (**code**) |
| Garrison posts | Antistasi uses `disableAI "PATH"`, `doStop` and `lockWP` (`fn_patrolGroupGarrison.sqf:35,67-72`). `can_reposition` refuses PATH locks and foreign STOPs, and every bCombat `doMove` or `doFollow` checked is behind it. Garrisons out of range get `enableSimulationGlobal false` (`core/functions/CREATE/fn_NATOinit.sqf:59`), which `is_active` refuses | `predicates.sqf:122-169` (**code**) |
| Hold-fire groups | Antistasi's patrols and defenders use WHITE (`patcom/functions/Patcom/fn_patrolArea.sqf`, `fn_patrolDefend.sqf`), which closes `may_open_fire` | `predicates.sqf:68-71` (**code**) |
| Civilians | Outside `is_active`, which checks the side, and `Civilian_F` keeps its own `fsmDanger` | `characters_f.cpp` class `Civilian_F` (**code**) |
| Group modes | bCombat never writes a group's speed mode, formation or combat mode. Its unit writes are restored: `stride.sqf:76/105`, `task.sqf:1971-1975` | Repository-wide grep (**code**) |
| ZEN skills and ACE | ZEN toggles only `COVER`, `AUTOCOMBAT` and `SUPPRESSION`, none of which bCombat saves. ACE's AI module toggles `PATH` and `FSM` (`addons/ai/functions/fnc_unGarrison.sqf`) | **code** |
| Native lean on a surrendering soldier | The lean exit plays nothing while `ANIM` is locked (`lean.sqf:199-205`), and the lean is off by default | **code** |

### Antistasi infantry: who makes them and what bCombat meets

| Kind | Created where | What bCombat meets |
| --- | --- | --- |
| Occupier and invader garrisons and patrols | On the least-loaded headless client or the server, by `remoteExec` from `core/functions/Base/fn_scheduler.sqf`. Never transferred afterwards | Garrison locks (fine), standing posts (3), commander passes (5), surrender on capture (1) |
| Attack and reinforcement waves | The same scheduler | Commander SAD waypoints near the enemy leader (`patcom/functions/Patcom/fn_patrolAttack.sqf`) are group waypoints, which bCombat treats as the waypoint leash |
| Rebels in a player's squad | On the player's client | Player-led rules (`is_player_led`, `predicates.sqf:81-84`). `AUTOCOMBAT` is disabled by Antistasi (`core/functions/REINF/fn_reinfPlayer.sqf:43`) |
| Rebel high-command squads | On the server or a headless client, moved to the new commander's client by `setGroupOwner` on a change of commander (`core/functions/OrgPlayers/fn_theBossTransfer.sqf:41,52`), possibly mid-fight | AI-led, so full initiative. The commander's orders are waypoints, not unit commands |
| Rebel garrisons | The same commander code as above (`core/functions/CREATE/fn_createSDKgarrisons.sqf:165-177`) | As for occupier garrisons |
| Civilians | Several | Outside bCombat's scope |

Player orders and framework orders look the same to bCombat. Both are unit commands or waypoints, and bCombat yields to both through `CommandChanged` and its checks on the current command. It does not need to tell them apart.

### Locality: what a transfer does to bCombat's state

| State | Lives | On `setGroupOwner` or loss of locality |
| --- | --- | --- |
| Owner record `bcombat_owner`, decision log | Variable on the old machine | Dropped (`unit.sqf:145`). The new owner starts empty |
| Task script and claim | Old machine | Terminated without commands (`unit.sqf:136`). The engine order last issued does not cross the transfer ([command ownership §4.6](../command_ownership.md)); the failing "stands after his group returns from a headless client" case is being studied on `claude/late_orders` |
| Hop: per-frame handler, `AnimDone` handler, `bcombat_hop` | Old machine | Stopped without a brake (`unit.sqf:138`) |
| AI-feature snapshots (`bcombat_task_ai_state`, `bcombat_stop_ai_state`, `bcombat_lof_ai_state`, `bcombat_hop_ai_state`, `bcombat_cover_pause`) and the `disableAI` and `forceSpeed` they undo | Old machine; the code treats both as local in effect (`unit.sqf:5,165`; the engine fact is **verify**) | Kept for a round trip and restored on return (`unit.sqf:177-182`). Left as unused variables if the soldier never comes back |
| Peek stance, weak `setUnitPos` | Old machine | Handed to a return through `bcombat_peek_restore` (`unit.sqf:132-135,183-189`) |
| Long-stride AWARE borrow | Old machine | Reported to the new owner by `stride_lost` (`unit.sqf:140`) |
| Suppression level, sight memory, cover decision variables | Old machine | Cleared (`unit.sqf:124-173`) |
| `bcombat_skill_orig`, `bcombat_skill_orig_scalar`, `bcombat_initialized`, `bcombat_disposition` | Public | Kept. The new owner re-applies skill from the published baseline (`unit.sqf:74-93`) |
| `bcombat_lean` | Public | Kept. The new owner's `lean_guard` exits the pose (`lean.sqf:181,251-259`) |
| Line-of-fire watch list entry | Old machine | Its variables are cleared, and the list heals itself (`maintenance.sqf:221-228`) |
| CBA class handlers (`InitPost`, `Local`, `Hit`, `FiredMan`, `Suppressed`, `Killed`) | Every machine | Unaffected |
| Group `CommandChanged`, `LeaderChanged`, `UnitLeft` | Machine that added them | Removed when the last local member leaves (`owner.sqf:272-293`) and added again on the new owner when needed |
| Group variables: `bcombat_cover_blacklist`, `bcombat_halt`, `bcombat_ambush_until`, grenade and smoke clocks (`event_handlers.sqf:34`) | Machine that wrote them, not public | Not carried across. The new owner starts fresh, so the squad's spacing between throws restarts (**inferred**). The old machine keeps stale copies |
| Group behaviour set by bCombat | Engine group state | Persists |

Transfers in Antistasi are rare: commander changes, statics to the client that placed them (`core/functions/Base/fn_updateRebelStatics.sqf:151`), Petros and vendors to the server. When a headless client disconnects, Antistasi asks for a restart (`core/functions/Base/fn_onHeadlessClientDisconnect.sqf`). ACE's headless module, which is off by default, moves groups after every server `InitPost` of a man (`addons/headless/XEH_postInit.sqf:11`, `fnc_transferGroups.sqf`).

### Zeus, ACE and the planning helper

The two classes, from `characters_f.cpp` (**code**):
- `C_man_1` (line 1932): `Civilian_F` → `Civilian` (side 3, civilian) → `CAManBase`. Scope 2, simulation `soldier` (from `Man`), config init `BIS_fnc_unitHeadgear` if local.
- `VirtualMan_F` (line 2210): scope 1, `scopeCurator` 0, side 7 (logic), `sideVirtual` 3, `isPlayableLogic` 1, model `invisibleMan.p3d`. Config init `bis_fnc_initVirtualUnit`, which only stores a side variable locally and turns damage off (`functions_f_curator`, `objects\fn_initvirtualunit.sqf`). CBA enables its extended handlers explicitly (`addons/xeh/CfgVehicles.hpp:184-186`).

Neither class gets bCombat's danger FSM, because `Civilian_F` sets its own.

| | Master: `calculatePath ["man", …]` | `claude/route_planner_agent`: `createAgent "VirtualMan_F"` | `calculatePath` with `VirtualMan_F` (predicted) |
| --- | --- | --- | --- |
| Class and side | `C_man_1`, civilian. The binary holds a fixed table next to calculatePath's error string (`C_man_1`, `C_Offroad_01_F`, `B_MBT_01_cannon_F`, `B_APC_Tracked_01_rcws_F`, `C_Rubberboat`, `B_Heli_Light_01_F`) (**code**, strings) | `VirtualMan_F`, logic | Logic, if the engine accepts a class name at all. The strings do not show it, and the probe must check the return value and the RPT (**verify**) |
| Machines | Owner only (0 of 30 elsewhere, **counted** on the branch) | Every machine for 3–5 frames. Hidden everywhere only when the server makes it (**counted**, branch) | Owner only, if it is made by the same path as `calculatePath`'s civilian (**inferred**) |
| CBA `Init`/`InitPost`, so ACE, ZEN and Antistasi class handlers | None (**counted**, branch) | On the owner: `Init`, and `InitPost` from the next frame | None, if they depend on the creation path (**inferred**) |
| ACE or ZEN Zeus auto-add (server `AllVehicles` `InitPost`, then the next frame; both off by default: ACE `addons/zeus/XEH_preInit.sqf:9-18`, ZEN `addons/common/XEH_postInit.sqf:372-427`) | Never added | Added only when the server made the agent. It shows as editable for about 3 frames and then drops out at deletion. Whether `scopeCurator = 0` blocks the add is **verify**. On the maintainer's server Antistasi's enemies are on headless clients, so their planners are never added | Never added (**inferred**) |
| Antistasi Zeus | Logs only `CuratorObjectPlaced` (`core/functions/init/fn_initZeusLogging.sqf:89`) and adds only its own vehicles (`zeus/functions/init/fn_initVehicle.sqf:81`). It never sees any of the three | The same | The same |
| ACE man handlers | None run | ACE treats the class as a non-soldier: dragging excludes it (`addons/dragging/CfgEventHandlers.hpp:23`), the interaction menu skips it (`addons/interact_menu/functions/fnc_compileMenu.sqf:29-32`), and medical adds no damage handler (`addons/medical_engine/XEH_postInit.sqf:14`). What does run: a 2 s medical timer that exits, `Respawn` handlers from medical and fire, captives and mute checks, three public name variables set the frame after `InitPost` (`addons/common/CfgEventHandlers.hpp`, `fnc_setName.sqf`), and on the server, if enabled, a headless rebalance request | None (**inferred**) |
| ZEN | Nothing | `InitPost` on every machine schedules `applySkills`, which does nothing unless global skills are on | Nothing (**inferred**) |
| What remains after deletion | Nothing found | Handlers and variables die with the object. The CBA timer exits; no JIP or array entries were found | Nothing found |
| Triggers | Civilian present sees it, 78 of 78 every frame (**counted**, branch) | Game Logic present sees it, 78 of 78 | Game Logic present on the owner only (**inferred**) |
| Antistasi sweeps | Its man sweeps exclude civilians or match players and `HeadlessClient_F` | One could see it: when an ACE-unconscious soldier wakes, Antistasi picks the nearest non-civilian within 50 m (`core/functions/init/fn_initACEUnconsciousHandler.sqf:90-100`). A planner there for its 3–5 frames would stop that surrender; negligible | As for `VirtualMan_F`, on the owner only |

Verdict from the sources: none of the three leaves state behind or triggers a framework reaction a player would see. The `VirtualMan_F` agent costs a few extra handler calls and three broadcast variables per request on the machine that made it. The third choice, if the engine accepts it, would combine the civilian's single machine with the logic side.

### Runs to schedule

In order of value. "Branch" means `claude/framework_compatibility` at `a2850f5`.

1. **The hop guard.** On the branch, run `python3 tools/run_tests.py -k c3_hop_guards`, 3 repeats, then `python3 tools/run_tests.py --hc -j auto` once. Pass means the new "G4 captive" assertion holds with no RPT warnings. If it fails, a captive still brakes, so `hop_may_brake` is not what decides the brake.
2. **Surrender during a hop**, a new probe on master `d7e1241` and on the branch, 10 repeats each. Start a cover move as G4 does. When `hop_active` and speed is above 1 m/s, run what `fn_surrenderAction.sqf:22-33` does: `allowDamage false`, `setCaptive true`, `stop true`, `disableAI` `MOVE`, `AUTOTARGET`, `TARGET` and `ANIM`, `setUnitPos "UP"`, then `playMoveNow "AmovPercMstpSnonWnonDnon_AmovPercMstpSsurWnonDnon"`. Log `animationState` at 0.1, 0.5, 1 and 3 s, and `checkAIFeature` `MOVE`, `TARGET` and `AUTOTARGET` at 1 s.
   - Predicted on master: the hands-up state is missing in most repeats, and the features are back on.
   - Predicted on the branch: `AmovPercMstpSsurWnonDnon` in 10 of 10, with the features still back on (item 2).
   - If master also reaches the hands-up state, item 1 is wrong.
3. **A standing post under fire**, 10 repeats on master. One soldier on open ground with `setUnitPos "UP"`, `disableAI "PATH"` and `doStop`, and a visible enemy firing near him. Log `stance` every 0.2 s for 10 s. Any `PRONE` sample confirms item 3.
4. **`calculatePath` with `VirtualMan_F`**, already being probed. Check the return value and the class (`typeOf`), the machines it exists on, CBA `Init`/`InitPost`, and Civilian and Game Logic present triggers, as in the branch table.
5. **Order of the skill snapshot**, low value. From a scheduled script, create 8 soldiers, then `setSkill 0.3` on each, with and without a `sleep 0.1` between. Compare `bcombat_skill` with `skill _unit` at 5 s, 10 repeats.

### Checklist for an evening on the maintainer's server

Antistasi with ACE and ZEN, bCombat master, then the branch.

1. Take an outpost by assault. At the moment of capture, does every defender raise his hands? Count those standing without the pose.
2. Watch a sentry standing on open ground while you fire near him. Does he drop prone and stand straight back up?
3. Go undercover and drive past a garrison and a patrol that are fighting someone else. Are you compromised sooner than without bCombat? Expected: no.
4. Knock out an enemy with ACE and let him wake. Does he resume fighting or surrender as Antistasi decides, without being pulled to cover while unconscious?
5. Hand over command during a fight. Do the high-command squads that move to the new commander keep fighting, or stand still?
6. Take control of one of your squad's AI during a fight. What does your own body do, and can you play normally once you return?
7. With Zeus open and ACE or ZEN auto-add switched on, watch a server-side fight on the planning branch. Do man icons flicker on soldiers' spots?

## Implications

- Item 1 is the only finding with a ready fix. The covering test is named, and the rest needs runs 1 and 2.
- Item 2 is a general limit of save and restore that every framework lock can meet. It belongs with whoever next changes `restore_ai_state` and should be recorded in [command ownership](../command_ownership.md) once run 2 confirms it.
- Items 3, 4 and 6 are small, self-contained guards to plan after their runs. Item 6 would also give other frameworks a supported way to opt units out.
- The sources give no reason to prefer one planning helper over another for Antistasi, ACE, ZEN or CBA. The choice can rest on the trigger and cost evidence already gathered on `claude/route_planner_agent`.
- What would change these conclusions: run 2 showing that the engine plays the surrender move anyway; a newer Antistasi release that replays the pose; or ACE or ZEN auto-add being on by default somewhere it matters.
- Not established: whether `scopeCurator = 0` stops `addCuratorEditableObjects`; whether `disableAI` and `forceSpeed` are local in effect, which the code assumes; whether `fleeing` survives a change of group; whether a strong `setUnitPos` overrides a forced prone at once.

## Resume

Complete as a source study. The next action is runs 1 and 2. The guard commit `a2850f5` is the only temporary change, and it is not run.
