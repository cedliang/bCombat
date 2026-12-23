# Benchmark frame rate at normal speed

[Research queue](README.md) · [Original acceleration study](time_acceleration.md) · [Engine](engine_builds/2.22.154089.md) · 23 December 2026

**Trial 1× with an idle cap of 60 for new no-client benchmarks that stand in for a live dedicated server.** The [check of such a server](#a-live-dedicated-server) changed the recommendation after the original comparison. Keep 50 as the lightly loaded connected-default reference and 30 for reproducing the existing benchmark series. At normal speed, doubling the measured frame rate barely moved the estimated benefit of Keep Moving Under Fire in the matched comparison. It changed the steps of a turn and cost more CPU. The CPU spikes came mostly from launching servers together. See the [timing study](#when-the-host-is-busy), [replay instructions](probes/time_acceleration/README.md#normal-speed-and-host-cpu) and [coordinator handoff](probes/time_acceleration/HANDOFF.md).

## Question and design

Would moving from an empty server at 30 FPS to one at 60 explain the smaller gain in cover arrivals seen at accelerated speed? Which setting is a better reference for a connected server?

Use the original [squad ambush](../../tools/test_harness/bcombat_test.VR/bench/bench_steady_travel.sqf), at 1× throughout. Compare the parent of Keep Moving Under Fire (`72629aa`) against the merged build (`6eb6de8`). First fill the missing 1×, 60 FPS cell using the original three pairs and two parent/parent comparisons. Keep those pilots separate from four new batches. In each batch, run both empty-server caps concurrently with three pairs at each cap and alternate launch order. Hold the fixture, startup options and builds fixed. Use the idle client to check how the connected server differs at a specified cap and under its own default. No human client or mission framework.

Primary outcome is the change in the reported share of completed cover walks reaching a hold or arrival. Each mission contributes the mean of its two squad rows. The movement log supplies the end state. A walk still open at cutoff is absent from the denominator. The change in the build difference between caps matters as well as changes in the absolute results for both builds. Check walk counts, stops, timeouts, contact, route preservation, elapsed time, measured frame cadence and same-build noise. Treat shared batches as clusters.

## Which frame rate does the benchmark represent?

[Bohemia documents an empty-server cap of 30, configurable from 5 to 60 FPS](https://community.bistudio.com/wiki?title=Arma_3%3A_Server_Config_File). The [2.22 change log](https://dev.arma3.com/post/spotrep-00120) records the addition of `idleFPSLimit`. The [connected dedicated server default is 50 FPS](https://community.bistudio.com/wiki/Arma_3%3A_Startup_Parameters) when no `-limitFPS` override is supplied. The owner's workload may be too heavy to reach that ceiling. The player's graphics frame rate is a different measurement.

The [current launcher](../../tools/run_tests.py) supplies `-limitFPS=1000` to the dedicated server. The [test configuration](../../tools/test_harness/server.cfg) leaves the idle cap unspecified. An ordinary A/B worker has no client and the idle cap applies. Raising the startup limit alone cannot buy more idle frames. Changing the idle cap only affects the empty part of a server's life. The connected HC workers are a separate question.

## The missing comparison

Same pilot layout as the acceleration study, three parent/merged worker pairs and two parent/parent pairs at each setting. VR on Linux 2.22.154089 Stable with CBA 3.20.0.261124. Nominal 60 produced about 62 actual frames per second on this host. Elapsed time covers dispatch including boot and shutdown. The 30 FPS pilot is the original observation.

| Speed · idle cap | Parent → merged | Gain | Elapsed |
| --- | ---: | ---: | ---: |
| 1× · 30 | 65.5% → 93.7% | +28.2 pp | 94 s |
| 1× · 60 | 62.8% → 92.3% | +29.5 pp | 95 s |
| 2× · 30 | 67.8% → 93.7% | +25.8 pp | 56 s |
| 2× · 60 | 80.0% → 95.7% | +15.7 pp | 56 s |

The new 1× comparison is `ab1-c6535715ef60` with control `ab1-8e432a740d2b`. See the [original comparisons](time_acceleration.md#does-the-build-comparison-survive) for the other three. These small, separate samples do not isolate an interaction between clock speed and frame rate. The simultaneous comparisons below address the frame-rate question at 1×.

## Four concurrent comparisons at normal speed

Each row uses six fresh servers per setting, three per build. The IDs refer to local A/B output. A positive change in the last column means a larger build difference at the higher cap.

| Batch | 30 FPS run | Gain | 60 FPS run | Gain | Change |
| --- | --- | ---: | --- | ---: | ---: |
| 1 | `ab1-d19b14810b24` | +13.83 pp | `ab1-637fecf54603` | +15.83 pp | +2.00 pp |
| 2 | `ab1-0c45b08a38d0` | +26.50 pp | `ab1-89133d1e7cb5` | +25.33 pp | −1.17 pp |
| 3 | `ab1-6400984194d2` | +19.67 pp | `ab1-9aebf90bc2b5` | +17.33 pp | −2.33 pp |
| 4 | `ab1-9887303c34ad` | +26.17 pp | `ab1-e8286aeabc7f` | +23.17 pp | −3.00 pp |

| At 1×, 12 pairs per setting | Stock | Idle limit 60 |
| --- | ---: | ---: |
| Measured FPS | 30.10–30.15 | 62.04–62.19 |
| Mean benchmark wall time | 77.53 s | 77.59 s |
| Whole A/B dispatch | 97–98 s | 97 s |
| Walks per squad, parent → merged | 12.21 → 11.17 | 11.63 → 11.13 |
| Reached cover | 73.08% → 94.63% | 76.00% → 96.42% |
| Build difference, before rounding | +21.54 pp | +20.42 pp |
| Positive pairs | 10/12 | 12/12 |
| Timeouts | 18.88% → 0.63% | 18.38% → 0.42% |
| Walks lasting at least 8 s | 42.08% → 11.63% | 37.13% → 7.08% |
| Stops of at least 2.5 s per squad | 3.21 → 0.29 | 3.08 → 0.29 |
| Time stationary | 39.50% → 32.04% | 38.33% → 30.04% |

Raising the cap shifted the parent by +2.92 points and the merged build by +1.79. The estimated gain shrank by **1.13 points**. Leaving out any one batch gave −2.17 to −0.50 points. A descriptive paired t interval over the four batch differences is −4.65 to +2.40 points at 95%. Four batches provide little evidence about how repeatable that interval is. One batch gave roughly +15 points at **both** settings. Single-pair results varied from −0.5 to +42.5 at stock and +11 to +36.5 with the higher cap. The two 60 FPS parent/parent pairs gave −10 and +9 points. These observations give little reason to blame the frame rate alone for the earlier smaller gain. They do not establish interchangeability for other fights or small effects.

The [analyzer](../../tools/benchmark_analysis.md#standard-behaviour-review) checked the original manifests separately per configuration. All 15 inputs across the pilots, four batches and calibration were eligible, with all eight metrics measured on both sides. All lanes reached contact and retained the recorded route. All isolation counters were zero. The paired summary keeps the four new batches separate from the pilots and controls. Config and mission digests matched within each setting. Both no-client settings used the same mission. PBO digest prefixes were `6f4fe6d69ba5` and `a918cb01fe14`.

## Choosing a reference

Two fresh servers per cap ran timers, a delayed cover retry, three long turns and three four-on-four encounters. At 1×, stock, 50, 60, 120 and 1000 produced approximately **30.11, 49.71, 62.04, 62.07 and 62.05 FPS** respectively, averaging the rate for each case. The last two were probes outside the documented range. All retry callbacks were in time. The large turns took 14, 23 and 29 steering frames at stock, 50 and 60. The delay to requesting movement went from about 0.43 to 0.44 to 0.45 seconds. The [hop observer](../../tools/test_harness/bcombat_test.VR/tests/hop_motion_helpers.sqf) therefore sees a real change in the number of frames even where elapsed time is similar.

At 50 the empty A/B servers achieved 49.71–49.75 FPS. Removing the launcher's override and connecting an idle HC gave 49.72–49.74. These were three A/B pairs without a client and one with a client. The HC owned zero units at both checks. The fresh empty gain of +12.5 points and connected gain of +32 came with a −28 point difference on the single empty parent/parent pair. Use this small calibration to establish cadence only. Matching a cap cannot recreate network traffic, a human player, HC locality or a busy public mission. The calibration IDs are `ab1-55317111e775`, `ab1-46c3a92191bd` and `ab1-90d10f09172a`.

### A live dedicated server

The first recommendation of 50 targeted the default connected server. Subsequent inspection of a live dedicated server confirmed `-limitFPS=1000` on the server and its Headless Clients. Its launch configuration raises the cap. Its mission framework logs `ServerFPS` from [diag_fps](https://community.bistudio.com/wiki/diag_fps), a rolling 16-frame average. The number represents server frames per wall second. It says nothing directly about which machine owns a particular soldier.

The retained 15–17 December 2026 samples have a median spacing of 30 seconds. Across 299 readings the median was 70.18 FPS, the range 22.57–170.21 and 199 readings exceeded 60. With at least 200 units (`AllUnits`) the median was 59.59 across 182 readings. With 300–399 units it was 52.55 across 88. A reported peak of 500 was possible under the launch setting but absent from this sample. These are intermittent snapshots from one server. They motivate 60 as a practical target for these benchmarks, with slower sensitivity checks. They cannot establish a universal server frame rate or reproduce HC ownership, networking or load. The [handoff](probes/time_acceleration/HANDOFF.md) identifies the numeric extract and the earlier archives.

## When the host is busy

The screenshot has no clock or worker IDs. To reproduce its pattern, launch fresh, synchronized workers running the same ambush on `6eb6de8`. Each worker has two squads of six and two sets of four opponents. Use an independent [100 ms host sampler](probes/time_acceleration/host_cpu.py) on the i5-11400 with 12 logical CPUs. Check the total against each container's cumulative CPU seconds sampled approximately every 250 ms. Include the sampler and engine in the container counts. This method cannot separate individual SQF functions, native AI or other engine work.

The [reader](probes/time_acceleration/cpu_phases.py) uses host uptime and the order of lines in each server log. A timestamp is the midpoint between the counter samples bracketing the event. Use only host samples wholly inside the phase on **every** server. Startup runs from the last worker's first sample to the first mission read. Approach runs from scenario setup to first contact. Combat runs from the last squad entering contact until the first ambushers are removed. Recovery starts when every ambusher is gone and ends before the first squad finishes. These windows omit transitions. Percentages are shares of the whole host, including unrelated work.

For example, in the stock batch worker 1 began close to 02:32:00 UTC. The server reported `Dedicated host created` at 02:32:07 and `Mission … read from bank` at 02:32:16. CBA preInit and `Game started` followed in the same second. Scenario setup came at 02:32:17. The squads encountered the ambush at 02:32:32 and 02:32:34, the opponents disappeared at 02:33:17 and 02:33:19, and the trial ended at 02:33:34. The game ran for most of the low part of the graph. The higher stretch within that part coincided with combat.

### Host CPU by phase

12 simultaneous dedicated servers without clients, except the one-worker control. Each row is one batch. Cells give mean host CPU busy. The last two columns use the 100 ms samples during combat.

| Speed · idle cap | Startup | Approach | Combat | Recovery | Combat p95 | Combat peak |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1× · stock | 99.8% | 5.3% | 19.2% | 8.2% | 25.4% | 40.7% |
| 1× · 50 | 99.8% | 7.0% | 23.8% | 12.2% | 30.8% | 44.1% |
| 1× · 60, repeat | 99.8% | 8.1% | 25.2% | 14.0% | 32.8% | 45.5% |
| 2× · 60 | 99.8% | 9.8% | 42.0% | 15.3% | 58.0% | 70.8% |
| 4× · 60 | 99.9% | 15.3% | 76.3% | 18.1% | 98.3% | 98.3% |
| 1× · stock, one worker | 9.0% | 2.6% | 4.2% | 2.9% | 6.1% | 10.3% |
| 1× · 60, first run with other activity | 99.8% | 19.0% | 24.2% | 12.1% | 30.5% | 37.8% |

The container counters confirm the shape. In the stock batch, the 12 containers together used 11.69 logical CPUs during startup, 0.61 on approach, 2.20 during combat and 0.93 in recovery. During the first 60 FPS approach, host utilization reached 66.7% and averaged 19.0% while the containers averaged only 0.89 logical CPUs, about 7.5% of capacity. Other work overlapped that run. The repeat averaged 8.1% on the host with 0.84 CPUs in the containers. Use the repeat for the main comparison. A host graph alone can misattribute a burst.

### Overhead per server

Mean wall time in seconds and CPU in CPU-seconds. Boot covers the first in-container counter sample through `Game started`. Mission CPU covers that marker through suite completion. Case wall time is the SQF measurement between case entry and exit. Worker wall time includes Docker launch and shutdown.

| Speed · cap | Boot wall | Boot CPU | Mission CPU | Case wall | Worker wall | Actual FPS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1× · stock | 16.40 | 15.86 | 10.50 | 77.54 | 96.75 | 30.12 |
| 1× · 50 | 16.25 | 15.73 | 13.46 | 77.61 | 96.65 | 49.73 |
| 1× · 60, repeat | 16.36 | 15.93 | 14.39 | 77.57 | 96.72 | 62.07 |
| 2× · 60 | 16.40 | 15.91 | 11.39 | 38.85 | 57.79 | 62.04 |
| 4× · 60 | 16.31 | 15.82 | 10.16 | 19.55 | 38.37 | 60.28 |
| 1× · stock, one worker | 7.65 | 7.56 | 26.10 | 77.34 | 87.30 | 29.98 |
| 1× · 60, first run with other activity | 20.67 | 16.78 | 14.15 | 77.96 | 101.42 | 62.00 |

**The spike mostly precedes mission initialization.** Stock workers spent 15.32 of 15.86 boot CPU-seconds before the mission read, about 97%. Starting a fresh server accounted for about 60% of measured container CPU through the end of the suite. The clock hook starts after CBA readiness, so it cannot shorten this part. At fixed concurrency and light background load the boot cost was similar across all five speed and cap combinations. The single worker booted much sooner but accumulated more CPU time during the mission. These counters do not identify the cause. Avoid multiplying a single server's costs by the number of workers.

**Combat has headroom at 1×, including at 60.** The repeat cost about 37% more CPU during the mission than stock and about 15% more through the end of the suite. The 2× case retained about 31 frames per mission second. At 4× the actual speed averaged 3.965× and about 15 frames per mission second. Of 14,141 steps, 247 reached 99.9 ms or longer, against zero at 2×. The host approached saturation during the fight itself. The [clock and retry problems](time_acceleration.md#what-follows-the-faster-clock) also apply when CPU is available.

### Checks and limits

The series contains 7,467 host intervals, median 100 ms, range 95.6–104.4 ms. Two captures were joined during the break after the single worker. About 53 ms between intervals are uncovered there. The 876 log events across 73 workers were bracketed within 0.50 s, usually 0.25–0.26 s. The 146 ambush lanes all reached contact and preserved the route. No isolation violations or harness script errors. The [allowlisted Linux startup warning](../../tools/run_tests.py) for `a3_characters_f` and stock animation messages appeared. The 73 fresh worker runs are separate from the paired build results and idle-cap sweep. These are performance samples for one fixture. They do not establish a universal concurrency limit, a human playtest outcome or a passing regression suite.

## Recommendation for the harness

1. Trial `idleFPSLimit = 60;` in a separate 1× benchmark configuration for this deployment. Keep the existing 1×, 30 FPS comparisons reproducible. Use 50 for the default lightly loaded connected server. Measure and report actual server FPS, speed and step distribution. Keep A/A and A/B on the same configuration. Re-establish controls before moving a historical baseline. Above 60 brought no additional frames without a client.
2. Retain 1× for decisions and timing checks. Use 2×, cap 60 for selected screening after validation. Extra CPU does not make CBA deadlines follow accelerated mission time. There is no need to attach an idle HC solely to achieve 50 or 60.
3. For throughput, test **staggered launches** or packing compatible cases into fewer fresh starts. The [scheduler](../../tools/harness_scheduler.py) already accounts for boot slots and live memory separately. Compare completed cases per hour, peak memory, achieved frame cadence during other workers' boots and unchanged outcomes. Increasing the live worker count from average CPU alone risks interference from the next startup burst. The benefit of a different schedule is unmeasured.

The production launcher, default configuration, addon and test registry are unchanged.
