# Handoff: teamfight harness review and the larger-fights baseline

Written 23 December 2026, 16:10–16:40, before the host's memory upgrade. Brought up to date that evening by the successor. Paths are relative to the main checkout unless they start with `tmp/`. Report: [larger_fights_baseline.md](../../larger_fights_baseline.md). Harness review: [teamfight_benchmarks.md](../../../plans/teamfight_benchmarks.md#integration-on-current-master-and-merge-review). Replay kit and readers: [README.md](README.md).

## Where it stands

- **Question 1, the harness.** Is it ready to merge? **Yes.** The one open decision is settled: the timer on `bcombat_fnc_cover_evaluate` runs only in the scenario that asks for it. The coordinator reviewed it for merge at `1616093`. Merge it before `claude/harness_speed`.
- **Question 2, the baseline.** Does master `c95a855` still stand still more than v1.25 `527e4d9`? **Yes, at 30 and 60 fps, 10 of 10 pairs or 9 of 10 on every ten-pair panel.** The first version of this handoff said "leaders first". That is withdrawn: leaders are 15% of the men and 12 to 17% of the gap. It is cover holds that last longer between 20 and 90 s, and followers free on a move order after that.
- **What causes it.** At 30 fps much of the late part is the loss of v1.25's recovery routine, shown by an experiment of the late-stall study. At 60 fps its effect on standing is within the same-build floor. The longer holds are *not* explained by `990c240` (distance limit 25 → 80 m): put back, it ends half the holds early and leaves the rest as long. Their cause is open.
- **Question 3, the prototypes.** Does `claude/advance_under_contact` `707a734` reach the late stall? **(a), it rarely acts:** 19 bounds in 10 fights, 6 of 36 leader stalls ended by one, no late row beyond the same-build spread. Fairly sure on 10 pairs from a shared machine. The formation-refresh control `5e0656f` acts on 6 pairs: sustained stops 0.40 → 0.36 (5/0/1, twice the same-build spread), through followers. Its leaders stood on MOVE more late in the fight (4 of 5). Descriptive, shared machine.

## Results

| Claim | Evidence | Frame rate | Trust |
| --- | --- | --- | --- |
| Sustained stops 0.29 (v1.25) vs 0.39 (master), +0.08..+0.12, 10/10 pairs | `ab1-f6a503c2a9af` (10 pairs), `python3 tools/teamfight_analysis.py <run>`, `aSustStp` | 30.1 fps, `fpsmin` 14.9–17.9 | Clean, machine alone |
| Same-build spread ±0.02 (+0.00, 6/1/3) | `ab1-56e41edb9bf2` (10 pairs) | as above | Clean |
| Extra stillness late: ≤6 defenders still 0.68 vs 0.56 (8/8), MOVE no task 0.57 vs 0.46 | `recount.py ab1-f6a503c2a9af`, pooled attacker samples after 20 s; per-pair table | as above | Clean |
| Early extra stillness is cover holds (0.30 vs 0.15, 13+ defenders) | same | as above | Clean |
| *Withdrawn as "leaders carry it"; the count stands:* leader stall episodes ≥10 s 40 (769 s) vs 17 (232 s), 10/10 by seconds | `recount.py`; episode = lowest living uid of squad, still <0.3 m/s, task 0, destination >25 m | as above | Clean, 30 fps; leader inferred from uid. With the real leader, two ten-pair panels a cap: see the report |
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
- **Harness `fpsmin` near 4** is the loading frame of about 230 ms still inside `diag_fpsMin`'s window of 16 frames at the first reading. It is not a slow fight. Judge by `fps` and `ratiomin`. The [report](../../larger_fights_baseline.md#fpsmin) has the probe.

## Runs

The evening's runs are in the [run table](README.md#runs-of-this-study). The first study's, finished and usable, are all under `.claude/worktrees/agent-a35d4d84388214fc2/`. Leave them in place: other agents read them.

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

Each panel ran from `tmp/runner` as one `heavy` run of the queue of that time (13–15 min for 10 pairs, ~8–10 min for 6). With today's [run queue](../../../../.agents/skills/arma-queue/SKILL.md):

```sh
cd tmp/runner   # detached checkout of 6f3fa60; same mission as the runs above
SC=broken_ground_24v24_w,broken_ground_24v24_e
python3 <a current checkout>/tools/arma_queue.py run -- \
  python3 tools/run_tests.py ab --base <base> --head <head> -k bench_teamfight --scenario $SC \
  --repeat 5 -j 4 --fresh-missions --randomize-order --order-seed <seed>
```

Planned and never run:

- **A second panel of the prototype, on an upgraded, unshared machine.** `heavy`, ~15 min: `--base c95a855 --head 707a734 --repeat 5 --order-seed 20261229`. Worth it only if the `fpsmin` question matters for the reading.
- **Ten pairs of the formation-refresh control on an unshared machine.** `heavy`, ~15 min: `--base c95a855 --head 5e0656f --repeat 5 --order-seed 20261230`. See the remaining plan, step 4.
- **A debug probe of why the prototype rarely bounds.** Turn on bCombat debug level 30 in the bench for both builds, one repeat (`heavy`, ~8 min), then grep `advance search` and `advance offer`: how many searches found no screened slot, how many offers lost the comparison.

## The remaining plan

1. *Done:* plain Arma against master. Up to 60 s master stands about as much as plain Arma, and v1.25 less than either. The late phase cannot be compared.
2. *Done:* the hold limit back at 25 m (`claude/hold_limit_25`, `c2518ba`, local, never to be merged). Keep 80 m. Next is why the holds that run their course are longer than on v1.25.
3. **Formation-refresh control `5e0656f`**, ten pairs a cap, if the queue allows. Six earlier pairs lowered sustained stops through the followers.
4. *Done on `claude/harness_speed` (`07f2021`), not here:* `fpsmin` skips the first second, and the longest frame is reported with its time.

## Where I would doubt this work

- **The hold counts lean toward the head side in the 60 fps same-build runs**, and master is the head side in every v1.25 panel. The share standing still does not lean over 28 pairs. The second same-build control, or a swapped panel, would settle the holds.
- **The plan split** (own destination on v1.25, formation on master) is logged on one panel per cap. The destination distances behind it agree on all four.
- **The knock-on figure** is an accounting split by the leader's state in the same frame. It would miss a squad that slows because its leader has been slow for a minute.
- **One scene, no playtest.** Everything here is broken ground on VR, 24 against 24, on a dedicated server.

## State

- Branch `claude/teamfight_harness`, from `c1302e7`, pushed. Nothing changed under `addons/`, `docs/workpad/` or the roadmap.
- The successor's worktree is `.claude/worktrees/agent-a5948a8db8696755f`. Its `tmp/` holds seven detached git worktrees with raw runs or trial merges: `runner_new`, `runner_old`, `runner_off`, `runner_probe`, `base_master`, `merge_master` and `merge_both`. Scripts and reader outputs are in `tmp/p2/`.
- The first study's worktree is `.claude/worktrees/agent-a35d4d84388214fc2`, with `tmp/runner` (`6f3fa60`) and `tmp/base_c1302e7` (`c1302e7`) inside it. Its scratch is in `tmp/analysis/`, `tmp/drafts/` and `tmp/runs/`.
- Remove any of these only with `git worktree remove`, after the runs are no longer read.
