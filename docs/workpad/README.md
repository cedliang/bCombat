# On the coordinator's desk

**Updated 22 December 2026 by the coordinator who took over that day** · [How to take over](../coordinator.md) · [Decision roadmap](../decision_roadmap.md)

**Read first** · [What we are trying to make the soldier do](coordinator_handoff.md) explains the decisions and product direction. [Voluntary positioning and the next advance](positioning_playtest.md) has the current playtest, branch dispositions, field evidence and next experiment. [Long strides](long_strides.md) has the second build awaiting play, its review and how the two fit. Where the roadmap's work programme still describes the earlier separate playtests, these notes are newer. Keep its [decision model](../decision_roadmap.md#1-decision-model).

**Release baseline · [v1.28](../../changelog.txt).** Use the annotated tag `v1.28` for comparisons. Base new work on current master. [Integration, signed package and verification](../plans/fighting_from_cover.md#release-and-integration) · [Evidence and next decisions](after_1_28.md). Keep `9ad144b` for v1.26 replays and `3eaebab` for the v1.27.1 departures.

## Current checkpoint

**Master · unreleased.** Gameplay merged in `3092c49`. The common prototype and benchmark base is `0aa4540`. The maintainer approved [the combined ATTACK build](../plans/attack_tactical_authority_synthesis.md#integration-on-master) for integration. It includes [fire pause ownership](../plans/fire_pause_ownership.md), [opening fixtures](../plans/cover_test_reliability.md), [expiry review](../plans/cover_reassessment.md) and selective tactical control. Keep v1.28 as the last release.

**CEH is the released default, merged in `787a100`.** [Production code and checks](../plans/cover_launch_integrity.md#editable-routes-and-overlapping-cover-moves) at `912483d` build on `635c1f3` and retain the first-issue cooldown correction. Use editable group waypoints for squad movement. [The public guide](../../readme.md#for-mission-makers-and-server-admins) describes the same-point limitation, including new orders. No selector ships. [Recovery](cover_policy.md#revisiting-recovery) stays on its own pinned branch as a fallback for a demonstrated mission need.

**Awaiting human feedback.** The maintainer asked for one playtest build with both changes: `origin/claude/positioning_strides_playtest` at `0f287bd`, PBO SHA-256 `86d4d99bed716a895b114b40c67c1c7680818d4aa295fb7dc7769cc352327429`. It merges long strides into the positioning candidate. Full HC suite 89 of 89, no script errors, locality passing. Nothing may reach master before the maintainer has played and decided. The two parts stay fixed on their own branches as controls:

- **Voluntary positioning** is `origin/codex/voluntary_positioning_synthesis` at `9c64f6f`, gameplay `a08a80d`. It includes [both earlier experiments](prototype_review.md) through `3266f6e`. The maintainer played it in Zeus and has given no verdict yet. Squads under a Zeus Move waypoint [could not take its free trips](positioning_playtest.md#what-the-zeus-session-could-show).
- **[Long strides](long_strides.md)** is `origin/claude/combat_strides` at `dab6cb5`, gameplay `e687c6a`, on the earlier combined build `f65a95a`. Reviewed on 22 December. The maintainer likes the results and decides the default leader pause after playing.

No authorisation to merge gameplay, publish the benchmark or release. The maintainer wants the teamfight harness at `bcfa7f0` reviewed for merge after the points above are settled. It is local on dev2 and has no origin head.

**Other work.** One independent session is studying soldiers who freeze on the way to cover under fire. It works on `claude/movement_execution`, based on `9c64f6f`, on a third machine, and has published nothing. The maintainer asked to let it deliver. Review points when it does: `MOVE` and `PATH` off during a trip and a restore that could lift a mission lock, orders and waypoint edits under the final version, and its changes to `tools/run_tests.py` and a new default-on setting. The claude.ai project that ran the town movement thread is being retired. Its threads integrate nothing. The coordinator decides what their branches are worth.

**Next decision.** Can a soldier resume useful movement under a live route, including via a protected next position? In ten 24v24 assault pairs the playtest spent more time in prolonged stops than v1.25 in every pair. Much of the extra blind stationary time was outside a bCombat hold. Read the [episode evidence and recount](positioning_playtest.md#the-next-concrete-experiment) before changing expiry, targeting or movement commands. Preserve increased protected participation and better turns after waypoint edits.

Long strides answers this for travel once contact has lapsed. It cannot act while Arma's alarm is up, so the assault itself is still open. Two questions follow from the town study and are not yet discussed with the maintainer: whether bCombat should [give its COMBAT order back](long_strides.md#decisions-waiting), and how long the alarm lasts while a living enemy stays hidden.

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
