# Framework compatibility: Antistasi Ultimate, ACE3, ZEN and CBA

[Research queue](README.md) · Last updated 2026-12-23 · Sources read against master `d7e1241` · Conflicts 1 and 3 and two locality questions run on 1.29 `67a037c` · [Fixes and counts](../plans/framework_guards.md)

## Answer

**Conflicts 1 and 3 are real and fixed on `claude/framework_guards`. The other seven rest on reading.** The study was written by reading source and config alone. On 23 December 2026 two conflicts and two questions about a change of machine were run in the VR test mission. No framework was loaded: scripted stand-ins replay the calls these sources make. The [record of the fixes](../plans/framework_guards.md) has the method, the counts and what was changed.

| Conflict | State on 23 December 2026 |
| --- | --- |
| [1. Surrender in the middle of a direct hop](#conflicts-ranked) | **Reproduced.** 12 of 12 soldiers lost the pose on 1.29. Fixed |
| 2. ACE's flashbang and the skill baseline | **Not run here.** The skill bookkeeping is being changed on `claude/skill_baseline_fix` |
| 3. Restoring an action re-enables locks set after it started | **Reproduced**, 12 of 12. Fixed for locks that come with `ANIM`, as a pose, a revive or a surrender sends them. A lock without it stays a limit of the engine |
| 4. Standing posts drop prone once under fire | **Not run** for a strong stance. The same drop over an *animation lock* was found and fixed: 6 of 6 on 1.29 |
| 5. Skill snapshot before the framework sets skill | **Not run** |
| 6. Group alertness and Antistasi's commander | **Not run** |
| 7. No opt-out a framework knows | A convention. Nothing to run |
| 8. "Control unit" | **Not run** |
| 9. A panicked runner steered into cover | **Not run** |
| [Locality](#locality-what-a-transfer-does-to-bcombats-state): features and speed cap of a hop | **Run.** Nothing left behind in either direction |
| Locality: weak stance after a round trip | **Run. A defect**, 3 of 3 on 1.29. Fixed |

Every result still has to be [confirmed with the real frameworks](#checklist-for-a-server-with-the-frameworks).

**Conflict 1.** When Antistasi surrenders a soldier who is in a direct hop, bCombat's hop brake plays over the hands-up animation. A garrison surrenders as a body when its zone falls, so soldiers still fighting can be caught mid-move, and Antistasi plays the hands-up move once. It takes a hop in progress at that moment, a few seconds in a fight, so expect it for the odd soldier and not for the whole garrison. A revive or radio animation, which locks the animation without making anyone captive, is cut off in the same way.

**Conflict 2.** An ACE flashbang on a suppressed soldier can lower the skill for good. ACE divides the skills by 50 and later multiplies them by 50. bCombat takes both changes for the mission's own and adopts them, so the suppressed value becomes the new baseline. This is arithmetic on both sources, not a run.

**Conflict 3.** When an action ends, bCombat restores the AI features it switched off, even if a framework has switched the same ones off in the meantime. The engine keeps one flag per feature and leaves no trace of a second lock.

Most of what the brief asked to worry about holds up. bCombat's own reveal and hearing skip captives, so they do not expose an undercover player. It yields to the unconscious states that ACE and Antistasi produce. It respects Antistasi's garrison locks, and it never changes a group's speed mode, formation or combat mode.

For the planning helper, keep `calculatePath ["man", …]` for soldiers the server does not own. **The third choice does not exist:** given `VirtualMan_F`, `calculatePath` still plans on a hidden `C_man_1`. And a headless client's `createAgent` planner is visible to the server's AI, which lists it in `targets`. Antistasi makes its enemies on headless clients whenever a server has them.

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

bCombat lines are those of master `d7e1241`.

The text below is the reading as it stood. Dated notes say what the runs showed.

Labels: **code** means read in code or config at the file and line given. **counted** means taken from existing output with its denominator. **inferred** means reasoned from code without a run. **verify** means only a run can settle it.

## Reproduction

This is a literature study, so the method takes the place of a scene. For each kind of Antistasi infantry I read where it is created, on which machine, and every command given to it after creation. I then found the bCombat guard that meets each command or state. For ACE, ZEN, CBA and Antistasi I listed every handler that runs on a new man, and every sweep of the world that could see a man who lives for five frames. No Arma server was started for the reading. The runs of 23 December are described in [the record of the fixes](../plans/framework_guards.md#evidence-before-implementation).

## Results

### Conflicts, ranked

**1. Surrender in the middle of a direct hop. Reproduced and fixed. Visible, for the odd soldier.**
- *Antistasi*: when rebels take a zone, every soldier of the old garrison surrenders (`core/functions/Base/fn_markerChange.sqf:64-65`, **code**). That includes soldiers who are still fighting and who are not `fleeing`. `core/functions/AI/fn_surrenderAction.sqf:22-33` turns damage off, sets `setCaptive true` and `stop true`, and disables `MOVE`, `AUTOTARGET`, `TARGET` and `ANIM`. It sets strong `setUnitPos "UP"` and plays `AmovPercMstpSnonWnonDnon_AmovPercMstpSsurWnonDnon` once with `playMoveNow` (line 33). Nothing in the source plays that move again; the only other uses are a mission and an encounter (**code**). The other surrender triggers reach soldiers who are already fleeing or just waking, and a hop has ended by then: `AI/fn_AIreactOnKill.sqf:73-97` requires `fleeing`, and the paths through `Revive/fn_unconsciousAAF.sqf:75` and `init/fn_initACEUnconsciousHandler.sqf:87,100` start from unconsciousness.
- *bCombat*: a running hop is checked every 0.08 s (`addons/main/lib/hop.sqf:41,924-927`), and the check returns "not eligible" for a captive (`hop.sqf:935`, **code**). The cover task's own guard can end the hop first, through `hop_stop`, which brakes in the same way (`task.sqf:1616`, `hop.sqf:1103-1111`). `hop_end` then brakes with `playMoveNow` of the stop animation (`hop.sqf:1052-1060`). `bcombat_fnc_hop_may_brake` (`hop.sqf:1024-1032` before the fix) tests that the soldier is alive, local, not a player, not remote-controlled, on foot and not incapacitated, but not `captive`. Scripted animation commands ignore an `ANIM` lock (`lean.sqf:25`, nine of nine, **counted** there). The hop then restores `MOVE`, `TARGET` and `AUTOTARGET` (`hop.sqf:1098`, `unit.sqf:19-33`).
- *Seen in play* (**inferred**): an enemy who has surrendered but whose hands do not go up. Antistasi strips his weapons in the same script (`fn_surrenderAction.sqf`, `setUnitLoadout`), and what the engine then shows is **verify**. Whether the pose holds even without bCombat is not known either, so the probe needs that control. Players use the pose to decide whether to shoot, and Antistasi charges city support for killing an unarmed soldier (`core/functions/EventHandler/fn_enemyUnitKilledEH.sqf`, around lines 59-70). ACE's own surrender puts its pose back on `AnimChanged` (`addons/captives/functions/fnc_setSurrendered.sqf:55-68`, `fnc_handleAnimChangedSurrendered.sqf`), so it heals itself. Antistasi's does not.
- *Run, 23 December* (**counted**, 1.29 `67a037c`): the pose holds without bCombat, 16 of 16, so the control the reading asked for exists. A surrender during a dash ended kneeling with the rifle in 12 of 12, with and without the loadout strip, in a cover move and in a dash of its own. A bCombat soldier who was standing still kept the pose, 4 of 4. A soldier given a revive animation in mid-dash, not captive, was cut off after about 1.7 s in 8 of 8.
- *What the reading had wrong*: its guard `a2850f5` kept the brake off a captive and left the rest alone, and it expected a captive whom nobody has posed to finish "the strides already queued". The run cycle has no such end. With the brake off, a captive ran 17.6 m in 6 s and came to rest after about 20 m. One whose animation was locked was still running after 20 s and 59 m.
- *Fix*: a captive or animation-locked body belongs to whoever claimed it. The hop ends in the frame that sees the claim, plays nothing, and half a second later ends its own stride only if nothing else has started on that body. The test is `test_framework_guards`. A pose sent 0.3 to 0.5 s *after* the claim can still be lost, which [the record](../plans/framework_guards.md#the-pose-that-comes-late) counts. None of the poses read here comes that late.

**2. ACE's flashbang and bCombat's skill baseline. Not run here. Likely where ACE flashbangs are used in a firefight, lasting, hard to notice.**
- *ACE*: on every local man within 20 m, a flash divides nine skills by 50, `aimingAccuracy` and `spotDistance` among them. When the reaction ends, up to 7 s later by strength, it multiplies the current values by 50 (`addons/grenades/functions/fnc_flashbangExplosionEH.sqf:42-65`, `addons/main/script_macros.hpp:161`, **code**).
- *bCombat*: a skill that differs from its own last write by more than 0.001 is adopted as the mission's new baseline and published (`suppression.sqf:902-920`, **code**). It writes on every maintenance pass (`maintenance.sqf:236-241`, `bcombat_features_clock`, 3 s) and on suppression updates.
- *Result* (**inferred**, arithmetic on both sources): if bCombat writes at least once during the flash, the divided value becomes the baseline, and ACE's multiplication then brings back the *suppressed* value as the baseline. From 0.5 with no native suppression: 0.5 at level 0, 0.34 at 25, 0.20 at 50, 0.10 at 75. Repeated flashes ratchet it down. The published baseline carries the loss across a transfer.
- *Remedy*: skip the whole of `suppression_apply_skills` while `ace_grenades_flashStrength` is above 0. ACE publishes that on the soldier in the call that divides, and sets it to 0 in the call that multiplies. Skipping only the adoption is not enough: bCombat would write the full skill back during the flash, and ACE would then multiply that by 50. Not done: it changes the skill logic and needs a test.

**3. Restoring an action re-enables locks set after it started. Reproduced. Fixed where the lock includes `ANIM`.**
- *bCombat*: `bcombat_fnc_restore_ai_state` (`unit.sqf:19-33`) re-enables every feature that was on when its action began (**code**). The save sites switch off `MOVE`, `TARGET`, `AUTOTARGET`, `FSM` and `FIREWEAPON` (`geometry.sqf:678`, `hop.sqf:730`, `task.sqf:954,1313,1690,2128,2927`).
- *The other side* switches the same features off in the meantime (**code**). Antistasi surrender (above); `core/functions/AI/fn_unitGetToCover.sqf`, which switches off `AUTOTARGET`, `TARGET`, `FSM` and more until up to 31 s after he reaches cover; `AI/fn_chargeWithSmoke.sqf:21-32` (`MOVE`); `AI/fn_hideInBuilding.sqf:28-49`. ACE's flashbang uses `addons/common/functions/fnc_disableAI.sqf` (`MOVE`, `TARGET`, `AUTOTARGET`, `FSM`).
- *Seen in play* (**inferred**): a surrendered soldier who turns to watch the fight, or a flashbanged one who recovers early. Antistasi's `stop true` and its own later `enableAI` calls hide most of it.
- *Run, 23 December* (**counted**, 1.29 `67a037c`): `MOVE`, `TARGET` and `AUTOTARGET` were back on under the surrender in 12 of 12. A second `disableAI` changes nothing a script can read and raises no event, and one `enableAI` clears both, so the engine cannot say who locked a feature.
- *Fix*: bCombat never switches `ANIM` off, and ten of the eleven places read here that pose a soldier lock it together with the others. If `ANIM` was locked during an action, bCombat owes `MOVE`, `TARGET`, `AUTOTARGET` and `FSM` until it is free again instead of giving them back at once. `FIREWEAPON` and the speed cap return as before.
- *Left as a limit*: a lock that comes without `ANIM` during an action is still lifted when the action ends. That is ACE's flashbang, `fn_chargeWithSmoke.sqf` and a mission's bare `disableAI "MOVE"`. `PATH` is respected, because bCombat never touches it.

**4. Antistasi's standing posts can drop prone once under fire. Not run. Plausible, brief.**
- *Antistasi*: garrison soldiers are held standing with strong `setUnitPos "UP"` (`patcom/functions/Patcom/fn_patrolGroupGarrison.sqf:67-72`, `core/functions/CREATE/fn_createAIOutposts.sqf:316-323`, `CREATE/fn_milBuildings.sqf:73-74`, **code**).
- *bCombat*: every stance write is `setUnitPosWeak`, which a strong order overrides, except one. On a high-priority suppression event, `suppression.sqf:651-665` plays prone with `playMoveNow` (**code**). That is gated by `is_ai_unit`, but not by a mission's strong stance or by `can_reposition`. Above 0.25 m ATL, `stance_set` picks the middle stance (`suppression.sqf:1653`), so only posts on the ground can drop.
- *Seen in play* (**verify**): a sentry drops prone and gets straight back up when strong `UP` reasserts.
- *Remedy*: skip the forced prone when `unitPos` reads anything but `"Auto"` and bCombat did not set it. Not done: it needs the run first.
- *Related, run on 23 December* (**counted**): under an `ANIM` lock the forced prone did play, 6 of 6 on 1.29, and it cut a revive animation short, 3 of 3. It now leaves such a soldier alone. Captives never reached it, 3 of 3.

**5. Skill snapshot taken before the framework sets skill. Not run. Certain in code, small in play.**
- *bCombat* snapshots skill at CBA `InitPost` (`unit.sqf:47-64,96-114`, **code**), which runs the frame after creation (`addons/xeh/fnc_init.sqf:38-44` in CBA, **code**).
- *The other side*: Antistasi sets skill in `core/functions/CREATE/fn_NATOinit.sqf:154-180` after `fn_spawnGroup` has created the whole group, which itself does not sleep (**code**; not every caller was read). Whether that lands before or after `InitPost` depends on the scheduler (**inferred**). ZEN's global AI skills, which are off by default, apply one frame after `InitPost` (`addons/ai/functions/fnc_initMan.sqf:22`, `fnc_applySkills.sqf:36-60`).
- *Who wins*: aim and spotting are adopted as the new baseline at the next tick (`suppression.sqf:902-920`, **code**). The scalar `bcombat_skill` stays at its creation-time value (`unit.sqf:82`). It scales the suppression penalty and recovery (`suppression.sqf:57,556,739,877`, `fsm.sqf:325`).
- *Remedy*: adopt a changed `skill _unit` as well, as is done for the two sub-skills.

**6. Group alertness overlaps Antistasi's own commander. Not run. Real overlap, low impact.**
- *bCombat* raises a group to COMBAT (`hearing.sqf:39`, `suppression.sqf:70`) or AWARE (`hearing.sqf:118`) and does not lower it again (**code**, as documented in [command ownership](../command_ownership.md)).
- *Antistasi*: its commander re-applies SAFE, LIMITED and WHITE, or COMBAT, FULL and RED, on every pass (`patcom/functions/Patcom/fn_patrolSetCombatModes.sqf`). A pass comes every `round(count allUnits / 2 * 1.2)` s (`fn_patrolLoop.sqf`), about two minutes with 200 units (**code**). Antistasi's own cover script refuses a soldier already in COMBAT or STEALTH (`core/functions/AI/fn_unitGetToCover.sqf:5`).
- *Who wins*: the commander at its next pass. bCombat's escalation can pre-empt Antistasi's cover script, which is arguably the better outcome.

**7. There is no opt-out a framework knows to set. Convention, not a bug.**
- *Antistasi* switches LAMBS off on every unit it makes (`core/functions/init/fn_initServer.sqf:368-376`, `fn_initClient.sqf:61-69`). It warns about LAMBS, VCOM and ASR (`ultimate/functions/init/fn_checkMods.sqf:33-47`) and ends the mission under ASR AI3 (`core/functions/init/fn_modBlacklist.sqf:7`). It names no other danger mod (**code**).
- *bCombat* reads `bcombat_garrisoned` (`predicates.sqf:162,196`) but nothing sets it, and its exclusion lists are settings, not unit variables.
- *Remedy*: a documented per-unit or per-group variable (for example "leave this soldier to the mission"), checked in `is_active`.

**8. Antistasi's "control unit" turns the player's own body into an AI leader. Not run. Real, arguably correct.**
- *Antistasi*: `core/functions/REINF/fn_controlunit.sqf:48` and `fn_controlHCsquad.sqf:50` use `selectPlayer` for up to `aiControlTime` (**code**).
- *bCombat*: the fallback init adopts the vacated body (`maintenance.sqf:191-199`), which then fights, takes cover and moves as AI (**inferred**). When control returns, bCombat yields because the body is a player again. Whether leftover `forceSpeed` and `setUnitPosWeak` matter to a player is **verify**.

**9. A panicked runner may be steered into cover. Not run. Uncertain.**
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
| Native lean on a surrendering soldier | The lean exit plays nothing while `ANIM` is locked (`lean.sqf:199-205`), and the lean is off by default. Open: a captive in the leaning pose *without* that lock still gets the exit animation | **code** |

### Zeus, ACE and the planning helper

Not part of the runs of 23 December. This section is the reading and another branch's measurements as they stood.

The two classes, from `characters_f.cpp` (**code**):
- `C_man_1` (line 1932): `Civilian_F` → `Civilian` (side 3, civilian) → `CAManBase`. Scope 2, simulation `soldier` (from `Man`), config init `BIS_fnc_unitHeadgear` if local.
- `VirtualMan_F` (line 2210): scope 1, `scopeCurator` 0, side 7 (logic), `sideVirtual` 3, `isPlayableLogic` 1, model `invisibleMan.p3d`. Config init `bis_fnc_initVirtualUnit`, which only stores a side variable locally and turns damage off (`functions_f_curator`, `objects\fn_initvirtualunit.sqf`). CBA enables its extended handlers explicitly (`addons/xeh/CfgVehicles.hpp:184-186`).

Neither class gets bCombat's danger FSM, because `Civilian_F` sets its own.

**Measured on `claude/route_planner_agent`** (**counted** there, not here; probes at `915e9da`, results in that branch's report, uncommitted when read at 16:06 on 23 December, shared machine):
- `calculatePath` given `VirtualMan_F` still plans on a hidden `C_man_1`, civilian, seen by a Civilian present trigger 60 of 60 times. The class only adds a run of that class's `Init` handlers. The earlier prediction here, that it would combine one machine with the logic side, was wrong.
- A headless client's `createAgent` planner was created on the server 40 of 40 times and was unhidden there in all 151 frames. A server-side enemy at 25 m, who already knew the soldier, knew the planner at 4 and listed him in `targets` on every frame. He did not turn or shoot.

| | Master: `calculatePath ["man", …]` | `claude/route_planner_agent`: `createAgent "VirtualMan_F"` | `calculatePath` with `VirtualMan_F` |
| --- | --- | --- | --- |
| Exists | Yes | Yes | **No.** It is the first column plus the class's `Init` handlers |
| Class and side | `C_man_1`, civilian, hidden | `VirtualMan_F`, logic | `C_man_1`, civilian, hidden (**counted**, branch) |
| Machines | Owner only: 0 of 40 on the server (**counted**, branch) | Every machine for 3–5 frames. Hidden everywhere only when the server makes it. **Made by a headless client, it is unhidden on the server** (**counted**, branch), and on other clients and headless clients (**inferred**) | Owner only (**counted**, branch) |
| Enemy AI on other machines | Nothing to see | Lists it in `targets` for its frames, at the soldier's exact spot. Whether that gives away a soldier the enemy has *not* seen, and whether the entry lasts, is **verify** (`probe_planner_reveal.sqf` on that branch, not run) | Nothing to see |
| Antistasi's commander | Nothing | Its enemy query passes the enemy sides to `targets` (`patcom/functions/Patcom/fn_patrolGetEnemies.sqf:9-23`), and logic is not one of them (**code**). A last known position that spreads to the soldier himself would count | Nothing |
| CBA `Init` and `InitPost`, so ACE and ZEN class handlers | None (**counted**, branch) | On the owner: `Init`, and `InitPost` from the next frame. None on other machines (0 of 80, **counted**, branch) | `Init` of the requested class on the owner (**counted**, branch) |
| Plain Zeus | Never adds an object a script makes. `scopeCurator` 0 keeps `VirtualMan_F` out of the create menu (**code** for the value, effect **inferred**) | The same | The same |
| ACE or ZEN auto-add to Zeus: a server `AllVehicles` `InitPost`, then one frame; both off by default (ACE `addons/zeus/XEH_preInit.sqf:9-18`, ZEN `addons/common/XEH_postInit.sqf:372-427`) | Never added | Added only when the server made it, for about 3 frames until its deletion (**inferred**). A headless client's never is | Never through `InitPost` (**inferred**; only `Init` was seen) |
| Antistasi's Zeus code | Logs only `CuratorObjectPlaced` (`core/functions/init/fn_initZeusLogging.sqf:89`) and adds only its own vehicles (`zeus/functions/init/fn_initVehicle.sqf:81`) | The same | The same |
| ACE man handlers | None run | Run: a 2 s medical timer that exits, `Respawn` handlers from medical and fire, captives and mute checks, up to three public name variables two frames after creation (`addons/common/CfgEventHandlers.hpp`, `fnc_setName.sqf`), and on the server a rebalance request if ACE Headless is on. Skipped for this class: dragging (`addons/dragging/CfgEventHandlers.hpp:23`), the interaction menu (`addons/interact_menu/functions/fnc_compileMenu.sqf:29-32`), the medical damage handler (`addons/medical_engine/XEH_postInit.sqf:14`) | The `Init` ones of the class (**inferred** from the counted `Init`) |
| ZEN AI | Nothing | `InitPost` on the owner schedules `applySkills`, which does nothing unless global skills are on | Nothing (**inferred**) |
| Left after deletion | Nothing found | Handlers and variables die with the object. The CBA timer exits. No JIP or array entries found | Nothing found |
| Triggers | **Civilian present** sees it, 78 of 78 every frame (**counted**, branch) | **Game Logic present** and **Anybody present** see it, on the server too | Civilian present, 60 of 60 (**counted**, branch) |
| Antistasi's sweeps | They exclude civilians or match players and `HeadlessClient_F` | One could see it: when an ACE-unconscious soldier wakes, Antistasi takes the nearest non-civilian within 50 m (`core/functions/init/fn_initACEUnconsciousHandler.sqf:90-100`). A planner there in its 3–5 frames would stop that surrender; negligible | As the first column |

**Verdict.** Zeus, ACE, ZEN and Antistasi's scripts give no strong reason against either helper that exists. The view of enemy AI does. On a server whose enemies live on several headless clients, nearly every `createAgent` planner is made off the server and is unhidden to AI on the others. If it gives away an unseen soldier, it breaks the rule that only perceived knowledge is used. Until `probe_planner_reveal` has run, use `createAgent` only for soldiers the server owns, or keep the civilian. The civilian's cost is a mission's **Civilian present** trigger over a fight. I did not search Antistasi's mission files for such triggers.

### Locality: what a transfer does to bCombat's state

| State | Lives | On `setGroupOwner` or loss of locality |
| --- | --- | --- |
| Owner record `bcombat_owner`, decision log | Variable on the old machine | Dropped (`unit.sqf:145`). The new owner starts empty |
| Task script and claim | Old machine | Terminated without commands (`unit.sqf:136`). The engine order last issued does not cross the transfer ([command ownership §4.6](../command_ownership.md)); the failing "stands after his group returns from a headless client" case is being studied on `claude/late_orders` |
| Hop: per-frame handler, `AnimDone` handler, `bcombat_hop` | Old machine | Stopped without a brake (`unit.sqf:138`) |
| AI-feature snapshots (`bcombat_task_ai_state`, `bcombat_stop_ai_state`, `bcombat_lof_ai_state`, `bcombat_hop_ai_state`, `bcombat_cover_pause`) and the `disableAI` and `forceSpeed` they undo | Old machine. Neither crosses: the new owner finds every feature on and no cap while the old one still holds them off (**counted**, 23 December) | Kept for a round trip and restored on return (`unit.sqf:177-182`), from the server and from a headless client (`test_hc_framework_guards` L3, `test_hc_locality`). Left as unused variables if the soldier never comes back |
| Weak stance, `setUnitPosWeak` | Old machine. The new owner finds `Auto` (**counted**) | 1.29 gave back only a peek's stance. A soldier suppressed prone or crouched when he left kept that stance for good on his return, 3 of 3 and still 46 s later (**counted**). Fixed: any weak stance bCombat holds is released on return through `bcombat_stance_restore` |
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

### Antistasi infantry: who makes them and what bCombat meets

| Kind | Created where | What bCombat meets |
| --- | --- | --- |
| Occupier and invader garrisons and patrols | On the least-loaded headless client or the server, by `remoteExec` from `core/functions/Base/fn_scheduler.sqf`. Never transferred afterwards | Garrison locks (fine), standing posts (4), commander passes (6), surrender on capture (1) |
| Attack and reinforcement waves | The same scheduler | Commander SAD waypoints near the enemy leader (`patcom/functions/Patcom/fn_patrolAttack.sqf`) are group waypoints, which bCombat treats as the waypoint leash |
| Rebels in a player's squad | On the player's client | Player-led rules (`is_player_led`, `predicates.sqf:81-84`). `AUTOCOMBAT` is disabled by Antistasi (`core/functions/REINF/fn_reinfPlayer.sqf:43`) |
| Rebel high-command squads | On the server or a headless client, moved to the new commander's client by `setGroupOwner` on a change of commander (`core/functions/OrgPlayers/fn_theBossTransfer.sqf:41,52`), possibly mid-fight | AI-led, so full initiative. The commander's orders are waypoints, not unit commands |
| Rebel garrisons | The same commander code as above (`core/functions/CREATE/fn_createSDKgarrisons.sqf:165-177`) | As for occupier garrisons |
| Civilians | Several | Outside bCombat's scope |

Player orders and framework orders look the same to bCombat. Both are unit commands or waypoints, and bCombat yields to both through `CommandChanged` and its checks on the current command. It does not need to tell them apart.

### Checklist for a server with the frameworks

Antistasi with ACE and ZEN, first 1.29 and then `claude/framework_guards`. The first group confirms the fixes with the real frameworks. The rest covers what was only read.

*Fixed, to be confirmed*

1. Take an outpost by assault. At the moment of capture, does every defender raise his hands? Count those who stand or kneel without the pose. On 1.29 expect the odd one. In the log (debug level 30), `hop_end()` lines with `result=not eligible` or `cannot reposition` name the soldiers who were in a dash.
2. After the capture, watch one of those who surrendered in a dash for a minute. Does he keep still and keep facing his way, without turning to the fight?
3. Let an enemy medic reach a wounded comrade under fire, several times. Does the revive animation play to its end? Does the medic fight on afterwards?
4. With ACE, handcuff or surrender an AI who is running to cover (Zeus module or a script). Does the pose come at once and stay? ACE replays its pose, so 1.29 may also end right, after a flicker.
5. Give an ACE-captive soldier back his freedom, and end a ZEN ambient animation on a soldier. Does he move and turn again within a few seconds?
6. Drag a wounded comrade with Antistasi's AI medics. This pose waits for the running stride to end, so if the helper was in a dash it can be lost on both builds.
7. With a headless client, suppress a squad until it lies down, then have the squad change machine and come back (a change of commander does it). Do its soldiers stand up again once the fire stops?
8. Look for soldiers stuck without moving after any of the above. `_unit getVariable "bcombat_owed_ai_state"` on the owning machine should be nil once the animation is unlocked.

*Read only*

9. Watch a sentry standing on open ground while you fire near him. Does he drop prone and stand straight back up?
10. Go undercover and drive past a garrison and a patrol that are fighting someone else. Are you compromised sooner than without bCombat? Expected: no.
11. Knock out an enemy with ACE and let him wake. Does he resume fighting or surrender as Antistasi decides, without being pulled to cover while unconscious?
12. Hand over command during a fight. Do the high-command squads that move to the new commander keep fighting, or stand still?
13. Take control of one of your squad's AI during a fight. What does your own body do, and can you play normally once you return?
14. Throw ACE flashbangs at a squad you are suppressing, twice, and let it recover. Do its soldiers shoot clearly worse than an untouched squad for the rest of the fight?
15. With Zeus open and ACE or ZEN auto-add switched on, watch a server-side fight on the planning branch. Do man icons flicker on soldiers' spots?

### Runs

*Done on 23 December, for conflicts 1 and 3 and locality*: `test_framework_guards` and `test_hc_framework_guards` keep what the probes found. The [late-pose probe](probes/framework_compatibility/README.md) replays the one case that is a trade.

*Still to schedule*, in order of value:

1. **A standing post under fire**, 10 repeats. One soldier on open ground with `setUnitPos "UP"`, `disableAI "PATH"` and `doStop`, and a visible enemy firing near him. Log `stance` every 0.2 s for 10 s. Any `PRONE` sample confirms item 4.
2. **The flashbang ratchet**, a VR scene without ACE, 5 repeats, once `claude/skill_baseline_fix` has settled. Set `aimingAccuracy` and `spotDistance` to 0.5 and let bCombat adopt them. Hold `bcombat_suppression_level` at 50, divide both skills by 50, wait 5 s, multiply by 50, release the suppression and wait 10 s. A baseline (`bcombat_skill_ac`) near 0.20 instead of 0.5 confirms item 2.
3. **Does a planner give away an unseen soldier?** `probe_planner_reveal.sqf` on `claude/route_planner_agent`, that branch's run. It decides the helper for soldiers the server does not own.
4. **Order of the skill snapshot**, low value. From a scheduled script, create 8 soldiers, then `setSkill 0.3` on each, with and without a `sleep 0.1` between. Compare `bcombat_skill` with `skill _unit` at 5 s, 10 repeats.

## Implications

- Items 1 and 3 are settled in VR, and the general limit of save and restore that remains is in [command ownership](../command_ownership.md).
- Item 2 is a small guard in the adoption of a changed skill. It matters only where ACE flashbangs are used, and belongs with the skill work on `claude/skill_baseline_fix`.
- Items 4, 5 and 7 are small, self-contained guards to plan after their runs. Item 7 would also give other frameworks a supported way to opt units out.
- The planning helper should be decided on what enemy AI on other machines learn from it, not on Zeus or ACE.
- Not established: whether `scopeCurator` 0 stops `addCuratorEditableObjects`; whether `fleeing` survives a change of group; whether a strong `setUnitPos` overrides a forced prone at once.

## Resume

Start with the checklist on a server that runs the frameworks, then run 1 above. The fixes and their open points are in [the record](../plans/framework_guards.md#results-and-handoff).
