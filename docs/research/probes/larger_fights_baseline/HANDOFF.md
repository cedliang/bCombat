# Handoff: teamfight harness review and the larger-fights baseline

Written 23 December 2026, 16:10–16:40, before the host's memory upgrade. Report: [larger_fights_baseline.md](../../larger_fights_baseline.md). Harness review: [teamfight_benchmarks.md](../../../plans/teamfight_benchmarks.md#integration-on-current-master-and-merge-review). Replay kit and readers: [README.md](README.md).

## Where it stands

- **Question 1, the harness.** Is the teamfight harness (`bcfa7f0`), re-applied on master, ready to merge? **Yes, after the small fixes on this branch.** One decision first: the observer's only write into the mod is a pass-through timer on `bcombat_fnc_cover_evaluate`. Fairly sure; reviewed in full, and ordinary runs were shown unaffected.
- **Question 2, the baseline.** Does master `c95a855` still stand still more than v1.25 `527e4d9` in a 24 v 24 assault? **Yes:** +0.10 in sustained stops in 10 of 10 pairs, late in the fight, leaders first, on MOVE with no task, under Arma's alarm. It was already there on `5f6d839`. Sure of the direction at 30 fps on this one scene.
- **Question 3, the prototypes.** Does `claude/advance_under_contact` `707a734` reach the late stall? **(a), it rarely acts:** 19 bounds in 10 fights, 6 of 36 leader stalls ended by one, no late row beyond the same-build spread. Fairly sure on 10 pairs from a shared machine. The formation-refresh control `5e0656f` acts on 6 pairs: sustained stops 0.40 → 0.36 (5/0/1, twice the same-build spread), through followers. Its leaders stood on MOVE more late in the fight (4 of 5). Descriptive, shared machine.

## Results

| Claim | Evidence | Frame rate | Trust |
| --- | --- | --- | --- |
| Sustained stops 0.29 (v1.25) vs 0.39 (master), +0.08..+0.12, 10/10 pairs | `ab1-f6a503c2a9af` (10 pairs), `python3 tools/teamfight_analysis.py <run>`, `aSustStp` | 30.1 fps, `fpsmin` 14.9–17.9 | Clean, machine alone |
| Same-build spread ±0.02 (+0.00, 6/1/3) | `ab1-56e41edb9bf2` (10 pairs) | as above | Clean |
| Extra stillness late: ≤6 defenders still 0.68 vs 0.56 (8/8), MOVE no task 0.57 vs 0.46 | `recount.py ab1-f6a503c2a9af`, pooled attacker samples after 20 s; per-pair table | as above | Clean |
| Early extra stillness is cover holds (0.30 vs 0.15, 13+ defenders) | same | as above | Clean |
| Leaders carry it: leader stall episodes ≥10 s 40 (769 s) vs 17 (232 s), 10/10 by seconds | `recount.py`; episode = lowest living uid of squad, still <0.3 m/s, task 0, destination >25 m | as above | Clean; the leader is inferred from uid, not logged |
| Still leader: not suppressed more than walking, knows an enemy, mostly no sighting, screened, ahead of squad | `leader_profile.py` on 46 master missions vs v1.25 side | as above | Descriptive; "waiting for the squad" is an inference |
| Gap predates this week: `5f6d839` 0.39 vs master 0.41 (8/10, −0.01..+0.04) | `ab1-c5369f37c142` (10 pairs) | 30.1, `fpsmin` 16.1–17.9 | Clean |
| Arma's alarm up 4–11 s in, never lapses (0 in 192 squad-fights), up through every stall | `BTF_SQBEH`, runs `cde2…`, `c536…`; `recount.py` squad section, `tmp/analysis/episodes_alarm.py` | 30.1 | Clean; v1.25's alarm not logged |
| Hand-back `28bd50b` never acted (0 of 36 squad-fights) | `ab1-cde2b6ef98fa` (6 pairs) | 30.1 | Clean, 6 pairs |
| Advance prototype: 19 bounds / 10 fights, 9 attacking leaders (0/4/5 by 13+/7–12/≤6 defenders), 6 of 36 leader stalls ended by one | `ab1-cfaf130d8e2b` (10 pairs); `python3 -I bounds.py <run> --list late` | 30.1 mean, `ratiomin` 0.90–0.93, `fpsmin` ~4 in 10 of 20 | Shared machine |
| Prototype late rows within spread: stalls 37 (610 s) vs 36 (533 s), 5/0/5; stops 0.39/0.38, 7/1/2 | `recount.py ab1-cfaf130d8e2b` | as above | Shared machine |
| Prototype costs: blind stationary +0.03 (8/10), rounds from protected positions −1.9 (8/10); losses, defenders alive, exposure unchanged | `teamfight_analysis.py ab1-cfaf130d8e2b` | as above | Shared machine; may be chance |
| A bound: leader runs ~24 m forward in ~10 s, lands screened, unhit, ends ~20 m further ahead of squad, stands again; gap persists 20 s | `bounds.py --list late`; 9 leader bounds | as above | Small n (9) |
| Formation-refresh control `5e0656f`: sustained stops 0.40 → 0.36 (−0.07..−0.01, 5/0/1); late standing −0.06 (5/0/0 of 5); gain +17 m (2/0/4); leaders on MOVE with no task late +0.07 (1/0/4 of 5), after 90 s +0.09 (1/0/5); stalls 17 (326 s) vs 23 (362 s) | `ab1-6011643155d6` (6 pairs); `teamfight_analysis.py`, `recount.py` | 30.1 mean, `ratiomin` 0.91–0.93, `fpsmin` ~4 in 6 of 12 | Shared machine, 6 pairs, descriptive |

