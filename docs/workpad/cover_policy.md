# Reactive cover after the field comparison

[Coordinator desk](README.md) · 17 December 2026 · [Return failures](../research/cover_return.md) · [Policy comparison](../research/cover_policy.md) · [Participation](cover_participation.md)

**Play Recovery and CEH. Qualify Recovery first.** The maintainer authorised the research merges only. Keep v1.26 (`9ad144b`, A) as the accepted feel reference and `cfe2799` (B) as the merged gameplay control. Both have missed edited routes. The four candidates remain separate. No human assessment or gameplay decision yet.

## What each policy buys

The original 17 launch challenges had 17 choices and admissions on both A and B. Twelve B starts then failed permission. Raising the value of cover would leave the cause intact. Keep the common decision, corrected cooldown and final checks. The useful changes are in how to start two independent detours and how to return movement.

- **CEH `209dfd3`** gives an aligned editable MOVE precedence even for a self-led AI moving alone. It briefly yields to direct followers with accepted tasks and can use a native first leg when a follower's leader is also diverting. It is the measured ordinary reference. In the [original tests](../plans/cover_policy.md#break-the-old-promise-in-a-visible-test) all eight new matching personal orders during admission were lost while all eight untouched controls obeyed. Between trips, the same command survived 18/18 times without the second opportunity and 0/18 with it.
- **Guarded `ad45c2f`** uses evidence of a direct departure in place of the broad route convention. It recovered most overlap gains. It still lost all 12 settled matching team duties in the separation comparison and missed replacements during first-hop playback. Use it to isolate the cost of Recovery's extra checks.
- **Recovery `8776677`** extends that evidence through departure, playback and return. It remembers an actual two-person return briefly, can restore a follower to its own route and tries to distinguish the group's own movement callbacks from new orders. The event omits the recipient. In the Through experiment all 16 partner-only commands also interrupted the leader. The Rally intervention recovered split obligations but lost ordinary town turns in one comparison. Neither result measures the final assembly.
- **Combined `b7abe7b`** adds one fresh comparison to Guarded after a confirmed edit. It produced 76 screens with arrival and a full protected second during the trip in 360 forced challenges. There were no reconsiderations in the balanced block or across 1,620 unprompted waypoint writes. Reopen if actual missions frequently hit that window. Keep it out of Recovery for now.

I would allow a narrowly documented concession for a pre-existing AI point indistinguishable from the route **only if** it buys a material ordinary benefit over the better guarded alternative. The maintainer decides. New command evidence, different destinations, player orders, locks, group and locality changes remain constraints. A group MOVE can invalidate the old evidence without telling us which soldier received the order. Squad membership alone cannot answer that question.

## Separating shelter from the later turn

My recount uses the 16 non-control missions per build per scene. Each pair row counts 144 assigned pairs. Both must meet the approached one-second screen criterion, possibly at different times. The last column also requires arrival or hold and the complete protected second within the respective trips.

| Scene | Build | Both screened | Both screened and group obeyed | Stricter joint result |
| --- | --- | ---: | ---: | ---: |
| Supplied overlapping reactions | A | 93 | 72 | 46 |
| | B | 87 | 68 | 46 |
| | CEH | 143 | 143 | 137 |
| | Guarded | 138 | 138 | 126 |
| Live pair | A | 30 | 6 | 6 |
| | B | 31 | 3 | 2 |
| | CEH | 36 | 30 | 30 |
| | Guarded | 42 | 25 | 25 |

The overlap gain includes substantially more shelter. In the live pair, Guarded screened more pairs than CEH and brought fewer through the turn. Small live contrasts vary with the draw. The lanes share a worker. Keep the independent missions, reversed orders and same-build controls visible.

**Town B tells a similar story.** Of 384 original soldiers per build, 171 on B and 174 on CEH gained the screen. Adding correct subsequent travel gives 115 and 141. Requiring the same soldier also to fire again before withdrawal gives **23 on each**. Of those 23, twelve on B and eight on CEH fired at least once with the chest line blocked. That ray can hit another soldier. A shot can miss and a quiet observer can be useful. These are prompts to examine the hold, with no established participation advantage either way.

