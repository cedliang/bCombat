# On the coordinator's desk

**Handover · 18 December 2026** · [How to take over](../coordinator.md) · [Decision roadmap](../decision_roadmap.md)

**Release baseline · [v1.27.1](../../changelog.txt).** Use the annotated tag `v1.27.1` for release comparisons. Base new work on current master. The accepted gameplay baseline is `aa68412`. The maintainer playtested CEH and the player-led Halt fix for v1.27, then requested the [80 m hotfix](../plans/cover_cohesion.md). The original hotfix had automated coverage only. The later combined playtest retained 80 m. Keep `9ad144b` as the v1.26 reference for historical replays.

## Current checkpoint

**Playtest accepted and merged, no release.** On 18 December the maintainer approved `codex/halt_movement_evaluation` at `3569325`. The tree at merge `aa68412` matches `3569325`. Its PBO matches the playtested gameplay at `f913181`. [Integration record](../plans/using_cover.md#combined-playtest-and-integration) · [Evidence and open risks](leaving_cover.md#accepted-combined-build). No outstanding gameplay assignment. Keep the version, tags and release decision separate.

**CEH is the released default, merged in `787a100`.** [Production code and checks](../plans/cover_launch_integrity.md#editable-routes-and-overlapping-cover-moves) at `912483d` build on `635c1f3` and retain the first-issue cooldown correction. Use editable group waypoints for squad movement. [The public guide](../../readme.md#for-mission-makers-and-server-admins) describes the same-point limitation, including new orders. No selector ships. [Recovery](cover_policy.md#revisiting-recovery) stays on its own pinned branch as a fallback for a demonstrated mission need.

**Next decision.** [P5a](../decision_roadmap.md#p5a) asks whether a soldier already holding cover can regain useful contact in time. Observe the actual landing and the first eligible opportunity during the hold. Compare staying low with the ordinary rise, including under native ATTACK. Keep one owner across posture, response and departure. Test finer adjustment where the ordinary options fail. Longer STOPs and direct trips between holds remain separate decisions.

**ATTACK is a continuing objective.** The maintainer wants individual tactics to serve the attack, including participating from shelter. [Trace the body as well as the order](leaving_cover.md#the-decision-after-v1271). The 80 m threshold stays. More freedom from formation is acceptable in AI-led groups where no duty competes. Even a group without a waypoint may have a scripted move.

**Branches.** The evaluation includes the Halt, voluntary movement and peek candidates, including the short arrival correction. The latter two were applied as deltas. Do not merge their component branches again. The [older prototype inventory](prototypes.md#branch-disposition) remains useful for replay.

**No change to YELLOW.** The maintainer is comfortable with the observed native ATTACK behaviour. Reopen for actual formation or mission failures. See [the control](cover_launch.md#native-attack-in-yellow).

## Completed research on master

- [Cover departures](../research/cover_departures.md) from `d83acd9` and [position value](../research/position_value.md) from `1b7add4` landed in `cf35094` and `89c7fa1` respectively. [Coordinator checks, trace selections and archive locations](leaving_cover.md#the-decision-after-v1271) include the original counterexamples, isolated native turns and the release-time posture check.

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
