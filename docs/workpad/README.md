# On the coordinator's desk

**Handover · 15 December 2026** · [How to take over](../coordinator.md) · [Decision roadmap](../decision_roadmap.md)

**Gameplay baseline · v1.26, `9ad144b`.** The maintainer playtested and accepted the smoke, hop and perceived-evidence changes in that release. The [public guide](../../readme.md) and [coordinator workflow](../coordinator.md#who-integrates-into-master) have since been updated. Check the first-parent history of `master` and the refs below before resuming.

## Current checkpoint

**One active assignment.** The cover launch worker is testing the cooldown correction on `codex/cover_launch_cooldown`, based on `codex/cover_launch_revision` at `7bde7bf` (tested code `3ffd508`). Both remain outside master. Retain `codex/cover_launch_integrity` at `23b407c` for historical replay. No gameplay change has been accepted since v1.26.

**When the worker finishes**, review the full branch and the incremental change against its parent. Then bring the findings together with the maintainer before choosing a playtest build. Start with the [launch assessment](cover_launch.md#waypoint-revision-handoff) and [human checks](../research/probes/movement_authority/manual.md). The roadmap sequence remains provisional.

## Completed research on master

- [Native ATTACK travel](../research/attack_launch.md) landed in `dcd64a2`. It compares v1.26 with the held candidate. Keep the [validation exceptions](../research/attack_launch.md#validation) visible in the next verification. See [evidence and replay](cover_launch.md#uninterrupted-attack-travel).
- [Reachable cover](../research/reachable_cover.md) landed in `b82a0f1`. The [coordinator note](reachable_cover.md) records the study host, the maintainer's [participation criterion](reachable_cover.md#participating-from-cover) and an unassigned stance feasibility idea.
- [Animation, formation and path studies](engine_visibility.md#integration-review) landed through `c436a2d`. Keep the original archives intact. [Movement authority](../research/movement_authority.md) has its own [pinned checkout](../research/probes/movement_authority/README.md).

## Review and follow-up

The [benchmark archive workflow](../benchmarks/README.md) landed in `c8ecd25`. Use the [analyzer](../../tools/benchmark_analysis.md#standard-behaviour-review) after each behavioural comparison. Consider the next release baseline for the first curated collection. Routine runs stay local.

Before the next release, review the [player-led Halt Cover setting](settings_1_26.md). Normal maintenance skips player-led groups. Testing dispatch through maintenance and a real player order can proceed independently of [halt scoring](../decision_roadmap.md#p4). Keep the other AI-led maintenance actions out of player groups.

## Maintaining this directory

Only the designated coordinator edits this workpad. Replace the summary when the next decision changes. Link a short note for an unresolved comparison or a longer inventory that would be expensive to reconstruct. Keep settled work in the [project records](../AGENTS.md#where-information-belongs) and let Git preserve earlier versions. A successor should be able to start from this page and skip unrelated files.
