# Cover movement under fire

[Findings and limits](../../cover_freeze.md) · [Shared research runner](../README.md) · [Follow-up on the playtested build](confirmation/README.md)

These are opt-in dedicated-server missions. Interventions live in a generated mission or a temporary test addon. Several diagnostic controls would be unsafe to ship.

## Prepare the pinned checkout

Start at the repository root on the integrated revision with the full Git history. Use a separate directory for the original gameplay and harness. The probe directory was added later. Copy just that directory into the pinned checkout.

```sh
scratch=$(mktemp -d)
git worktree add --detach "$scratch/baseline" 5354485a49bb023f5f463afc5d61984abb235bfb
git archive HEAD docs/research/probes/cover_freeze | tar -x -C "$scratch/baseline"
cd "$scratch/baseline"
```

## Reproduce the main comparison

Use the [testing prerequisites](../../../../.agents/skills/bcombat-testing/SKILL.md), including the local Docker image and seeded `bcombat_arma3_test` volume. Run from a working tree with this directory and `addons`, `tools` and the shared probe bootstrap matching `5354485a49bb023f5f463afc5d61984abb235bfb`. The launcher checks for drift. Build first. Keep all RPTs outside the checkout.

```sh
hemtt check && hemtt build --no-bin
python3 tools/run_tests.py self-test
p=docs/research/probes/cover_freeze
python3 -B "$p/test_readout.py"
out=$(mktemp -d)
python3 -B "$p/launch.py" "$out/vr" detail suddenOn suddenOff suddenFixed suddenGate suddenOrigin suddenMeter
python3 -B "$p/launch.py" "$out/vr" detail task light events pressure
python3 -B "$p/launch.py" "$out/vr" native stimulus timing induced
python3 -B "$p/summarize.py" "$out"/vr/*.rpt
python3 -B "$p/../records.py" --check-engine "$out"/vr/*.rpt
```

One fresh server per panel per rotation, one worker. Use separate directories for each map and for the longer damage benchmarks. The runner disables container networking, mounts the seed read-only and packages the overlays with the existing harness. The log header records the checked-out and gameplay revisions, parameters, engine expectation and digest of the packaged overlays. The Altis switch substitutes the map name in the generated server config and PBO mount. The trial sites are in [sites.sqf](sites.sqf). The second Altis site has a blocked ray at 40 m. The autonomous encounters use the last entry in its place, including every control. A calibration survey found that substitute before the retained comparisons. The fixed and close-contact tests keep the original nine sites.

To complete nine rotations of the main panels after the short run above, continue from rotation two on VR. The reader expects each world, mode, panel, rotation and arm combination once.

```sh
python3 -B "$p/launch.py" "$out/vr" detail light events pressure --first 2 --repeat 8
python3 -B "$p/launch.py" "$out/vr" detail suddenOn suddenOff suddenFixed suddenGate suddenOrigin suddenMeter --first 2 --repeat 8
python3 -B "$p/launch.py" "$out/altis" detail light events suddenOn suddenOff suddenFixed --altis --repeat 9
python3 -B "$p/summarize.py" --csv "$out"/vr/*.rpt "$out"/altis/*.rpt > "$out/lanes.csv"
python3 -B "$p/../records.py" --check-engine "$out"/vr/*.rpt "$out"/altis/*.rpt
```

## What each lane does

[The fixture](probe.sqf) removes the stock AI and checks both the starting point and the shelter with rays. Nine lanes share one server clock. VR spacing is 3,050 m. The travel direction flips on every rotation and the assignment advances four places modulo nine. This balances site exposure after nine rotations. Each lane has a different soldier and source. The roles panels also have a stationary partner. The harness watches for cross-trial targeting and events. Observations within one mission share conditions. The engine does not replay a fixed random seed.

The standard start has a stationary upright subject, a clear view to the source, an unobstructed 14 m route and a screen beyond the destination. A barrier lane adds a second wall 6 m into the route. At the start the source becomes hostile and the subject receives a reveal, except in captive, unrevealed and knowledge controls described below. The source stays still and the stimulus stays at the original location as the subject moves. A standard burst lasts 8 s at ten requested events per second. The observer counts actual delivery, `Suppressed` events and incidental `HitPart` separately. The neutral control requires emission only. Most subjects have damage disabled. The guard and injury panels set specific damage levels. The damage duel and stock damage benchmarks allow injury and death.

[The catalogue](cases.sqf) gives the exact zero-based lane order. [Order dispatch](order.sqf) distinguishes three questions.

- **Unloaded engine** (`native`). Neither bCombat nor CBA is loaded. The normal comparison uses COMBAT, a single `doMove`, disabled targeting, cleared watch and a 20 m/s cap. These selected native commands approximate a reactive move. The `free` control retains targeting. [Follow-up actions](after.sqf) and [replacement orders](induce.sqf) run only in the specified arms.
- **Fixed destination** (`detail`). The registry receives a cover task with the same shelter and either the `hit` or `incoming fire` reason. This bypasses cover selection and its initial permissions. Everything from task admission onward uses the loaded mod, subject to the specified mission variants.
- **Event and selection** (`detail`). In `events`, `real` and the first three `length` arms, names containing `Hit` call the existing hit handler once with magnitude 0.1. This models the callback without wounding the actor. The other arms rely on the incoming stimulus. A lane named `natural` always uses this latter route. The solver can choose a different point. Inspect `trigger`, `via`, `firstLeg`, `chosenDistance` and `chosenOffset` before attributing the outcome to an intervention.

The duel and rescue panels leave both the timing and the choice of action to the AI after mutual reveal at 40 m. The opponent has PATH disabled. Only the subject's side runs bCombat. There is no scripted burst, hit or move. Count `duelShelter` only before either death and before ten seconds. Check actual `Hit` callbacks separately from impacts.

The loaded setup uses CBA, the mod danger FSM, default settings, full detail (`bcombat_degradation_distance = -1`) and west as the subject side. [Mission wrappers](variants.sqf) log calls, feature state and restoration. They are shared by the controls. `length` and `events` also use a generated copy of the pinned cover function. [The launcher](launch.py) checks the file hash and the unique condition it changes. Only the marked `launchHit` subject can enter the existing launch on a hit. No PBO source or task registry in the checkout is changed.

## Panel key

