# Two cover decisions that a long frame can lose

No roadmap item. It comes from the [frame-rate audit](../research/frame_rate_audit.md) · In progress, 23 December 2026 · Base `67a037c` · Work `claude/clock_margins`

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

To be written.
