# What can we see during a movement pause?

15 December 2026 · Reviewed the WSL thread, including report text and lane outputs. The investigator kept `codex/animation_queue_research` at `534dd93` and branched `codex/formation_path_investigation` from it. The follow-up probe is `a9a7913`, report `b695a58`, evidence in `tmp/formation_path_investigation/` on WSL. No integration review yet. This does not delay the launch review.

The [existing trace](../research/cover_freeze.md#a-trace-that-matches-the-complaint) shows a soldier stationary for nearly five seconds with a live plan and `BUSY`. We can read and vary the [Formation graph](../research/cover_freeze.md#how-much-does-the-native-formation-state-machine-explain). Removing a visible pause still left all 12 moves timing out in one treatment. Keep physical progress and arrival in every comparison.

## Close the animation pilot

The [confirmation fixture](../research/probes/cover_freeze/confirmation/README.md) on `7ac4152` reproduced four westbound subordinate pauses across rotations 2 and 4. Native starts populated the primary queue. All four stops began with at least two seconds of empty queues and stationary playback, mainly in `WAIT`. The later run was visible only 33–165 ms early in three cases and never pending in the fourth. Two moves timed out despite resuming. Keep the observer for specific playback questions. These results leave the earlier `BUSY` case open.

## What prompted the formation experiment

In the pilot's four paused lanes (2/6, 2/8, 4/7, 4/8), the first callback after dispatch had three points and ended at local XY `[-4.5, -2.5]`. The soldiers stopped 0.37–0.58 m from that endpoint, still 4.16–4.20 m from the chosen cover. A later six-point callback ended at the cover goal before movement resumed. No callback identifies its issuing order.

I separately checked the original `7ac4152` group logs in `.hemttout/test/cover-freeze-v126/p2-early-knowledge.zip` on the coordinator host. Check `groups/` against `missions.csv`, then use [the original pause measure](../research/probes/cover_freeze/summarize.py) for the nine rotations. In the four westbound rotations all 12 members already had a pre-contact path ending 9.82344 m from the 14 m scene reference. The [old logger](../research/probes/cover_freeze/probe.sqf) stores only that distance, so it cannot establish identical endpoints. After dispatch the nine with three points and that same distance paused. All nine pause starts lay within 0.66 m of the pilot endpoint. The other three got six points and kept moving.

Of the nine pauses, five regained speed above 0.5 m/s before release, all after a six-point callback. Three timed out without another callback and one got it just 0.17 s before timeout.

## What changed with leader placement

Six matched missions on westbound rotations 2 and 4 varied the stationary leader's bearing at 8 m. The selected goals varied by at most 0.066 m. The three original long stops were near a setup endpoint, approached along new routes. In rotation 4 arm 8 all three first paths after issue included that point. Only the original path ended there. A seventh mission with delayed dispatch captured fresh formation paths before the cover order. The evidence supports formation influence. It weakens literal reuse of the setup route and cannot identify which request produced a callback.

| Leader | Stops ≥2 s | Arrived or holding | Screened for 1 s near goal starting by 10 s | Screened near goal at 14 s |
| --- | ---: | ---: | ---: | ---: |
| Original | 3/6 | 5/6 | 4/6 | 3/6 |
| 3 m west | 4/6 | 2/6 | 2/6 | 5/6 |
| 3 m east | 0/6 | 6/6 | 4/6 | 1/6 |

All four long west stops were screened at every exposure sample during the stop. Three of the four soldiers finished screened near the goal **after timeout and release**. Keep those outcomes separate from successes earned by the task. These are two rotations per placement with shared clocks and differences in heading and timing.

**A comparison inside the same endpoint.** In the six matched missions, nine members' first path after issue ended at `[-7.5, -3.5]`. Subtract travel entry from the start of the recorded slow interval (`slowAt - enter`). Five slowed at 3.67–4.53 s and used a final hop. Four slowed at 4.89–5.57 s and timed out without one. This split is exploratory. The [cover task](../../addons/main/lib/task.sqf#L1907) spends one of four checks before it knows whether the route and heading pass. The traces do not show which checks ran or why they failed.

If the pauses still matter, record check times, position, remaining attempts, route verdict, heading and handoff in a matched replay. Preserve legitimate refusals and distinguish a soldier already screened from one standing exposed. For the separate engine question, keep the formation slot and wall fixed and reverse only the issued destination. Look for sustained movement toward the old slot after the new order. The opposite route is open, so a clean reversal alone cannot resolve why the obstructed approach stalled.

## If we need the actual Formation state

The Windows Development [Diagnostics executable](https://wiki.arma3.io/topics/Diagnostics_Exe.html) offers an `AIBrain` overlay in single-player. Which state machine it shows is unspecified. The [scheduler reference](https://wiki.arma3.io/topics/Scheduler.html) describes `diag_activeMissionFSMs` for scripts started by `execFSM`.

Adapt the open [machineCue pair](../research/probes/cover_freeze/formation.py) from the [pinned fixture](../research/probes/cover_freeze/README.md). Compare `BCR_S_Danger` and `BCR_S_Neither`, both with `fsmDanger = "-"`. Only the former names Formation. Look for identifiable graph states that change with the configuration and the motion. Stop if the pause or discriminating labels are absent. Check any inference on Stable before using it in design.