| Mode and panel | Contrast |
| --- | --- |
| `native stimulus isolate` | Captive, engine meter held at one, quiet contact, distant passes and four burst durations. The second panel adds removal before the order, meter reset and a captive source of near passes. |
| `native notice noticeBend lateNotice` | No scripted reveal, initial strength 1, 2 or 4, or strength 4 just after the order, one tick, 0.5, 1 or 2 s later. The second adds a barrier. The last issues the order at 1.5 s. Initial boosts stay at contact. Later boosts move with the order. |
| `native gaps` and `detail gaps` | Three fixed assignments per duration, 5, 8 and 11 s, behind a barrier. Native repeats weak Up through 11 s. Loaded uses the ordinary hit-labelled task. Compare within mode. |
| `native release releaseUp` | Stop at 2, 5 or 8 s with the opponent present or deleted. Also 11 s, quiet and quiet deletion. `releaseUp` adds a barrier and repeats weak Up until 8 s. Compare within each panel. |
| `native free orders` | Targeting, behaviour, AI features, stance, watch, speed, combat mode and destination modes. Check observed mode duration. |
| `native hold` | One-time and repeated individual BLUE, group BLUE, firing and targeting controls. Check `blue8` and the actual shot count. |
| `native sequence sequenceBend` | Direct destination alone, in the same frame as the move or on later ticks. The second panel has a barrier. |
| `native window delay bend recover` | FSM and behaviour changes held to first path, movement or end. `delay` commands at 1.5 s. `recover` changes only subjects still close to the start at 2.5 s. |
| `native terrain navigate posture` | Barrier, captive and quiet controls, behaviour, FSM and repeated weak stance requests. |
| `native avoid avoidBend avoidLate` | Behaviour through the first path, sustained behaviour and targeting or AI controls. Later orders in `avoidLate`. |
| `native timing pulseLate ready` | Immediate return, next tick, first path or first motion. `timing` and `pulseLate` have a barrier. `ready` removes the screen and assigns a visible target at 8 s. |
| `native boundary boundaryBend` | [Timing controls](boundary.sqf) around the original order and path callback without changing AUTOCOMBAT. At 11 s disable AUTOCOMBAT for every arm and issue group SAFE, then strong STEALTH at 12.5 s. Use only the first 10 s for movement comparisons. |
| `native induced` | A 4 m replacement move at 1.5 s, then check the actual state at 3.2 s and vary the retry. A different destination is a diagnostic control. |
| `detail task route obstructed real` | Initial fixed tasks, event handling, short and long travel, quiet moves, barrier, longer hop, FSM and AWARE. |
| `detail pressure upright` | Hops off throughout. [Remove accumulation, posture refresh or targeting locks](ablation.sqf), or travel crouched. `upright` has a barrier and includes resetting the weak stance to AUTO at native dispatch. |
| `detail stalled` | [Watch for slow progress](stalled.sqf) after dispatch, with a single same-point retry, behaviour change, both or a one-time crouch. The early change has its own lane. |
| `detail duel duelDamage` | Autonomous contact across three layouts. The first compares stock, a brief behaviour change and a longer clearance check. The second allows damage and uses stock movement throughout. |
| `detail rescue` | Autonomous contact with a barrier. Use the actual goal, check the active order and recent cue and require 1.2 s of steady rest. Dry-run the existing 12 m hop probe on qualification. |
| `detail machine machineBend machineCue` | [Derived test soldiers](formation.py) in a temporary copy of the build. [Check the inherited values](verify.sqf) at runtime. Keep direct hops off and sample `formationTask`. |
| `detail machineCueBend` | The same danger and formation controls as `machineCue` with the obstruction across the route. |
| `excluded shortOrder farOrder farKnown` | CBA and bCombat loaded, both sides outside bCombat. [First received cue](first.sqf) issues the only move. The test disables targeting and clears watch. No forced speed. Compare 5 and 14 m, opponent 25 m away, 9 s stimulus. Only the third panel scripts a reveal. |
| `detail routeFirst routeLive routeGuard` | [Inspect one early path](review.sqf). The fixed cases rotate the same three geometries as `light`. The autonomous cases all use a barrier. The guard cases inject later instructions or limits in the path callback, or omit the burst. |
| `detail race` | [Replace a Move](orders.sqf) in the first path callback or just before the decision, or leave it alone. Observe only, try the recovery, or also require exactly one MOVE event from the group since the original order. |
| `detail attention attentionLive` | Start with a scripted reveal, none, or none with the [reveal helper](perception.sqf) skipped for that individual. The first panel uses fixed moves, the second has autonomous contact. |
| `detail signal signalLive` | [Separate knowledge and attention commands](signal.sqf) on a blocked 14 m route with fixed or autonomous contact. Read the actual command counts. |
| `detail revealOn revealOff` | Autonomous choice on the three `duel` layouts without the scripted reveal for the subject. Toggle the normal Enhanced Threat Reveal setting for the whole mission. |
| `detail answerOn answerOff` | Same switch. Remove the walls at 8 s. At each of 40, 90 and 160 m compare 7 m open, 14 m obstructed and the latter with a brief change to individual behaviour. Log contact information, throws and ordinary firing separately. |
| `detail freshOn freshOff freshSignal` | Hostile throughout. Physical screens separate the two subjects until the start. The first two panels use three examples each of stock, restoration after a path and restoration within the path callback. The third repeats the helper comparison. |
| `detail freshEarlyOn freshEarlyOff` | The same screens and the same behaviour comparisons. Only the opponent receives a scripted reveal at the start. |
| `detail freshEarlySignal freshEarlySense` | Give the opponent the same advantage. The first repeats the helper controls. The second varies the helper at 25, 40 and 90 m. Keep normal writes, skip boosts during personal sight in the past 0.5 s or skip them for a second from the first attempted write. |
| `detail freshEarlyOrigin freshEarlyRadar` | Same first contact at 40 m. Vary whether incoming fire, hearing and the danger queue can make knowledge writes through the helper. Keep gaze. The second panel also turns CQB Radar off. |
| `detail freshEarlyRisk` | Return to the 25, 40 and 90 m starts. Both AIs can be wounded or killed. Let the helper write normally, keep only gaze or skip the first second of knowledge boosts. |
| `detail contactBreak taskBreak` | [Stop a close burst after observing a real halt](interrupt.sqf). The first uses a natural incoming-fire request, the second a fixed hit label. |
| `detail suddenOn suddenOff` | Repeat the 15 m interruption comparison from behind two screens with no captive transition or scripted knowledge on either side. Use normal Enhanced Threat Reveal, then disable it. |
| `detail suddenStop contactStop` | Wait until after a step. Continue the original stream, pause for 30 ticks or end it completely. Start from behind screens in the first comparison and with the usual reveal at contact in the second. |
| `detail suddenGroupOn suddenGroupOff` | Same close start, 11 s without interruption. Run the soldier alone, as leader with a stationary member, or as a member under a stationary leader. |
| `detail suddenGroupChoice` | Repeat the group test with Enhanced Threat Reveal enabled, comparing ordinary travel, the 18 m limit and a second existing finalist in each role. |
| `detail suddenSignal suddenOrigin` | Same screened start with the full uninterrupted 11 s burst. Separate the helper's commands and the sources of its knowledge writes respectively. Only the explicit reveal control in the first panel is told of the source. |
| `detail suddenFixed` | Repeat `suddenSignal` with the same outdoor goal 14 m away for all nine lanes. The soldier still decides whether and when to move. |
| `detail suddenGate` | Same fixed goal and uninterrupted fire. Vary how early the helper can write knowledge. |
| `detail suddenMeter` | Same fixed goal. Compare [suppression, targeting and travel posture](ablation.sqf) with and without the knowledge boost. |
| `detail poke pokeAware` | After a detected live halt, try [the console commands](poke.sqf) separately. Keep firing. The second panel holds AWARE by disabling AUTOCOMBAT before the hit-labelled move. |
| `detail snapTask suddenSnap duelSnap` | Let the existing task check one extra route to the same point after a slow halt. Use the fixed hit-labelled move, surprise close stream or known AI duel respectively. |
| `detail snapHold suddenHold` | As in the first two extra snap comparisons, but wait for 2.5 s without the task recording 0.4 m progress. |
| `detail suddenSnapOff suddenHoldOff` | Repeat the two surprise encounters with Enhanced Threat Reveal off before contact. Measure attempts on moves that might otherwise go well. |
| `detail snapRace` | Challenge an extra check with a scripted mission Move. Observe what happened to the replacement as well as to the original task. |
| `detail finishContact finishTask` | Repeat the interruption test, independently bringing forward the native leg's timeout on some lanes. Count ordinary firing, turning and progress separately. |
| `detail close` | Keep the close stimulus going without interruption. Let the soldier choose a response. Compare ordinary movement with restoring the initial behaviour on the next observation or in the first path callback. |
| `detail modes` | Fixed 14 m blocked route. Test alternative individual behaviours through the first path callback, including a write of the original mode. Check both the immediate result and the mode just before restoration. |
| `detail walls wallModes` | Repeat `close` and `modes` with a [wall intersection check](sweep.sqf) every frame. |
| `native wallQuiet` | Same frame check with a captive stationary source, no burst, COMBAT, AWARE, CARELESS or a later direct order as a collision control. |
| `detail wallEnds duelEnds` | With a 15 m continuous stream or autonomous contact at 40 m, compare ordinary cover selection to two variants that consider access to a wall. Each includes the frame check. |
| `detail wallRank duelRank` | On the same two layouts, keep the preference for a clear route when [comparing objects](observe_slots.sqf). Observe all final cover scores and which point actually ran. |
| `detail wallMargin duelMargin` | Compare the original choice, the new ranking and the same ranking conditional on protection 0.5 m short. |
| `detail wallSpan duelSpan` | Compare ordinary selection with the half-metre margin, then sample four more points using the wall thickness and the same margin. |
| `detail wallRay duelRay` | Try four additional positions projected from the perceived threat through the end of the wall. Compare 0.50 m and 0.30 m of stopping margin. |
| `detail wallTurn duelTurn suddenGroupTurn` | Test two more corner plans per nearby wall with the usual travel limit. Check whether a solid obstruction occupies the last metre of a rewarded approach. |
| `detail concreteSpread stoneSpread` | Replace one of four points eligible for a turn. Keep the short planner. Test at the original angles and new angles. |
| `detail concreteDepth stoneDepth` | Keep the route limit, margin, number of proposals and score the same. Move the four potential turning destinations deeper behind the wall. |
| `detail concreteTiming stoneTiming` | Repeat each bearing with the same short-turn scoring throughout. When necessary check an 18 m route on the first length refusal or after a slow halt. |
| `detail concreteAngle stoneAngle` | Keep the 6 m barrier and compare three source bearings, two wall orientations and travel in both directions. The second panel uses the longer stone wall. |
| `detail turnCourse` | Apply the two 12 m corner comparisons to the 36 shifted wall layouts from `wallCourse`. |
| `detail wallTrip duelTrip` | Keep the ordinary goal choice and checks. Test the existing corner planner with two longer total distance limits after a length refusal. |
| `detail trace` | Run the [console capture](trace.sqf) on the first site and compare its first callback and live cover readout with the independent server observer. |
| `detail wallChoice` | Give the 18 m corner check a chance on one existing runner-up as well as on the highest-scoring outdoor point. |
| `detail wallCourse` | Repeat `wallChoice` on 36 different approaches per map. Each rotation puts the three treatments at each of three distances to the barrier. |
| `detail switch switchBend light` | Compare first-tick AWARE, first-path SAFE or CARELESS, with and without an obstacle. `light` includes an 18 m open leg. |
| `detail edge` | The three `light` geometries with the individual change restored by the next observer tick after a path, the next frame or the path callback itself. |
| `detail walk` | Same geometries with direct hops disabled. Stock travel, restoration on the next observer tick after a path, or restoration inside the callback. |
| `detail events length` | Full cover choice and the difference between allowing an initial launch after a hit and allowing a longer checked hop. `length` also has fixed 12, 13 and 18 m controls. |
| `detail resume` | The same arms as `events`, with the screen removed at 8 s. Targeting and subsequent fire are left to the soldier and bCombat. |
| `detail guards corners` | [Locks and interruptions](guards.sqf), straight and bent clearance tests and a wider obstacle. |
| `detail roles rolesBend lightRoles override` | Solo, leader, subordinate, competing behaviour and mission instructions. |
| `detail injury` | Set damage before calling the hit handler. Compare three damage levels with and without the unit behaviour change and the longer straight check. |
| `detail range bearing` | Source at 20, 60 or 150 m, or at three bearings with the screen facing it. |

