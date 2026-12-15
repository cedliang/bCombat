# Protect orders through the first cover movement

[Cover launch](../decision_roadmap.md#cover-launch) · 15 December 2026 · `codex/cover_launch_revision`

**Held for revision and independent ATTACK review.** The first candidate's verification below predates the [movement authority study](../research/movement_authority.md). Its playtest recommendation is superseded.

## Waypoint revision

### Diagnosis and scope

Origin confirmed v1.26 `9ad144b`, master `8098148`, the held candidate `23b407c` and study `ab65841`. Master and v1.26 share addon tree `133bf193`. The topic merge `28a1fba` retained master's roadmap, guide and tools and matched the candidate's addon tree `2895c13c` and mission files.

Replayed the [shortest challenge](../research/probes/movement_authority/README.md#shortest-replay-of-the-waypoint-failure) in a fresh, clean `ab65841` worktree on Linux 2.22.154089, one worker, default quiet observer. In dedicated missions `0f2ec2cd5d` / `427e2fea27` then `fa69696e45` / `a00e5bfd2f` (release first then reversed), edit, deletion with successor and explicit advancement all reached native issue in the edit frame with the old plan. All six actors per build started east. After another edit, v1.26 took the turn **6/6** (74–84 m west) and the candidate **0/6** (73–81 m north). On a matching team Move, **0/2** vs **2/2** kept the private point. Both kept 2/2 individual points. The candidate already refused both settled edits and turned. These are imposed timing windows, with several cases per mission.

The candidate defers its claim until first issue, correctly leaving new Stops and Moves visible. But `order_intact` still accepts the old planned point when the waypoint has already moved. `leads_waypoint_move` then reads the new objective. The task saves the old point as private and eventually issues `doMove` there. Taking the return decision earlier loses the team case. Unconditional follow, replay and an issuer inferred from events or follower counts have [counterexamples](../research/movement_authority.md#same-point-different-obligations). A fixed wait costs responsiveness and has no reliable end condition.

### Proposed change and falsification

1. Before any gameplay edit, add failing VR coverage of the actual first issue and second turn on the held source, including the opposite obligation and untouched groups. Preserve the scheduled boundary in comparisons. Pin the precise frame inside the existing unscheduled entry for deterministic regression tests.
2. Extract the shared waypoint read and match without changing permissions or the existing return rule. Keep the separate formation refresh tolerance. At cover admission after preemption cleanup, capture the relationship beside the order and prior STOP in the task arguments. Use only a local unit and group, AI-led MOVE, both formation parents self, LEADER PLANNED and no owned STOP. An absent active MOVE is a genuine non-match. A follower, an unplanned command or a previous hold supplies no comparable observation.
3. In the existing final check, after ordinary order and destination checks, decline only if that same eligible plan (identical XY) gained or lost a match to the current MOVE (distance strictly below 0.1 m). Require group locality as well as unit locality when committing. Preserve the follower-count rule solely for return. Explain a refusal in the owner log. Do this before the first claim, override, ordinary `doMove`, ATTACK `moveTo`, first stride or native fallback. Use normal pending cleanup with no new commands. No unit history, new controller, change to scoring, hop geometry, travel, release or recovery.
4. Reject a design that starts over an observable conflict, fails a later turn or private point protected by abstaining, suppresses a valid unedited move, changes release merely for index/radius, steps around a lock or leaks a claim, reservation, stance or override. Check the actual first method and displacement, final commands and both parents for each member. Include solo, isolated and acting leaders, sibling and team orders, advancement, deletion, type, refresh, formation changes, player restrictions, holds, preemption, cancellation and transfer. Separate a forward hop from a cross-stride walk. Keep changes before admission, equal new orders and hidden obligations visible as limits.
5. Count lost starts, arrivals and refusals with no observable advantage against the held candidate. Run a genuine subsequent incoming reaction after a dispatch veto against an untouched control, including a fresh post-expiry comparison. The [shared timestamp](../research/movement_authority.md#through-the-real-dispatcher) is a separate ownership decision. Leave all writes intact. Run all three tiers, ten fresh focused repeats, controlled comparisons with same-build checks and the full A/B against master. Review coverage and variation with the [analyzer](../../tools/benchmark_analysis.md#standard-behaviour-review). Keep uninterrupted ATTACK attribution with the parallel investigator.

### Regression before the change

The quiet replay's two extra disposable checks ran as `0dc83e2c19` (walk) and `d423d3ab68` (forward). All six missions and the rejection checks passed the study audit. Both arms of the walk panel reached the original comparison with matching flags in 13/14 pairs. Agreement with the untouched direction and roster improved from 5 to 12 of 14 overall, at a cost of eight starts. In the forward panel it improved from 10 to 12 of 14, with 12 comparable pairs. Every actual start in that panel was a hop. The injected rule in those two probes is the older, wider check. Equal team orders and sibling splits still escaped. The separate HC replay `5ae8a13d00`, `703886c044`, `1174914e9e`, `70c102aa41` passed the audit and also gave 6/6 vs 0/6. Another session's A/B overlapped this HC batch.

The [new VR test](../../tools/test_harness/bcombat_test.VR/tests/test_cover_launch_waypoints.sqf) edits both groups on entry to the final unscheduled check. Only one group receives a fixed spot via real dispatch. The [shared fixture](../../tools/test_harness/bcombat_test.VR/tests/cover_waypoint_helpers.sqf) observes native travel and the first animated stride independently. It compares the intended later plan, over 10 m physical progress after the second edit and each member's final command and two formation parents. Refusals must be clean before reservation expiry. The [benchmark](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_waypoint.sqf) instead edits on return from the scheduled probe, or independently on the next frame.

With the held PBO `264bf29b…3230`, dedicated pilot `0bc3f9c7` and both copies of `f6eea2c7` (also [on HC](../../tools/test_harness/bcombat_test.VR/tests/test_hc_cover_launch.sqf)) failed as intended with no script errors. In each 27-pair panel the 14 alignment changes all started, ten actors missed their later objective and an eleventh kept the team point but split the group. Both interrupted forward hops started then aborted. The private point matched either way. All eleven clear controls started and took the later turn. The settled and out-of-area HOLD cases already yielded. With two extra cases in `b4f49f21`, the 5 cm edit retained the route but the 15 cm edit replayed the old point.

### A counterexample with no waypoint edit during launch

The first experiment fixed the same-frame loss. But in `ab1-1aa080fea7b2` (master vs `4453f6d`) **stopping every other member while the leader's launch was pending** still lost the later waypoint turn. The release rejoined and turned. Both the held candidate and the revision instead replayed the point in all eight copies apiece in `ab1-182e853609ef` and `ab1-c595165d55ae`. This is also visible in the [exploratory comparison](../research/movement_authority.md#test-of-a-narrow-veto). The command, two parents, plan and waypoint still agreed. The return decision changed when the last follower left. The team can also receive a new order at the very same point without any such change. Both builds miss that one.

In a direct repeat (`ab1-0e800f1aa4bf`, master vs `1b5a9fc`, 4 × 7 role cases per build), all four release leaders rejoined and turned. All four revised leaders replayed the point. Both builds missed the equal new team order 4/4. No exclusions. The revised build matched all 20 other role cases, including the entire roster.

Test the smallest extension on the same eligible nonzero point. Keep alignment first, including for solo leaders. When both reads match the waypoint, compare only whether the **existing** return rule would choose a shared route. If that decision has changed, decline this pending request and log a separate reason. Do not store the old decision for use on release. An individual Move to the same point can detach the same followers and need exactly the opposite return. Neither a sibling order in itself, a change of follower count that leaves other followers attached, nor either stable state should prevent a launch.

Before changing the addon again, challenge both directions on the current build. Stop all the followers of a route or a team Move. Reattach followers to a route or personal Move. Try an equal new personal Move and an unaligned point. Check that the intended change actually happened between admission and final issue. Include the practical case of a two-person group whose other member takes cover. Measure travel, later obedience, whole-group agreement, actual screening lost and unwanted refusals. Retain a direction only if it prevents a demonstrated loss, preserving ordinary launches and cleanup. Keep this a single-task check. No new restriction on subsequent admissions.

## Original candidate at 23b407c

### Decision

A soldier accepts cover to the east. The mission orders him west or stops him while the route is being checked. Yield before the first step. If the original order still permits cover, launch promptly and preserve the usual return to formation, personal Move or shared route.

This is an execution guard. Keep the choice of cover, formation veto, hop geometry, speed, braking, later legs, recovery and release policy. Leave follower waits and orders hidden by ATTACK to their separate investigations.

### Reproduction on v1.26

The [original test](../../tools/test_harness/bcombat_test.VR/tests/test_cover_launch.sqf) passed on Linux dedicated Arma 3 2.22.154089. It intervenes before the task starts. The extension gives a real mission command as the scheduled `hop_probe` returns, after validation but before travel. It leaves the plan unchanged and adds no sleep. Incoming fire permits an 8 m opening hop toward the 19 m spot. For fallback, the mission caps speed at 1.5 m/s just after a valid 8 m probe.

Three fresh missions ran the extension with the unchanged addon. All 27 interrupted launches issued stale movement. All 15 controls used the expected first method and travelled east. Distances below are peak eastward displacement during up to ten seconds.

| Case | Mission Move 50 m west | Mission Stop |
| --- | --- | --- |
| Ordinary 19 m | 19.0–19.2 m east | 17.9–19.3 m east |
| Whole 8 m hop | One went 8.1 m east before turning west. Two went west directly. | 8.1 m east |
| Partial hop then walk | All three went west despite starting a hop. | 18.4–19.0 m east |
| Rejected hop, native fallback | 6.4–6.6 m east | 6.6–6.7 m east |
| Replace a planned personal Move north | Command still MOVE, changed non-formation plan visible. 17.9–18.8 m east and holding STOP. | Untested |

**Natural scheduling check.** A disposable mission queued 96 spaced solo requests together, cycling ordinary, whole and partial travel and alternating Move and Stop. An external per-frame observer acted only on a live claim with no issued movement, hop or travel log yet. No addon hooks or forced yields. One pilot caught a stale hop that went west. In ten more missions all eight observed gaps led to stale hops. One whole hop went 7.7 m east under MOVE. A whole and a partial hop went 7.7 and 18.9 m east under STOP. Five went west without measurable eastward travel. Ordinary-only batches caught no gaps in ten missions of 96 and five of 240. As in the [earlier investigation](perceived_evidence/movement.md#a-real-order-can-also-arrive-too-late-for-the-first-check), actors shared each mission's timing. These conditional results cannot estimate frequency in play.

### Execution and cleanup

1. After preemption, [task_set](../../addons/main/lib/task.sqf) keeps the halt epoch in slot 3 and stores an order snapshot and prior STOP ownership in slots 4 and 5 for every cover trigger. The pending task owns the requested position, reservation and any startup stance. An old hold keeps its order watcher. Claiming movement now would let `can_reposition` excuse a foreign STOP and `can_move_to_cover` bypass player orders.
2. `cover_launch` checks the captured task handle, locality, AI eligibility, destination, player orders and the original group, leader and command. The [order comparison](../../addons/main/lib/movement.sqf) permits formation updates but rejects a changed non-formation MOVE point or plan mode. Contact also requires formation and current evidence. An already held STOP needs continuous ownership. A pending STOP still showing the old MOVE vetoes the launch without discarding the watcher's grace period.
3. Check once at startup and again **in the same unscheduled execution as the first movement**. On success, take the [movement claim](../command_ownership.md#21-inside-the-task-registry) and travel overrides. The task and hop handoff share the accepted anchor and prior Move. Native travel calls `cover_travel` for `doMove` or ATTACK's `moveTo`. A whole or opening hop calls the guard inside [hop_start](../../addons/main/lib/hop.sqf) after its eligibility checks and before its first stride. Route probes stay scheduled. A plan that goes stale again at handoff counts as a refusal. A refusal allows a newly checked native fallback. A hop that ended before the caller resumed still counts as started.
4. A veto releases this reservation and stance through task cleanup. It bypasses failed arrival and rejoin, so neither `doStop` nor a hand-back overwrites the new order. [owner.sqf](../../addons/main/lib/owner.sqf) drops a superseded claim and restores a surviving hold's trigger, halt epoch and contact group. A cancelled or remote script yields to the task and locality handlers. The old owner also drops its travel stance tag without changing the remote unit.

### Verification

The failing regression is `5681af2`. Gameplay is `fdf340a` plus `e3b9bf5`. The [extended VR checks](../../tools/test_harness/bcombat_test.VR/tests/test_cover_launch.sqf) in `b7d895e` cover late PATH, MOVE and COVER locks, zero speed, cancellation, a replacement task with only a position request, a new Move during the scheduled re-probe, interruption just after a successful start and an existing halt STOP under a lock or replacement order.

The first [HC transfer](../../tools/test_harness/bcombat_test.VR/tests/test_hc_locality.sqf) left the old owner's startup stance tag behind. Cleanup now drops that tag. The first immediate Move on HC1 also failed to progress 3 m. The test now waits for both group and unit ownership and four frames, then gives the subject and an untouched control matching orders. Both progressed 3.5 m west in the first recheck. Ten fresh HC and launch repeats passed together on `fdf340a`. Movement immediately during transfer remains unverified.

The first full run passed 65 of 67 tests, including HC, with zero script errors. Two corrections followed. Both fixtures and the launch checks then passed together in three fresh missions.

- [test_contact_cover_hold](../../tools/test_harness/bcombat_test.VR/tests/test_contact_cover_hold.sqf) models an accepted voluntary arrival using the same STOP. Rolling back every `cover_begin` undid that acceptance. Only a pending task admitted from an owned STOP now saves the previous release rules.
- [test_task_invariants](../../tools/test_harness/bcombat_test.VR/tests/test_task_invariants.sqf) Lead7 dispatched cover on the first visible MOVE. A disposable dedicated probe saw `[0,0,1e+09]` and `DoNotPlan` change to `[0,0,0]` and `LEADER PLANNED` at startup twice. A separate Move to `[7470,5000,0]` followed the same sequence. The guard yielded in all three. A fresh personal Move settling at that point can therefore cost a cover opportunity. The fixture now asserts the intended planned zero before dispatch, then still requires a claim, an empty return point and a valid squad anchor.

**Ten fresh dedicated missions on the corrected build** (`--no-build -k test_cover_launch --repeat 10 --timeout 500`) had zero stale starts in 90 interrupted cases. All 50 Moves ended 5.0–21.9 m west with at most 0.2 m eastward excursion at log precision. All 40 Stops held. All 50 controls used the expected method and went 6.0–19.3 m east. Every lock, hold, replacement and cleanup check passed.

**Final checks.** HEMTT check and build and the harness self-test passed. Fresh `--hc -j auto` passed all 67 tests across eight shards, including HC locality, route edits, formation, halt, contact, ATTACK and hop coverage. No skips, script errors or script warnings. The RPT includes stock animation loop warnings and the harness-excluded pre-mission Linux `a3_characters_f` message.

The [controlled A/B](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_launch.sqf) ran three fresh server pairs against `9ad144b`, eight seconds per scenario. Each pair exercised ordinary, whole, partial and capped fallback travel. A Move needed over 3 m westward progress, a Stop needed STOP within 1 m, and neither allowed a 1 m eastward excursion. Uninterrupted controls needed over 3 m east. On both builds the median time from request to the first travel log was 33 ms, with means of 44 and 47 ms. Actual animation onset needs observation in play.

| Result | v1.26 | Trial |
| --- | ---: | ---: |
| Stale cover starts | 24/24 | 0/24 |
| Mission Moves obeyed physically | 6/12 | 12/12 |
| Mission Stops obeyed physically | 0/12 | 12/12 |
| Uninterrupted controls moved | 12/12 | 12/12 |

The full A/B (`ab --base master --head . -j 26`) passed all 26 fresh servers, 23 benchmarks, 121 scenarios and 790 rows. Stale starts fell from 8/8 to 0/8. All four controls moved on both builds, with mean travel log delays of 41 and 42 ms. Both builds resumed all eight edited routes without replaying the old point or ending in STOP. Live ATTACK travel and arrival results varied in both directions over two trials per scenario. These small samples cannot establish a general change in combat outcomes.

Two timing differences in that run reversed in four more repeats (`--scenario sharp_turn,halt_then_move --repeat 4`). Time below 1 m/s on sharp native turns rose from 0.41 to 0.80 s in the full run and fell from 0.65 to 0.58 s on repeat. All 12 repeat turns per build arrived and stayed in the area. Time until all three followers moved 3 m after a halt rose from 2.33 to 2.82 s, then fell from 2.52 to 2.29 s across 16 groups per build. No consistent slowdown appeared.

### Playtest

Human play is outstanding. In SP and hosted MP, give a player-led soldier a Move across the intended cover route or a Stop just as they turn for cover. Repeat with Direct Cover Hops on and off. Watch for a step toward the abandoned spot, a stuck stance or a delayed response. Keep an uninterrupted control moving to cover each time.

On dedicated and HC, use Zeus to change a squad's waypoint during the hold. Check that the leader rejoins the edited route and the squad stays together. Try a temporary PATH lock during a second request from a halt and verify that the original hold still releases when the squad moves. Check JIP posture and movement.

Enable debug levels `70` (owner) and `30` (hops) on the AI owner. For an order visible before the first command, look for `requested` then `abandoned` without an intervening `moving` or hop start. Record the command, destination, group, timing and first few metres. An order that arrives during a live hop exercises the separate in-flight checks.

The guard uses only visible engine state. Indistinguishable replacement orders, the existing STOP watcher's grace frames and movement hidden by ATTACK remain limits. No change to standalone hops, final snaps, later handoffs or movement recovery.
