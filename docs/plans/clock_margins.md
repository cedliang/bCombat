# Two cover decisions that a long frame can lose

No roadmap item. It comes from the [frame-rate audit](../research/frame_rate_audit.md) · Built and tested, waiting for review, 24 December 2026 · Base `67a037c` · Work `claude/clock_margins`

## Decision and scope

Two cover decisions are timed with `CBA_fnc_waitAndExecute`, which runs on real time, and then judged on mission time (`time`). One frame of more than 0.1 s puts mission time behind for good, so the callback arrives too early by its own clock and the decision is lost or put off:

- **The cover retry.** A soldier whose reactive move to cover was dragged away by an engine `ATTACK` gets one more look for cover about 2.1 s later. After a long frame he never gets it and stays where the attack left him.
- **The landing review.** A soldier who has just moved to a second position, or walked to one on his own initiative, compares his new position with others after 0.48 to 0.88 s. After a long frame he waits for the next maintenance sweep, up to 3 s and the length of the sweep.

**Outcome that justifies the change:** both decisions come at their time in mission time whatever the frames before them, and neither changes on a server without long frames.

**The rule.** A decision judged on mission time may be woken by any clock, but waking early or late must never lose it. Early: wait on. Late: act if the reason still holds.

**Unchanged:** who may retry or review, the conditions, the delays, the priorities and the settings. No new setting. The maintenance sweep's pace is not a fault. The route planner is measured here and not changed, because `claude/route_planner_agent` changes the same lines and waits for a playtest.

## Evidence before implementation

