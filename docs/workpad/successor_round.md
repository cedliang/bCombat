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

**The same-build control is in, and it sets the floor for every panel of the round.** Master `c95a855` against itself, ten pairs at each cap, from the same runner and mission digest as the reference panel (`ab1-c8d34a056de8` at 30, `ab1-c0f857f2c312` at 60, in `tmp/ov/runner_hs`, finished 19:39). Every mission held its cap: 30.1 frames a second at 30, and 61.7 to 62.1 at 60. Both arms ran the same built mod, by its digest. See [the same-build control](#the-same-build-control-and-what-it-does-to-each-comparison).

**A server costs 1.1 to 1.2 GiB**, in an ordinary test and in a 24 against 24 fight alike, and about 2.1 GiB with its client, by the harness-speed successor's sampler. With about 24 servers up, free memory sat at the harness's reserve of a fifth of total memory and servers were held back, while the host's CPU stayed between 8 and 17 of 32. So memory is still what limits concurrency, and the reserve rule is what binds.

**The harness-speed successor re-measured the machine alone** from 17:57 to 18:15. Its statements, not recounted:

- **Memory per server:** 1.02 GiB after boot, 1.08 in an ordinary test (median of 27 servers), 1.10 to 1.16 in a 24 against 24 fight, and 2.4 GiB at the peak for a server with its Headless Client. Free memory plus what the servers hold stayed at 48 to 49 GiB from 1 to 27 servers, so that is the whole cost.
- **CPU per server:** about 0.1 in the ordinary suite. In a 24 against 24 fight at 60 frames a second, 0.44 on average with four servers and 0.59 with sixteen.
- **Sixteen 24 against 24 servers at once hold 60**: 61.6 to 62.1 in all sixteen missions, the host 30% busy at the median.
- **Boots are unchanged**: 6.6, 7.2, 8.4 and 9.3 s for one, four, eight and twelve at once, against 6.2, 6.9, 8.3 and 9.3 before.
- **What the upgrade bought is room**, from about 15 servers at once to about 27. Speed per server did not change, and the second memory channel shows only in the costly scene.
- **The queue widths stay** at six small, two big and two heavy. More width would only make runs wait at the memory gate while holding a slot. A panel that is the only heavy run can use `-j 16`. A costly scene stays at `-j 4`.
- **The scheduler's reserve** of a fifth of total memory is 12.5 GiB here and nothing needs that much. The proposal is the smaller of a fifth and 8 GiB: unchanged on hosts up to 40 GiB, three more servers here. It goes on `claude/harness_speed` as a commit of its own and reaches master with that branch, if the maintainer agrees.
- **The written shard plan** at the automatic worker count took 170 s against 326 s for the default, one run each, both failing only `test_attack_cover`. The default now starts 27 servers and 26 are done by 84 s, so the client shard alone sets the time.

**The queue now serves each kind first come, first served** (19:23). Waiters used to poll for a free slot with no order, and the coordinator's same-build control waited 90 minutes while newer runs went ahead of it. A waiter now takes a slot only while its ticket is the oldest of its kind, and a dead waiter's ticket is set aside. Tested with sleep commands before installing. The control was resubmitted. Three heavy runs queued before the change were still polling without a ticket and kept losing the race: one of the late-stall successor's panels since 17:52, the teamfight successor's 25 m hold-limit panel since 18:06, and one of the harness-speed successor's since 18:46. At 19:43 the coordinator gave each a ticket dated at its submission, so that newer runs wait behind them (`tmp/overnight/adopt_old_waiters.sh`). Nothing was stopped. The three still race among themselves.

**The harness's `fpsmin` will change.** It is read from a sampler in the mission's own start-up script, so correcting it changes the mission digest. The coordinator allowed it as a commit of its own on `claude/harness_speed`, to go to the maintainer together with the teamfight harness, so that the mission digest changes once on master.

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

**The harness-speed successor's count**, on the two measures it fixed before seeing the runs, per mission, v1.25 and master:

| Measure | Cap 30 | Cap 60 |
| --- | --- | --- |
| Leader stall seconds | 24 and 62, +37, 9 of 10 pairs | 32 and 77, +45, 9 of 10 |
| Leader still on MOVE without a task after 90 s | 0.39 and 0.48, 9 of 10 | 0.39 and 0.50, 7 of 10 |
| Sustained stops | 0.30 and 0.39, 10 of 10 | 0.31 and 0.41, 10 of 10 |

The gap at 60 minus the gap at 30 is +7 s (95% interval about −25 to +40). Master's own level does not move detectably between caps (62 against 77 s, p = 0.39). It would pool this 60 arm with the earlier six pairs as a build comparison only: +38 s over 16 pairs, 13 of 16. No mission was starved. At cap 30 the 95th-percentile frame was 50 ms in most missions against 42 ms with the machine free, on both builds alike.

It also logged every call of v1.25's recovery on attacking leaders, four v1.25 missions per cap. The routine ticks every 3.15 s at 30 and 3.07 s at 60, and all its conditions held on about half of its calls on a standing leader (97 of 189, and 117 of 220). **The leader was walking within 3 s of 35% and 26% of those**, so one order rarely restarts him at once.

### The same-build control and what it does to each comparison

The measure is the share of living attackers standing still, taken per mission pair as the second arm minus the first, then averaged over the ten pairs (`tmp/ov/coord_check/paired.py`, the coordinator's own count on every row). The standard error is computed from the ten pair differences.

| Panel | Cap | After 20 s: mean, standard error, pairs higher | After 90 s: mean, standard error, pairs higher |
| --- | --- | --- | --- |
| **Master against master** (`ab1-c8d34a056de8`) | 30 | +0.003, 0.017, 5 of 10 | −0.006, 0.023, 5 of 10 |
| **Master against master** (`ab1-c0f857f2c312`) | 60 | **+0.037**, 0.016, 7 of 10 | **+0.053**, 0.025, 7 of 10 |
| v1.25 to master, reference | 30 | +0.074, 0.014, 9 of 10 | +0.085, 0.022, 9 of 10 |
| v1.25 to master, reference | 60 | +0.084, 0.011, 10 of 10 | +0.102, 0.012, 10 of 10 |
| v1.25 to master, rerun with the plan logged | 30 | +0.087, 0.014, 9 of 10 | +0.115, 0.020, 9 of 10 |
| v1.25 to master, rerun with the plan logged | 60 | +0.116, 0.011, 10 of 10 | +0.168, 0.016, 10 of 10 |
| Master to the old routine restored | 30 | −0.060, 0.009, 0 of 10 | −0.099, 0.015, 0 of 10 |
| Master to the old routine restored | 60 | −0.030, 0.021, 3 of 10 | −0.055, 0.030, 2 of 10 |
| Plain Arma to master | 30 | −0.006, 0.030, 5 of 10 | −0.017, 0.065, 4 of 10 |
| Plain Arma to master | 60 | +0.005, 0.025, 6 of 10 | +0.080, 0.054, 6 of 9 |

- **At cap 30 two copies of master agree.** One mission's share has a standard deviation of about 0.03, so a ten-pair mean has a standard error of about 0.015 to 0.02.
- **At cap 60 two copies of the same build differed by +0.04 and +0.05, in 7 of 10 pairs, and it was chance.** That is 2.1 to 2.4 standard errors, from two arms with the same mod digest. It follows the arm label and not the launch order: the second mission of a pair against the first gives +0.002 (`tmp/ov/coord_check/order_effect.py`). The harness-speed successor then pooled every same-build 24 against 24 panel by arm label: 28 pairs at cap 60 give +0.007 after 20 s and +0.014 after 90 s, and 24 pairs at cap 30 give +0.005 and −0.001 (its script `docs/research/probes/harness_speed/arms.py`). The coordinator recounted the two other panels at cap 60 with his own reader: −0.022 in 1 of 6 pairs (`ab1-04223bdcaf62`, before the upgrade, both arms in one batch) and +0.003 in 3 of 8 (`ab1-82ed341ce0ad`, sixteen servers at once). The successor also read the `ab` path and found that the arms differ only in the container's name and the host path of an identical mod copy. A second control was queued at 19:44 and withdrawn at 19:50 when this arrived, to give the slot to waiting runs.
- **The floor at ten pairs: 0.05 after 90 s and about 0.03 after 20 s**, at either cap, whatever a panel's own standard error says. A result counts when it is three standard errors or more and holds in nearly every pair, or when a second panel repeats it. Each successor has been asked to run its own readers on the two control runs, so that every measure a conclusion rests on has a floor from this machine.
- **The gap from v1.25 stands.** All four panels, both windows: +0.07 to +0.17, in 9 or 10 of 10 pairs, four to ten standard errors.
- **The restored routine stands at cap 30** (lower in all ten pairs) **and is not shown at cap 60**, where −0.03 and −0.055 are the size of the control's own difference. The late-stall successor had already called cap 60 a miss on pairs. This makes it unproven there and does not make it refuted.
- **Plain Arma against master shows no difference after 20 s** at either cap, as recorded below. The rows after 90 s on that panel compare few survivors with many and are not read.

### Where the followers are going

The teamfight successor split the late follower standing by what the real leader is doing in the same frame. Reader `followers_by_leader.py` on `claude/teamfight_harness`. Not recounted by the coordinator.

- **It is mostly not a knock-on from the leader standing.** A follower stands almost as much behind a walking leader as behind a standing one, so the leader standing more accounts for 16% of the late follower gap at cap 30 and 21% at cap 60, and under a tenth of the sustained part.
- **What changed is the follower's destination.** Follower time free on a move order with a planned destination over 25 m away fell from 0.42 to 0.21 at cap 30 and from 0.48 to 0.21 at cap 60. All of master's extra sustained standing after 90 s is men whose destination is within 25 m, about half of them within 5 m of it. The same-build control is flat in every row.
- **Its reading, inferred:** late in the fight master's followers are in formation with a slot close by, where v1.25's were more often on a far destination of their own. The late-stall predecessor saw the same from the other side: v1.25's followers plan to the waypoint themselves in 0.376 of frames against 0.053.
- **The holds may come from the same change.** Read in `addons/main/lib/task.sqf` at `c95a855` by the successor, not by the coordinator: a soldier in formation when his cover move starts has his hold tied to the formation leader (lines 2078 to 2080), capped at 30 s (line 2859), and released while the enemy is fresh only once the leader is 5 m farther off, or 10 m under fire. A soldier on a move of his own keeps his planned destination (2082 to 2097), is capped at 15 s and resumes as soon as it is quiet (1203). The text of that rule is the same on v1.25.
- **What differs in code between the builds:** v1.25 limits the distance to the leader to 25 m where master allows 80 m (`990c240`, v1.27.1); master can extend a hold at its cap; and after cover v1.25 re-issues the remembered destination as a personal move where master sends a soldier on a shared route back with `doFollow` (`a676d6a`, `912483d`). That last one fits v1.25 pulling men out of formation. Nobody has shown that it causes it.

**What this would mean, if the experiments confirm it.** v1.25 kept soldiers moving by taking each of them out of the formation with a personal move to the waypoint. Master keeps them in formation, where under Arma's alarm a man stands at his slot. The leader was never the point. Then the product question is not how to restart a leader. It is how far a soldier in contact should leave his formation, which the charter's leash hierarchy (orders, then formation, then initiative) already frames, and which the maintainer decides. Two measurements bear on it and both are commissioned: master with v1.25's routine restored for every soldier (`claude/late_stall_origin`, on the panel), and **plain Arma on the same panel**, which nobody has measured and which says whether master's standing is simply Arma's formation behaviour. The teamfight successor runs the second with its new observer.

### Plain Arma: master stands about as much, and v1.25 is the outlier

Master against master's own code with bCombat off and Arma's danger FSM restored (`2e7063c`, a local instrument), ten pairs per cap, new observer, healthy: `ab1-1124d144f0c0` at cap 30 and `ab1-e10d20edb2b3` at cap 60 in the teamfight successor's `tmp/runner_off`. Each fight runs one build on both sides, so these are differences between whole fights.

**The coordinator's count**, standing share of living attackers between 20 and 60 s (`tmp/ov/coord_check/window_stand.py`):

| | Cap 30 | Cap 60 |
| --- | --- | --- |
| Plain Arma and master | 0.799 and 0.773, master higher in 4 of 10 pairs | 0.807 and 0.760, master higher in 1 of 10 |
| v1.25 and master, the rerun | 0.741 and 0.780, 7 of 10 | 0.751 and 0.781, 8 of 10 |

**The successor's count** of sustained stops in the same window agrees: 0.52 and 0.54 at cap 30, 0.52 and 0.51 at cap 60, against 0.48 and 0.55, and 0.47 and 0.57, for v1.25 and master.

- **Master stands about as much as Arma without the mod, a little less. v1.25 is the build that stands less.** "Too static" is true beside v1.25 and not beside plain Arma.
- **The kind of standing differs.** A plain soldier stands free on a move order in the open. Master's stands in cover or in a fire pause: still in the open with no fire and no cover move, 0.26 against 0.13 and 0.12.
- **Formation is Arma's normal state.** Plain followers are on a formation plan 86% to 89% of the time. v1.25's personal destinations are the exception.
- **The stalling leader is there without the mod.** Counted from 20 s until the fight ends, plain leaders stall 3.2 times as much as master's at cap 30 and 1.6 times at cap 60.
- **What master gives up and gets.** Attackers alive at the end 0.37 against 0.78 at cap 30 and 0.52 against 0.86 at cap 60. Attackers within 35 m of the objective 0.33 against 0.03, and 0.40 against 0.05. So plain Arma reaches the objective in 150 s and loses most of the squad doing it, and master keeps about twice as many alive and does not arrive.
- **Rows after 90 s cannot be compared on this panel.** Three quarters of plain attackers' time after 90 s comes after the last defender has died. The successor's `while_fighting.py` counts only while a defender lives. By that count the gap to v1.25 after 90 s stands (0.287 against 0.449 at cap 30, 0.250 against 0.454 at cap 60).

**Where this leaves the three builds on this scene.** Plain Arma walks onto the objective and dies. v1.25 moved almost as freely, took more ground and killed more than master for the same losses, with squads that broke formation and ignored a moved waypoint. Master survives best, obeys its waypoints, fights from cover, and does not close the last distance in the time. None of this has been played.

### Standing and firing

A soldier who stands because he is firing is not stalled. The alarm-strides successor found that about half of a master leader's stall seconds have a shot of his in the last 3 s. The coordinator counted the same for every attacker on the reference panel from the shot events (`tmp/ov/coord_check/stand_fire.py`: fired in the last 3 s first, then an enemy in personal sight, then idle).

| Extra standing on master, as shares of the gap | Cap 30, after 20 s | Cap 30, after 90 s | Cap 60, after 20 s | Cap 60, after 90 s |
| --- | --- | --- | --- | --- |
| Fired in the last 3 s | 59% | 67% | 36% | 18% |
| Enemy in sight, no shot | 8% | 4% | 8% | 4% |
| Idle | 33% | 29% | 56% | 78% |
| Pairs with the idle part higher on master | 7 of 10 | 5 of 10 | 8 of 10 | 7 of 10 |

On every standing sample the split is unsteady: it differs between the caps and the idle part is higher on master in barely more than half the pairs.

**On sustained standing the idle part is solid.** The alarm-strides successor ran the same split with its own reader, `standing.py` on `claude/alarm_strides`, and its figures for every standing sample match the table above. It then restricted the count to stands of four seconds or more:

| Sustained standing, gap as a share of living attacker time (pairs with master higher) | Gap | Fired in the last 3 s | Idle |
| --- | ---: | ---: | ---: |
| Cap 30, after 20 s | +0.107 | +0.059 (9) | +0.042 (10) |
| Cap 60, after 20 s | +0.117 | +0.048 (9) | +0.054 (10) |
| Cap 30, after 90 s | +0.124 | +0.066 (8) | +0.064 (10) |
| Cap 60, after 90 s | +0.125 | +0.035 (8) | +0.081 (9) |

- **About half of master's extra sustained standing at 30, and a third at 60, is soldiers who have just fired.** Master's attackers also fire more overall, standing or not.
- **The idle part is real**: 0.06 to 0.08 of attacker time after 90 s, higher on master in 9 or 10 of 10 pairs at both caps. A follower's own sustained idle time is 0.172 against 0.237 at cap 30 and 0.167 against 0.248 at cap 60.
- **Almost none of the followers standing free on a move order is only watching an enemy.**
- **A cure should aim at the idle part and leave the firing part alone.**
- **Leader stalls of ten seconds or more**, seconds in ten missions, v1.25 and master: at cap 30, firing 140 and 401, idle 54 and 205. At cap 60, firing 214 and 200, idle 78 and 337, and standing more than 25 m ahead of the squad 20 and 217. So at 60 none of the leader's difference is firing: it is idling and waiting ahead of the squad.
- "Fired" is what he was doing, not why he stood. The log cannot say whether he would have moved had he not been shooting.

### `claude/late_stall_origin`

- **Would not sign:** the effect at 60; the 0.04 against 0.40 share as an effect size, since v1.25 has about twice as many such stands per mission (per ten missions the long ones are 3 against 20 at 30 and 12 against 18 at 60); and the split formation as the mark of the recovery routine, since 209 of 720 follower switches to a waypoint plan come within 1.5 s of that follower's own release from cover.
- **The thresholds were checked for power** by resampling the old panels. An arm that behaves exactly like v1.25 passes all three 82% of the time at 30 and 47% at 60. So a miss at 60 alone counts as weak evidence. This was fixed before the run.
- The control arm logs who leads whose formation as well as each command it issues, so the split is read directly.

**The experiment came back, and it answers the question the study was commissioned for.** Master with v1.25's recovery routine restored for every soldier (arm A, local commit `343083a` on `claude/late_stall_legacy_recovery`, never to be merged) against master `c95a855`, ten pairs per cap: `ab1-e1f3d1e1a562` at cap 30 and `ab1-b8560240b10e` at cap 60 in the successor's `tmp/runner`. Same mission digest as the reference panel. No mission starved.

The coordinator's own count, standing share of living attacker samples:

| | Master | Arm A | Arm lower in | v1.25 on the reference panel |
| --- | --- | --- | --- | --- |
| Cap 30, after 20 s | 0.727 | 0.665 | 10 of 10 | 0.651 |
| Cap 30, after 90 s | 0.694 | 0.593 | 10 of 10 | 0.591 |
| Cap 60, after 20 s | 0.724 | 0.689 | 7 of 10 | 0.633 |
| Cap 60, after 90 s | 0.686 | 0.616 | 8 of 10 | 0.571 |

The successor's count on its own thresholds, master and arm:

| | Cap 30 | Cap 60 |
| --- | --- | --- |
| Lagging stands from a walk that last 10 s | 16 of 44 and 6 of 70 | 17 of 63 and 4 of 68 |
| Leader stall seconds per ten missions | 713 and 228, arm lower in 9 of 10 | 450 and 280, arm lower in 5 of 10, a miss |
| Sustained stops | 0.383 and 0.320, 10 of 10 | 0.406 and 0.366, 7 of 10 |
| Free follower time with a destination over 25 m away, after 90 s | 0.18 and 0.37 | 0.19 and 0.39 |
| Leader seconds 50 m ahead of the squad, per mission | 0.3 and 8.2 | 2.6 and 13.0 |

- **Restoring the routine restores v1.25's movement**: all of it after 90 s at cap 30, about two thirds at cap 60. Every bit comes out of free standing. The holds do not move, so v1.25's shorter holds have another cause.
- **It works by breaking up the formation, not by restarting the leader.** Every `doMove` to a leader with men in his formation took all of them out of it in the same frame, 114 of 114 at cap 30 and 115 of 115 at cap 60. The leader stands for the first two or three seconds after the command as long as master's does. What goes is the long tail. Followers then lead themselves for over half their time, with a fifth in the leader's formation, and do not close on him.
- **Commands per mission:** 21 and 20 to leaders, 77 and 64 to followers, hardly any to a man in a hold.
- **The cost is cohesion**, as the alarm-strides probe showed on open ground, and by an earlier study a squad on personal moves no longer follows a waypoint edit.

**What v1.25's pace cost: a moved waypoint.** The successor ran the route-edit scene (`route_edit_24v24`, cap 30, six pairs per arm) and counted living men still planning to the old goal four seconds or more after the waypoint was moved, master and the arm:

| Arm | Master | Arm | Note |
| --- | --- | --- | --- |
| v1.25 itself | 2 of 134 | 111 of 133 | 105 of them still past 30 s. Leaders planning to the new goal in 0.71 against 0.07 of frames |
| Arm A, the routine restored for everyone | 1 of 119 | 36 of 120 | After the edit the routine sent men to the old goal 50 times by `doMove` and 30 by `doFollow` |
| The routine on followers only | 2 of 127 | 10 of 116 | |
| Leader told to follow himself | 1 of 128 | 0 of 126 | |

So v1.25's squads largely ignored a moved waypoint, and the restored routine brings a third of that back. Waypoint obedience is one of the things the maintainer has asked to keep.

**Telling the leader to follow himself does not help** (arm B, leader only, ten pairs per cap). At cap 30 leader stall seconds went from 534 to 740 per ten missions, lower in 3 of 10 pairs. At cap 60 from 612 to 464, lower in 6 of 10, with sustained stops no better. The formation leaders were the same before and after in all 524 issues: the leader still waits for his squad.

**No sign of extra harm from the restored routine.** Hits in the ten seconds after one of its commands, per 100, beside master's soldiers at rest on a move order in the same visible state: leaders 1.7 against 3.1 at cap 30 and 7.0 against 7.2 at cap 60, followers 0.7 against 2.1 and 2.0 against 2.8. The intervals are wide and overlap.

The successor does not recommend the arm as it stands and the coordinator agrees. The next arms separate "the leader gets going" from "the formation breaks": the routine on followers only, then the leader given `doFollow` on himself, then the leader alone given `doMove`. The coordinator asked for fight outcomes, hits after an issue and the waypoint-edit check beside the movement measures.

**Final hand-back at `827c118`, 23 December. The research record is on master**, squashed, because four earlier commits of the branch carried absolute home paths. The coordinator ran the successor's `floor.py` on all four arms at both caps and his own standing-share count agrees to the third decimal.

| Arm against master, ten pairs per cap | Sustained stops, cap 30 | Sustained stops, cap 60 | Leader stall, s a mission, cap 30 | Leader stall, cap 60 |
| --- | --- | --- | --- | --- |
| Master against itself | +0.004 (SE 0.015) | +0.034 (0.019) | −22.6 (15.7), lower in 7 | −31.1 (24.2), lower in 7 |
| Routine for everybody | **−0.063 (0.008), lower in 10** | −0.040 (0.022), lower in 7 | −48.5 (12.9), lower in 9 | −17.0 (12.3), lower in 5 |
| Routine for followers only | −0.010 (0.012) | −0.010 (0.015) | −35.7 (22.6) | +24.5 (10.5) |
| Leader alone given `doMove` | −0.023 (0.016) | −0.006 (0.014) | −33.4 (17.4), lower in 8 | **−60.5 (9.1), lower in 10** |
| Leader alone given `doFollow` | −0.016 (0.023) | +0.023 (0.015) | +20.6 (15.4) | −14.8 (15.1) |

- **Restoring the routine for everybody recovers about 70% of v1.25's advantage at cap 30** (−0.063 of −0.089) **and is unproven at cap 60** (−0.040 of −0.101, the size of the control's own difference).
- **Each half alone is inside the floor.** The effect on the whole attack appears only with the leader and the followers both commanded. The successor's reading, an inference: the routine acts on men who lead themselves, and it is the leader's `doMove` that makes them. Followers planning to the waypoint go from 0.06 to 0.25 of their time with everybody commanded, at 18 and 7 standard errors.
- **The command that gets the leader going is `doMove`.** It throws every man out of his formation in the same frame (229 of 229 commands). Against all sixty of master's missions the leader's stall falls from 72 to 23 s a mission at cap 30 and from 61 to 17 s at cap 60. On pairs alone cap 30 does not clear the floor (8 of 10, 1.9 standard errors). `doFollow` on himself changes nothing in 524 commands.
- **The costs are cohesion and obedience.** With the leader alone commanded he is 50 m or more ahead for 21.6 s a mission against 1.0. Men still planning to the old goal after a moved waypoint: v1.25 111 of 133, everybody 36 of 120, leader `doMove` 24 of 117, followers only 10 of 116, `doFollow` 0 of 126, master 1 or 2.
- **Losses and ground gained are inside the floor for every arm.**
- **No arm is to be merged and no more leader arms are worth building.** `doFollow` is the only version within the charter and it does nothing. The successor sketches one for followers, a single hop to protected ground toward the live waypoint on a leash of about 40 m to the leader. It is not built, and no arm shows it would make a squad stand less.

### `claude/alarm_strides`

- **Would not sign the 10 s pause.** The clock starts at the first maintenance pass that finds the leader free, so he acts 12 to 15 s after stopping. Replayed on master's own stands with every stride assumed to work, stall seconds fall only from 769, 574 and 554 to about 557, 440 and 473, which is inside the same-build error. At 6 s the best case is 261, 163 and 223. The successor is building 6 s. The coordinator asked for the pause to be a setting and for the 10 s arm to be measured beside it if the budget allows.
- **A 25 m leash binds on the longest stands** (best case 391, 242 and 271 s at 6 s). A 50 m leash costs almost nothing.
- **The lenient target rule** is judged a sound reading of whether he is engaged, and no answer to whether it is safe to go. The protection has to come from the quiet period, from Arma stopping him when an enemy appears, and from the leash.
- **The panel came back negative** (`f16d225` against `c95a855`, 6 s pause, 25 m leash, ten pairs per cap, all healthy). Strides are rare: 14 in ten fights at cap 30 and 5 at cap 60. Leader stall seconds per ten missions 626 against 594 at 30 and 502 against 418 at 60, with 5 of 10 and 6 of 10 pairs better. The bar written down beforehand was 25 s less per mission in 8 of 10 pairs, and the result was 3.2 s and 8.4 s. **The successor recommends not shipping it and the coordinator agrees.**
- **Why strides are rare.** First refusal per long stand: he fired in the last 3 s (29 and 26), he is over 25 m ahead of his squad (11 and 9), forced speed (7 and 14), the pause still running (7 and 3), Arma still holds a target (9 and 11). Of a master leader's 51 s and 46 s of stall per mission, only 18 s and 19 s have no shot, no enemy in sight, no close round and no lead, and little of that comes in stretches of 9 s or more. Tuning the pause cannot rescue it.
- **What the mechanism does, kept for reuse.** A stride is a walk of about 35 m against 5 to 8 m for Arma's own next trip. The squad does not go with him: followers gain 5 to 6 m while he gains 20 to 24 m. The leash bounds where a stride starts and not where it ends: three of 19 strides put him 50 m or more ahead within 20 s. No leader was hit in the ten seconds after a stride, on too few strides to rule harm out.
- **The cohesion probe** (open ground, no fire): a re-issued `doMove`, which is what v1.25's routine did, takes the leader about 190 m ahead in 150 s while his squad does no better than untreated. After a stride the followers do come, more slowly than he goes.
- **Handed back at `b7fd837`, pushed, as a negative result.** Full suite with the Headless Client: 92 of 93, no script errors, `test_hc_locality` passed. Its guard tests pass 10 of 10 and 5 of 5 in repeats. Defenders alive at the end rose from 0.12 to 0.20 at cap 60, which crosses a cost limit the successor had written down beforehand. It reads that as spread, since five strides cannot do it, and reports it against the build all the same. The setting is on by default on the branch and the readme and changelog are untouched, because nothing is proposed. A known limit stays: a mission's `AUTOCOMBAT` lock set inside the quarter-second moment is lifted with bCombat's.
- **`AUTOCOMBAT` ownership, by reading:** no exit loses the restore. Two limits: a mission lock set during the one-second moment is lifted with bCombat's, and a stride that gets no path is retried without bound. The coordinator asked for both to be fixed if the fix is small.
- **"No more hits after a stride" has little power**: master shows two hits in 110 long stands.

### A fault on master found on the way: a soldier can lose skill for good

The alarm-strides suite failed `test_suppression_fsm` once, with a soldier's aiming accuracy at 0.259 where 0.5 was expected. The successor traced it to code that is on master and on v1.25, not to its branch. Its statements, with the coordinator's reading of the code beside them.

- **The rule, read by the coordinator** in `bcombat_fnc_suppression_apply_skills` (`addons/main/lib/suppression.sqf`): if a soldier's aiming accuracy or spotting distance differs from bCombat's own last write, bCombat takes the difference for a change the mission made and keeps the current value as his normal skill. The rule came in with `a3f2010` on 6 December, so that a mission's skill changes survive.
- **The fault, measured by the successor:** in the frame after a `setSkill`, a call made from a scheduled script still reads the skill as it was before that write. So the soldier's own lowered, suppressed skill is taken for a new normal. Calls from a frame handler never showed it (0 of 320). The maintenance pass is the one scheduled caller (read in code, the fight's count did not record the caller).
- **In a real fight** (the 24 against 24 scene, one mirrored pair, cap 30, every call counted): 8 and 6 losses per mission on master, 1 and 3 on v1.25. All 18 came exactly one frame after a write. One to three living soldiers at a time carried a lowered normal skill, from 0.5 down to between 0.14 and 0.48, and some lost it two or three times over.
- **Why it matters.** The charter forbids changing a soldier's skills. This changes them for the rest of the mission, in aiming and in spotting distance, for several soldiers a fight, more on master than on v1.25. It is on both sides of every comparison of this round, so no verdict above depends on it. It may bear on the things master does worse in fights, such as blind stationary time and hits: nobody has measured that.
- **The same rule is the one the framework study flagged** for ACE's flashbang, whose skill arithmetic it can turn into a permanent loss (`claude/framework_compatibility`).
- **Not fixed.** The successor suggests ignoring a difference for a frame or two after bCombat's own write. The instrument is `tmp/as/skillprobe.patch` in its worktree and the count is `tmp/as/skillfight.log`. `test_suppression_fsm` failed 1 of 20 alone on the branch and 0 of 20 on the base, and once in a log of 16 December.

