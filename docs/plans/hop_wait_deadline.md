# A direct run whose frame handler is lost

[Adoption of the body line, open points](body_adoption.md#tests) · Built, reviewed once and repaired · 26 December 2026 · Base `0d83787d` · Work `claude/hop_wait_deadline`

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

**The second is when he is found out, not a promise that he is free by then.** It is a second of mission time without a stamp. The task has to get its turn to ask, so a script scheduler that is behind adds its delay. A handler that stamps and gets nowhere falls under the deadline rule, 9 to 10 s after the start for a run of 8 m. And he goes on to his cover only if he still may: the usual conditions for a cover move apply.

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

- **Asked and ended in one step.** No frame runs between the question and the end. Before the review there were two steps, and a handler that came back between them had its good run ended as *cannot reposition*. Such a return has never been seen, and no test makes one at that moment.
- **The way out** is `bcombat_fnc_hop_stop`, as before when the task loses its permission. The animation handler goes, the stop is played if he has not braked yet, the task's own handoff runs, then `MOVE`, `TARGET`, `AUTOTARGET` and the speed come back.
- **The handle may be stale.** CBA looks it up and does nothing if it has gone (read in CBA's source). The test removes it twice.
- **The result is `fell silent`.** The handoff treats it like a run out of time: at the cover he stops and holds it, short of it he walks on by `doMove`.
- **An order given meanwhile goes first.** The handler checks for one at every end of a run, so the task does too. If the handler had already seen one and was braking for it, that counts. A `doFollow` during the last metres of a walk shows only more than 3 m from the spot, and he may slide nearer than that before the task asks. The first build then took the run for an ordinary one and sent him to the cover again. The result is then `order`, the cover is given up and he follows the order.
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

**The fault, made by hand.** `test_hop_silent_handler` starts real runs of 8 m through the cover task and takes the handler away. On `master` `MOVE` stays off, speed 20 stays set, the task waits on and a later `doMove` is not carried out. With the change, 20 of 20 copies, 20 soldiers a row. *Goes on* means that he comes to his cover, at most 2.0 m from the spot, and holds it with his claim and his reserved place kept. The test asserts that, and at the end `MOVE`, targeting, speed and stance as they were:

| Handler | Free after the loss | Farthest past the spot | Result | Then |
| --- | --- | --- | --- | --- |
| Lost soon after he began to run | 1.04 to 1.13 s | Not reached | `fell silent` | Goes on to his cover and later obeys a `doMove` |
| Lost just before he would brake, upright | 1.06 to 1.13 s | 2.4 to 3.6 m | `fell silent` | The same |
| The same, crouched | 1.04 to 1.13 s | 1.8 to 2.4 m | `fell silent` | The same |
| Lost while he brakes | 1.03 to 1.13 s | At most 0.9 m | `fell silent` | The same |
| Never runs once | 1.06 to 1.13 s after the start | Not reached | `fell silent` | The same |
| Runs and does nothing | 8.8 to 9.1 s after the start, by the deadline rule | Up to 26 m | `fell silent` | The same |
| Lost, and a `doMove` 0.5 s later | 1.06 to 1.16 s | Not reached | `order` | Follows the order |
| Lost while he brakes for a `doFollow` it has seen, and the order no longer shows | 1.00 to 1.13 s | Not reached | `order` | No further cover command, no claim, back to his leader. On the first build he was sent to the cover again, in 7 of 7 copies |
| Alive | Not cut off | At most 0.2 m | `arrived` | Holds his cover |
| Alive, one frame of 2 s in mid-run | Not cut off | At most 0.4 m | `arrived` | Holds his cover |

**In the runs that were counted neither rule fired:**

| Where | Direct runs, build with the stamp | Ended by the task | Deadline rule alone |
| --- | --- | --- | --- |
| Fights of the panel, head (40 missions) | 2,346 | 0 | 0 of 2,315 |
| Twelve tests of direct runs, ten times each | 1,160, and 1,161 after the repair | 0 | 0 of 1,162 |

The ambush and travel scenes write no action records, so nothing was counted there and nothing is known of them. The fights were played before the review's repair. That repair changes only what happens after a rule has fired, so they were not played again.

**Tests after the repair** (`1c65904b`, with `master` at `f9ae2730`). The new test passed 20 of 20. Eleven of the twelve tests that run directly to cover passed 10 of 10 and `test_moving_start` 9 of 10. The full suite with a Headless Client ran twice: 120 of 121, then 121 of 121, no script errors, `test_hc_locality` passed both times. The self-test and the tools' tests pass. The two failures lie outside this change:

- `test_moving_start` "M3 crouched run": 0.32 m beside the checked ground, where 0.3 m is allowed. His own handler steers him there, and that is unchanged. Alone with the next one it passed 40 of 40 on `master`'s mod code and 40 of 40 here.
- `test_halt_player_squad` "G": the sighting was 31.2 s old and the case needs one under 30 s, as [seen before](release_1_29.md). Repeated, it passed 40 of 40 on `master`'s mod code and 39 of 40 here. That one failed at its first fixture, where Arma had given the soldier an attack order, before any run to cover.

When the new test fails it leaves nothing behind: with `master`'s mod code it failed in 2 of 2 missions, and the test after it passed without a script error.

**The case with the `doFollow` made steady.** In a later suite its fixture failed once: the run arrived in the ordinary way and the handler was never taken away. The order was given 0.3 s after he began to run and only more than 3.8 m from the spot. The run is 7 to 8 m long and its start varies by a third of a second, so a late start could leave no such moment. The log of that mission does not say whether the order was given, and 120 traced copies did not repeat it; the nearest was given 3.9 m out. The other way to fail, an order given and then missed because one step took him inside 3 m, needs a gap of a few centimetres. Now the run begins 11 m from the spot, the order comes as soon as he runs and at least 4.2 m out, and the log says when and where it was given. Given 0 to 0.4 s after the start of the run and 8.2 to 11 m from the spot, it passed 32 of 32 with the tests of its shard at 30 frames a second, 20 of 20 with the same tests and a Headless Client (server at about 920), and the full suite 121 of 121 with no script error and `test_hc_locality` passed (`863ea865`, with `master` at `0d83787d`). In these repeats `test_edge_response` "ordered" failed in 1 of 52 missions. It runs before this test and was not compared with `master`.

**Tests before the repair.** The suite passed twice, 121 of 121, and the twelve tests 10 of 10 each. `test_analyze_benchmarks.py` failed once and passed the next 39 times. Its output was not kept and the cause is not known. This branch does not touch what it tests.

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

- **He still runs up to 3.6 m past his cover** if the handler is lost just before he would brake. A shorter second would shorten that and leave fewer frames as proof.
- **An order given in that second can cost a jump.** The order plans his way from where he then was. When he gets `MOVE` back up to a second later he has run on, and Arma puts him back on that way: steps of 1.4 to 2.1 m in the test, once 2.3 m. In a run that ends normally the handler sees the order within 0.1 s and lets him settle. It takes a lost handler and an order in the same second, so it was left.
- **A `doFollow` in the last 3 m of a run that ends a walk is not seen, also when the handler works.** This is how the mod was before this branch, and the branch does not change it. `bcombat_fnc_hop_order_replaced` counts the missing `MOVE` as an order only more than 3 m from the spot, because a walk's own `MOVE` can be gone near its end. Measured in ordinary runs at 30 frames a second, 12 a distance: given more than 3 m from the spot the order was followed in 59 of 59, given nearer in 0 of 49. Those soldiers took their cover and held it for 5 to 8 s, until bCombat's own release sent them back to the squad. In all 108 the command still read `MOVE` just before the order, as near as 0.9 m, so the 3 m may be wider than they need to be. Whether to narrow them is a question of its own. With a lost handler the same holds for an order it had not yet seen.
- **Whether handlers registered later still run** in the state of the two missions is not certain. If they do not, a second run in the same cover move is ended after a second as well. The number of runs in a move is bounded.
- **The cause** is not known. The harness now has a [watch for silent frame work](../../tools/AGENTS.md#running), which logs CBA's tables when it happens again. `test_hop_silent_handler` does not set it off: the watch looks at runs only where a test lists them (`BCT_frameLanes`), and only `test_leaderless_cover` does.
