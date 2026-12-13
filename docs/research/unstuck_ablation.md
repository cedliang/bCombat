# Legacy movement recovery

[Research queue](README.md) · [Arma 3 2.22.154089](engine_builds/2.22.154089.md) · Last updated 2026-12-14 · v1.25 at `527e4d9` · Supports [mission compatibility](../decision_roadmap.md#4-supporting-work)

## Answer

**Trial a narrower recovery policy.** On a dedicated v1.25 server the helper repeatedly cancelled fresh mission orders, including correct plans several frames old. A nearby idle group leader also qualified as a long-distance alternative because its empty plan read 1e9 m away. A zero-velocity sample was insufficient even after a plan appeared. The existing exception for the release tick worked. Conversely, renewing a distant order could preserve intent until the actor had a usable route. Wholesale removal would lose that case.

Confidence is high for the measured lanes. The comparisons deliberately target boundary conditions and lack a representative distribution of mission orders, obstacles or player interventions. The study cannot estimate a net help rate. No production changes.

## Question and scope

Does `bcombat_fnc_unstuck_unit` restore a stalled move, cancel a legitimate pause or replace a good order? The product decision is whether to trial tighter recovery eligibility. The frequency of opportunities in real missions needs a separate sample.

A helper that touches only already finished plans is redundant here. A retry might restart a blocked walk. Conversely, a fresh command at zero velocity could still have a stale plan, leading to a follow or retry against the wrong destination. Waypoints might reassert a plan even when a scripted order would be lost.

## Prior evidence and comparison

- [Maintenance](../../addons/main/lib/maintenance.sqf) tests exact rest at an instant, formation leadership, permission, suppression, owner availability, command and target conditions. For an eligible plan over 25 m and below 100 km it can follow an earlier group member or reissue its own expected position. For a short plan it can hand back if ready or under 5 m. [The hand-back target](../../addons/main/lib/task.sqf) can be the soldier itself.
- [Earlier evidence](../checkpoint_roadmap_2026_12.md#c5-retire-legacy-movement-hacks----s--high) and [Lead2f](../../tools/test_harness/bcombat_test.VR/tests/test_task_invariants.sqf) motivate a control with a real cover release. Maintenance skips just that tick for the released soldier. Check the following visits too.
- [Ordered movement scenarios](../../tools/test_harness/bcombat_test.VR/bench/bench_evasive_cover.sqf) and [movement probes](movement_semantics.md) motivate measuring both closest approach and final distance, plan changes and actual displacement. A label alone cannot establish completion.

The first run observed the scheduled helper. Later comparisons varied tracing, recovery, timing and site. The outcomes of interest were completion of the original order, delay, command replacement and persistent stalls. A reproducible benefit or harm would establish that the policy mattered. A result on one branch alone would leave its other paths untested.

## Reproduction

Use the [isolated runner](probes/README.md) and a new empty log directory. Same [host and startup messages](event_delivery.md#host-change-after-the-command-experiments) as the later event probes. Arma 3 Stable 2.22.154089 Linux x64, CBA 3.20.0.261124 and release 1.25, normal settings, Regular VR at noon. Dedicated server only, local owner 2. No players or HC. Remove the extra VR unit. Separate west COMBAT BLUE groups with initialized actors, no opponents, 160 m or more between subject starts. Each subject leads a one-person group except in the paired test.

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

Across all scenes the reader accepted 34 of 35 fresh missions, 294 subject lanes including rest controls. One exploratory two-person scene failed the observation-order check below. Accepted RPTs had no script errors or unexpected diagnostics. The independent stock `python3 docs/research/probes/run.py suite -k test_task_invariants --timeout 260` also passed 1/1, including the existing hand-back assertion. No production or harness changes.

## Observations at the tick boundary

Eight clean missions from checkout `03b3f18` with the boundary fixture preserved at `b972f18`, one per arm per direction. First run observed the original before any bypass. Removed a redundant nonempty-buffer check at cleanup before the other seven. 14 ticks each including warm-up, 38 s after the boundary. Both `plain` missions agreed with the four enabled instrumented runs on which orders reached the goal.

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

### Independent mission scheduling

Challenge the artificial boundary in the first experiment. Keep the maintenance loop intact throughout. Use a separate idle leader's recurring group `JOIN` as a local cadence reference. Leave its helper enabled even in bypass. Dispatch scripted moves from the mission's scheduled thread at seven nominal offsets from 2.4 s down to 20 ms before the next 3 s interval expires. Include destinations either side of 5 m and at 16 and 32 m at the same nominal 150 ms lead. Reverse the order of test lanes and travel heading in layout 2. The reference callback need not be in the exact helper frame. Read visit age directly in traced and bypassed arms, and dispatch to `NO CMD` in the unwrapped arm. All times use the local process.

```sh
for arm in plain trace bypass; do
  for layout in 1 2; do
    python3 "$p/run.py" unstuck --case "timing_$arm" --cycles "$layout" --window 22 --timeout 120 --log "$d/timing-$arm-$layout.rpt" || break 2
  done
done
python3 "$p/records.py" "$d"/timing-*.rpt
python3 "$p/unstuck/summarize.py" "$d"/timing-*.rpt > "$d/timing.csv"
```

Six clean missions, two per arm at checkout `b972f18` with the timing fixture preserved at `6cb18d8`. One reference and 11 orders per mission, eight post-order visits each in the instrumented arms. Four enabled missions combine two unwrapped and two traced. Counts below are lanes, nested within those missions.

| Length and nominal lead | Reached enabled | Reached bypassed | First visit in the two traces |
| --- | --- | --- | --- |
| 3.8 m at 2.4, 1.6 and 1 s | 12/12 | 6/6 | Moving, no issue |
| 3.8 m at 0.5 s | 3/4 | 2/2 | Both moving, no issue. One unwrapped loss |
| 3.8 m at 250, 100 and 20 ms | 0/12 | 6/6 | Six near self-follows on matching plans after 1–9 frames |
| 4.6 m at 150 ms | 0/4 | 2/2 | At rest, 4.42 and 4.73 m, self-follow both |
| 5.4 m at 150 ms | 4/4 | 2/2 | At rest, 5.22 and 5.48 m, neither touched |
| 16 / 32 m at 150 ms | 4/4 each | 2/2 each | At rest. Neither 16 m touched. Both 32 m retried |

**No tick or helper wrapper required.** In the two `timing_plain` missions, seven of nine lost orders had already shown the matching planned point at least a frame before cancellation. All nine stayed within 0.26 m of start. The western 0.5 s lane showed a 3.62 m plan one frame after issue. Fourteen frames (0.467 s) after issue, still at zero velocity, it received `NO CMD`, then `JOIN` and another `NO CMD`. In the other layout the corresponding actor was moving by the check. All eight losses with the site trace occurred at exact rest, `MOVE`, not ready, with a matching `LEADER PLANNED` point. Both traces sampled the 0.5 s case at frame 16 with nonzero speed. This boundary is sensitive to timing and instrumentation. No universal grace period follows from these offsets.

The two bypass missions reached all 22 goals. Their eight late short orders at nominal leads up to 250 ms and lengths under 5 m reached in 2.65–3.18 s. Their 32 m orders reached in 13.35–15.18 s against 12.33–15.83 s with recovery. One still read `MOVE` at 1.13 m at the end. The distance criterion records a visit, independent of engine completion. A plan-readiness gate alone would have admitted all eight short-order losses in the trace.

### Repeated retries at a blocked start

[Enclose the start](probes/unstuck/block.sqf) instead of the goal, with ten concrete panels at ±4 m. Give each actor a 42 m order. Keep one enclosed. In two other lanes remove the front three panels at +9 s. Manually reissue at +11.5 s in just one of those. In a fourth open at +19 s. Check that all three panels vanished and the eye-height centre ray went from blocked to clear. Include a lane with that face missing since creation and open ground. Observe about 48.5 s from issue. A clear ray does not establish a traversable path, especially at a [previously enclosed site](movement_semantics.md#blocked-goal-and-failure-signals).

```sh
for arm in trace bypass plain; do
  for layout in 1 2; do
    python3 "$p/run.py" unstuck --case "block_$arm" --cycles "$layout" --window 46 --timeout 150 --log "$d/block-$arm-$layout.rpt" || break 2
  done
done
python3 "$p/records.py" "$d"/block-*.rpt
python3 "$p/unstuck/summarize.py" "$d"/block-*.rpt > "$d/block.csv"
```

The two traces recorded **111 retries in 128 visits** across the eight initially enclosed lanes. Each retry saw a matching `LEADER PLANNED` point, `MOVE`, not ready and speed zero. All 111 reset the plan to `DoNotPlan` with the same command on exit. The permanently enclosed actor alone had 15 retries in 16 visits per mission. The two bypassed versions of this lane lost `MOVE` and were sampled ready after about 13.0 s. The two bypassed manual repeats extended that interval to 22.0–26.0 s. Neither a script reissue nor opening the front guaranteed escape.

Six clean missions at the timing fixture revision. All 12 open or initially open-front controls reached, ending within 0.47 m. All 24 initially enclosed lanes failed, ending 39.37–40.14 m short. All 16 enabled ones still read `MOVE` and were unready at the end. Both unwrapped missions showed 14–17 `MOVE` callbacks per initially enclosed lane, compared with one per explicit order on bypass. In all eight bypass lanes the command had cleared by the end. An apparent improvement on a metric such as “order still active” can hide repeated interruption of the same plan without useful movement.

### Does retaining the order ever help?

Use a **diagnostic relocation**, since removing wall panels alone did not demonstrate an open route. The [relocation fixture](probes/unstuck/relocate.sqf) starts another set of 42 m orders inside unchanged enclosures. Place actors 11 m from start at +9 s or +19 s, with 31 m left. Record command, readiness and plan before and immediately after, placement error and the new ray. Score only the remaining walk. One additional late actor gets an explicit fresh order at +21 s. Include open and permanently enclosed controls.

```sh
for arm in trace bypass plain; do
  for layout in 1 2; do
    python3 "$p/run.py" unstuck --case "relocate_$arm" --cycles "$layout" --window 42 --timeout 150 --log "$d/relocate-$arm-$layout.rpt" || break 2
  done
done
for layout in 2 1; do
  python3 "$p/run.py" unstuck --case relocate_bypass --cycles "$layout" --window 42 --timeout 150 --log "$d/relocate-repeat-$layout.rpt" || break
done
python3 "$p/records.py" "$d"/relocate-*.rpt
python3 "$p/unstuck/summarize.py" "$d"/relocate-*.rpt > "$d/relocate.csv"
```

Eight clean missions from checkout `6cb18d8` with the fixture preserved at `c37bcc6`. Four enabled (two trace, two plain) and four bypass (two per layout, including a repeat each after an anomalous early relocation). All eight open controls reached. No permanently enclosed actor reached. In all 24 placements the command and readiness immediately after the position change matched the reading immediately before it.

- **Late placement, original order only.** With the helper, all four still had the matching unready MOVE. All four reached the goal in another 14.60–16.59 s. In both traces the helper had retried five times before relocation. In the east it issued no further long-distance retry. In the west it issued one more before motion. This does not establish which individual retries were necessary.
- Bypassed, all four had cleared the order and sampled ready by 13.11 s. All four stayed exactly 31 m short after relocation. All eight late controls with an explicit reissue reached, including both repeats on bypass. Thus there was somewhere to go. Renewal made a difference when the escape came after the original order would otherwise have expired.
- **Early placement.** All four enabled and three of four bypassed reached. The fourth, first west bypass, retained a matching plan through a jump from 31.00 to 39.00 m short between samples just 0.066 s apart, with reported speed 40.07 m/s. It then lost the command. Both layout repeats reached. Across the other 23 placements the largest sampled change in range to start or destination after placement was 2.02 m and maximum sampled speed 5.06 m/s or less. Keep the anomaly in the denominator. This artificial manipulation can produce large corrections. There is no clean early benefit here.

The late result shows value in preserving an order in this fixture. It does not demonstrate that recurring resets clear real obstructions, that a mission wanted the old order preserved across relocation or that the actor would have recovered unaided.

### Subordinates and distance to the leader's plan

[Two-person fixture](probes/unstuck/pair.sqf), same settings. The second member starts stopped, about 7 m from a group leader (32 m in one control). Give it a fresh 42 m east or west order nominally 160 ms before maintenance. Vary the leader's order and include earlier dispatch and shorter distances. Only the second member gets the wrapper or bypass. Check group order, the active leader, spacing, actual command and distance to the leader's expected point, the subject's `formLeader` and its own plan at entry. The callbacks belong to the group. Read the subject directly. In all layouts the leader has the original helper.

```sh
for arm in trace bypass plain; do
  for layout in 1 2; do
    python3 "$p/run.py" unstuck --case "pair_$arm" --cycles "$layout" --window 34 --timeout 130 --log "$d/pair-$arm-$layout.rpt" || break 2
  done
done
python3 "$p/records.py" "$d"/pair-*.rpt
python3 "$p/unstuck/summarize.py" "$d"/pair-*.rpt > "$d/pair.csv"
```

Rejected the first exploratory mission despite its harness pass. Two observations in one lane appended after a later frame. A scheduled read can be pre-empted while building a row. Made the paired snapshot and append atomic while leaving the helper scheduled, and reran clean. Checked the other 28 missions for within-actor frame reversals, including pre-order rows. None across 55,889 rows.

Six of seven missions accepted at checkout `c37bcc6` plus this paired fixture. Both directions with the original helper binding agreed with the site traces on which orders reached. The two traces verified stable group order, yet `_unit == formLeader _unit` was true at the first visit on every individual order. Each recently issued order showed speed zero and a matching `LEADER PLANNED` point 4–5 frames after issue. The earlier dispatch was moving at frame 75 or 76.

| Leader and subject | First issue, both traces | Reached enabled | Reached bypassed |
| --- | --- | --- | --- |
| Idle leader nearby, 42 m subject order | Follow leader | 0/4 | 2/2 |
| Explicitly stopped leader, same subject order | Retry own | 4/4 | 2/2 |
| Nearby leader ordered 42 m south, subject 42 m across | Follow leader | 0/4 | 2/2 |
| Nearby leader ordered 9 m south, subject 42 m across | Retry own | 4/4 | 2/2 |
| Farther leader (32 m spacing), both ordered 42 m | Retry own | 4/4 | 2/2 |
| Nearby leader ordered 42 m south, subject 42 m issued earlier | No issue | 4/4 | 2/2 |
| Nearby idle leader, 16 m subject order | No issue | 4/4 | 2/2 |
| Nearby idle leader, 3.8 m subject order | Short-plan follow | 0/4 | 2/2 |

Two different paths reached the same earlier-member branch. The idle leader, about 7.1 m away, had an empty command, `DoNotPlan` and a 1e9 m distance. The ratio check treats this sentinel as long travel. The explicitly stopped leader had the same distance but was excluded. The other qualifying leader had a long plan, over 41 m away at 7.4–8.0 m spacing. Here the subordinate **still displayed MOVE** on exit in each trace, but was ready and its expected point was 64.38–64.63 m from the original marker. In the west bypass the same lane passed within 1 cm of the intended goal and ended 44.41 m away. The active order and the later trip must be distinguished.

## Implications

For a [mission compatibility trial](../decision_roadmap.md#4-supporting-work), compare continuing the current plan with a **bounded retry of the same still-authorised destination**. Require evidence over time that a sufficiently distant order has stopped making progress. A new plan or renewed progress should clear that evidence. Continue to respect the owner, holds, manual locks, leader and waypoint state. Exclude sentinel distances on both sides of a comparison and unconfirmed or superseded orders. Check the original order even when another soldier has a valid plan. Neither one frame of deferral nor a correct plan alone covers the observed losses. The existing hand-back exception still has independent value.

**A retry on a group leader needs a formation check.** The subsequent [four-person WEDGE study](native_formation.md#temporary-leaders) observed eight retries split formation leadership inside maintenance, followed by member redirects. In a separate [fully native control](native_formation.md#is-the-command-itself-sufficient), reissuing the leader's already correct waypoint destination caused the split in all six treated groups. Both controls retained their initial leader arrangement. Preserving the leader's destination alone does not preserve the other soldiers' plans. Check the members and their active orders even if the leader reaches the intended point.

Keep regressions for both sides of the trade. Dispatch short orders under ordinary scheduling close to a check, check the original waypoint and held release, count command traffic on blocked starts, and verify that a long stall which becomes traversable can still finish. Treat the late relocation as a diagnostic. A release candidate still needs a naturally clearing obstacle, human mission play and MP ownership changes. None of these runs estimates a safe delay, the cost of pathfinding, or a population frequency.
