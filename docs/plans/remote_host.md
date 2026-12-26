# Arma servers on another host over SSH

Tooling · 26 December 2026 · Base `625ab0d1` · Work `claude/remote_host` · Status: **on `master` (`9ec7413b`)**

Third step of [one queue for every Arma run on a host](run_queue.md). [How to use it](../../.agents/skills/arma-queue/SKILL.md#another-host).

## Decision and scope

The queue of the first host fills in bursts. A replay of 52 hours of its log puts the waiting at about half with a second machine beside it (a model: it gave 108 hours of waiting where the log has 103). The maintainer chose a design driven from the calling host over SSH, with no service on the other one and nothing in it that fits one machine only.

`--on HOST` runs the servers of a `run` or an `ab` on any machine the user reaches by SSH. Logs, history and reports land in the calling checkout. Without it nothing changes.

Not in scope: sending work to another host without being told to. See [what is open](#open).

This record calls the calling machine the first host (32 logical CPUs) and the other one the second host (12 logical CPUs, 62 GiB). The second host also runs a game server that is not ours.

## What was built

One command starts one helper on the other host. The helper gets the whole list of servers and calls the harness's own `dispatch()` there, so waiting, pairs, learned costs and limits are those of that host's own queue.

| Step | What happens |
| --- | --- |
| Compare | Game build, server binary, CBA files and the image's registry digest. A difference is refused by name before anything starts. The installation is read in a container without network that is removed at once |
| Send | Harness, mod and missions as `tar` through `ssh`, each under its digest in `~/.cache/bcombat-node`. What is there already is not sent. Entries unused for three days go |
| Run | The job goes as one line of JSON, then an empty line every 5 s. Test lines come back live, each server's result and log when it ends |
| Clocks | The other host's times are shifted to this host's clock before the history uses them |
| Break | Closed input or 30 s of silence stops the helper's own servers and ends it. Every container also ends by itself 60 s after its deadline |

Files: `tools/remote_node.py` (both sides), `tools/test_remote_node.py` (the real helper through a local shell, with a stand-in `docker` and a clock set apart), `--on` in `run_tests.py` and for `status`, `usage`, `limits` and `run` in `arma_queue.py`.

**A result says where it ran.** The host as typed stands in the summary, the history, `schedule.json`, the manifest and the report. The analysis tools refuse to pool runs of two hosts or to use one as the other's noise. `suite_history.py` says when it reads several hosts together and takes `--host`. `archive_benchmarks.py` refuses a run that names a host, because the repository is public. Nothing measured elsewhere enters this checkout's `timings.json`.

## Deviations from the plan

| Plan | Built | Reason |
| --- | --- | --- |
| `cancel` in `dispatch()` only | Also in the scheduler's `acquire()` | A command that still waits for a place has to be stoppable too |
| One SSH connection | One for the helper, and short ones before it to compare and send | Simpler than carrying files and messages on one stream |
| Shift the monotonic times | Wall-clock times too | The two clocks need not agree |
| Heartbeat from the caller | From both sides | The caller must notice a silent helper as well |
| Host in `schedule.json` | Also in the manifest (version 2 when a host is named), report, pooling checks, history tool and archive | A comparison must never mix hosts unseen |
| Refuse `--pool` and benchmark clocks | Also runners that replace `subprocess` or the worker function inside the harness | Their changes would stay behind on this host |
| Not stated | Shards and width follow the other host's CPUs and memory | `-j auto` for 32 CPUs is wrong on 12 |

After a break the helper removes only containers whose names its own job could have given.

## Results

Automated runs, 26 December 2026. The second host's queue was set to 80% of the CPUs before the first run. Another session's servers were running on the first host the whole time, and only the game server on the second.

### The suite

Full suite with a client, 142 tests, 12 shards, commit `b7db72af`, once on each host.

| | First host | Second host |
| --- | --- | --- |
| Passed, failed, script errors | 142, 0, 0 | 141, **1**, 0 |
| Elapsed | 362 s | 371 s |
| Boot, median of 12 servers (range) | 11.2 s (10.4 to 11.5) | 10.5 s (8.6 to 12.8) |
| Frame rate without a client, median (range) | 30.1 (27.4 to 30.2) | 30.1 (28.0 to 30.2) |
| Frame rate with a client, median (range) | 946 (844 to 953) | 947 (816 to 962) |

The failure was `test_hc_locality`: "the walk that did not start is decided again" and "observed a real stride before transfer (got false)". Its server ran at 948 fps with a longest frame of 28 ms and no CPU wait. Run alone there once, it passed. The same assertion about a stride has failed on the first host before ([earlier case](native_lateral_adjustment.md)). One failure in two runs does not say whether the host plays a part.

The final code, commit `7d717004`, differs by one statement in the helper's caller, which a run without `--on` does not reach. The suite ran on it once more on the first host: 141 passed, **1 failed**, no script errors, 355 s, 30.1 and 948 fps. The failure was `test_cover_run_interrupted` ("first, wound: bCombat lets go"), which had passed in both runs above, at 947 fps without any CPU wait. Run alone once, it passed. It had failed once in a suite and passed alone on another branch earlier the same day. `hemtt check`, `hemtt build --no-bin` and the self-test pass.

### One fight, the same build on both sides

`ab --base . --head . -k bench_teamfight --scenario =broken_ground_24v24_w --repeat 6 --randomize-order --order-seed 7`, once on each host. Twelve servers were up at a time on both. All 12 fights of each run finished without script errors.

| | First host | Second host |
| --- | --- | --- |
| Frame rate, mean of 12 fights (standard deviation), cap 60 | 61.8 (0.1) | **52.1 (1.5)** |
| 95th and 99th percentile frame | 25 and 32 ms | **42 and 65 ms** |
| Simulated against real time | 1.00 | 1.00 |
| The fight's own observer, per pass | 6.5 ms | 13.4 ms |
| Head minus base: attackers alive (standard deviation over pairs) | +0.09 (0.11) | +0.09 (0.17) |
| Head minus base: defenders alive | +0.06 (0.17) | -0.06 (0.13) |
| Head minus base: metres forward | +15.9 (28.6) | +6.4 (17.9) |

**The second host did not hold the frame rate of this fight at that width.** The noise between two equal builds was of the same size on both: over the 40 measures that varied, the spread over pairs on the second host was 0.8 of the first host's at the median. Six pairs are too few to tell the hosts' noise apart.

### The queue let too many fights in

The queue of the second host had never run this fight. It started all 12 servers within half a minute, while they were still booting, and the machine then stood at 95 to 100% of its CPUs for about a minute, over the 80% it was set to. New starts were held back by then, but nothing is stopped once it runs. What the queue has since learned does not cure this: it would now start 8 at once on an empty machine and still allows 12 side by side. Its own usage report says that 11 of the 12 fights ran below 90% of their frame rate. How many hold 60 fps there was not measured. Until then a fight there needs an explicit `-j`.

### The game server on the second host

It was never touched. Only its CPU counters were read, every 5 s.

| | CPUs it used | Share of time it waited for a CPU | Host busy |
| --- | --- | --- | --- |
| Before the suite, 1 min | 0.155 | 0.2% | 1% |
| During the suite, mean (highest) | 0.04 | 0.03% (0.3%) | 18% (66%) |
| During the 12 fights, first minute | 0.06 | **4 to 12%** | 95 to 100% |
| During the 12 fights, the rest | 0.06 | under 4%, falling to 0.6% | 91% and falling |

The suite did not harm it. During the first minute of the fights it had to wait for a CPU, though the CPU time it got did not fall. The run was past its peak when this was read, so it was left to finish and no run as wide was started there again. Whether a player would have noticed is not known.

It uses less CPU time whenever our servers run. The CPUs' clocks rise under load, which would explain it, but this was not tested.

### Broken on purpose

Once each on the second host, two servers, `--timeout 60`.

| Break | The command here | Left on the second host |
| --- | --- | --- |
| Local `ssh` killed while running | Ended after 1.2 s, exit code 2 | No container and no helper after 1.5 s |
| Ctrl-C while running | Ended after 1.2 s, exit code 130 | None after 1.5 s |
| Ctrl-C while waiting (queue paused) | Ended after 1.3 s, exit code 130 | None after 1.6 s, no request in line |
| Helper killed outright | Ended after 1.4 s, exit code 2 | Places free at once. The two containers ran on and ended at their own limit, 109 s after the kill |

After each, the queue there showed no held place and nobody waiting. While containers outlive a killed helper, the queue sees their memory and CPU use but no longer counts them as its own.

Also refused as meant: a host that does not exist and one whose key is unknown, each with SSH's own message and exit code 2. The checkout's `timings.json` was byte for byte the same before and after the remote runs. The silence of 30 s, an interrupted upload and a differing installation are covered by the self-test only, not by a real break.

## Open

- **Fights on a small host.** Compare one at 8 servers or fewer before trusting a benchmark there. Letting the queue use fewer servers for a kind that misses its frame rate would be a change to the scheduler.
- **Work sent on by itself** when there is no room here was left out on purpose. It needs `dispatch()` split by group, a request that asks once instead of waiting, and a list of hosts kept outside the repository. The suite is ready for it by these results, fights are not.
- `test_hc_locality` on the second host: watch whether it fails there again.

**Next action** — None for the tool. Before a benchmark goes to the second host, measure the width at which a 24v24 fight holds its frame rate there.

## The coordinator's review and the merge, 26 December 2026

**Merged on the maintainer's word** (`9ec7413b`). Read: the helper on both sides, the harness seams, the queue command, the tools that name the host. What runs on the other machine stays within its own cache folder and containers its own job named. Nothing in the files or the commit messages names a host, a path or a user. **Gate:** master merged into the branch, `hemtt check`, the self-test with its 23 helper tests, and the suite once on the merged tip: 142 of 142, `test_hc_locality` passed, no script errors. The builder's two suites on the branch each failed one different test that passed alone.

**The game server on the second host:** the maintainer says it is not important at present (not public, not used while building). The squeeze during the twelve fights is recorded above and is no condition on using the host.

**When a run goes there** (the coordinator's rule, told to the maintainer): this host by default; a suite or focused tests when this host's queue would make them wait; no fights or `ab` there until a width that holds the frame rate is measured, and then a whole comparison on one host; a failure is re-run alone on the host where it failed; one run at a time there; whatever calibrates this host stays here.

