# Cover launch after the movement authority study

[Back to the desk](README.md) · 16 December 2026 · Linux dedicated Arma 3 2.22.154089 · v1.26 `9ad144b` through merged launch `cfe2799`

**17 December · [CEH released in v1.27](../plans/cover_launch_integrity.md#editable-routes-and-overlapping-cover-moves).** A matching self-led AI Move resumes the editable route after cover regardless of follower count. Keep the alignment and first-issue guards and the cooldown correction. The return veto based on follower count is retired. The earlier checkpoints below explain the alternatives and what each cost.

## What the research changed

The [movement authority study](../research/movement_authority.md) found that the candidate blocked 40/40 selected starts over visible conflicting orders. It also found a same-frame waypoint regression. When the group objective changed but Arma still showed the old plan, v1.26 followed a **second** turn 6/6 times and the candidate 0/6, independently on server and HC. Earlier edits could defeat both builds. These scripted cases establish what can happen. They do not estimate its frequency in play.

At `23b407c`, [cover_launch](https://github.com/cedliang/bCombat/blob/23b407c/addons/main/lib/task.sqf#L1528-L1601) delays the movement claim until issue. The [order check](../../addons/main/lib/movement.sqf) accepts the unchanged plan. The return decision now sees a mismatch with the new waypoint and can save the old point as a personal order. After cover it sends the soldier back to that point. Capturing the return decision earlier also fails when a private team order happens to match a waypoint.

**Design boundary.** A matching point can describe a shared route or a private obligation. An ATTACK can hide another order without a callback. Use positive evidence of conflict to withdraw permission. Keep one utility comparison among eligible alternatives and one executor responsible for issue and cleanup. Preserve P2 formation refresh. Avoid broadening recovery, unconditional follow or a persistent classifier of who issued the order.

## Waypoint revision handoff

**15 December 2026 · Waypoint parent review.** Verified [the delivery](https://github.com/cedliang/bCombat/blob/7bde7bfdfd2d5e95b1862b217be6cb19ce0d8eed/docs/plans/cover_launch_integrity.md#waypoint-revision) on `codex/cover_launch_revision`. The tested code at `3ffd508` is unchanged in `7bde7bf`. All 60 archive files across 15 runs matched their original bytes and indexes. The three analyzer reviews reproduced exactly. The full comparison against `8098148` has 2,923 comparable metrics, 2,770 measured on both sides. Master at `2c6a12f` has the same gameplay and harness as that baseline.

**Earlier comparison of both checks.** Against `23b407c`, the revision kept 64/64 late conflicts from starting, followed 24/24 decisive turns instead of 1/24, and retained all 120 clear detours. Route or point plus roster improved from 178/360 to 352/360. Both missed the eight indistinguishable team replacements. The extra return check against alignment alone cost 128 protected detours in 128 imposed joins and splits, saving 64 obligations. With two independent reactions it declined 5/64 leaders, all cued second. All five stayed exposed. No matched counterfactual establishes whether those five would have reached cover. These panels concentrate the conflicts.

**16 December 2026 · Merged in `b9decc8`.** The maintainer approved `c899096` including the [cooldown correction](../plans/cover_launch_integrity.md#cooldown-correction). All files outside docs match the tested `91575ab`. The long deadline now takes effect on first movement commitment. The short search cost remains. At nine seconds the controlled cases recovered 16/16 wall protections and 16/16 smoke releases.

Keep both adverse results visible for [human checks](../plans/cover_launch_integrity.md#combined-human-checks). After a fresh detour, isolated leaders missed 16/16 later turns in the concentrated case. Repeated conflicts displaced active tasks. See the [verification record](../plans/cover_launch_integrity.md#verification-on-the-cooldown-branch) for the full 70/70 suite and the two mixed-run ATTACK precondition failures despite 10/10 standalone passes. Human acceptance remains open.

## The next detour

**Problem on the pre-CEH baseline.** The [earlier predicate](https://github.com/cedliang/bCombat/blob/635c1f3e5c0728e4fe7e87a636465f949fb0238f/addons/main/lib/predicates.sqf#L277-L297) required at least two formation members for a shared return. When the last follower took cover, the self-led soldier could be alone at both checks. The next detour then saved the matching waypoint as a private point. All claims could clear correctly, yet an edit would reveal the wrong return.

**Direct comparison with the release.** I checked the [full run](../plans/cover_launch_integrity.md#master-comparison-and-live-limits) against its A/A with the analyzer, then read individual `renewed_route` and `renewed_isolated` rows in `ab1-5c527697ee27`. Both sides of `ab1-88d46ff76124` agreed with the release column. The entries below are `obeyed` in order of **no cue / +1.5 s / +11.5 s**. One trial per cell, scripted setup. Use the [fixture](../../tools/test_harness/bcombat_test.VR/bench/bench_launch_repeat.sqf) from `91575ab` for both sides.

| Obligation | v1.26 gameplay at `2c6a12f` | Merged gameplay at `91575ab` |
| --- | --- | --- |
| Turn with follower (`edit`) | yes / yes / yes | yes / yes / yes |
| Turn after follower stops (`split`) | yes / yes / yes | yes / no / no |
| Keep the private team point (`pointSplit`) | no / no / no | yes / yes / yes |
| Turn when already isolated (`isolated`) | no / no / no | yes / no / no |

The main checkout retains both original four-file bundles and the analyzer report in ignored `tmp/benchmark_review/launch_full/`. The release started the first request in every cell. The merged build declined it in every cell. This comparison describes the complete sequences. Use the [repeated parent comparison](../plans/cover_launch_integrity.md#the-next-turn-after-a-fresh-detour) to isolate the earlier opportunity after a common refusal. Keep both `split` and `pointSplit` even when their totals cancel.

## What the return study changes

**Integration review, 16 December 2026.** The [research delivery](../research/cover_return.md) at `071b799` from `cfe2799` landed in `254cfc2` with maintainer approval on 17 December. No production change. Keep the exclusion experimental. The [replay guide](../research/probes/cover_return/README.md) distinguishes both mission versions. Local evidence starts at `tmp/cover_return_research/index.html` in the main checkout.

I verified the manifest and all 501 checksum entries. I rebuilt all four mounted builds, reproduced both mission digests and matched the contents of the 101 packed assignments. Regenerated tables, combined analyzer reviews, prior comparisons and paired path pages matched the archive byte for byte. Reparsed the recorded 70/70 suite including HC and all 202 measured worker logs with zero harness script diagnostics. The stock suite used merged gameplay. The overlay had no HC qualification. No new live run or human acceptance.

**What is established.** In the concentrated overlap comparison, nine matched refusals across seven mission pairs gave nine correct turns and no sustained leader screens on `7bde7bf`, the reverse on merged. All assigned groups went from 108/108 to 81/108. Twenty-four of those 27 misses started the fresh move by `doMove`, three by hop. The failure also occurred without any planted reaction in `ab1-d81f803f261a`, base worker 2, encounter trial 6. Both soldiers were free and reattached at the edit and moved north. A first opportunity during separation on the activity panel lost 33/36 route turns on both v1.26 and merged. This separates a cost of earlier eligibility from an inherited return error.

**The same group total hides different failures.** I recomputed the commanded destination, travel and formation relationships from the journals. To reproduce, filter `tables/groups.csv` to `pair=merged-release`, `scenario=encounter`. Count `obeyed=0` first, then `obeyed=1` with `together=0`. For missed leaders check `released` and both `claim` records. Six independent missions per side, nine groups per mission.

| Live result | v1.26 | Merged |
| --- | ---: | ---: |
| Whole group passed | 44 | 44 |
| Leader turned but partner split and kept the north point | 6 | 1 |
| Leader missed the turn | 4 | 9 |
| Of those misses, leader first followed self and later replayed the point | 4 | 7 |

In those eleven histories the saved XY was unchanged. The leader had two formation members at the first claim and one at the second. A later decision changed the interpretation of the same point **after a completed first return**. Keep this case alongside the refusal case. A rule activated only on cancellation misses it. The previous return is no proof of authority either. A mission can silently replace the order. The A/A leaders missed four versus one in 27 each. No estimate of a general increase or of player incidence follows.

**Cost of the proposed veto.** On repeated cues the exclusion saved 34/34 matched route turns at a cost of 27 leader screens. In the 15 matched private cases nine later shared launches lost the point. The six who stayed exposed kept it. Live whole-group success was 42/54 on each side of the separate overlay comparison. The screening measure uses [a single sampled ray](../../tools/test_harness/bcombat_test.VR/bench/helpers.sqf#L73). These walls often denied observation too. Neither protection lost nor extra shots establish the effect on [participation](reachable_cover.md#participating-from-cover).

**Breadth matters.** Join `tables/choices.csv` to those merged encounters on run, side, worker, scenario and trial. All 24 leader cover wins across 14 groups occurred on a matching MOVE. Ten wins in nine groups occurred while alone. Those nine groups were the nine missed turns. This is an observation on the original trajectories. Removing a destination would change later decisions. A blanket ban on matching MOVEs would reach even the successful attached choices.

### Recovering useful cover

**Priority at the start of the comparison.** Restore useful cover before addressing repeated unsuccessful attempts. The maintainer subsequently accepted editable waypoint precedence after playtesting CEH.

**Locate the loss before changing preference.** In the [full direct comparison](../plans/cover_launch_integrity.md#master-comparison-and-live-limits), filter `ab1-5c527697ee27` to `route_shelter` and `return_shelter`. Both builds chose and admitted cover in 17/17. Partition both sides by the merged refusal reason, matching scenario and trial. The last column is the number of v1.26 screens lost where the actor already obeyed. This cannot establish the counterfactual for a different return or the full roster.

| Merged result | Cases | Screens, v1.26 → merged | Obeyed, v1.26 → merged | Screens lost with no gain in actor obedience |
| --- | ---: | ---: | ---: | ---: |
| Waypoint match changed | 6 | 5 → 0 | 3 → 6 | 2 |
| Return method changed | 6 | 6 → 0 | 3 → 6 | 3 |
| Started | 5 | 5 → 5 | 5 → 5 | 0 |

This is one deliberately loaded comparison. The 12 refusals include a new personal order and imposed waypoint edits. In the return study's unscripted `merged-release` encounters the leader selected cover 24 times on each build. Starts were 24 → 23 across 17 → 14 distinct leaders. The one changed-return refusal was followed by a successful move to shelter and a lost turn. No broad reluctance to select cover is established.

**An additional target.** In the same study filter `tables/groups.csv` to `pair=merged-release`, `scenario=overlap`. Both members initially received cover tasks. The partner reached a travel or animation call 45 → 36 times and screened 42 → 33. In the worker journals the other partners show seven → thirteen pre-launch order refusals and two → five replacements before observed hop playback. The whole group passed in 43/54 assignments per build. Counting `safe`, `pSafe` and `groupOK` together gives **31/54 → 22/54**. In the two build orders that was 18 → 11 and 13 → 11. Merged A/A gave 11 vs 10 of 27. The two screens can occur at different times. These results identify a useful test, without attributing every failure to a particular scheduling change.

### Recommended policy comparison

The [reactive cover study](../research/cover_policy.md) followed this brief. Use the [coordinator review](cover_policy.md) for the remaining choices and playtest builds.

1. Keep player commands, positive evidence of a new order, locks, locality and changed mission restrictions hard. Do not increase cover scores to compensate for losses after admission. Compare each change separately with current gameplay, the release and same-build variation.
2. Revisit the [short wait for pending followers](../plans/perceived_evidence/movement.md#a-separate-loss-between-acceptance-and-travel) on the current executor. Check whether it simply transfers the veto to the leader as the last follower leaves. Separately, for a changed waypoint match, test one fresh comparison after replanning if the situation still warrants it. Never restart a cancelled task or override a new order.
3. Compare retaining the shared route when a follower goes to cover with a broader policy that favours the matching editable AI waypoint even while isolated. In both cases test the actual return, two completed detours, an initial refusal, first opportunity while apart, acting members, true solos and reattachment. Include a genuine intervening replacement. A blanket veto on ambiguous movement is a cost control. The [existing same-coordinate caveat](../../readme.md#for-mission-makers-and-server-admins) could widen to previously protected private orders. Measure those losses explicitly. Consider optional mission cooperation for strict obligations.
4. For short trips, test whether a [standalone hop](../../tools/test_harness/bcombat_test.VR/tests/test_c3_hop_guards.sqf#L425) can keep the underlying order and provide a useful pause. G8 verifies settling and restoration only. Require an edited route, a private order and interruption controls. Preserve braking and stop on snap-back, lost orders or no useful protected interval. The [native detour panel](../research/movement_authority.md#interrupt-and-return) limits expectations for ordinary walks.

**Baseline play.** Repeat a familiar v1.26 mission on `e98f9f6` with defaults, then a two-member advance beside a wall, an edited route and a second turn. Watch the leader while the partner moves. Follow an already moving attacker separately. Capture the subject on the owner at debug levels 30 and 70 and use the [player and Zeus recorder](../research/probes/movement_authority/manual.md). Use `7bde7bf` only to isolate timing. Keep the [full checks](../plans/cover_launch_integrity.md#combined-human-checks) for acceptance.

## Checks to retain

1. The revision worker reproduced the [same-frame failure](../research/movement_authority.md#a-waypoint-can-change-before-the-plan) at `23b407c`. Compare with an untouched group. Require the second turn or continued personal point, actual travel and each member's final command and formation parents. Use the [pinned replay](../research/probes/movement_authority/README.md) at `ab65841` for the historical study. Its launcher deliberately refuses later harness changes.
2. Keep the [first-issue guards](../plans/cover_launch_integrity.md#editable-routes-and-overlapping-cover-moves) through ordinary travel, first hop and native fallback. Test gaining and losing the waypoint match. When the match survives a change of followers, check the actual turn and the private duty lost on the same-point control. Retain ordinary starts, appended waypoints, area checks, mission locks, preemption, actual forward progress and owner transfer.
3. Keep recurring late conflicts separate from a persistent lock. In the [imposed repeat](../plans/cover_launch_integrity.md#repeated-cues-with-firing-permitted), 168 extra admissions failed and 54 running tasks were displaced. When interference ended after two seconds, all 24 soldiers reached shelter. Look for the same pattern in ordinary play before considering any new throttle.

## Native ATTACK in YELLOW

**17 December · observation only.** The maintainer saw more ATTACK labels in AI-led COMBAT/YELLOW firefights but saw no convincing deterioration in cohesion. Keep native leadership and mission permissions intact. The developer overlay reads `currentCommand` on the owner. An assignment, an ATTACK command and movement away from formation are separate observations.

On the coordinator host the local `tmp/yellow_check/README.md` records 50-second six-versus-six VR probes on the pre-CEH builds. At barriers, 16/48 soldiers on v1.24 and 15/48 on `635c1f3` showed ATTACK at least once. With bCombat unloaded, CBA alone produced entire clusters. Across four barrier sites with the test groups' attack permission reversed between batches, 51/192 CBA-only and 46/192 with bCombat entered ATTACK where permitted, zero on both arms where the mission disabled it. Groups share timing. The moving comparisons varied across builds and did not establish a general regression or the exact engine trigger. These observations do not test the separate question of cover travel during an existing ATTACK.

## Uninterrupted ATTACK travel

**v1.27 release check.** The first full suite (`c666beca`) passed 72/73. In [test_attack_cover](../../tools/test_harness/bcombat_test.VR/tests/test_attack_cover.sqf) K1 the nearest logged distance was 2.4 m. The soldier then moved over 22 m from the goal while Arma continued reporting a matching plan. The cover task timed out and released movement. This fixture disables Halt Cover and Direct Cover Hops. The same PBO passed five fresh isolated repeats (`8593b535`). Retain the assertion and distinguish this failure from a late player order or a waypoint edit.

The second full suite (`177b7808`) passed 72/73. K1 passed. In K2 the soldier received the native move and a retry but missed the running precondition for testing interruption. The [CEH checks](../plans/cover_launch_integrity.md#editable-routes-and-overlapping-cover-moves) had also seen this failure. Neither run establishes a new regression or explains the engine response.

The final full run with eight workers (`9df40297`) passed 73/73. All three full runs passed HC locality with no skips or script diagnostics. Only the version header changed under `addons/` from the accepted `f17affb` playtest. HEMTT 1.22.0 verified the signed release PBO and its bytes matched the tested PBO (SHA-256 `25f83df4f50ec1e0eb138c456f457f12992284d3ad5f443eed9ed24f066291a7`). The release logs are in the main checkout under `tmp/release_127/`.

**Research complete, historical cause unresolved.** [Report](../research/attack_launch.md) · [Run ledger and replay](../research/probes/attack_launch/README.md) · `150aea8` merged in `dcd64a2`. The tested candidate was `23b407c`. Neither the waypoint revision nor its cooldown follow-up was part of this comparison.

The original arrival warning was 77/137 for the release and 59/137 for the held build. The [primary replication](../research/attack_launch.md#primary-replication) gave 331/568 and 333/568. The mean difference across 64 matched mission pairs was +0.26 percentage points. Preserve the four-worker, stationary and live exposure findings in the report. Keep them separate from launch permission and from a later ATTACK during a cover hold.

**Evidence.** In the main checkout, start at `tmp/attack_launch_research/index.html` and `README.md`. The local bundle `portable/attack-study.bundle` preserves the original candidate and pinned sources. The coordinator checked the 3,874-entry manifest, reconstructed nine mission trees and reproduced the 16 analyzer reviews over 57 measured runs. Keep the original `tmp/attack_launch_investigation/` and `tmp/cover_launch_integrity/` unchanged.

**Verification follow-up.** All three release-addon full suites during this study passed 66/67 with HC locality passing. Search lifetime failed twice and the angled hop guard once. Both passed focused retests. A fractional timestamp reproduced a lifetime boundary issue separately. The original failing ages were unavailable. Retain both assertions and keep the [diagnostic limits](../research/attack_launch.md#validation) with the handoff.
