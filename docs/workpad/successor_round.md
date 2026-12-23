# The successor round after the memory upgrade

[Workpad](README.md) · Started 23 December 2026 at 17:00 by the coordinator · Before it: [the overnight batch and its follow-up rounds](overnight_batch.md) and [the restart checklist](after_restart.md).

The host was shut down at about 16:20 for a second memory stick and came back at 16:45. Every agent context from the day was lost, as planned. Five handed-over branches each got a successor on a newer model, with a brief that puts a review of the inherited work before any new work. This page records the machine after the upgrade, what each review found and what came of each successor.

## The machine after the upgrade

| | Before | After |
| --- | --- | --- |
| Memory | 31 GiB, one channel | 62 GiB, two channels |
| Free with no test server | 22 GiB, with 10 GiB of other services pushed into compressed swap | 43 GiB, swap empty |
| Kernel | 7.3.9 | 7.4.0 |
| Harness scheduler: live limit, automatic count | 18, 11 | 37, 22 |

- **The kernel changed with the memory.** A difference across the boundary cannot be attributed to either one alone.
- **No memory test pass was run.** The maintainer read the module table with `dmidecode` and trusts it. The kernel log shows no machine-check or EDAC error since boot.
- **Everything in `/tmp` was restored** from `tmp/ov/tmp_snapshot/` in the main checkout.
- **Subagents asked for as `opus` now run on Opus 5.6**, confirmed from a probe agent's transcript. The whole of the day's earlier work ran on Opus 5.5.

**The boundary rule.** Every timing, frame rate, CPU figure and same-build spread measured before 17:00 on 23 December belongs to the old machine. Nothing is pooled across it. An outcome comparison whose two arms ran in one batch stays valid as a comparison.

### Calibration

