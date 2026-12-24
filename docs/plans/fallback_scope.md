# Switched off means Arma alone

[Roadmap](../decision_roadmap.md) · 24 December 2026 · Base `67a037c` (v1.29) · Work `claude/fallback_scope`, then `claude/fallback_removal`

## Decision and scope

**Now: nobody gets the stop or the signal.** The sections below follow the three steps in order: soldiers outside bCombat's scope, soldiers beyond the detail distance, and [everyone else](#who-is-left).

bCombat replaces Arma's danger script for every soldier. For soldiers it does not run, the replacement keeps two behaviours of its own, which Arma's infantry does not have: a stop of 4 to 8 s when the soldier can fire, and a freeze signal. So **switching bCombat off, or leaving a soldier out by side, group or unit, never gave Arma's own soldier.** A squad walking into an ambush with bCombat off fired a fifth more than the same squad without the mod.

The fix: **a soldier outside bCombat's scope gets neither.** The scope is the existing test `bcombat_fnc_in_scope`: the setting **Enable bCombat**, and the three allowed lists.

What stayed as it was at first: a soldier in scope whom bCombat is not running at the moment. In practice that is mostly **the soldier beyond the detail distance**, and also one who is a captive, fleeing, or taken over by Zeus. They kept the stop and the signal.

### The maintainer's question: should the soldier beyond the detail distance also be Arma's?

