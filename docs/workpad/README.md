# On the coordinator's desk

**Updated 22 December 2026 by the coordinator who took over that day** · [How to take over](../coordinator.md) · [Decision roadmap](../decision_roadmap.md)

**Read first** · [What we are trying to make the soldier do](coordinator_handoff.md) explains the decisions and product direction. [Voluntary positioning and the next advance](positioning_playtest.md) has the branch map, field evidence, the recount and the next experiment. [Long strides](long_strides.md) has the review and what is still owed. The [roadmap's next steps](../decision_roadmap.md#what-to-do-next) are current.

**Standing instruction from the maintainer, 22 December 2026.** When a turn's work includes commits, push them to their corresponding remote branch once, before handing back, unless told otherwise. Intermediate commits need no push of their own. This covers publishing only. What may be merged into `master` is still decided as the [coordinator guide](../coordinator.md#who-integrates-into-master) describes.

**Release baseline · [v1.28](../../changelog.txt).** Use the annotated tag `v1.28` for comparisons. Base new work on current master. The maintainer is not ready to release. [Integration, signed package and verification](../plans/fighting_from_cover.md#release-and-integration) · [Evidence and next decisions](after_1_28.md). Keep `9ad144b` for v1.26 replays and `3eaebab` for the v1.27.1 departures.

## Current checkpoint

**Master · unreleased.** Merge `8b239cc` on 22 December brought in [voluntary positioning](../plans/voluntary_positioning_synthesis.md#integration-on-master) and [long strides](../plans/long_strides.md#integration-on-master). The maintainer asked for both in one build, played `claude/positioning_strides_playtest` at `0f287bd`, found that it plays well and accepted both. `addons/` and `tools/` on master match that revision. Full HC suite 89 of 89, no script errors, locality passing. PBO SHA-256 `86d4d99bed716a895b114b40c67c1c7680818d4aa295fb7dc7769cc352327429`. The earlier gameplay merge is `3092c49`, the [combined ATTACK build](../plans/attack_tactical_authority_synthesis.md#integration-on-master). Use `5f6d839` as the control without either new change.

**CEH is the released default, merged in `787a100`.** [Production code and checks](../plans/cover_launch_integrity.md#editable-routes-and-overlapping-cover-moves) at `912483d` build on `635c1f3` and retain the first-issue cooldown correction. Use editable group waypoints for squad movement. [The public guide](../../readme.md#for-mission-makers-and-server-admins) describes the same-point limitation, including new orders. No selector ships. [Recovery](cover_policy.md#revisiting-recovery) stays on its own pinned branch as a fallback for a demonstrated mission need.

**Next decision.** Can a soldier resume useful movement under a live route during contact, including via a protected next position? In ten 24v24 assault pairs the positioning build spent more time in prolonged stops than v1.25 in every pair. Most of it was soldiers standing on a live route with no task, leaders above all. Read the [episode evidence and recount](positioning_playtest.md#the-next-concrete-experiment) before changing expiry, targeting or movement commands. Long strides cannot act while Arma's alarm is up, so they leave this as it was. Preserve protected participation and turns after waypoint edits.

**Raised by the coordinator, not yet discussed.** Whether bCombat should [give its COMBAT order back](long_strides.md#decisions-waiting) once the alarm has lapsed, and how long the alarm lasts while a living enemy stays hidden.

**Owed after the merge.** The leader pause stays at 20 s, adjustable from 10 to 30 s. The formation refresh, part of v1.28, now runs only with long strides off. The maintainer keeps it to try during contact. No automated scene covers a release from a hold followed by a stride. The maintainer wants the teamfight harness at `bcfa7f0` reviewed for merge. It is local on dev2 and has no origin head.

**Other work.** One independent session is studying soldiers who freeze on the way to cover under fire. It works on `claude/movement_execution`, based on `9c64f6f`, on a third machine, and has published nothing. The maintainer asked to let it deliver. It will need rebasing onto master. Review points when it does: `MOVE` and `PATH` off during a trip and a restore that could lift a mission lock, orders and waypoint edits under the final version, and its changes to `tools/run_tests.py` and a new default-on setting. The claude.ai project that ran the town movement thread is being retired. Its threads integrate nothing. The coordinator decides what their branches are worth.

**Maintainer feedback.** Keep the welcome restraint in YELLOW, reasonable aggression in RED and squad waypoint obedience. Both colours use the same tactical valuation when permissions and circumstances agree. After taking cover, soldiers can be too static even without incoming fire. Restore purposeful simultaneous movement and participation. Use the [earlier integration notes](after_1_28.md) for provenance.

**Earlier ATTACK branches.** `24f5542` includes the Codex delivery with selective Gemini changes. Do not merge the component branches or Gemini wholesale. [Preserved artifacts and controls](fluidity_and_cover.md#integration-and-evidence) include the local Gemini bundle. [Older prototypes](prototypes.md#branch-disposition) remain useful for replay.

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
