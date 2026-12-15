# Cover launch after the movement authority study

[Back to the desk](README.md) · 16 December 2026 · Linux dedicated Arma 3 2.22.154089 · v1.26 `9ad144b` versus `23b407c`

**Keep the final order check. Retain `23b407c` as a comparison only.** The candidate checks permission as it issues the first movement. It also changes when the soldier decides how to return to the mission route. That exposed a second way to lose orders.

## What the research changed

The [movement authority study](../research/movement_authority.md) found that the candidate blocked 40/40 selected starts over visible conflicting orders. It also found a same-frame waypoint regression. When the group objective changed but Arma still showed the old plan, v1.26 followed a **second** turn 6/6 times and the candidate 0/6, independently on server and HC. Earlier edits could defeat both builds. These scripted cases establish what can happen. They do not estimate its frequency in play.

At `23b407c`, [cover_launch](https://github.com/cedliang/bCombat/blob/23b407c/addons/main/lib/task.sqf#L1528-L1601) delays the movement claim until issue. The [order check](../../addons/main/lib/movement.sqf) accepts the unchanged plan. The return decision now sees a mismatch with the new waypoint and can save the old point as a personal order. After cover it sends the soldier back to that point. Capturing the return decision earlier also fails when a private team order happens to match a waypoint.

**Design boundary.** A matching point can describe a shared route or a private obligation. An ATTACK can hide another order without a callback. Use positive evidence of conflict to withdraw permission. Keep one utility comparison among eligible alternatives and one executor responsible for issue and cleanup. Preserve P2 formation refresh. Avoid broadening recovery, unconditional follow or a persistent classifier of who issued the order.

## Waypoint revision handoff

**15 December 2026 · Waypoint parent review.** Verified [the delivery](https://github.com/cedliang/bCombat/blob/7bde7bfdfd2d5e95b1862b217be6cb19ce0d8eed/docs/plans/cover_launch_integrity.md#waypoint-revision) on `codex/cover_launch_revision`. The tested code at `3ffd508` is unchanged in `7bde7bf`. All 60 archive files across 15 runs matched their original bytes and indexes. The three analyzer reviews reproduced exactly. The full comparison against `8098148` has 2,923 comparable metrics, 2,770 measured on both sides. Master at `2c6a12f` has the same gameplay and harness as that baseline.

**Keep both checks for now.** Against `23b407c`, the revision kept 64/64 late conflicts from starting, followed 24/24 decisive turns instead of 1/24, and retained all 120 clear detours. Route or point plus roster improved from 178/360 to 352/360. Both missed the eight indistinguishable team replacements. The extra return check against alignment alone cost 128 protected detours in 128 imposed joins and splits, saving 64 obligations. With two independent reactions it declined 5/64 leaders, all cued second. All five stayed exposed. No matched counterfactual establishes whether those five would have reached cover. These panels concentrate the conflicts.

**16 December 2026 · Merged in `b9decc8`.** The maintainer approved `c899096` including the [cooldown correction](../plans/cover_launch_integrity.md#cooldown-correction). All files outside docs match the tested `91575ab`. The long deadline now takes effect on first movement commitment. The short search cost remains. At nine seconds the controlled cases recovered 16/16 wall protections and 16/16 smoke releases.

Keep both adverse results visible for [human checks](../plans/cover_launch_integrity.md#combined-human-checks). After a fresh detour, isolated leaders missed 16/16 later turns in the concentrated case. Repeated conflicts displaced active tasks. See the [verification record](../plans/cover_launch_integrity.md#verification-on-the-cooldown-branch) for the full 70/70 suite and the two mixed-run ATTACK precondition failures despite 10/10 standalone passes. Human acceptance remains open.

## Checks to retain

1. The revision worker reproduced the [same-frame failure](../research/movement_authority.md#a-waypoint-can-change-before-the-plan) at `23b407c`. Compare with an untouched group. Require the second turn or continued personal point, actual travel and each member's final command and formation parents. Use the [pinned replay](../research/probes/movement_authority/README.md) at `ab65841` for the historical study. Its launcher deliberately refuses later harness changes.
2. Capture the waypoint match alongside the order snapshot after preemption at admission. Recheck inside the existing final check for ordinary travel, actual first hop and native fallback. Only for the same locally owned, self-led AI MOVE with the same planned XY and no owned Stop, decline if it gained or lost a match to the active MOVE. The experiment used 0.1 m for waypoint alignment and required identical plan XY. Share the waypoint read. The follower-count requirement in [leads_waypoint_move](../../addons/main/lib/predicates.sqf) misses solo and isolated leaders. Do not make a change of index or radius alone a veto. Retain area checks, delayed claim and cleanup without issuing a new command.
3. Test both directions of change, no edit, an appended waypoint, a changed type, genuine personal and team points, acting leaders, transfer, locks and preemption. Verify the first physical steps and a genuine forward hop. Count unnecessary refusals. The [smaller check](../research/movement_authority.md#independent-validation-of-a-smaller-check) improved agreement including the group from 10/19 to 18/19 comparable pairs per owner at the cost of ten starts. Two refusals brought no observed benefit. Both ordinary next-frame turn pairs fell outside that subset. Retain the direct regression in the revision.

## Uninterrupted ATTACK travel

**Research complete, historical cause unresolved.** [Report](../research/attack_launch.md) · [Run ledger and replay](../research/probes/attack_launch/README.md) · `150aea8` merged in `dcd64a2`. The tested candidate was `23b407c`. Neither the waypoint revision nor its cooldown follow-up was part of this comparison.

The original arrival warning was 77/137 for the release and 59/137 for the held build. The [primary replication](../research/attack_launch.md#primary-replication) gave 331/568 and 333/568. The mean difference across 64 matched mission pairs was +0.26 percentage points. Preserve the four-worker, stationary and live exposure findings in the report. Keep them separate from launch permission and from a later ATTACK during a cover hold.

**Evidence.** In the main checkout, start at `tmp/attack_launch_research/index.html` and `README.md`. The local bundle `portable/attack-study.bundle` preserves the unmerged candidate and pinned sources. The coordinator checked the 3,874-entry manifest, reconstructed nine mission trees and reproduced the 16 analyzer reviews over 57 measured runs. Keep the original `tmp/attack_launch_investigation/` and `tmp/cover_launch_integrity/` unchanged.

**Verification follow-up.** All three release-addon full suites during this study passed 66/67 with HC locality passing. Search lifetime failed twice and the angled hop guard once. Both passed focused retests. A fractional timestamp reproduced a lifetime boundary issue separately. The original failing ages were unavailable. Retain both assertions and keep the [diagnostic limits](../research/attack_launch.md#validation) with the handoff.
