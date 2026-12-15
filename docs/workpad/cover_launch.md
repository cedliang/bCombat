# Cover launch after the movement authority study

[Back to the desk](README.md) · 16 December 2026 · Linux dedicated Arma 3 2.22.154089 · v1.26 `9ad144b` versus `23b407c`

**Keep the merged checks and cooldown together for diagnostic play.** The [next decision](#the-next-detour) concerns the return from a newly chosen move. Retain `23b407c` as a historical comparison only.

## What the research changed

The [movement authority study](../research/movement_authority.md) found that the candidate blocked 40/40 selected starts over visible conflicting orders. It also found a same-frame waypoint regression. When the group objective changed but Arma still showed the old plan, v1.26 followed a **second** turn 6/6 times and the candidate 0/6, independently on server and HC. Earlier edits could defeat both builds. These scripted cases establish what can happen. They do not estimate its frequency in play.

At `23b407c`, [cover_launch](https://github.com/cedliang/bCombat/blob/23b407c/addons/main/lib/task.sqf#L1528-L1601) delays the movement claim until issue. The [order check](../../addons/main/lib/movement.sqf) accepts the unchanged plan. The return decision now sees a mismatch with the new waypoint and can save the old point as a personal order. After cover it sends the soldier back to that point. Capturing the return decision earlier also fails when a private team order happens to match a waypoint.

**Design boundary.** A matching point can describe a shared route or a private obligation. An ATTACK can hide another order without a callback. Use positive evidence of conflict to withdraw permission. Keep one utility comparison among eligible alternatives and one executor responsible for issue and cleanup. Preserve P2 formation refresh. Avoid broadening recovery, unconditional follow or a persistent classifier of who issued the order.

## Waypoint revision handoff

**15 December 2026 · Waypoint parent review.** Verified [the delivery](https://github.com/cedliang/bCombat/blob/7bde7bfdfd2d5e95b1862b217be6cb19ce0d8eed/docs/plans/cover_launch_integrity.md#waypoint-revision) on `codex/cover_launch_revision`. The tested code at `3ffd508` is unchanged in `7bde7bf`. All 60 archive files across 15 runs matched their original bytes and indexes. The three analyzer reviews reproduced exactly. The full comparison against `8098148` has 2,923 comparable metrics, 2,770 measured on both sides. Master at `2c6a12f` has the same gameplay and harness as that baseline.

**Keep both checks for now.** Against `23b407c`, the revision kept 64/64 late conflicts from starting, followed 24/24 decisive turns instead of 1/24, and retained all 120 clear detours. Route or point plus roster improved from 178/360 to 352/360. Both missed the eight indistinguishable team replacements. The extra return check against alignment alone cost 128 protected detours in 128 imposed joins and splits, saving 64 obligations. With two independent reactions it declined 5/64 leaders, all cued second. All five stayed exposed. No matched counterfactual establishes whether those five would have reached cover. These panels concentrate the conflicts.

**16 December 2026 · Merged in `b9decc8`.** The maintainer approved `c899096` including the [cooldown correction](../plans/cover_launch_integrity.md#cooldown-correction). All files outside docs match the tested `91575ab`. The long deadline now takes effect on first movement commitment. The short search cost remains. At nine seconds the controlled cases recovered 16/16 wall protections and 16/16 smoke releases.

Keep both adverse results visible for [human checks](../plans/cover_launch_integrity.md#combined-human-checks). After a fresh detour, isolated leaders missed 16/16 later turns in the concentrated case. Repeated conflicts displaced active tasks. See the [verification record](../plans/cover_launch_integrity.md#verification-on-the-cooldown-branch) for the full 70/70 suite and the two mixed-run ATTACK precondition failures despite 10/10 standalone passes. Human acceptance remains open.

## The next detour

**Decision for the launch owner.** Can bCombat borrow a leader's movement when the last follower is away and still give it back safely? The [alignment predicate](../../addons/main/lib/predicates.sqf#L279) uses a matching waypoint and at least two formation members. If a self-led soldier is already alone at both checks, the [launch](../../addons/main/lib/task.sqf#L1541) can store the matching point as private. [Release](../../addons/main/lib/task.sqf#L1111) can then reissue it with every claim correctly cleared. A later waypoint edit reveals the wrong return. Neither the first cancelled request nor a stale task has to survive.

**Direct comparison with the release.** I checked the [full run](../plans/cover_launch_integrity.md#master-comparison-and-live-limits) against its A/A with the analyzer, then read individual `renewed_route` and `renewed_isolated` rows in `ab1-5c527697ee27`. Both sides of `ab1-88d46ff76124` agreed with the release column. The entries below are `obeyed` in order of **no cue / +1.5 s / +11.5 s**. One trial per cell, scripted setup. Use the [fixture](../../tools/test_harness/bcombat_test.VR/bench/bench_launch_repeat.sqf) from `91575ab` for both sides.

| Obligation | v1.26 gameplay at `2c6a12f` | Merged gameplay at `91575ab` |
| --- | --- | --- |
| Turn with follower (`edit`) | yes / yes / yes | yes / yes / yes |
| Turn after follower stops (`split`) | yes / yes / yes | yes / no / no |
| Keep the private team point (`pointSplit`) | no / no / no | yes / yes / yes |
| Turn when already isolated (`isolated`) | no / no / no | yes / no / no |

The main checkout retains both original four-file bundles and the analyzer report in ignored `tmp/benchmark_review/launch_full/`. The release started the first request in every cell. The merged build declined it in every cell. This comparison describes the complete sequences. Use the [repeated parent comparison](../plans/cover_launch_integrity.md#the-next-turn-after-a-fresh-detour) to isolate the earlier opportunity after a common refusal. Keep both `split` and `pointSplit` even when their totals cancel.

**Smallest missing comparison.** Adapt [independent reactions](../../tools/test_harness/bcombat_test.VR/bench/waypoint_shelter.sqf) on `e98f9f6`. In the earlier [paired case](../plans/cover_launch_integrity.md#what-the-extra-return-check-costs), five of 32 leaders cued second declined, all stayed exposed and all turned. That panel had one pass each. The renewed panel imposed a stopped partner and an initial task. Combine their questions.

1. Let the partner take cover through an ordinary reaction. Give the leader an opportunity before and again during separation. In a separate arm give the **first** opportunity during separation. Compare after reattachment and no further cue. Keep the actor free to decline. Record which separations, changes at launch and fresh offers actually occurred. Retain all assigned pairs, including missing opportunities.
2. Turn the waypoint after release. Pair with a genuine private order to that same point. Retain untouched, attached, one remaining follower and true solo controls. Check the command, both formation parents, planned point, travel and protection for each member. Separate who started, who stayed active from shelter and who followed the next turn. Compare the release and merged gameplay under identical fixtures with same-build variation.
3. If the failure repeats, measure how many otherwise valuable moves a narrow exclusion would remove **before** comparison and preemption. Count missed protection and displaced activity. Then execute matched cases to test both obligations. A recorded alternative alone cannot establish the outcome. Preserve otherwise eligible Stay, Continue, Press and smoke, and the final order checks. Avoid a global solo veto, new delay, roster inference or forced follow. If no discriminating evidence emerges, report the exact unresolved trade for maintainer review before acceptance. No open-ended search for order authorship.

**Diagnostic play now.** Repeat a familiar v1.26 mission on `e98f9f6` with defaults, then a two-member advance beside a wall, an edited route and a second turn. Watch the leader while the partner moves. Follow an already moving attacker separately. Capture the subject on the owner at debug levels 30 and 70 and use the [player and Zeus recorder](../research/probes/movement_authority/manual.md). Use `7bde7bf` only to isolate timing. Keep the [full checks](../plans/cover_launch_integrity.md#combined-human-checks) for acceptance.

## Checks to retain

1. The revision worker reproduced the [same-frame failure](../research/movement_authority.md#a-waypoint-can-change-before-the-plan) at `23b407c`. Compare with an untouched group. Require the second turn or continued personal point, actual travel and each member's final command and formation parents. Use the [pinned replay](../research/probes/movement_authority/README.md) at `ab65841` for the historical study. Its launcher deliberately refuses later harness changes.
2. Keep the [existing guards](../plans/cover_launch_integrity.md#waypoint-revision) through ordinary travel, first hop and native fallback. Test gains and losses of a waypoint match or a changed return while still aligned. Retain ordinary starts, appended waypoints, area checks, mission locks, preemption, actual forward progress and owner transfer. Count unnecessary refusals as well as protected orders.
3. Keep recurring late conflicts separate from a persistent lock. In the [imposed repeat](../plans/cover_launch_integrity.md#repeated-cues-with-firing-permitted), 168 extra admissions failed and 54 running tasks were displaced. When interference ended after two seconds, all 24 soldiers reached shelter. Look for the same pattern in ordinary play before considering any new throttle.

## Uninterrupted ATTACK travel

**Research complete, historical cause unresolved.** [Report](../research/attack_launch.md) · [Run ledger and replay](../research/probes/attack_launch/README.md) · `150aea8` merged in `dcd64a2`. The tested candidate was `23b407c`. Neither the waypoint revision nor its cooldown follow-up was part of this comparison.

The original arrival warning was 77/137 for the release and 59/137 for the held build. The [primary replication](../research/attack_launch.md#primary-replication) gave 331/568 and 333/568. The mean difference across 64 matched mission pairs was +0.26 percentage points. Preserve the four-worker, stationary and live exposure findings in the report. Keep them separate from launch permission and from a later ATTACK during a cover hold.

**Evidence.** In the main checkout, start at `tmp/attack_launch_research/index.html` and `README.md`. The local bundle `portable/attack-study.bundle` preserves the original candidate and pinned sources. The coordinator checked the 3,874-entry manifest, reconstructed nine mission trees and reproduced the 16 analyzer reviews over 57 measured runs. Keep the original `tmp/attack_launch_investigation/` and `tmp/cover_launch_integrity/` unchanged.

**Verification follow-up.** All three release-addon full suites during this study passed 66/67 with HC locality passing. Search lifetime failed twice and the angled hop guard once. Both passed focused retests. A fractional timestamp reproduced a lifetime boundary issue separately. The original failing ages were unavailable. Retain both assertions and keep the [diagnostic limits](../research/attack_launch.md#validation) with the handoff.
