# Which benchmark screens can run at twice normal speed?

**The dense route probe needs the client at 120 FPS.** At 2×/60 the planner misses almost as many deadlines as at 1×/30. Normal speed remains the only evidence for a merge or release.

[Plan and criteria](../plans/accelerated_benchmarks.md) · [Per-mission data](probes/benchmark_acceleration/missions.csv) · [Reproduction](probes/benchmark_acceleration/README.md) · [Research index](README.md)

| Benchmark | Permitted screening mode | Evidence |
| --- | --- | --- |
| Seeded dense route probe | With client | One unanswered walk of 120 in each copy at B and E, ten at D |
| `bench_steady_travel` · `travel_ambush` | Normal only pending measurement | In progress |
| `bench_teamfight` · broken ground 24v24 | Normal only pending measurement | Pending |

## What was measured

Arma 3 2.22.154089 Linux x64 and CBA 3.20.0.261124. Every block launched the same scene in all its modes together on one shared host. One server per mission, no transferred soldiers. In C and E an idle Headless Client was connected. A = 1×/30, B = 1×/60, C = 1×/60 with client, D = 2×/60 and E = 2×/120 with client. C isolates the effect of adding the client. The ordinary CLI at 60 starts none.

Read the cost columns as mean launch-to-teardown wall seconds, mean CPU seconds through the last sample before teardown, mean peak cgroup MiB and projected simultaneous missions with that block's available memory. The projection allows 1.35 GiB per process, an 8 GiB reserve and one logical CPU per process during acceleration. Other runs can still hold CPU slots. Costs include excluded attempts. Overlap and actual capacity are checked separately. The [earlier observations](time_acceleration.md) motivated the test and do not enter any totals.

## Route answers

[Original probe](probes/sweep_and_routes/routes.sqf), dense portion, on `ee20d0a`. All ten missions took the same course (checksum 645879). Each used 120 walks, with a separate same-build copy in every mode. Count a walk as unanswered when 0.4 s ran out with neither a route nor a reason. A is the low-frame reference. The two counts in each row are independent server starts.

| Mode | Unanswered | Reduction from A | Control Δ | Valid pairs | Excluded | Frames/mission s | Wall s | CPU s | MiB | Capacity |
| --- | --- | --- | ---: | --- | --- | ---: | ---: | ---: | ---: | ---: |
| A | 11, 11 | 0, 0 | 0 | 1/1 | 0/2 | 30.10 | 83.55 | 17.08 | 1144 | 27 |
| B | 1, 1 | 10, 10 | 0 | 1/1 | 0/2 | 62.06 | 64.78 | 16.63 | 1136 | 27 |
| C | 1, 1 | 10, 10 | 0 | 1/1 | 0/2 | 62.08 | 68.97 | 29.37 | 2133 | 13 |
| D | 10, 10 | 1, 1 | 0 | 1/1 | 0/2 | 31.05 | 48.03 | 16.08 | 1154 | 27 |
| E | 1, 1 | 10, 10 | 0 | 1/1 | 0/2 | 62.04 | 43.36 | 28.47 | 2134 | 13 |

Both fast modes held 2×, with no ceiling steps. Mean lag was 0.07 s in C and 26.44 s in E. The normal control difference was zero, so the rule required an exact count match. Only E met it among the faster modes. Its shorter wait costs an extra process. The count of usable routes went from 90 in A to 92 in B and E. Eight of the ten extra answers gave a reason for refusing the walk.

**Independent recount confirmed** the course, simultaneous execution, controls, timing, costs and classification. The logs retain totals and step summaries. They cannot re-establish individual walk identities or every frame. The build and configuration hashes refer to the frozen manifest. No conclusion about other terrain follows.
