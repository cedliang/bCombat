# Harness speed: frame rate, a written shard plan and what the machine can run

[Research queue](README.md) · Last updated 2026-12-23, evening · Builds `527e4d9` (v1.25), `72629aa`, `c95a855` (master's mod) · Branch `claude/harness_speed` from `9dcc7c4` · [Probes and handoff](probes/harness_speed/HANDOFF.md) · [Merge request](#merge-request)

## Answer

**1. Run new benchmarks at 60 frames a second (`--idle-fps 60`).** A live dedicated server runs at about 50 to 70 in a fight, and 60 is the engine's highest idle cap. It costs a quarter more CPU per server and no more time or memory. No conclusion changed between 30 and 60: not the gap between v1.25 and master in larger fights, not the gain of Keep Moving Under Fire, and no test fails at one cap only, run after run. So nothing measured at 30 has to be repeated. The one rule is never to mix the two caps in one comparison, and the analyzer refuses to.

**2. The machine can now run about 27 servers at once instead of 12, and memory sets that limit.** A server holds 1.1 GiB. The scheduler kept 12.5 GiB free, which is more than anything here needs. The branch caps that at 8 GiB and gains four servers. Queue widths stay at small 6, big 2, heavy 2. A panel may use `-j 16` when it is the only heavy run, and scenes like the prone squad facing a hidden enemy stay at `-j 4`.

**3. The written shard plan is ready to be the default for full runs, after one correction.** With room for 15 processes a full suite takes about 166 s instead of 336 s. In 23 full runs one test failed because of the plan: `test_hc_long_strides`, twice. It ran so early that the client lost a setting the test had changed. It now runs late in its shard, and four of five full runs since then were clean. The other failures come as often under today's plan.

**4. The frame-rate audit's blind prediction held where it derived numbers from clocks and frame counts,** and its main claim, that decisions run on game time, held everywhere we looked. Its guesses about load were too pessimistic ([score](#part-1-frame-rate)).

**5. `fpsmin` near 4 was the frame that loaded the mission.** It is corrected, and each test now logs its longest frame. This changes the mission digest once.

Not worth building: launch pacing on this host, and a 2× mode anywhere ([Part 4](#part-4-a-2-mode-not-implemented)).

## What the upgrade bought, and what it did not

The host went from 31 GiB on one memory channel to 62 GiB on two on 23 December at 17:00. The kernel changed with it (7.3.9 to 7.4.0). Each side was measured with nothing else running, by the same script (`solo1.sh`).

| | Before | After | |
| --- | --- | --- | --- |
| Servers the harness starts at once with the machine idle (`-j auto`) | 12 | **27** (31 with the new reserve) | **Room is what we gained** |
| Boot of one server, and of 4, 8, 12 together | 6.2 / 6.9 / 8.3 / 9.3 s | 6.6 / 7.2 / 8.4 / 9.3 s, 16 take 10.4 s | No change |
| CPU per 24v24 server, four at once at 60 fps, mean and 10 s peak | 0.44 and 0.76 | 0.44 and 0.74 | No change |
| Frame times of those servers, p95 / longest | 20–25 / 36–45 ms | 25 / 35–38 ms | No change |
| Costliest scene (a prone squad facing a hidden enemy), eight servers: host peak, time some task waited for a CPU, lowest fps | 26 of 32 CPUs, 34%, 15.9–19.2 | 23 of 32, 21%, 17.2–20.4 | Slightly better. The one place the second channel shows (coordinator's measurement) |

**Sixteen 24v24 servers now hold 60 fps together**: 61.6 to 62.1 fps in all 16 missions, frame time p95 25 to 30 ms, longest 50 ms, host 30% busy at the median. Sixteen missions took 164 s (`ab1-82ed341ce0ad`). A panel may use `-j 16` when it is the only heavy run. A scene like the prone squad needs 3.5 CPUs per server at its peak and should stay at `-j 4`.

## Question and scope

The contributor's [frame-rate study](benchmark_frame_rate.md) and [acceleration study](time_acceleration.md), done on another host (`dev`), proposed an idle cap of 60 for benchmarks without a client, a 2× screening mode, and faster suites through staggered launches and a split of the Headless Client (HC) shard. This study asks what holds on this host and harness and builds what can be built without changing a default. Nothing under `addons/` changed. No human playtest.

Statements are measured unless marked *inferred*, *read in code* or *verify*. Shared runs (`tmp/hs2/logs/*.notes` record what ran beside each) are used for outcomes only after a check that each server held its rate. Machine figures come from runs with nothing else running.

## Prior evidence and reconciliation

| Claim from the contributor | Check here | Result |
| --- | --- | --- |
| Gain of Keep Moving Under Fire at 1×: +21.5 points at 30, +20.4 at 60, 12 pairs each | Recount of their rows with `pairs.py`, then a new run, six pairs per cap | **Reproduced**: +21.6 and +20.9, 6/6 each |
| Mod PBO digests of `72629aa` and `c95a855` | HEMTT 1.22.0 builds here | **Identical** across hosts |
| Idle cap 60 gives about 62 fps | Every capped server here | **Reproduced**: 61.6 to 62.2 |
| 12 simultaneous boots take 16.4 s against 7.7 s alone | Boot sweeps | **Differs**: 9.3 s against 6.6 s. CPU is not short here |
| The HC shard sets the suite's time | Every full run | **Reproduced**, and stronger with more workers: 326 s against 84 s for the slowest other shard at 27 |

`dev` has 6 cores and 62.6 GiB. This host has 16 cores (32 threads). On `dev` CPU sets concurrency, here memory does.

## What was built

New behaviour sits behind options. With none given, the plan, the server configuration and the server's arguments are as before. Two commits change an ordinary run: the `PERF` correction and the memory reserve.

- `--idle-fps N` (5 to 60) writes `idleFPSLimit = N;` into a generated copy of `server.cfg`. `--limit-fps N` passes `-limitFPS=N` to the server and the client. `--step-trace` logs each test's server step times as a `STEPS` line. The summary, `history.jsonl` and the A/B manifest and report record the request, the rate achieved and the step tail.
- `tools/benchmark_analysis` refuses to pool, or to use as noise, runs with different frame settings. A missing setting counts as the default.
- `--fixed-shards` and `run_tests.py shard-plan [--write]` ([Part 2](#part-2-a-written-shard-plan)).
- **`PERF` correction (`07f2021`).** `fpsmin` is the engine's minimum over its last 16 frames, read every half second. In the first test of a mission it caught the frame that loaded the mission and read about 4 on servers that held their rate. It now starts one second into the test. A handler that sees every frame logs the longest one after that second as `maxms`, with the second it ended as `maxat`. Example, a 24v24 fight at 60: `fpsmin=20.4 … maxms=54.0 maxat=3.4`. Judge a server by `fps`, `ratiomin` and `maxms`. This changes the mission digest, because the measurement runs in the mission for every test, behind no option.
- **Memory reserve (`0ea1f41`),** at most 8 GiB ([Part 3](#part-3-what-the-machine-can-run)).
- `history.jsonl` and the A/B schedule record each server's CPU seconds at the start of the suite (`boot_cpu_s`).

## Results

### Part 1: frame rate

**Can a loaded server hold 60? Yes.** With four 24v24 servers and with sixteen (table above), and in every one of the 40 missions of the two reference panels at 60, which shared the machine: 61.7 to 62.1 fps, longest frame about 47 ms. At 30 the engine's own cap makes the longest frame longer, about 63 ms. A server at 60 costs a quarter more CPU than at 30 (0.44 against 0.35 on average, 0.69 against 0.51 at the 10 s peak) and no more memory or time.

**The larger-fights gap does not depend on the frame rate.** v1.25 against master on `broken_ground_24v24_w` and `_e`, twenty mirrored mission pairs per cap: the coordinator's reference panel and the late-stall study's rerun, each with both caps in one batch.

| Attackers, v1.25 / master | At 30 | At 60 | Change of the gap, 60 − 30 |
| --- | --- | --- | --- |
| Leader's seconds in long stalls, per mission * | 28.3 / 58.0, higher in 15 of 20 | 29.6 / 57.4, 15 of 20 | −1.9 s, p = 0.88 |
| Leader still on MOVE without a task after 90 s * | 0.378 / 0.463, 17 of 20 | 0.396 / 0.458, 13 of 20 | −0.02, p = 0.67 |
| Sustained stops | 0.297 / 0.396, 19 of 20 | 0.305 / 0.423, 20 of 20 | +0.02, p = 0.17 |
| Standing still | 0.651 / 0.732, 18 of 20 | 0.634 / 0.734, 20 of 20 | +0.02, p = 0.15 |
| Still in a recorded cover hold | 0.106 / 0.175, 16 of 20 | 0.082 / 0.178, 19 of 20 | +0.03, p = 0.33 |
| Moving at walking pace after 90 s | 0.388 / 0.289, lower in 18 of 20 | 0.413 / 0.281, 20 of 20 | −0.03, p = 0.13 |

\* The two measures fixed as deciding before the first of these panels ran. Runs `ab1-8555fe01baf0` and `ab1-ddcb1da8c53e` at 30, `ab1-f9be1517fd04` and `ab1-c2d2978bc8f4` at 60. Reader: `python3 -I docs/research/probes/harness_speed/capcmp.py 30=RUN,RUN 60=RUN,RUN`. p is a two-sided permutation test over whole mission pairs. The leader here is the lowest living soldier of a squad. The [larger-fights report](larger_fights_baseline.md) repeats the gap at both caps with the real leader, and shows that followers carry most of it.

- **An earlier version of this report said the opposite and was wrong.** From one panel of six pairs at 60 it read that the late leader stall fades there. Twenty pairs per cap show the same stall at both.
- **Compare builds within one cap, never across.** Sustained stops count eight half-second samples in a row. Those last about 5.1 s at 30 fps and 4.6 s at 60, because a sample waits for the next frame. So the bar is lower at 60 and master's level rises by 0.03 (p = 0.008) with no change in play.
- **v1.25's recovery routine works the same at both caps.** It is what gave standing leaders a new move, and a pass that comes later in game time could have made the comparison depend on the cap. A probe in the v1.25 build (`recovery_probe.diff`, four missions per cap) found one pass every 3.15 s at 30 and 3.07 s at 60. It found the leader at a standstill in 141 of 189 and 162 of 220 calls.

**The positive control does not depend on the frame rate.** Keep Moving Under Fire, `72629aa` against `c95a855`, `bench_steady_travel` `travel_ambush`, six pairs per cap, both caps in each batch:

| Cap | Reached cover | Gain | Timed out | Stops of 2.5 s or more per squad |
| --- | --- | --- | --- | --- |
| 30 | 75.4% → 97.0% | +21.6 points, 6/6 | 19.3% → 0% | 3.33 → 0.25 |
| 60 | 74.5% → 95.4% | +20.9 points, 6/6 | 17.1% → 1.3% | 3.00 → 0.25 |

Runs `ab1-23fb0f685d15`, `ab1-2f069df53781` at 30, `ab1-ecbd132cab7c`, `ab1-3e869aa19ce4` at 60. Reader: `pairs.py travel_ambush made,timedOut,stops,walks RUN...`.

**How large a difference means nothing.** Two copies of master's build against each other on the same two scenes, every such panel on this machine: 24 pairs at 30, 28 at 60 (`floor.py`). To judge one panel, use [`paired_floor.py`](probes/larger_fights_baseline/paired_floor.py) from the teamfight harness: it reads a panel beside its own control. `floor.py` pools every control of this machine and is only for choosing how many pairs to run. The floor is the half-width of the 95% interval that a panel shows when nothing differs. The spread is the same at both caps, so it is pooled.

| Measure | Floor, 10 pairs | Floor, 20 pairs | v1.25 to master, 20 pairs per cap (30 / 60) | |
| --- | ---: | ---: | --- | --- |
| Sustained stops | 0.035 | 0.023 | +0.10 / +0.12 | Far above |
| Standing still after 20 s | 0.035 | 0.023 | +0.08 / +0.10 | Far above |
| Moving at walking pace after 90 s | 0.054 | 0.035 | −0.10 / −0.13 | Far above |
| Forward speed after 20 s, m/s | 0.16 | 0.10 | −0.21 / −0.26 | Above |
| Still in a recorded cover hold | 0.075 | 0.049 | +0.07 / +0.10 | Above |
| Leader's seconds in long stalls, per mission | 42 | 28 | +30 / +28 | At the floor for each cap. All 40 pairs: +29 against a floor of 19 |
| Leader on MOVE without a task after 90 s | 0.14 | 0.094 | +0.09 / +0.06 | **Inside** for each cap. All 40 pairs: +0.074 against 0.064 |
| Attackers alive, defenders alive at the end | 0.14 | 0.091 | +0.03 / −0.07, +0.02 / +0.10 | Inside, but for defenders at 60 |

So the frame-rate question is settled for how much attackers stand still: the gap changes by +0.02 with a 95% interval of about ±0.025. It is less tight for the leader's stall. The two caps read the same, but a difference of up to about 25 s either way would not have shown. Any single ten-pair panel is too small for the two leader measures. The scenes of `bench_steady_travel`, `bench_hop`, `bench_contact` and `bench_cover_launch` have a same-build floor on this machine from the spread runs below. The other benchmarks have none since the upgrade.

**The two arms of an `ab` run are treated alike.** One of these controls, ten pairs at 60, showed the second copy standing still more (+0.037 after 20 s, 7 of 10). Over all 28 pairs at 60 the difference is +0.007 (standard error 0.009, higher in 11), at 30 +0.005 (0.010, 13 of 24) (`arms.py`). In the code both arms mount the same mission and configuration files, with the same arguments, a network of their own and a fresh profile. The label is not visible inside the container. That control was chance.

**Same-build spread is the same at both caps.** `c95a855` against itself on four benchmarks (nine turns of `bench_hop`, `bench_contact` `open_200m`, `bench_cover_launch`, `travel_ambush`), eight pairs per cap in two batches with both caps side by side: `ab1-06e333c2a5f0` and `ab1-45f356893cdd` at 30, `ab1-1639c8eb79bb` and `ab1-d881e4da746a` at 60. Reader: `spread.py 30=RUN,RUN 60=RUN,RUN --all`.

- The spread at 60 is 1.07 times the spread at 30 at the median of 82 measures, larger at 60 in 43 of 82. A series at 60 needs as many pairs as one at 30.
- **Levels move where a measure counts frames or steps of one frame.** The turn before a long hop takes 22.6 frames at 60 against 11.0, and its largest step in a frame halves (5.4° against 10.5°). Turns on the run take 1.3 to 1.8 times the frames, because the soldier's own steps pace them. An order's delay shifts by up to one frame. Three hops of nine last 0.07 to 0.10 s longer (2%), which I cannot explain.
- **Outcomes do not move beyond noise.** Of the measures of contact and of the ambush, two of 26 fall below p = 0.05: hits in the first 15 s, 8.8 to 10.4, and the share of time still, 0.30 to 0.33. Chance gives one. On master's build, 22 server runs per cap, the ambush success is 96.4% at 30 and 94.4% at 60, a difference of −2.0 points with a standard error of 1.6.

**No test needs 30.** Full suite, the same shards in both arms, three pairs side by side at `-j 4` (`heavy4.sh`). One arm at stock rates, one with every server and the client at 60 (`--idle-fps 60 --limit-fps 60`).

| | Stock rates | Every server at 60 |
| --- | --- | --- |
| Clean runs | 0 of 3 (`hc_locality`, `cover_launch_waypoints`, `lean`) | **3 of 3** |
| Script errors | 0 | 0 |
| Server without a client: fps, longest frame of a test at the median | 30.1, 37 ms | 62.1, 20 ms |
| Server with the client: fps, CPUs | 947, 1.8 | 62, 0.4 |
| Wall time | 424 to 432 s | 419 to 432 s |

Five more pairs on the written plan at the automatic count (`plan60.sh`) gave two clean runs of five in each arm. Together, 5 of 8 runs at 60 are clean, against 2 of the 8 at stock rates beside them (3 failures against 8). Eight pairs cannot show that 60 makes suites cleaner (p = 0.3), and all full runs at stock rates together do better than those eight (17 of 38 clean). They show no harm. The three failures at 60 were `hc_locality` twice and `attack_cover` once, the two tests that fail most at stock rates too.

**`test_initiative` does not depend on the frame rate.** Alone with its guards test on fresh servers, 24 per cap in alternating batches (`init60.sh`): **3 failures of 24 at 30 and 2 of 24 at 60.** Every failure was the same: the unlocked soldier rose to a crouch and suppressed where the test wants him to fire. In full runs of this mod it failed 3 of 38 at stock rates and 0 of 8 at 60.

**The blind prediction, scored.** The frame-rate audit wrote down what should change at 60 from reading the code, before seeing any result (`1c485b0` on `claude/frame_rate_audit`).

| Predicted for 60 | Measured | Verdict |
| --- | --- | --- |
| *Suite* | | |
| No test passes at one cap and fails at the other every time | None in eight pairs of full runs | **Right** |
| `fps` 61 to 63, script delay one frame (0.02 s), simulated against real time unchanged | 62.1, 0.020 s against 0.030, 1.00 at both | **Right**, for the stated reasons |
| Wall time within a few percent | −1% | **Right** |
| A route request without an answer lives 9 to 10 frames, 0.150 to 0.167 s (5 at 30) | 10 frames, 0.160 to 0.161 s, in 3 of 3 (5 frames, 0.166 s) | **Right**, for the stated reason: both limits in the code bind |
| The nearest sampled bullet passes closer | 5.8 to 6.4 m against 4.7 m | **Wrong** direction. Information only, no test depends on it |
| With the client's server at 60, `test_hc_steady_travel` and `test_hc_cover_launch` a little slower, none fails | None failed. Steady travel faster (9.6 s against 17.1), cover launch the same, `test_hc_long_strides` 10 s longer | Outcome **right**, timing **wrong** |
| *Benchmarks* | | |
| The gain of Keep Moving Under Fire within 3 points of the gain at 30 | +20.9 against +21.6 | **Right** |
| Ambush, same build: success +1 to +3 points because fewer route answers are lost | −2.0, standard error 1.6 | **Not seen**, the sign is the other way |
| … slow walks −2 to −5 points, time still −1 to −2 points, stops the same | −0.9 (1.9), +1.5 (1.1), the same | **Not seen** |
| `bench_hop` frame counts double in every scene with a turn, largest step per frame halves | Long turn 11.0 → 22.6 and 10.5° → 5.4°. Turns on the run 1.3 to 1.8 times, two scenes unchanged | **Right for the turn before a hop**, wrong for turns on the run, although the audit itself says those are paced by steps |
| … delay the same in seconds, to within a frame | Within one frame everywhere | **Right** |
| … degrees turned, duration and drift hold | They hold, but for 0.24° of 23.5° in one scene and 2% more duration in three | **Nearly right** |
| Benchmarks sampled twice a second: levels and spread hold | Spread ratio 1.07 | **Right** |
| *24 against 24* | | |
| It cannot hold 60: mean 50 to 60, 1% of frames over 40 ms | 61.7 to 62.1, 1% of frames over 30 to 34 ms | **Wrong**. This was marked a guess |
| Observer interval 1.10 to 1.15 s, 130 to 140 frames | 1.14 to 1.15 s, 128 to 135 | **Right**, from the sleep arithmetic |
| Sustained stops up by 0.01 to 0.03 on both builds, gap +0.07 to +0.12, master higher in 8 of 10 | v1.25 +0.01, master +0.03, gap +0.12, 20 of 20 | **Right**, for the stated reason |
| Leader stall seconds higher on master in 8 of 10 | 15 of 20, as at 30 | Direction **right**, slightly less regular |
| Cover moves with progress, abandoned moves and early hold share about the same | 0.82 → 0.81, 8.5 → 10.7 a mission, 0.30 → 0.28 | **Right** |

Not run: the scripted scenes of `bench_steady_travel`, `bench_close_awareness`, `bench_halt_cover`, `bench_peek_return` and the cost measures. **What the score says:** the audit is reliable where it derives a number from a clock or a frame count, and its main claim held, that decisions run on game time. Its guesses about load and about the benefit of fewer lost route answers did not hold. None of its four signs of a wrong reading appeared in substance.

### Part 2: a written shard plan

**What it is.** [`shard_plan.json`](../../tools/test_harness/shard_plan.json) says which tests share a mission and in which order: twelve missions of about 135 to 150 s, three of them with a Headless Client. `test_hc_locality` has a mission to itself. Today's default packs the shards from the checkout's own timing cache, so their make-up differs between hosts, checkouts and worker counts, and all eight client tests share one mission. `shard-plan --write` generates the plan from stored weights, the self-test fails when a registered test is missing from it, and a run fails when a client shard has no client or skips a client test.

**Speed.** Wall time from the first server's start to the last test's end (`fullruns.py`). After the upgrade, plans by turns or side by side:

| Plan | Workers | Runs | Wall time, median (range) |
| --- | --- | ---: | --- |
| Default | automatic, 10 to 27 | 5 | 336 s (324 to 349) |
| **Written** | automatic, 14 to 27 | 14 | **166 s (153 to 170)** |
| Written | automatic, when only 8 could start | 1 | 313 s |
| Default | 4 | 7 | 429 s (423 to 444) |
| Written | 4 | 4 | 447 s (442 to 450) |

The default cannot go below about 325 s with any number of workers: its client shard takes that long, and with 27 workers every other shard was done after 82 s. The written plan needs room for 15 processes, about 20 GiB above the reserve. With less it takes a second wave and is as fast as the default. `-j auto` settles this from the memory free at the start. At `-j 4` it is 4% slower.

**Failures.** The first run of the written plan failed three tests that had not failed that way before, so the first round held it back. Over 46 full runs of the same mod, both rounds and both caps:

| Plan | Runs | Clean | Failures | Which |
| --- | ---: | ---: | ---: | --- |
| Default | 18 | 9 | 12 | `hc_locality` 3, `attack_cover` 3, and once each `initiative`, `halt_position`, `lean`, `cover_launch_waypoints`, `c3_hop_guards`, `cover_intents` |
| Written, as first generated | 23 | 9 | 18 | `hc_locality` 4, `attack_cover` 4, `halt_position` 3, `initiative` 2, **`hc_long_strides` 2**, and once each `perception`, `cover_intents`, `c3_hop_guards` |
| **Written, corrected order** | 5 | 4 | 1 | `hc_locality` |

- **`test_hc_long_strides` failed because of the plan's order. Corrected.** The test switches `bcombat_allow_long_strides` off on the client, so that no sample catches a stride the client began itself. The written plan started it about four seconds into the mission. There the client can lose the change: in 3 of 19 missions its setting was on again at every sample, and in one of them the test failed on a man whose stride the client had just begun (`lsprobe.sh`, `lsorder.sh`, instrument `long_strides_probe.diff`). *Inferred:* CBA's settings synchronisation to a client that has just joined restores it. With the test late in the same shard the setting stayed off in 16 of 16 missions and the test passed 16 of 16. On this machine all four failures ever recorded had the test second in its mission (4 of 71), none elsewhere (0 of 62). The plan's generator now places it near the end (`HC_LAST`). The test itself still has the weakness: switching the setting off again before each transfer would remove it.
- **`test_initiative` is an unreliable test, not a victim of the plan.** Alone on fresh servers it failed 5 of 48 (above), always the same way.
- **`test_halt_position` fails under both plans, late in a mission.** It failed 7 of 72 times when it started more than 80 s into a mission and 0 of 47 before that. Both plans start it late: 3 failures in 28 full runs on the written plan, 2 in 37 on the default, all branches on this machine counted. Repeats after `test_task_invariants`, which had preceded the first failures, passed 16 of 16, and 16 of 16 alone. Its fixture needs a wall to screen three points of a crouching man's torso from an enemy 75 m away, and the highest point is marginal. *Inferred* from the message ("actual=2 expected=3"). Why time matters is open.
- **`test_perception` failed once in 28**, and not in six replays. Unexplained.
- **Shared ground is not a reason to wait.** In the written plan 34 tests follow another on the same ground, against 58 in the default at `-j 4`.

**Verdict: ready to be the default for full runs with a client.** It is twice as fast where the machine has room, costs 4% where it has not, and gives every host the same missions, so two runs can be compared whatever their `-j`. Leaving `hc_long_strides` out, the written plan failed 17 tests in 28 runs against 12 in 18, which is about the same rate (0.61 and 0.67 a run). The corrected order has only five runs of its own. The branch does not switch it on. The switch is a decision for the coordinator and the maintainer: use the written plan for `--hc` without `-k`, and keep an option for the old packing. Until then: `python3 tools/run_tests.py --hc --fixed-shards -j auto`.

**A fixed order has a price.** A test that depends on its place in the mission now fails in every checkout at the same rate, or never. The default packing hides such a test on one host and shows it on another. `hc_long_strides` was the first example, `halt_position` may be the second.

**Fewer than half of the full runs are clean, under either plan** (22 of 46). `test_attack_cover` and `test_hc_locality` account for half of the failures. The rest are tests that each fail about once in 10 to 40 runs. A single red run therefore says little, as the [suite study](suite_reliability.md#judging-a-full-run) already advises.

### Part 3: what the machine can run

Solo runs of `solo1.sh`, 17:57 to 18:15, one sample a second of every test container and the host (`load_sampler.py`, read with `loadsum.py`).

| One server | Memory it holds | CPUs, mean and 10 s peak |
| --- | --- | --- |
| Just after boot | 1.02 GiB | about 1 for 6 to 8 s |
| Ordinary tests | 1.06 GiB (median of 27) | 0.1 on average |
| 24v24 fight at 60 fps, four servers up | 1.10 GiB | 0.44 and 0.74 |
| The same, sixteen up | 1.09 to 1.16 GiB | 0.59 and 1.16 |
| 24v24 at 30 fps, four up | 1.10 GiB | 0.35 and 0.52 |
| A server with its Headless Client, together | up to 2.4 GiB | 1.6 and 3.2 |

**Memory sets how many servers run, not CPU.** Available memory plus what the servers held stayed at 48 to 49 GiB from 1 to 27 servers, so a server costs what it holds and nothing else. When several agents worked at once it was about 41 GiB. The queue then ran 21 to 25 servers, 10 to 16 of 32 CPUs were busy, every panel held its rate, and new servers waited for memory.

**The scheduler's reserve was too large for this host.** It kept a fifth of the memory free: 6.2 GiB on 31 GiB, 12.5 GiB on 62. What it has to cover does not grow with the machine: 0.1 to 0.15 GiB that each server gains after boot, at most 4 to 5 GiB for thirty, and other programs starting up. The branch now keeps the smaller of a fifth and **8 GiB** (`tools/harness_scheduler.py`, its own commit, with self-test cases at 31 and 62 GiB). That is unchanged on hosts up to 40 GiB and allows 31 servers here instead of 27. The allowance of 1.35 GiB per process stays: the worst process held 1.2.

Every checkout carries its own copy of the rule but all share one gate. While old copies are in use, a run from one waits until 12.5 GiB are free and can wait behind runs with the new rule. That is safe, and it ends when branches take the new master.

**Queue widths: small 6, big 2, heavy 2, as set.** More width only makes runs hold a slot while their servers wait for memory. A panel may use `-j 16` when it is the only heavy run. A scene that needs several CPUs per server at its peak (3.5 for a prone squad facing a hidden enemy) should stay at `-j 4`: the scheduler sees CPU load only at the moment it admits a server and cannot foresee a peak.

**Launch pacing: drop it here.** Sixteen simultaneous boots take 10.4 s each and never pass 57% of the host. On the old machine, eight servers booting beside four running ones left the running ones' step times unchanged: p95 35 ms and no step of 50 ms or more, against 35 ms and two steps without the burst, of about 3,100 frames per round.

### Part 4: a 2× mode, not implemented

**Not now, and not in the standard tool.** A 2× benchmark measures a different mod, because bCombat reads three clocks and only one of them speeds up on a dedicated server.

**What runs on which clock.** Confirmed by reading the source of CBA 3.20.0.261124 in the seeded volume (`addons/cba_common.pbo`, the mission-time functions) and by the contributor's probes on Linux 2.22.154089:

| Clock | What uses it in bCombat | Dedicated server, `setAccTime 2` re-applied each frame | Single player, the player's time acceleration |
| --- | --- | --- | --- |
| `time`, `sleep` | Every deadline and hold window (about 440 uses of `time` under `lib/`, 14 `sleep`s) | 2× (contributor) | accelerated |
| `CBA_missionTime`: `CBA_fnc_waitAndExecute` delays, `CBA_fnc_waitUntilAndExecute` timeouts | Cover retry (2.1 s), position landing, ATTACK checks (0.2 s), cover expiry, throw cleanup, stride restore, lean restore | wall time: on a multiplayer machine CBA adds tick time, with the comment "no accTime in MP" | accelerated: in single player CBA multiplies the tick by `accTime` |
| `diag_tickTime`: CBA per-frame handlers with a period | Suppression (0.1 s), line-of-fire monitor (0.2 s), suppressive bursts (0.1 s) | wall time | **wall time**: CBA schedules handler periods in tick time everywhere |
| `diag_deltaTime` | The first steps of a hop turn are capped by the frame's wall step | wall time | **wall time** |

**Conditions for offering 2×.**

1. Every timer compared with `time` must be scheduled on a clock that runs at the same rate. Today the cover retry is scheduled 2.1 s ahead on `CBA_missionTime` and accepted between 2.05 and 4 s of `time`. At 2× it arrives 4.2 mission seconds later and is refused every time (contributor: 2.127 s at 1×, 4.212 s at 2×). Either those callbacks move to a scheduler on `time`, or CBA's server clock follows `accTime`. Neither is a harness change. The first is an addon change with its own 1× evidence.
2. Periodic monitors must run per mission second, or the benchmark must accept half as many suppression and line-of-fire checks. The contributor measured the 0.2 s monitor at 0.40 mission seconds at 2×.
3. A hop turn must not be capped by wall time per frame. At 2× with 31 frames per mission second the start of a long turn took 0.69 mission seconds against 0.33. Scaling only that input restored 0.35 in an isolated diagnostic (contributor).
4. `setAccTime` must be shown to hold on the engine build in use. Its documentation says it does nothing in multiplayer, and the contributor sustained it only by re-applying it every frame.
5. Test waits must count mission time. `BCT_waitUntil` sets its deadline in `diag_tickTime` and sleeps in mission time, so at 2× a 10 s wait allows 20 mission seconds and a late success passes. This was read from `tests/helpers.sqf`; the contributor's 1 s timeout took 2.05 mission seconds at 2×.
6. Only then run a 1× and 2× same-build comparison and a known effect at both speeds on each benchmark offered, with tolerances fixed in advance.

Until 1 to 3 hold, a fast result that is small or null rules nothing out, and a positive one must be rerun at 1×. The contributor's ambush gain fell from +28 at 1× to +16 at 2× with the frame count restored. Saving 40% of a 95 s run, of which 16 s is boot, does not pay for the doubt. Parallel runs at 1× buy the throughput instead.

**Does the mixing matter in ordinary play?** Partly, and only in single player.

- When a player accelerates time, `time` speeds up, and so does every `waitAndExecute` delay through CBA's single-player clock. The cover retry window keeps its meaning (*confirmed from source; verify in a single-player session*).
- The per-frame handlers do not follow. At 4× the suppression and line-of-fire monitors run a quarter as often per mission second, hop turns start more slowly in mission time, and the engine simulates fewer frames per mission second. Whether a player would notice is *verify*, as is the usual 4× limit.
- Multiplayer cannot accelerate time in normal play, so a server mission never sees this.

None of this is a defect to fix for 2.0. It is a reason not to benchmark at speed, and a note for anyone who moves a timer between CBA and `time`.

## Which runs used which mission

Runs on different mission digests are never pooled for spread or noise. The analyzer refuses to.

| Mission digest | Harness | Runs in this report |
| --- | --- | --- |
| `94e4cef1e9b8` | `9dcc7c4` to `d69ec48` | Both reference panels' first pair of runs, the coordinator's same-build control, the positive control, `solo1`, the replays `inv2` and `inv4` |
| `0e47ec515f62` | `07f2021`, with the `fpsmin` correction | `heavy3` (the spread **for future runs**), `heavy4`, the plan series, `plan60`, `init60`, `haltpos`, `hcls` |
| `98c6672c5c60`, `53a941be02e0` | trial merges of this branch with the teamfight harness and with `master` `d425d3a` | `final_merge`, its repeat, the merged 24v24 pair `ab1-68fc84b2f5fa` |
| `772496244dcb` | `944039d` | The larger-fights baseline's same-build panel, used in the floor table |
| Others | the teamfight harness's later observer | The late-stall study's rerun at both caps |

The 24v24 controls and panels therefore stay comparable with each other. On `master` after both merges the digest is new again (below), so the first series there needs its own same-build control.

## Decisions and criteria

- **Frame rate, step one, now:** every new benchmark series and its same-build control run with `--idle-fps 60`. Series in progress finish at the cap they started with.
- **Step two, after the series in progress end:** make 60 the default in `server.cfg`, so that nobody has to remember the option. That changes the configuration digest and ends pooling with every older run, so do it at a natural break. Nothing found here speaks against it.
- **Test suites** may run at 60 too (`--idle-fps 60 --limit-fps 60`). Nothing fails there that passes at stock rates. Keep stock rates as the default: a client shard at 950 fps and a server at 60 are both conditions a mission can meet, and the gain in clean runs is not shown.
- **Slow servers.** `--idle-fps 40` lies between the 10th and 25th percentile of a live dedicated server in fights. Not run. Since nothing changed between 30 and 60, I would run it only for a behaviour that depends on route answers or on callbacks with a short window, which the audit names.
- **Written plan:** make it the default for `--hc` without `-k`. Go back if a test fails under it in more than one run in ten, passes alone, and does not fail as often under the old packing. `test_halt_position` is the one to watch (3 of 28 against 1 of 18).
- **Reserve:** 8 GiB. Raise it if a run ever ends for lack of memory (container exit 137) or a server without load shows memory stalls.
- **Launch pacing and 2×:** dropped.

## Merge request

**`claude/harness_speed` into `master` `d425d3a`,** which already holds the teamfight harness and the 1.29 release preparation. It merges without a conflict. Tools and documents only. Nothing under `addons/`.

**What you get**

- Three options, each off by default: `--idle-fps N`, `--limit-fps N`, `--step-trace`. Runs record their frame rate, and the analyzer refuses to mix caps.
- `--fixed-shards` and the written shard plan.
- `b215c6a`: `test_hc_long_strides` late in its shard of the written plan. Touches nothing but that plan.
- Two commits that change an ordinary run, each on its own so that it can be reviewed or left out alone:
  - `07f2021`: `fpsmin` leaves out a test's first second, and `PERF` lines end with the longest frame (`maxms`) and its second (`maxat`).
  - `0ea1f41`: the scheduler keeps at most 8 GiB free.
- The contributor's two studies, this report and its scripts.

**Digests.** Computed from each tree with the harness's own functions, and confirmed for the branch by one small benchmark from `07f2021` and from the base `9dcc7c4` (`ab1-eac7577dd7ab`, `ab1-2a0926ea6a03`).

| Digest | `736799c`, before both | `master` `d425d3a` | with this branch |
| --- | --- | --- | --- |
| Mission | `13181692a877` | `003e240103b4` | **`53a941be02e0`** |
| Server configuration, stock | `0d64c55dd1b3` | same | same |
| Mod PBO | `a918cb01fe14` | `c8271c2bdcb7` | same as `d425d3a` |
| `addons/` tree | `7bdf37877ec9` | `298011609452` | same as `d425d3a` |
| Benchmark plan (`plan.json`), same command | `748d2111de91` | not changed by this branch | |
| Suite shards without `--fixed-shards` | from the timing cache | same | same |

- With `--idle-fps 30` the configuration is `e9cb76a94d41`, with 60 `c44bac70b909`. Both are new and only appear when asked for.
- The mission changes on `master` come from the teamfight harness (`f29c1d237524`) and then from the version number in `test_settings_init`. The PBO changes with the version number.
- Without `07f2021` this branch would leave the mission digest at `003e240103b4`.
- **After the merge** no run on `master` may use an older run as its noise reference. The first series needs a fresh same-build control.

**Checks**

Two trial merges: **A** with `736799c` and the teamfight tip `81bfa9a` (mission `98c6672c5c60`), and **B** with `master` `d425d3a` (mission `53a941be02e0`), which differs from A in the version number and documents.

| Check | A | B |
| --- | --- | --- |
| `hemtt check`, `hemtt build --no-bin` | Pass | Pass |
| `python3 tools/run_tests.py self-test` | Pass | Pass |
| `python3 tools/test_analyze_benchmarks.py`, `test_teamfight_tools.py` | 56 and 9 tests pass (one of the 9 skipped: no node here) | Same |
| Full runs, `--hc --fixed-shards -j auto` | Four: 91 of 91 in three, one failed `test_hc_locality`. 158 to 164 s | One: 91 of 91. 161 s |
| Full run on the default plan, `--hc -j auto` | One: 90 of 91, `test_cover_intents` failed. 329 s | Not run |
| Script errors in all of these | 0 | 0 |
| One 24v24 pair at 60 (`ab1-68fc84b2f5fa`, with the teamfight tip `982aa29`, before the order correction) | 61.6 fps, longest frame 48 to 54 ms, read by both branches' tools | Not run |

`tools/AGENTS.md` merges by itself, but one sentence of the teamfight harness is then out of date: "a harness `fpsmin` near 4 at 30 fps is the mission's loading frame". That holds only for runs made before `07f2021`. Afterwards judge by `fps`, `ratiomin` and `maxms`.

**Costs and risks**

- About 700 lines in `tools/`, most of them options, records and self-tests.
- The shard plan is a file to regenerate when a test is registered. The self-test says so.
- Checkouts with the old scheduler rule wait behind runs with the new one until they take the new `master`.

**Not checked.** The options on a host other than this one since the first round. A non-VR world with `--idle-fps`. The written plan with fewer than 8 workers other than 4.

## What could not be settled

- Whether v1.25's or master's leader stall differs between the caps by less than about 25 s per mission.
- `test_perception`'s single failure, and why `test_halt_position` fails only late in a mission.
- What switches the client's setting back on in the first seconds of a mission. The effect is measured, the cause inferred.
- Why three of nine hops last 0.1 s longer at 60.
- The scripted scenes of `bench_steady_travel`, `bench_close_awareness`, `bench_halt_cover` and `bench_peek_return` at 60, and any behaviour at 40.
- Whether these figures hold on a live server with players, a Headless Client that owns the fighting squads, or hours of mission time.
