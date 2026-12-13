# Movement commands and arrival

[Research queue](README.md) · [Arma 3 2.22.154089](engine_builds/2.22.154089.md) · 13 December 2026 · v1.25 `527e4d9` · Workflow `0d1b859` · [Movement reliability](../decision_roadmap.md#4-supporting-work) · [Probe](probes/movement/probe.sqf)

## Answer

**No single sampled field distinguishes arrival, delayed startup and replacement.** A goal match could disappear on the next sample, outlive cancellation or persist through a successful bend. A ready transition accompanied both ordinary arrivals and units that never started. An existing STOP could stay visible throughout 14 m of travel. A reported completion could belong to a different plan.

Confidence is high in these counterexamples on this build. The exact times and arrival distributions are specific to these VR lanes. Keep a record of intent, plan history, physical progress and release. Preserve mission guards. See the [signal table](#signal-table) for the limits of each read.

**Experiment design warning.** A fully removed enclosure still affected travel at the same location in [the site controls](#blocked-goal-and-failure-signals), including an order sent 70 s later. Confirm physical travel before treating a reused route as a clean control.

## Scope and prior evidence

Is a single ready bit, completion flag, speed, command or planned point enough to tell a short finish from delayed motion or replacement? Compare those hypotheses against the stronger requirement of an observed transition, a goal match and actual subsequent displacement. A departure from the goal might be a successful bend. Holding a claim might outlast the engine's order. Separate the requested position, engine plan, engine-reported state, physical path and owner's own verdict.

- [The release task](../../addons/main/lib/task.sqf) refuses a destination within 1.2 m, polls progress at 0.4 m and applies different arrival tolerances with no threat, confirmed protection and an attack leg. Its deadline can end travel independently of arrival. [Owner checks](../../addons/main/lib/owner.sqf) admit some stale plans, let a cover leg coexist with attack and record movement and release separately.
- [The earlier probes](../command_ownership.md) measured buried orders, long startup and stale destinations after a stop. The mod was loaded with AI excluded in that attack comparison. [Prior outcomes](../cover_decision_implementation_plan.md) include successful detours beyond +5 m and timeouts. [The archive](../checkpoint_roadmap_2026_12.md) also reports a walking leader stopping 1.5–1.8 m short and warns that a speed sample can mistake a pause for a halt.
- [The paired detour fixture](../../tools/test_harness/bcombat_test.VR/bench/bench_detour.sqf) changes command, enemy presence, combat mode and attack state together. Its open and wall targets differ in distance. Cross command with actual attack state at issue on matched geometry before attributing a difference to either.

The comparisons below change the initial order, role, route, deliberate interruption and logging separately where possible. The native tests use direct Arma orders. The loaded task uses v1.25 through its existing owner, with arrival, retry and cleanup code held fixed. No human playtest, waypoint or multiplayer claim is made.

## Setup and measurements

Linux x64 Arma 3 2.22.154089 Stable, dedicated owner 2, Regular, VR test world at noon, fresh server and one worker per run. No HC or human. [The research runner](probes/README.md) verifies the installed FSM and mod state. Native is fully unloaded. Loaded runs use CBA 3.20.0.261124 and v1.25. Other test jobs were active on the host. Times are sampled in simulation seconds. The main measurements cover 32/32 successful missions, 300/300 valid primary orders (236 native, 16 excluded, 48 normal). No script errors or warnings detected by the harness. Four extra second orders and the setup attempts in the site controls are described separately. Repeated reads and interventions are not additional trials. The largest scheduled gap was 0.135 s. Reported distances and times are rounded. These tests do not measure server performance.

Each lane starts with a west subject on level VR ground, initially facing east or west. No waypoint. Firing is locked, stance fixed UP, all actors local. The primary order is issued after two seconds unless the case requires more preparation. Record before and after in the same frame. Sample the whole set together after a scheduled 0.05 s wait each pass. Save position relative to the start, velocity, animation, frame, command, expected point and plan mode, formation leadership, forced speed, `unitReady`, `moveToCompleted` and `moveToFailed`. In loaded runs also read the owner, move, hold and travel method. Flush the buffer after measurement, except in the inline case. The test checks the assigned actors for unexpected shots and rejects nonlocal or dead subjects. See the later stock-actor control below. Analysis checks log integrity, requested preconditions and coordinates. All goals are horizontal. A VIEW ray at 1.4 m distinguishes open (≥0.9) from blocked (≤0.01) at issue. Only the actual path can establish a detour.

### Interpreting the traces

- Start within 0.25 m of the marker. A plan matches within 0.35 m of the goal in XY. We measure plan mode separately. A zero engine destination therefore fails the match.
- First motion means ≥0.4 m horizontal displacement from the sampled origin. First progress toward the goal is a separate ≥0.4 m reduction in distance. Moving away can satisfy only the first.
- A rising edge needs a false sample followed by a true one. A ready unit at issue need never have ceased to be ready. A blank time means no such observation in the window. Flag edges can be briefer than a sample.
- Report the closest approach, error at a transition and final error separately. Check for ongoing motion over the final two seconds. A near visit means coming within 1 m. A confirmed detour requires a rise of ≥5 m over initial distance followed by a near visit. These values describe the fixture and do not set production tolerances.
- Each lane is one order in one mission. Simultaneous lanes and repeated frames are dependent. Reverse direction and use fresh missions to check repeatability. The same lane position is used for a given condition within a case except when explicitly reversing the lane order. No inference about exact frequencies across maps or difficulty settings.

## Results

### Open and parallel wall

Four native missions, 48/48 valid. Solo leaders, AWARE and BLUE. Compare open ground with a concrete wall parallel to the route 1.6 m north of the marker. East buffered, west buffered, east inline, east dense. The table is for `doMove`. All 24 moved, lost MOVE on the same sampled tick that ready rose, came to rest and ended with no command and no matching point at 15 s. Numbers are ranges across four orders per row.

| Nominal trip | First motion (s) | Error when ready (m) | Final error (m) | Completion seen |
| --- | ---: | ---: | ---: | ---: |
| 2 m open | 1.13–1.39 | 0.44–0.78 | 0.42–0.70 | 3/4 |
| 6 m open | 1.13–1.33 | 0.06–0.12 | 0.06–0.15 | 3/4 |
| 14 m open | 1.13–1.27 | 0.35–0.96 | 0.24–0.46 | 4/4 |
| 2 m near | 1.23–1.33 | 0.26–1.48 | 0.26–1.48 | 2/4 |
| 6 m near | 1.13–1.33 | 0.48–0.70 | 0.43–0.58 | 4/4 |
| 14 m near | 1.09–1.33 | 0.34–0.93 | 0.21–0.36 | 2/4 |

All 24 `moveTo` requests put the point in LEADER PLANNED immediately with empty command and ready true. None travelled 0.4 m. The point disappeared by the next tick. In contrast, `doMove` reported MOVE immediately, followed by the requested point. An initial matching destination was neither necessary nor sufficient.

**Sampling check.** The three 0.05 s runs saw a completion edge on 12/18 `doMove` legs. Dense sampling used `sleep 0.001`. It covered 453 consecutive frame steps in 15 s. Each of six legs sampled true for exactly one frame. Number ticks from zero after dispatch. The hits were at indices 54, 85, 133, 47, 107 and 151 in lane order. Taking every second tick from the very same records captures 1/6 starting at zero and 5/6 starting at one. See `even_done` and `odd_done`. No need to assume the missing positives in other missions had identical causes.

**Logging check.** Inline and deferred logging preserved the movement split, with endpoint variation. To check the large 2 m near-wall residual, repeat six open and six near `doMove` lanes from 1.4 to 2.4 m in 0.2 m increments, once buffered and once inline. All 24 moved and became ready. Both 2 m near requests stopped more than a metre short (1.25 and 1.02 m). All other final errors were below 0.84 m. Thus a large shortfall occurred with both logging methods. This does not establish a sharp 2 m threshold or rule out smaller observer effects.

### Existing orders change the meaning of a plan

Two native missions, 24/24 valid. Each crosses method, initial order and group role for 14 m lateral travel, then mirrors the layout. Solo leader or second member of a pair. The other member leads from 7 m behind with PATH disabled. All subjects held with `forceSpeed 0` before issue and unlocked in the issue frame. Verify the actual initial command. The prior MOVE targets a separate marker 14 m north. These are diagnostic interventions in disposable groups. A production decision must still respect mission stops.

| Method and prior command | Came within 1 m | Other observations over 18 s |
| --- | ---: | --- |
| `doMove`, empty / STOP / MOVE | 12/12 | Closest 0.16–0.32 m. All six solo leaders stayed near. All six subordinates subsequently left the goal, ending 11.37–16.50 m away. Three were still moving in the final two seconds. |
| `moveTo`, empty | 0/4 | Plan lost by 0.13 s. Both subordinates moved, neither came appreciably closer. The solo subjects stayed put. |
| `moveTo`, STOP | 4/4 | Every read from before issue through the end said STOP and unready. Motion began at 1.13–1.33 s, completion rose at 4.54–5.01 s and remained true. The goal stayed planned and final errors were 0.18–0.24 m. |
| `moveTo`, MOVE | 4/4 | Lateral goal planned immediately, completion rose at 8.90–9.16 s. The old north marker briefly reappeared in DoNotPlan with command empty. Neither solo leader resumed north. The members left the lateral goal. |

Thus the same input can look accepted in every arm at issue and have different consequences. Conversely, apparent movement can be unrelated to the request. Keep the distinction between reaching and staying. In the east no-order subordinate `doMove`, the unit was 0.32 m from the marker when MOVE ended at 4.41 s, then switched to a formation point and ended 16.33 m away. Inferring failure solely from the last position would discard the visit. See the [native formation study](native_formation.md) for the separate question of return quality.

### Delayed, stopped and redirected

Four 16 s native missions, solo 14 m goal. Two begin empty, two begin with STOP. All setups valid. A speed lock lasts until at least 3 s. Stop or replace once on the first sample between 7 and 11 m remaining. The alternate order is always a `doMove` 14 m north of the starting point. The intervention marker is recorded immediately after the change.

Of 32 orders, eight empty-state `moveTo` requests lost their plans as in the first control. Four of those could never trigger a progress-based change. They give no evidence about interruption. The following 24 orders comprise four `doMove` and two prior-STOP `moveTo` per row.

| Intervention | Observation |
| --- | --- |
| None | 6/6 first moved at 1.13–1.33 s. Final error 0.14–0.53 m. |
| Delayed | 6/6 planned while stationary and moved at +4.18–4.33 s following unlock at +3.05–3.06 s. Final error 0.15–0.53 m. A known speed lock is a positive delay control. It gives no native planning deadline. |
| `doStop` | 6/6 stopped 9.03–9.73 m short. Maximum displacement from the intervention position ranged from 0.85 to 1.62 m. Prior `doMove` kept the old point under DoNotPlan to the end (4/4). In both prior-STOP `moveTo` cases a second stop reset the point to world zero immediately. The command stayed STOP. |
| Replace | 6/6 showed the north plan 0.066–0.067 s later and ended within 0.36–0.56 m of it. At the readiness edge they were 19.44–19.82 m from the original goal. All four MOVE-to-MOVE switches still read MOVE and returned the former point under DoNotPlan on the issue frame. |

A concrete east trace (`change`, lane 3) shows why ordering matters. The original point was planned at +0.067 s. At +2.528 s the observer saw MOVE and that point in DoNotPlan just after replacement, at +2.594 s MOVE and the new point in LEADER PLANNED. At +7.51 s the unit became ready 19.71 m from the old goal. The alternate visit would look like a shortfall, departure or completion depending on which signal and goal the observer retained.

### Detour with and without an attack

Four native missions, 32/32 valid starts. All are subordinates paired with a pinned leader as above, RED and COMBAT in both states. 3 km spacing. Target 6 m away. Open or seven transverse concrete sections 3 m ahead, centred every 4 m from −12 to +12 m. Start stationary under a speed lock. At issue disable TARGET and AUTOTARGET, direct watch to the goal, unlock, send one order. No retries. Record actual command before issuing. Across all four missions the attack lanes read ATTACK at issue and throughout sampling. The others never sampled an attack.

In `cross` and `crossWest`, only attack lanes have a stationary opponent 90 m north, revealed to the group. In `known` and `knownWest`, all lanes have the same opponent setup, `knowsAbout` 4 at dispatch and no known foreign opponents. In these two runs the no-attack subjects had TARGET and AUTOTARGET disabled during preparation too. Attack and preparation history cannot be completely separated here. The open and wall outcomes below held with and without that extra opponent control.

| Command before issue | Request | Within 1 m in open | Within 1 m around wall | What happened by 35 s |
| --- | --- | ---: | ---: | --- |
| Empty | `doMove` | 4/4 | 4/4 | Plan seen at +0.07 s. Wall visits at 12.86–14.75 s. Final error open 0.60–0.73 m, wall 0.47–0.58 m. |
| ATTACK | `doMove` | 0/4 | 0/4 | Goal never planned. One moved elsewhere and even reported completion 18.78 m from the request. |
| Empty | `moveTo` | 0/4 | 0/4 | Immediate match lost by +0.20 s. All eight moved. None got close to the requested goal. |
| ATTACK | `moveTo` | 4/4 | 0/4 | Open plans persisted. First motion at 1.06–2.06 s, near by 2.27–3.85 s, completion at 3.19–9.77 s. Final error 0.56–0.76 m. Wall plans diverged at 9.44–10.07 s. Final error 7.02–14.01 m. |

All four successful wall `doMove` legs **and** all four attack wall `moveTo` legs still had a matching point when first 5 m farther away. Both sets reached at least 16 m from a goal initially about 6 m away. This is direct evidence against using increasing range or even that range together with a matching plan to predict the outcome. It does not identify what caused the subsequent replacement.

In `knownWest`, lane 7 kept ATTACK. The requested point (−6, 0) matched at +3.92 s on the outward bend. At +9.439 s the point became (−4.75, 11.34) with the same plan mode. At +12.026 s completion rose at (−4.96, 10.50), 10.55 m from the original request. In lane 1, the successful `doMove` was also still planned at the +5 m crossing, visited within 1 m at +14.75 s, became ready at +14.94 s and ended 0.54 m away. The two paths illustrate the ambiguity, without making them identical treatments.

**Loaded comparison.** Repeat `known` and `knownWest` in each of excluded and normal modes (32/32 valid at dispatch). The excluded arms reproduced the yes/no near visits in all 16 lanes. Timing still varied. One wall attack plan disappeared by the first sample. A consistent loss at ten seconds would overstate the native result.

In normal mode, all eight initially empty commands sampled ATTACK later (first positive +2.72 to +14.96 s). In the west repeat every post-dispatch sample had TARGET and AUTOTARGET disabled, as in the excluded repeat. None of these loaded traces showed a move claim. A later ATTACK command does not establish that either feature was re-enabled or identify the issuer. The east open and wall `doMove` controls both visited and then left. The west wall control came only to 1.43 m. Open `moveTo` under ATTACK visited once in two starts. The other immediately reverted to a distant pre-existing plan. Keep these observations separate from the stable-command native comparison. The loaded mode changes many systems at once.

**Stock-actor control.** The subsequent [event study](event_delivery.md) found an additional soldier in the stock mission near one movement lane. That actor was outside the original instrumentation. Three separate repeats (24/24 valid starts, additional to the 300) logged and removed the background actor before building the scene. The native east arm repeated all eight yes/no visits. Both normal directions again saw later ATTACK in all eight initially empty lanes, even with neither targeting flag sampled enabled and no sampled claim. Open `moveTo` under ATTACK visited in both normal repeats. Endpoints and times vary. This controls for the extra actor as a necessary cause of that command pattern. It does not retroactively establish the absence of interference in other lanes.

### Blocked goal and failure signals

Four native missions, 40/40 valid. Enclose the 14 m marker in concrete, faces 4 m from it. Solo subject initially in STOP, methods split evenly. Leave the walls, remove the three front sections after 1 or 8 s, or never build the front. Check the centre ray at dispatch and again at the end. In the longer two missions, add a pair where the front comes down at +8 s and a fresh `doMove` goes out at +16 s, plus the never-built-front controls.

- All eight open controls ended within 0.57 m. All four with no front face from the outset finished within 0.25 m.
- 28/28 with the front initially present showed a matching point. None travelled 0.4 m. All became ready 13.60–14.20 s after issue and lost the original plan around that time. Final errors 13.99–14.00 m. This includes all four extra cases where the second order was sent. A passing VIEW ray was insufficient evidence that the route was usable.
- None of those 28 sampled completion or failure. In three of the missions the probe also observed `moveToFailed` in EachFrame through 662, 964 and 960 consecutive frame steps respectively. No positives even on the 22 initially enclosed lanes in those missions. This narrows a sampling explanation. We have no positive failure control or guarantee about state between engine phases. The experiment establishes that a useful failure flag need not be observable for this kind of non-arrival.

**Site history control.** Could the previous order be responsible? [The site fixture](probes/movement/sites.sqf) builds nine lanes, then reverses lane assignment as well as direction in a separate mission. Begin with three controls (always open, always missing the front, always enclosed). In six other lanes, delete just the three front sections or all ten walls at +8 s. In each deletion arm use three histories.

1. Keep the original actor with no previous route request.
2. Keep the actor that already tried the closed goal.
3. Replace that actor and its group with a fresh pair of unit and group identities at the same site.

Verify all four preliminary plans matched and displacement stayed under 0.4 m. Reset every subject to STOP and issue the same 14 m `doMove` about 10 s after removal. Check original and replacement IDs, remaining objects and the ray. Only 7 sections remained in the open-front condition and zero after complete removal. All reopened lanes showed VIEW 1.

In the two main site missions, the preliminary maximum displacement was under 0.01 m. With the new order about 10.02 and 10.14 s after deletion, 0/12 reopened lanes started, including all four new units. The four always-open or missing-front controls reached the goal (final errors 0.04–0.31 m). The two still enclosed did not start. In a third mission without any walls at the same nine eastbound positions and the same order timing, all nine moved and ended within 0.61 m.

The final repeat issued the test order **70.115 s after deletion**. All six reopened lanes again stayed within 0.4 m of the start. Both always-open controls reached within 0.32 m. The closed control stayed put. All four site missions passed their setup checks (36/36 lanes).

For this layout, prior enclosure of the site was enough to predict a failed open control even with no prior request, all walls gone and a fresh actor in the relevant arms. We did not identify the engine mechanism or the duration of the effect. There is no basis here for a fixed cache lifetime, assuming every wall behaves this way, or claiming a blocked route is permanent. **Use fresh sites for route controls after removing enclosing geometry, or demonstrate travel at the reused site.** A clear ray and an empty object count cannot certify a reset. This matters for sequential cases in the same mission. A separate fresh-mission check worked at the same coordinates.

### Controller outcome and travel

Two normal v1.25 missions, 16/16 accepted requests through `bcombat_fnc_task_set` with the public cover task, cover type 2, no threat or anchor, trigger request. No settings changed. These are direct requests under the default human-free detail policy, without testing whether the autonomous decision would have picked the spot. Each subject is a solo leader. The move claim was visible at +0.07 or +0.13 s and absent by 29 s for all. A nonempty hold record appeared even during travel.

| Case | Owner result across two directions | Physical check |
| --- | --- | --- |
| Open 2, 6, 14 m and near 14 m | 8/8 arrived and released | At first sampled loss of claim, 1.31–1.99 m remained. Final errors 0.30–1.99 m. West 2 m started at 1.99 m and logged arrival without travelling 0.4 m. The no-threat test accepts ≤2 m. |
| External `doStop` | 2/2 abandoned as stopped by another order. Both claims disappeared with no separate released entry. | Stayed in STOP, 9.36 and 9.44 m short. |
| External `doMove` | 2/2 abandoned as replaced, released without a command | Ended 0.31 and 0.51 m from the new destination. |
| Explicit task clear | 2/2 abandoned as interrupted, released to self | After claim loss, another 0.85 and 1.61 m of displacement. The east trace was still more than 0.1 m from its final spot 0.33 s after the drop. |
| Wall, 6 m | 2/2 timed out, release logged at +10.04 and +10.11 s | Still planned at +5 m excess range. Final errors 12.51 and 11.41 m respectively. |

Two matched `raw` controls (16/16 setups, normal mod, direct `doMove` on the same lane coordinates, no task with a claim) omitted the task clear in lane 5. In both wall controls, at the same +5 m crossing the point still matched and the goal was eventually visited at 12.17 and 13.03 s. Final error was 0.33 and 0.42 m. In the task runs, the final samples with a claim still showed MOVE and the requested point at +10.112 and +10.044 s. Timeout is directly recorded. The raw controls demonstrate feasibility of the route without that task. They cannot tell whether those exact timed-out units would have succeeded given longer. Task side effects also differ.

An ownership decision can be correct under its policy even if it differs from what a geometric observer calls arrival. Consult the task log and read back the claim. An observer looking only for a released entry will miss some hand-backs.

## Signal table

| Signal | What it told us in these runs | Counterexample or limit |
| --- | --- | --- |
| Command string | Often identified a changed high-level order | A MOVE replaced by another MOVE kept its name. STOP covered motion as well as rest. ATTACK survived both successful and unsuccessful travel. |
| Planned point, mode and recent history | Identified a planning change even with an unchanged command. A matching point persisted into some large bends. | Immediately accepted `moveTo` could vanish. Coordinates survived cancellation under DoNotPlan. A new `doMove` took a frame or more to show up. A later different point gives no issuer identity. |
| `unitReady` | Its rising edge aligned with ordinary solo MOVE ending. | Stayed false throughout some completed `moveTo` legs. Stayed true throughout some failed attempts to start. Could become true at the end of a different trip. |
| `moveToCompleted` | Sometimes a useful edge for a still-matching plan, including during `doMove`. | May be missed, persist, precede physical rest or refer to another plan. |
| `moveToFailed` | Record independently. | No positive calibration here. All 300 primary traces lacked this indication, including the enclosed-goal failures. |
| Motion and distance | Establish a visit, coast, divergence or delayed progress retrospectively. | Formation return and an attack can move the subject elsewhere. A bend may increase distance for several seconds. Speed alone does not say which order is being served. |
| Task state, log and claim | Distinguish a request, controller decision and hand-back. | None establishes physical rest. A hold record can exist during travel. A dropped claim need not have a separate release line. |

The [later reliability study](benchmark_reliability.md#controller-observations) captured 55 consecutive live cover decisions with a plan matching the requested point as distance increased by 22.54 m. It also distinguished a second controller retry from the single retry visible in the stock log.

For [followers travelling in WEDGE](native_formation.md#contact-behaviour-and-placement-controls), even WAIT with ready true, an empty command and `DoNotPlanFormation` occurred at speed. An [expected point](native_formation.md#why-the-plan-can-differ-from-the-slot) could project far beyond the current slot. [Repeating a correct leader destination](native_formation.md#is-the-command-itself-sufficient) could immediately change the other members' formation leadership.

**Implication.** For later decisions, preserve the intended goal and issuer. Observe plan mode and point over time, travel and closest approach, claim transitions, external orders and the owner's reason separately. An unexplained plan change is evidence for reassessment, with no implied permission to override it. A mission STOP still takes precedence even when a lower-level action could move the unit. The observations support distinct outcomes for a visited goal, a stable short stop, an unstarted or delayed request, an interrupted request and an unresolved route. They do not establish a universal grace period, retry rule or arrival radius.

## Reproduction

Use the [runner prerequisites](probes/README.md). Each invocation is one fresh mission. The analysis prints a CSV row per order. Empty cells denote unobserved transitions. Check `setup_ok`, `t_change` for any intervention, `peak_gap`, and `tail` before combining rows. `t_move_end` measures loss of the MOVE command. `t_drop` is the first observed loss of the move claim. `t_release` comes from a log entry and can be absent even when the claim disappeared. `known` is the setup `knowsAbout` read or −1 without an opposing actor. `end_other` measures distance from the north marker, relevant only with another order.

```sh
D=$(mktemp -d)
P=docs/research/probes
python3 "$P/run.py" movement --mode native --case straight --window 15 --log "$D/east.rpt"
python3 "$P/run.py" movement --mode native --case ordersWest --window 18 --log "$D/orders.rpt"
python3 "$P/run.py" movement --mode normal --case owned --window 29 --log "$D/owner.rpt"
python3 "$P/movement/summarize.py" "$D/east.rpt" "$D/orders.rpt" "$D/owner.rpt"
```

The initial command comparison is retained at `c8d4784`. Early lane headers predate the added group and opponent checks. Later versions added targeting flags and an EachFrame observer only in the enclosure family. Use the final files together. `enabled_ticks` counts samples where either TARGET or AUTOTARGET was enabled in versions with those fields. `even_done` and `odd_done` are most useful in `dense`, which has no intervention markers between ticks.

For an individual trace use `from records import read` with the probes directory on the Python path. `read(path)[1]` contains the setup row, lane headers, per-unit samples and owner transitions. Alternatively search for `[BCR] ["move",3,` for lane 3. Use simulation timestamps within each lane. A buffered RPT line's wall timestamp reflects the flush.

| Mode | Case | Window (s) | Purpose |
| --- | --- | ---: | --- |
| native | straight, west, inline, dense | 15 | East, west, immediate log output, tighter sampling |
| native | short, shortInline | 10 | Closely spaced short requests, buffered and inline |
| native | ring, ringWest | 22 | Enclosed goal and timed opening |
| native | retry, retryWest | 32 | Add absent face and new order controls |
| native | sites, sitesWest, sitesBlank, sitesLate | 20 | Site history controls. Use `--timeout 220` for sitesLate |
| native | orders, ordersWest | 18 | Solo and subordinate with an empty command, STOP or orthogonal MOVE |
| native | change, changeWest, held, heldWest | 16 | Delay, stop or replace, with or without prior STOP |
| native | cross, crossWest, known, knownWest | 35 | Command crossed with attack, open and detour |
| excluded, normal | known, knownWest | 35 | Loaded control with the same opponent setup |
| native, normal | knownClean (both), knownCleanWest (normal only) | 35 | Recheck after clearing the extra editor actor |
| normal | raw, rawWest | 29 | Direct orders on the same marks, no owner request |
| normal | owned, ownedWest | 29 | Same public task, movement, interruption, release |