**The coordinator recommends a fix on its own branch, with a test that fails on master every time, then a panel of master against the fix** to see what the loss was costing in fights. Put to the maintainer on 23 December.

### `claude/harness_speed`

- **Would not sign:** that the make-up of the gap does not survive at 60 (p = 0.09 by a post hoc permutation test across a harness change); the written shard plan's 2.2 times as a result (one run per arm, and the faster run failed three tests); the explanation of those three failures; and 60 as the baseline for decisions yet, since the same-build spread at 60 is known for the panel only.
- **Errors found:** the report's timing table gives the client shard 20 tests where it ran 8.

**Final hand-back at `dc89e17`, 23 December, not yet reviewed by the coordinator.** Tools and documents only. It merges into master `a6e1bad` without conflict and leaves the mod's PBO digest unchanged. It changes the mission digest, for the corrected lowest-frame-rate reading. The successor's statements:

- **Benchmark frame rate: 60.** A quarter more CPU per server and no more time or memory. No conclusion changed between 30 and 60. The first round's claim that the late leader stall fades at 60 was wrong.
- **Queue widths stay.** The scheduler keeps free the smaller of a fifth of memory and 8 GiB, which allows 31 servers here against 27.
- **The written shard plan is ready to become the default for a full run with a Headless Client**: about 166 s against 336 s when fifteen processes fit, after moving `test_hc_long_strides` late in its shard. Five runs on the corrected order are few. It did not switch the default.
- **No arm asymmetry** in same-build runs, and ten pairs give ±0.035 on sustained stops. Ten pairs are too few for the leader measures.
- **Only 22 of 46 full runs were clean.** `test_attack_cover` and `test_hc_locality` cause half the failures.

