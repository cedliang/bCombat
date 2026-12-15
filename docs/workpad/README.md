# On the coordinator's desk

**Handover · 15 December 2026** · [How to take over](../coordinator.md) · [Decision roadmap](../decision_roadmap.md)

**Gameplay baseline · v1.26, `9ad144b`.** The maintainer playtested and accepted the smoke, hop and perceived-evidence changes in that release. The [public guide](../../readme.md) and [coordinator workflow](../coordinator.md#who-integrates-into-master) have since been updated. Check the first-parent history of `master` and the refs below before resuming.

## The next decision

**Revise the cover launch candidate before playtest.** The [launch note](cover_launch.md) gives the evidence and proposed experiment.

- **[Movement authority](../research/movement_authority.md) merged in `925cdc9`.** Use the [pinned research checkout](../research/probes/movement_authority/README.md) for replay. A universal classifier for movement orders has counterexamples in both directions.
- **Hold `origin/codex/cover_launch_integrity` at `23b407c`.** Keep the final order check. Test a change in whether the old plan still matches the active waypoint. A separate comparison must investigate lower cover arrivals during an existing ATTACK. The original stress fixture is available on the coordinator host.
- **Sequence.** Verify changed orders and uninterrupted movement before the [human checks](../research/probes/movement_authority/manual.md). Pin [P3](../decision_roadmap.md#p3) after resolving the launch branch. Further general research into order sources need not hold up the roadmap.

## Review and follow-up

The [benchmark archive workflow](../benchmarks/README.md) landed in `c8ecd25`. Use the [analyzer](../../tools/benchmark_analysis.md#standard-behaviour-review) after each behavioural comparison. Consider the next release baseline for the first curated collection. Routine runs stay local.

When scoping [halt decisions](../decision_roadmap.md#p4), revisit player-led Halt Cover. The [v1.26 settings audit](settings_1_26.md) found that the setting exists but normal maintenance skips player-led groups. Changing that would affect gameplay.

## Maintaining this directory

Only the designated coordinator edits this workpad. Replace the summary when the next decision changes. Link a short note for an unresolved comparison or a longer inventory that would be expensive to reconstruct. Keep settled work in the [project records](../AGENTS.md#where-information-belongs) and let Git preserve earlier versions. A successor should be able to start from this page and skip unrelated files.
