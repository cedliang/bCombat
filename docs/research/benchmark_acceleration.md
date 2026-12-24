# Which benchmark screens can run at twice normal speed?

**Use economical 2×/60 for an early screen of the large ambush effect. The dense route probe needs the client at 120 FPS. Keep 24v24 at 1×.** At speed, 66 of its 80 missions missed a clock requirement on this host. Normal speed remains the only evidence for a merge or release.

[Plan and criteria](../plans/accelerated_benchmarks.md) · [Per-mission data](probes/benchmark_acceleration/missions.csv) · [Reproduction](probes/benchmark_acceleration/README.md) · [Research index](README.md)

| Benchmark | Permitted screening mode | Evidence |
| --- | --- | --- |
| Seeded dense route probe | With client | One unanswered walk of 120 in each copy at B and E, ten at D |
| `bench_steady_travel` · `travel_ambush` | Economical | 8/8 valid D pairs favoured the merge. Two of ten pairs were lost |
| `bench_teamfight` · broken ground 24v24 | Normal only | D kept 2/10 build pairs, E kept none |
| `bench_advance` | Normal only | Not tested |
| `bench_attack` | Normal only | Not tested |
| `bench_attack_authority` | Normal only | Not tested |
| `bench_attack_codex` | Normal only | Not tested |
| `bench_close_awareness` | Normal only | Not tested |
| `bench_contact` | Normal only | Not tested |
| `bench_contact_loss` | Normal only | Not tested |
| `bench_cover_hold` | Normal only | Not tested |
| `bench_cover_intents` | Normal only | Not tested |
| `bench_cover_launch` | Normal only | Not tested |
| `bench_cover_reassessment` | Normal only | Not tested |
| `bench_cover_route` | Normal only | Not tested |
| `bench_cover_waypoint` | Normal only | Not tested |
| `bench_detour` | Normal only | Not tested |
| `bench_edge_response` | Normal only | Not tested |
| `bench_evasive_cover` | Normal only | Not tested |
| `bench_fighting_from_cover` | Normal only | Not tested |
| `bench_fire_bearing` | Normal only | Not tested |
| `bench_fire_pause_ownership` | Normal only | Not tested |
| `bench_first_contact` | Normal only | Not tested |
| `bench_formation` | Normal only | Not tested |
| `bench_halt_cover` | Normal only | Not tested |
| `bench_hold_posture` | Normal only | Not tested |
| `bench_hop` | Normal only | Not tested |
| `bench_launch_reaction` | Normal only | Not tested |
| `bench_launch_repeat` | Normal only | Not tested |
| `bench_lean` | Normal only | Not tested |
| `bench_lull` | Normal only | Not tested |
| `bench_night` | Normal only | Not tested |
| `bench_opening` | Normal only | Not tested |
| `bench_peek_arrival` | Normal only | Not tested |
| `bench_peek_completion` | Normal only | Not tested |
| `bench_peek_return` | Normal only | Not tested |
| `bench_prefire` | Normal only | Not tested |
| `bench_route_exposure` | Normal only | Not tested |
| `bench_search_return` | Normal only | Not tested |
| `bench_smoke_cost` | Normal only | Not tested |
| `bench_smoke_cover` | Normal only | Not tested |
| `bench_stride` | Normal only | Not tested |
| `bench_successive_cover` | Normal only | Not tested |
| `bench_teamfight_altis` | Normal only | Not tested |
| `bench_teamfight_cal` | Normal only | Not tested |
| `bench_throw` | Normal only | Not tested |
| `bench_waypoint` | Normal only | Not tested |

Only the named scenes and outcomes qualify. Every other scene of the same benchmark stays at 1×. “Not tested” means no qualifying experiment here, even when a smoke test exercised the benchmark.

## What was measured

Arma 3 2.22.154089 Linux x64 and CBA 3.20.0.261124 on one AMD Ryzen 9 8945HX (16 cores, 32 logical CPUs, 62.5 GiB). The CPU model and topology came from `lscpu`. Docker and the admission snapshots agreed on CPU and memory totals. The costs, cadence and exclusions apply to this machine under concurrent load. A single mission or a different machine could have different limits. Every block launched the same scene in all its modes together on one shared host. One server per mission, no transferred soldiers. In C and E an idle Headless Client was connected. A = 1×/30, B = 1×/60, C = 1×/60 with client, D = 2×/60 and E = 2×/120 with client. C isolates the effect of adding the client. The ordinary CLI at 60 starts none.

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

## Ambush

`bench_steady_travel/travel_ambush`, `72629aa` → `6eb6de8` beside `72629aa` → itself. Each mission gives equal weight to two squad shares of completed walks that reached cover. Differences and control sample standard deviations below are in percentage points. Positive signs count strictly positive build differences. The same-build control is descriptive for this experiment alone.

| Mode | Parent → merge % | Δ | Positive / valid A/B (attempted) | Control Δ ± SD | Valid A/A | Excluded | Frames/mission s | Wall s | CPU s | MiB | Capacity |
| --- | --- | ---: | --- | --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| A | 76.25 → 94.15 | +17.90 | 10/10 (10) | −3.60 ± 16.14 | 10/10 | 0/40 | 30.08 | 96.61 | 34.02 | 1028 | 28–29 |
| B | 72.30 → 93.70 | +21.40 | 10/10 (10) | −2.55 ± 9.05 | 10/10 | 0/40 | 61.94 | 96.31 | 42.40 | 1041 | 28–29 |
| C | 71.85 → 95.85 | +24.00 | 10/10 (10) | −1.20 ± 12.69 | 10/10 | 0/40 | 61.92 | 100.91 | 71.02 | 2024 | 14 |
| D | 69.625 → 95.375 | +25.75 | 8/8 (10) | −0.75 ± 12.23 | 10/10 | 2/40 | 30.99 | 57.52 | 32.02 | 1043 | 28–29 |
| E | 69.80 → 92.85 | +23.05 | 10/10 (10) | −7.80 ± 9.98 | 10/10 | 0/40 | 61.83 | 61.88 | 58.74 | 2028 | 14 |

