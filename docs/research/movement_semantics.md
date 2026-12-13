# Movement commands and arrival

[Research queue](README.md) · 13 December 2026 · v1.25 `527e4d9` · Workflow `0d1b859` · [Movement reliability](../decision_roadmap.md#4-supporting-work) · [Probe](probes/movement/probe.sqf)

## Answer

**In progress.** A matching point and a command each have counterexamples. In three unloaded missions, 18/18 solo `doMove` orders moved at least 0.4 m. All 18 corresponding `moveTo` orders matched the request immediately and lost it on the next sample without moving the subject 0.4 m in 15 s. Pre-existing STOP and ATTACK give different results.

## Scope and prior evidence

Is a single ready bit, completion flag, speed, command or planned point enough to tell a short finish from delayed motion or replacement? Compare those hypotheses against the stronger requirement of an observed transition, a goal match and actual subsequent displacement. A departure from the goal might be a successful bend. Holding a claim might outlast the engine's order. Separate the requested position, engine plan, engine-reported state, physical path and owner's own verdict.

- [The release task](../../addons/main/lib/task.sqf) refuses a destination within 1.2 m, polls progress at 0.4 m and applies different arrival tolerances with no threat, confirmed protection and an attack leg. Its deadline can end travel independently of arrival. [Owner checks](../../addons/main/lib/owner.sqf) admit some stale plans, let a cover leg coexist with attack and record movement and release separately.
- [The earlier probes](../command_ownership.md) measured buried orders, long startup and stale destinations after a stop. The mod was loaded with AI excluded in that attack comparison. [Prior outcomes](../cover_decision_implementation_plan.md) include successful detours beyond +5 m and timeouts. [The archive](../checkpoint_roadmap_2026_12.md) also reports a walking leader stopping 1.5–1.8 m short and warns that a speed sample can mistake a pause for a halt.
- [The paired detour fixture](../../tools/test_harness/bcombat_test.VR/bench/bench_detour.sqf) changes command, enemy presence, combat mode and attack state together. Its open and wall targets differ in distance. Cross command with actual attack state at issue on matched geometry before attributing a difference to either.

Start on unobstructed ground, two movement commands, several distances, then a parallel wall. Contrast a known start delay, deliberate replacement, cancellation and a long bend. Check which order the observer can still read after the unit stops. Compare normal bCombat owner logs and release with physical behaviour in separate scenes. Hold arrival, retry and cleanup code fixed. Keep observations beyond command transitions and compare inline with deferred logging.

## Setup and measurements

Linux x64 Arma 3 2.22.154089 Stable, dedicated owner 2, Regular, VR test world at noon, fresh server and one worker per run. No HC or human. [The research runner](probes/README.md) verifies the installed FSM and mod state. Native is fully unloaded. Loaded runs use CBA 3.20.0.261124 and v1.25. Other test jobs were active on the host. Times are sampled in simulation seconds. These tests do not measure server performance.

Each lane has a stationary west subject on level VR ground, facing east or west. No waypoint. Firing is locked, stance fixed UP, all actors local. A single order is issued after two seconds unless the case requires more preparation. Record before and after in the same frame. Sample the whole set together after a scheduled 0.05 s wait each pass. Save position relative to the start, velocity, animation, frame, command, expected point and plan mode, formation leadership, forced speed, `unitReady`, `moveToCompleted` and `moveToFailed`. In loaded runs also read the owner, move, hold and travel method. Flush the buffer after measurement, except in the inline case. The test checks for unexpected shots, nonlocal or dead subjects. Analysis checks log integrity, requested preconditions and coordinates. All goals are horizontal. A VIEW ray at 1.4 m distinguishes open (≥0.9) from blocked (≤0.01) at issue. Only the actual path can establish a detour.

These are observation rules for this study.

- Start within 0.25 m of the marker. A plan matches within 0.35 m of the goal in XY. We measure plan mode separately. A zero engine destination therefore fails the match.
- First motion means ≥0.4 m horizontal displacement from the sampled origin. First progress toward the goal is a separate ≥0.4 m reduction in distance. Moving away can satisfy only the first.
- A rising edge needs a false sample followed by a true one. A ready unit at issue need never have ceased to be ready. A blank time means no such observation in the window. Flag edges can be briefer than a sample.
- Report the closest approach, error at a transition and final error separately. Check for ongoing motion over the final two seconds. A near visit means coming within 1 m. A large bend requires a rise of ≥5 m over initial distance followed by an approach to the goal. These values describe the fixture and do not set production tolerances.
- Each lane is one order in one mission. Simultaneous lanes and repeated frames are dependent. Reverse direction and use fresh missions to check repeatability. The same lane position is used for a given condition within a case. No inference about exact frequencies across maps or difficulty settings.

## Resume

Native `straight`, `west`, `inline` (15 s), `orders` (18 s), `change` (16 s) and `cross`, `crossWest` (35 s) passed. At +5 m, both crossed wall `doMove` controls and both attack `moveTo` cases still had matching plans. Only the former reached 1 m. Check `owned` for claim versus release, repeat `ordersWest` and run `held` to test a second stop. Then `known` tests enemy presence as a confound. Use `python3 docs/research/probes/run.py movement --case ordersWest --mode native --window 18 --log /tmp/ordersWest.rpt`, then `python3 docs/research/probes/movement/summarize.py /tmp/ordersWest.rpt`. Only opt-in files present.
