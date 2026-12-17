# Why did the soldier leave?

[Coordinator desk](README.md) · 18 December 2026 · [Participation evidence](cover_participation.md) · [Decision model](../decision_roadmap.md#1-decision-model)

**Play observation.** In larger fights the maintainer sees one set of soldiers leave shelter as incoming fire shifts away, draw fire and return to cover while others leave. Slower movement is welcome when it buys sustained, useful participation from shelter. A quiet soldier can be observing or recovering. A long blind wait can waste the same opportunity. The observation motivates a check of individual decisions. It does not establish that suppression decay caused the exchange.

**Maintainer direction.** The ongoing usefulness of a position belongs in the common decision. In AI-led groups without an active waypoint, the maintainer accepts more freedom to stay away from the native formation slot when doing so helps the soldier contribute. Preserve mission and player authority. In the longer term, considering cover should be routine throughout combat, including quiet intervals. That need not entail owning a STOP continuously or searching for destinations on every tick. See [formation and orders](../decision_roadmap.md#formation-and-orders).

## Accepted combined build

The maintainer accepted the [combined playtest](../plans/using_cover.md#combined-playtest-and-integration) on 18 December. Use merge `aa68412` for the next comparison. Release is deferred. The change preserves a working opening at a free halt. The cycling observation above concerns many soldiers who were already holding cover without a useful view. That remains the next decision.

- **Keep the controls separate.** A long timeout walk caught early loss of movement ownership. Short ordinary walks caught a second failure at arrival even after the first fix. A soldier can lose permission to stop or replay the step and still be eligible to look or fire as the last stride ends. Retain the [arrival, replacement and sibling controls](../plans/peek_ownership.md#coordinator-verification-of-short-arrivals) in posture work. Watch for missed looks when Arma clears the destination too early to identify the step.
- **Keep the movement costs visible.** If every recently rejoined follower gets a separate Move, a leader may preserve an old point. A personal Move can delay a later waypoint. Check actual gain as well as the plan. Keep [native ATTACK travel](cover_launch.md#uninterrupted-attack-travel) separate from deciding how to serve that objective from shelter. The K1 timeout, K2 travel after interruption and G8 angled-hop refusal have earlier examples. Reopen on a reproducible change in behaviour.
- **Evidence.** The [archived comparison](../benchmarks/peek_arrival/index.json) travels with Git. On this host `tmp/peek_arrival_review/` preserves the original failure. `tmp/cover_evaluation_f913181/` holds the accepted PBO, checksums, independent replays and full report. `tmp/arrival_review_final/` in the evaluation worktree holds the additional diagnostic scripts. Keep the earlier `tmp/three_cover_checks/` and `tmp/cover_evaluation_4caed1e/` builds distinct.

## The decision after v1.27.1

**Preserve a working opening first. Handle blind holds separately.** Use [one plan](../plans/using_cover.md) across P4a, P5a, renewed danger and release. Slower travel is welcome when it buys recovery or participation. The [squad study](../research/cover_departures.md) reproduced the cycle with the 80 m limit in force. No absolute-distance exit in 592 holds. Of 40 free-group departures that drew further pressure before another claim, 39 followed holds with neither corroborated sight nor an impact-linked shot. The maintainer's observation stands. The simple explanation that soldiers leave because pressure alone fell does not account for the recorded decisions.

The [separate stance check](../research/probes/cover_departures/exit/README.md) makes the time of the question important. By threat loss, no standard engagement posture to the current perceived focus was found. Look earlier, inspect whether landing deeper than intended lost the opening and compare a different position with returning. Treat time spent blind as a cost only while there was a useful opportunity and no need to recover. Do not give blanket credit for a STOP or a fixed delay.

The maintainer wants **ATTACK to describe the objective** and the individual soldier to choose how to pursue it. The [overlap sample](../research/cover_departures.md#attack-is-an-objective) points to checking new incoming choices and physical movement under an owned STOP before changing release timing. Command, assignment and perception can all disagree. An attack can serve its purpose from cover, and an ATTACK can hide a newer order. Preserve the attack while legitimate, take no new ownership on that evidence and check what becomes visible after withdrawal.

**Separate mission issue.** A planned point on a self-led soldier can be a scripted group move, a private assignment or our own old investigation. [Reissuing the point](../research/probes/group_turn/README.md) alone can cost the next turn. Do not solve that by always following self. Inspect the original local issue first. Scout expiry ends a resource reservation, without withdrawing the underlying command. The [integrated search comparison](../plans/voluntary_move_ownership.md) includes the same order without any detour. Retain that control when extending movement ownership.

**Before release.** Repeat the [integration checks](../plans/using_cover.md#combined-playtest-and-integration), including the HC fire-bearing tolerance and K3 Halt request under native ATTACK. Both passed three focused runs after separate full-suite failures. Keep the original assertions. The integration logs are under `tmp/integrate_halt_movement_3569325/` in the main checkout.

### Evidence in the main checkout

- `tmp/cover_departures/index.html` has the squad timelines. In `a17c02bb861a-10` inspect soldier 0's investigation and repeated returns, then soldier 8 at 41 s for a useful release. In `a17c02bb861a-13` select soldier 3 at 22 s for two threat directions. In `a735ef35b133-5` follow soldier 5 through the hidden private order at 62 s and withdrawal at 78 s.
- `tmp/position_value/results/index.html` has the control pairs. Start with Working edge, rotation 1, First Halt result. Check rotation 8 for the contrary outcome. Compare Opposed AUTO and the low barrier. At the shutter, contrast rotations 1 and 2 after reopening at 34.5 s. [The read](../research/position_value.md) uses information available to the soldier. Physical outcomes use independent truth.
- `tmp/cover_synthesis/` holds the coordinator's [native turn](../research/probes/group_turn/README.md) logs in `native/final/`, extra hold reads in `exit_runs/` and verification. Keep the main panels separate from the controls and pilots. The timelines are local HTML. Both passed scripted interaction checks with a simulated DOM. Browser rendering and player interpretation remain open.

## Three different choices

- At a free halt, [Halt Cover](../../addons/main/lib/halt.sqf) can now decline a second trip from a demonstrated working opening. It skips an existing hold. Staying here means declining the trip. Arma still controls the soldier.
- During a hold, [task cleanup](../../addons/main/lib/task.sqf) and [maintenance](../../addons/main/lib/maintenance.sqf) can call `task_rejoin`. The latter can release movement before the next initiative opportunity. Declining to release a valid hold preserves an existing STOP. The exit checks already consider suppression, threat freshness, the leader, orders and time. They do not compare the value of continued observation or action here with the alternatives. A native ATTACK can coexist with the owned STOP.
- Another [incoming reaction](../../addons/main/lib/suppression.sqf) can replace a hold directly. The [Stay offer](../../addons/main/lib/utility.sqf) depends on a close protection probe. Press can also leave the soldier where they are. After hand-back, an ordinary Stay win does not cancel an existing movement order. The opt-in Contact walk has its own conversion to a hold.

## What the old patrols show

Exploratory recount of the CEH prototype `209dfd3`, before the production port. Use the [policy archive](../research/probes/cover_policy/README.md#offline-first). Select `control=0`, `build=CEH` in `tables/contact_missions.csv` for the three scenes below. Each has 16 missions with four six-person patrols per mission. A single stationary opponent per patrol, damage off and a scripted withdrawal after 35 s limit transfer to a larger fight. These were moving patrols with a route. The results cannot estimate frequency on v1.27 or identify whether an opponent switched targets.

For each member take the first cover `holding` event before `lull`. Classify by the first subsequent cover `released`, new `claim` or `lull` in journal order. Count each assignment once. The last column ends observation when the opponent is removed. A hold is an ownership event. Actual protection and departure require separate observations.

| Scene | Assigned | Reached hold | Released first | New claim first | Still open at withdrawal |
| --- | ---: | ---: | ---: | ---: | ---: |
| VR column | 384 | 114 | 83 | 3 | 28 |
| Altis streetsA | 384 | 145 | 61 | 13 | 71 |
| Altis streetsB | 384 | 168 | 76 | 12 | 80 |
| Total | 1,152 | 427 | 220 | 28 | 179 |

Of 220 releases, 88 were `anchor too far` (46 at the same logged time as holding), 74 `order resumed`, 24 `max hold reached`, 21 `threat lost`, six `covered`, five `squad moving` and two `leader moved off`. A longer quiet period alone cannot address the immediate cohesion releases. Do not count all these reasons as discretionary or all departures as mistakes.

All 28 new claims before release followed an incoming-fire choice. Only one listed Stay. Eleven had a primary-weapon event under the old STOP within the preceding second. An opening may have become dangerous. A shot alone establishes neither a useful effect nor that shelter survived.

After 16 of the 220 releases, an incoming-fire comparison selected Stay within one second, before a new claim or withdrawal. Fifteen showed MOVE at that choice and one ATTACK. Ten displaced over 3 m from the choice position before a new claim or withdrawal. The one-second cut is descriptive. At three seconds there were 18 such choices and 11 displacements. These are comparison winners and sampled positions, with no inference that cancelling a valid order would have been permissible.

**One example.** In `ab1-6ead562ac5b7/base-s4.log`, streetsB, trial 3, member 1, the last primary event under the STOP was at 24.583 s. At 24.651 s the hold hit its cap and the owner issued `doMove` to the prior point. At 25.446 s incoming fire produced Stay while MOVE stood. The soldier later moved about 8.6 m. To investigate the value of retaining a position, look before the hand-back.

**Recount.** Join on run, side, worker, scenario, trial and member. Use [the reader](../research/probes/cover_policy/audit.py) on the original worker logs to include samples and shots omitted from `events.csv`. For replacement claims match the preceding request to its choice at the same timestamp. For displacement compare the soldier's XY in the Stay choice roster with subsequent sample XY. The selected logs and index matched the archive checksums. Build manifests matched CEH. First transitions agreed with a second count from `events.csv`. Lanes share a mission and observation after late events is short.

## Distance at the start of a detour

In all 46 immediate cases the first hold and the distance release occurred in the **same frame**. The maintainer has seen the abrupt departure in play and found it unconvincing. The archive shows an ownership transition. Check the soldier's subsequent physical movement separately.

The [distance check](../../addons/main/lib/task.sqf) used 25 m in this prototype and in v1.27. It measures distance to the movement anchor, which can be another follower. It is distinct from the formation slot used for scoring, the radius of an ordinary Halt search and the change in separation since arrival used by `cover_exit_reason`. Changing the slot weight alone leaves this release in place.

For the 46, take the last [claim record](../research/probes/cover_return/return_watch.sqf) preceding the first hold. Use the saved anchor's index in the roster, the member's XY and the proposed destination. Measure both distances to the anchor's **then-current position**. Use the logged frame numbers to pair hold and release.

| At movement claim | Goal within 25 m | Goal beyond 25 m |
| --- | ---: | ---: |
| Member within 25 m | 3 | 13 |
| Member beyond 25 m | 1 | 29 |

Thirty members were already beyond 25 m. In 42 cases even a perfect landing at the chosen destination would be beyond 25 m **if the anchor stayed still**. Among all 266 first holds with a different patrol member as anchor, 83 goals were that far away at claim time. Only 42 of the 83 produced an immediate distance release. The anchor can move, the landing can differ and the detour can buy useful shelter on the way. A blanket rejection at search time could discard useful opportunities. The benefit of changing the distance limit on a route remains unproven.

All three scenes had assigned MOVE waypoints. Use them to explain what to measure. They cannot tell us how often a waypoint-free soldier would benefit from a longer hold. For an immediate release, check whether the gap existed before launch, grew during travel, came from the selected goal or followed a change of anchor. For a later release, check whether the position was still productive when the obligation changed.

## What changed in v1.27.1

The [hotfix](../plans/cover_cohesion.md) raises the shared limit to 80 m. This also affects routed and player-led groups. A stable gap at arrival and a leader pulling away afterwards still have different consequences. The cover search radius, scoring and release checks for changes after arrival are unchanged.

For each of the 46 immediate releases above, take the nearest position sample for the soldier and the recorded anchor at or before release, then repeat at or after release. All samples were within 0.664 s. In 44 cases both horizontal distances were below 80 m. In two both exceeded it. The median of the larger distances was 40.6 m. These samples describe the scale of the gaps. Other release reasons, changed movement and the value of the position prevent counting 44 saved holds.