| Run | Before | After | Reading |
| --- | --- | --- | --- |
| The costly first-contact scene, eight servers with the machine to themselves, same mission and build digests (`ab1-d97f0124a23d` before, `ab1-3a3991edbff3` after in `tmp/ov/calib_fc`) | `fpsmin` 15.9 to 19.2. Host peak 26 of 32 logical CPUs. CPU pressure 34% | `fpsmin` 17.2 to 20.4. Host peak 23 of 32, 3.5 CPUs per server. CPU pressure 21%. About 1.3 GiB per server | **Still limited by CPU.** Two channels helped a little. Eight of these at once remains the ceiling for that scene |
| Same-build `bench_steady_travel`, five repeats, same mission and build digests (`ab1-a344fc27500b` before, `ab1-0f5cb41d1860` after in `tmp/ov/calib_pl`), sharing the machine both times | Reached cover 0.98 and 0.95. Timed out 0 and 0.02. Walks 9.9 and 10.6 | Reached cover 0.98 and 0.97. Timed out 0 and 0. Walks 11.3 and 10.7 | **Outcomes unchanged.** The same build behaves the same on the new machine, within the spread of one run |
| v1.25 against master on the 24 against 24 panel at caps 30 and 60 in one batch, ten pairs each, from `tmp/ov/runner_hs` at `7f4778e` (`ab1-8555fe01baf0` at 30, `ab1-f9be1517fd04` at 60) | The baseline at 30, and six pairs at 60 | Done at 17:40. All 40 missions passed. 30.1 frames a second in every mission at cap 30 and 61.7 to 62.0 at cap 60, while sharing the machine with two other panel batches | **The reference for every successor.** See [the reference panel](#the-reference-panel) |

Host samples every ten seconds are in `tmp/overnight/hostcpu_after.csv`.

### The run queue

Memory was the standing limit before the upgrade, at about fifteen servers. It no longer is. The wrapper `tmp/overnight/arma_run.sh` now allows six small runs, two big and two heavy at once, where it allowed three, one and one. The widths are provisional until the harness-speed successor has re-measured the machine. The previous wrapper is `arma_run_v2.sh` beside it.

## The successors

Each brief is the original brief, the new rules in `tmp/ov/briefs/RULES_RESTART.md`, the branch's `HANDOFF.md`, and a prompt that names what comes first. The old worktrees are detached and kept as read-only evidence.

| Branch | Old worktree `.claude/worktrees/agent-…` | First for the successor |
| --- | --- | --- |
| `claude/late_stall_origin` | `a409afab4928f5be5` | Build "master with v1.25's recovery restored" behind a switch and run it against master on the panel at both caps |
| `claude/alarm_strides` | `aac539b821c43d4aa` | Guard tests, a cohesion probe with a leash, then the panel at both caps |
| `claude/harness_speed` | `aa25ea32e0e6c4349` | Analyse the reference panel: does the leader stall depend on the frame rate. Then re-measure the machine |
| `claude/route_planner_agent` | `adf1bf25e58d0a7e3` | Run the probe that decides whether the planning agent leaks a hidden soldier's position. Branch the route-shortening cap alone |
| `claude/teamfight_harness` | `a35d4d84388214fc2` | Log the real leader, make the observer's wrapper opt-in, try the merge, settle the `fpsmin` disagreement |

## What the reviews found

Each successor recounted its predecessor's headline numbers from the raw output before doing anything else. **Every recount reproduced.** What changed is how much the numbers can carry. These are the successors' statements. The coordinator has not recounted them.

### The leader is a small part of the gap

The baseline said the extra standing on master is late, on a move order without a task, "leaders first". The teamfight successor split the pooled gap in standing time between v1.25 and master by role and state (30 frames a second, ten pairs, after 20 s, +0.082 of living attacker seconds):

- **Leaders are 14% of attacker time and 12% of the gap.** Followers are 88%. After 90 s leaders are 17%. What is true is narrower than the baseline's wording: a leader's own rate of long free stands rises more than a follower's.
- **About half of the extra sustained standing (52%), and 78% of all extra standing, is soldiers in recorded cover holds**, mostly followers between 20 and 90 s. Late free standing on a move order is 43% of the sustained part, and leaders' share of that about ten points.
- **A simple knock-on from the leader is unlikely.** Followers move less when their leader is walking on master than on v1.25, 0.31 against 0.42.
- **With the real leader**, rebuilt from the pause events in the old logs, leader stalls of ten seconds or more are 24 (316 s) against 42 (797 s) at 30, still 10 of 10 pairs, and 20 (259 s) against 21 (389 s) at 60, 4 of 6.
- "Six or fewer defenders left" selects on an outcome of the fight. The rows after 90 s do not, and are the ones to quote.

**The coordinator's recount agrees.** A separate script, `tmp/ov/coord_check/role_split.py` in the main checkout, counts every living attacker sample after 20 s as standing below 0.3 m/s or not, with the lowest living uid as the leader and the observer's task code as the state.

| Panel | Standing share, v1.25 and master | Gap | Leaders' part | Followers' part | In cover holds | Free on a move order |
| --- | --- | --- | --- | --- | --- | --- |
| 30 fps, ten pairs (`ab1-f6a503c2a9af`), after 20 s | 0.642 and 0.724 | +0.083, 10 of 10 | 13% | 87% | 75% | 17% |
| The same, after 90 s | 0.581 and 0.688 | +0.107, 10 of 10 | 17% | 83% | 13% | 84% |
| 60 fps, six pairs (`ab1-02cf63c46ac4`), after 20 s | 0.637 and 0.729 | +0.092, 6 of 6 | 27% | 73% | 122% | −72% |
| The same, after 90 s | 0.570 and 0.678 | +0.108, 6 of 6 | 29% | 71% | 71% | −3% |
| Master against itself at 30, ten pairs (`ab1-56e41edb9bf2`), after 20 s | 0.715 and 0.729 | +0.014, 6 of 10 | | | | |

- Leaders are 14% of living attacker samples, so at 30 their part of the gap is their share of the soldiers and no more.
- **On these old panels the make-up of the gap differs between the caps.** At 30 the late gap is soldiers standing free on a move order, followers above all (0.372 against 0.444 of samples). At 60, on six pairs, the gap is in cover holds throughout and free standing does not differ. **Ten pairs per cap on one harness do not repeat that difference**: see [the reference panel](#the-reference-panel).
- A single pair of the same build differs by −0.07 to +0.15 on this measure, so only the count of pairs and the pooled figure carry weight.
- The parts do not sum to 100% because other states (fire pauses, and tasks v1.25 names differently) move too.

**What this changes.** Three attempts and two running experiments aim at the standing leader. He is real and worth about a tenth of the gap unless the followers respond to him. The larger part is followers in cover holds, which may be the mod working as designed: more moves arrive at cover and fewer are abandoned. The question there is whether a hold outlasts the threat, which is the fault the maintainer described in play. The late-stall predecessor had counted the same thing from its side and set it aside: follower time in holds 0.080 on v1.25 against 0.161 on master, already there on the control `5f6d839`.

**What the coordinator did with it.** The two agents on the leader were told to judge their arms on the whole squad as well: sustained stops and standing time by role and state. The teamfight successor was given the followers' holds as its next analysis, from existing panels and the reference panel, ahead of the formation-refresh control: how long a hold lasts on each build, what releases it, what the soldier does after, and whether he is held longer than the threat lasts.

### The leader stall and the frame rate

Two successors reached the same reading independently, from different measures.

- **Master does not move between caps.** Master's leader stall is 63 s per mission at 30 (30 missions) and 66 s at 60 (18 missions), counted across a harness change.
- **v1.25 does.** 23 s per mission at 30 and 35 s at 60, the latter from six missions. Timed on the real leader's own pauses, task-free pauses of ten seconds or more per ten missions are 8 against 35 at 30 (109 s against 689 s) and 22 against 22 at 60 (320 s against 388 s).
- **So the stall on master is not an artefact of 30 frames a second.** What is unsettled is whether v1.25 stalls less than master at 60, which is the frame rate nearer a real server. If it does not, the stall is less of a regression than the baseline said, and still there.
- **The lowest living uid is a safe stand-in for the leader.** It disagrees with the real leader in 11% of v1.25's pause events and 3% of master's, and dropping those squads leaves the shares unchanged.
- **The sustained-stop measure is about 10% easier to meet at 60**, because a replay frame comes every 1.14 s there against 1.27 s and the rule counts eight samples. Compare builds within a cap, never levels across caps.

The reference panel now running decides this with ten pairs per cap on one harness.

### The reference panel

v1.25 against master at both caps in one batch, ten mirrored pairs each, on the upgraded machine: `ab1-8555fe01baf0` (cap 30) and `ab1-f9be1517fd04` (cap 60) under `tmp/ov/runner_hs/.hemttout/test/ab/` in the main checkout.

**The coordinator's count**, standing share of living attacker samples, `role_split.py` as above:

| | Cap 30, after 20 s | Cap 30, after 90 s | Cap 60, after 20 s | Cap 60, after 90 s |
| --- | --- | --- | --- | --- |
| v1.25 and master | 0.651 and 0.726 | 0.591 and 0.681 | 0.633 and 0.716 | 0.571 and 0.672 |
| Gap, pairs with master higher | +0.075, 9 of 10 | +0.090, 9 of 10 | +0.083, 10 of 10 | +0.101, 10 of 10 |
| Leaders' part | 13% | 11% | 16% | 18% |
| In cover holds | 93% | 26% | 86% | 35% |
| Free on a move order | −20% | 58% | −10% | 66% |

**The teamfight successor's count**, sustained stops with the real leader, from its committed reader `who_stands.py`, agrees: 0.376 against 0.483 at cap 30 and 0.344 against 0.461 at cap 60, master higher in 10 of 10 pairs at each. Leaders are 14% to 18% of the gap and 15% of attacker time. After 90 s, 74% of the gap at both caps is soldiers free on a move order. Leader stalls of ten seconds or more are 19 (243 s) against 40 (710 s) at cap 30 and 26 (344 s) against 40 (769 s) at cap 60, 9 of 10 pairs by seconds at each.

What the panel settles:

- **The gap to v1.25 is not an artefact of 30 frames a second.** It is the same size at 60, in every pair.
- **Its make-up is the same at both caps.** The six-pair result that put the whole gap at 60 into cover holds was the sample.
- **The leader stall is real at both caps and is a small part of the total.** Leaders and followers rise by about the same amount. A leader is one soldier in seven.
- **There are two follower problems at different times.** Between 20 and 90 s it is cover holds. After 90 s it is soldiers standing free on a move order. Whether the second is a knock-on from a standing leader is not yet known: the teamfight successor was asked to split it by what the leader is doing at that moment.
- **Followers are held longer than the fire lasts.** Its first answer on the holds: followers make somewhat more holds on master (228 against 281 at cap 30, 209 against 253 at cap 60) and each lasts longer (mean 10.5 s against 15.9 s, and 8.5 s against 14.9 s). Seconds held with no near miss or hit in the last six seconds double (1,170 against 2,429, and 972 against 1,938), in 10 of 10 pairs. The rule that sets the length is to come.

`fpsmin` near 4 in two missions at cap 30 is most likely the mission's loading frame caught in the engine's 16-frame window, not the fight. A probe on a small scene showed that. The 24 against 24 probe is still running.

### `claude/late_stall_origin`

- **Would not sign:** the effect at 60; the 0.04 against 0.40 share as an effect size, since v1.25 has about twice as many such stands per mission (per ten missions the long ones are 3 against 20 at 30 and 12 against 18 at 60); and the split formation as the mark of the recovery routine, since 209 of 720 follower switches to a waypoint plan come within 1.5 s of that follower's own release from cover.
- **The thresholds were checked for power** by resampling the old panels. An arm that behaves exactly like v1.25 passes all three 82% of the time at 30 and 47% at 60. So a miss at 60 alone counts as weak evidence. This was fixed before the run.
- The control arm logs who leads whose formation as well as each command it issues, so the split is read directly. Its panel started at 17:15.

### `claude/alarm_strides`

- **Would not sign the 10 s pause.** The clock starts at the first maintenance pass that finds the leader free, so he acts 12 to 15 s after stopping. Replayed on master's own stands with every stride assumed to work, stall seconds fall only from 769, 574 and 554 to about 557, 440 and 473, which is inside the same-build error. At 6 s the best case is 261, 163 and 223. The successor is building 6 s. The coordinator asked for the pause to be a setting and for the 10 s arm to be measured beside it if the budget allows.
- **A 25 m leash binds on the longest stands** (best case 391, 242 and 271 s at 6 s). A 50 m leash costs almost nothing.
- **The lenient target rule** is judged a sound reading of whether he is engaged, and no answer to whether it is safe to go. The protection has to come from the quiet period, from Arma stopping him when an enemy appears, and from the leash.
- **`AUTOCOMBAT` ownership, by reading:** no exit loses the restore. Two limits: a mission lock set during the one-second moment is lifted with bCombat's, and a stride that gets no path is retried without bound. The coordinator asked for both to be fixed if the fix is small.
- **"No more hits after a stride" has little power**: master shows two hits in 110 long stands.

### `claude/harness_speed`

- **Would not sign:** that the make-up of the gap does not survive at 60 (p = 0.09 by a post hoc permutation test across a harness change); the written shard plan's 2.2 times as a result (one run per arm, and the faster run failed three tests); the explanation of those three failures; and 60 as the baseline for decisions yet, since the same-build spread at 60 is known for the panel only.
- **Errors found:** the report's timing table gives the client shard 20 tests where it ran 8.

### `claude/route_planner_agent`

- **Three errors in the record, none changing the direction:** the stalls are 8 of 170 in one town and 2 of 171 in the other; the cap refused no route; and a code comment joins the figures of two routes.
- **Would not sign the benchmark as evidence that the cap is harmless**, because its routes have four or five points and never reach the cap. The successor is adding a test that reaches it.
- **The unrun probe could not have answered its question as written**: the soldier is created upright in the enemy's view, one enemy serves every arm, the enemy already faces the spot, and nothing shows the scene can detect a leak. The successor is rebuilding it with a fresh enemy per trial, a positive control and an agent out of sight, and is adding one possible remedy: hiding the agent on each machine as it is created.

### `claude/teamfight_harness`

- The headline rows reproduce: sustained stops 0.29 against 0.39 in 10 of 10 pairs, the same-build control at +0.00, leader stalls 17 (232 s) against 40 (769 s). Both builds ran the same mission digest and the unit is the mission pair throughout.
- **Would not sign "leaders carry it"**, nor "the extra stillness is late, on a move order without a task" as a summary of the +0.10, nor either at 60. See above.
- **`fpsmin` is likely a harness artefact and not starvation.** The observer's own minimum also reads 4 to 5 in all 20 missions of each 30 fps panel checked, including those that had the machine alone, with no frame of the fight over 85 ms. The hypothesis is that the engine's 16-frame window still holds slow frames from before the mission started. Unproven: the first test of an ordinary suite rarely shows it, 4 of 321. A probe is planned. Until then `fpsmin` on a panel says little, and the average rate and `ratiomin` carry the check.