**D and E passed.** D lost `head-s7` and `base-s3` of `fast1-14139d50f5ff` to one 100 ms step apiece. Both were in the comparison arm, exactly 2/20, the limit. The two healthy partners left the estimate too. Mean effects in B and D on the eight common blocks were +20.625 and +25.75 points. The difference of +5.125 was just inside ±5.724 points from B's same-build pairs. E differed by +1.65 on all ten. Both control SDs were below the 13.576 point limit. Both fast modes averaged 2×. Mean lag was 0.08 s in C and 39.18 s in E.

A fast screen here can find the direction of a large effect. The D estimate came close to two cutoffs, and E's control alone moved by −7.80 points. Smaller improvements, the other steady travel scenarios and new builds need their own evidence.

**Independent recount confirmed** the figures from 400 trial rows, 200 workers and ten overlapping blocks. The counters for each launch include boot and any client. The reviewer flagged a reproducibility trap. B and C share the same public arguments. C's connection comes from the collector, recorded in the manifest and verified by the server and client markers. Run the complete collection command to reproduce it.

## Broken ground 24v24

Five west attacks and five east attacks per arm and mode. Compare `527e4d9` → `ee20d0a` with a simultaneous `ee20d0a` → itself control. The [teamfight analyzer](../../tools/teamfight_analysis.py) reads `aSustStp`, the share of living attacker samples in sustained stops. Shares below are fractions. Control Δ ± SD uses the paired differences.

| Mode | v1.25 → master | Δ | Positive / valid A/B (attempted) | Control Δ ± SD | Valid A/A | Excluded | Frames/mission s | Wall s | CPU s | MiB | Capacity |
| --- | --- | ---: | --- | --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| B | 0.308 → 0.402 | +0.094 | 10/10 (10) | −0.015 ± 0.053 | 10/10 | 0/40 | 60.86 | 166.68 | 138.75 | 1086 | 18–31 |
| D | 0.260 → 0.360 | +0.100 | 2/2 (10) | +0.115 ± 0.007 | 2/10 | 27/40 | 29.02 | 91.31 | 106.78 | 1091 | 18–31 |
| E | No valid pairs | — | 0/0 (10) | No valid pairs | 0/10 | 39/40 | 51.41 | 95.95 | 173.80 | 2115 | 9–15 |

**The comparison fails on clock health alone.** D lost 13/20 A/B missions and 14/20 controls. All hit the ceiling, 135 steps in total. E lost 20/20 A/B and 19/20 controls. Six hit the ceiling alone, 32 also missed cadence, and one missed cadence alone. E had 369 ceiling steps and mean client lag of 75.99 s. Mean speeds were 1.0000×, 1.9996× and 1.9982×. A good mean speed does not establish usable timing. Healthy partners costing a pair are retained in the data. Only one of D's blocks had both valid comparison and control pairs. The two valid control differences averaged more than the two valid build differences.

The [historical 0.337 → 0.502 result](larger_fights_baseline.md#role-and-state) used [replay frames after 20 s](probes/larger_fights_baseline/who_stands.py), with the elapsed time between frames as weight. It omits squad frames without an identifiable living leader. The analyzer uses the finer half-second samples for the whole fight. Repeating the historical definition on these missions gave the following.

| Mode | v1.25 → master | Δ | Positive / valid A/B | Control Δ ± SD | Valid A/A |
| --- | --- | ---: | --- | --- | --- |
| B | 0.355 → 0.468 | +0.113 | 10/10 | −0.019 ± 0.061 | 10/10 |
| D | 0.341 → 0.464 | +0.122 | 2/2 | +0.143 ± 0.007 | 2/10 |
| E | No valid pairs | — | 0/0 | No valid pairs | 0/10 |

The direction held in all ten normal pairs by both definitions. The earlier numbers were a prediction from a different harness. The present run cannot tell whether fewer simultaneous fights would make 2× usable, or how a different CPU would behave.

**Independent recount confirmed** the 120 workers, ten shared launches, server locality, both sets of effects, exclusions and costs. Server starts within a block were concurrent. Each fight began after its own boot and client handshake, so their first combat frames differed. The historical result reproduced when the reviewer left out frames without an identifiable living leader. Including those frames changed the estimate. The reviewer also found that both retained same-build shifts in D were larger than its average build effect. The tiny reported SD describes two shifts in the same direction.

## Evidence limits

Three independent reviews used raw logs, schedules, manifests and measurements. All reported numerical results were confirmed to displayed precision. The replay commands reproduce the tables from the saved measurements. Capacity is calculated, never a claim that all those workers held the target. The observed memory and CPU counters cannot be reconstructed from mission events alone. Build hashes identify the files supplied by the runner. Logs cannot prove every possible timer is covered, or that every compiled byte in memory equals the supplied file. The existing Linux startup warning for `a3_characters_f` appeared in the engine logs and was allowlisted. No experiment mission failed a fixture or logged a harness-classified script error. No human playtest.
