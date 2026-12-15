# On the coordinator's desk

**Handover · 16 December 2026** · [How to take over](../coordinator.md) · [Decision roadmap](../decision_roadmap.md)

**Gameplay baseline · v1.26, `9ad144b`.** The maintainer playtested and accepted the smoke, hop and perceived-evidence changes in that release. The [public guide](../../readme.md) and [coordinator workflow](../coordinator.md#who-integrates-into-master) have since been updated. Check the first-parent history of `master` and the refs below before resuming.

## Current checkpoint

**No active assignments.** Master includes the [waypoint revision and cooldown correction](cover_launch.md#waypoint-revision-handoff) in `b9decc8`. The maintainer approved integration. Human acceptance and release remain open. Keep `23b407c` as the original comparison for replay.

**Coordinator recommendation.** Use `e98f9f6` for diagnostic play and [test the next detour](cover_launch.md#the-next-detour) before recommending acceptance. The addon and harness match `91575ab`. Keep one owner for permission through return. The [prototype review](prototypes.md) covers all six branch tips outside master and the experiments worth reusing. No branch needs merging.

The [same-wall comparison](reachable_cover.md#participating-from-cover) and [P3 batch observation](../plans/contact_responses.md#first-experiment) can proceed independently on that pin. Keep the [roadmap](../decision_roadmap.md) as the priority list. No playtest result or approval to change gameplay is implied.

## Completed research on master

- [Native ATTACK travel](../research/attack_launch.md) landed in `dcd64a2`. It compares v1.26 with the original candidate at `23b407c`. Keep the [validation exceptions](../research/attack_launch.md#validation) visible in the next verification. See [evidence and replay](cover_launch.md#uninterrupted-attack-travel).
- [Reachable cover](../research/reachable_cover.md) landed in `b82a0f1`. The [coordinator note](reachable_cover.md) records the study host, the maintainer's [participation criterion](reachable_cover.md#participating-from-cover) and an unassigned stance feasibility idea.
- [Animation, formation and path studies](engine_visibility.md#integration-review) landed through `c436a2d`. Keep the original archives intact. [Movement authority](../research/movement_authority.md) has its own [pinned checkout](../research/probes/movement_authority/README.md).

## Review and follow-up

The [benchmark archive workflow](../benchmarks/README.md) landed in `c8ecd25`. Use the [analyzer](../../tools/benchmark_analysis.md#standard-behaviour-review) after each behavioural comparison. The [launch plan](../plans/cover_launch_integrity.md) links the curated comparisons. Routine runs stay local.

Before the next release, review the [player-led Halt Cover setting](settings_1_26.md). Normal maintenance skips player-led groups. Testing dispatch through maintenance and a real player order can proceed independently of [halt scoring](../decision_roadmap.md#p4). Keep the other AI-led maintenance actions out of player groups.

## Maintaining this directory

Only the designated coordinator edits this workpad. Replace the summary when the next decision changes. Link a short note for an unresolved comparison or a longer inventory that would be expensive to reconstruct. Keep settled work in the [project records](../AGENTS.md#where-information-belongs) and let Git preserve earlier versions. A successor should be able to start from this page and skip unrelated files.
