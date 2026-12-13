# Performance in busy frames

[Research queue](README.md) · In progress, 14 December 2026 · v1.25 `527e4d9` · [Cost measurement](../decision_roadmap.md#4-supporting-work)

**Preliminary.** Primary series and full adapter checked. One timing field needs a separate diagnostic.

## Decision and hypotheses

What should be measured before widening the set of choices? The common cost may be repeatedly constructing a situation even for a cached result. A rare search may dominate the frames that matter. Alternatively, evaluation effort may keep rising with the number of competing destinations, or the instrumentation may be too expensive to distinguish them. Distinguish event frequency, work per event and work concentrated into the same engine frame.

This is a Linux dedicated VR study. Hold the executable and host fixed. No performance claim about clients, real terrain, human experience or simultaneous shards. No change to the release code. The [prior comparison](../checkpoint_roadmap_2026_12.md) found fewer collections and evaluations on sheltered bursts. [Dropping six engagement checks](../cover_decision_implementation_plan.md) did not give a measurable time saving there. Use prior counts to check the workload. Do not pool times across hosts.

## What the release does

- [The incoming adapter](../../addons/main/lib/suppression.sqf) checks eligibility and active tasks before calling [cover_situation](../../addons/main/lib/utility.sqf). A reused Stay can skip held-option construction and ranking, yet still pay for the situation and a confirming ray. A matching protected order can bypass comparison through a different path. On open ground a search can return no destination and consume the cooldown.
- [The comparison](../../addons/main/lib/utility.sqf) can mark the search dominated, collect through `cover_pool` or evaluate a pool with no new destination. [Collection](../../addons/main/lib/cover.sqf) includes location filtering, initial scoring, up to four buildings and up to 16 nearby hard objects, plus a possible defilade search. [Evaluation](../../addons/main/lib/cover.sqf) prices routes and checks engagement selectively. It reports the two counts separately. Timing the comparison and also adding its child times would double count them.
- [Maintenance](../../addons/main/lib/maintenance.sqf) iterates local actors on a scheduled loop. A tick can cross frame boundaries. Do not treat such an interval as uninterrupted CPU time.

## Plan and admission

1. Check the original [evasive benchmark](../../tools/test_harness/bcombat_test.VR/bench/bench_evasive_cover.sqf) on this host. Audit workload, versions, settings, timer resolution, simulation cadence and coordinates.
2. Use fresh dedicated servers and a common outer timer. Compare no internal observer with counters and timed wrappers. Buffer results until the sampling window closes. Look at observer cost and changes in outcomes before attributing phase costs. Collect per-frame wall intervals alongside work inside each frame.
3. First profile repeated incoming decisions including reuse, then separate repeated eligible comparisons from the effect of dispatch, ownership and movement. Change geometry or subject count independently. Challenge the dominant phase by changing one input to it. Compare equal total work concentrated in one frame or spread where useful. Check actual skip and probe counts.
4. Check remaining competing costs only where they could change the conclusion. Stop at a reproducible bottleneck or a demonstrated measurement limit, with an experiment that could change the interpretation. Leave scheduling, caching and gameplay changes to later work.

Use the [calibrated host](event_delivery.md#host-change-after-the-command-experiments) and the [research runner](probes/README.md), one worker, read-only seed, no HC or pool. Check the scheduler and current load before each timing run. Save a worker ledger and RPT outside Git. Defer on an occupied scheduler or one-minute load above 2. Reject observed overlaps, host non-idle above 10% of the 16 logical processors, script errors, unaccounted warnings, lost frames in the probe, failed workload controls or timing ambiguity. Keep repeated observations inside a mission together. The ledger's 2 s contention sampling cannot exclude shorter disturbances.

## Reproduction

On this branch run the [preflight](probes/README.md#reproduction) and check admission first. Use a fresh directory for the ledgers. Keep the benchmark's original ignored output directory. Have the two RPT logs available for diagnostic review even if the stock benchmark passes.

```sh
p=docs/research/probes
d=$(mktemp -d)
cat /proc/loadavg
ls "/tmp/bcombat-workers-$(id -u)"
python3 "$p/run.py" aa -k bench_evasive_cover --scenario sheltered_burst,sheltered_fight_burst,runner_20m_pass --cycles 1 --timeout 190 --ledger "$d/stock.jsonl"
python3 "$p/performance/stock.py" "$d/stock.jsonl"
python3 "$p/run.py" performance --mode detail --case shelter_4_split_sync --cycles 48 --window 25 --timeout 130 --log "$d/one.rpt" --ledger "$d/one.jsonl"
python3 "$p/records.py" "$d/one.rpt"
python3 "$p/performance/measure.py" "$d/one.rpt"
```

The [fixture](probes/performance/probe.sqf) uses `scene_subjects_observer_cadence`. The number of actors is twice the number of subjects. The final parameter controls when each subject's decision is called. One cycle is four consecutive `EachFrame` callbacks. In `sync` the first contains all jobs. In `spread` each contains one fourth, in a fixed rotation. Both do the same number of jobs per four frames. This is a controlled workload. No production event is deferred.

- `shelter` and `fight` use the original repeated incoming-decision calls and wall offsets. `open` repeats the call with an unobstructed view. `runner` starts with the release benchmark's scripted velocity cue and an offset wall. The runner applies the cue just before the first job on each actor. The instrumented arms check that the decision saw motion at the release threshold of 1.5 m/s. These scenes call the adapter directly. The original runner benchmark sends a close-pass event through a longer path.
- `m0`, `m1`, `m4`, `m8`, `m16`, `m24` use a common unobstructed lane and increasing numbers of stone walls. The [driver](probes/performance/driver.sqf) calls the release situation, held options and comparison functions in order. It starts every solve from scratch, omits the adapter, never dispatches or sets its cooldown, and records the winner. This isolates the cost **conditional on comparing**. Multiplying by all incoming notifications would overstate typical work.
- `idle` runs a no-op, `bare` retains dispatch and outcomes but omits frame records and internal hooks, `plain` records frames and times the entire batch without touching release functions. `counts` installs [four wrappers](probes/performance/meters.sqf), `split` times those same calls, `deep` adds overlapping diagnostic children. Only the first four times can be added in this workload. Parent times include the inner wrapper overhead. The remainder includes dispatch, cache checks, the comparison outside pool and evaluation, the driver loop and counter writes. Do not label it as one function.
- The ledger and RPT must have the same stem. [The reader](probes/performance/measure.py) checks worker identity, versions, controls, clocks and operation counts. Use `--groups` to combine repeated copies with identical workload and overlay hashes. Review diagnostics with `records.py` as well. Save distinct filenames for each launch.

## Checks before interpreting timings

- **Protected reuse.** Predict a situation for each accepted Stay, with no pool if the full protected option dominates. A Fight ranking can have zero engagement checks. If snapshots disappear with reuse, recheck the adapter path. If the protected subject moves or fires, treat that as a different workload.
- **Open versus crowded.** The unobstructed comparison without objects can still enter the defilade search. Test for a cost floor there. In the object series append walls outside the central sightline. The last eight walls are beyond all the first 16. A plateau in per-solve cost, outdoor calls and finalists beyond 16 would weigh against a simple cost proportional to all nearby objects. Ranking is separately capped. Count actual path samples in the deep arm to distinguish a short path from a skipped probe.
- **Synchronization.** Equal per-event cost with different busy-frame peaks under the same total event count would implicate simultaneous work. Compare interval distributions independently. A measured batch can fit inside ordinary simulation pacing. Do not claim a simulation slowdown from time in script alone.
- **Measurement.** Inspect raw clock increments in every mission. Compare counts and timed arms against plain. Cross-check timers against frame order and the outer batch. Estimate phase costs over complete batches and missions when individual calls approach the clock quantum. Check the leading explanation in a second independent process.

## Calibration

Linux dedicated x64 Arma 3 2.22.154089 Stable, CBA 3.20.0.261124, bCombat 1.25, owner 2, VR Regular noon, no HC, no humans, fresh processes. Ryzen 7 9800X3D under the Microsoft hypervisor, 16 logical CPUs and 31.3 GiB visible. The custom missions use full detail (−1). Dedicated defaults include debug enabled with only level 0, debug chat and file patching off. This still permits the extra decision-note fields in [utility](../../addons/main/lib/utility.sqf). Filtering out most messages does not remove that work.

### Release comparison

Checkout `31e3d43` plus the new reader. Reject both workers of `5febd8e6`. They started as an idle-host comparison and overlapped a new test batch, observed up to 17 slots and 16.6% and 34.6% host non-idle. Both passed the benchmark without new diagnostics. No timings used.

Repeat `c10a3085` at `1c3684c`. Two accepted launches, admission one worker throughout the samples, 2.69% and 2.46% host non-idle. Each ran the same three stock scenes, four lanes each. The runner triggered a cover task and subsequent protection in all eight lanes, with final displacement 2.2–3.1 m. All 16 burst lanes were protected with zero reported exposure.

| Burst | Calls, first / second process | Mean measured ms/call | Total pool / ranking calls | Fight rankings / engagement checks |
| --- | --- | --- | --- | --- |
| Sheltered | 212 / 212 | 0.264 / 0.222 | 0 / 53 | 0 / 0 |
| Sheltered Fight | 204 / 204 | 0.255 / 0.245 | 0 / 48 | 48 / 0 |

Costs are call-weighted from the rounded lane means. Counts in the last two columns sum over both missions. The benchmark brackets each adapter call with the engine clock, with its own collection and ranking counters installed. A strong check on work done, a coarse time reference. Preserve the different scheduling and exposure windows.

### Fixture corrections

- Checkout `1c3684c`, `19ed7c80`. Reject. Subject roots were 0.674–0.695 m from their intended marks at the first check and still 0.543 m off at the end. They were prone. The initial reader also expected debug off. Check the real [dedicated default](../../addons/main/config.sqf) and startup line instead. Leave logging settings unchanged. After the reveal, allow 1.55 s for posture to settle, place each subject again at its registered origin, then wait 0.25 s. Check ≤0.15 m at entry and ≤0.20 m at exit for static cases, true exposure against the fixture actor, eligibility, local ownership, identity, position of the second actor and the actual count of nearby static objects. The four successful preliminary adapter checks were sheltered split `bab114ea` and plain `a9b6b9be`, Fight split `80543eed`, open split `7415ab90`. Keep these separate from subsequent timing groups.
- First comparison-only pilot `6555bdaf`. Reject. With one wall, a solve with no dispatch still changed from Cover to Continue at simulation time 6.155 s and ended with the subject 1.96 m from its mark. A maintenance action is plausible. The original pilot lacks the owner history needed to establish which one. Disable only `bcombat_allow_halt_cover` within the comparison-only missions, verify it remains disabled, require no recorded halt attempt or owner transitions, no explicit movement and no snapshot in motion. Restore the setting in the disposable mission. Preserve the normal background features in adapter arms. The new one-wall pilot `c199e908` made 48 comparisons, 48 pools, 48 outdoor calls, 48 route samples, no owner records or motion. No gameplay files changed.
- All custom arms sample every frame in unscheduled code, then print the buffer. Three thousand successive reads of `diag_tickTime` in a single frame give only a few positive increments, roughly 1 ms each. Aggregate over a complete process. A recorded zero for an individual call is unresolved. Do not add nested child times or treat a 1 ms difference between single frames as a measured saving.

Omit the first eight-wall plain run `f7becd38` as a precaution. A single-threaded disposable compilation check finished during server boot, before the measured window. The sheltered counts attempt `10048a41` was passing but a new test batch started between checking the scheduler and launching the worker. Seventeen simultaneous slots, host non-idle 24.4%. Discard that timing.

## Reading the measurements

Use the probe at `dbc4f15` for the primary series, with the reader in this directory. The identical SQF overlays were first run at `1c3684c` plus the calibration edits, then at `dbc4f15`. The reader groups only identical overlay hashes, checks distinct run IDs and verifies serial process times. No pool or concurrency between processes. The 48 active batches in a synchronized mission are correlated. A spread mission has 192 active batches. Summaries below give the **median of the process means** and their observed range in parentheses, each process weighted equally. Percentiles use nearest rank within a process and the median across processes. The maximum is over all included batches. No percentile of three server means is used to estimate tail risk.

Each subject has its own local group, an opposing inert actor revealed at 4 and a lane 250 m from adjacent lanes. Clear the stock actor first. Check the addon and version header, real settings and life, position, eligibility, movement and visibility controls before and after. No shots. Keep identical launch arguments for replications. In each call matrix use `--cycles 48 --window 25` and a fresh stem as in the commands above.

| Scene | Subjects | Observer and cadence | Accepted launches per cell |
| --- | ---: | --- | ---: |
| shelter | 4 | idle, bare, plain, counts, split in sync | 3 |
| fight, open, runner | 4 | split in sync | 3 |
| shelter | 16 | plain in sync, split in sync and spread | 3 |
| m0, m1, m4, m8, m16, m24 | 1 | split in sync | 3 |
| m8, m16, m24 | 1 | plain in sync | 3 |
| m16 | 1 | counts and deep in sync | 3 |
| m0, m1, m4, m8, m24 | 1 | deep in sync for operation counts | 1 |
| m16 | 4 | plain and split, each in sync and spread | 3 |

Of the first 91 custom missions, 83 enter this series, four were valid adapter pilots before the comparison control was added and four were set aside above. The 83 measured 15,648 jobs including 576 no-ops and 576 untimed adapter calls over 15,936 frames. Each measured process observed one slot, 3.16–6.22% host non-idle, 0.32–1.48 initial one-minute load and 29.89–30.09 frames/s over the sample window. Boot took 6.88–7.23 s. No RPT script errors or unexpected diagnostics. Clock check gave one or two positive steps of 0.99945–1.00040 ms per process. Maximum subject offsets for static cases were 0.078 m at entry and 0.143 m at exit. At both checks sheltered subjects were prone, Fight standing, open and fresh comparison subjects crouching. The exposure test uses the [stock helper](../../tools/test_harness/bcombat_test.VR/bench/helpers.sqf).

The first round included the successful geometry and runner pilots using the exact fixture. Reverse the order for the second pass, then rotate the start for the third. Some calibration cases came first, cases rejected for worker conditions were rescheduled and the blocks span multiple quiet windows. Neither randomization nor independent observations within a process are assumed.

### What time is measured?

The wall cost of a batch starts just before calling the release adapter or solving function for the subjects and ends after retaining the last outcome. Loop and result retention count. No serialization, logging, actor setup or wall placement in that interval. The first runner cue precedes it. The split times belong to the four wrapped calls in [the meters](probes/performance/meters.sqf). A clock read in one of the nested diagnostic children also costs time in its parent. The measurement does not account for asynchronous movement or later maintenance. Even inside one frame, elapsed time may include stalls.

Independently measure the start of one frame callback to the start of the next, including the interval after the final batch. The driver checks continuity by frame number. Its frame interval is different from the work timed inside that frame. At roughly 30 frames/s, a 10 ms batch can still be followed by a 33 ms interval. The observer safety limit ends a run on its third measured batch over 40 ms. No truncated result enters the tables.

### Observer cost

The four-subject no-op reported zero across 144 timed batches. Resolution places a floor on interpretation. Omitting frame records and internal hooks gave 6.382–6.411 s for 192 frames with the actual sheltered adapter. Plain gave a similar frame rate. This control cannot isolate sub-millisecond costs when pacing holds. At four sheltered subjects the plain mean was 0.234 (0.229–0.240) ms per call, against 0.245 (0.234–0.255) with counters and 0.245 (0.234–0.255) with the four timers. All three arms returned Stay throughout. The two instrumented arms agreed on the exact work. Overlap and timer granularity make a small difference hard to resolve.

At 16 walls and one actor pair, plain took 4.521 (4.312–4.542) ms per comparison. Counts took 4.437 (4.417–4.479) and split took 4.438 (4.354–4.458). The exact work matched. Deep took 5.625 (5.375–5.833), roughly 24% above plain. Its extra calls and timers are material. Use deep for operation counts and split for broad costs. No overhead subtraction or claim that the cheaper observers are free.

### Repeated adapter calls

Three fresh processes per row, four subjects per process, one shared batch every fourth frame. Medians and ranges refer to the three process means. Counts in a row are **per process** out of 192 calls. Four measured tasks can all be active before the next call. The returned string alone would make these cases look quite different from their workloads.

| Scene | Situation | Held options | Pool | Evaluation | ms/call with split timers | Situation ms/call | Largest batch ms |
| --- | ---: | ---: | ---: | ---: | --- | ---: | ---: |
| Sheltered | 192 | 24 | 0 | 24 | 0.245 (0.234–0.255) | 0.125 | 2 |
| Sheltered Fight | 192 | 24 | 0 | 24 | 0.250 (0.245–0.255) | 0.130 | 2 |
| Open | 192 | 192 | 24 | 24 | 0.229 (0.219–0.229) | 0.125 | 2 |
| Runner | 135–145 | 27–29 | 4 | 24–29 | 0.172 (0.161–0.188) | 0.083 | 4 |

- In both protected setups every return was Stay. All 192 snapshots had an anchor, no explicit order and a ready search. The [reuse branch](../../addons/main/lib/suppression.sqf) can return a verified Stay before constructing held options. It accounts for the 168 skips. In the 24 remaining comparisons no destination pool was needed. All 24 Fight evaluations skipped engagement checks. This matches the stock pattern under the tested eligibility and geometry. Even when a previous decision exists, building the situation remains substantial. The first two rows spent 51–57% and 45–65% of observed batch time respectively in that function.
- In the open each call returned an empty result. All 24 ready searches per process produced no finalist. The other 168 situations were not ready and there was nothing to hold. The code allows a throttled early return after constructing held options. Median observed time was slightly lower than in the sheltered case, despite more work by several counters. Different geometry, posture and control flow preclude measuring a causal cache saving from those two means.
- Runners entered the first comparison in motion and exposed. Each first batch returned Move four times, made four pools with one finalist apiece and priced all four routes. No later pool. The three processes returned Move 51, 61 and 58 times. Respectively 47, 57 and 54 calls skipped even the snapshot, consistent with the adapter's early response while a task runs. The first batch took 2, 4 and 4 ms. A within-process 95th percentile near 1 ms misses that event in 48 batches. All 12 subjects ended protected in the fixture check, 1.84–2.65 m from the registered marks. No inference about how often actors will react to a live trigger.

### Geometry at a fixed number of actors

One actor pair per mission. Start every comparison with a ready incoming Evade situation and no claim. Static actors were crouched at both checks. No other pool entered the counters. Every comparison built one situation and one set of held options, collected one pool and ran one evaluation with no engagement checks. Forty-eight calls per process, three fresh split processes per row. Phase times are separate medians, rounded, and need not add to the median total. Unreported time includes held options and the remainder. Pool includes collection and its own setup.

| Walls in 40 m | Finalists / routes priced per call | ms/call (range) | Situation ms | Pool ms | Evaluation ms | Median pool share | Batch median / p95 / max ms |
| ---: | ---: | --- | ---: | ---: | ---: | ---: | --- |
| 0 | 0 / 0 | 0.438 (0.396–0.479) | 0.146 | 0.146 | 0.000 | 37% | 0 / 1 / 1 |
| 1 | 1 / 1 | 0.708 (0.562–0.750) | 0.146 | 0.313 | 0.083 | 44% | 1 / 1 / 2 |
| 4 | 4 / 2 | 1.396 (1.354–1.688) | 0.146 | 1.062 | 0.146 | 74% | 1 / 2 / 4 |
| 8 | 8 / 2 | 2.417 (2.250–2.542) | 0.083 | 1.979 | 0.229 | 82% | 2 / 3 / 3 |
| 16 | 16 / 2 | 4.438 (4.354–4.458) | 0.167 | 3.750 | 0.333 | 86% | 4 / 5 / 6 |
| 24 | 16 / 2 | 4.563 (4.542–4.687) | 0.208 | 3.813 | 0.313 | 84% | 5 / 5 / 7 |

Check the increase **without internal probes**. Plain times at 8, 16 and 24 walls were 2.437 (2.271–2.458), 4.521 (4.312–4.542) and 4.458 (4.312–4.500) ms/call. The large increase to 16 reproduces. No large further increase by 24. Sorting and spatial queries can still grow beyond the limit and the scene does not exercise real buildings or foliage.

The diagnostic child counters explain the shape. These are counts per comparison, verified in each batch. The zero-wall scene ran the fallback defilade search every time, yielding no destination. The comparable wall scenes skipped it and produced a Cover choice. A Press winner in the empty comparison does not imply that the adapter would return Press when no alternative was available.

| Walls | Outdoor evaluations | Position clear | Destination protection | Scores | Route samples |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | 0 | 8 | 0 | 0 | 0 |
| 1 | 1 | 3 | 7 | 2 | 1 |
| 4 | 4 | 12 | 28 | 8 | 2 |
| 8 | 8 | 24 | 56 | 16 | 2 |
| 16 | 16 | 48 | 112 | 32 | 2 |
| 24 | 16 | 48 | 112 | 32 | 2 |

Three deep launches at 16 walls, one diagnostic launch apiece elsewhere. Every extra processed stone wall in these layouts contributed three position checks, seven protection checks and two scores. [The outdoor loop](../../addons/main/lib/cover.sqf) keeps one best position per object before the later ranking. The 112 protection calls are nested in the collection path. The three 16-wall missions all had 114 calls to the close-cover probe and just two path samples per decision. These are function calls at different levels. Adding them would misstate the ray count. The rate per object depends on layout and rejection reasons.

The plateau is consistent with sorting and limiting to 16 before the expensive outdoor loop. The cost effect is associated with considering more geometry, even though the number of priced routes stopped growing by four walls. The cases cannot distinguish an expensive specific geometry command from other work in that loop. They do disfavor a simple proportional relationship between elapsed cost and route sample count.

### Concentration in one frame

Same number of actors and calls within each comparison. In sync, one frame in four has every job. In spread, every frame has one fourth of the jobs. No queue or intentional wait inside a job. Medians over three fresh processes per cell, absolute maximum batch across all three. Frame values rounded to the observed clock resolution.

| Scene and meter | Cadence | ms/call (range) | Busy batch median / p95 / max ms | Frame interval p95 / max ms |
| --- | --- | --- | --- | --- |
| 16 sheltered subjects, plain | Sync | 0.202 (0.191–0.203) | 3 / 5 / 5 | 34 / 35 |
| 16 sheltered subjects, split | Sync | 0.204 (0.198–0.217) | 3 / 5 / 6 | 34 / 35 |
| 16 sheltered subjects, split | Spread | 0.229 (0.227–0.241) | 1 / 2 / 2 | 34 / 34 |
| Four fresh 16-wall comparisons, plain | Sync | 4.219 (4.208–4.250) | 17 / 18 / 18 | 34 / 35 |
| Four fresh 16-wall comparisons, plain | Spread | 4.339 (4.318–4.406) | 4 / 5 / 7 | 34 / 35 |
| Four fresh 16-wall comparisons, split | Sync | 4.234 (4.224–4.318) | 17 / 18 / 20 | 34 / 35 |
| Four fresh 16-wall comparisons, split | Spread | 4.406 (4.365–4.578) | 4 / 5 / 6 | 34 / 34 |

The sheltered arm produced 768 Stays in every process. Both measured schedules built 768 situations, constructed held options and ranked 96 times, collected zero pools and made no route or engagement checks. Situation construction accounted for 56–67% of the timed batches in aggregate within a process. Each of the six split 16-wall processes made 192 fresh comparisons, 3,072 finalists, 384 priced routes, no engagement checks and 192 Cover choices. Collection occupied 85–87% of their measured time. No jobs disappeared.

Concentrating work increased the busy-frame peak. Spreading it did not detectably improve frame intervals in these arms. Per-event time actually ran a little higher in spread across these processes. CPU frequency, burst overhead, cache state and timing granularity were not controlled independently. This experiment cannot attribute the difference or establish a safe deferral interval. Real actors can change state before a deferred decision executes.

## Does a dense first response really cost that much?

Checkout `cf2980c` plus the dense arm retained here. Use `dense_4_plain_sync` in the command above. Cross 4 and 8 subjects with plain and split, sync and spread, three fresh missions per combination. The 16 walls per actor, exposure and actor setup are the same as in m16. Keep default halt cover on, call the incoming adapter with dispatch, and retain the owner logs and post-window exposure. In contrast to a controlled solve on every call, the first result can change the next decision. These remain artificial simultaneous requests to the adapter. Neither trigger frequency nor time spent elsewhere in a complete event handler is measured.

All 24/24 missions accepted, 6,912 calls at one observed worker, host non-idle 3.24–3.65%, 29.89–30.11 frames/s. No shots or new diagnostics. Every subject's first return was Move. The 12 split processes made 72 initial pools, one for every subject, **zero later pools**, 1,152 finalists and 144 priced routes. Their initial work accounted for 27–46% of total measured batch time. Collection alone took 78–90% of the initial batch time in these processes. The regular adapter can therefore pay the full search cost at onset even if the rest of the episode is inexpensive.

Ranges below include all three processes. Initial batches are one batch per mission for sync and four for spread. The interval begins at the start of that batch's frame callback. The last column is the 95th percentile over **all active batches** in each process. Rounded to milliseconds.

| Subjects | Meter | Cadence | Initial batch ms | Interval to next callback ms | Largest later batch ms | Active p95 ms |
| ---: | --- | --- | ---: | ---: | ---: | ---: |
| 4 | Plain | Sync | 18 | 34 | 1 | 1 |
| 4 | Split | Sync | 17–19 | 32–34 | 1 | 1 |
| 4 | Plain | Spread | 4–5 | 33–34 | 1 | 1 |
| 4 | Split | Spread | 4–5 | 32–35 | 1 | 1 |
| 8 | Plain | Sync | 34–36 | 37–39 | 2 | 2 |
| 8 | Split | Sync | 36–37 | 39–40 | 3 | 2–3 |
| 8 | Plain | Spread | 8–9 | 32–34 | 1 | 1 |
| 8 | Split | Spread | 9–10 | 32–34 | 1 | 1 |

### A scheduling comparison can also change the outcome

The [owner log](../../addons/main/lib/owner.sqf) contained one request and one doMove per subject, always shown as 3 m after rounding. Of 144 subjects, [the controller](../../addons/main/lib/task.sqf) logged 83 abandoned with `move order dropped` and 61 arrived then released. At the end 22/83 abandoned and 60/61 arrived subjects were protected according to the independent exposure helper. In `7eee8187`, subject 3 was logged arrived and released at 7.878 s, and ended crouched and exposed. The probe did not sample body protection at the log transition. The closing check cannot establish what protection the actor had at that earlier instant. See also [arrival evidence](movement_semantics.md).

| Subjects and cadence | Missions | Logged arrivals | Protected at the end |
| --- | ---: | ---: | ---: |
| Four sync | 6 | 6/24 | 9/24 |
| Four spread | 6 | 16/24 | 17/24 |
| Eight sync | 6 | 17/48 | 25/48 |
| Eight spread | 6 | 22/48 | 31/48 |

The first four-subject comparison is suggestive. Differences were smaller at eight, and pace also changes the simulation frame, clock phase, ordering and actor state at first request. Later maintenance was active. In 143/144 cases the actor had a halt retry time at the closing check. No other movement request appeared in these short logs. These are related actors per process and exploratory endpoints. No claim of a mechanical cause or benefit from delaying reactions. A gameplay trial would need independently rotated actor order and phase, checked deadlines and an outcome measure as well as timing.

## Resume

Primary and full-adapter series completed with the dense extension to `cf2980c`. In a separate eight-subject repeated-comparison check, spread passed (`1fedba16`), but sync (`8bc05735`) failed the reader because `diag_deltaTime` was zero on 11 frames despite advancing time and callback starts. No timing comparison admitted for that pair. Check whether the field follows an earlier interval between callback exits, including under irregular cadence, using separate timestamps at entry and exit. Keep the positive-field rule on the original cost series.
