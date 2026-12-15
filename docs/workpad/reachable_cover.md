# Which part of reachable cover earns its cost?

[Coordinator desk](README.md) · 16 December 2026 · [Research report](../research/reachable_cover.md) · [Replay guide](../research/probes/reachable_cover/README.md)

**The study is complete. The v1.26 selector remains in use.** The historical [wall comparison](../research/cover_freeze.md#does-the-short-turn-still-work-on-the-new-layouts) lacked the scoring correction on its own. Removing credit for the blocked final metre changed many choices, often sending the actor farther away. It helped when a useful replacement was available.

## What changed the decision

- On the v1.26 course, sustained screening was 8/72 in the release, 5/72 with the correction alone, 50/72 with additional checked offers and 64/72 with both. The combined design added a median 53.3 ms per four fresh Altis choices. Set it aside.
- In a separate comparison, J tried three landing depths on the first eligible elongated object, conditionally repriced the original and checked clearance across the end once. It delivered 71/72 against its own release control of 13/72. The extra median was 2.5 ms per four Altis choices. The existing executor still checked the actual route. In favourable VR formations the executor declined a complete initial hop for 22 additional destinations. Soldiers still reached a hold in 13 of those cases.
- The 762 fresh Altis searches compared **J with K**, which used one full planner check. No added point won. Neither method found a useful difference there. This comparison cannot quantify the live effect against the release. An earlier, less selective version G promoted 41 actual additions on those streets, only one reaching a hold.
- On deliberately favourable freestanding walls, J cut exposure by 4.9 and 7.0 percentage points with and without the extra comparison. Mean progress in 60 s fell 4.09 and 3.73 m respectively. In the lighter series that meant 5.51 m down to 1.78 m. Of 27 actual J additions with a comparison, the release would have chosen Press in 15 and different cover in 12. Those alternative outcomes were never executed for that actor.

## Participating from cover

**Product goal.** While the fight remains relevant and orders allow it, maximise the time a soldier stays involved from shelter. A metre of displacement can separate a useful view from a blind position behind the same wall. A short peek can renew information while keeping most of the soldier protected. Judge the sequence of shelter, observation, action and return. A longer wait under pressure may be appropriate.

The [earlier hop comparisons](../checkpoint_roadmap_2026_12.md#L1404) motivated [stopping short of the exact destination](../../addons/main/lib/task.sqf#L1683). The live 100 m case was noisy. Use it to challenge a new measure. The [cover intents benchmark](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_intents.sqf#L253) totals protection and possible engagement separately. Those shares can come from entirely different moments. Its engagement test considers hypothetical postures. Check what the soldier actually did.

Compare the same encounter window across variants. Record time with actual protection and fresh personal observation together, actions taken from shelter, and the longest break in participation while contact remains relevant. Keep brief peeks and returns identifiable. Track what the soldier knew separately from observer evidence of the opponent moving, going quiet or leaving the fight. Losing sight behind the wall must not remove the blind interval from the comparison. Mark opportunities that ended and check how the soldier responds to the change.

**First comparison on `e98f9f6`.** Pick two protected points roughly a metre apart on one wall. At one the soldier can still see around the end. At the other the wall fills the view. Establish the difference with the soldier at rest, then separately approach each point through ordinary travel. Keep the same perceived contact, arrival direction and permitted posture. Repeat with a moved contact and an ended encounter. Include full exposure and an unobstructed return as controls. Check that the observer itself does not change the outcome.

| Where the useful opportunity disappears | How to tell | What to test if it matters |
| --- | --- | --- |
| Before the utility comparison | [Outdoor evaluation](../../addons/main/lib/cover.sqf#L719) keeps one point per object before the [engagement check](../../addons/main/lib/cover.sqf#L987). Record rejected points and compare from a fixed snapshot. The [shortlist study](../research/reachable_cover.md#what-the-shortlist-hides) used stationary Evade. It cannot settle Fight or Hold. | Try a second representative only where the rejected alternative delivers a real gain in paired executions. Keep the current shortlist as a cost control. |
| On the way there | Compare the chosen point with the actual stop, first protection anywhere, hold, timeout and movement after release. A metre of stopping error could erase the entire predicted gain. | Test a better landing proposal if the approach fails. Compare an earlier hold only if a soldier already protected en route is missing opportunities while travel owns them. |
| During the hold | A correct landing remains blind, or a departure regains contact at the cost of protection. Check personal updates, actual action and return, including after an interruption. | Compare the [existing initiative choices](../../addons/main/lib/initiative.sqf#L199) and in-place poses. If the soldier already responds and returns, leave the controller alone. |

The 4 Hz logs can narrow the cases. They cannot establish continuous personal observation, brief peeks or partial body protection. Use time-aligned samples of actual pose, body screening and personal updates alongside events. Retain unknowns. Also report intervals of appropriate waiting, response to changed orders and recovery after pressure eases. Do not collapse these into a single activity score.

### Could a small adjustment restore participation?

The existing [posture change](../../addons/main/lib/task.sqf#L350) works vertically. The [initiative search](../../addons/main/lib/cover.sqf#L1151) starts 1.5 m away, the [walk](../../addons/main/lib/task.sqf#L2421) stops within 0.8 m and [Direct Cover Hops](../../addons/main/lib/hop.sqf#L18) have a 1.5 m minimum. More importantly, [walking shifts](../../addons/main/lib/initiative.sqf#L97) are [deliberately excluded](../../tools/test_harness/bcombat_test.VR/tests/test_initiative.sqf#L94) during a cover hold or native ATTACK. Compare a free soldier, a real bCombat hold and a mission Stop. Preserve the respective owners and any fixed stance.

**Configuration evidence only.** HEMTT extraction and derapification of `config\sdr\config.bin` from the seeded `addons/anims_f.pbo` (config SHA-256 `0ab08c3770df227bcdf4485ca5b544bc14464d3bad9b27ddccd1f7f3516d970e`) shows `AdjustL` and `AdjustR` in both `RifleStandActions` and `RifleKneelActions`. The corresponding stationary states have distinct collision shapes, transitions in and out, and adjusted walking actions. The [player controls](https://community.bohemia.net/wiki/Arma_3%3A_Field_Manual_-_Infantry_Controls) distinguish lateral adjustment from leaning. [getLeaning](https://wiki.arma3.io/commands/getLeaning.html) alone cannot certify that an adjustment changed the AI's view.

**Unassigned feasibility check.** Start with the native action on an AI at rest, both sides, standing and kneeling, with a neutral control. Check the actual pose, eye displacement relative to the feet, drift, return and interruption by an order. If it works, test genuine personal observation at a marginal obstruction and at one too deep to see past. Keep observer truth separate. Compare a small animated step only if needed. Do not commit a gameplay feature on appearance alone. An in-place option belongs in the stance decision. A real step requires movement authority and cleanup. Neither warrants a parallel peek loop.

## What soldiers gained by slowing down

**Maintainer guidance.** Slower progress under fire can be a good outcome. Reaching protection warrants time away from the route. A soldier stuck in the open has gained nothing. Reaching shelter and then spending the rest of the encounter inactive can waste the initial gain. Judge taking shelter and staying there separately. A change from Press to cover is an opportunity to examine, with no presumption that Press was preferable.

Start with the existing A/J formation logs. The [observer](../research/probes/reachable_cover/street.sqf) sampled position, command, stance, movement ownership and screening at 4 Hz and recorded incoming cues and firing events. Compare exposed pauses, time to first protection anywhere, the length of screened pauses, subsequent activity and renewed movement toward the objective. Include continued pressure, what teammates did and the response to a lull or a changed order where observable. Separate complete episodes from those still open at 60 s.

Keep the comparisons at mission level and include all assigned actors. Inspect individual sequences to explain the differences. Firing can accompany a useful response or needless exposure. Silence can accompany a justified wait. The logs cannot establish every opportunity the soldier perceived. Where continued pressure and inactivity remain indistinguishable, test a controlled lull or redirect and watch how promptly the soldier responds.

## What could justify another experiment

Start measurement independently of [P3](../plans/contact_responses.md#first-experiment). Once [launch and return](cover_launch.md#the-next-detour) are settled, compare the current selector directly with J on natural routes with freestanding wall ends as well as continuous walls. Count first decisions per actor as well as repeated opportunities. Separate **better shelter for an existing detour** from **starting a new detour instead of pressing on**. If both occur often enough, a diagnostic arm allowing substitution only within existing cover choices could distinguish those effects. Keep one common utility comparison in production.

Measure exposure away from the nominated goal, useful activity, progress through the next turn, release, orders and close approaches between actors. The increase from 11 to 29 close pairs in 72 involved G. Live J did not measure this continuously. In the separate group panels, 28/81 timeouts were screened at the first following sample. Seven first reached screened proximity after release. See the [related handover evidence](engine_visibility.md#close-the-path-and-hop-investigations).

## Delivery

`codex/reachable_cover_research` at `9ad9bb8` merged in `b82a0f1`, preserving all eight fixture pins. The investigator reports 756 accepted missions and 9,750 checksummed files in the main checkout's ignored `tmp/reachable_cover_research/` on `dev.home.arpa`. Start with `INDEX.md`, `catalog.csv` and `results/`. The coordinator verified the research-only scope, unchanged gameplay and harness, links and offline reader tests. The raw archive remains on the study host.
