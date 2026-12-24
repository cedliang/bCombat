# Accelerating the bCombat test servers

[Research queue](README.md) · 23 December 2026 · `6eb6de8` · [Engine](engine_builds/2.22.154089.md) · [Probes and replay](probes/time_acceleration/README.md)

## Answer

**Keep the official suite and decision benchmarks at 1×.** A 2× dedicated server with `idleFPSLimit = 60` is useful for screening large effects in selected benchmarks. It can run twice as much mission time with roughly the normal number of frames per mission second. It also eliminates the normal time window for a reactive cover retry and doubles the time taken to start a large turn. A dummy client cannot fix either clock mismatch. Treat fast results as a reason to investigate at 1×.

**First speed up the regression suite by splitting the HC work.** Its single worker took 351 s. When the same eight tests ran on three fresh server/HC pairs at 1×, the longest took 147 s. This was a separate [scheduling trial](#ordinary-regression-baseline). A full-suite speedup remains to be measured.

## Question and scope

The pilot observed a transient speed change on calling `setAccTime`, sustained by repeating it each frame. The study separated fewer frames per mission second, mismatched clocks and the presence of a client. It compared the [2.22 server setting](https://dev.arma3.com/post/spotrep-00120) for empty servers with an actual idle Headless Client (HC).

Arma 3 2.22.154089 Stable Linux x64, CBA 3.20.0.261124, HEMTT 1.22.0, i5-11400, 12 logical CPUs and 62.6 GiB RAM. Regular VR at noon, normal test mission settings, fresh servers, same build unless specified. The probes used 143 missions, including two final clock checks and twelve with an isolated steering intervention or its recompiled control. The build comparisons used another 40. Together these exercised 13 scenarios from seven benchmark files. The normal regression runs below are separate. The [replay guide](probes/time_acceleration/README.md) lists case order, instrumentation and commands. Each batch ran on a shared host under the harness admission limits. Lanes in a mission share a clock. Distinguish the reproducible deadline and steering results from the small samples of live fights. No production changes or human playtests.

## Mechanism

[Bohemia documents the command as disabled in multiplayer](https://community.bistudio.com/wiki/setAccTime). On this engine, a single call could change the next interval, then the coefficient returned to 1. Repeating it in an `EachFrame` handler on the server sustained the change. A previous ten-second pilot saw no sustained change from a single call. The current [observer](probes/time_acceleration/clock.sqf) measures the thing that matters for a benchmark, elapsed `time` divided by elapsed `diag_tickTime`. Leave the clock alone during startup and remove the handler at the end.

### What follows the faster clock?

[Timers](probes/time_acceleration/timers.sqf) and [retry](probes/time_acceleration/retry.sqf) on the dedicated server. One sample per cell below. All durations in **mission seconds**. The retry column shows the delay from the original request to the actual bCombat callback. The periodic column measures a CBA handler registered at 0.1 seconds. The HC below stayed at 1× with no AI assigned to it. Caps are requested values.

| Speed · FPS cap | Frames / mission s | Sleep 2 | 1 s test timeout | 2 s CBA delay | Periodic | Cover retry |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1× · 30 | 30 | 2.03 | 1.03 | 2.03 | 0.100 | 2.12 |
| 1× · 15 | 15 | 2.06 | 1.06 | 2.06 | 0.100 | 2.13 |
| 2× · 30 | 15 | 2.00 | 2.05 | 4.05 | 0.199 | 4.24 |
| 2× · 60 | 31 | 2.03 | 2.03 | 4.03 | 0.199 | 4.21 |
| 4× · 30 | 10 | 2.00 | 3.10 | 6.10 | 0.300 | 6.40 |
| 4× · 120 with HC | 31 | 2.00 | 4.01 | 8.00 | 0.400 | 8.41 |

**An eligible time window disappears.** The [reactive cover retry](../../addons/main/lib/task.sqf) uses `CBA_fnc_waitAndExecute` after 2.1 s. It requires the clock to be at least 2.05 and strictly below 4 mission seconds after scheduling. The probe staged a prior attack, checked that the same request was still current, and forwarded the callback into the real handler. The time guard passed at 1×, even at 15 FPS. It failed at 2× and above, even with the frame count restored. The second batch reproduced the split. A final check recorded 2.127 s at 1× and 4.212 s at 2× with the raised cap. At 1.5× with a cap of 45 the check ran at 3.16 s, still inside but a second later than normal. The quiet actor had no enemy. This establishes which callbacks could still act on time, without claiming that a soldier would otherwise have retried or how often it happens in combat.

**Several subsystems mix clocks.** `serverTime`, `CBA_missionTime` and the sum of `diag_deltaTime` advanced roughly with wall time. [Suppression and line-of-fire monitoring](../../addons/main/lib/suppression.sqf) register nonzero CBA periods. The 0.2 s observer averaged 0.40 mission seconds at 2× and 0.80 at full 4×. [Position reviews and ATTACK checks](../../addons/main/lib/owner.sqf) schedule callbacks against mission deadlines. Expiry and interrupted throw cleanup in [task.sqf](../../addons/main/lib/task.sqf) also use delayed CBA execution. A zero-period handler or a condition that explicitly checks `time` has different exposure. How often these paths change an actual fight remains open.

**Test timeouts expand.** At the tested revision 80 of 91 `test_*.sqf` files and 17 of 42 `bench_*.sqf` files directly reference [BCT_waitUntil](../../tools/test_harness/bcombat_test.VR/tests/helpers.sqf). It sleeps in mission time and checks a wall deadline. A late success can therefore pass at speed. The counts omit indirect calls and include waits that normally succeed immediately. A host watchdog must still use wall time.

### Frame rate and the idle client

The [A/B launcher](../../tools/run_tests.py) normally runs without an HC and already passes `-limitFPS=1000`. Its empty servers ran near 30 FPS. Setting `idleFPSLimit = 60;` in a disposable copy of [server.cfg](../../tools/test_harness/server.cfg) gave about 62 FPS. Requests for 120 and 1000 without a client also gave about 62. At the default cap, requested 4× advanced about 3.01 mission seconds per wall second. All 101 steps of the timer probe were about 100 ms while daylight advanced at 4×. A step ceiling fits these observations. Treat the measured rates as build and workload specific.

An idle HC lifted the empty-server limit. At requested 4× with `-limitFPS=120` the server ran around 124 FPS, about 31 frames per mission second. With the usual 1000 setting a four-duel fixture reached 939 FPS and 235 frames per mission second. More frames did not repair the callback delays. Sending the acceleration only to the server left it about 84 mission seconds ahead of the dummy after the 110 s formation fixture. The idle client reported zero local units at the initial and final checks. No AI transfer was tested at speed.

In the same 60 FPS duel and turn batch, adding the dummy at 2× cost about 4 s end to end (33.8 to 37.6 s). Mean container CPU during measurement rose from 0.13 to 0.19 logical cores, sampled anonymous memory from 1,121 to 2,163 MiB. At 4×, the high-cap dummy used 0.58 cores against 0.21 for the 60 FPS empty server in the same batch. Both finished the duel in 7.7 s. These are short, shared-host samples. The [scheduler](../../tools/harness_scheduler.py) must reserve a second process regardless of utilization. Use the dummy for a question about clients or high FPS.

## Does the build comparison survive?

For the separate 30 versus 60 FPS comparison with every server at 1×, see [Frame rate at normal speed](benchmark_frame_rate.md).

[Keep Moving Under Fire](../plans/steady_travel.md#integration-on-master) was a known large change. In [the ambush](../../tools/test_harness/bcombat_test.VR/bench/bench_steady_travel.sqf) two squads of six advance in separate lanes. Four previously unseen opponents ambush each squad, then disappear after 45 mission seconds. Compare `72629aa`, the merge's first parent, to `6eb6de8`. For each rate, three independent A/B worker pairs and two parent/parent pairs. Two squad rows per worker. The primary outcome is the mean of the emitted squad fractions of completed walks that reached cover. Each squad counts once regardless of the number of walks. Elapsed is the runner's whole A/B dispatch, including queue, startup and shutdown. Pre-build time is excluded.

| Request · FPS cap | Wall s | Parent → merged | Difference across three pairs | Parent/parent differences | Stops ≥ 2.5 s per squad |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1× · 30 | 94 | 65.5% → 93.7% | +19.5 to +41.0 pp | +1.0 to +2.5 pp | 2.67 → 0.17 |
| 2× · 30 | 56 | 67.8% → 93.7% | +15.5 to +37.5 pp | −21.5 to −13.5 pp | 4.83 → 0.17 |
| 2× · 60 | 56 | 80.0% → 95.7% | +5.5 to +26.5 pp | +3.0 to +3.5 pp | 3.00 → 0.33 |
| 4× · 60 | 37 | 79.7% → 96.2% | +13.0 to +19.5 pp | −0.5 to +5.5 pp | 4.50 → 1.33 |

**All twelve A/B pairs favoured the merged build on arrival.** The size varied. The gain was 28.2 percentage points at normal speed, 25.8 at 2× with the stock cap, 15.7 at 2× with the raised cap and 16.5 at 4×. The parent did better in the last two samples. The rows cannot distinguish luck from bias. At 2× with the ordinary cap, two copies of the parent alone differed by 17.5 points on arrival. At 4× the mean timeout difference between builds was −13.2 points and the same-build difference was +12.5 points. A/A was just two pairs per rate. A smaller effect could easily mislead. Every lane saw contact and retained the recorded route. All eight metrics had complete coverage, including walk count, slow walks, stops and still time.

[Analyzer](../../tools/benchmark_analysis.md) accepted each pair of runs separately with no exclusions. Each speed changed the mission digest. The raised cap also changed the config digest. Matching A/A and A/B within a speed used the same mission and config. The benchmark checkout was marked dirty for this research. Git-built addon PBO digests began `6f4fe6d69ba5` and `a918cb01fe14` throughout.

| Speed · FPS cap | A/B | A/A | Mean in-mission wall s per A/B worker | Frames per mission s |
| --- | --- | --- | ---: | ---: |
| 1× · 30 | `ab1-9ea4a1605cb1` | `ab1-d09180f0fd51` | 77.6 | 30.1 |
| 2× · 30 | `ab1-6f31a315e85f` | `ab1-dcb6df1bb1b6` | 39.0 | 15.1 |
| 2× · 60 | `ab1-379bf46fc41f` | `ab1-be224e331deb` | 38.7 | 31.0 |
| 4× · 60 | `ab1-70bbcd9a5deb` | `ab1-eec74ebcd01f` | 19.4 | 15.5 |

## Where results moved

- **Orders.** In [launch_move, launch_stop and launch_clear](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_launch.sqf), all four movement paths per case had the expected physical outcome in all eight configurations in the second movement batch. In five more fresh missions per rate, all 60 outcomes per rate agreed at 1× and at 2× with the 60 cap. The replacement orders prevented the stale launch and the controls moved. Mean worker time fell from 41.3 to 28.7 s, including startup. This is a candidate for early screening. There was no deliberately broken build in this test, so its ability to detect a regression at speed is unproven.
- **Formation.** [Six soldiers on a quiet MOVE](../../tools/test_harness/bcombat_test.VR/bench/bench_formation.sqf) travelled north before an edit east. In all 100 lanes across 25 missions the leader's final expected destination was within 3 m of the edit. In the first two batches mean northward gain was 116 m at normal speed, 108 at 2× stock, 99 at 2× with 60, 95 at 4× stock, 106 at 4× with 120 requested and 116 at 4× with the 120-cap dummy. Each mean uses two starts of four squads. In a third batch with the same 60 cap on both servers the dummy changed 111 to 102 m at 2× and 105.3 to 105.9 at 4×. The 2× empty result itself moved by 12 m between samples. Adding a client does not reliably restore travel even when the order survives.
- **Throwables.** The two [throw](../../tools/test_harness/bcombat_test.VR/bench/bench_throw.sqf) cases ran after the turns. Mean task release after a static throw took 0.084 mission seconds at 1×, 0.111 at 2× with a 60 cap, 0.225 at requested 4× with the ordinary cap and 0.105 at 4× with the 120-cap HC. Eight throws per condition from two missions. This short delay appears particularly sensitive to sampling resolution. Mean landing error in those conditions ranged from 9.5 to 10.4 m. Neither a timing guarantee nor a validation of grenade physics follows.
- **Live fire.** In [open_200m](../../tools/test_harness/bcombat_test.VR/bench/bench_contact.sqf) each rate had two starts with three four-on-four encounters per start. Averaging the two sides, mean first-shot observations were 8.67 s at 1×, 7.82 at 2× stock, 7.38 at 2× with 60, 8.22 at 4× with 60 and 7.62 at 4× with the 120-cap HC. Respective rounds per soldier were 14.1, 15.2, 14.0, 18.3 and 13.1. The fixture polls after 0.5 s sleeps. The earlier pilot's drop in rounds at 2× stock reversed here. In the [invulnerable 40 m duels](../../tools/test_harness/bcombat_test.VR/bench/bench_evasive_cover.sqf) too, four concurrent lanes per worker gave widely varying counts. There is no reliable conversion for fire timing, volume or casualty outcomes in this sample.

### Separating frames from turn time

[Long turns](../../tools/test_harness/bcombat_test.VR/bench/bench_hop.sqf) supply three headings (90°, 179° and −179°). The [observer](../../tools/test_harness/bcombat_test.VR/tests/hop_motion_helpers.sqf) records delay to the first animation request. In the two movement batches, the mean delay was 0.33 mission seconds at 1×, 0.68 at 2× with the 60 cap, and 1.38 at 4× with the 120-cap dummy, even though all three had about 30 frames per mission second. At 4× with the high-cap dummy the separate duel batch saw 1.39 s even with over 230 frames per mission second.

Before the first step [hop steering](../../addons/main/lib/hop.sqf) caps each increment by `diag_deltaTime`, 50 ms and 12°. The diagnostic recompiled only that function in a disposable mission. It multiplied only this delta input by one (control) or by the requested factor. Each cell is one fresh mission with three turns. All 36 assignments reached the spot. No change was made to the addon.

| Speed · FPS cap | Control delay, mission s | Scaled delta delay, mission s |
| --- | ---: | ---: |
| 1× · 30 | 0.333 | 0.334 |
| 1× · 15 | 0.553 | 0.554 |
| 2× · 30 | 0.663 | 0.554 |
| 2× · 60 | 0.688 | 0.352 |
| 4× · 60 | 1.373 | 0.576 |
| 4× · 120 with HC | 1.391 | 0.373 |

**Both effects matter.** Changing one clock input removed most of the delay when frames were plentiful. At about 15 frames per mission second, the 12° limit still bound the turn. The residual delay resembled 1× with a 15 cap. This isolates the start of a turn. It does not correct other actions, CBA or native AI. Do not benchmark a rewritten controller as the original build.

## Can accelerated tests replace a normal pass?

The six unmodified [test files](../../tools/test_harness/bcombat_test.VR/tests/) ran in a fixed order in eight fresh missions with only the wrapper changing. Treat each failed assertion as evidence to investigate. The [replay](probes/time_acceleration/README.md) gives the exact order. Script errors, skips and unfinished cases were checked separately.

| Test | First batch | New missions with this test alone |
| --- | --- | --- |
| Suppression FSM, throwables, lost contact | Each 8/8 | No isolated rerun |
| Hop motion | 7/8 | 3/3 at 1×, 3/3 at 2×, 2/3 at 4× |
| Steady travel | 2/8 | 3/3 each at 1×, 1.5×, 2× and 4× |
| Line-of-fire crossing | 6/8 | 3/3 each at 1×, 2× and 4× |

The isolated reruns used a 30 cap at 1×, 45 at 1.5× and 60 at the higher speeds, no HC. Seven of eight mixed missions failed at least one check. The ordinary 1× mission also failed. Its interrupted move had not returned targeting at the check. The same failure class appeared at five accelerated settings. Mission history or timing can matter. The reruns do not identify the cause or demonstrate a regression.

- The reproducible movement discrepancy was narrow. The 30° moving turn exceeded the 0.4 m lateral bound at 4× twice, 0.403069 m in the sequence and 0.402733 m alone. In the first batch a requested empty-server cap of 120 achieved roughly 62 FPS, like the isolated 60 cap.
- At requested 4× with the ordinary cap and with the 120-cap dummy, the line-of-fire fixture failed to release the inhibit after a friendly crossed. Later checks in the same sequence saw extra shots. The multiple assertions came from two affected missions. Neither exact configuration was in the isolated 60-cap reruns. Do not infer a live friendly-fire rate.
- At normal speed with a 15 cap, all six tests passed despite slower turns. A green result certifies only the assertions that were exercised.

### Ordinary regression baseline

The unmodified harness at 1× (`82dfeddc`, `--hc -j auto`) completed in 351.6 seconds on 18 workers. **88 of 91 passed, three failed, none skipped, no harness-detected script errors.** The run failed the required HC check. The longest worker without a client took 121.5 seconds. The only HC worker took 351.3 seconds and ran eight cases in sequence. Its locality check alone took about 152 seconds by the RPT timestamps.

- `test_attack_cover` failed K1 with a timed-out move, 24.0 m remaining. Alone it failed K2, “the cover moveTo must not run on”, with 1.1 m left.
- `test_initiative` selected suppress when the unlocked control expected fire. Alone it passed. The substring filter also ran the guards in their own mission and they passed.
- `test_hc_locality` failed [the destination and progress check](../../tools/test_harness/bcombat_test.VR/tests/expiry_fixture.sqf) with command ATTACK. The HC had connected and transferred units.

The first two reruns (`33224bb0`) and the final two timer probes overlapped part of the HC worker after the other 17 finished. This limits the timing comparison. The Linux startup content warning for `a3_characters_f` is [excluded by the harness](../../tools/run_tests.py). Stock animation messages and the missing `ifconfig` line also occurred. HEMTT check and build completed using bundled wiki data after online checks failed. The harness self-test passed.

**HC scheduling trial.** Three concurrent 1× invocations used the existing filtered CLI with the same build. All three RPTs confirmed a connected client. Every test in the harness's HC list ran once and passed. No skips or detected script errors.

| Worker | Check coverage | Elapsed |
| --- | --- | ---: |
| `3d6d94a0` | Locality, including the failed progress check | 147.2 s |
| `7fdf1a1c` | Settings, long strides and steady travel | 100.2 s |
| `709c288d` | Cover launch, cover convention, ATTACK and hearing | 91.3 s |

This changed mission history, boot competition and the number of processes. The split trial ran without the other 17 workers. The full-suite failure stands. A single rerun cannot establish failure rates.

## Integration recommendation

> **Since built and measured.** The opt-in comparison of point 2 exists as `ab --time-scale 2`, with each build's own timers corrected at run time. [Which scenes may use it](benchmark_acceleration.md) was settled by an experiment: one qualifies for the economical mode, one needs the client, the 24 against 24 fight stays at normal speed, and so does everything not measured.

For the suite, first trial [two or three HC workers](../../tools/run_tests.py) inside the normal scheduler. Budget two processes per pair, verify HC readiness on every worker, require the full selected roster with zero skipped HC checks, and keep the locality test mandatory for the full run. Balance using observed durations and repeat cold full runs before adopting it. Compare both elapsed time and failure patterns, with particular attention to mission order. Keep existing focused and warm iteration for fast feedback.

1. **Keep 1× authoritative.** Use ordinary fresh servers for regression verdicts, releases, acceptance, timing, safety, locality, hosted and player observations. Measure costs and per-frame work at their actual workload and cadence. The 1.5× compromise still changed callback, monitor and turn timing. Use 4× only for exploratory stress or to find examples worth replaying.
2. **Offer a narrow, opt-in 2× comparison if the demand warrants it.** Start with the three launch outcomes. For a large change like the ambush comparison use it to choose what to rerun, without rejecting candidates on a small or null result. Do not use speed to choose tuning values or identify a small winner. Keep accelerated results out of normal regression, timing-history and A/A pools. The [research runner](probes/time_acceleration/README.md) is available now. The standard CLI remains unchanged.
3. **Use a fresh dedicated server without a client.** Generate a per-run config with `idleFPSLimit = 60`. Apply acceleration only inside the disposable mission after readiness, on both comparison arms. Remove it on exit. Log requested and achieved speed, frames per mission second, step distribution, clock drift, client count, and wall duration per scenario. Keep host timeouts in real seconds. If a 2× server cannot maintain the calibrated rate or either arm differs materially, mark it unsuitable and rerun at 1×.
4. **Make comparison identity explicit.** Bind the rate and observer to the mission digest and the cap to the config digest. Label reports, record observed clocks and have the analyzer reject incompatible pooling. Keep the same measured settings on base, head and noise controls. Before extending the eligible list, check repeated 1× and accelerated A/A spread plus a known effect, a known failure and an unchanged control. Compare the sign, size and coverage of the actual decision metrics. Set tolerances for the decision before seeing results.
5. **For broader use, solve clock dependence first.** Audit callback delays, polling cadence, first-step turns, ownership windows and the distinction between game deadlines and test watchdogs. Checking only frame rate misses several of these. A test-specific rewrite of the addon or CBA would measure a different program. Any changes to normal gameplay timing need their own review and 1× evidence. Repeat the timer and steering controls on engine or CBA upgrades.