`care` in the loaded panels changes the individual to CARELESS with AUTOCOMBAT saved and disabled. `light` leaves AUTOCOMBAT alone. Both check the feature was enabled, skip engine ATTACK, and intervene once at native travel. They restore on the first observation after a path callback, loss of the move or a one-second limit. That callback can describe a partial or unrelated route. A direct hop may precede or follow a native leg. `long` and `stretch` allow one straight clearance test up to 16 m after a length refusal. `bendHit` and `farBend` permit a second attempt with the existing corner search at 16 and 18 m respectively. `longerTrials` counts extra attempts. `longerLegs` is the first extra result's leg count, if recorded. Zero means refusal. It takes a two-leg result to establish that this planner proposed a corner. Check `via`, `touched`, `through` and screening separately.

The `ray` and `step` variants keep the first four [wall proposals](ends.sqf). They add four along the direction from the perceived contact through the midpoint of the far end of the wall, 1.40 and 1.95 m beyond it, each extended 0.25 and 0.50 m along the soldier's approach. They ask for protection both at the goal and short of it. The latter distance is 0.50 m in `ray` and 0.30 m in `step`. Each still requires a clear straight leg. These distances were chosen after examining the first VR landings. Check actual protection in each direction and on the second map separately.

In `wallChoice`, the first two arms are ordinary selection and an 18 m corner limit. [The third](choice.sqf) tests that same limit before commitment if an outdoor point is currently winning with a second full hard finalist on a different object within eight points. It requires a sampled route for the alternative. A geometry or length refusal on the first opens a check on the second. The latter has to pass the existing hop planner and still give protection 0.50 m short along its final leg to receive eight points. The normal comparison then continues. The winner still needs a fresh plan at dispatch. Check `runnerTests`, `runnerCredit`, `runnerChosen`, `runnerReason`, `longerLegs` and `via`. The first diagnostic interval in `runnerCost` uses elapsed milliseconds. Check the simulation frames spanned in `runnerFrames` before interpreting any timing.

For `wallCourse` and `turnCourse` run twelve rotations each. `obstacleAt` is 4.5, 5.5 or 8 m along the route. `lateral` is −1.2, 0 or 1.2 m from the straight line, changing every two rotations. `facing` is 90° for six rotations, then 270°. The subject's direction alternates. The fixture sets the centre again after rotation. The reader checks the actual placement, confirms the wall itself blocks the route and three transverse rays within 1.5 m of the centre, then uses its observed centre for the crossing estimate. `sweep` measures the actual geometry every frame. These layouts differ from the 6 m barrier used to develop the comparison.

