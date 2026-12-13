# Performance in busy frames

[Research queue](README.md) · In progress, 14 December 2026 · v1.25 `527e4d9` · [Cost measurement](../decision_roadmap.md#4-supporting-work)

**Untested.** The only stock timing attempt so far overlapped other workers. No probe timings admitted.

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

## Resume

Checkout `31e3d43` before probes. First stock comparison `5febd8e6` started idle and overlapped another test run. Both workers passed without new diagnostics. Both observed up to 17 slots, host non-idle 16.6% and 34.6%. Discard all timings for that comparison. The draft fixture and readers are present. HEMTT compiled a disposable copy with the release library and bootstrap. The only lint warnings were the uppercase HC1 slot name from the bootstrap. Mission packing verified separately. The reader rejected the contended stock comparison as intended. A separate synthetic check accepted an intact example and rejected 15 mutations of setup, timing, workload or host observations. These are parser checks only. No probe run accepted yet. Rerun the stock comparison on an idle host, then pilot the sheltered timed arm before increasing workload.
