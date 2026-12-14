# Which movement order survives cover?

[Investigation index](../perceived_evidence.md#investigation-index) · [Group MOVE and contact trials](../perceived_evidence.md#cover-release-and-the-group-route) · [Shared route implementation and verification](../perceived_evidence.md#shared-route-implementation)

The maintainer's distinction was between a temporary individual choice and the mission's route. A soldier can leave formation to take cover and still owe the group its next waypoint change. An identifiable individual order also remains the mission's. The probes tested how far observable command and formation state can support this distinction.

## When the problem began

Both saving `expectedDestination` and issuing `doMove _priorMove` on return were present in `9cf57e7` on 30 November 2026. The December changes tightened which plans to save (`b842421`) and changed release ordering (`33bfbf8`). The original diagnosis traced those later lines. The behaviour predates both the recovery guard and Moving leader. Inspect `git show 9cf57e7 -- addons/main/lib/task.sqf` for the original pair.

The following reanalysis uses only the edited groups on master `25f808d` whose leader replayed a point after taking cover. The [original comparison](follow.md#a-stale-point-from-attack) independently enabled the two recovery commands. The cover code stayed fixed. Each arm had twelve edited groups and the replay subset differed between arms. Measures use the original roster at 105 s after the edit, from `legacy-routes.csv` in `follow-evidence.zip`.

| Recovery commands enabled | Groups with leader replay | Leaders losing ground to edit | Leaders over 100 m from median | Mean team gain toward edit |
| --- | ---: | ---: | ---: | ---: |
| Both | 9 | 9/9 | 1/9 | −107 m |
| Individual move only | 11 | 11/11 | 9/11 | +46 m |
| Follow only | 9 | 9/9 | 5/9 | −15 m |
| Neither | 10 | 10/10 | 10/10 | +151 m |

The leader went the wrong way in every selected group. With both commands enabled the group often stayed together while losing ground. Without those commands the other five could make better progress and leave the original leader far behind. This explains how recovery can change the **appearance** of a pre-existing failure. These conditional subsets cannot estimate a causal treatment size.

A second failure involved a temporary formation leader. In `keep-cg-3` lane 7 the group leader had already returned. M4 received the old north point one second after the eastward edit. He ended 266 m from the group median, 262 m from his nearest teammate and 282 m from the original leader without a single trial refresh. [All fourteen such followers](follow.md#the-old-waypoint-returns-after-cover) lost ground. The identity of the formation leader at cover entry matters.

## What a replacement means

The [owner](../../../addons/main/lib/owner.sqf) observes whether its command survives. It cannot establish who issued every new command. The local group `CommandChanged` event gives no member identity. It may expose an empty command before the replacement, including on the issuing call stack. The handler checks local living members with an owned STOP. It ignores changes through three frames after bCombat’s own command. On a visible replacement outside that window, it releases the claim and reservation without a return command. Periodic [hand-back checks](../../../addons/main/lib/task.sqf) complement it.

| Observation during a hold | Consequence |
| --- | --- |
| A visible personal Move supersedes the stop | Yield regardless of player, mission or autonomous AI origin. |
| A new Stop visibly replaces it | Preserve that Stop. A replacement with no distinguishable transition cannot be guaranteed. |
| Assignment, firing or an attack layered over STOP | Keep the claim while compatible. An underlying stop can reappear after the attack. |
| Mission edits the group route with the personal STOP intact | No personal replacement need appear. The entry relationship determines how to resume the route. |
| Group changes or a player takes command | Recheck the claim and leadership before release. A replacement can already have ended the claim. |

A compatible tactical action does not automatically displace the cover decision. Conversely, issuer ambiguity gives no authority to recall every detached soldier. The [late launch window](movement.md#a-real-order-can-also-arrive-too-late-for-the-first-check) is earlier in the lifecycle and remains separate from this fix.

## Why follow self on release

Diagnostic archive `cover-release-evidence.zip`, Arma 3 2.22.154089, CBA 3.20.0.261124. The investigation used 141 dedicated VR missions and two replay checks. All 19 result tables regenerated from saved traces. The no-addon controls below model interruption explicitly. The [real cover comparisons](../perceived_evidence.md#how-cover-changes-the-order) used `9ede222` with temporary mission changes. A whole native self-follow COMBAT mission had no motion despite a clean script result. It was retained as an anomaly and replaced by a shuffled run in these summaries.

In the native four-person control, move 250 m north. Detour 7 m sideways at 4 s, stop at 6 s, release at 8 s. Edit east at 7 s or 11 s. Two AWARE and two COMBAT trials per case. Mean displacement below runs from 10 to 32 s. Different edit times leave different amounts of travel before measurement.

| Subject and hand-back | Edit | East | North | Subject still STOP at 32 s |
| --- | --- | ---: | ---: | ---: |
| Original leader, replay | After | −1.8 m | 80.3 m | 0/4 |
| Original leader, follow self | After | 57.8 m | 9.1 m | 0/4 |
| Original leader, follow self | Before | 73.3 m | 3.8 m | 0/4 |
| Acting leader, follow stopped original leader | After | −2.6 m | 0.0 m | 4/4 |
| Acting leader, follow self | After | 29.7 m | 8.0 m | 0/4 |
| Acting leader, replay | After | 4.4 m | 72.6 m | 0/4 |

For the acting case the original leader stopped at 2 s and resumed at 15 s. Following self attached the returning M1 to M2 while the original leader was stopped. Following the original leader left both stopped at the 10 and 14 s checks and M1 still stopped at 32 s. Self-follow by a detached actor could instead erase a legitimate private order. The [shared-route predicate](../../../addons/main/lib/predicates.sqf) therefore needs evidence from before the detour.

Using self as the **anchor at entry** would change when the hold ends. A prior move can resume after the quiet window even with a fresh threat. Ordinary quiet time is 4–6 s, and the default maximum is 15 s for a prior point versus 30 s with an anchor. The fix keeps the saved point for these decisions and carries the group alongside it on the existing claim. Only hand-back changes.

## Cases where the evidence runs out

- In `orders.csv`, measuring travel from 16 to 45 s, an aligned detached leader kept the point with the shared test, averaging 79 m north over the measured interval. Rejoining every coordinate match instead sent it 59 m east. Across detached leader, detached member and solo controls the shared test protected 12/12 aligned orders. The same requirement missed genuine solo edits. A scripted `group move` with no active waypoint also escaped the fix. In all four shared-arm cases the original leader still planned north while the others followed the eastward carrier.
- Removing the active waypoint without a successor need not produce a physical stop. In the four cancellation cases the shared arm still ended with a north plan and averaged 47 m north in the measurement interval. Deletion alone cannot serve as a Stop oracle.
- A private array order to the whole team can look shared. In the [multi-recipient counterexample](../perceived_evidence.md#attempts-to-disprove-the-rule), an edited waypoint pulled the returning leader away from the team. Tracking the successor sometimes saved whole-team orders and waypointless movement. Requiring an exact roster still failed when only the other three, or the other member of a pair, received a new order during the hold. In `twins.csv` the successor variant followed that new north order in all six conflicts. The mission had redirected the returning soldier east. The extra roster state was rejected.
- In the ambiguous shared case, the implemented policy favours a live group waypoint. It makes no universal claim about the origin of an aligned Move. Solo, waypointless and explicit multi-recipient cases remain compatibility limits.

## ATTACK can hide a later order

This is the **deferred** issue. The [native and controlled results](../perceived_evidence.md#attempts-to-disprove-the-rule) distinguish a new westward Move buried under ATTACK from an ordinary edited waypoint. In the native subordinate trials this order survived 23/23 untouched, 0/14 after replay and 0/11 after self-follow. Neither command was safe merely because it freed a buried stop.

- With controlled acting-leader claims the order emerged in 12/12 waiting cases. For ordinary followers, only 10/12 waiting cases qualified under the attack and release checks. In four the new order emerged. Six released toward a distant anchor before that could happen. Two more anchor releases were outside the qualifying set. The acting-leader result cannot justify waiting for every follower.
- With real cover and natural timers, count only ATTACK during a live hold. The new Move emerged in 6/6 waiting cases, 0/7 replay and 0/3 self-follow. Waiting retained the claim about 11 s longer. With no new order, all six waits uncovered a stop and resumed. All seven repeated Stop requests also ended with the stop cleared. The recordings cannot say whether Arma accepted a second identical Stop.
- No saved-point return in the three YELLOW comparisons occurred under ATTACK (0/192). Three of 23 did in RED. The combined successor and waiting treatment logged 35 deferral checks across only six distinct soldiers within missions. Repeated checks are correlated. Its seven splits in twenty groups cannot isolate the effect of waiting.
- A general delay would conflict with [prompt release under attack](../../../tools/test_harness/bcombat_test.VR/tests/test_cover_hold.sqf) and could occupy movement indefinitely. A future investigation needs a discriminator for supersession, a bounded release and separate ordinary-follower, acting-leader and explicit Stop controls. This branch preserves the existing timing.

## Player-led squads

Source review on master `25f808d` and the shared route build `a676d6a`. These conclusions describe admission and release paths. They do not establish what an individual player saw on a live client.

- The [maintenance block](../../../addons/main/lib/maintenance.sqf) excluded player leaders on master. It still excludes them. Neither the recovery routine nor Moving leader refreshes a player's followers. Other movement sources can still act. Using the player's own pace as a signal was raised as a separate possibility and never trialled.
- [Reactive Cover for Player Squads](../../../addons/main/config.sqf) defaults on. The [player order check](../../../addons/main/lib/movement.sqf) admits eligible formation followers and compatible attack or fire commands, subject to the other gates. A visible personal Move or Stop blocks a fresh detour. An ordinary follower has a formation anchor. The human leader never enters this AI path. If a player takes over an AI-led group during an existing shared claim, release falls back to the ordinary safe leader choice where appropriate. The [regression fixture](../../../tools/test_harness/bcombat_test.VR/tests/test_cover_route.sqf) simulates takeover.
- **Unconfirmed setting discrepancy.** Halt Cover for Player Squads defaults off. The [halt helper](../../../addons/main/lib/halt.sqf) and [halt state](../../../addons/main/lib/movement.sqf) support the option, but the only production call to `bcombat_fnc_halt_try` sits inside that AI-led maintenance block on both builds. Enabling the setting may therefore fail to trigger halt cover. A direct helper test bypasses the suspected gate. Check the normal maintenance path with an actual player stationary in COMBAT, the reactive option enabled and a free subordinate. Vary the halt setting and compare with an AI-led control. This observation did not change the setting or player permissions.

## What changed before the edit on the two production builds

The [production YELLOW comparison](../perceived_evidence.md#verification-of-the-shared-route-fix) found 25/32 splits before the fix and 0/32 after. All six soldiers gained at least 10 m toward the edit in 7/32 vs 32/32 groups. An end-of-run improvement could conceal an earlier loss, so the archived `shared-route-results.zip` also measured the last sample **before** withdrawal and the route edit.

| Mean north progress at that sample, 32 teams per build | Moving leader `9ede222` | Shared route `a676d6a` |
| --- | ---: | ---: |
| Original leader | 67.58 m | 72.02 m |
| Other five | 41.58 m | 44.31 m |
| All six | 45.91 m | 48.93 m |
| Within-team median | 45.39 m | 50.90 m |
| Least progress | 27.10 m | 25.81 m |
| Groups flagged for a leader return by that sample | 19 | 15 |

The slowest soldier lost a little ground while the average improved. This is a different window and sample from the straight advance benchmarks, where pooled leader progress was lower on the fix, especially with damage. These four mission pairs cannot establish parity. Retain the [unchanged route and casualty checks](../perceived_evidence.md#verification-of-the-shared-route-fix) alongside the turn test.
