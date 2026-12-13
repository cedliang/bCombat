# Benchmark and test reliability

[Research queue](README.md) · Started 2026-12-13 · v1.25 at `527e4d9` · Supports [measurement](../decision_roadmap.md#4-supporting-work)

## Question and scope

**In progress.** Which changes would be large compared with same-build variation? Are the intermittent failures seen in older runs reproducible in isolation?

If the controlled lanes are nearly deterministic, live combat may still vary by more than a typical code change. A single lane might dominate a four-trial mean. Consecutive servers using the same executable may differ systematically by launch position. An assertion failure might record invalid setup, an unfavourable engine outcome or a script error. Do not assume an earlier failure was spurious based on a later pass.

## Prior evidence and plan

- [Historical runs](../checkpoint_roadmap_2026_12.md) include failures of [attack cover](../../tools/test_harness/bcombat_test.VR/tests/test_attack_cover.sqf) alone and more after another test. [The earlier cover plan](../cover_decision_implementation_plan.md) and [command observations](../command_ownership.md) give reasons to inspect the assertion and movement traces. Keep that history separate from the new host.
- Choose the [evasive cover benchmark](../../tools/test_harness/bcombat_test.VR/bench/bench_evasive_cover.sqf). The scripted `ordered_move_past_shelter_pass` tests returning to an order and the live `live_duel_40m` has a known wide range. Track `reachedOrder` and `shotsSubject` as the primary outcomes. Include displacement and exposure plus idle time, the opposing count and valid denominators. A failure to reach a goal at the end differs from never visiting it.
- Run a serial pilot and inspect setup, times, raw output and isolation before extending it. Target 16 fresh A/A pairs and 16 independent fresh focused test invocations, including clean pilots. No pool, no shared servers between invocations, one container at a time. Stop and investigate invalid fixtures, diagnostic changes or contention. No concurrency experiment.
- Use the mission as the independent unit, contrast adjacent same-build servers, describe launch-position differences, sensitivity to leaving out one pair or lane, and resample whole missions or pairs. Estimate resolution at the observed spread and report finite-sample limits. If the scripted outcome saturates, measure the scope of that result and keep the ceiling visible. Verify the stimulus separately where stock output is insufficient. Leave the default suite and assertions intact.

## Reproduction

Use the [research runner](probes/README.md). Same dedicated [host and stock startup diagnostics](event_delivery.md#host-change-after-the-command-experiments). Arma 3 2.22.154089 Stable Linux x64, CBA 3.20.0.261124, v1.25. No players or HC. Every invocation has `-j 1`, the read-only seeded game and a disposable mission. The benchmark uses two fresh processes in sequence. With this worker count the [planner](../../tools/run_tests.py) puts both selected scenarios in one mission per arm, live first in registration order, and executes base before head. Both receive the same packed mission and cached release build. **Use `--cycles 1` and repeat the invocation** for the reader below.

```sh
p=docs/research/probes
d=$(mktemp -d)
for i in $(seq -w 1 16); do
  python3 "$p/run.py" suite -k test_attack_cover --timeout 200 --log "$d/test$i.rpt" --ledger "$d/test$i.jsonl"
  python3 "$p/run.py" aa -k bench_evasive_cover --scenario live_duel_40m,ordered_move_past_shelter_pass --cycles 1 --timeout 220 --ledger "$d/pair$i.jsonl"
  python3 "$p/reliability/check.py" "$d/test$i.rpt" "$d/pair$i.jsonl"
done
python3 "$p/reliability/summary.py" "$d"
```

Run in short serial batches. Inspect failures and diagnostics as they appear. Keep the original logs. [Worker observations](probes/reliability/workers.py) add no SQF or scenario changes. They record release and checkout refs, run and worker IDs, UTC start and finish, raw mission SHA-256, harness timings, host aggregate non-idle fraction from `/proc/stat`, and sample same-user scheduler slot count and one-minute load every 2 s. One slot includes this run. They cannot rule out short stalls or external contention. The initial test pilot predated this observer. Its log alone suffices for the assertion and in-mission interval.

[Reader](probes/reliability/check.py) verifies versions, order, workload, timing separation, packed mission, report refs, isolation totals and trial rows. Each ledger points at the original ignored `.hemttout/test/ab/<run>/` directory. Keep those directories with the ledgers for a new analysis. The reader checks the exported values against both individual RPTs. Use its distinct diagnostics list for manual review beyond the usual parser. In disposable copies of the first pair, the reader accepted intact data and rejected eleven single-field corruptions covering worker overlap, mission or build mismatch, run failure, missing completion, invalid isolation, duplicate trials and a changed CSV value. Failures of test assertions remain observations. Truncated runs, script errors, invalid stimuli or unexpected diagnostics require separate accounting.

## What is measured

- The [benchmark](../../tools/test_harness/bcombat_test.VR/bench/bench_evasive_cover.sqf) forces full detail and cover radii [40,25]. Four simultaneous trials per scenario. Live trials occupy four sites on a 3 km grid. Both actors are invulnerable, reveal one another, and the opponent has PATH locked. The 30 s window follows the group reveals. The [helpers](../../tools/test_harness/bcombat_test.VR/bench/helpers.sqf) count local `FiredMan` callbacks, and total time idle with knowledge using a task, movement and recency predicate. These are behavioural proxies. A shot count does not directly measure useful fire.
- The live isolation assertion counts foreign hearing reveals, assigned targets, suppression and hit events only between **different labelled trials**. Unlabelled actors and visual contact without target assignment can pass this check. Facing the same coordinates on separate fresh processes also does not link random trajectories.
- The controlled scene has 120 m spacing, passive subjects, inactive unarmed opponents, a scripted incoming event and a 20 s window. The goal lies about 10 m from the start. `reachedOrder` tests final horizontal distance below 1.5 m. As [the movement study](movement_semantics.md) found, a visit and the end position need not coincide. The fixture calls a three-second wait for MOVE without asserting its return. It does not condition success on a cover hold or release.
- Both sample after sleeps of 0.1 s. Exposure uses a ray to the torso or a lower point when prone. A protection time of `na` means the event was never sampled. The stock report omits these values in its time average. Retain both the event indicator and the changing denominator.

### Control readings

The stock mission [forces one CBA setting](../../tools/test_harness/bcombat_test.VR/cba_settings.sqf). A separate diagnostic A/A pair instruments the unchanged benchmark code by inserting readings into disposable copies of the [two pinned SQF files](probes/reliability/audit.py). Another pair uses the same readings and empties only that mission settings file. The runner keeps the normal settings snapshot hook. [Readings](probes/reliability/readings.sqf) include setup, live isolation involving an untagged party, sample cadence, the scripted plan and hold, closest approach and hand-back. This observer can shift timing. Exclude both pairs from stock estimates.

```sh
for arm in audit auditDefault; do
  python3 "$p/run.py" aa -k bench_evasive_cover --scenario live_duel_40m,ordered_move_past_shelter_pass --cycles 1 --timeout 220 --case "$arm" --ledger "$d/$arm.jsonl"
done
python3 "$p/reliability/check.py" "$d/audit.jsonl" "$d/auditDefault.jsonl"
python3 "$p/reliability/readings.py" "$d/audit.jsonl" "$d/auditDefault.jsonl" > "$d/readings.csv"
```

Both diagnostic pairs passed at checkout `4ae954f` plus the accompanying observer. In stock-settings run `4620d915` the infantry burst duration and first array entry were both 0.2 s. In `c05e0dd5` without the mission override they were both 1.5 s. CBA reported 1.5 s as the default in both. Treat the benchmark as its own environment. Two missions per setting do not establish a behavioural effect of this value.

In the four observed missions all actors initialized on the dedicated server and stayed alive and local. The ordinary spare VR soldier at [1012,1012] was present. No tagged versus untagged interactions were recorded through the monitored event paths. The 16 live pairs showed reciprocal knowledge 4, about 41.63 m separation and PATH off on the opponent. Their 30 s windows had 271–277 samples with a maximum observed step of 0.166 s.

All 16 scripted subjects started 10 m from the goal with MOVE visible, showed a cover hold, logged `doMove prior move` and reached within 1.5 m. In 185–188 samples per 20 s window, the first matching `LEADER PLANNED` point appeared at 11.515–11.721 s, consistent with the hand-back. First recorded visit at 15.178–15.786 s, closest 0.12–0.45 m. These are sample times. They do not establish when the engine first accepted the original request or which path ran in an uninstrumented miss.

## Analysis

[Analysis script](probes/reliability/summary.py), Python standard library. For each metric average the four lanes within a mission, then compare consecutive servers (second minus first). A conditional metric first averages its available values in each mission. Drop a pair from that metric only if either mission has no value, and report all contributing counts. For complete numeric metrics this gives the stock grand mean. For conditional metrics the stock aggregation can weight missions unequally.

The sample SD of pair differences estimates noise of a single four-lane comparison. Also report the largest raw gap, median absolute gap and sign counts. The exact two-sided sign check uses a fair coin on the non-ties. Inspect sensitivity by dropping one whole pair, one lane in one mission, and each index from both sides of a pair. Reaverage the remaining lanes of that mission. Order bias and differences in scenarios are descriptive checks.

For groups of 3, 6 and all sampled pairs, draw 20,000 samples with replacement from whole pair differences, keeping the original side order (seed 527 per metric). Report nearest-rank quantiles of the absolute means. At one pair use the observed distribution. The interval on the full signed mean is the raw percentile interval. The resampling preserves any observed bias. It cannot add an unseen failure or estimate rare tails from a small sample.

As a separate scale check, if independent pair differences had stable normal noise with the observed SD, a constant shift of roughly `(1.96 + 0.84) × SD / sqrt(pair count)` would put the mean 0.84 standard errors beyond a two-sided 5% cutoff, about 80% detection under that model. Treat this as a planning approximation with uncertain spread. It cannot resolve an improvement above a ceiling and is unreliable for sparse events or skewed samples. No universal repeat count follows.

### Supplementary order controls

Retain a separate sample of eight fresh focused tests with the [historical predecessor](../../tools/test_harness/bcombat_test.VR/tests/test_suppression_fsm.sqf) in the same mission. The reader checks that this test actually passes first. Run four further same-build pairs with just the scripted scenario. These examine possible carry-over without introducing concurrent workers. Small, sequential samples can reveal counterexamples but cannot isolate an order effect.

```sh
for i in 01 02 03 04 05 06 07 08; do
  python3 "$p/run.py" suite -k test_suppression_fsm,test_attack_cover --timeout 200 --log "$d/post$i.rpt" --ledger "$d/post$i.jsonl"
  python3 "$p/reliability/check.py" "$d/post$i.rpt"
done
for i in 01 02 03 04; do
  python3 "$p/run.py" aa -k bench_evasive_cover --scenario ordered_move_past_shelter_pass --cycles 1 --timeout 220 --ledger "$d/solo$i.jsonl"
  python3 "$p/reliability/check.py" "$d/solo$i.jsonl"
done
python3 "$p/reliability/summary.py" "$d"
```

Use equal-tailed 95% binomial limits for a binary **mission** result such as any endpoint miss or any test failure, inverting each 2.5% tail. This assumes the launches are independent and exchangeable within a condition. These are not limits for a lane failure probability. Side effects, drift or serial dependence would invalidate that model.

### Endpoint diagnostic

Two stock misses in the first six pairs each showed 9.9 m of displacement for a 10 m order. Possible explanations include an offset path, a visit followed by movement away, an earlier failure to hand back the order or a difference between sampled position and the final predicate. Add final position relative to the order, the closest sample and time, last sampled visit, speed and final reported plan to the supplementary `--case audit` readings. Keep the two-scenario order and stock settings. Search up to eight more diagnostic pairs for two independent missions showing a miss. Use this for classification only. Do not estimate a rate from the stopping sample. The reader also reconstructs the reported displacement from start and end and checks agreement at the distance threshold.

### Isolated assertion traces

The [stock test](../../tools/test_harness/bcombat_test.VR/tests/test_attack_cover.sqf) waits for two subordinates with an engine ATTACK. The group of four has an immobile leader and a visible immobile opponent, initiative and halt cover off for this part, direct hops off and full detail. The first request runs toward an open point 16 m west and 2 m south of a subordinate. This is a test of coexistence with native movement. An arrival or a specific early abandonment classified as dragged counts as success. A timeout does not. Later assertions separately exercise other legs, preemption, cleanup and retries.

The stock trace samples at about 0.5 s. Times below are mission seconds. Its two distances are **reported plan error relative to the requested point** and **actor distance to that point**. Both shown to 0.1 m. Each of these failures reached the request, started the task and moved via `moveTo`. The owner recorded a retry, an abandonment with reason `timed out`, `doStop` and release with `doFollow anchor`.

- Test 05, `757acb28`. Issued 3.664, first retry 7.138, timed out 21.748. From 10.8 to 17.4 the sampled plan matched while the actor stood 15.8 m away. At 19.5 and 20.0 `moveToCompleted` was true with 11.2 m plan error and 10.8 then 10.6 m left. Later false. Final trace 10.2 m short.
- Test 08, `f6d151ca`. Issued 2.428, first retry 5.492, timed out 20.461. Plan errors 591.6 and 554.7 m at 6.1 and 6.6 gave way to 4.0 at 7.1 and 0.0 from 7.6 through 21.0. With the same displayed `ATTACK` and `LEADER PLANNED` the actor moved from 3.9 m away at 7.6 to 18.4 m at 13.3. It eventually turned back. Final sample 13.4 m short. Neither completion nor failure bit was set at any sample.

These observations defeat a simple inference from matching destination to progress. They cannot establish a continuously unchanged plan or the cause of the movement. In particular, the [controller](../../addons/main/lib/task.sqf) only writes `given again` on its **first** reissue. Its drag classifier deliberately requires a different plan as well as displacement to avoid mistaking detours for takeovers. Physical movement also delays a stationary retry, including when going away.

For a bounded diagnostic, inspect the classifier directly in eight additional fresh missions, separate from the stock sample. The [insertion-only observer](probes/reliability/leg.sqf) wraps the real function once for that leg, returns its original result and restores it before the next assertion. It records the caller's retry count at observation time. It flushes after the last assertion. The [reader](probes/reliability/leg.py) splits continuous runs of observed active, matched samples at any change of retry count and measures the largest increase in distance within one such run. A retry after the last sample would be invisible. The observer adds work each call, and its outcomes cannot replace the stock estimates.

```sh
for i in 01 02 03 04 05 06 07 08; do
  python3 "$p/run.py" suite -k test_attack_cover --case leg --timeout 200 --log "$d/leg$i.rpt" --ledger "$d/leg$i.jsonl"
  python3 "$p/reliability/check.py" "$d/leg$i.rpt"
  python3 "$p/reliability/leg.py" "$d/leg$i.rpt"
done
```

## Resume

Ten unmodified A/A pairs through `5c47790e` and ten isolated tests. Two independent K1 timeouts preserved above. Two endpoint misses, one per launch position. The first four differences in live subject count averaged +10.375. The next four averaged 0. Continue through 16 of each, then finish order controls and the two separate diagnostics. Extended endpoint pilot `d2c8a4e6` had 8/8 visits and endpoints. Ignore the default destination vector when the mode is `DoNotPlan`. Observed leg pilot `fcfcbe24` agreed with the stock arrival marker after 53 calls and zero observed reissues. No production edits.
