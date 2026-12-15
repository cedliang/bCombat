# On the coordinator's desk

**Handover · 15 December 2026** · [How to take over](../coordinator.md) · [Decision roadmap](../decision_roadmap.md)

**Gameplay baseline · v1.26, `9ad144b`.** The maintainer playtested and accepted the smoke, hop and perceived-evidence changes in that release. The [public guide](../../readme.md) and [coordinator workflow](../coordinator.md#who-integrates-into-master) have since been updated. Check the first-parent history of `master` and the refs below before resuming.

## The next decision

**Revise the cover launch candidate before playtest.** The [launch note](cover_launch.md) gives the evidence and proposed experiment.

- **[Movement authority](../research/movement_authority.md) merged in `925cdc9`.** Use the [pinned research checkout](../research/probes/movement_authority/README.md) for replay. A universal classifier for movement orders has counterexamples in both directions.
- **Hold `origin/codex/cover_launch_integrity` at `23b407c`.** Keep the final order check. Test a change in whether the old plan still matches the active waypoint. A separate comparison must investigate lower cover arrivals during an existing ATTACK. The original stress fixture is available on the coordinator host.
- **Sequence.** Verify changed orders and uninterrupted movement before the [human checks](../research/probes/movement_authority/manual.md). Pin [P3](../decision_roadmap.md#p3) after resolving the launch branch. Further general research into order sources need not hold up the roadmap.

## Independent work

| Delivery | Where to look | Next action |
| --- | --- | --- |
| [Benchmark artifacts](#benchmark-artifact-validation) | Reviewed `origin/codex/benchmark_artifacts` at `afd70df` from `b60718a`. | Recommend merging. Await the maintainer's decision. |
| [Settings audit](settings_1_26.md) | Optional snapshot of all 82 controls on `9ad144b` | Revisit player-led Halt Cover when scoping [halt decisions](../decision_roadmap.md#p4). The setting exists but normal maintenance skips player-led groups. Fixing it would change gameplay. |

## Benchmark artifact validation

The [offline analyzer](../../tools/benchmark_analysis.md#standard-behaviour-review) landed in `63fa88d`. The [proposed archive policy](https://github.com/cedliang/bCombat/blob/afd70df/docs/benchmarks/README.md) keeps selected release baselines, decisive comparisons and exceptional failed evidence. Routine runs stay local. Retain the conservative whole-mission compatibility check.

**Coordinator checks on `73e71f3`.** All 49 offline tests and the harness self-test passed with both deliveries applied to a scratch checkout. The analyzer detected the crossed legacy files from `653b6343` and `cfcdbefc` and a swapped new CSV. Exporting two opposite A/B runs and two A/A runs reproduced identical text, Markdown and JSON on Python 3.14. Both gameplay PBO hashes matched the movement study. Reused builds kept their source marked unknown.

**Corrections verified at `afd70df`.** A difference in table rounding had excluded 20 of 26 healthy historical runs on Python 3.11.18. Both 3.11.18 and 3.14.10 now accept all 26 and pass all 55 offline tests. Cross-version replay of the fresh A/B and A/A produced identical text, Markdown and JSON. Git saw both `build` and `releases` archives. The runner checks for input changes around compilation and freezes the server configuration. Mounted content hashes remain the best evidence of what ran.

## Maintaining this directory

Only the designated coordinator edits this workpad. Replace the summary when the next decision changes. Link a short note for an unresolved comparison or a longer inventory that would be expensive to reconstruct. Keep settled work in the [project records](../AGENTS.md#where-information-belongs) and let Git preserve earlier versions. A successor should be able to start from this page and skip unrelated files.