To reproduce, use [the five-build archive](../research/probes/cover_policy/README.md#offline-first). Filter `contact_missions.csv` to `control=0` and join by run, side, worker and scenario, retaining rep, trial and member within the assignment. For `overlap` and `encounter` in `groups.csv` count both `strict` and `pStrict`, then compare `bothOK` and `ownedBothOK`. For `streetsB` in `members.csv` filter `strict=1`, then `traveled=1`, then `laterContactShots>0`. In the corresponding worker log count original actors once with a `[POLICY]` shot whose first data flag is true from `tStrict + 1` up to but excluding that actor's lull. Use the full log for shots. Do not require the second flag, which denotes an owned stop.

## Questions that can change the decision

1. **Does the assembled candidate keep the gains?** Compare Recovery directly with CEH and B in both orders with same-build controls. Use overlap, live pairs, three reacting members and both town layouts. Keep A for calibration. Split actual starts, shelter, task displacement, delayed members on the right plan, obsolete plans and recovery after the turn. Follow uncued members past twenty seconds. Measure callback bursts with larger groups, admission delay and real transfers against untreated twins. Preserve the [original block](../plans/cover_policy.md#close-of-measurement) separately.
2. **Can another trip erase an observed order?** Test a new team Move between trips with reattachment before the next choice. The [Resume component](../plans/cover_policy.md#the-one-use-return-in-contact) kept 18/18 matching personal points but only 1/6 new team assignments. Recovery clears recent evidence on MOVE and still accepts a live formation at matching coordinates. Its [return test](https://github.com/cedliang/bCombat/blob/8776677880c47627d0381a84decc698d3257a0f8/tools/test_harness/bcombat_test.VR/tests/test_cover_recent_route.sqf#L63-L96) holds the partner stopped. Include an aborted first trip and an offset private point.
3. **Can the follower still leave the leader's private route?** Give the leader a private order while the follower holds cover. Move the follower directly into a second detour before release. [The claim](https://github.com/cedliang/bCombat/blob/8776677880c47627d0381a84decc698d3257a0f8/addons/main/lib/owner.sqf#L800-L826) clears `anchorMove` while [the task](https://github.com/cedliang/bCombat/blob/8776677880c47627d0381a84decc698d3257a0f8/addons/main/lib/task.sqf#L1634-L1666) can inherit the anchor. [Return](https://github.com/cedliang/bCombat/blob/8776677880c47627d0381a84decc698d3257a0f8/addons/main/lib/task.sqf#L1145-L1162) uses that deleted observation. Test matching and distinct points, both original duties and controls without the second trip. Both repeat-trip risks are hypotheses on Recovery.
4. **Why did three opening hops fail?** The full Recovery run passed 80/80. Across thirty focused repetitions two unchanged leaders walked and one edited leader declined at the walk check. All 2,160 subsequent waypoint duties and controls passed. These leaders had no simultaneous follower request. Keep the assertions, compare [B and Recovery under matched scheduling](../plans/cover_policy.md#separate-a-missed-opening-hop-from-a-lost-order) and log plan age, displacement and fallback reason. Run the full stock comparison and analyzer on the candidate proposed for integration.
5. **What did time in shelter buy?** Add [participation observations](../research/cover_participation.md#decision-for-the-coordinator) on a small live subset. Measure from admission, including the upright request before the follower wait, actual exposure, fresh personal sight, protected responses, interruption and return. Keep observer truth out of decisions. Once movement is settled, compare ordinary Halt with staying productive. Test high kneel and its exit separately on an existing hold. Leave J and timed stepping out of this comparison.

If Recovery preserves useful detours and handles new orders, prefer it even with more code. If it materially loses ordinary play, isolate which check causes the loss. A narrower alternative worth testing then is editable precedence only in the remaining ambiguous cases, retaining the checks for new orders across trips. Simply grafting the admission check onto CEH would leave the later loss open.

## Play and replay

Use `tmp/bCombat-cover-playtest-6496f12.zip` in the main checkout. Load one mod with CBA. Start with [Street B and Two trips](../research/probes/cover_policy/README.md#single-player-observation) on Recovery and CEH. In Two trips confirm a real first return with the partner away and a second launch. Both owe the edited turn in the shared case. With a new personal Move, L owes north and P owes the turn. Then check both reaction orders, a familiar mission with damage enabled, [player and Zeus orders](../research/probes/movement_authority/manual.md), MP transfers and JIP. Keep ordinary observations separate from diagnostic repeats with levels `70,30,6` on the owner.

Research only, merged as `254cfc2` from `071b799` and `28d3742` from `6496f12`. Open `tmp/cover_return_research/index.html` and `tmp/cover_policy_research/index.html` in the main checkout. The policy replay requires the original research HEAD. Use its bundle or the exact commit. The policy archive includes a subset of the return study, so avoid double counting.

Coordinator checks covered both archives' 501 and 14,239 checksums, all six portable builds against fresh PBOs, both packaged missions against the archive, the source bundle, negative reader controls, 62 supplemental receipts, HEMTT checks and builds, harness self-tests and 55 analyzer tests. Rebuilding the policy tables and combined analyzer comparisons from logs reproduced both trees byte for byte. No fresh game runs. The [qualification limits](../plans/cover_policy.md#close-of-measurement) still apply.