- **Measured: a frame adds at most 100 ms to `time`.** Server without a client, 62 fps, six long frames of each length. In 36 of 36 frames of 0.12, 0.15, 0.2, 0.3, 0.5 and 1 s mission time gained exactly 100 ms. `CBA_missionTime`, `serverTime` and `diag_tickTime` gained the whole length. Up to 0.1 s all four agree. Nothing is caught up in the following 0.5 s. [Probe](../research/probes/clock_margins/clock.sqf).
- **Measured: one long frame loses every retry waiting at that moment.** [Counts](#results-and-handoff).
- **Read in code: how.** `cover_retry_schedule` allows the retry from 2.05 s and asks CBA for a callback after 2.1 s. `cover_retry_check` clears the request first and then returns without a word when it is early. `cover_hold_begin` gives the callback and the review's `next` the same delay, so the review has no margin at all.
- **Read in code: whom the landing callback concerns.** Only a hold after a second position (`legs` above 0) or after a walk to a position of his own choice (`position_check`). Every other landing waits for the sweep by design.
- **Open: how often a live server has such a frame.** See [what a server owner could log](../research/frame_rate_audit.md#how-often-it-happens-in-play).

## Proposed change

Both callbacks wait on `time` itself, with `CBA_fnc_waitUntilAndExecute` and the condition `time >= due`. The function that decides does not change its other checks.

| Situation | Expected result | Reason |
| --- | --- | --- |
| No long frame | The retry after 2.1 s and the review after 0.48 to 0.88 s, as before, to within a frame | Same delays |
| One frame of 0.2 or 0.5 s during the wait | The same delays in mission time | The condition reads the clock that judges |
| The attack ends, a new order comes or he gets a task during the wait | No retry | The check at the end keeps its conditions |
| The hold ends or another begins during the wait | No review for the old hold | The callback still compares the hold it was made for |
| `time` runs faster than real time (multiplayer `setAccTime`) | The retry comes at 2.1 s of mission time. Before, it came after its 4 s window and was dropped | The condition reads mission time |

- **The 4 s window goes.** It dropped a retry that came late. Waiting on mission time it cannot come late, and an old reason is already refused: the contact must be fresh, the attack must still run, the squad must be the same and the soldier free.
- **Cost.** One comparison a frame for each soldier waiting: at most 2.1 s for a retry, 0.9 s for a review.
- **Ownership.** No new command, claim or issuer. `bcombat_cover_retry` keeps its meaning (a request is pending) and is cleared in the same places. Locality loss clears it as before, and the callback stops on its own check.

**Alternatives.**

- *Schedule again for the time still missing when the callback is early.* It costs nothing per frame. It handles an early callback, not a late one, and needs the same branch in both functions.
- *A wider margin.* 0.05 s to 0.45 s would cover one frame of 0.5 s and no longer one. The review would move for everybody.
- *Let the landing callback count as permission without looking at the clock.* The review would come up to 0.4 s early after a long frame. That is harmless, but the clock test also guards the sweep's path, so two rules would stand where one does.

## Implementation and verification

| Step | Functions or files | Check and expected outcome |
| --- | --- | --- |
| Measure | [probes](../research/probes/clock_margins/) at 30, 60 and with a Headless Client | Counts of early callbacks without a long frame, and with one of 0.2 and 0.5 s |
| Retry | `cover_retry_schedule`, `cover_retry_check` in `task.sqf` | `test_long_frame_retry` fails on master every time, passes here |
| Review | `cover_hold_begin` in `owner.sqf` | `test_long_frame_landing` fails on master every time, passes here |
| Same probes on the branch | | No callback early in any arm, every retry acted on |
| All three tiers | | Clean, or only the failures known on master |

**Fights.** What counts, written before the runs:

1. **`bench_steady_travel` `travel_ambush`, six pairs per cap at 30 and 60, `67a037c` against the branch, after a same-build control of the same size.** The hosts have no long frames, and few or no retries happen in that scene, so **the expected result is no change**. *No change:* `made`, `slow` and `timedOut` differ by less than the control's own largest difference or by less than two standard errors. *Worse:* `made` falls, or `slow` or `timedOut` rises, by more than 5 points with at least five pairs of six on that side at either cap. *Better* in the same way would be a surprise and needs an explanation before it is believed.
   *Amended after the same-build control and before the comparison was run.* The control moved `slow` by 7 points with six pairs of six on one side at both caps, down at 30 (`ab1-3ae2e4242e1c`) and up at 60 (`ab1-552f5f373ddf`). Two copies of one build would have met the rule above, so six pairs cannot judge `slow` by it. `slow` counts as worse or better only if it moves the same way at both caps by more than the control's 7.4 points at each. The rule for `made` and `timedOut` stands: the control's largest differences were 4.8 and 0.7 points, with at most three pairs of six on one side.
2. **One standard 24 against 24 batch, ten pairs per cap, read against the control `ab1-c8d34a056de8` and `ab1-c0f857f2c312`.** *No change:* the share standing after 20 s and the share of sustained stops differ by less than 0.05. *Worse:* either rises by 0.05 or more at three standard errors with nine pairs of ten on that side. *Better:* the same the other way. Losses and ground gained are reported and not judged, because ten pairs do not resolve them.

**What would lead to revising it:** a retry or review that comes where the reason has gone, a changed delay without a long frame, or a worse result in a fight.

## Results and handoff

**Both faults are real and both are fixed.** A long frame loses neither decision on the branch, on a server and on a Headless Client. Fix commits `e25129b` (retry) and `068827d` (review).

### The two timers

[callbacks.sqf](../research/probes/clock_margins/callbacks.sqf), one mission a row. Eight soldiers share one long frame, so the independent trials are the long frames: 15 an arm for the retry, 30 for the review.

| Machine | Long frame | Retries acted on, `67a037c` | Branch | Reviews too early, `67a037c` | Branch |
| --- | --- | ---: | ---: | ---: | ---: |
| Server, 30 fps | None | 120 of 120 | 120 of 120 | 2 of 240 | 0 of 240 |
| | 0.2 s | **0 of 120** (15 long frames) | **120 of 120** | **240 of 240** (30 long frames) | **0 of 240** |
| | 0.5 s | **0 of 120** (15) | **120 of 120** | **240 of 240** (30) | **0 of 240** |
| Server, 60 fps | None | 120 of 120 | 120 of 120 | 5 of 240 | 0 of 240 |
| | 0.2 s | **0 of 120** (15) | **120 of 120** | **240 of 240** (30) | **0 of 240** |
| | 0.5 s | **0 of 120** (15) | **120 of 120** | **240 of 240** (30) | **0 of 240** |
| Server with a client, 820 to 840 fps | None | 120 of 120 | 120 of 120 | **36 of 240** | 0 of 240 |
| | 0.2 s | **0 of 120** (15) | **120 of 120** | **240 of 240** (30) | **0 of 240** |
| | 0.5 s | **0 of 120** (15) | **120 of 120** | **240 of 240** (30) | **0 of 240** |
| Headless Client, 45 fps | None | 120 of 120 | 120 of 120 | 2 of 240 | 0 of 240 |
| | 0.2 s | **0 of 120** (15) | **120 of 120** | **240 of 240** (30) | **0 of 240** |
| | 0.5 s | **0 of 120** (15) | **120 of 120** | **240 of 240** (30) | **0 of 240** |

- On the branch a retry comes 2.10 to 2.13 s after the failed move at 30 fps, in every arm. On `67a037c` without a long frame it was the same.
- **A review was also lost without a long frame**, because its margin was zero: 1 to 2 in a hundred at 28 to 57 fps and 15 in a hundred at 837. That goes too.

### The tests

One long frame of 0.5 s is injected in each. Every row is one mission a run.

| Test | Machine | `67a037c` | Branch |
| --- | --- | --- | --- |
| `test_long_frame_retry` | Server, 30 fps | Fails 26 of 26 | Passes 26 of 26 |
| | Server with a client, up to 200 fps | Fails 10 of 10 | Passes 10 of 10 |
| `test_long_frame_landing` | Server, 30 fps | Fails 12 of 12 | Passes 12 of 12 |
| | Server with a client, 550 to 840 fps | Fails 6 of 6 | Passes 6 of 6 |

The landing test was wrong at first and failed on the branch too, in 5 of 14 runs at 30 fps. First the soldier had no sighting of his own to act on. Then he could fire during the wait, which puts the look off by design. He now has one and holds his fire. The counts are those of the final version.

### Tiers

- **Tier 1 and 2.** `hemtt check`, `hemtt build --no-bin` and the runner's self-test are clean.
- **Tier 3, full suite `--hc -j 4`, code and tests of `51ce3d7`, twice.** 89 of 93 passed and then 91 of 93. No script error, and `test_hc_locality` and both new tests passed in both. **Neither run is clean.** `test_hc_cover_launch` failed in both, `test_cover_launch_waypoints` only in the second, the other three only in the first. Each repeated alone eight times on each side, `test_cover_launch_waypoints` 24 times because its first eight said 4 against 2:

  | Test | In the suite | Alone, branch | Alone, `67a037c` | Reading |
  | --- | --- | --- | --- | --- |
  | `test_hc_cover_launch` | "pending plan at actual first issue" | 0 of 8 failed | 1 of 8, the same message | Known on master |
  | `test_initiative` | "attack-fire: got suppress" | 0 of 8 | 0 of 8 | Known on master, the same message |
  | `test_halt_position` | "the wall should screen the actual torso" | 0 of 8 | **2 of 8, the same message** | On master too, not listed before |
  | `test_cover_launch_waypoints` | "hopClear uninterrupted launch", walked instead of hopping | 5 of 24 | 8 of 24, the same message | Known on master |
  | `test_peek_arrival` | "sibling fire handoff" | 0 of 8 | 0 of 8 | On master too, not listed before: two of another contributor's runs of `67a037c` failed it, one with the same message. The test has no cover hold and no retry, so neither changed function runs in it |

### Fights

Runner `7f4778e`, base `67a037c`, head `068827d`. Every mission passed without a script error, at 30.0 to 30.1 fps and at 60.1 to 61.9.

**`travel_ambush`**, twelve squads a side and cap, head minus base, mean of six pairs ± standard error, and pairs up / down:

| Cap | Run | `made` | `slow` | `timedOut` |
| ---: | --- | --- | --- | --- |
| 30 | Same build, `ab1-3ae2e4242e1c` | +2.0 ± 1.9 (3/2) | −7.4 ± 2.9 (0/6) | −0.4 ± 1.4 (1/2) |
| 30 | Branch, `ab1-5771e1e4273d` | +0.1 ± 1.5 (3/2) | +0.5 ± 1.2 (3/2) | +1.3 ± 0.8 (2/0) |
| 60 | Same build, `ab1-552f5f373ddf` | −4.8 ± 5.0 (1/3) | +7.3 ± 2.0 (6/0) | +0.7 ± 0.8 (1/0) |
| 60 | Branch, `ab1-27f468aeb209` | +7.2 ± 2.5 (5/1) | −2.1 ± 4.4 (3/3) | 0.0 (0/0) |
| 60 | Branch again, `ab1-d6b67a05c5e2` | +5.2 ± 1.9 (4/1) | 0.0 ± 1.9 (4/2) | −2.4 ± 1.6 (0/2) |
| 60 | Branch with a [counter](../research/probes/clock_margins/counter.sqf), six runs of one pair, `ab1-af137051b850`, `eed1be1e96ac`, `90133762921e`, `f5e94b5f5a2e`, `0a8b826a9f0e`, `ad206a0acda3` | +2.9 ± 1.5 (4/1) | +0.4 ± 2.8 (3/3) | −0.7 ± 0.8 (0/1) |

In percentage points. At 30 there is no change. At 60 the first run met the rule for better, which was to be explained before it is believed. **The fix is not the explanation: the changed code does not run in this scene.** In the twelve counted missions no soldier asked for a retry and no landing review came due, on either build. The two repeats do not meet the rule, but they lean the same way: +5.1 ± 1.2 over all 18 pairs, 13 up and 3 down. **That lean is unexplained.** It does not follow which build started first. The same-build control at 60 has only six pairs and went the other way. Until a larger control exists, a difference of 5 points in `made` at 60 is not evidence for any branch.

**24 against 24**, ten pairs a cap, share of soldiers in a sustained stop after 20 s:

| Cap | Run | Base | Head | Difference |
| ---: | --- | ---: | ---: | --- |
| 30 | Same build (v1.28), `ab1-c8d34a056de8` | 0.463 | 0.465 | +0.002 ± 0.023 |
| 30 | Branch, `ab1-46a16dbfdbff` | 0.486 | 0.510 | +0.024 ± 0.024 (6 of 10 pairs up) |
| 60 | Same build (v1.28), `ab1-c0f857f2c312` | 0.463 | 0.511 | +0.047 ± 0.026 |
| 60 | Branch, `ab1-73ebf35c8f61` | 0.466 | 0.468 | +0.002 ± 0.024 (4 of 10 pairs up) |

**No change**, as expected and by the rule above: both differences are under 0.05. **This says little about the fix, because the scene hardly reaches it.** Four more missions at 30 with the counter (`ab1-fd24fd8a4af8`, 48 soldiers and 150 s each) had one retry asked for, which did not come due while still wanted, and two landing reviews, none of them early. The fights show no sign that anything else changed. That the decisions are kept rests on the probes and the two tests. Of the 21 other measures none is starred at either cap. Two reach 2.5 standard errors at 30 and not at 60: followers' mean hold (+2.9 s, 8 of 10 pairs) and returns to cover within 10 s of a hold (+0.18, 7 of 10 pairs, −0.06 at 60). Reported and not judged: ground gained −5.9 ± 8.4 m at 30 and −2.5 ± 7.5 m at 60, attackers alive −0.10 ± 0.09 and 0.00 ± 0.08. Twelve of the twenty missions at 30 had one frame of 0.30 to 0.43 s, six on each side, and none at 60 had one over 0.1 s. The logs do not say when it fell; on this host it is usually the loading of the mission.

### The route planner

Measured and not changed. [Counts and the candidate](../research/frame_rate_audit.md#route-answers).

### Remaining

- **How much this matters in play is open, and the counts point to little in an ordinary assault.** The two decisions came up three times in four 24 against 24 missions, and a long frame has to fall in the wait as well. They need an engine attack order during a run to cover, or a second position. Nobody has counted long frames on a live server. [What a server owner could log](../research/frame_rate_audit.md#how-often-it-happens-in-play).
- **Playtest.** On a loaded server, watch soldiers whom an attack order pulls out of a run to cover. Some should now break off after about two seconds and take cover where before they stood. *It has gone wrong if* soldiers turn away from an attack late, for a danger that is over, or more often than one time each.
- `claude/route_planner_agent` changes `route.sqf` only, not these functions. Another branch that changes `cover_retry_schedule`, `cover_retry_check` or `cover_hold_begin` must keep the wait on `time`.
