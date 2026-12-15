# What can we see during a movement pause?

15 December 2026 · The investigator stacked `codex/animation_queue_research` at `534dd93`, `codex/formation_path_investigation` at `b695a58` and `codex/cover_path_handover` at `cb4c472`. Probe commits are `37d285c`, `a9a7913` and `7dd31c3`. This does not delay the launch review.

## Integration review

Verified `origin/codex/cover_path_handover` at `cb4c472` against `master` and `origin/master` at `8098148`. All six commits are confined to 21 research files. A fast-forward retains the two intermediate revisions used by the replay commands. Preserve ancestry if master advances. A trial merge with `codex/attack_launch_research` at `2064a0e` conflicted only in `docs/research/README.md`. Retain the ATTACK entry and all three new rows.

Verified the transfer against the sender's digest and all four manifests. The main checkout's ignored `tmp/cover_research_cb4c472/` contains the complete evidence and `HANDOFF.md`. Offline reconstruction matched 22 mission overlays, 11 CSVs, 103 JSONL traces, three SVGs and the calibration text. The PBO rebuilt from `7ac4152` matched the three archived copies. Build and harness self-test passed. Run the 56 historical reader tests in the prescribed `5354485` checkout. All passed there. Four version guards reject both the unmodified master and the delivery when run directly. No new server or gameplay trials.

Recommend integration with a separate correction, pending joint approval. The tested proposal is in `tmp/cover_review_cb4c472/proposed.patch` beside the evidence. It counts recorded events through the observation window instead of subtracting samples, changing just `afterReleaseShots` for original rotation 2 arm 6 from five to six. It also prevents the charts labelling three pairs as six or assuming a stop or hold. The original evidence remains unchanged. Neither issue affects the conclusions.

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

## Close the path and hop investigations

The last study ran 11 dedicated VR missions on gameplay `7ac4152`, harness `5354485`, Stable Linux 2.22.154089. Both direction controls suspended later task polls for six seconds. All six eastward orders moved 6.41–6.66 m east with no sampled westward excursion during the active order. All six westward paths ended at the previous setup endpoint. Only the west route had the obstacle. A compulsory return to formation looks unlikely. The callback source remains unknown.

In the four ordinary missions, five exposed stops spent the fourth check while already slow and still failed on geometry. Four screened timeouts spent it before slowing. In separate repeats two later checks passed for already screened soldiers and two exposed soldiers still failed on the obstacle. No extra hop ran. Keep the existing four attempts. There is no evidence that another would have helped the exposed soldiers.

**Read the events after holding.** In the ordinary runs six members began holding. The three who later lost screening all logged `ATTACK` after hold, then exposure, then firing. Two had hopped and one had travelled natively. The other three stayed screened without a recorded attack or shot. This sequence cannot establish why they moved or whether re-engaging helped. It is separate from launching under an existing `ATTACK`.

For example, west 2/8 was screened from 3.624 s, began holding at 6.690, reported `ATTACK` at 10.328, became exposed at 12.233 and first showed a shot at 12.830. West 2/6 timed out and first met screened proximity at 13.927 s, just before the 14 s cutoff. All four screened timeouts reached screened proximity after release. Their later proximity cannot be credited to the travel task.

**Next decision.** Retain [reachable cover](../decision_roadmap.md#reachable-cover) for obstructed approaches. Track time screened, time near the goal and changes after hold or release separately. Reuse [P4a](../decision_roadmap.md#p4a)'s question about the value of staying sheltered if a costly pause persists. Compare continuing, holding here and releasing earlier through the existing owner. Require protection the soldier can perceive, actual posture, preserved orders and a useful response. An observer's single ray cannot justify broadening [arrival](../../addons/main/lib/task.sqf#L1583) or claiming the original destination.

## If we need the actual Formation state

The Windows Development [Diagnostics executable](https://wiki.arma3.io/topics/Diagnostics_Exe.html) offers an `AIBrain` overlay in single-player. Which state machine it shows is unspecified. The [scheduler reference](https://wiki.arma3.io/topics/Scheduler.html) describes `diag_activeMissionFSMs` for scripts started by `execFSM`.

Adapt the open [machineCue pair](../research/probes/cover_freeze/formation.py) from the [pinned fixture](../research/probes/cover_freeze/README.md). Compare `BCR_S_Danger` and `BCR_S_Neither`, both with `fsmDanger = "-"`. Only the former names Formation. Look for identifiable graph states that change with the configuration and the motion. Stop if the pause or discriminating labels are absent. Check any inference on Stable before using it in design.
