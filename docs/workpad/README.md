# On the coordinator's desk

**Handover · 15 December 2026** · [How to take over](../coordinator.md) · [Decision roadmap](../decision_roadmap.md)

**Gameplay baseline · v1.26, `9ad144b`.** The maintainer playtested and accepted the smoke, hop and perceived-evidence changes in that release. The [public guide](../../readme.md) and [coordinator workflow](../coordinator.md#who-integrates-into-master) have since been updated. Check the first-parent history of `master` and the refs below before resuming.

## The next decision

**Review two active assignments before playtest.** Keep `codex/cover_launch_integrity` at `23b407c` as the held comparison. Neither assignment has been accepted. See the [launch review questions](cover_launch.md#review-of-the-revision-in-progress).

- **[Movement authority](../research/movement_authority.md) merged in `925cdc9`.** Use the [pinned research checkout](../research/probes/movement_authority/README.md) for replay. A universal classifier for movement orders has counterexamples in both directions.
- **`codex/cover_launch_revision`** owns production changes and `docs/plans/cover_launch_integrity.md`. Check the later route, protection forgone and the next permitted reaction after a refusal. Review any cooldown change separately.
- **`codex/attack_launch_research`** owns the comparison of `9ad144b` and `23b407c` in `docs/research/attack_launch.md`. The original logs and fixtures survived transfer. Check recorded host overlap before drawing conclusions about scheduler timing.
- **Sequence.** Verify changed orders and uninterrupted movement before the [human checks](../research/probes/movement_authority/manual.md). Pin [P3](../decision_roadmap.md#p3) after resolving the launch branch. Further general research into order sources need not hold up the roadmap.

## Review and follow-up

**Unassigned · [Reachable cover comparison](reachable_cover.md).** The original wall trial left out the approach score change on its own. A separate quiet host could compare all four cases on v1.26 now. Keep the current host free for launch measurements. Use the result alongside the first P3 experiment to decide which change merits implementation.

**[Cover path handover reviewed](engine_visibility.md#integration-review).** Recommend preserving all six commits through `cb4c472` and applying the tested reader and chart correction separately, pending the maintainer's decision. Keep the attempt limit. Carry exposure over time and activity after arrival into the reachable-cover comparison. Revisit the value of shelter along the way with P4a.

The [benchmark archive workflow](../benchmarks/README.md) landed in `c8ecd25`. Use the [analyzer](../../tools/benchmark_analysis.md#standard-behaviour-review) after each behavioural comparison. Consider the next release baseline for the first curated collection. Routine runs stay local.

Before the next release, review the [player-led Halt Cover setting](settings_1_26.md). Normal maintenance skips player-led groups. Testing dispatch through maintenance and a real player order can proceed independently of [halt scoring](../decision_roadmap.md#p4). Keep the other AI-led maintenance actions out of player groups.

## Maintaining this directory

Only the designated coordinator edits this workpad. Replace the summary when the next decision changes. Link a short note for an unresolved comparison or a longer inventory that would be expensive to reconstruct. Keep settled work in the [project records](../AGENTS.md#where-information-belongs) and let Git preserve earlier versions. A successor should be able to start from this page and skip unrelated files.
