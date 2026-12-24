# Reviewing bCombat A/B benchmarks offline

Use [analyze_benchmarks.py](analyze_benchmarks.py) after [the A/B runner](AGENTS.md#comparing-builds-run_testspy-ab) finishes. A successful run establishes fixture health. A change in a metric calls for interpretation in the scenario and, ultimately, playtesting.

The analyzer needs Python 3.10+ and its sibling [benchmark_analysis](benchmark_analysis/) package. Both are portable. The tool uses the standard library, reads existing files and runs without Git, HEMTT, Docker, Arma or network access. No build checkout or worker logs are required.

## Standard behaviour review

After each behavioural A/B, take the run ID from the runner's output. Start with the whole run. The example uses `0b2cad24` in place of your ID.

```sh
AB=.hemttout/test/ab
run=0b2cad24
python3 tools/analyze_benchmarks.py "$AB/$run" --report "$AB/${run}-review.md"
```

1. **Check what ran.** Confirm the original sides, source revisions, mounted mod digests, benchmark checkout and scenario coverage. Read exclusions first. A successful analyzer exit can still leave no usable comparison. If an input is missing or a digest fails, recover the original directory or record the gap. Never splice files from another run.
   For independent encounters, use fresh sites or separate missions. If reusing a site, record initial acquisition, VIEW and FIRE transmission and surviving smoke from the previous encounter. A disabled bCombat smoke setting can still leave native throws. Keep smoke in ordinary gameplay comparisons. Retain failed setups and report their denominators separately. See the [reused-site control](../docs/workpad/after_1_28.md#parallel-checks-with-a-decision-to-change).
2. **Check the intended effect and the behaviour to preserve.** Read those scenarios in the full report even if they missed the terminal shortlist. Compare related metrics, units and measured/emitted counts. Then scan the shortlist for unexpected changes elsewhere. For live differences, check repeat variation and a matching same-build A/A before drawing conclusions.
3. **Record the decision.** Give build IDs, the checkout revision supplying the scenarios, any local changes, relevant settings, commands, repeats and decisive values on both sides. Include missing outcomes, exclusions, conflicting evidence and what still needs playtesting. Keep this summary in the plan or review so it survives the worktree.

Keep routine runs in the ignored `.hemttout/` directory. For replay preserve the original `<run_id>/` name and **all four files** together, including `rows.csv`, `report.md`, `plan.json` and `manifest.json`. The runner's `--csv` and `--report` copies omit the plan and manifest. Keep diagnostic logs locally. For release baselines, decisive comparisons and their A/A controls, use [selective archival](../docs/benchmarks/README.md). Older runs have three files and weaker evidence.

## Focus the comparison

Set `AB` as above or point it to a copy of the runs. Replace the historical IDs below with your own. See `python3 tools/analyze_benchmarks.py --help` for all options.

For a candidate against a release, include either comparison order. Add a same-release reference and save the detail outside the input directories.

```sh
python3 tools/analyze_benchmarks.py "$AB/753debc7" "$AB/6035b572" \
  --baseline 9ad144b --candidate 23b407c --noise "$AB/aa3dfb27" \
  --benchmark attack --scenario attack_red_damage \
  --metric wCovMove,wCovArr,wCovLost,wLostShare,wAdvance \
  --report /tmp/attack.md --json /tmp/attack.json
```

For several candidates, keep each build's comparison to the baseline separate. Narrow down to a particular trial when lanes represent different interventions.

```sh
python3 tools/analyze_benchmarks.py "$AB/653b6343" "$AB/cfcdbefc" \
  --baseline 9ad144b --top 10 --report /tmp/broad.md
python3 tools/analyze_benchmarks.py "$AB/653b6343" "$AB/cfcdbefc" \
  --benchmark cover_launch --scenario launch_move --trial 2
```

- `--benchmark`, `--scenario` and `--metric` match case-insensitive substrings in their own fields. Combine alternatives with commas or repeat the option. Different fields must all match. `--trial` selects a zero-based trial after whole-run validation.
- `--top` limits the review leads per candidate (default 8). Markdown links go to full scenario tables. The tables and JSON retain every matching metric regardless of the limit.
- `--report` and `--json` replace the named outputs. Keep them separate and outside all inputs. Exit 0 means the analysis ran, even if all runs were excluded. Invalid requests and unreadable or unsupported inputs return 2.

## Establish identity and direction

The original `base` and `head` labels appear in the provenance. The tool computes **candidate minus baseline** from raw CSV values. The runner's rounded tables serve only as a cross-check.

- New Git builds require both the full resolved revision and the tested mod digest to agree, including cache hits. Use the full SHA or an unambiguous prefix of at least seven digits. If one revision produced different binaries, use the displayed `SHA@digest` IDs. A cached revision describes the cache request. The hash identifies the bytes actually mounted.
- Local builds use `local@digest`. Equal mounted bytes group together even if the checkout state differs. A fresh working-tree build records the checkout revision and dirty flag, including untracked files. `--no-build` records an unknown source for the reused binary. The checkout supplying the scenarios remains separately identifiable. Local and Git builds have separate labels by default.
- Legacy Git builds use the exact recorded ID. Conflicting descriptions require distinct identities. Short-ID collisions with identical descriptions cannot be detected. Legacy working trees and unknown descriptions each have a run-specific identity, even for reportedly clean trees.
- To assert a verified identity, repeat `--identify RUN:base=ID` or `--identify RUN:head=ID`. For example, use `--identify trial1:head=snapshot_x --identify trial2:base=snapshot_x` only if you independently know those sides used the same snapshot. The original descriptions remain in the report. Labels cannot restore missing health evidence.
- Without `--baseline` the shared build becomes the baseline. If both choices work, the first run's base wins unless `--candidate` selects it as the candidate. Repeat `--candidate` to check the **entire** set of expected candidates. Unrelated comparisons are rejected.
- A run whose missions held several scenes never pools with one that gave each scene a fresh mission, and neither serves as the other's A/A. The review reads this from `plan.json` and notes a chained run, with how many scene runs came after another scene. A side plans its routes around enemies an earlier scene deleted alive ([why](../docs/research/used_ground.md)).
- An A/A run compares the same baseline twice, in original head minus base order. Pass it alone, alongside other runs or via repeatable `--noise`, which requires identical identities. A/A never enters A/B estimates. A shared baseline is required for all supplied runs, including references.

A repeated path, repeated run ID or byte-identical copy of the input artifacts is rejected. Identical CSVs with different metadata warrant a check for independent collection. Explicit labels cannot combine conflicting mod digests or Git revisions. Analyse legacy and manifested runs separately.

## What the manifest verifies

New `ab1-…` runs include a versioned manifest with SHA-256 digests of the three original files. The report also carries the run ID and a digest binding the metadata, rows and plan. A missing manifest on a marked run, a renamed directory, an unsupported version or an integrity failure stops analysis and export. These checks catch accidental changes. Anyone who can rewrite the entire bundle can also recompute the hashes.

- The runner snapshots both mod directories, the benchmark mission and `server.cfg`. Directory digests cover relative file names and byte digests in sorted order, independent of parent paths and timestamps. The main mod PBO and each packed worker mission also have exact file hashes. The worker list follows plan order, with one mission per pair shared between builds. PBO timestamps and assignments may differ between runs.
- A fresh local build checks HEAD and dirty state under the build lock before building and after copying. It also compares `addons/` and `.hemtt/` contents across the build. Git status explicitly includes nonignored untracked files. If preparation detects changes, retry on a stable checkout. These checks can miss changes made and undone between samples. The mounted digests identify the tested files.
- Pooling and A/A matching require the same mission source digest, server configuration digest and overlapping scenario declarations (window and expected trials). The whole mission includes helpers and unrelated tests, so even an unrelated fixture edit may require a separate analysis. The benchmark checkout can differ if inputs agree.
- The forced bCombat settings of a run (`ab --force-setting`) must agree as well, and the refusal names them first. A manifest without that record counts as a run with the suite's settings file, riflemen's suppressive bursts forced to 0.2 s. The review prints the settings and what each scenario ran off its default. The defaults themselves belong to the build. Where base and head ship different ones, the review lists them.
- The environment records the installed Python and HEMTT versions and observed Arma and CBA versions in pair order, base then head. Unknown observations are explicit. Conflicting known runtime versions prevent pooling. Missing versions leave uncertainty. The manifest also records the selected scenarios, repeat count, resolved jobs, requested worker limit, timeout override and build reuse option. Actual concurrency can be lower. The recorded versions cannot prove identical host load, server data or execution timing.

## Reviewing an accelerated screen

A `fast1-…` run uses 2× time. **Only normal speed can support a merge or release.** Read each accelerated A/A on its own to inspect the experiment's control. The analyzer lists it under `comparisons` and leaves `references` empty. It refuses accelerated `--noise` and mixed A/A inputs. The [teamfight noise reader](../docs/research/probes/larger_fights_baseline/paired_floor.py) accepts normal speed only.

For runs with an explicit server target or acceleration, inspect `metadata.clock` in the manifest. The standard and teamfight analyzers check the requested speed, server FPS, idle client and compensation census before pooling. A reversed comparison must retain the census associated with each mounted build. A run without observations belongs to a separate series. The per-scenario records include mission and real seconds, frame count, step lengths in milliseconds (median, p95 and maximum), steps at the ceiling, and peer lag in seconds where applicable.

The clock check excludes a mission if any scenario misses its speed by more than 3%, misses its target frames per mission second (server FPS divided by time scale) by more than 10%, or reaches the 99.9 ms threshold for a lost step. The report counts those missions and names the worker and reason. **Both sides of the affected pair** leave the tables and estimates, including all other scenes in a chained mission. The original CSV still contains every emitted row. Whole-run coverage and fixture checks still apply. In review JSON, `excluded_repeats` identifies the omitted repeats per case. The teamfight ledger distinguishes the rejected mission from a healthy partner.

## Read coverage before deltas

The tool checks health, reported problems, plan assignments, repeat IDs, trial gaps, duplicates and all report tables **before filtering or changing direction**. It reproduces the runner's original base, head and Δ cells from the CSV, including two-decimal rounding, displayed counts, `na`, absent sides and category frequencies. Each metric uses only rows that emitted it. A mismatched cell or key, a fixture problem anywhere, missing health or plan, missing trials or inconsistent assignments excludes the whole run. Individual observations remain available where readable. All copies of a duplicate row are discarded. A missing CSV or unreadable layout produces an error.

New reports specify `table_sum` as `neumaier-v1` in the manifest. Their displayed means and differences use compensated float summation in CSV order on every supported Python version. Older reports, including original v1 manifests without that field, used Python's built-in `sum`. One rule (sequential or compensated) must reproduce the **entire report** exactly. There is no per-cell tolerance. Analysis continues to use the raw decimal observations.

`plan.json` assigns each benchmark/scenario repeat to one worker pair, counted from 1. New manifests supply the declared trial count, including final trials missing everywhere. For legacy inputs the analyzer infers trial 0 through the highest observed ID across both sides and all repeats. A trailing trial lost everywhere can escape detection. Rounded legacy summaries cannot detect every swap, including changes below display precision, compensating changes or different sparse lanes with matching summaries. They cannot prove common origin.

| Observed input | Treatment |
| --- | --- |
| `0` | Measured, included in the mean |
| `na` | Emitted but unmeasured, such as never protected or inapplicable |
| Blank CSV cell | Metric absent on this row. Some scenarios intentionally emit different metrics by lane |
| Missing trial | No usable row. Excludes the run |

For each benchmark/scenario/metric, compare only matching emitted trial IDs across sides and repeats, counting `na` as emitted. A changing layout or mixed numeric and text schema withholds the affected contrast. Stable sparse metrics use just the emitting lanes. The report identifies missing fields per run. Across eligible runs the scenario trial span, emitting lanes and value types must agree. A/A matching uses the same checks. Check individual run tables if different runs exercised different subsets of the suite.

## How the estimates work

1. **Within one run**, average the measured trial values on each side just as the runner does. Each emitted fraction or ratio is one trial's measurement. Internal soldier, event and sample denominators generally cannot be recovered. Even when measured trial counts differ, each side retains its own conditional mean.
2. **Across runs**, average the side means of runs with measurements on both sides, giving each such run equal weight. Subtract these means. A longer run provides more repeat evidence without outweighing a shorter replication. The relative change is 100 × Δ / baseline. The display omits it for negative candidates and baselines below 0.001 in native units to avoid sign reversals and unstable percentages near zero. That presentation rule never affects inclusion or ranking.
3. **Availability** is measured / emitted, including `na` in the denominator. `n/N` gives raw counts across eligible runs. The availability change in percentage points (pp) averages the run-level changes equally, including zero-event runs. `used` distinguishes measurements contributing to the value estimate when fewer contribute. An isolated one-sided mean remains visible with no contrast. Categories show counts per run and equal-run shares among measured responses, with share changes in pp.
4. **Variation** uses the signs and range of candidate-minus-baseline means within each repeat and within each run. `5−/0=/3+` means five lower, zero tied and three higher. Only repeats with measured values on both sides have numeric deltas. Thus the range may cover fewer repeats, and its midpoint or average need not equal the headline delta. The individual table maps `2/s4` to repeat 2, worker logs `base-s4.log` and `head-s4.log`. The JSON retains per-repeat denominators.
5. **Interpretation** stays descriptive. Trials can share a mission and process. Matched scenarios need not produce identical simulations. An observed A/A difference and repeat range describe those runs only. Different repeat counts matter. Avoid reading a noise floor, confidence interval, causal mechanism or acceptance threshold into them.

### Worked example with synthetic rows

The offline test `test_reverse_and_hand_calculated_weights` exercises this case. Each pair of numbers is one repeat.

| Run | Original base | Original head | Baseline mean | Candidate mean | Δ |
| --- | --- | --- | --- | --- | --- |
| Short | baseline (1, 3) | candidate (5, 7) | 2 | 6 | +4 |
| Long | candidate (7, 9), (8, 10), (9, 11) | baseline (10, 10) three times | 10 | 9 | −1 |

The review shows **6 → 7.5, Δ +1.5 (+25%)** and flags opposite run signs. Equal weight gives (4 − 1) / 2 = 1.5. Pooling eight trials per side would give +0.25. Repeat deltas span −2 to +4. Inspect the differing runs before drawing conclusions.

## Choosing what to investigate

The shortlist is a reading order. A positive change has no automatic interpretation.

1. Reserve a place for the largest absolute availability change, the first opposite run signs, the largest absolute category share shift and the first coverage or schema conflict, when present. Deduplicate metrics.
2. For nonzero numeric deltas, take the largest absolute change in each unit, then the next in each unit and so on. Unregistered metrics compete only with the same metric in the same benchmark. Within a round, prefer agreement across multiple runs, then agreement with the estimate across multiple measured repeat pairs, then compatible A/A context, then known units. Remaining ties use benchmark, scenario and metric names.
3. Remaining slots can show other coverage changes, unavailable contrasts and observations in a small selection. Related deltas give context for selected scenarios. Narrow the filters to investigate fields that fall outside the shortlist.

The optional [unit and interpretation notes](benchmark_analysis/metrics.py) are scoped by benchmark. In `bench_attack`, `wCovMove`, `wCovArr` and `wCovLost` measure requests, arrivals and losses per west soldier. More arrivals can reflect more requests. `wLostShare` uses the separate tracer's lost / (lost + arrived) within each trial. It omits trials without those tracked outcomes. `wAdvance` measures progress. These fields alone cannot establish a per-request arrival probability or the cause of an outcome.

For the teamfight scenes the mod's action records give what those counts cannot: each run to cover from its request to its ending, so the share that started, arrived and held, the time to each step and the reason of every ending are per request. `python3 tools/action_records.py <run_dir>` prints them by scene and build ([test guide](AGENTS.md#comparing-builds-run_testspy-ab), [format and limits](../docs/plans/funnel_logging.md#stage-1-as-built)). Its columns for one build against itself differed by a quarter in the number of runs with two missions a cell, so read its paired differences only over many pairs.

For timing, read `tProtected` with `protected` and `tRejoin` with its own availability. The `rejoined` flag checks a different final-distance condition. For mixed signs, inspect the per-run and repeat tables. For a single repeat or missing A/A context, prioritise a matching rerun if the effect matters in play. Resolve fixture or coverage issues before interpreting a difference.

## Follow the evidence

JSON `runs` records identity, original sides, the full `manifest` (null for legacy), health, issues, worker assignments and filtered raw strings. `comparisons` has one entry per candidate and `references` holds A/A results. Each metric has individual `runs` with repeats, an `estimate` or a reason for withholding it, and any compatible `reference`. `estimate.runs` supplies availability and `estimate.value_runs` supplies values. JSON differences and fractions are in the original scale. Only `relative_pct` is already a percentage. The text uses up to four significant digits.

Run the generated-fixture suite without live resources.

```sh
python3 tools/test_analyze_benchmarks.py
```
