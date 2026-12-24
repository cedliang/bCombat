# Switched off means Arma alone

[Roadmap](../decision_roadmap.md) · 24 December 2026 · Base `67a037c` (v1.29) · Work `claude/fallback_scope`

## Decision and scope

bCombat replaces Arma's danger script for every soldier. For soldiers it does not run, the replacement keeps two behaviours of its own, which Arma's infantry does not have: a stop of 4 to 8 s when the soldier can fire, and a freeze signal. So **switching bCombat off, or leaving a soldier out by side, group or unit, never gave Arma's own soldier.** A squad walking into an ambush with bCombat off fired a fifth more than the same squad without the mod.

The fix: **a soldier outside bCombat's scope gets neither.** The scope is the existing test `bcombat_fnc_in_scope`: the setting **Enable bCombat**, and the three allowed lists.

What stays as it is: a soldier in scope whom bCombat is not running at the moment. In practice that is mostly **the soldier beyond the detail distance**, and also one who is a captive, fleeing, or taken over by Zeus. They keep the stop and the signal.

### The maintainer's question: should the soldier beyond the detail distance also be Arma's?

**Decided on 24 December 2026: yes.** Both functions now also ask `bcombat_fnc_is_in_detail_range`, and `test_fallback_scope` F5 and F6 say so. What follows is the case as it was put to the maintainer. Left with the stop and the signal are soldiers in scope and near a player whom bCombat is not running: a captive, a fleeing one, or one a Zeus has taken over. Whether those should keep them is open.

With the default setting, everyone more than 1,250 m from the nearest player is such a soldier, and so is everyone on a server without players. Taking the fallback away from them as well would change this:

- **They stop less and fire less in the first seconds of a fight.** Measured on v1.29 at the ambush at 200 m: 5.4 rounds a soldier in the first ten seconds beyond the detail distance, 4.6 to 4.8 for Arma's own soldier. They stand still for about 4 s of those ten because of the stop.
- **They keep moving when they meet the enemy**, as Arma's soldiers do. Fights far from players would play like the unmodded game.
- **Crossing the detail distance would become a bigger step.** Today a soldier who stops to fire is on both sides of the line.
- Nothing else depends on the fallback. The release of a cover hold beyond the detail distance would no longer have to wait out a stop ([command ownership](../command_ownership.md#45-danger-fsm-fallback-speed--confirmed-probe-unconscious-case-fixed), 4.5).

It is one more condition in the same two functions. Nothing measured says that players would see the difference at 1,250 m.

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

**Open.** The maintainer's question above. No human has played it: the effect to look for is a squad with bCombat off that keeps walking when it meets the enemy.
