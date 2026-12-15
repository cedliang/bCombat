# Selected benchmark evidence

Keep routine development runs in the ignored `.hemttout/test/ab/`. This directory is for small, reviewed collections that help someone revisit a specific release or decision.

- **Release baselines.** Prefer a clean, pinned Git build with repeated A/A evidence for the important scenarios. Preserve the benchmark checkout, measured environment and limits alongside the release record. Refresh the baseline if fixtures or the runtime change.
- **Decisive comparisons.** Keep the original comparisons, including contrary results, and related same-baseline A/A runs used for a decision. Link the collection from the review. Record human observations and remaining uncertainty there. No result decides gameplay acceptance automatically.
- **Exceptional failures.** Preserve a complete failure only if the failure itself informs a decision. Give `--failed-reason "why it matters"`. Its index entry and analysis stay excluded. Missing trials, mixed files and corrupt bundles are ineligible even with a reason. Keep logs locally for diagnosis.
- **Legacy evidence.** Use `--allow-legacy` only for intact historical triples with independently reviewed provenance. The rounded cells and coverage must agree. Short Git IDs, binary identity, common trailing losses and fixture equality may remain uncertain. A collection checksum records the bytes at export time. It cannot authenticate their origin. Keep legacy runs in separate collections.

## Export and replay

From the repository root, substitute your actual IDs and a new collection name. Review the [analysis](../../tools/benchmark_analysis.md#standard-behaviour-review) first. The following IDs illustrate the layout.

```sh
AB=.hemttout/test/ab
run=ab1-111111111111
aa=ab1-222222222222
python3 tools/archive_benchmarks.py release_1_26_hop "$AB/$run" \
  --noise "$AB/$aa" --baseline 9ad144b \
  --purpose "Preserve the hop comparison and its same-build variation" \
  --reference "v1.26"

evidence=docs/benchmarks/release_1_26_hop
python3 tools/analyze_benchmarks.py "$evidence/$run" --noise "$evidence/$aa" \
  --baseline 9ad144b --report /tmp/hop-review.md
```

Pass more comparison directories as positional arguments and repeat `--noise` for other related controls. A release A/A can also stand alone as a positional run. Use a decision link, revision or release tag as `--reference`. Keep the text portable and free of secrets and local paths.

The [exporter](../../tools/archive_benchmarks.py) validates the entire selection and its staged copies before publishing one new directory. It refuses overwrites, symlinked inputs, duplicate IDs and incompatible evidence. It never invokes Git. Inspect the collection before adding it to version control, especially any free text, failure details and legacy descriptions. If an original contains sensitive data, keep it local. Editing an original invalidates the evidence.

- `index.json` records the purpose, reference, baseline, original run IDs, A/B or A/A roles, orientation, execution health, any failure rationale and SHA-256 digests. Use its baseline and run list for replay.
- Each `<run_id>/` contains only `rows.csv`, `report.md`, `plan.json` and, when issued, `manifest.json`. Preserve names and bytes. The local attributes file disables line-ending conversion for these files.
- Regenerate analysis as needed outside the collection. To replay elsewhere, copy the collection and `tools/analyze_benchmarks.py` with its sibling `tools/benchmark_analysis/` package. Python 3.10+ suffices. The analyzer validates the individual runs directly. The collection index documents selection and is independent of the estimates.
