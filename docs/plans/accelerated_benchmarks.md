# Accelerated benchmark screening

24 December 2026 · Contributor branch `codex/accelerated_benchmarks` from `origin/master` at `ee20d0a`. Tooling and measurement only. No gameplay, suite speed, roadmap, workpad or release change. Only normal speed may inform a merge or release.

## Question and prior evidence

Can a fast screen recover a known difference *between builds* under the same host load as the control? The [earlier study](../research/time_acceleration.md) found repeated server acceleration possible but CBA timers and steering fell behind. [Normal cadence](../research/benchmark_frame_rate.md), [host limits](../research/harness_speed.md), [clock margins](clock_margins.md) and the [second look](../workpad/body_round.md#benchmarks-at-twice-the-speed-a-second-look) motivate two alternatives. At 2× and 60 real frames/s the engine gets about 30 frames per mission second. At 120 with an idle client it may get 60. The 73-mission diagnostic on `750c760` was read in a scratch copy, including the correction, reader, tables and batch data. It used a single checkout's functions for all workers and measured no between-build effect. None of its figures enter this experiment.

## Design

- Keep stock `ab` fresh, at 1× and idle cap 60. Explicit `--server-fps` sets the empty-server cap up to 60. Above that it starts one idle client and sets the connected server's limit. The implicit limit of 1000 never requests a client. The experiment alone needs a connected control at exactly 60.
- Freeze the scenario checkout, then overlay the clock only in that run's copy. At 2× read each running function, adjust its CBA waits, periods and timeouts and steering deltas, and record what changed. Refuse unrecognised clock uses. Move the scenario wait deadline to mission time. Leave CBA, the installed mod, sleep, mission time expressions and real watchdogs intact. Begin after readiness, require an idle client when requested, apply speed every frame on the server, observe each scene and restore normal speed.
- Count processes and memory including the client. Never oversubscribe accelerated workers. Bind identity and measurements to the manifest, isolate fast runs from timing history and noise, mark reports up front and discard a complete pair from comparisons if either mission misses a clock check. Keep the raw rows.
- Check equivalent default digests against the base, offline options, admission, provenance and comparison tests, old-build rewrites, HEMTT and a full normal `--hc -j 4` run. No test soldiers go to an idle client.

## Criteria fixed before collection

Run all modes for the same block together via the shared Arma queue. A = 1×/30, B = 1×/60, C = 1×/60 with an idle client, D = 2×/60, E = 2×/120 with an idle client. Pin master at `ee20d0a`. Exclude failed or incomplete fixtures, a missing observation, client failure, any mission step ≥99.9 ms (conservative proxy for the 100 ms ceiling), speed outside ±3% of the requested factor or frames per mission second outside ±10% of target FPS divided by that factor. The margins allow clock quantisation and the measured 62 rather than 60 fps. Never replace a bad mission. Show each reason and the lost pairs. If speed cannot be maintained by the engine or a rewrite refuses a build, stop that step. Use a fresh independent recount of raw output before counting a step.

1. **Route answers.** Use the [original seeded dense scene](../research/probes/sweep_and_routes/routes.sqf) on the server. Count unanswered walks within the mod's 0.4 s deadline out of 120, checking the course checksum. Give each mode one 120-walk measurement and an independent 120-walk repeat for its same-build control. A is the low-frame reference. Predict D near A and E near B. The effect is the reduction from A, measured separately on both copies. Require a positive reduction in each, with mean reduction within the B control's absolute difference of B's mean reduction. With just one control difference per mode, use its absolute value as spread and require both missions valid. This is a frame sensitivity check, with no change of build.
2. **Ambush.** Ten fresh pairs per mode of `72629aa` → `6eb6de8` and ten simultaneous `72629aa` → itself. Each mission contributes the mean of the two emitted squad fractions `made` in `bench_steady_travel/travel_ambush`. Require both measured.
3. **Broken ground 24v24, last.** B, D, E. Ten fresh mirrored mission pairs (five west and five east attacks as in the [original panel](../research/larger_fights_baseline.md#reproduction)) of `527e4d9` → master plus ten master/master controls. Use the requested [teamfight analyzer](../../tools/teamfight_analysis.py) metric `aSustStp`, the alive attacker sample share in sustained stops. Also check the exact [older 0.337 → 0.502 measure](../research/larger_fights_baseline.md#role-and-state) with [who_stands.py](../research/probes/larger_fights_baseline/who_stands.py), replay time after 20 s. These use different sampling and windows. Require both to pass to recommend acceleration for both.

For steps 2 and 3 compare head minus base within a mode. Require a positive sign in **every valid pair** of both B and the mode, including no ties. Compare the mean effect with B's mean ± 2 sample standard errors of B's same-build pair differences, a descriptive tolerance for a panel mean. Spread is the sample standard deviation of same-build differences and must be ≤1.5 times B's. Require at most 10% invalid missions in each comparison and control, and enough pairs to measure spread. Use matching concurrent blocks for the size comparison. Report unpaired valid missions separately from bad ones. These rules describe this experiment only. A screen passing in D uses economical mode, otherwise one passing E uses the client, otherwise normal only. Untested cases stay at 1×.

Report mean real seconds from Docker launch through teardown, cumulative container CPU seconds and peak cgroup memory through the final sample before teardown, including startup and any client. Include discarded attempts in costs. Report concurrent mission capacity from logical CPU and available memory after reserve at admission, charging one process per server or two with a client. This is a scheduling ceiling, not measured throughput.

## Resume note

| Work | State | Next check |
| --- | --- | --- |
| Mode | Integrated. Default inputs match and offline checks passed. Normal suite running | Recheck the live rewrite through the integrated runner |
| Route answers | Collecting A–E with repeats via the shared queue | Use `tmp/step1` and corresponding raw runs for the independent recount |
| Ambush | Criteria fixed | After routes, collect A–E with controls |
| 24v24 | Criteria fixed | Last, collect B, D, E with controls |
| Delivery | Pending | Recounts, evidence, verification, push |