## Dead ends

- **`analyze_benchmarks.py --noise`** cannot use the A/A from before the harness as noise for runs after it. The mission digest changed, so the analyzer refuses, as designed.
- **A second v1.25 panel with the squad line** was considered and not run, to spare the queue. v1.25's alarm state is therefore unmeasured.
- **Node** is not on the host. The replay controller test is skipped; `controller_in_chromium.py` runs the same assertions in the flaresolverr image's Chromium instead.
- **Why the prototype bounds so rarely** is not answerable from these logs. Its searches and offers log only at bCombat debug level 30. I did not turn debug on, because that changes the mission for both builds.

## What cost me time

- **`ab` aborts if the checkout changes during preparation.** It records the revision and dirty state, and an untracked file counts. Run panels from a separate detached checkout. `tmp/runner` (at `6f3fa60`) is that checkout.
- **`--repeat` starts every copy at once**, whatever `-j` says.
- **The queue wrapper.** Before 14:50, `big` was exclusive and `flock` waiters have no order, so a wait could take two hours. A background command's 2-hour limit counts queue time, so I restarted a waiter twice, only while it was still waiting. After 14:50 a 24 v 24 panel is `heavy` and shares the machine.
- **zsh `$V:head` is a history modifier** (`:h`). Write `"${V}:head"`.
- **Observer frames are every ~1.25 s, not 1 s,** at 30 fps (eight `sleep 0.125` steps). About one second in five has no frame; durations are nominal.
- **The observer already logs every owner-log entry** as `BTF_EVT … "own"` with the trigger. Count bounds or any cover trigger from those; no observer change is needed.
- **Harness `fpsmin` (`diag_fpsMin`)** is 15–18 in these fights even with the machine alone. On the shared machine it dropped to ~4 in half the missions, while the observer's own frame-time histogram showed no frame over 85 ms. The two disagree. I did not resolve which one is right.

## Runs

Finished and usable, all under `/home/ced/Projects/bCombat/.claude/worktrees/agent-a35d4d84388214fc2/`. Leave them in place: other agents read them.

| Run id | Path | What | Pairs | Seed | Machine |
| --- | --- | --- | ---: | --- | --- |
| `ab1-f6a503c2a9af` | `.hemttout/test/ab/` | v1.25 `527e4d9` vs master `c95a855` | 10 | 20261223 | alone |
| `ab1-56e41edb9bf2` | `.hemttout/test/ab/` | master vs master | 10 | 20261224 | alone |
| `ab1-828d41c0dab7` | `.hemttout/test/ab/` | standard `bench_steady_travel`, `c1302e7` vs branch working tree | — | — | alone |
| `ab1-efe7a4f473e2` | `tmp/base_c1302e7/.hemttout/test/ab/` | the same, from a `c1302e7` checkout | — | — | alone |
| `ab1-cde2b6ef98fa` | `tmp/runner/.hemttout/test/ab/` | master vs hand-back `28bd50b` | 6 | 20261225 | alone |
| `ab1-c5369f37c142` | `tmp/runner/.hemttout/test/ab/` | `5f6d839` vs master | 10 | 20261226 | alone |
| `ab1-cfaf130d8e2b` | `tmp/runner/.hemttout/test/ab/` | master vs advance under contact `707a734` | 10 | 20261227 | shared (heavy) |
| `ab1-6011643155d6` | `tmp/runner/.hemttout/test/ab/` | master vs formation-refresh control `5e0656f` | 6 | 20261228 | shared (heavy) |

Each panel ran from `tmp/runner` as one `heavy` run (13–15 min for 10 pairs, ~8–10 min for 6):

