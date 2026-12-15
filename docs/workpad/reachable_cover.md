# Which part of reachable cover earns its cost?

[Coordinator desk](README.md) · 15 December 2026 · [Report at 9ad9bb8](https://github.com/cedliang/bCombat/blob/9ad9bb8ac57fa679bc640aba61865dab3688edfe/docs/research/reachable_cover.md) · [Replay guide](https://github.com/cedliang/bCombat/blob/9ad9bb8ac57fa679bc640aba61865dab3688edfe/docs/research/probes/reachable_cover/README.md)

**Close the research assignment. Keep the v1.26 selector.** The historical [wall comparison](../research/cover_freeze.md#does-the-short-turn-still-work-on-the-new-layouts) lacked the scoring correction on its own. Removing credit for the blocked final metre changed many choices, often sending the actor farther away. It helped when a useful replacement was available.

## What changed the decision

- On the v1.26 course, sustained screening was 8/72 in the release, 5/72 with the correction alone, 50/72 with additional checked offers and 64/72 with both. The combined design added a median 53.3 ms per four fresh Altis choices. Set it aside.
- In a separate comparison, J tried three landing depths on the first eligible elongated object, conditionally repriced the original and checked clearance across the end once. It delivered 71/72 against its own release control of 13/72. The extra median was 2.5 ms per four Altis choices. The existing executor still checked the actual route. In favourable VR formations the executor declined a complete initial hop for 22 additional destinations. Soldiers still reached a hold in 13 of those cases.
- The 762 fresh Altis searches compared **J with K**, which used one full planner check. No added point won. Neither method found a useful difference there. This comparison cannot quantify the live effect against the release. An earlier, less selective version G promoted 41 actual additions on those streets, only one reaching a hold.
- On deliberately favourable freestanding walls, J cut exposure by 4.9 and 7.0 percentage points with and without the extra comparison. Mean progress in 60 s fell 4.09 and 3.73 m respectively. In the lighter series that meant 5.51 m down to 1.78 m. Of 27 actual J additions with a comparison, the release would have chosen Press in 15 and different cover in 12. Those alternative outcomes were never executed for that actor.

## Participating from cover

**Product goal.** While the fight remains relevant and orders allow it, maximise the time a soldier stays involved from shelter. A metre of displacement can separate a useful view from a blind position behind the same wall. A short peek can renew information while keeping most of the soldier protected. Judge the sequence of shelter, observation, action and return. A longer wait under pressure may be appropriate.

The [earlier hop comparisons](../checkpoint_roadmap_2026_12.md#L1404) motivated [stopping short of the exact destination](../../addons/main/lib/task.sqf#L1666). The live 100 m case was noisy. Use it to challenge a new measure. The [cover intents benchmark](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_intents.sqf#L253) totals protection and possible engagement separately. Those shares can come from entirely different moments. Its engagement test considers hypothetical postures. Check what the soldier actually did.

Compare the same encounter window across variants. Record time with actual protection and fresh personal observation together, actions taken from shelter, and the longest break in participation while contact remains relevant. Keep brief peeks and returns identifiable. Track what the soldier knew separately from observer evidence of the opponent moving, going quiet or leaving the fight. Losing sight behind the wall must not remove the blind interval from the comparison. Mark opportunities that ended and check how the soldier responds to the change.

The 4 Hz study can narrow the cases. It cannot establish continuous personal observation, brief peeks or partial body protection. Compare two nearby stops at the same wall and a controlled change in the contact. Record actual landing, posture, fresh information and response. Inspect the [existing engagement evaluation](../../addons/main/lib/cover.sqf#L985) and [initiative choices](../../addons/main/lib/initiative.sqf#L199) before considering any controller changes.

### Could a small adjustment restore participation?

The existing [posture change](../../addons/main/lib/task.sqf#L341) works vertically. The [initiative search](../../addons/main/lib/cover.sqf#L1151) starts 1.5 m away, the [walk](../../addons/main/lib/task.sqf#L2292) stops within 0.8 m and [Direct Cover Hops](../../addons/main/lib/hop.sqf#L18) have a 1.5 m minimum. A soldier just short of a useful view may need much less movement.

**Configuration evidence only.** HEMTT extraction and derapification of `config\sdr\config.bin` from the seeded `addons/anims_f.pbo` (config SHA-256 `0ab08c3770df227bcdf4485ca5b544bc14464d3bad9b27ddccd1f7f3516d970e`) shows `AdjustL` and `AdjustR` in both `RifleStandActions` and `RifleKneelActions`. The corresponding stationary states have distinct collision shapes, transitions in and out, and adjusted walking actions. The [player controls](https://community.bohemia.net/wiki/Arma_3%3A_Field_Manual_-_Infantry_Controls) distinguish lateral adjustment from leaning. [getLeaning](https://wiki.arma3.io/commands/getLeaning.html) alone cannot certify that an adjustment changed the AI's view.

**Unassigned feasibility check.** Start with the native action on an AI at rest, both sides, standing and kneeling, with a neutral control. Check the actual pose, eye displacement relative to the feet, drift, return and interruption by an order. If it works, test genuine personal observation at a marginal obstruction and at one too deep to see past. Keep observer truth separate. Compare a small animated step only if needed. Do not commit a gameplay feature on appearance alone. An in-place option belongs in the stance decision. A real step requires movement authority and cleanup. Neither warrants a parallel peek loop.

## What soldiers gained by slowing down

**Maintainer guidance.** Slower progress under fire can be a good outcome. Reaching protection warrants time away from the route. A soldier stuck in the open has gained nothing. Reaching shelter and then spending the rest of the encounter inactive can waste the initial gain. Judge taking shelter and staying there separately. A change from Press to cover is an opportunity to examine, with no presumption that Press was preferable.

Start with the existing A/J formation logs. The [observer](https://github.com/cedliang/bCombat/blob/9ad9bb8ac57fa679bc640aba61865dab3688edfe/docs/research/probes/reachable_cover/street.sqf) sampled position, command, stance, movement ownership and screening at 4 Hz and recorded incoming cues and firing events. Compare exposed pauses, time to first protection anywhere, the length of screened pauses, subsequent activity and renewed movement toward the objective. Include continued pressure, what teammates did and the response to a lull or a changed order where observable. Separate complete episodes from those still open at 60 s.

Keep the comparisons at mission level and include all assigned actors. Inspect individual sequences to explain the differences. Firing can accompany a useful response or needless exposure. Silence can accompany a justified wait. The logs cannot establish every opportunity the soldier perceived. Where continued pressure and inactivity remain indistinguishable, test a controlled lull or redirect and watch how promptly the soldier responds.

## What could justify another experiment

Keep the [launch decision](cover_launch.md) and [first P3 comparison](../plans/contact_responses.md#first-experiment) ahead of implementation. On the resulting baseline compare release selection directly with J on natural routes with freestanding wall ends as well as continuous walls. Count first decisions per actor as well as repeated opportunities. Separate **better shelter for an existing detour** from **starting a new detour instead of pressing on**. If both occur often enough, a diagnostic arm allowing substitution only within existing cover choices could distinguish those effects. Keep one common utility comparison in production.

Measure exposure away from the nominated goal, useful activity, progress through the next turn, release, orders and close approaches between actors. The increase from 11 to 29 close pairs in 72 involved G. Live J did not measure this continuously. In the separate group panels, 28/81 timeouts were screened at the first following sample. Seven first reached screened proximity after release. See the [related handover evidence](engine_visibility.md#close-the-path-and-hop-investigations).

## Delivery

`origin/codex/reachable_cover_research` at `9ad9bb8` descends from `8098148`. Verified the research-only scope, unchanged gameplay and harness, 90 local links, 11 offline reader tests and a clean trial merge with `2c6a12f`. Preserve the eight fixture revisions. The investigator reports 756 accepted missions and 9,750 checksummed files in the primary checkout's ignored `tmp/reachable_cover_research/` on `dev.home.arpa`. Start with `INDEX.md`, `catalog.csv` and `results/`. The coordinator has not replayed the raw archive or approved integration.