For `concreteAngle` and `stoneAngle` run eight rotations each. They share the three scoring choices from `turnCourse`. Keep the far screen, start and barrier centre fixed. `shapeBearing` measures the offset in degrees from the original direction to the source. Positive means toward the destination side, negative toward the other side. The actual source is 15 m away. Each mission has all three choices at −20°, 0° and +20°. The barrier faces 90° for four rotations and 270° for four. The reader checks the observed model, line, width, bearing and centre. The observer draws no conclusion about the strength or shape of the wall from its class name.

The `concreteTiming` and `stoneTiming` panels repeat those eight rotations. Use `routeCheck` for treatment. All three arms per angle use the full `clearTurn` scoring rule. They all keep the ordinary planner at 12 m for scoring. The ordinary arm only observes. Early allows a single 18 m attempt at dispatch if the ordinary two-argument check refuses the first trip on distance. The late arm allows that limit at the one-second extra snap check below. The initial solver remains autonomous. The frame observer starts watching for a halt after tick zero, independently of the task checks. Use `longerTrials`, `longer` and `refused` for the early test. The opportunity recorded in `extensionAt` is observational in the first two arms.

The `concreteDepth` and `stoneDepth` panels repeat the first eight rotations with the same scoring as the timing tests. The ordinary distance limit stays at 12 m throughout. Use `depthShift` to see which extra distance perpendicular to the far face is used for the four points eligible for a corner check. Try the usual 0.40 and 0.12 m, then each increased by 0.50 m, then by 1 m. The two distances past the end remain 0.70 and 1.20 m. This tests whether a larger margin for the landing would help without doing more checks. The reader checks the actual pair of offsets for each set of submitted points.

In `concreteSpread` and `stoneSpread` run 16 rotations per panel and map. Rotations 1–8 repeat the wall and source placements of the depth panels. Rotations 9–16 repeat the orientations with 15° offsets in place of 20°. Each includes the zero-angle condition. Use `spacing` for assignment. Compare ordinary selection, both score changes with the ordinary eight points, and the same scoring with one of the eight points replaced. The second proposal eligible for a corner check moves from 1.20 m past the end and 0.40 m from the far face to 0.70 m past the end and 0.90 m from that face. In all cases the cap stays at two corner checks per object. These tests leave the existing 12 m limit and snap logic intact.

In `duelTrip` and `duelTurn`, all scripted changes finish at contact. After the first sample the [same observation code](snapshot.sqf) runs from an `EachFrame` handler at 10 Hz. In `wallChoice`, `wallCourse`, `turnCourse`, `concreteAngle`, `stoneAngle`, `suddenGroupChoice`, `wallTurn` and `suddenGroupTurn`, that clock drives the close stream as well as the readouts after the initial tick. These panels can trigger multiple simultaneous corner checks. The first pass showed that scheduled scripts sometimes missed a deadline. A separate handler continues to check geometry every frame. The same 200 ms maximum sampling gap applies. The reader requires a complete frame clock record in those ten panels, both spacing comparisons, both depth comparisons, both timing comparisons, both mid-route interruption comparisons and all eight extra snap comparisons below. In the last two sets the same clock drives observation and any close stream after the first sample. The task and planner still run in their normal execution context.

The `route` comparisons named above use `observeHit`, `sameHit` and `adjustHit` as treatment labels. In `routeLive` the actual trigger still comes from the AI encounter. All three record the same eligibility decision on the next observation after the first native path. One observes, one repeats the same travel command, one briefly changes behaviour and repeats the command. The last one restores on the same schedule as `light`. The test never asks for a second recovery. Inspect `review`, `reportError`, `retried` and `tried`. The first error is measured against the real leg's goal. The general `pathError` column measures against the fixed scene reference.

In `race`, `pending` lists the group command labels already seen by review time. `alternatePlan` counts a sampled destination within 2 m of the replacement, and `alternateNear` measures actual travel to within 2.2 m. These are local mission commands, with one soldier in the group.

In `signal` and `signalLive`, the launcher checks the hash of the pinned helper and wraps only its two `reveal`, two `glanceAt` and one `doWatch` statements. The lanes keep all writes, only knowledge, only gaze, neither, knowledge only when increasing the scalar, knowledge only while outside a cover move, knowledge only after the first 0.5 s, neither with a scripted reveal, or everything plus the brief individual behaviour change. Gaze remains enabled when only the knowledge timing changes. The short delay starts at the first attempted write. The CQB radar and native senses remain available. Only the eighth lane receives a scripted reveal of the opponent. In these and other autonomous cases a label ending in `Hit` describes a treatment. Read the observed trigger.

The `fresh` panels run for 28 s to allow the two AIs to discover one another. Both start with zero `knowsAbout` on the other and a blocked torso ray. Both are hostile. The stationary opponent turns to face the subject as the screens are removed. The first new sight timestamp and the first side classification of EAST are separate observations at 5 Hz. `freshSignal` keeps the explicit reveal control in its eighth lane. With no initial reveal a long wait before an order is common. Use `travel`, `observed10`, `move10` and `moveStand` in these cases. The first two describe the actual order time and whether the observer followed it for ten seconds. The last two count shelter within that interval and a quiet upright pause within its first eight seconds while the owner is still moving. A missing order or a short observation leaves `move10` blank.

The source comparisons use the caller's local variable in the synchronous SQF call stack. [The wrapper](signal.sqf) leaves all three event handlers running. The first eight lanes cover every subset of the three sources. The last permits all three and briefly changes behaviour at dispatch. The reader checks each intercepted command and rejects an unlabelled caller. `viaPass`, `viaSound` and `viaQueue` count permitted knowledge writes per source. `boostSource` gives the first. Direct writes in the CQB loop are outside this instrumentation.

In `suddenFixed`, `suddenGate` and `suddenMeter` the same wrapper substitutes the fixed goal and screen for the winning outdoor point just before the normal dispatch checks. The selected score still belongs to the proposal. Compare `proposedDistance` with `chosenDistance` and check `trigger` and `via`. This intervention removes a change in destination as an explanation for movement differences. It cannot control every difference in the soldier's state at dispatch.

The nine `suddenGate` arms permit knowledge writes as usual, after 0.1, 0.5 or 1 s, from first native dispatch, from the next path callback after dispatch, when `knowsAbout` is already positive, outside a 0.5 s fresh sight window, or never. The timer starts on the first attempted helper write. None queues a boost for later. Each evaluates the next normal opportunity. Gaze stays active. The order and path tests would skip boosts indefinitely if the event never came. Treat them as timing controls.

In `suddenMeter`, compare all commands and gaze only, first with ordinary accumulation, then with that function returning false. This also changes suppression reactions. Three more arms keep the knowledge writes but remove later travel stance output, request Middle, or keep the targeting features respectively. The last two reset the native suppression meter every 100 ms for 11 s, to zero with all commands or one with gaze only. This controls the observed values. They can change between samples. Direct hops stay enabled.

The `suddenGroup` tests put a partner 8 m behind the start in the second and third sets of three lanes. This is the same partner control as in the roles study. The partner cannot move, target or fire. During setup, the group panels add a third raised screen and temporarily disable HEARING on all actors. The reader requires a blocked eye line to each west soldier, checks the temporary locks and requires hearing restored on all actors before removing the screens in the contact frame. The mission releases a temporary speed hold on the subject at contact in all three roles. It checks that both partners had zero scalar knowledge of the opponent and an obstructed torso ray before the screens came down. The source is not told of either soldier. The observer checks the role and records the partner’s knowledge at 5 Hz. `partnerFirst` and `partnerFull` show the first positive and full reading in these observations. It cannot identify which member first acquired the information within a frame.

