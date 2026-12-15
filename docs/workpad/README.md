# On the coordinator's desk

**Handover · 15 December 2026** · [How to take over](../coordinator.md) · [Decision roadmap](../decision_roadmap.md)

**Gameplay baseline · v1.26, `9ad144b`.** The maintainer playtested and accepted the smoke, hop and perceived-evidence changes in that release. The [public guide](../../readme.md) and [coordinator workflow](../coordinator.md#who-integrates-into-master) have since been updated. Check the first-parent history of `master` and the refs below before resuming.

## The next decision

**Wait for Movement Authority before deciding whether to integrate the cover launch guard.** The maintainer wants to preserve both responsive individual movement and control of the mission route. An AI leader can change a soldier's immediate destination while the group still has the same objective. Can we distinguish that from a new personal order well enough to act safely?

- **Research in progress** on a separate host. Expect `codex/movement_authority_research` on origin when the investigator finishes. No published tip was visible at the last check. Look for the report and probe revisions before commissioning a repeat.
- **Candidate on hold** at `origin/codex/cover_launch_integrity` (`23b407c`). Read [why the order fix and the arrival results need separate checks](cover_launch.md). The branch's playtest checklist predates the wider investigation. Human acceptance is outstanding.
- **After delivery**, compare the findings with the candidate's actual order checks. Recommend keeping, revising or replacing the guard and identify the smallest remaining playtest. Resolve the launch decision before pinning the [P3 experiment](../decision_roadmap.md#p3).

## Independent work

| Delivery | Where to look | Next action |
| --- | --- | --- |
| [Benchmark artifacts](#benchmark-artifact-validation) | Benchmark Tooling is implementing validation, build identification and selective archival on `codex/benchmark_artifacts` from `b60718a`. | Await the pushed branch. Check mixed files, reused builds and offline replay before deciding on integration with the maintainer. |
| [Settings audit](settings_1_26.md) | Optional snapshot of all 82 controls on `9ad144b` | Revisit player-led Halt Cover when scoping [halt decisions](../decision_roadmap.md#p4). The setting exists but normal maintenance skips player-led groups. Fixing it would change gameplay. |

## Benchmark artifact validation

The [offline analyzer](../../tools/benchmark_analysis.md#standard-behaviour-review) landed in `63fa88d`. The follow-up should let us keep selected release baselines, decisive comparisons and exceptional failed evidence under `docs/benchmarks/`. Routine runs stay local. Verify that the manifest distinguishes the actual mod built on each side from the checkout supplying the scenarios. Legacy evidence must retain its limitations.

The coordinator reran all 32 offline tests from `373f357` and checked six historical run directories. For `attack_red_damage`, all five selected deltas matched independent CSV calculations in both the reversed A/B and the same-build A/A. The tool excluded a run with fixture failures, kept two working trees separate and showed that faster rejoining coincided with fewer measured outcomes. See the [launch note](cover_launch.md) for the separate matched-request study.

**Reproduction · files from different runs with the same layout.** In a scratch copy, pairing `report.md` and `plan.json` from `653b6343` with `rows.csv` from `cfcdbefc` passed the structural checks. The analyzer attributed a gain of 7.90 m per soldier to a build whose original `bench_advance/advance_limited/wAdvance` difference was 26.05 m.

Extend [the crossed-files test](../../tools/test_analyze_benchmarks.py) with identical keys and different values. Make the synthetic tables realistic where they currently use `999`. In [the reader](../../tools/benchmark_analysis/artifacts.py), compare the original sides and measured counts with the tables at [the runner's display precision](../../tools/run_tests.py). Exclude a mismatch before filtering and identify the offending field. Test rounding, `na`, sparse lanes and categories. Keep every estimate based on raw rows. Matching rounded tables cannot prove common origin. A future runner manifest with file digests could give stronger evidence.

## Maintaining this directory

Only the designated coordinator edits this workpad. Replace the summary when the next decision changes. Link a short note for an unresolved comparison or a longer inventory that would be expensive to reconstruct. Keep settled work in the [project records](../AGENTS.md#where-information-belongs) and let Git preserve earlier versions. A successor should be able to start from this page and skip unrelated files.
