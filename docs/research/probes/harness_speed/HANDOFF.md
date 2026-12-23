# Handoff: harness speed, frame rate and shard plan

23 December 2026. Report: [`docs/research/harness_speed.md`](../../harness_speed.md). The study is finished. This page says what each script here does, where the raw results are, and what cost time.

## Scripts

| File | Use |
| --- | --- |
| [`capcmp.py`](capcmp.py) | One build comparison on the 24v24 panel at two caps, mission pair by pair. Deciding measures fixed beforehand. `python3 -I capcmp.py 30=RUN,RUN 60=RUN,RUN` |
| [`spread.py`](spread.py) | Same-build spread and level of every benchmark measure at two caps. `python3 -I spread.py 30=RUN,RUN 60=RUN,RUN [--all]` |
| [`floor.py`](floor.py) | How far two copies of one build differ on the 24v24 panel, pooled over many controls, for choosing the number of pairs. `python3 -I floor.py 30=RUN,RUN 60=RUN,RUN`. To judge one panel use [`paired_floor.py`](../larger_fights_baseline/paired_floor.py) |
| [`arms.py`](arms.py) | Whether the head arm differs from the base arm when both run one build. `python3 -I arms.py 60=RUN,RUN` |
| [`pairs.py`](pairs.py) | Paired gain of one scenario. `python3 -I pairs.py travel_ambush made,timedOut,stops,walks RUN...` |
| [`fullruns.py`](fullruns.py) | Full suites from `history.jsonl`: wall time, client shards, failures per plan, worker count and cap. `python3 -I fullruns.py HISTORY... [--since UTC]` |
| [`load_sampler.py`](load_sampler.py), [`loadsum.py`](loadsum.py) | CPU and memory of every test container and the host, once a second, and the summary per run |
| [`tfperf.py`](tfperf.py) | Frame telemetry of 24v24 runs |
| [`boots.py`](boots.py) | Boot wall time and CPU per run |
| [`recovery_gates.py`](recovery_gates.py), [`recovery_probe.diff`](recovery_probe.diff) | How often v1.25's recovery routine finds a standing leader. The diff is an instrument for a scratch checkout, never to merge |
| [`ctr_cpu.py`](ctr_cpu.py), [`ctrsum.py`](ctrsum.py), [`sim_plan.py`](sim_plan.py), [`ground.py`](ground.py) | First round only. `ground.py` and `sim_plan.py` read the history of `.claude/worktrees/agent-a4cff2e9ebb371e0b`, or the file named in `HISTORY` |

Run scripts, copies of what ran, with the paths made relative afterwards. They source `common.sh`, which finds the main checkout by git (or `BCOMBAT_ROOT`) and this study's worktree under it (`HS_WORKTREE`, `HS_DIR`). They go through the machine's queue as the kind named in their first lines.

| Script | What | Started from |
| --- | --- | --- |
| `solo1.sh` | The machine itself: boots, panel load at 4 and 16 servers, one full run per plan | `d69ec48` |
| `heavy3.sh` | Same-build spread at both caps | `07f2021` |
| `heavy4.sh` | Full suite at stock rates against 60, `-j 4`, three pairs | `07f2021` |
| `fullauto.sh`, `fullj4.sh` | Written against default plan, four runs each | `07f2021` |
| `plan60.sh` | Written plan at the automatic count, stock rates against 60, five pairs | `07f2021` |
| `init60.sh`, `haltpos.sh`, `hcls.sh` | Repeats of `test_initiative`, `test_halt_position`, `test_hc_long_strides` | `07f2021` |
| `lsprobe.sh`, `lsorder.sh` | `test_hc_long_strides` early and late in its shard, with the client's setting logged. [`long_strides_probe.diff`](long_strides_probe.diff) is an instrument for a scratch checkout, never to merge | `07f2021` with the diff |
| `final_merge.sh` | Five full runs on the trial merge with the teamfight harness, then one on the merge with `master` `d425d3a` | `9e9c04b`, `d3fbfd2` (trial merges, not pushed) |
| `inv2.sh`, `inv4.sh`, `recprobe.sh` | Replays of two failures, the recovery probe | `d69ec48` |
| `bigA.sh`, `bigB.sh`, `heavy1.sh`, `heavy2.sh`, `heavy5.sh`, `inv1.sh`, `inv2s.sh`, `inv3.sh` | First round, before the upgrade. `heavy5` never ran: the coordinator's reference panel replaced it | `7f4778e` to `2270740` |

## Raw results

Kept on disk, ignored by git, on the machine that ran them. `W` is `.claude/worktrees/agent-a12b3f0a2bfc5afdd` in the main checkout.

- `W/tmp/hs2/logs/`: notes with the revision and what else ran (`*.notes`), run output, server logs, load samples (`solo1_load.tsv`, `solo1_host.tsv`, `load_a.tsv`).
- Full runs: `history.jsonl` under `W/tmp/runner2`, `runner3` (plans), `runner4`, `runner5` (caps), `merge_trial` (the merge). Benchmarks: `W/tmp/runner/.hemttout/test/ab/` (solo) and `W/tmp/runner6/.hemttout/test/ab/` (spread).
- Reference panels: `tmp/ov/runner_hs/.hemttout/test/ab/` in the main checkout. Rerun: `.claude/worktrees/agent-a5948a8db8696755f/tmp/runner_new/.hemttout/test/ab/`.
- First round: `.claude/worktrees/agent-aa25ea32e0e6c4349/tmp/`.

Remove the detached checkouts under `W/tmp/` with `git worktree remove` only when nobody needs these files.

## What cost time

- **`-j auto` is settled when the run starts,** from the memory free at that moment. On a shared machine the same command gave 8, 14, 15, 16 and 27 workers. Compare makespans from `fullruns.py`, never "Elapsed", which includes the wait for memory.
- **`-k` matches substrings.** `test_initiative` also selects `test_initiative_guards`. With `--fixed-shards` the extra tests land in other shards.
- **`time` in `history.jsonl` is a test's start,** not its end.
- **A cap changes what a sample-counting measure means.** Eight half-second samples last 5.1 s at 30 fps and 4.6 s at 60. Compare builds within one cap.
- **Six pairs were too few to read the parts of the panel's gap.** The first round took a missing late stall at 60 from six pairs. Twenty pairs showed it.
- **Two concurrent suites need two checkouts.** They share `timings.json` and `history.jsonl` otherwise.
- **Worker PBO digests differ between any two `ab` runs,** even of one checkout, because they embed the run. Compare `plan.json`, mission, configuration and mod PBO digests.
- **Broken missions happen in replays too** (soldiers stuck in the pose for dragging a wounded man). The summary flags them. Rerun.
- The observer's frame histogram has 5 ms bins below 30 ms. At 60 fps its p50 reads 20 for a frame of 15 to 20 ms.

## Dead ends

- Launch pacing on this host: no contention to fix, at 12 boots or 16.
- A step-tail test with a burst of boots beside running servers: it overlapped a third of the target test and showed nothing. Sixteen fights at once holding 60 answered the question better.
- `test_halt_position` after `test_task_invariants`: every recorded failure had that test earlier in its mission, so it looked like the cause. Sixteen repeats passed, and sixteen alone.
