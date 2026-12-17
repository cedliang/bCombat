# On the coordinator's desk

**Handover · 17 December 2026** · [How to take over](../coordinator.md) · [Decision roadmap](../decision_roadmap.md)

**Release baseline · [v1.27.1](../../changelog.txt).** Use the annotated tag `v1.27.1` for new comparisons. The maintainer playtested CEH and the player-led Halt fix for v1.27, then requested the [80 m hotfix](../plans/cover_cohesion.md). The hotfix has automated coverage only. Keep `9ad144b` as the v1.26 reference for historical replays.

## Current checkpoint

**CEH is the released default, merged in `787a100`.** [Production code and checks](../plans/cover_launch_integrity.md#editable-routes-and-overlapping-cover-moves) at `912483d` build on `635c1f3` and retain the first-issue cooldown correction. Use editable group waypoints for squad movement. [The public guide](../../readme.md#for-mission-makers-and-server-admins) describes the same-point limitation, including new orders. No selector ships. [Recovery](cover_policy.md#revisiting-recovery) stays on its own pinned branch as a fallback for a demonstrated mission need.

**Next decision.** [Why do soldiers leave useful cover?](leaving_cover.md) The maintainer sees alternating departures as pressure shifts in larger fights. Use one owner for [a free halt](../decision_roadmap.md#p4a), [an existing hold](../decision_roadmap.md#p5a) and the value of continuing before release. Start with the [bounded v1.27.1 comparison](leaving_cover.md#proposed-next-check). No assignment is active.

**Formation latitude.** The shared limit for anchored holds rose from 25 m to 80 m in all squads. The maintainer accepts further freedom from native formation in waypoint-free AI-led groups where no order competes. Test that case against a routed patrol and a scripted move without a waypoint. The [46 immediate distance releases](leaving_cover.md#distance-at-the-start-of-a-detour) were observed in routed patrols. Keep those populations separate. Recount actual departures on the hotfix before tuning further.

**Branches.** The [inventory at `a255c9a`](prototypes.md#branch-disposition) found no outstanding integration. Keep the original research builds for replay. The local-only policy variants are also in the original evidence bundle.

**No change to YELLOW.** The maintainer is comfortable with the observed native ATTACK behaviour. Reopen for actual formation or mission failures. See [the control](cover_launch.md#native-attack-in-yellow).

## Completed research on master

- [Reactive cover policy](../research/cover_policy.md) landed in `28d3742` from `6496f12`. See the [joint review, evidence and kit](cover_policy.md#play-and-replay).
- [Cover return](../research/cover_return.md) landed in `254cfc2` from `071b799`. The [review](cover_launch.md#what-the-return-study-changes) explains why declining one detour can lose an order on the next.
- [Participation from cover](../research/cover_participation.md) landed in `aedd4fc` from `30a7379`. The [coordinator review](cover_participation.md) records the separate Gemini study, the timing recount and where to find both archives.
- [Competing contact opportunities](../research/contact_opportunities.md) landed in `3ba9cbc` from `061a3dd`. [The same-batch selector is closed](../plans/contact_responses.md#decision-and-scope). Use the [corrected replay](../research/probes/contact_opportunities/README.md) at `5b7f6db`. The original RPTs remain on the test host under `tmp/contact_opportunity_research/` according to the handoff. Local review checked the table totals, build and offline readers. No original logs were present here. Treat the ignored-contact counter as a diagnostic caveat if revisiting fire statistics.
- [Native ATTACK travel](../research/attack_launch.md) landed in `dcd64a2`. It compares v1.26 with the original candidate at `23b407c`. Keep the [validation exceptions](../research/attack_launch.md#validation) visible in the next verification. See [evidence and replay](cover_launch.md#uninterrupted-attack-travel).
- [Reachable cover](../research/reachable_cover.md) landed in `b82a0f1`. The [coordinator note](reachable_cover.md) records the study host and the maintainer's [participation criterion](reachable_cover.md#participating-from-cover).
- [Animation, formation and path studies](engine_visibility.md#integration-review) landed through `c436a2d`. Keep the original archives intact. [Movement authority](../research/movement_authority.md) has its own [pinned checkout](../research/probes/movement_authority/README.md).

## Review and follow-up

The [benchmark archive workflow](../benchmarks/README.md) landed in `c8ecd25`. Use the [analyzer](../../tools/benchmark_analysis.md#standard-behaviour-review) after each behavioural comparison. The [launch plan](../plans/cover_launch_integrity.md) links the curated comparisons. Routine runs stay local.

**[Halt Cover for Player Squads](../plans/player_squad_halt_cover.md) shipped in v1.27.** Merged as `aa39762` after playtesting. The setting stays off by default. The [settings audit](settings_1_26.md) applies to v1.26. Discard `bench_halt_cover` follow times from before `ae75b14`. Even the corrected measure only checks displacement. Watch for a physical rejoin when the leader walks away. The optional Eden scene and checks are in the main checkout under `tmp/bCombat-HaltCover-f17affb/`. That kit contains the pre-release build.

## Maintaining this directory

Only the designated coordinator edits this workpad. Replace the summary when the next decision changes. Link a short note for an unresolved comparison or a longer inventory that would be expensive to reconstruct. Keep settled work in the [project records](../AGENTS.md#where-information-belongs) and let Git preserve earlier versions. A successor should be able to start from this page and skip unrelated files.
