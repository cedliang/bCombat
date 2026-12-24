# Benchmark and test reliability

[Research queue](README.md) · [Arma 3 2.22.154089](engine_builds/2.22.154089.md) · 14 December 2026 · v1.25 at `527e4d9` · [Observers](probes/reliability/) through `7775a06` · Supports [measurement](../decision_roadmap.md#4-supporting-work)

## Answer

One four-lane live comparison is weak evidence for this fixture. The same v1.25 release differed by −10.5 to +20.5 shots per subject over 30 s in 16 paired starts. In half the pairs the sign could be reversed by omitting one index on both sides. The controlled order endpoint succeeded in 125/128 lanes. It has little room to measure improvement. Isolated attack-cover assertions failed in 3/16 clean missions. Keep failures and diagnose the movement before attributing them to a test neighbour or the host. Confidence is high in these counterexamples on this host, lower in the precise rates. [One trace](#controller-observations) shows over 22 m lost without even one mismatching plan at the controller. [Two other traces](#endpoint-diagnostic) separate a near miss from a visit followed by departure.

## Question and scope

Which changes would be large compared with same-build variation? Are the intermittent failures seen in older runs reproducible in isolation?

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

Since 24 December 2026 `ab` runs without this override and records its settings. [What the value changes](../plans/bench_shipped_defaults.md#results) is measured there. The readings on this page were all made with 0.2 s.

In the four observed missions all actors initialized on the dedicated server and stayed alive and local. The ordinary spare VR soldier at [1012,1012] was present. No tagged versus untagged interactions were recorded through the monitored event paths. The 16 live pairs showed reciprocal knowledge 4, about 41.63 m separation and PATH off on the opponent. Their 30 s windows had 271–277 samples with a maximum observed step of 0.166 s.

All 16 scripted subjects started 10 m from the goal with MOVE visible, showed a cover hold, logged `doMove prior move` and reached within 1.5 m. In 185–188 samples per 20 s window, the first matching `LEADER PLANNED` point appeared at 11.515–11.721 s, consistent with the hand-back. First recorded visit at 15.178–15.786 s, closest 0.12–0.45 m. These are sample times. They do not establish when the engine first accepted the original request or which path ran in an uninstrumented miss.

## Analysis

[Analysis script](probes/reliability/summary.py), Python standard library. For each metric average the four lanes within a mission, then compare consecutive servers (second minus first). A conditional metric first averages its available values in each mission. Drop a pair from that metric only if either mission has no value, and report all contributing counts. For complete numeric metrics this gives the stock grand mean. For conditional metrics the stock aggregation can weight missions unequally.

The sample SD of pair differences estimates noise of a single four-lane comparison. Also report the largest raw gap, median absolute gap and sign counts. The exact two-sided sign check uses a fair coin on the non-ties. Inspect sensitivity by dropping one whole pair, one lane in one mission, and each index from both sides of a pair. Reaverage the remaining lanes of that mission. Order bias and differences in scenarios are descriptive checks.

For groups of 3, 6 and all sampled pairs, draw 20,000 samples with replacement from whole pair differences, keeping the original side order (seed 527 per metric). Report nearest-rank quantiles of the absolute means. At one pair use the observed distribution. The interval on the full signed mean is the raw percentile interval. The resampling preserves any observed bias. It cannot add an unseen failure or estimate rare tails from a small sample.

As a separate scale check, if independent pair differences had stable normal noise with the observed SD, a constant shift of roughly `(1.96 + 0.84) × SD / sqrt(pair count)` would put the mean 0.84 standard errors beyond a two-sided 5% cutoff, about 80% detection under that model. Treat this as a planning approximation with uncertain spread. It cannot resolve an improvement above a ceiling and is unreliable for sparse events or skewed samples. No universal repeat count follows.

## Results

The complete study used 88/88 completed dedicated missions, including the failures. 48 primary, 8 after another test, 8 scripted-only, 8 with the controller observer, 4 initial audit controls and 12 additional endpoint diagnostics. The collected diagnostics contained only the known startup messages and the CBA empty-settings notice in the two intentional default-setting missions. All 87 monitored workers ran serially, with only one scheduler slot observed. Research checkout refs were `4ae954f`, `b9380ef`, `00ca60b` and `7775a06`, including the accompanying observer changes in development. The tests and benchmark sources remained those of v1.25.

### Primary launches

16/16 completed isolated tests and 16/16 complete two-process comparisons, 48 fresh dedicated missions. No invalid setup, script errors, new warnings or overlapping slots observed. Retained every assertion failure. Stock startup background as above. The 47 monitored workers sampled one slot each. Host non-idle fraction 1.85–2.83% overall per job, highest one-minute load sampled 1.37, boot 7.19–8.95 s. A checkout change during pair 12 affected the subsequent reader invocation. Rechecked after restoring the research files. The PBO hashes agreed, both workers ran the pinned build, both logs matched the export, and the pair took 60.36 and 61.35 s. Omitting that pair moves the subject difference from +4.06 to +4.67.

These columns align independent test and benchmark series by index only. Test seconds are the integer RPT difference from suite start to finish. A and B are first and second worker. Live count and idle time are subject means over four lanes. Order successes are counts out of four. Benchmark worker seconds include startup and both scenarios. The ID identifies `bcombat-test-<id>` or the comparison's `-base-s1` and `-head-s1` workers. The first test preceded the ledger.

| # | Test ID | s | Test | Pair ID | Live count A / B | Idle s A / B | Order successes A / B | Worker s A / B |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | `pilot` | 40 | pass | `84fabff7` | 7.5 / 8 | 9.03 / 15.8 | 4 / 4 | 61.29 / 61.05 |
| 2 | `471a7b94` | 42 | pass | `17da5ad0` | 5.5 / 9.5 | 12.98 / 10.72 | 4 / 4 | 61.4 / 61.69 |
| 3 | `b53c2a1d` | 53 | pass | `645b688e` | 2.75 / 20.75 | 18.3 / 12.2 | 4 / 4 | 61.67 / 60.89 |
| 4 | `d3565d11` | 45 | pass | `10b5e580` | 15.5 / 34.5 | 8.9 / 4.92 | 4 / 3 | 61.51 / 60.47 |
| 5 | `757acb28` | 51 | fail | `dee7d3e6` | 9.25 / 6.75 | 16.1 / 17.4 | 3 / 4 | 60.86 / 61.89 |
| 6 | `fe17684c` | 49 | pass | `807fcdb0` | 20 / 15 | 10.45 / 11.35 | 4 / 4 | 61.21 / 61.01 |
| 7 | `d2836d1a` | 56 | pass | `09d89fff` | 18.5 / 8 | 14.57 / 9 | 4 / 4 | 60.93 / 60.72 |
| 8 | `f6d151ca` | 50 | fail | `d9dfd5f9` | 10.75 / 28.75 | 12.88 / 8.38 | 4 / 4 | 61.05 / 61.2 |
| 9 | `1f2315fe` | 48 | pass | `e94888fb` | 7.5 / 19.25 | 13.85 / 12.03 | 4 / 4 | 61.11 / 60.47 |
| 10 | `28e59c81` | 51 | pass | `5c47790e` | 18.75 / 12.25 | 9.35 / 6.6 | 4 / 4 | 60.94 / 60.53 |
| 11 | `aa2b6935` | 40 | pass | `d74af011` | 23 / 20.25 | 7.75 / 8.8 | 4 / 4 | 60.95 / 60.35 |
| 12 | `8d2b0c0c` | 45 | pass | `3560b1cf` | 24 / 19 | 8.85 / 13.25 | 4 / 4 | 60.36 / 61.35 |
| 13 | `5d7584c6` | 35 | pass | `0be7a80f` | 3.75 / 14.5 | 15.18 / 14.1 | 4 / 4 | 61.14 / 60.61 |
| 14 | `2fedb828` | 53 | fail | `2da2d048` | 8.5 / 29 | 9.82 / 9.5 | 4 / 4 | 61.33 / 60.56 |
| 15 | `625fc85b` | 61 | pass | `93e12d24` | 21 / 19 | 7.85 / 12.47 | 3 / 4 | 60.77 / 60.54 |
| 16 | `e67ad797` | 44 | pass | `ee14ab1b` | 11.75 / 8.5 | 13.57 / 15.05 | 4 / 4 | 61.17 / 60.53 |

13/16 isolated tests passed. **3/16 failed**, all K1 timeouts after successful ATTACK admission. No accepted drag was logged. The failure fraction was 19%, with a wide exact 95% interval of 4.0–45.6%. None of these failures required a predecessor test or another admitted worker. See [the individual traces](#isolated-assertion-traces).

### Differences on identical builds

All rows below have 16 mission pairs. Times in seconds, movement in metres, rates as fractions. SD and range describe individual differences. Intervals describe the resampled mean difference. The shift approximation uses 16 pairs. Omit it near saturation. Treat the remaining secondary estimates as descriptive, without multiple comparison correction.

| Mean per subject | A / B | B − A | SD | Median absolute gap | Range of differences | 95% resampled interval | Approx. shift |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Live subject count | 13.00 / 17.06 | +4.06 | 10.54 | 5.75 | −10.50 to +20.50 | −0.77 to +9.16 | 7.38 |
| Live opposing count | 33.16 / 36.05 | +2.89 | 7.33 | 5.50 | −9 to +15.50 | −0.53 to +6.38 | 5.14 |
| Live idle | 11.84 / 11.35 | −0.49 | 3.74 | 2.50 | −6.10 to +6.78 | −2.23 to +1.30 | 2.62 |
| Live longest idle | 7.93 / 8.43 | +0.50 | 3.23 | 2.63 | −6.38 to +5.73 | −1.07 to +1.97 | 2.26 |
| Live exposure | .240 / .246 | +.005 | .121 | .069 | −.178 to +.263 | −.050 to +.066 | .085 |
| Live displacement | 7.67 / 7.81 | +.14 | 5.24 | 2.65 | −6.58 to +13.68 | −2.13 to +2.85 | 3.67 |
| Live time to protection | 3.31 / 3.24 | −.06 | 2.18 | .30 | −5.90 to +5.90 | −1.14 to +1.03 | 1.53 |
| Order reached | .969 / .984 | +.016 | .111 | 0 | −.25 to +.25 | −.031 to +.063 | — |
| Order displacement | 9.947 / 9.927 | −.020 | .084 | .050 | −.175 to +.175 | −.059 to +.020 | .059 |
| Order exposure | .203 / .200 | −.003 | .012 | .009 | −.023 to +.023 | −.008 to +.003 | .008 |
| Order time to protection | 4.086 / 4.050 | −.036 | .237 | .188 | −.425 to +.400 | −.145 to +.078 | .166 |

Live protection observed in 64/64 and 63/64. The one missing time (pair 16, B, trial 2) accompanies exposure 1.00, 0.4 m displaced and 19 subject shots. Including this lane in the event rate matters. Every live lane showed both a cover task and a fire task. All 128 scripted lanes showed protection and a cover task, none showed a fire task or ended exposed. Zero sample variance on those indicators carries little information about improvements.

### What a short comparison can resolve

Whole-pair resampling, 90th / 95th percentiles of **absolute** differences of the average of N pairs. These include any launch bias. The 95th percentile at N = 1 is the sample maximum with 16 pairs.

| Metric | 1 | 3 | 6 | 16 |
| --- | --- | --- | --- | --- |
| Live subject count | 19 / 20.5 | 11.67 / 13.83 | 9.50 / 10.96 | 7.39 / 8.31 |
| Live idle s | 6.10 / 6.78 | 3.53 / 4.15 | 2.58 / 3.03 | 1.69 / 1.98 |
| Live exposure | .195 / .263 | .110 / .132 | .078 / .094 | .049 / .059 |
| Order reached | .25 / .25 | .083 / .083 | .083 / .083 | .047 / .063 |
| Order exposure | .023 / .023 | .012 / .013 | .009 / .011 | .007 / .008 |

- **Launch order.** Subject count higher in B in 8 pairs, lower in 8. Larger positive excursions produce the positive mean. First four averaged +10.38, next four 0, final eight +2.94. Idle favoured B in 9 pairs and A in 7. First and second half idle differences −1.68 and +0.70 s. B booted quicker in 12 pairs, mean advantage 0.19 s. These data leave an order effect unresolved. Even a small secondary interval can miss zero in an A/A run. Live prone time fraction differed by −.0109, interval −.0222 to −.0005, with 4 positive signs, 11 negative and one tie (sign check p = .118). Do not select the most favourable metric after looking at all of them.
- **Individual lanes.** Median within-mission SD of subject count 11.13. Dropping the same index from A and B reversed the sign in 8/16 individual pairs for subject count and 8/16 for idle. Largest change to one pair's count difference 10.17. Across the full sample, omitting one lane from one mission changed the count difference by at most 0.79. Dropping a whole pair gave +2.97 to +5.03. The aggregate remains imprecise even though no single pair explains it.
- **Site and order.** Live count means by index 12.91, 13.59, 13.91, 19.72. Lane 3 exceeded the other three lanes' mean by only 0.5 in the first half and by 12.0 in the second. The lane combines location, creation order and loop order. There is no clean site effect here. Omitting a fixed lane in every mission gives a mean difference between +1.27 and +7.52. Keep lane identity in exports.
- **Ceiling.** 125/128 scripted endpoints passed. Only 3/32 missions had a miss (exact 95% mission interval 2.0–25.0%). Pair 04 B trial 1, pair 05 A trial 0, pair 15 A trial 0, all three with 9.9 m moved. The other 13 pairs tied. A single failed lane changes a four-lane comparison by 25 percentage points. There are only 2.34 points of upward room at the pooled rate. Even three non-ties all in one direction would give a two-sided fair-sign probability of .25. This fixture can expose a substantial regression much more readily than a small improvement.

## Supplementary checks

### Order controls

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

The four scripted-only pairs (`a0c60743`, `686f0138`, `7c2b14b4`, `b37adc28`) completed in 29.7–30.4 s per worker. 31/32 endpoints passed. One failure in 8 missions (95% mission limits 0.3–52.7%), in A of the last pair, trial 0, with 7.3 m moved, a cover task observed and protection sampled at 4.1 s. That one lane drove a 0.70 m A/A gap in mean displacement. Omitting that pair changes +0.15 m overall to −0.033 m. Endpoint misses do occur without the earlier live scenario. Whether the frequency changes remains open.

After `test_suppression_fsm` passed, attack cover passed in 7/8 fresh missions. Worker IDs in order were `70df5384`, `e6a81467`, `dc67db35`, `a243c648`, `96d42c4b`, `6cdc42d1`, `d73bfa6d`, `fe1071ea`. Attack segment 42–51 s from predecessor pass to suite end, whole workers 64.5–74.5 s. One failure (95% limits 0.3–52.7%). With these denominators the study cannot confirm or exclude the higher rate after a predecessor in earlier runs.

The second mission with the predecessor, `e6a81467`, failed **K2**. After `test_suppression_fsm` passed, the subsequent attack test established a running move in the requested direction with a matching plan. Issued 23.979, first retry 28.907. At 29.740 the owner logged `doStop` for interruption and `doFollow anchor` on release. The stock three-second check found no qualifying stop or turn. At 32.7 s there were 10.2 m left. Eight samples through 35.7 read ATTACK with 0.0 m plan error while distance fell to 2.1 m, then the arrival predicate fired (1.5 m displayed). This failed both movement checks in one mission. The cleanup was recorded. Motion towards the old point continued. The trace cannot distinguish a surviving move from resumed activity selecting the same direction.

### Endpoint diagnostic

The first two stock misses each showed 9.9 m of displacement for a 10 m order. Possible explanations include an offset path, a visit followed by movement away, an earlier failure to hand back the order or a difference between sampled position and the final predicate. Add final position relative to the order, the closest sample and time, last sampled visit, speed and final reported plan to the supplementary `--case audit` readings. Keep the two-scenario order and stock settings. Search up to eight more diagnostic pairs for two independent missions showing a miss. Use this for classification only. Do not estimate a rate from the stopping sample. The reader also reconstructs the reported displacement from start and end and checks agreement at the distance threshold. Repeat the stock-setting `--case audit` command above with separate ledger names and inspect each with `readings.py`. Use `visit`, `closest`, `last_visit`, `end_m`, `end_xy` and `end_reached` together. Plan error −1 means no usable planned point. The extended pilot initially computed the geometric distance to an unused zero vector in `DoNotPlan`. The reader suppresses that value and the retained observer guards it directly.

In `0ae69dea`, A, trial 2, the subject started with MOVE at 10 m and acquired a cover hold. After `doMove prior move` on release, the first matching plan was sampled at 11.672 s. Closest 1.584 m at 16.010 s. End at 20.013 s, 1.588 m from goal, offset [+1.573,+0.217] m, speed zero, no current command and `DoNotPlan`. No visit within 186 samples (largest step .135 s). The observed 9.9 m displacement and missed endpoint are compatible with a hand-back followed by a lateral shortfall. The instrumented copy shows how this can happen. The unobserved trajectories of the three stock misses remain unknown.

The second independent case, `e0904b60`, A, trial 0, followed the same setup, hold and hand-back. First matching plan at 11.566 s. **Visited** at 15.572 s, closest 1.233 m at 15.773, last sampled visit 16.274. By 20.017 it was 2.189 m away with offset [−1.685,+1.398] m, `DoNotPlan`, no current command and 8.8 m reported displacement. This is a real endpoint miss **after** a visit. There were 189 samples, largest gap .133 s.

The stopping criterion was met after six additional diagnostic pairs (`d2c8a4e6`, `201171f4`, `0ae69dea`, `e562e033`, `bdb404cf`, `e0904b60`). All 48 scripted starts, holds, prior-move releases and matching plans verified. All 46 endpoint successes had a sampled visit as well, final error 0.16–0.81 m. Two still had a planned destination. Both misses had none. The same end mode occurs across both outcomes.

### Isolated assertion traces

The [stock test](../../tools/test_harness/bcombat_test.VR/tests/test_attack_cover.sqf) waits for two subordinates with an engine ATTACK. The group of four has an immobile leader and a visible immobile opponent, initiative and halt cover off for this part, direct hops off and full detail. The first request runs toward an open point 16 m west and 2 m south of a subordinate. This is a test of coexistence with native movement. An arrival or a specific early abandonment classified as dragged counts as success. A timeout does not. Later assertions separately exercise other legs, preemption, cleanup and retries.

The stock trace samples at about 0.5 s. Times below are mission seconds. Its two distances are **reported plan error relative to the requested point** and **actor distance to that point**. Both shown to 0.1 m. Each of these failures reached the request, started the task and moved via `moveTo`. The owner recorded a retry, an abandonment with reason `timed out`, `doStop` and release with `doFollow anchor`.

- Test 05, `757acb28`. Issued 3.664, first retry 7.138, timed out 21.748. From 10.8 to 17.4 the sampled plan matched while the actor stood 15.8 m away. At 19.5 and 20.0 `moveToCompleted` was true with 11.2 m plan error and 10.8 then 10.6 m left. Later false. Final trace 10.2 m short.
- Test 08, `f6d151ca`. Issued 2.428, first retry 5.492, timed out 20.461. Plan errors 591.6 and 554.7 m at 6.1 and 6.6 gave way to 4.0 at 7.1 and 0.0 from 7.6 through 21.0. With the same displayed `ATTACK` and `LEADER PLANNED` the actor moved from 3.9 m away at 7.6 to 18.4 m at 13.3. It eventually turned back. Final sample 13.4 m short. Neither completion nor failure bit was set at any sample.
- Test 14, `2fedb828`. Issued 3.593, first retry 7.162, timed out 21.756. Both plan error and distance were 16.2 m at 6.7 with `moveToCompleted` true. After the retry, a plan matching to 0.1 m while still 16.2 m away through 12.8. At 16.3 and 16.9 another completion with 9.8 m plan error, 9.1 then 8.6 m left. From 17.4 a matching plan again. Distance still 8.8 m at the last reading, 24.1. The trace waits until no active task, so samples can extend past release of the cover move.

These observations defeat a simple inference from matching destination to progress. They cannot establish a continuously unchanged plan or the cause of the movement. In particular, the [controller](../../addons/main/lib/task.sqf) only writes `given again` on its **first** reissue. Its drag classifier deliberately requires a different plan as well as displacement to avoid mistaking detours for takeovers. Physical movement also delays a stationary retry, including when going away.

For a bounded diagnostic, inspect the classifier directly in eight additional fresh missions, separate from the stock sample. The [insertion-only observer](probes/reliability/leg.sqf) wraps the real function once for that leg, returns its original result and restores it before the next assertion. It records the caller's retry count at observation time. It flushes after the last assertion. The [reader](probes/reliability/leg.py) splits continuous runs of observed active, matched samples at any change of retry count and measures the largest increase in distance within one such run. A retry after the last sample would be invisible. The observer adds work each call, and its outcomes cannot replace the stock estimates.

```sh
for i in 01 02 03 04 05 06 07 08; do
  python3 "$p/run.py" suite -k test_attack_cover --case leg --timeout 200 --log "$d/leg$i.rpt" --ledger "$d/leg$i.jsonl"
  python3 "$p/reliability/check.py" "$d/leg$i.rpt"
  python3 "$p/reliability/leg.py" "$d/leg$i.rpt"
done
```

### Controller observations

Eight accepted instrumented missions, IDs `fcfcbe24`, `db751e5c`, `fa1b3051`, `d5df6643`, `b7197e0e`, `25aaead6`, `a61447bf`, `5a12b6b0`. Worker time 52.5–65.1 s. Seven K1 arrivals with no observed retry, 42–59 calls each, largest matched increase under 0.02 m. One K1 timeout. Six whole tests passed. The observer recorded local actors throughout and the reader checked offsets against the original goal, consecutive retries, times and the stock verdict. On disposable copies the reader rejected five corruptions to the count, sequence, locality and geometric controls.

An independent observed failure, `fa1b3051`, helps interpret test 08. 129 classifier calls. The request began at 3.656, the first logged retry at 6.989 followed a 9.57 m plan error. A second retry at 18.673 appeared in the caller's retry counter and issue time only. It timed out at 21.710. The final test reading was 20.92 m short.

**Between those retries**, 55 consecutive classifier calls from 8.393 to 15.808 (largest gap .167 s) all read a zero plan error, active ATTACK, retry count 1, last issue 6.989 and both completion and failure false. Each returned `normal` without detecting a drag. Distance never decreased at those calls. It rose from 3.66 to 26.20 m. Horizontal offsets in metres from the original goal changed from [3.09,1.96] to [18.69,18.37]. This was movement away from a fixed point, corroborated by the stock half-second trace. The controller's last physical step was at most 1.44 s old during those calls. At 18.673 that clock still read 15.541 and a stationary retry became possible.

Thus the controller can see the requested plan at **every decision** over sustained movement away, with no bCombat reissue during that interval. This excludes an artefact of sampling just the moments of reissue. It cannot tell us about intervening engine updates or which internal plan drove the motion. The [movement study](movement_semantics.md#signal-table) also records legitimate detours. Treat this as evidence for recording divergence alongside plan, retry, coasting and owner history. Distance lost alone cannot classify a takeover.

One of the seven K1 arrivals, `5a12b6b0`, went on to fail K2 after the wrapper was restored. It had no suppression predecessor. This is a second example of the same pattern as [the order control](#order-controls). Issued 10.323, first retry 14.725, interrupted and released 15.227. Eight readings from 18.3 through 21.3 showed ATTACK with 0.0 m plan error, distance falling from 10.2 to 1.5 m, then 1.0 m left at the assertion. Both K2 examples followed a retry by less than one second. This is insufficient evidence for a retry cause. [Earlier investigations](../command_ownership.md) also describe failures without reissue. Prior K1 observation changes the timing context. Keep this example out of both uninstrumented failure rates.

## Implications

- **Retain the assertions.** A clean RPT and a passed setup guard can accompany a consequential motion failure. Classify setup, script, timeout, release and post-release motion separately. Check the time since each real retry. Repeating into a pass would have discarded all three isolated timeouts.
- **A/B planning.** For this specific live scene a change of four shots over 30 s is comparable to the observed mean A/A gap. Even 16 comparable pairs have a rough shift scale around seven shots or 2.6 s idle. Prespecify a useful effect and a primary metric, counterbalance launch order across separate invocations and keep the sign relative to the candidate build. Report mission-level differences and the distribution across lanes along with **both** activity and exposure. A larger shot count alone is ambiguous.
- **Controlled scenarios.** Use the scripted endpoint to flag regressions. Add separate observations of the hand-back, closest approach, visit, end error and time to protection for engineering diagnosis. Keep the current threshold visible. Recalibrate when changing scene, game, mod, runner, concurrency or settings.
- **Limits.** High confidence in the counterexamples and observed variation. Modest confidence in the scale of typical differences on this host. Low confidence in exact failure probabilities, order effects and tails. Neither helper instrumentation nor a serial dedicated run measures concurrent shards, other hardware, HC ownership or what human players see. No implementation change is required to use these diagnostics.