```sh
cd tmp/runner   # detached checkout of 6f3fa60; same mission as the runs above
SC=broken_ground_24v24_w,broken_ground_24v24_e
/home/ced/Projects/bCombat/tmp/overnight/arma_run.sh heavy \
  python3 tools/run_tests.py ab --base <base> --head <head> -k bench_teamfight --scenario $SC \
  --repeat 5 -j 4 --fresh-missions --randomize-order --order-seed <seed>
```

Planned and never run:

- **A second panel of the prototype, on an upgraded, unshared machine.** `heavy`, ~15 min: `--base c95a855 --head 707a734 --repeat 5 --order-seed 20261229`. Worth it only if the `fpsmin` question matters for the reading.
- **Ten pairs of the formation-refresh control on an unshared machine.** `heavy`, ~15 min: `--base c95a855 --head 5e0656f --repeat 5 --order-seed 20261230`. See the remaining plan, step 4.
- **A debug probe of why the prototype rarely bounds.** Turn on bCombat debug level 30 in the bench for both builds, one repeat (`heavy`, ~8 min), then grep `advance search` and `advance offer`: how many searches found no screened slot, how many offers lost the comparison.

## The remaining plan

1. **Check the headline numbers against the raw runs**, using the commands in the report's Reproduction section.
2. **Reconcile two results from elsewhere** (the coordinator's note; both open):
   - At 60 fps the overall gap to v1.25 held in 6 of 6 pairs, but the leader-stall measure separated the builds in only 2 of 5. The 30 fps panel's `fpsmin` was 15.6–17.5. If leader stalls are frame-rate sensitive, then this report's "leaders first" is a 30 fps result. Rerun `recount.py` on the 60 fps run, and compare leader still-on-MOVE-no-task with ≤6 defenders, and episodes, per pair, before relying on the leader claim.
   - A static study on `claude/late_stall_origin` attributes v1.25's shorter stands to its recovery routine re-issuing the leader's move every three seconds. That fits what this panel shows: v1.25's leaders stand less, its stands are shorter, and the alarm doesn't differ. If true, the decisive test is a panel of master plus a re-issued leader move (or the old recovery on leaders only) against master. Expect the leader-stall seconds to fall toward v1.25's 232 s per ten missions.
3. **On the prototype.** It acts too rarely here to judge its effect. If the debug probe shows that most searches find no screened slot, the lane or screening rule is the limit, not the trigger. If most offers lose, the comparison's values are the limit.
4. **On the formation-refresh control.** Six pairs suggest it moves the squad and not the stalled leader. Run ten pairs on an unshared machine: `heavy`, ~15 min, `--base c95a855 --head 5e0656f --repeat 5 --order-seed 20261230`. If sustained stops still fall by ≥0.03 in ≥8 of 10 while leader rows rise, then it is a follower fix. Pair it with something aimed at the leader (the re-issued leader move from `claude/late_stall_origin`), and test both together against master. If the drop shrinks to within ±0.02, then drop it.

## Where I would doubt this work

- **"Leaders carry it"** rests on the lowest living uid standing in for the leader, and on a 30 fps panel. The 60 fps result above already weakens the leader-stall measure. Check: log the real leader (`leader group`) in the observer, and rerun the recount at 60 fps.
- **"The still leader is waiting for its squad"** is an inference from position, screening and suppression. Moving leaders are as often ahead. Check: watch the replay of `ab1-f6a503c2a9af` `head-s10.log` A1 from 115 s, and a few late stalls.
- **The prototype's two cost measures** (blind stationary, rounds from protected positions) might be chance among ~40 measures, from a shared machine. Check: the second unshared panel above.

## State

- Branch `claude/teamfight_harness`, from `c1302e7`, pushed to origin. Its tip is the commit that added this line, the one after `1ac9894`. Nothing changed under `addons/`, `docs/workpad/` or the roadmap.
- Worktree `/home/ced/Projects/bCombat/.claude/worktrees/agent-a35d4d84388214fc2`. Inside it are two registered detached git worktrees, `tmp/runner` (`6f3fa60`) and `tmp/base_c1302e7` (`c1302e7`), holding raw runs. Remove them only with `git worktree remove`, after the runs are no longer read.
- Committed readers in this folder: `recount.py`, `bounds.py`, `leader_profile.py`, `episodes_alarm.py` (alarm through leader stalls: `python3 -I episodes_alarm.py RUN_DIR base|head`), `perf.py` (harness `PERF` line per mission: `python3 -I perf.py RUN_DIR [--each]`), `controller_in_chromium.py`.
- Scratch, ignored by Git: `tmp/analysis/` (reader outputs `*_recount.txt`, `*.md`, `*_bounds.txt`, `*_alarm.txt`; `pairtable.py`, `analyze_run.sh`), `tmp/drafts/`, `tmp/runs/` (run scripts and console logs, e.g. `b3_advance.log`, `b4_refresh.log`).