To do: the coordinator's review and trial merge, then the maintainer's decision. It has since been merged, squashed, in `9525eec`. After a merge the first series needs a fresh same-build control.

### `claude/route_planner_agent`

- **Three errors in the record, none changing the direction:** the stalls are 8 of 170 in one town and 2 of 171 in the other; the cap refused no route; and a code comment joins the figures of two routes.
- **Would not sign the benchmark as evidence that the cap is harmless**, because its routes have four or five points and never reach the cap. The successor is adding a test that reaches it.
- **Handed back with two branches, both pushed**: `claude/route_shorten_cap` at `7435f69`, cut from master `39c1998`, and `claude/route_planner_agent` at `a2c5ee9`. They merge with each other and with master without conflict.
- **The planning helper teaches an enemy nothing.** The rebuilt probe ran 1,024 trials at 61 to 63 frames a second, 128 per arm, with the helper made on a Headless Client and the enemy on the server, and no trial had an invalid scene. With the helper on the prone soldier's spot the enemy aimed at the spot, targeted or fired in 0 of 128, and never came to know the soldier. With a real man standing there as the positive control he aimed and targeted in 120 of 128. Only an empty entry in the enemy's targets outlasts the helper, for about a second. **The coordinator reran the successor's reader on its raw rows and the counts reproduce.**
- **`knowsAbout` 4 was never sight**: the enemy reads 4 for a sandbag fence and for a helper behind a concrete wall too.
- **The successor recommends the helper for every soldier, after a playtest**: a hosted fight round walls with Zeus and ACE, Keep Moving Under Fire on, and a **Civilian present** trigger over the fight. It has gone wrong if the trigger fires, the RPT names `VirtualMan_F` in an error, Zeus flickers beside running soldiers or ACE Headless moves groups more often. Choosing the helper by which machine owns the soldier would keep the false trigger for every soldier on a Headless Client, so it advises against that.
- **What the helper costs:** one object made and deleted on every machine per planned run, 0.7 to 1.2 per soldier-minute of fighting. ACE's start-up code for soldiers runs for him. With Auto Add Objects on in ACE or Zeus Enhanced, off by default, Zeus lists him briefly if the server owns the soldier and an empty entry stays. A handler of that pattern missed a helper who answered at once (0 of 35) and caught one kept for his full life (15 of 15). Full suite on the branch 88 of 91, with the three failures (`test_attack_cover`, `test_hc_locality`, `test_halt_position`) also failing at the same rates on master's mod.
- **The cap** (`claude/route_shorten_cap`): shortening a long town route could stall the machine running the AI for 20 to 88 ms. It now stops after 32 lane checks and keeps the rest of Arma's route. 165 of 187 town routes come out identical and the others at most 3.2 m longer. 24 paired walks along routes that exceed the cap reached cover in the same 8 runs, in 14.4 s against 14.3 s, with the longest call 4 ms against 83 ms. Full suite at `3232853` 91 of 91. The benchmark is level within its same-build control.
- **The coordinator's review of the cap.** Read the change: one constant and a counter in `bcombat_fnc_route_shorten`, 11 lines in `lib/route.sqf`, one sentence added to the Keep Moving Under Fire description, a changelog line, and a test case that checks the bound, both ends kept and every leg either the engine's own or found clear. A trial merge into master in `tmp/ov/merge_cap`: no conflict, `git diff --check` clean, `hemtt check`, the build and the self-test pass. **The full suite on that merge** (`--hc -j 4`, 19:12): 90 of 91, zero script errors, `test_hc_locality` passed. The one failure was `test_attack_cover`, check K2, the test known to fail by turns on master. Repeated alone in eight fresh missions a side: it passed 4 of 8 on the merge and 5 of 8 on master, failing the same K1 and K2 checks on both. So the failure is the test's, and it now fails nearer one mission in two or three than one in five when eight run at once. **Recommended to the maintainer for merge on 23 December.** **Merged on 24 December in `10a1af5`** with his approval. A plain merge would have put the changelog line into the released v1.29 section, since the branch was cut before the release, so it was moved to Unreleased. On merged master `hemtt check`, the build and the self-test pass, and `test_steady_travel`, `test_cover_route`, `test_c3_direct_hop` and `test_skill_baseline` passed 4 of 4 with no script errors.
- **The unrun probe could not have answered its question as written**: the soldier is created upright in the enemy's view, one enemy serves every arm, the enemy already faces the spot, and nothing shows the scene can detect a leak. The successor is rebuilding it with a fresh enemy per trial, a positive control and an agent out of sight, and is adding one possible remedy: hiding the agent on each machine as it is created.