**Decided on 24 December 2026: yes.** Both functions then also asked `bcombat_fnc_is_in_detail_range`. What follows is the case as it was put to the maintainer. Left with the stop and the signal were soldiers in scope and near a player whom bCombat is not running. [Who they are](#who-is-left) was measured afterwards.

With the default setting, everyone more than 1,250 m from the nearest player is such a soldier, and so is everyone on a server without players. Taking the fallback away from them as well would change this:

- **They stop less and fire less in the first seconds of a fight.** Measured on v1.29 at the ambush at 200 m: 5.4 rounds a soldier in the first ten seconds beyond the detail distance, 4.6 to 4.8 for Arma's own soldier. They stand still for about 4 s of those ten because of the stop.
- **They keep moving when they meet the enemy**, as Arma's soldiers do. Fights far from players would play like the unmodded game.
- **Crossing the detail distance would become a bigger step.** Today a soldier who stops to fire is on both sides of the line.
- Nothing else depends on the fallback. The release of a cover hold beyond the detail distance would no longer have to wait out a stop ([command ownership](../command_ownership.md#45-danger-fsm-fallback-speed--confirmed-probe-unconscious-case-fixed), 4.5).

It is one more condition in the same two functions. Nothing measured says that players would see the difference at 1,250 m.

## Who is left

**Removed for all of them** on `claude/fallback_removal`. The maintainer decided on 24 December 2026 that the remnant goes, and was told it concerned a captive, a fleeing soldier or one a Zeus controls. The measurements below found two more kinds of soldier who reach it: **a hostile soldier of the civilian side, and a soldier riding in a vehicle.** Including them is the coordinator's reading of the maintainer's rule, "whoever bCombat is not running gets Arma's own danger handling". **It awaits the maintainer's confirmation at the merge.**

The measurements are from 24 December 2026 at `ea2cb9d`, before the removal.

**Read in code.** `danger.fsm` takes the fallback branch when `is_ai_unit` or `is_in_detail_range` is false. Both fallback functions then ask `in_scope` and `is_in_detail_range` again. What is left is whatever else makes `is_ai_unit` false: captive, fleeing, unconscious, remote controlled or marked by the Zeus module, `bcombat_init_done` missing, **on the civilian side**, **in a vehicle**, simulation off, or a player. The stop also needs a conscious soldier on foot, free to fire, with no forced speed and no bCombat task.

**Measured.** Squads of four with a visible enemy for 35 s, with the real FSM, everyone in scope and within the detail distance. 24 men of each kind, in six passes over two servers without a script error. The men on foot walk towards the enemy.

| Soldier | Listed | Held by the stop | Ran the signal | Freeze gestures begun |
| --- | --- | --- | --- | --- |
| Captive | yes | 22 of 24, for 6 s each | 24 of 24 | 21 |
| Fleeing, from a tank | yes | 0 of 24 | 24 of 24 | 8 |
| Not initialised, kept so by the probe | yes | 19 of 24 | 24 of 24 | 13 |
| Under Zeus control | yes | **never reaches it** (below) | never | none |
| **An infantryman in a group of the civilian side, which the mission has made hostile to the enemy** | **no** | **24 of 24, for 6 s each** | 24 of 24 | 10 |
| **Riding in a truck or in a car with seats to fire from** | **no** | 0 of 48, the stop asks for a man on foot | 48 of 48 | **21** |
| In an MRAP | no | 0 of 24 | 24 of 24 | 0 |
| Unconscious before the contact | no | 0 of 24. No danger event reached the FSM | 0 of 24 | 0 |
| Run by bCombat, for comparison | | 0 of 24 by the FSM. Four paused on bCombat's own account | 0 of 24 | 0 |

- Asked of the engine directly, the gesture shows on a standing man and in a seat he can fire from, and not on a driver or an ordinary passenger of a truck.
- `Civilian_F` has a danger FSM of its own in Arma's config, so ordinary civilians are not concerned. The civilian row is a soldier class in a civilian group, as a mission may use for armed civilians or plain-clothes fighters.
- A soldier who is put out while a "can fire" event waits can still reach the fallback's state ([command ownership](../command_ownership.md#45-danger-fsm-fallback-speed--confirmed-probe-unconscious-case-fixed), 4.5). The stop refuses him.
- *Read, not run*: a soldier whose simulation is off, and an agent, whose empty group fails the checks for the stop and for the gesture.
- Arma's own infantry has no danger FSM: `CAManBase` has `fsmDanger = "-"` in the 2.22 config of `characters_f`. The stop and the signal come from Arma's `danger.fsm`, which that config does not name for infantry.

**Does the engine run the danger FSM for a soldier under Zeus control? No.** A Headless Client gave the Zeus module's own two commands, `player remoteControl unit` and `switchCamera`, to a soldier it owned. An enemy stood 60 m in front of him and a grenade went off 25 m away.

| 15 s each | Turns | Calls from the danger FSM in a turn | Rounds |
| --- | --- | --- | --- |
| Left alone | 2 | 23 and 30 | 27 and 28 |
| `remoteControl`, with and without the camera | 4 | **0 in each** | 0 |
| The same soldiers 1 s after release | 4 | 28 to 30 | 29 and 30 |
| HC1's player moved into him with `selectPlayer` | 1 | 0 | 0 |

He knew of the enemy in every turn. **The limit: no human Zeus took part.** A Headless Client has no screen, and no curator was involved, so this shows what the two commands do and not a session with a curator. The module sets its mark about a second before it takes control and clears it just after release. Only in those moments could such a soldier have reached the fallback (*read* in the module's script). A soldier who carries the mark without being controlled does: 20 of 24 held.

Probes and how to run them: [danger_fallback](../research/probes/danger_fallback/README.md).

**What changes for the two.** The hostile civilian-side soldier keeps walking when he meets the enemy instead of standing for 4 to 8 s, as a captive does. The passenger only loses the hand signal, which he gave at most once in 25 s.

**The removal**

| Part | What became of it |
| --- | --- |
| `bcombat_fnc_danger_fallback_may_stop`, `bcombat_fnc_danger_signal_enemy` | Gone |
| `danger.fsm`: `Signal_enemy`, `Stop_to_fire`, `Continue_after_stop`, their two links, and the choice of the strongest cause for them | Gone. The guards against death, a change of machine and mounting in `Stop_to_fire` protected only its own pause and went with it |
| `_queue = []` for a soldier bCombat does not run | Stays, or `Check_queue` would send him round again |
| The guards against death and a change of machine in `Check_queue` | Stay |
| `forceSpeed 20` during a direct hop (`lib/hop.sqf`) | Stays, with a corrected comment. The stop was its recorded reason, but other code reads it: contact cover accepts a forced speed of 20 during a hop as bCombat's own, and the restore uses it to see whether a mission has set another speed meanwhile (*read*). Whether a hop would run the same without it was not tested |

**Results of the removal**, run at `996ca58`

- **The probe again**, one server, 12 men of each kind: nobody ran the signal and no freeze gesture began, in any row. Captives, fleeing soldiers, those not initialised, the civilian side and the soldiers with the Zeus module's mark were never held. Danger events still reached the FSM, 24 to 29 calls a squad where bCombat runs nobody, so it starts and ends as before. Two men of the car lane were held after they had got out. By inference that is a pause of bCombat's own, which runs them on foot.
- **The test** `test_fallback_scope`, with the real FSM: captives, the hostile civilian side and seated soldiers, all in scope and within the detail distance, beside the three earlier cases. On `ea2cb9d` it failed 2 of 2, with all four captives and all four of the civilian side held and all twelve men signalling. With the removal it passed 10 of 10. The fleeing squad is in the probe only, because it takes a tank and up to 12 s.
- **The three tiers:** `hemtt check` and `hemtt build --no-bin` clean, self-test passed, full suite with Headless Clients 99 of 99, no script error, `test_hc_locality` passed.
- **No benchmark.** Every benchmark runs soldiers bCombat does run, or has it switched off, and neither reached what was removed here.

## Evidence before implementation

- **Measured on v1.29** by the first-contact review, `docs/research/first_contact.md` on branch `claude/first_contact_review` at `fe3461f`: 288 squads of six in each state at each frame rate, ambushed at 200 m. Rounds a soldier in the first ten seconds, ± one standard error over missions:

| State | 30 fps | 60 fps | Held still by the stop |
| --- | --- | --- | --- |
| Arma without mods | 4.84 ± 0.13 | 4.60 ± 0.13 | none |
| bCombat installed, setting off | 5.76 ± 0.09 | 5.47 ± 0.10 | 3.9 and 4.0 s |
| Left out, the stop removed by the probe | about Arma's | about Arma's | none |

- **Read in code.** `addons/main/config.cpp` sets `fsmDanger` for `CAManBase`. `danger.fsm` runs its own branch only when `is_ai_unit` and `is_in_detail_range` hold, and `is_ai_unit` is false when the setting is off or the lists leave the soldier out. Everyone else reaches `Signal_enemy` and `Stop_to_fire`.
- The old readme says that switching bCombat off "leaves that replacement loaded" and advises a restart for a comparison with vanilla. The advice was right, the reason was not stated.

## Proposed change

`bcombat_fnc_danger_fallback_may_stop` and `bcombat_fnc_danger_signal_enemy` in `lib/fsm.sqf` also ask `bcombat_fnc_in_scope`. `danger.fsm` changes in a comment only.

| Situation | Stop | Signal |
| --- | --- | --- |
| Setting off | no | no |
| Lists filled and he is in none of them | no | no |
| In scope, beyond the detail distance | as before, and **no** since the decision of 24 December 2026 | the same |
| In scope and run by bCombat | never reaches the fallback | the same |

- **Ownership.** `forceSpeed 0` and its release stay with the FSM. If the setting is switched off during a stop, that stop still ends by itself within 8 s, as before.
- **Rejected:** `fsmDanger = "-"` for the whole class with bCombat's reactions started from event handlers. It would be Arma's soldier exactly, but it replaces the path by which every danger event reaches bCombat.
- **Not covered:** the replacement script itself stays loaded. It then reads the danger events and does nothing. A player's comparison with vanilla is still cleanest without the mod, because other parts of an installation can differ.

## Implementation and verification

| Step | Files | Check |
| --- | --- | --- |
| The test | `test_fallback_scope` | Fails on `67a037c` every time and passes with the fix. Handlers asked directly for the setting, each list and the detail distance (F1 to F5), then squads that walk up to an enemy with the real FSM (F6, F7) |
| The fix | `lib/fsm.sqf` | The three tiers |
| The effect in a fight | The review's arms probe, `docs/research/probes/first_contact/arms` at `fe3461f`, launches `native` and `off` | The criterion below |

### Criterion, written before the run

12 missions of each launch at 30 fps and 12 of each at 60 fps, four waves of nine squads each: 432 squads in each cell. The scene is `cover_200`, ambushers who cannot be killed, as in the table above. The measure is rounds a soldier in the first ten seconds after the ambushers' first round, off minus no mod, with the standard error over missions, and the two frame rates pooled.

- **Success:** no soldier in an `off` mission is ever held at forced speed 0, and the pooled difference lies within 0.30 rounds of zero. On v1.29 it was +0.9 at both rates.
- **Failure:** a soldier is held, or the pooled difference is more than 0.45, half of what v1.29 showed. Then something else in a switched-off bCombat acts, and it has to be found before the fix is called done.
- **In between:** the stop is gone, and a smaller difference remains unexplained. Say so, and say how large.
- Missions below 55 fps (60 fps runs) or 27 fps (30 fps runs) are run again before anything is read.

## Benchmarks whose "plain Arma" arm ran the fallback

These switched bCombat off by the setting or by a list and called the result plain, vanilla or native Arma. Up to v1.29 their soldiers had the stop and the signal, so the arm **fires more early and moves less than Arma does.** Their conclusions about bCombat against another bCombat build do not depend on it.

| Record | Arm |
| --- | --- |
| `bench_combat_order` (branch `claude/combat_handback`) | the `_vanilla` scenarios: 63 rounds against 127, 474 m against 505 m |
| `bench_contact` | `vanilla_200m` |
| `bench_lull` | `vanilla_180m_damage` |
| `bench_fighting_from_cover` | the plain opponents |
| `bench_first_contact` (branch `claude/first_contact_review`) | `_plain`. `_bare` is without the stop |
| `docs/research/probes/run.py` and `server.sqf` | the *excluded* mode, used by the native formation and formation audits |
| `docs/research/probes/events/node.sqf`, `movement_execution`, `cover_freeze/probe.sqf` | the arms outside the allowed groups |
| `docs/research/probes/contact_opportunities/natural.sqf` | the west side |
| `docs/research/suite_reliability.md` | the lanes "with bCombat switched off" |

**Truly Arma's**, and so not affected: the teamfight panels at `2e7063c` (`ab1-1124d144f0c0`, `ab1-e10d20edb2b3`), the plain arm of the fire-effect probe, the *native* mode of `docs/research/probes/run.py`, the movement-authority and town-fluidity probes, and the launches without mods in the cover-freeze and perceived-evidence studies.

## Results and handoff

**Success by the criterion: a switched-off bCombat now fights like Arma without mods.** Nobody was held in either `off` cell, 5,184 soldiers in all.

| Rounds a soldier in the first ten seconds, ± one standard error, 432 squads a cell | 30 fps | 60 fps | Pooled |
| --- | --- | --- | --- |
| Arma without mods | 4.89 ± 0.22 | 4.76 ± 0.06 | |
| bCombat installed, setting off | 4.58 ± 0.06 | 4.67 ± 0.07 | |
| Off minus no mod | −0.30 ± 0.23 | −0.09 ± 0.10 | **−0.20 ± 0.12** |
| The same on v1.29 | +0.92 ± 0.16 | +0.87 ± 0.16 | |

- **One server without mods was faulty, and the table keeps it.** In mission 8 at 30 fps no squad ever took a step in four waves, with a move order in force. Its soldiers fired 7.0 rounds, those of the other eleven missions 4.2 to 5.5. The criterion had no rule for that. Without this mission the difference is −0.11 ± 0.13 at 30 fps and −0.10 ± 0.08 pooled.
- **Frame rates** were 29.8 to 30.2 and 59 to 62. No mission had to be run again.
- **The test** `test_fallback_scope`: 0 of 8 runs passed on v1.29, 8 of 8 with the fix. On v1.29 it fails on six assertions, F1 to F4, F6 and F7. The soldier beyond the detail distance (F5) stops and signals in both.
- **The three tiers** at `796a3a0`: `hemtt check` and `hemtt build --no-bin` clean, self-test passed, full suite with a Headless Client 91 of 92 with no script error and `test_hc_locality` passed. The one failure, `test_cover_launch_waypoints`, is on the list of tests that fail by turns on master. Repeated alone it passed 3 of 8 with the fix and 5 of 8 on v1.29, and it failed on the same assertions in both. Its soldiers are run by bCombat, so they never ask the two changed functions.

Evidence: `.claude/worktrees/agent-aa9a55ef847646ee3/.hemttout/test/first_contact_arms/S30` and `S60`, suite log `tmp/logs/a_full_*.rpt` and repeats `tmp/logs/scope_fix8.rpt`, `scope_base8.rpt`, `launch_fix.rpt` and `launch_base.rpt` in the same worktree. Read with `read_arms.py S30 S60 --window 10`.

**Open.** The maintainer's confirmation of the [two kinds of soldier](#who-is-left) at the merge. A check with a human Zeus. No human has played any of it: the effect to look for is a squad with bCombat off, or an armed captive, that keeps walking when it meets the enemy.
