# Legacy movement recovery

[Research queue](README.md) · Started 2026-12-13 · v1.25 at `527e4d9` · Supports [mission compatibility](../decision_roadmap.md#4-supporting-work)

## Question and scope

Does `bcombat_fnc_unstuck_unit` restore a stalled move, cancel a legitimate pause or replace a good order? The product decision is whether to trial tighter recovery eligibility. The frequency of opportunities in real missions needs a separate sample.

A helper that touches only already finished plans is redundant here. A retry might restart a blocked walk. Conversely, a fresh command at zero velocity could still have a stale plan, leading to a follow or retry against the wrong destination. Waypoints might reassert a plan even when a scripted order would be lost.

## Prior evidence and comparison

- [Maintenance](../../addons/main/lib/maintenance.sqf) tests exact rest at an instant, formation leadership, permission, suppression, owner availability, command and target conditions. For an eligible plan over 25 m and below 100 km it can follow an earlier group member or reissue its own expected position. For a short plan it can hand back if ready or under 5 m. [The hand-back target](../../addons/main/lib/task.sqf) can be the soldier itself.
- [Earlier evidence](../checkpoint_roadmap_2026_12.md#c5-retire-legacy-movement-hacks----s--high) and [Lead2f](../../tools/test_harness/bcombat_test.VR/tests/test_task_invariants.sqf) motivate a control with a real cover release. Maintenance skips just that tick for the released soldier. Check the following visits too.
- [Ordered movement scenarios](../../tools/test_harness/bcombat_test.VR/bench/bench_evasive_cover.sqf) and [movement probes](movement_semantics.md) motivate measuring both closest approach and final distance, plan changes and actual displacement. A label alone cannot establish completion.

Observe the scheduled release helper first. Measure visits, command edges and movement in separate lanes for rest, guarded pauses, open plans, enclosed goals, a real hand-back and commands deliberately near a tick. Check actual phase and branch coverage. Then repeat with a command-site trace, the original code and a mission-only bypass in fresh processes. Keep the scheduled tick, orders, other recovery and settings intact. Restore all bindings at cleanup. Repeat informative contrasts and challenge them with timing, site and instrumentation controls. Stop when a useful recovery, harmful interruption or lack of coverage is established. Leave behaviour changes to a separate trial.

## Reproduction

Use the [isolated runner](probes/README.md) and a new empty log directory. Same [host and startup messages](event_delivery.md#host-change-after-the-command-experiments) as the later event probes. Arma 3 Stable 2.22.154089 Linux x64, CBA 3.20.0.261124 and release 1.25, normal settings, Regular VR at noon. Dedicated server only, local owner 2. No players or HC. Remove the extra VR unit. All lanes start with one initialized west soldier, leader of a separate COMBAT BLUE group, no opponents, 160 m or more between starts.

```sh
p=docs/research/probes
d=$(mktemp -d)
for arm in observe trace bypass plain; do
  for layout in 1 2; do
    python3 "$p/run.py" unstuck --case "$arm" --cycles "$layout" --window 38 --timeout 150 --log "$d/$arm-$layout.rpt" || break 2
  done
done
python3 "$p/records.py" "$d"/*.rpt
python3 "$p/unstuck/summarize.py" "$d"/*.rpt > "$d/orders.csv"
```

- Each command starts a fresh process. Here `--cycles` selects layout. One faces east, two reverses creation order, sites and heading. Each lane is a within-mission contrast. Repeated ticks are exposures. Do not count them as independent replicates.
- [Scene](probes/unstuck/probe.sqf) uses the real scheduled 3 s maintenance loop. A tick wrapper marks its beginning and end and dispatches the `edge` orders immediately before the second call. Scheduled SQF may span frames. Use observed dispatch-to-visit age. The other orders run in the mission script about 0.45 s after the preceding tick or nominally 80 ms before the next one (`ahead`).
- `observe` logs entry and exit around the original helper. `trace` additionally records command sites from the [pinned helper body](probes/unstuck/instrument.py), checking the source hash and that deleting four inserts recovers the original body. `bypass` keeps the same entry and exit observations and skips only the helper. `plain` leaves its binding untouched. All settings, other maintenance actions and cleanup are common. Verify restoration of both functions.
- Each frame check command, readiness, expected mode, owner hold and exact rest. Store their changes plus samples every 0.2 simulation seconds, both sides of dispatch, group `CommandChanged` and the end state. Buffer rows until cleanup. Distances to the original goal use XY throughout. The helper's distance to the engine point uses 3D. Its no-plan reading can be 1e9 m. Treat that as a sentinel. Report first sampled approach under 1.5 m and final distance separately. Delay is from dispatch, subject to sampling interval.
- [Reader](probes/unstuck/summarize.py) checks build ref, lane setup, observed orders, cadence, visits, release path and cleanup. Blank entries indicate unmeasured fields or no observed crossing. Command labels are group event payloads. A `MOVE` can arrive after the actor has already switched to `JOIN`. Use entry, issue site, exit and path together. The engine offers no count of internal pathfinding work here. Plan resets and orders are observable proxies.

## Observations at the tick boundary

Eight clean missions from checkout `03b3f18` plus the accompanying fixture, one per arm per direction. First run observed the original before any bypass. Removed a redundant nonempty-buffer check at cleanup before the other seven. 14 ticks each including warm-up, 38 s after the boundary. Both `plain` missions agreed with the four enabled instrumented runs on which orders reached the goal.

| Original request | Reached with helper | Reached bypassed | First approach in seconds, enabled / bypassed |
| --- | --- | --- | --- |
| 32 m scripted, dispatched at tick start | 0/6 | 2/2 | None / 13.44–14.05 |
| 3.8 m scripted, dispatched at tick start | 0/6 | 2/2 | None / 2.70–2.73 |
| 32 m waypoint, activated at tick start | 6/6 | 2/2 | 12.04–15.07 / 13.21–14.14 |
| 32 m scripted, nominally 80 ms earlier | 6/6 | 2/2 | 12.90–14.29 / 13.54–14.58 |
| 3.8 / 16 / 42 m scripted, away from tick | 6/6 each | 2/2 each | For 42 m, 13.96–17.34 / 14.84–15.94 |
| 30 m with intervening cover task | 6/6 | 2/2 | 21.68–25.43 / 21.53–22.61 |
| 14 / 42 m, goal enclosed by concrete walls | 0/6 each | 0/2 each | Final distance 5.21–6.10 m / 5.30–6.00 m |

**Observed mechanism.** Each instrumented mission had 168 post-order entries across 13 lanes. Four enabled missions produced ten immediate command-string changes, all `MOVE` to `JOIN`. Eight were the two failed orders per mission. The others were within 1.2 m of the intended goal already. Both bypasses had zero such changes. The two traces directly saw 186 issues in 336 entries. Of those, 170 followed self on a sentinel distance, 13 followed self on a short plan and three retried. Just eight issues occurred during `MOVE`. An idle leader alone received 26 self-follows in 26 traced post-start visits. It stayed within 0.21 m. Intentional `doStop` and `forceSpeed 0` controls received none and stayed within 0.28 m.

On the east observation run, the 32 m order read `MOVE`, not ready, speed zero, `DoNotPlan`, distance 1e9 inside its dispatch frame. `NO CMD` fired inside recovery and exit read `JOIN`. In the next frame the group delivered `MOVE` and `JOIN` with the soldier already on `JOIN`. The short order reached the helper **one frame later with a correct 3.86 m plan** and also lost it. The two traced missions caught both orders on the sentinel branch. In all six enabled missions each stayed within 0.20 m of start with no command at the end. Neither an issue callback nor a readable goal ensured progress.

The slightly earlier 32 m order had a readable goal and zero velocity, and was retried at the first opportunity in both traces. The command remained `MOVE` while the plan reset. The waypoint was retried in one trace and survived a self-follow before it showed `MOVE` in the other. Both reached it. This tests one MOVE waypoint, without conditional activation or other waypoint types.

All eight cover tasks logged hold, release and `doMove prior move`. All six missions with visit logs skipped exactly the release tick and showed locomotion on the next visit. One later self-follow very near the goal did not prevent completion. Enclosing the goal produced lasting shortfalls, but neither ring lane reached a retry while moving in either trace. A trial of the long-distance retry needs a different obstruction.

## Resume

Eight clean comparisons complete. Next challenge the short-order result under independent mission scheduling, then enclose the start to exercise retries. All instrumentation is mission-local.
