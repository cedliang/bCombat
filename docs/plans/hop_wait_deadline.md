# A direct run whose frame handler is lost

[Adoption of the body line, open points](body_adoption.md#tests) · Built, waits for review · 26 December 2026 · Base `75fd4553` · Work `claude/hop_wait_deadline`

## Decision and scope

A direct run to cover is played by a per-frame handler (`bcombat_fnc_hop_tick`). It steers, brakes, gives the soldier `MOVE` and his speed back and sets the result. The time limit of the run is checked in that handler too. The cover task waits for the result and had no limit of its own.

In 2 of about 1,400 test missions the handlers registered at one moment fell silent. Four soldiers stood 1 to 1.6 m short of their cover, with `MOVE` off and speed 20 set, for as long as the task waited. Why the handlers fell silent is unknown and is studied elsewhere.

**Now the task ends such a run itself**, through the clean-up every interrupted run takes. It is a safety net for shipped code, on for everybody, without a switch. It does not look for the cause and registers no handler again.

## The limit

`bcombat_fnc_hop_silent` in [hop.sqf](../../addons/main/lib/hop.sqf) says whether a run is overdue. The task asks it every 0.05 s:

> the run's deadline + the longest settle + 1 s, and no result yet

| Part | Value | Why |
| --- | --- | --- |
| Deadline | Start + 3.5 s + 1.5 × distance ÷ speed + 0.5 s | At the deadline a living handler begins to brake at the latest. It looks every 0.08 s |
| Longest settle | 0.75 s (`bcombat_hop_brake_max`), or 2 s (`bcombat_hop_kneel_max`) once he kneels after an upright run | The handler waits no longer than this for him to stand still. The 2 s apply under an engine `ATTACK` only. The limit allows them to everyone who kneels |
| Margin | 1 s (`bcombat_hop_silent_margin`) | Ten frames at the least, because mission time gains at most 0.1 s in a frame |

A run of 8 m is ended 9.0 to 10.3 s after its start. Left alone it takes about 3 s.

- **Clock.** The deadline is set and compared in mission `time`, and so is the limit. A long frame adds at most 0.1 s to it, and the handler runs in every frame. So a slow machine cannot use up the margin while the handler lives ([clock margins](clock_margins.md)).
- **Read anew each time.** Nothing changes a deadline once it is set, so there is one rule for every kind of run:

| Run | Deadline and record |
| --- | --- |
| Two legs round a corner, a route | One record. The distance is that of all legs together |
| Takeover of a runner | One record. The stop and the turn fall under the 3.5 s for the start |
| One more stride to get behind the cover | Same record and deadline. The handler ends it at the deadline like any other |
| Several runs without a squad leader, or a last run after a walk | A new record each, with a deadline of its own. The task waits for each through the same function |

## How the run ends

- **The way out** is `bcombat_fnc_hop_stop`, as before when the task loses its permission. The animation handler goes, the stop is played if he has not braked yet, the task's own handoff runs, then `MOVE`, `TARGET`, `AUTOTARGET` and the speed come back.
- **The handle may be stale.** CBA looks it up and does nothing if it has gone (read in CBA's source). The test removes it twice.
- **The result is `fell silent`.** The handoff treats it like a run out of time: at the cover he stops and holds it, short of it he walks on by `doMove`.
- **An order given meanwhile goes first.** The handler checks for one at every end of a run, so the task does too. The result is then `order`, the cover is given up and he follows the order.
- **It can be counted.** In both cases the owner log and the action records (`LEG`) say *direct hop fell silent, ended by the task*.

## Which waits are covered

One place waits for a run's result: `_runHop` in `bcombat_fnc_task_move_to_cover`. Every run goes through it: the first, the launch, the route, the last metres of a walk and the runs without a leader. No other code of the mod starts a run. Everything else asks whether a run is active (`bcombat_fnc_hop_active`) and does not wait.

Tests that start a run by hand wait with limits of their own.

## Verification

**Written before the comparison of fights.** Base `master`, head this branch, the standard panel with 5 pairs. The handler ends every run in normal play, so the two builds should play alike.

- **Harm:** a single *fell silent* in any mission of the head, unless its handler can be shown to be lost. That would mean the limit cuts off a run that was ending.
- **Harm:** two measures of one kind that leave out zero on the same bad side (own dead, hits taken, sustained stops, ground gained). About four of 59 intervals leave out zero between two copies of one build, so one alone is only a reason to look.

## Results

**The fault, made by hand.** `test_hop_silent_handler` starts real runs of 8 m through the cover task and takes the handler away. On `master` every case fails: `MOVE` stays off, speed 20 stays set, the task waits on and a later `doMove` is not carried out. With the change, 10 of 10 copies, 10 soldiers a row:

| Handler taken away | Free, after the limit | Result | Then |
| --- | --- | --- | --- |
| While he runs, upright | 0.05 to 0.13 s | `fell silent` | Goes back to his cover and obeys a `doMove` |
| While he runs, crouched | 0.03 to 0.13 s | `fell silent` | The same |
| While he brakes and kneels | 0.04 to 0.12 s | `fell silent` | Holds his cover and obeys a `doMove` |
| While he brakes, crouched | 0.03 to 0.13 s | `fell silent` | The same |
| While he runs, and a `doMove` 1 s later | 0.05 to 0.10 s | `order` | Follows the order |
| Not at all | 6.9 s or more before it | `arrived` | Holds his cover |

**In normal play the limit never fired:**

| Where | Direct runs | Ended by the task |
| --- | --- | --- |
| Fights of the panel, head (40 missions) | 2,315 | 0 |
| The twelve tests of direct runs, ten times each | 1,162 | 0 |
| Full suite, all other tests | about 200 | 0 |

The ambush and travel scenes write no action records, so nothing was counted there.

**Tests.** Full suite with a Headless Client, three times: 120 of 120, 119 and 120, no script errors, `test_hc_locality` passed each time. The one failure was `test_hc_cover_launch` "opening", the rare miss [known from before](body_adoption.md#tests). It fails at the first issue of a cover move, before any run is waited for. Repeated 40 times on each build, it passed 40 of 40 on the base and 39 of 40 here, where one mission got no client. The new test and the twelve others that run directly to cover passed 10 of 10. All `tools/test_*.py` and the self-test pass.

**Fights.** Panel `a59c080d`, 5 pairs (10 mission pairs a scene in the fights), no failed mission. The base was `b0294b8f`, which differs from `75fd4553` in the work plan only. **None of the harm written down above.** Head minus base:

| Scene | Attackers alive | Defenders alive | Ground gained, m |
| --- | --- | --- | --- |
| Broken ground, 60 frames | +0.02 (−0.17 to +0.22) | −0.04 (−0.16 to +0.08) | −5 (−21 to +12) |
| Broken ground, 30 frames | −0.01 (−0.11 to +0.09) | +0.04 (−0.01 to +0.09) | **−14 (−27 to −0.5)** |
| Village, 60 frames | +0.15 (−0.02 to +0.33) | −0.11 (−0.25 to +0.03) | +9 (−4 to +22) |
| Village, 30 frames | +0.07 (−0.03 to +0.16) | −0.03 (−0.12 to +0.06) | +5 (−6 to +17) |

One interval of all the panel's leaves out zero, the ground gained on broken ground at 30 frames. The other three scenes do not repeat it and two point the other way. Since the limit fired nowhere, the builds gave the same orders by the same rules, and it is taken for chance. Five pairs cannot show small differences. Ambush and travel show none.

## Open

- **A soldier whose handler is lost while he runs does not stop at his cover.** The run repeats itself by an animation handler, and only the lost handler would have steered and stopped him. In the test he ran on past the spot until the limit, 16 to 25 m, with nobody watching the way ahead. The soldiers of the two missions had begun to stop and did not. The limit ends this too, but late, because it has to allow for the slowest run. A sharper sign would be the handler's own trace: it runs in every frame, so one that has not run for a second of mission time is lost. That would free him after about 1 s instead of 9. *Not built: it is another rule than the one asked for.*
- **Whether handlers registered later still run** in the state of the two missions is not certain. If they do not, a second run in the same cover move waits for its limit too. The number of runs in a move is bounded.