### `claude/teamfight_harness`

- The headline rows reproduce: sustained stops 0.29 against 0.39 in 10 of 10 pairs, the same-build control at +0.00, leader stalls 17 (232 s) against 40 (769 s). Both builds ran the same mission digest and the unit is the mission pair throughout.
- **Would not sign "leaders carry it"**, nor "the extra stillness is late, on a move order without a task" as a summary of the +0.10, nor either at 60. See above.
- **`fpsmin` is settled as a harness artefact.** The engine reports the longest of its last 16 frames and the harness first reads it 0.5 s after the start. At 30 frames a second that is 15 or 16 frames, so the reading either just includes the mission's loading frame (about 4) or just misses it (about 17). At 60 it misses it. A value near 4 with normal `fps` and `ratiomin` means nothing. The harness-speed successor was asked to make the harness skip the first second and report the longest frame in milliseconds with its time.
- **Merge readiness so far.** The observer's timer is opt-in: one new calibration scenario installs it. The trial merge with master `39c1998` has no conflicts and changes nothing under `addons/`. An ordinary `ab` run gives the same plan, mod, PBO and server configuration digests on master and on the merge. The mission digest differs, because the mission folder gains five benchmark files. `hemtt check`, the build, the self-test and both tool test files pass. **The full suite on the merge failed**: 89 passed, 2 failed, zero script errors, `test_hc_locality` passed. The two are `test_initiative` and `test_c3_hop_guards`, both of which have failed at a low rate on master before. The successor is repeating each alone on the base and on the merge.
- **With `claude/harness_speed`:** no conflicts, and the same tree in either order. This branch goes in first, because that one already contains most of it.
- **The two suite failures are not the merge's.** Alone on sixteen fresh servers a side, `test_initiative` passes 12 of 16 on master and 14 of 16 on the merge (the successor first reported the two counts the wrong way round), always failing the same check, and `test_c3_hop_guards` passes 16 of 16 on both. Mod and test files are identical on the two sides. `test_initiative` is unreliable on master and needs its own fix.
- **v1.25 against master with the real leader and the plan logged** (new observer, ten pairs per cap, `ab1-ddcb1da8c53e` and `ab1-c2d2978bc8f4` in the successor's `tmp/runner_new`): sustained stops 0.360 against 0.493 at cap 30 and 0.337 against 0.502 at cap 60, 9 of 10 and 10 of 10. Leaders are 12% and 17% of the gap. **A living follower after 90 s is on a plan of his own for 0.56 of his time on v1.25 and 0.23 and 0.18 on master, and on a formation plan for 0.39 and 0.40 against 0.67 and 0.71.** The knock-on from the leader is nil. Leader stalls are weaker at cap 60 on this panel (6 of 10 pairs). Over the three panels at 60 they are higher on master in 19 of 26 pairs.
- **The holds are longer under the same plan, not because of the plan.** Mean hold 9.7 s against 14.9 s at cap 30 and 9.5 s against 16.3 s at cap 60, of which about one second comes from more holds starting under a formation plan. On v1.25 its 25 m limit on the distance to the leader released 27 of 78 and 26 of 84 formation holds. Master's limit is 80 m and almost none are. **The first suspect is `990c240`** (v1.27.1), which raised it. That is from counting. The coordinator asked for a control arm with only that value changed back.

**The coordinator's merge review, at `1616093`.** A trial merge into master `39c1998` in `tmp/ov/merge_tf`: no conflict, no line changed under `addons/` or the mission's `tests/`. `hemtt check`, the self-test, `test_teamfight_tools.py` (9, one skipped) and `test_analyze_benchmarks.py` (55) pass. The observer's only assignment to a `bcombat_fnc_` name is the cover-search timer behind `timeSearches`, default false. It issues no order and never calls `reveal`. The benchmark scripts set and restore four bCombat settings, as other benchmarks do. **One blocker: the baseline report on the branch still answered "carried by squad leaders" and "a fix has to act on that leader".** The successor rewrote its answer, limits and implication, kept the older counts with dated notes, and removed the original host's network name and the absolute home paths.

**Re-read at `64f4001` and recommended to the maintainer for merge on 23 December.** The trial merge was repeated at that tip: no conflict, no line under `addons/`, the mission's `tests/`, the workpad, the roadmap, the readme or the changelog, `git diff --check` clean, and the same checks pass. 40 files, 8,835 lines added, all under `tools/` and `docs/`. `claude/harness_speed` follows when its own work is done. The mission digest then changes a second time on master, for its `fpsmin` correction, which is a smaller cost than holding a finished branch.

**The tip moved to `ca8942d` after the recommendation**, with one addition to the report and nothing else: 17 lines, `git diff --check` clean, still merges cleanly. The recommendation now names that tip.

**Master also takes less ground and kills fewer defenders, with the same losses.** The successor's count over the five ten-pair panels of v1.25 against master, not recounted by the coordinator:

| v1.25 and master | First study, 30 | Reference, 30 | Rerun, 30 | Reference, 60 | Rerun, 60 |
| --- | --- | --- | --- | --- | --- |
| Ground gained toward the objective, m | 81 and 67 | 76 and 65 | 85 and 53 | 89 and 72 | 99 and 56 |
| Defenders alive at the end | 0.09 and 0.18 | 0.17 and 0.16 | 0.15 and 0.20 | 0.09 and 0.16 | 0.07 and 0.20 |
| Attackers alive at the end | 0.86 and 0.85 | 0.79 and 0.82 | 0.78 and 0.80 | 0.83 and 0.82 | 0.91 and 0.79 |

Master gains 11 to 42 m less in 38 of 50 pairs, where the same-build control moved by 3 m. More defenders survive on master in four of the five panels. Attackers' losses show no consistent difference. With v1.25's recovery put back on master the ground gained goes from 64 to 81 m at cap 30 (7 of 10 pairs) and from 65 to 70 m at cap 60, which is not a clear gain. These differences come with the extra stillness. Nothing shows that they follow from it. **So the gap is not only a matter of looks: on this scene v1.25's assault gets further and kills more for the same losses.**

The 25 m control arm is built: `claude/hold_limit_25` at `c2518ba`, one value changed on master, local only, with what counts as confirmed or refuted written in its commit message before any run. It waits behind plain Arma.

**Why the 80 m limit exists.** The maintainer asked for it in v1.27.1, because men reached shelter and gave it up at once when they were already too far from the leader. On v1.25 the 25 m limit ended 16% to 20% of all follower holds, most of them on arrival. Going back would bring that back, so the control arm is an instrument and not a proposal.

**Final hand-back at `81bfa9a`, 20:05 on 23 December. Merge recommended to the maintainer at this tip.** **Merged since in `f1ae7de`.** Since `dc10455` the branch gained the 25 m panel's reading, a same-build floor for every measure in its report, a reader for that (`paired_floor.py`) and a "Reading a panel" section in `tools/AGENTS.md` that asks for a same-build control first. The coordinator's review:

- **The whole branch against master `736799c`:** 42 files, 9,201 lines added, none under `addons/`, `git diff --check` clean, no conflict. No home path, network name or address in the added lines. The host's short name appears, as it already does in twelve files on master.
- **Trial merge `f020ce0` in `tmp/ov/merge_tf`:** `hemtt check`, the build and the self-test pass. `test_teamfight_tools.py` 9 (one skipped for want of Node) and `test_analyze_benchmarks.py` 55 pass. **The full suite with a Headless Client passed 91 of 91, with zero script errors and `test_hc_locality` passed** (`tmp/ov/merge_tf_suite.log`). The two tests that failed on the successor's earlier run passed here, as their repeats predicted.
- **`claude/harness_speed` follows it.** Its merge request is to be written against a master that has this tip.

**The successor withdrew three of its own statements against the floor:** the recovery routine as "about half" of the late gap at 60 frames a second (−0.064 at 1.6 standard errors; at 30 it stands, 0.438 to 0.308 in 10 of 10 pairs), the 53% and 28% split of who is shooting while he stands, and plain Arma's leaders stalling 1.6 times as much at 60. What clears the floor at both caps on both v1.25 panels: sustained stops in both windows, longer holds, held seconds without fire, and followers' destinations being near.

### The hold limit back at 25 m: keep 80 m

Master against master with only the limit changed (`claude/hold_limit_25` at `c2518ba`, one line under `addons/`, local, never to be merged), ten pairs per cap: `ab1-ae013d18e4f8` at 30 and `ab1-161b3ff97716` at 60, in the successor's `tmp/runner_new`. The successor's reading, and the coordinator's recount from the observer's ownership events (`tmp/ov/coord_check/hold_events.py`, all attackers) beside it:

| Master to the 25 m limit | Cap 30 | Cap 60 |
| --- | --- | --- |
| Mean hold, successor (followers) | 15.1 to 10.7 s | 17.3 to 10.8 s |
| Mean hold, coordinator (all attackers) | 14.2 to 10.6 s | 16.3 to 10.6 s |
| Holds the limit ended, successor | 0 to 46% | 0 to 48% |
| Holds released as "anchor too far", coordinator | 0 to 38%, lasting 3.8 s | 0 to 40%, lasting 4.5 s |
| Holds over within a second, successor and coordinator | 0 to 30%, 1 to 25% | 2 to 30%, 3 to 25% |
| Mean of the other holds, successor | 15.1 to 16.7 s | 17.3 to 16.6 s |
| Share of living attackers standing still after 20 s, coordinator | −0.013, 4 of 10 pairs higher | −0.002, 6 of 10 |

- **The limit sets the mean and changes nothing else.** It ends nearly half the holds, most of them on arrival, and the rest last as long as before. Standing is inside the floor, and so are losses and ground.
- **So `990c240` is not why master stands more.** Ending a hold early gives the man nowhere to go: the successor counts him back in cover within ten seconds in 0.46 and 0.49 of cases, against 0.21 and 0.26. The 80 m limit stays.

### What ends a hold

The coordinator's count of why followers' holds are released, from the same ownership events (`tmp/ov/coord_check/hold_reasons_followers.py`; a follower is an attacker who did not start as squad leader). Each cell is the share of holds and how long they lasted.

| Panel | Arm | Holds, mean | Threat lost | Order resumed | Anchor too far | Max hold reached |
| --- | --- | --- | --- | --- | --- | --- |
| Reference, cap 30 | v1.25 | 217, 11.0 s | 36%, 10.7 s | **22%, 7.7 s** | 21%, 3.9 s | 14%, 25.7 s |
| Reference, cap 30 | master | 255, 16.0 s | 69%, 13.5 s | 5%, 6.3 s | 1% | 15%, 33.6 s |
| Reference, cap 60 | v1.25 | 203, 8.6 s | 40%, 9.2 s | **29%, 6.9 s** | 18%, 3.0 s | 9%, 22.1 s |
| Reference, cap 60 | master | 234, 15.4 s | 68%, 12.4 s | 3%, 6.2 s | 0 | 18%, 31.2 s |
| Same build, cap 30 | master twice | 217 and 240, 14.1 and 15.1 s | 72% and 65% | 4% and 4% | 0 | 11% and 14% |
| Same build, cap 60 | master twice | 222 and 281, 15.0 and 15.4 s | 69% and 64% | 5% and 5% | 0 | 13% and 16% |
| Old routine restored, cap 30 | master to restored | 14.9 to 12.1 s | 71% to 68% | **4% to 14%** | 0 | 13% to 8% |
| Old routine restored, cap 60 | master to restored | 15.1 to 15.0 s | 64% to 55% | **6% to 15%** | 0 | 14% to 21% |
| 25 m limit, cap 30 | master to limit | 15.2 to 10.7 s | 67% to 28% | 4% to 5% | 0 to 47%, 3.8 s | 16% to 12% |
| 25 m limit, cap 60 | master to limit | 17.4 to 10.6 s | 62% to 26% | 4% to 7% | 0 to 49%, 4.5 s | 21% to 10% |

- **"Order resumed" is the difference the limit does not explain.** `bcombat_fnc_cover_exit_reason` gives that answer to a soldier who has been left alone by fire for the quiet window, has no formation leader to return to and has an ordered move to resume. It ignores whether he still perceives a threat. The rule is the same in v1.25 and master.
- **On master almost only leaders qualify.** A follower in formation leaves his hold when he perceives no fresh threat (two thirds of holds, after 12 to 14 s), at the time cap (after 31 to 34 s), or when his leader has gained 5 m, which is rare.
- **On v1.25 a quarter of the followers' holds end that way, after about 7 s.** Those are the followers the recovery routine's re-issued move had taken out of the formation. With the routine restored on master the share triples at both caps. **The late-stall successor checked this and corrected the coordinator:** its own count agrees (10 of 268 to 39 of 272 at cap 30, 15 of 252 to 30 of 231 at cap 60, most of them men who led themselves when the cover move began), but the route accounts for only 0.6 of the 2.8 s by which the mean hold falls at cap 30, that fall is itself 2.5 standard errors in 6 of 10 pairs, and at cap 60 the mean does not move. So the route is real and the restored routine is not shown to shorten holds.
- **On v1.25 itself the two early endings make up most of the difference by arithmetic.** If its holds ended by the limit (21%, 3.9 s) and by a resumed order (22%, 7.7 s) had lasted as long as master's average hold, its mean at cap 30 would be 15.4 s against master's 16.0 s: about 2.5 s from the limit and 1.8 s from the resumed order. That is composition, not an experiment.
- **The 25 m panel shows that a shorter hold alone moves nobody.** What moved v1.25's attack was where the released man went: toward the squad's waypoint on a plan of his own, for 0.56 of his time after 90 s against 0.23 and 0.18 on master.
- **This sharpens the question for the maintainer.** Under master's rule a follower who is no longer being shot at stays in cover while he remembers the enemy and his leader has not advanced. That is the stillness the maintainer described: static after taking cover, without incoming fire. The rule is deliberate, because his formation slot is the open ground he left. A change would have to give him somewhere better to go than his slot, and two attempts at that (`claude/advance_under_contact`, `claude/cover_ahead`) found little cover ahead to choose.
- **Still open:** "threat lost" comes 3 s sooner on v1.25 and its time cap about 9 s sooner. Not looked at.
- **Hold counts do not lean to an arm.** Over 34 same-build pairs the number of holds is higher on the second arm in 16, and by launch order in 16 (`tmp/ov/coord_check/hold_lean.py`). The successor's worry about a lean rested on the mean, which a few pairs pull.
