# A direct run whose frame handler is lost

[Adoption of the body line, open points](body_adoption.md#tests) · Built, waits for review · 26 December 2026 · Base `1a2429ac` · Work `claude/hop_wait_deadline`

## Decision and scope

A direct run to cover is played by a per-frame handler (`bcombat_fnc_hop_tick`). It steers, brakes, gives the soldier `MOVE` and his speed back and sets the result. The time limit of the run is checked in that handler too. The cover task waits for the result and had no limit of its own.

In 2 of about 1,400 test missions the handlers registered at one moment fell silent. Four soldiers stood 1 to 1.6 m short of their cover, with `MOVE` off and speed 20 set, for as long as the task waited. Why the handlers fell silent is unknown and is studied elsewhere.

**Now the task ends such a run itself**, through the clean-up every interrupted run takes. It is a safety net for shipped code, on for everybody, without a switch. It does not look for the cause and registers no handler again.

## When a run counts as silent

`bcombat_fnc_hop_silent` in [hop.sqf](../../addons/main/lib/hop.sqf) says so. The task asks it every 0.05 s. Either of two signs is enough, as long as the run has no result:

1. **No stamp for a second.** The handler writes the mission time into the run's record each time it is called, before anything else (`tickAt`). The start writes the first one, so a handler that never runs once is caught too.
2. **The deadline has passed.** The run's deadline + the longest settle + 1 s. This is for a handler that runs and gets nowhere, after a script error for instance.

The second sign was built first and stood alone. The first came after the test had shown what the second costs: a soldier whose handler was lost while he ran did not stop at his cover, and ran on 16 to 25 m past it before the limit came.

**Why a live handler cannot be a second late.** Mission `time` gains at most 0.1 s in a frame, however long the frame took. That was [measured](../research/frame_rate_audit.md) on a server, on a server with a client and on a Headless Client, and seen on a server at four times the speed. So a second is ten frames at the least, and CBA calls the handler in each of them. Looked for and not found: a time when it rightly stays away.

| Case | Why it does no harm |
| --- | --- |
| The game is paused | `time` stands still too |
| A long frame, a freeze | 0.1 s of the second. The test holds one frame for 2 s in mid-run |
| The frame of the start | The record is stamped as it is made |
| The handler leaves early (dead, remote, claimed by the mission, braking) | The stamp comes before all of that |
| The soldier's own simulation is switched off, or he is far away | The handler belongs to the mission, not to him |

*Verify:* the 0.1 s has not been measured on a player's own machine or with time sped up in single-player.

**The deadline rule in parts:**

| Part | Value | Why |
| --- | --- | --- |
| Deadline | Start + 3.5 s + 1.5 × distance ÷ speed + 0.5 s | At the deadline a living handler begins to brake at the latest. It looks every 0.08 s |
| Longest settle | 0.75 s (`bcombat_hop_brake_max`), or 2 s (`bcombat_hop_kneel_max`) once he kneels after an upright run | The handler waits no longer than this for him to stand still. The 2 s apply under an engine `ATTACK` only. The limit allows them to everyone who kneels |
| Margin | 1 s (`bcombat_hop_silent_margin`), the same second as above | Ten frames at the least |

A run of 8 m is ended 9.0 to 10.3 s after its start by this rule. Left alone it takes about 3 s. The deadline is read anew each time. Nothing changes it once it is set, so there is one rule for every kind of run:

| Run | Deadline and record |
| --- | --- |
| Two legs round a corner, a route | One record. The distance is that of all legs together |
| Takeover of a runner | One record. The stop and the turn fall under the 3.5 s for the start |
| One more stride to get behind the cover | Same record and deadline. The handler ends it at the deadline like any other |
| Several runs without a squad leader, or a last run after a walk | A new record each, with a deadline and stamps of its own. The task waits for each through the same function |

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

**Written before the comparisons of fights.** Base `master`, head this branch, the standard panel with 5 pairs. The handler lives in normal play, so the two builds should play alike.

- **Harm:** a single *fell silent* in any mission of the head, unless its handler can be shown to be lost. That would mean the task cuts off real runs.
- **Harm:** two measures of one kind that leave out zero on the same bad side (own dead, hits taken, sustained stops, ground gained). About four of 59 intervals leave out zero between two copies of one build, so one alone is only a reason to look.

The panel was run once for the deadline rule alone and once more for the build with the stamp, by the same rule.

## Results

**The fault, made by hand.** `test_hop_silent_handler` starts real runs of 8 m through the cover task and takes the handler away. On `master` `MOVE` stays off, speed 20 stays set, the task waits on and a later `doMove` is not carried out. With the change, 20 of 20 copies, 20 soldiers a row:

| Handler | Free after the loss | Farthest past the spot | Result | Then |
| --- | --- | --- | --- | --- |
| Lost soon after he began to run | 1.06 to 1.13 s | Not reached | `fell silent` | Goes on to his cover, holds it and obeys a `doMove` |
| Lost just before he would brake, upright | 1.03 to 1.13 s | 2.4 to 3.2 m | `fell silent` | The same |
| The same, crouched | 1.03 to 1.13 s | 1.8 to 2.4 m | `fell silent` | The same |
| Lost while he brakes | 1.03 to 1.13 s | At most 0.9 m | `fell silent` | The same |
| Never runs once | 1.04 to 1.13 s after the start | Not reached | `fell silent` | The same |
| Runs and does nothing | 9.0 s after the start, by the deadline rule | Up to 26 m | `fell silent` | The same |
| Lost, and a `doMove` 0.5 s later | 1.03 to 1.14 s | Not reached | `order` | Follows the order |
| Alive | Not cut off | At most 0.2 m | `arrived` | Holds his cover |
| Alive, one frame of 2 s in mid-run | Not cut off | At most 0.4 m | `arrived` | Holds his cover |

**In normal play neither rule ever fired:**

| Where | Direct runs, build with the stamp | Ended by the task | Deadline rule alone |
| --- | --- | --- | --- |
| Fights of the panel, head (40 missions) | 2,346 | 0 | 0 of 2,315 |
| Twelve tests of direct runs, ten times each | 1,160 | 0 | 0 of 1,162 |

The ambush and travel scenes write no action records, so nothing was counted there.

**Tests.** Full suite with a Headless Client on the delivered build, twice: 121 of 121, no script errors, `test_hc_locality` passed. The twelve tests that run directly to cover passed 10 of 10 each, the new one 20 of 20. Two faults of the new test itself came out on the way (8 and 9 of 10): it missed the moment before the brake in a long step, and it silenced a second run of the same soldier too. The self-test and the tools' tests pass. `test_analyze_benchmarks.py` failed once and passed the next 39 times. Its output was not kept and the cause is not known. This branch does not touch what it tests.

On the build with the deadline rule alone the suite ran three times: 120 of 120, 119 and 120. The one failure was `test_hc_cover_launch` "opening", the rare miss [known from before](body_adoption.md#tests). It fails at the first issue of a cover move, before any run is waited for. Repeated 40 times on each build, it passed 40 of 40 on the base and 39 of 40 there, where one mission got no client.

**Fights.** Panel `7985bc27`, `1a2429ac` against the build with the stamp (`0b504e96`), 5 pairs (10 mission pairs a scene in the fights), no failed mission. **None of the harm written down above.** Head minus base, and the first panel (`a59c080d`, deadline rule alone) beside it:

| Scene | Attackers alive | Defenders alive | Ground gained, m | First panel: attackers, defenders, ground |
| --- | --- | --- | --- | --- |
| Broken ground, 60 frames | +0.08 (−0.03 to +0.19) | +0.01 (−0.07 to +0.09) | +4 (−13 to +22) | +0.02, −0.04, −5 |
| Broken ground, 30 frames | −0.04 (−0.16 to +0.07) | 0.00 (−0.12 to +0.12) | −7 (−27 to +13) | −0.01, +0.04, **−14** |
| Village, 60 frames | −0.10 (−0.37 to +0.17) | +0.09 (−0.12 to +0.30) | −4 (−28 to +20) | +0.15, −0.11, +9 |
| Village, 30 frames | −0.15 (−0.40 to +0.10) | +0.15 (−0.04 to +0.34) | −9 (−30 to +13) | +0.07, −0.03, +5 |

Bold leaves out zero. In the second panel one interval of all does, the time exposed on a walk under a known threat (+0.22 s, +0.01 to +0.42). In the first it was the ground gained on broken ground at 30 frames. Neither came again in the other panel. The rules fired nowhere, so the soldiers got the same orders by the same rules, and both are taken for chance. Five pairs cannot show small differences.

## Open

- **He still runs up to 3 m past his cover** if the handler is lost just before he would brake. A shorter second would shorten that and leave fewer frames as proof.
- **An order given in that second can cost a jump.** The order plans his way from where he then was. When he gets `MOVE` back up to a second later he has run on, and Arma puts him back on that way: steps of 1.4 to 2.1 m in the test, once 2.3 m. In a run that ends normally the handler sees the order within 0.1 s and lets him settle. It takes a lost handler and an order in the same second, so it was left.
- **Whether handlers registered later still run** in the state of the two missions is not certain. If they do not, a second run in the same cover move is ended after a second as well. The number of runs in a move is bounded.
- **The cause** is not known. The harness now has a [watch for silent frame work](../../tools/AGENTS.md#running), which logs CBA's tables when it happens again. `test_hop_silent_handler` does not set it off: the watch looks at runs only where a test lists them (`BCT_frameLanes`), and only `test_leaderless_cover` does.