In the original interruption panels (`contactBreak`, `taskBreak`, `suddenOn`, `suddenOff`, `finishContact` and `finishTask`) all lanes start with an 11 s burst directed at the original position, with damage disabled. From the first second through seven seconds the observer checks for a live exposed MOVE, a steady upright halt of at least one second and at least three distinct near or impact event times within 0.6 s. The first such observation sets `atMark`. Even arms skip 30 ticks of stimulus and then resume. Odd arms continue. The reader checks actual emissions against the scheduled ticks. `cuesAfter` counts distinct near or impact timestamps 0.2–2 s later. `startInHalf` requires 0.2 m displacement at over 0.5 m/s within half a second. `movedAfter` and `gainedAfter` measure 0.8 m displacement and progress towards the actual point within two seconds. An empty `silence` is an unqualified trial.

In `suddenStop` and `contactStop` the observer waits until movement has begun. It also requires 0.8 m displacement from the start throughout the pause. The last chance to intervene is tick 60. The same soldier must still have a live order and have received recent cues. In these panels `silence` records whether any interruption was made. Use `stopArm` for the [three assignments and outcome measures](#reading-the-evidence). The observer stays active through the original 14 s window, including after the last emission.

In the two deadline panels the same test also marks arms 2, 3, 6 and 7 to expire on the next normal task poll for that goal. The launcher inserts only this conditional deadline change into the pinned cover task. It leaves admission, interruption checks, cleanup, return to formation and the other deadlines intact. `shorten` records assignment on qualification. `expiredAfter` and `releasedAfter` give the actual delays from the mark to deadline intervention and owner release. `turnedInHalf` requires a heading change above 20°. `targetAfter`, `lowerAfter` and `firingAfter` show both targeting features enabled, a crouch or prone stance and ordinary firing respectively in the following two seconds. A throw does not count as a response here. An earlier timer is a diagnostic intervention. This comparison cannot separate the effects of individual cleanup commands.

The console panels use the same halt test but **never** interrupt the burst. Immediately after the qualifying sample the mission either does nothing, resets the native meter once, orders a point 8 m east, removes the speed cap, restores targeting, repeats the goal, orders a point 8 m west, shifts the destination 1.2 m along the far wall or orders the end of the nearer wall. These external orders deliberately leave the original cover record alone. `gainedAfter` still refers to the original goal. `pokePoint` and `pokeSafe` measure proximity and screened proximity to the requested point over the remainder of the run. Measure order replacement and release too.

In the outdoor selection panels, `prefer` uses the [original eligibility and clearance check](../../../../addons/main/lib/hop.sqf) to compare full hard cover points on a wall within 12 m. A clear straight trip earns eight points, the size of the existing approach bonus, only while choosing a point for that object. The ordinary utility comparison between objects receives the unchanged score. `ends` also submits up to [four positions near the far end](ends.sqf) to the normal candidate checks. It discards the added points unless they have full protection and a clear trip. The [launcher](launch.py) instruments a hash-checked copy of the outdoor evaluator. Neither variant changes the movement commands or the 12 m limit. `checkedSlots` counts evaluations, including repeats. `clearChoice` and `addedChoice` indicate that the intended point matched a cleared point or a cleared additional point. Check `via` for the actual command.

In the two ranking panels `natural` and `ends` are unchanged. The `rank` lane also retains the eight points in the comparison with other objects. `selectedScore` reports the final cover score matching the first observed goal. `accessTerm`, `approachTerm` and `routeTerm` are respectively the experimental credit, the existing bonus for protection short of the point, and the existing credit for screening along the straight line. Eight points makes the effect easy to detect. Its value was chosen for the experiment and has no claim to be the right trade-off in play.

In the margin panels, withhold the extra credit and discard any extra point unless it also passes the normal close protection test at both 0.60 and 1.35 m height at a point 0.50 m back along the straight approach. `shortRefusal` counts these failed checks. The existing one-metre approach bonus still applies independently.

In `wallSpan` and `duelSpan`, the wider set keeps those four positions and adds four more in wall coordinates. They extend to the side away from the perceived threat, up to a full wall thickness off its centre line. The extra trip still needs to fit the same straight hop, including the landing margin. Every proposed point uses the normal terrain, occupation, protection and reservation filters.

In `wallTurn`, `duelTurn`, `suddenGroupTurn` and `turnCourse` the first four points remain. Another four are 0.70 and 1.20 m beyond the end, and 0.40 and 0.12 m past the long face away from the perceived contact. Both `endTurn` and `clearTurn` allow the original corner planner on the first two of **these additional points** that reach the full hard check, per nearby eligible object. Each plan must still fit 12 m. Protection is checked 0.50 m back along the last leg. The eight points apply at both levels of comparison. Inspect `cornerTest` for evaluations and `nearBend` for matching chosen points. `cornerMs` sums the elapsed time in milliseconds for the extra corner checks and their landing checks. Use `cornerFrames` to distinguish an interval that crossed a simulation frame. Neither field times the entire decision.

In both arms a separate check applies to regular candidates with a rewarded approach but an obstructed trip. Does the last metre of that straight approach fail the existing box check at a 0.40 m margin? `blockedFinal` counts such cases. Only `clearTurn` removes their existing approach credit, counted in `deniedCredit`. The ordinary solver can still choose the point. This tests one reason for a scoring advantage. A negative box check alone cannot establish whether the engine could reach the spot.

For `snapTask`, `suddenSnap`, `duelSnap`, `snapHold`, `suddenHold` and the two Off controls the launcher inserts [one extra gate](snap.sqf) before the normal snap in a hash-checked copy of the task. It logs one opportunity per actor. `extensionLimit` is 0, 12 or 18 m in successive arms. Zero observes only. `extensionAt` is the first check. The task uses its own movement and ownership state. It never reads the measurement of the visible pause. `extensionAfterMark` records whether the observer already marked that pause. All close streams in this comparison continue on a mark. There is no such intervention or mark in the duel.

`extensionWhy` is the extra planner's refusal or `observe` for the control. An empty field can also mean no opportunity, so check `extensionAt` first. `extensionReady` requires a plan and valid travel at the recheck. `extensionStart` requires a subsequent moving record for a snap. `snapped` also counts ordinary snaps. `extensionStep`, `extensionGain` and `extensionLiveGain` measure at least 0.8 m displacement, gain toward the original point and gain before release while owned, respectively, within two seconds of the opportunity. Leave short observations blank. The cost captures elapsed milliseconds, including any scheduling delay. Check `extensionFrames` and `extensionDuration` alongside it.

The task checks once with over 8 m and at most 18 m left, after the normal startup delay, when speed is at most 0.5 m/s. It needs at least one second since a recorded 0.4 m movement, 2.5 s for the three Hold cases. `extensionStill` measures that interval. A long interval does not imply continuous stillness or exposure. The printed position and goal each have six significant digits. On Altis, up to 0.05 m of rounding on each axis of each endpoint is possible. The reader allows up to 0.15 m on the reconstructed distance at those coordinates. The task uses the engine distance directly.

In `snapRace` the single-member group is observed before the original command. The same fixed move and one-second condition apply. Arms 0–2 ask for a replacement just before planning, arms 3–5 just before rechecking permission, and arms 6–8 leave the order alone. In each triplet observe, allow the 18 m plan with the task's checks or additionally require exactly one MOVE in the group history. Read `replacement`, `pending`, `alternatePlan` and `alternateNear` as in `race`. A scripted order is issued only when the extra check qualifies. The last position can be near the alternate point even in a no-order control.

## Reading the evidence

[The reader](summarize.py) checks the build, mission verdict, clock, assignment, setup, delivery and end counts before reporting a lane. An engine timeout, damaged log, missing near stimulus, unplanned feature change or sampling gap over 200 ms can invalidate a panel. Keep rejected logs separate. A soldier timing out inside a successful mission is a measured failure. Inspect the diagnostic listing even after the harness passes.

- A normal panel records 140 samples over 14 s at nominal 100 ms intervals. Sample times are relative. Event records use mission time, so subtract the first value after `clock`. The last position is about 13.9 s, or 27.9 s in a screened encounter. No observed crossing by the end is right-censored.
- `firstStep` is 0.8 m horizontal displacement from the order position. `firstGain` is a 0.8 m reduction in remaining distance. `still3` can include a turn. `pause8` is the longest upright exposed pause through 8 s with no hop, no shot increment, speed at most 0.5 m/s, displacement at most 0.4 m and yaw within 20° of its start. Pauses can begin after a first step.
- `rest8` is the longest continuous interval through 8 s at less than 0.3 m/s with MOVE and over 2.2 m left, including turns, firing and other postures. `rest2` and `stand2` indicate at least two seconds under the broad and quiet-upright definitions respectively. The normal observation origin is the stimulus. For the delayed native orders it is the 1.5 s issue tick. In the excluded panels `cueTime` records when the first near event actually issued the order.
- `midPause` flags a longest qualifying pause of at least two seconds that started after `firstStep`. `restart2`, `restart5` and `restart8` apply only when the last ten samples were exposed, at rest and within 0.4 m of the final pre-check point, with more than 2.2 m left. A one means a gain of at least 0.8 m in the next 20 samples. The matching `depart` fields accept displacement in any direction. Blank means ineligible.
- In `suddenStop` and `contactStop`, `stopArm` follows the zero-based arm modulo three. Zero continues, one interrupts for 30 ticks and two stops. Unmarked soldiers receive the full stream. A mark must occur by tick 60 with at least 0.8 m displacement from the starting point throughout the preceding upright pause. `start4` requires a 0.2 m displacement and speed over 0.5 m/s within four seconds after the mark. `moved4` requires 0.8 m in any direction. `gained4` requires 0.8 m toward the marked goal. `gainedLive` allows all remaining time on the order. These comparisons end when the sampled task is no longer moving or releases. A new task cannot supply the gain. `cues4` covers distinct near or impact times from 0.2 to 4 s. `pressure4` is the last mod reading between 3.8 and 4 s on the live move.
- `shotAfter8` is the first sampled increase in the soldier's shot count after the eight-second observation. `shotDelay` measures from 8 s. It includes any remaining travel, turning and time spent without a target.
- The generic counter uses `FiredMan`, which can include a throw. In `answerOn` and `answerOff`, `ordinary` and `response` use a separate event label to exclude throws. The first gives the earliest ordinary shot. The second gives the wait after the actual wall removal. Check `throws` and the number of observed responses before comparing times. Neither measure can establish accuracy.
- `shelter10` requires the body within 2.2 m of the **fixed** reference and the observer ray blocked in the same sample by 10 s. `near8` ignores the ray. `chosen10` uses the solver's initial point when available. `moveChosen10` starts its ten seconds at the first move. `atEnd` and `chosenEnd` require both conditions at the last sample for the fixed and chosen goals respectively. `screenedEnd` checks only the ray. Screening uses the benchmark torso proxy, with a lower point when prone and a cached view from the same place after source removal.
- `chosenRun` is the longest uninterrupted stretch of screened samples within 2.2 m of the actual point starting by 10 s. Stop at either death. `chosenStay` requires that stretch to last at least a second. `chosenAtRelease` uses the first sample at or after the first owner release. `chosenNearEnd` ignores screening at the final sample. Comparing all four can distinguish a passing glimpse of safety from sitting behind a wall.
- `cross` estimates lateral offset at the barrier plane by linear interpolation. `centre` flags a crossing within 1.5 m of centre. This catches obvious clipping. Passing outside that band cannot certify collision safety. Logged path lengths add the sampled distance to the first waypoint and the distances between reported points. They describe callbacks, without guaranteeing the route was followed.
- The frame checks first verify that a ray in each direction hits the exact barrier object. When the actor moves near that plane, the extra observer tests the segment between adjacent positions 1 m above the feet. `touched` records contact with the intact wall. `through` requires a forward crossing with an independent transverse ray hitting the wall there. `pierced` requires both within 0.6 s and 1 m laterally plus travel over 0.75 m beyond the plane. `hopCrossing` records whether a hop was active at a solid crossing. These are tests on the recorded motion of a point. They cannot prove clearance of the whole model.
- `tried`, `restoredAfter`, `restoredByPath`, `launched`, `snapped`, `longer`, `refused`, `abandoned` and `timedOut` distinguish eligibility, execution and outcome. Counts of calls and events are not independent trials. Blank times mean the event was never seen.

- `duelChosen` requires screened proximity to the chosen point strictly before 10 s and before either death. A missing choice is a zero here. `duelShelter` uses the fixed reference. `aliveAt10`, `survived`, `otherSurvived` and `firstDeath` distinguish a surviving actor from a fatal early interruption. In damage trials use these instead of interpreting a long final stationary interval.
- For the two tests with an arrival margin the later observer logs `extraSubmitted`, `extraClassified`, `extraHard` and `extraFull`. They count additional proposals, proposals reaching the protection test, hard results and hard full-height results before trip clearance. These are evaluation counts. Earlier captures lack complete reporting of rejected positions and leave these columns blank. `legalSlots` counts successful clearance checks and `addedSlots` counts the extra points among them.

### Inspect a live example

[watch.sqf](watch.sqf) is a read-only sample. In a local debug session with the soldier already stored as `U`, put the file contents inside the braces of `[U] call { ... }` in a Watch field. Keep the same soldier selected. The expression reports a remote owner instead of presenting local data as authoritative. The dedicated `stalled` panel calls this same code and compares it with its telemetry at four seconds.

Read the values from left to right.

| Indices | Meaning |
| --- | --- |
| 0–3 | Mission time, current command, unit state and destination mode |
| 4–6 | Physical speed in m/s, horizontal metres left to bCombat cover (−1 when absent), hop active |
| 7–9 | Physical stance, last bCombat stance value and behaviour |
| 10–11 | Mod suppression level and native suppression reading |
| 12–14 | TARGET, AUTOTARGET and forced speed |
| 15 | Last owner record, including its time, phase, trigger, command and reason |

Compare several samples through the pause and after the last near event. The latest record might describe an earlier task. Check the distance and live hop flag alongside it. A negative forced speed commonly means no cap. If the move is live but the distance increases, watch the actual route before diagnosing a halt.

### Capture the whole pause

Store the subject in `U` on the AI owner before contact. Paste [trace.sqf](trace.sqf) into the local console execution field and execute once. Keep it out of Watch. It attaches a temporary `PathCalculated` observer, issues no orders and removes the observer on completion, death or loss of locality. It runs for 15 s, extending once to 31 s from the first observed building task. Look in that machine's RPT for `[cover trace]`. The movement samples are buffered until the end. Compare by the mission time in the record, since their RPT timestamps reflect the flush.

In a controlled local reproduction, aim at the affected AI and run `U = cursorObject` once. To record its knowledge of one particular opponent, aim at the opponent and run `BCR_contact = cursorObject` before starting the capture. Named Eden objects work as well. Keep both references fixed. Clear the optional reference with `BCR_contact = nil` after use. These selections are local to that machine.

- `path` gives mission time, network ID, number of points, last point's horizontal distance to the then-current cover goal (−1 when unavailable) and current command.
- `feet` gives time, network ID, subject position, heading, speed, metres remaining, command, state, destination mode, stance, behaviour, hop flag, bCombat and engine suppression, seconds since the mod's last recorded incoming cue, forced speed, TARGET, AUTOTARGET, AUTOCOMBAT and the latest owner record. The cue time is throttled by the mod. It cannot give a precise last-pass timestamp.
- Fields 21–26 are the bCombat goal, its type (1 for a building slot, 2 for outdoor cover, −1 if unavailable), the engine's current destination, MOVE, PATH and bCombat's last stance value. The type comes from the cover task arguments on the pinned build.
- Field 27 is empty without a selected contact. Otherwise it contains the contact ID, `knowsAbout`, both `targetKnowledge` flags, the sight timestamp, reported side and whether this is the assigned target. Field 28 is the local value of `bcombat_allow_reveal`. The same key means Enhanced Threat Reveal on `5354485` and Confirm Visible Contacts on `c4c1926`. Record the actual build alongside the capture. Samples can miss the order of writes within a frame. The optional contact supplies no information to the soldier.
- A path can belong to an earlier order. Check for a fresh cover record, the same subject, a continuing `MOVE` and a consistent goal distance. The capture cannot prove line of sight or which engine branch ran.

The [offline reader](read_trace.py) works with the owner's RPT. It accepts several complete captures in one file.

```sh
python3 -B docs/research/probes/cover_freeze/read_trace.py /path/to/owner.rpt
```

Read the times in mission seconds. The reader prints the sampled cover transitions, path endpoints and longest steady upright interval over 2.2 m from the goal. It separates `MOVE` from `moveTo` under an engine attack. The latter can be a long wait after drifting away from the goal. Both require an unchanged command, the same native cover record, no active hop, speed at most 0.5 m/s and displacement and heading within 0.4 m and 20° of the start. A logged `given again` splits the interval. Only the first such reissue is logged on this build. A sampling gap over 0.25 s splits an interval. The later gain is measured from the **end** of that interval toward the same goal, stopping the comparison at a gap, new record, change of command or hop. The cue is a timestamp from bCombat, which can be older than the last near event. The capture has no shot count or exposure test. An upright interval alone does not establish that the actor was exposed, silent or under continuous fire. Printed coordinates can differ slightly from those used by Arma. For a change of owner or an unrelated record during travel, check the raw samples.

### Comparing the separate perception candidate

Keep the same master checkout and a separate output directory. With `--candidate` the launcher builds gameplay revision `c4c192626997d7969818e45b014b2ad421cff423` from Git through the harness A/B builder. The normal loaded runs use `5354485`. The two builds have identical mission slots, test helpers and description. The candidate needs its own observer for cross-trial hearing and omits the retired CQB setting from the bootstrap snapshot. The mission checks for the corresponding focus function and missing setting. `revision` separates the measurements even though both builds report the same version string. This comparison includes all gameplay differences between the revisions.

For instance, to repeat the sudden-contact comparison without changing the checkout, run the candidate after the master sample.

```sh
python3 -B "$p/launch.py" "$out/candidate" detail suddenOn --candidate --repeat 9
python3 -B "$p/summarize.py" --csv "$out"/candidate/*.rpt > "$out/candidate.csv"
python3 -B "$p/../records.py" --check-engine "$out"/candidate/*.rpt
```

For `suddenOn`, use `atMark`, `stand2` and `chosen10` as distinct outcomes. A marked soldier may subsequently recover. Time starts at the stimulus even if the task starts late. In a `fresh` encounter compare `moveChosen10` with `observed10` and the number of orders. Leaving the orders out of the denominator can hide a difference in who decides to move.

### Transferring a task to a headless client

The [handoff mission](handoff.sqf) runs separately. One server and one [headless client](peer.sqf) each keep [local observations](observe_owner.sqf). The trial has no opponent. Six solo soldiers receive 14 m outdoor hit-labelled tasks. Transfer the groups at dispatch, except for one delayed until after restoration. A deliberate delay to the callback check in one lane exercises the one-second limit. A separate mission-issued CARELESS is a positive control with no experimental restoration. Upon loss the test removes the original observer and drops its local timer. It never restores the now-remote soldier. Compare the open window on loss, the new local state and the state 1.5 seconds after the server regains ownership. Timings on different machines are not subtracted from one another.

```sh
python3 -B "$p/launch.py" "$out/transfer" detail handoff --repeat 12
python3 -B "$p/launch.py" "$out/transfer" detail settle --repeat 6
python3 -B "$p/check_transfer.py" "$out"/transfer/*.rpt
```

In `handoff` rotations 7–12 delay the transfer request for the one-second and mission controls until at least 0.35 s from dispatch. The other roles are unchanged. In `settle` every actor has the callback treatment. The minimum time from the actual restoration to the transfer request is 0, 0.15, 0.35, 0.75, 1.5 or 3 s. `since` gives the observed interval. `mirror` records the HC view before it gained locality. `groupAgrees` compares the server's group owner and actor owner just before requesting the return. Require actual ownership of the soldier on the server and local evidence on the HC. Use the group reading as a separate observation.

## Recorded Altis point

Use a separate output directory for [the approaches](site.sqf). They are sequential, on an unloaded server, with no enemy or added geometry. Submit the displayed coordinate first and then the same horizontal point at height zero. Rotations 1 and 2 watch for 10 s per direction. Rotations 3 and 4 watch for 32 s. `check_site.py` shows the closest building position on later captures along with the actual distance of closest approach, independently of the engine's destination.

```sh
python3 -B "$p/launch.py" "$out/site" native site --altis --repeat 4
python3 -B "$p/launch.py" "$out/site" native site --altis --first 5 --repeat 2
python3 -B "$p/launch.py" "$out/site" detail room --altis --repeat 2
python3 -B "$p/check_site.py" "$out"/site/*.rpt
```

Rotations 5 and 6 use the closest full-precision building position, checked to be within 0.2 m of the displayed point. The sixth changes individual behaviour through the first callback or one second. The two `room` panels use the pinned mod and dispatch a hit-labelled task directly to that slot with no enemy or threat bearing. The second enables the individual change at native dispatch. These comparisons bypass cover selection. They cannot reconstruct the original approach. Inspect the owner outcome separately from the horizontal distance test.

## Damage benchmarks

```sh
python3 -B "$p/launch.py" "$out/field" detail advance attack lull
python3 -B "$p/summarize.py" --field "$out"/field/*.rpt
```

[The observer](field.sqf) selects one existing scenario per mission with two concurrent damage trials. It logs hit callbacks, owner transitions, native travel and whether a longer straight clearance check would pass. [The movement sampler](observe.sqf) follows non-hop cover legs at roughly 5 Hz and checks visibility to any living opponent in that trial. It never supplies a position to the AI. The later capture also listens for a first native path callback per leg. If `cornerChecks` is present, the observer checked a second distance limit for the same hit or incoming-fire reasons after a length refusal. It counts the 16 m straight successes directly and tries the 18 m planner on the others within range. `within18`, `straight18` and `bend18` count attempts, one-leg and two-leg results respectively. It always returns the original plan. These extra checks consume script time. An observed callback can concern a different order. Consult [the benchmark definitions](../../../../tools/test_harness/bcombat_test.VR/bench/) for the distinct settings and outcome units.

The `advanceWrite`, `attackWrite` and `lullWrite` panels repeat these scenarios with the helper instrumented on both sites. Alternate which west team skips all scripted knowledge boosts in that helper, trial 1 on odd rotations, trial 0 on even. Both keep gaze, the ordinary event handlers, native senses and the separate CQB loop. East is unchanged. In the `--field` CSV, `all` and `gaze` are those two conditions. `observer` means the separate stock runs. `startingZero` counts calls with zero prior knowledge. `zeroPairs` counts distinct listener and subject pairs among those calls. Repeated attempts on a previously unknown subject can depend on treatment. `outsideTravel` counts zero reads outside a current cover move, including after a move. No order is implied.

## Recorded rotations

The table counts 1,434 accepted missions. Start at rotation 1 and run the indicated number of rotations per case with `--repeat N`. The main comparison above is enough to reproduce the first-contact test. Do not repeat a rotation in the same output directory.

Use `--altis` for Altis and `--candidate` for the candidate. The launcher handles HC startup. The `excluded` mode loads the mod but excludes the subjects from bCombat. Those missions are valid controls. Group runs by map and revision in separate output directories. The site, transfer and damage panels have their own readers. The general reader accepts earlier repetitions without fields added later.

| World or series | Mode | Rotations per case | Cases |
| --- | --- | ---: | --- |
| VR | `detail` | 16 | `concreteSpread`, `stoneSpread` |
| VR | `detail` | 12 | `turnCourse`, `wallCourse` |
| VR | `detail` | 9 | `close`, `contactBreak`, `contactStop`, `duel`, `duelMargin`, `duelRank`, `duelRay`, `duelSnap`, `duelSpan`, `duelTrip`, `duelTurn`, `edge`, `events`, `finishContact`, `finishTask`, `freshEarlyRisk`, `gaps`, `light`, `modes`, `poke`, `pokeAware`, `pressure`, `race`, `rescue`, `routeFirst`, `routeLive`, `snapHold`, `snapRace`, `snapTask`, `stalled`, `suddenFixed`, `suddenGate`, `suddenGroupChoice`, `suddenGroupOff`, `suddenGroupOn`, `suddenGroupTurn`, `suddenHold`, `suddenHoldOff`, `suddenMeter`, `suddenOff`, `suddenOn`, `suddenOrigin`, `suddenSignal`, `suddenSnap`, `suddenSnapOff`, `suddenStop`, `taskBreak`, `wallChoice`, `wallMargin`, `wallModes`, `wallRank`, `wallRay`, `wallSpan`, `wallTrip`, `wallTurn`, `walls` |
| VR | `detail` | 8 | `concreteAngle`, `concreteDepth`, `concreteTiming`, `stoneAngle`, `stoneDepth`, `stoneTiming` |
| VR | `detail` | 6 | `answerOff`, `answerOn`, `attention`, `attentionLive`, `freshEarlyOff`, `freshEarlyOn`, `freshEarlyOrigin`, `freshEarlyRadar`, `freshEarlySense`, `freshEarlySignal`, `freshOff`, `freshOn`, `freshSignal`, `injury`, `lightRoles`, `machine`, `machineBend`, `machineCue`, `machineCueBend`, `resume`, `revealOff`, `revealOn`, `routeGuard`, `signal`, `signalLive`, `upright`, `walk` |
| VR | `detail` | 3 | `bearing`, `corners`, `duelDamage`, `duelEnds`, `guards`, `length`, `override`, `range`, `roles`, `rolesBend`, `trace`, `wallEnds` |
| VR | `detail` | 2 | `obstructed`, `real`, `route`, `task` |
| VR | `detail` | 1 | `switch`, `switchBend` |
| VR | `excluded` | 6 | `farKnown`, `farOrder`, `shortOrder` |
| VR | `native` | 6 | `boundary`, `boundaryBend`, `gaps`, `hold`, `induced`, `isolate`, `lateNotice`, `notice`, `noticeBend`, `ready`, `timing`, `wallQuiet` |
| VR | `native` | 2 | `avoid`, `avoidBend`, `avoidLate`, `bend`, `delay`, `free`, `orders`, `recover`, `sequence`, `sequenceBend`, `stimulus`, `terrain`, `window` |
| VR | `native` | 1 | `navigate`, `posture`, `pulseLate`, `release`, `releaseUp` |
| Altis | `detail` | 16 | `concreteSpread`, `stoneSpread` |
| Altis | `detail` | 12 | `turnCourse`, `wallCourse` |
| Altis | `detail` | 9 | `contactStop`, `duelMargin`, `duelRay`, `duelSnap`, `duelSpan`, `duelTrip`, `duelTurn`, `events`, `light`, `snapHold`, `snapTask`, `suddenFixed`, `suddenHold`, `suddenHoldOff`, `suddenOff`, `suddenOn`, `suddenSnap`, `suddenSnapOff`, `suddenStop`, `wallChoice`, `wallMargin`, `wallRay`, `wallSpan`, `wallTrip`, `wallTurn` |
| Altis | `detail` | 8 | `concreteAngle`, `concreteDepth`, `concreteTiming`, `stoneAngle`, `stoneDepth`, `stoneTiming` |
| Altis | `detail` | 6 | `duel`, `freshEarlyOff`, `freshEarlyOn`, `routeFirst`, `routeLive`, `wallRank`, `walls` |
| Altis | `detail` | 2 | `real`, `route`, `switch`, `switchBend`, `task` |
| VR benchmarks | `detail` | 6 | `advanceWrite`, `attackWrite`, `lullWrite` |
| VR benchmarks | `detail` | 2 | `advance`, `attack`, `lull` |
| VR candidate | `detail` | 9 | `suddenGroupChoice`, `suddenGroupOn`, `suddenGroupTurn`, `suddenOn` |
| VR candidate | `detail` | 6 | `answerOn`, `close`, `duel`, `freshEarlyOn`, `freshOn` |
| VR with HC | `detail` | 12 | `handoff` |
| VR with HC | `detail` | 6 | `settle` |
| Altis site | `native` | 6 | `site` |
| Altis site | `detail` | 2 | `room` |
