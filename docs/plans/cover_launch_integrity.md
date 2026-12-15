# Protect orders through the first cover movement

[Cover launch](../decision_roadmap.md#cover-launch) · 15 December 2026 · Base v1.26 `9ad144b` · `codex/cover_launch_integrity`

## Decision

A soldier accepts cover to the east. The mission orders him west or stops him while the route is being checked. Yield before the first step. If the original order still permits cover, launch promptly and preserve the usual return to formation, personal Move or shared route.

This is an execution guard. Keep the choice of cover, formation veto, hop geometry, speed, braking, later legs, recovery and release policy. Leave follower waits and orders hidden by ATTACK to their separate investigations.

## Reproduction on v1.26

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

## Execution and cleanup

1. After preemption, [task_set](../../addons/main/lib/task.sqf) keeps the halt epoch in slot 3 and stores an order snapshot and prior STOP ownership in slots 4 and 5 for every cover trigger. The pending task owns the requested position, reservation and any startup stance. An old hold keeps its order watcher. Claiming movement now would let `can_reposition` excuse a foreign STOP and `can_move_to_cover` bypass player orders.
2. `cover_launch` checks the captured task handle, locality, AI eligibility, destination, player orders and the original group, leader and command. The [order comparison](../../addons/main/lib/movement.sqf) permits formation updates but rejects a changed non-formation MOVE point or plan mode. Contact also requires formation and current evidence. An already held STOP needs continuous ownership. A pending STOP still showing the old MOVE vetoes the launch without discarding the watcher's grace period.
3. Check once at startup and again **in the same unscheduled execution as the first movement**. On success, take the [movement claim](../command_ownership.md#21-inside-the-task-registry) and travel overrides. The task and hop handoff share the accepted anchor and prior Move. Native travel calls `cover_travel` for `doMove` or ATTACK's `moveTo`. A whole or opening hop calls the guard inside [hop_start](../../addons/main/lib/hop.sqf) after its eligibility checks and before its first stride. Route probes stay scheduled. A plan that goes stale again at handoff counts as a refusal. A refusal allows a newly checked native fallback. A hop that ended before the caller resumed still counts as started.
4. A veto releases this reservation and stance through task cleanup. It bypasses failed arrival and rejoin, so neither `doStop` nor a hand-back overwrites the new order. [owner.sqf](../../addons/main/lib/owner.sqf) drops a superseded claim and restores a surviving hold's trigger, halt epoch and contact group. A cancelled or remote script yields to the task and locality handlers. The old owner also drops its travel stance tag without changing the remote unit.

## Verification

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

## Playtest

Human play is outstanding. In SP and hosted MP, give a player-led soldier a Move across the intended cover route or a Stop just as they turn for cover. Repeat with Direct Cover Hops on and off. Watch for a step toward the abandoned spot, a stuck stance or a delayed response. Keep an uninterrupted control moving to cover each time.

On dedicated and HC, use Zeus to change a squad's waypoint during the hold. Check that the leader rejoins the edited route and the squad stays together. Try a temporary PATH lock during a second request from a halt and verify that the original hold still releases when the squad moves. Check JIP posture and movement.

Enable debug levels `70` (owner) and `30` (hops) on the AI owner. For an order visible before the first command, look for `requested` then `abandoned` without an intervening `moving` or hop start. Record the command, destination, group, timing and first few metres. An order that arrives during a live hop exercises the separate in-flight checks.

The guard uses only visible engine state. Indistinguishable replacement orders, the existing STOP watcher's grace frames and movement hidden by ATTACK remain limits. No change to standalone hops, final snaps, later handoffs or movement recovery.
