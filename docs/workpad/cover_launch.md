# Cover launch after the movement authority study

[Back to the desk](README.md) · 15 December 2026 · Linux dedicated Arma 3 2.22.154089 · v1.26 `9ad144b` versus `23b407c`

**Keep the final order check. Retain `23b407c` as a comparison only.** The candidate checks permission as it issues the first movement. It also changes when the soldier decides how to return to the mission route. That exposed a second way to lose orders.

## What the research changed

The [movement authority study](../research/movement_authority.md) found that the candidate blocked 40/40 selected starts over visible conflicting orders. It also found a same-frame waypoint regression. When the group objective changed but Arma still showed the old plan, v1.26 followed a **second** turn 6/6 times and the candidate 0/6, independently on server and HC. Earlier edits could defeat both builds. These scripted cases establish what can happen. They do not estimate its frequency in play.

At `23b407c`, [cover_launch](https://github.com/cedliang/bCombat/blob/23b407c/addons/main/lib/task.sqf#L1528-L1601) delays the movement claim until issue. The [order check](../../addons/main/lib/movement.sqf) accepts the unchanged plan. The return decision now sees a mismatch with the new waypoint and can save the old point as a personal order. After cover it sends the soldier back to that point. Capturing the return decision earlier also fails when a private team order happens to match a waypoint.

**Design boundary.** A matching point can describe a shared route or a private obligation. An ATTACK can hide another order without a callback. Use positive evidence of conflict to withdraw permission. Keep one utility comparison among eligible alternatives and one executor responsible for issue and cleanup. Preserve P2 formation refresh. Avoid broadening recovery, unconditional follow or a persistent classifier of who issued the order.

## Waypoint revision handoff

**15 December 2026 · Assessment pending a joint decision.** Verified [the delivery](https://github.com/cedliang/bCombat/blob/7bde7bfdfd2d5e95b1862b217be6cb19ce0d8eed/docs/plans/cover_launch_integrity.md#waypoint-revision) on `codex/cover_launch_revision`. The tested code at `3ffd508` is unchanged in `7bde7bf`. All 60 archive files across 15 runs matched their original bytes and indexes. The three analyzer reviews reproduced exactly. The full comparison against `8098148` has 2,923 comparable metrics, 2,770 measured on both sides. Master at `2c6a12f` has the same gameplay and harness as that baseline.

**Keep both checks for now.** Against `23b407c`, the revision kept 64/64 late conflicts from starting, followed 24/24 decisive turns instead of 1/24, and retained all 120 clear detours. Route or point plus roster improved from 178/360 to 352/360. Both missed the eight indistinguishable team replacements. The extra return check against alignment alone cost 128 protected detours in 128 imposed joins and splits, saving 64 obligations. With two independent reactions it declined 5/64 leaders, all cued second. All five stayed exposed. No matched counterfactual establishes whether those five would have reached cover. These panels concentrate the conflicts.

**Next proposed comparison.** At nine seconds the earlier refusal prevented 16/16 wall moves and 16/16 smoke releases that untouched controls made. Fresh cases at 11.5 seconds recovered both. Preserve the one-second search cost. Test publishing the original long deadline only at first movement commitment, once through the existing task. Preserve contact adoption, earlier stamps, preemption, locality and the distinct ATTACK retry. No automatic retry or refund by timestamp.

Require a second route edit after renewed action. The first refusal may have left a leader alone with a stale point. Also pair a moderate-pressure burst allowing an ordinary response with a repeated refusal and a stable route. Earlier eligibility could displace useful activity with another failed attempt. Count actual response, protection, repeated work and the later turn. Resolve the independent ATTACK comparison before selecting a playtest build. Heavy RED progress against master and LIMITED formation spacing against `23b407c` remain adverse signals in different live comparisons.

## Checks to retain

1. The revision worker reproduced the [same-frame failure](../research/movement_authority.md#a-waypoint-can-change-before-the-plan) at `23b407c`. Compare with an untouched group. Require the second turn or continued personal point, actual travel and each member's final command and formation parents. Use the [pinned replay](../research/probes/movement_authority/README.md) at `ab65841` for the historical study. Its launcher deliberately refuses later harness changes.
2. Capture the waypoint match alongside the order snapshot after preemption at admission. Recheck inside the existing final check for ordinary travel, actual first hop and native fallback. Only for the same locally owned, self-led AI MOVE with the same planned XY and no owned Stop, decline if it gained or lost a match to the active MOVE. The experiment used 0.1 m for waypoint alignment and required identical plan XY. Share the waypoint read. The follower-count requirement in [leads_waypoint_move](../../addons/main/lib/predicates.sqf) misses solo and isolated leaders. Do not make a change of index or radius alone a veto. Retain area checks, delayed claim and cleanup without issuing a new command.
3. Test both directions of change, no edit, an appended waypoint, a changed type, genuine personal and team points, acting leaders, transfer, locks and preemption. Verify the first physical steps and a genuine forward hop. Count unnecessary refusals. The [smaller check](../research/movement_authority.md#independent-validation-of-a-smaller-check) improved agreement including the group from 10/19 to 18/19 comparable pairs per owner at the cost of ten starts. Two refusals brought no observed benefit. Both ordinary next-frame turn pairs fell outside that subset. Retain the direct regression in the revision.

## Uninterrupted ATTACK travel

The branch's controlled comparison interrupted a cover launch after the first permission check. The release started towards the stale destination in 24/24 cases and the candidate in 0/24. Both moved in 12/12 uninterrupted controls. Inspect the candidate's methods, playtest instructions and implementation without switching worktrees.

```sh
git show 23b407c:docs/plans/cover_launch_integrity.md
git diff 9ad144b 23b407c -- addons/main/lib
```

A follow-up investigation asked a different question. **When Arma already has the soldier executing ATTACK, does an accepted cover request reach its spot?** These counts measure cover arrivals. No trial measures completion of an attack objective.

| Follow-up sample | Release | Candidate |
| --- | ---: | ---: |
| Fixed spots, mostly stationary | 102/104 | 101/104 |
| Existing ATTACK destination over 20 m away, extra observation enabled | 63/102 | 59/102 |
| Same stress setup using only existing decision logs | 77/137 | 59/137 |
| Subset of those 137 pairs where both started with `moveTo` | 51/102 | 38/102 |
| Live damage-enabled cross-check, requests beginning under ATTACK | 33/52 | 35/53 |

The stress test supplied destinations directly and matched admitted requests by mission pair and lane. All 137 requests per build started. Median time to the travel log was 34 ms on each. The candidate had 15 additional moves abandoned after being pulled off course and three extra timeouts. The direction held with builds reversed. The same-release control gave 35/65 versus 34/65.

The controlled runs bypassed cover selection. Actors, headings and native plans could still differ. Extra observation and worker count changed together. The live sample includes deaths and cutoffs. These findings justify a focused check. They do not establish the cause or frequency in ordinary fights.

**Keep this comparison separate.** The [new travel panel](../research/movement_authority.md#travel-without-a-replacement-order) had too few jointly eligible moving sites to resolve the warning. I recovered the original scratch fixture on the coordinator host and recounted the 137 matched cases from `plain.csv`. The candidate had fewer arrivals both for requests (39/75 → 29/75) and incoming fire (38/62 → 30/62). Matches were by lane and mission, with no guarantee of identical actor or heading. The fixture relaxes its speed criterion after 22 seconds.

The transferred `tmp/attack_launch_investigation/` and `tmp/cover_launch_integrity/` are read-only evidence. Their Git pointers refer to the original host. All 134 investigation logs were present. The new comparison retains evidence under `tmp/attack_launch_research/` in the main checkout.

**If the loss repeats**, separate a refused opening hop from a native move that starts and then loses progress. At `23b407c`, `task_move_to_cover` keeps the whole-hop refusal in `_hopWhy` but discards the opening hop's `_notStarted`. A missing “stale plan” in the owner log cannot rule this out. Check actual issue, first progress sample and physical travel separately. The original long incoming-fire lanes gave 16 vs 6 arrivals in 24 matched requests and 12 vs 12 in 22 with order reversed. Preserve both batches. Keep the [follower veto](../plans/perceived_evidence/movement.md#a-separate-loss-between-acceptance-and-travel) separate.

If the candidate lands, reconcile its `readme.md` change with the [rewritten v1.26 guide](../../readme.md) from `f1bbb53`. Replace the warning about orders missed at startup only to the extent supported by the final checks. Keep the separate warning about indistinguishable orders at a shared waypoint.
