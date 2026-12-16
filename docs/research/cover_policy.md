# Cover policy during an editable MOVE

[Plan and chronology](../plans/cover_policy.md) · [Read and replay](probes/cover_policy/README.md) · [Research queue](README.md) · 16 December 2026

**Interim evidence.** A different return convention and a better start for an independently reacting partner can recover much of the lost paired protection. Both still have a material compatibility cost for matching team orders. Acceptance is open. No human playtest in this investigation yet.

- In the original launch comparison, v1.26 and the merged build both chose and admitted all 17. The change from 16 screens to five went with 11 to 17 successful later orders. In the historical overlap data, both soldiers screened and the group through the later turn fell from 31 to 22 of 54. The missed opportunities are concentrated between choosing cover and reaching it.
- A 0.25-second wait alone moved failures from the partner to the leader. With normal hops, partner protection rose from 13 to 19 of 24 but leader protection fell from 18 to 12. Only six pairs on either build also had two recorded arrivals and successful orders.
- Counting an active anchored follower, allowing the wait and using a native first leg if the leader is also leaving raised both screened with the group through the turn from 18 to 35 of 36 in the historical overlap fixture. In the first-opportunity exercise during separation the same change took 24 of 24 editable turns against two, but **lost all 12 matching team points** against none. These are opposed mission histories in constructed tests. They say nothing about their relative frequency.
- Giving all coincident self-led AI moves editable precedence also loses equal points on solos, mission changes in membership and promoted followers. The narrow policy tests a named direct peer on a live movement. Subsequent detours can still replay a point when the first claim has ended. The later-opportunity tests address this separately.
- For a genuine objective edit, a second utility comparison appears feasible only with evidence that the original order survived the veto and the engine actually replanned to the new destination. Earlier, more permissive versions lost genuine replacement orders. Retain those cases and their controls.

## A failed reciprocal experiment

**Do not adopt Link or Linked.** The partner could carry the relationship during a second detour. Of 27 matched uninterrupted opportunities, it kept 27 vs zero turns on Pair, with all three new screens in 22 vs zero. But the partner could temporarily leave the group while the original leader received a matching private order. On a new opportunity at the moment of rejoining, the earlier relationship overrode that order. Link kept one of eight vs seven on Pair. [The records](../plans/cover_policy.md#a-real-order-bypasses-the-reciprocal-record) include the failed assignments and the engine probe.

## Two playtest branches and the coordinate alternative

CEH (`209dfd3`) follows the edited route for a self-led AI MOVE aligned with the active waypoint, even for a solo. Guarded (`ad45c2f`) counts only a current named peer in addition to ordinary attachment. It also watches for an intervening MOVE before launch and while a partner is away. Combined (`b7abe7b`) adds the possibility of one fresh comparison after an objective edit. All three keep the brief wait and the conditional native first leg. The coordinator has independent [patches and playable builds](probes/cover_policy/README.md#offline-first) on the original host.

On the repeated, overlapping cues, both soldiers had to approach a real chosen destination, stay behind both protection lines for a second, then each gain over 10 m on the new route with the right formation. Each row below uses four independent worker pairs with nine lanes apiece. Use the two directions of the `closeup_` commands. These are concentrated conflicts.

| Direct comparison | Leaders protected | Partners protected | Both protected and group turned | Same, requiring three seconds |
| --- | --- | --- | --- | --- |
| B to Guarded | 36 → 36 | 24 → 34 | 18 → 34 | 12 → 32 |
| B to Combined | 35 → 35 | 15 → 36 | 13 → 35 | 12 → 33 |
| v1.26 to Guarded | 36 → 34 | 23 → 36 | 17 → 34 | 11 → 28 |
| v1.26 to Combined | 36 → 36 | 20 → 36 | 18 → 36 | 13 → 35 |
| CEH to Guarded | 36 → 36 | 36 → 34 | 36 → 34 | 35 → 32 |
| CEH to Combined | 36 → 35 | 36 → 35 | 36 → 34 | 34 → 32 |

Earlier protection, both-way gains and the original observer support the practical recovery. The mission cost is substantial. With a partner already away on cover, B to Guarded improved editable turns from 0 to 24 of 24 and dropped matching **pre-existing team points** from 12 to zero of 12. B to Combined gave 1 to 23 of 24 and 12 to zero respectively. CEH also loses these points. A new Move observed in the launch gap is a separate obligation. Judge that one independently.

No reconsideration ran in these overlaps. In unprompted pairs, later claims of the same XY still change the interpretation of a return on Guarded. [The next trial](../plans/cover_policy.md#a-remaining-loss-in-ordinary-play) tests whether a successful return to the group carries useful evidence into one more decision.

## Resume

The archive is `/home/ced/Projects/bCombat/tmp/cover_policy_research`. Use [the launch commands](probes/cover_policy/README.md#new-measurements) and receipts in `commands/`. On 16 December at 04:57 UTC, a replay snapshot of 284 accepted new comparisons and the earlier references yielded 50,462 actor histories. Guarded passed 74/74 and ten focused repetitions on two shards and one shard. Two automatic repetitions missed a required hop. Combined's first suite failed 3/75, including an endpoint protection-ray failure. The [original failures](../plans/cover_policy.md#three-failures-in-the-first-combined-suite) remain open pending controls. Complete the live confirmations, matrix, mission-clock probe, performance and build comparisons. No human gameplay evaluation or release decision.
