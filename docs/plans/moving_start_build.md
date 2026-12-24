# The moving start, built into the hop

[What the body can deliver](../decision_roadmap.md#what-the-body-can-deliver) · Plan, no code for the moving start yet, 24 December 2026 · Base `27917665` · Work `claude/body_dev`

## In short

- A soldier who is moving when he needs cover is refused a hop today for "no room to blend" and given `doMove`. That is 31% of all cover requests. The [study](../research/moving_start.md) found that a hop which orders his stop itself and turns him while he stops brings him 2 m nearer 0.7 s sooner and to the cover 0.7 s sooner, in flat lanes, where the cover lies 90° or more off his motion.
- This plan turns the study's [prototype](../research/probes/moving_start/start/prototype.sqf) into mod code behind the dev feature `bcombat_dev_body`. **Nothing of it is built.** The switch itself and its first part, the hop of a wounded soldier with sound legs, are [delivered](#delivered-with-the-switch-the-wounded-hop).
- The first build takes over **straight legs only**, on the **first hop of a run to cover only**. Corners, the last metres of a walk and route hops keep today's behaviour.
- No fight has been run with it. The build ends with one: the study's fight probe with both arms in every mission.
- [Seven points](#open-points) need a decision before or during the build.

## Decision and scope

**Problem.** A moving soldier whose cover lies beside or behind him runs on, stops, turns on the spot and starts again: 2.47 s until he is 2 m nearer in the fights, against 1.8 to 1.9 s for a soldier who hops.

**Decided by the maintainer, 24 December.**

- The hop orders the stop of a moving soldier itself and turns him while he stops.
- He runs upright if he is up and kneels on arrival. A crouched soldier keeps the crouched run.
- Only for cover at 90° or more from his motion.
- The ground of the stop must be free, and the ground past the spot for 1.3 m (0.8 m crouched), or he brakes earlier.
- Straight legs only in the first build.
- All of it behind `bcombat_dev_body`. With the switch off the mod behaves as `master`.

**Outcome that justifies keeping it.** In fights, the soldiers it takes over are 2 m nearer their cover at least 0.35 s sooner than the same kind of soldier left to `doMove`, reach it at least as often, and are not hit more on the way than the count can exclude ([criteria](#when-to-go-on-revise-or-stop)).

**Unchanged.** The cover decision: which cover, when, and whether he may go. Every guard of the shipped hop. A soldier at rest. A moving soldier whom the shipped rule already lets join. The last metres of a walk and route hops. No setting is added.

## Evidence before implementation

**Confirmed**, from the [study](../research/moving_start.md) at `cd01b80` (104 fights, 98 lane missions) and its review:

- Reach with the guard a build should use: 53% of the refused and 17% of all requests with the limit at 90° itself. Without corners about two thirds of that: 38% of the soldiers it would take over have a corner on their way.
- Gain in the second scene, weighted by the refused requests, 60 frames a second: +0.67 s at 2 m and +0.68 s at the cover. Per soldier taken over at 90° or more: +0.78 / +0.78 s, at 30 frames +0.87 / +0.81 s.
- In 3,586 takeovers of the open lanes no man left the ground the check had cleared by more than 0.28 m, and every man was handed back cleanly.
- With the cover ahead (0° and 45°) it is slower than today. Between 45° and 90° nothing was run.
- The shipped rule admits a moving soldier only when the cover lies within 60° of both his facing and his motion (`bcombat_fnc_hop_can_join`, alignment 0.5 or more). **A takeover at 90° or more never touches a soldier whom the shipped rule admits.**

**Counted for this plan**, from the study's 44 reach missions (1,348 checks, stride arcs included): the prototype's check took a median of 3 ms, 8 ms at the 90th percentile, 15 ms at the 99th and 26 ms at most, in one frame. The build drops the stride arcs and reuses the obstacle list of the dry run, so it should be cheaper. It must be [measured](#implementation-and-verification).

**Read in the code at the base:**

- The start check for "wounded" and "no room to blend" lives in `bcombat_fnc_hop_probe` and again in the unscheduled part of `bcombat_fnc_hop_start`. A plan older than 0.5 s, or one he has moved 0.3 m away from, is probed again. A running man moves 0.3 m in under 0.1 s, so the answer that counts is the one in the frame of the start.
- `bcombat_fnc_hop_end` waits for the stop to settle only when the hop had begun its run (`runAt` at 0 or more). A takeover that is ended while he still stops or turns gets `MOVE` back at once. *Whether he then jumps onto his old path is not known* and gets a test of its own.
- The cover task refuses a first hop to a follower whose formation leader is moving to cover. That rule stays in front.

**Verify during the build:**

| Question | Check |
| --- | --- |
| Do the stop's paces and slides hold for a soldier with a body wound? His run is up to a fifth slower | One lane cell: body 0.7, sound legs, upright run, cover at 135°. Farthest distance from the checked ground |
| Does a takeover ended before its run jump back? | Test case: a leg hit, and a new order, 0.2 s after the start |
| What does the check cost without the stride arcs? | Timed in the dry count below |
| Does a mission's upright stance order give an upright run inside the cover task? | In the wounded lanes a forced upright stance gave no upright run. Not looked into. Read the stance at the probe in one test case |

## Proposed change

### Who is taken over

A takeover is tried only when all of these hold. They are constraints, not scores: the cover decision has already chosen, and this only decides how the first hop starts.

| Constraint | Why |
| --- | --- |
| `bcombat_dev_body` is on, and the script variable `bcombat_hop_takeover` is true | The dev feature. The variable lets a benchmark tell this part from the wounded hop |
| The probe is the first hop of a run to cover | New last parameter of `bcombat_fnc_hop_probe`, false by default. Only the first probe of `bcombat_fnc_task_move_to_cover` passes it |
| He moves at `bcombat_hop_moving_speed` or more | Below it the shipped hop from rest starts him |
| The shipped dry run found one straight leg | Corners keep today's behaviour |
| The cover lies 90° or more off the heading of his motion | Decided. Kept in `bcombat_hop_takeover_bearing` (90) so lanes at 60° and 75° can ask where the gain begins |
| He is on his feet in a stride or a stop, rifle in his hands, not changing posture | Stops and paces were measured with the rifle. A change of posture was not tried |
| The squad has a living leader | [Open point 1](#open-points) |
| The ground of the stop is free | Below |
| At least 0.6 m of straight way is left after the stop | He would run past the spot |
| The ground past the spot is free for 1.3 m, 0.8 m crouched | Two stops in a hundred take one step more. [Open point 2](#open-points) |

Everything the shipped hop refuses stays refused: locks, claims, mission stance and speed cap, wounds, length, roofs, slopes, water. A soldier who fails any line above is treated exactly as today, so he gets `doMove`.

**The ground of the stop** is worked out before anything is ordered, as in the prototype's `MS_takeover` in its mode *turn*: his way until he stands, for four moments of his next step (eight when the rifle is lowered, since he raises it first), then the straight rest to the spot. Every leg goes through the shipped `bcombat_fnc_hop_path_clear`.

**The gait.** Upright run if his animation is upright and the mission's stance order is `AUTO` or `UP`. Otherwise the crouched run. A mission speed cap below the gait's pace refuses the takeover, as it refuses a hop today.

### What happens, step by step

All of it is decided and started in one unscheduled frame on the machine that owns him, then carried on once a frame.

1. **Dry run** (`hop_probe`): the constraints above. The plan carries `takeover` and the checked ways.
2. **Start** (`hop_start`, unscheduled part): the ground check again, from where he is in that frame. Then as shipped: the first-leg claim of `bcombat_fnc_cover_launch`, `disableAI` for `MOVE`, `TARGET` and `AUTOTARGET`, `forceSpeed 20`, `setUnitPosWeak`.
3. **The stop** (`hop_steer`, first call): `playMoveNow` with the stop of his own posture, unless Arma has begun one.
4. **While he slides** (`hop_steer`): `setVectorDir` towards the cover on every frame up to his first step, then after each step, at the hop's 170° a second.
5. **Once he stands**: the same at 300° a second, the shipped rate for a man at rest. With 75° or less left, the run is asked for through `bcombat_fnc_hop_play`.
6. **The run**: shipped steering. The look-ahead of `hop_check` is 1.8 m crouched and 2.4 m upright for a takeover, since a stop asked just before a step takes hold one step later.
7. **The end** (`hop_tick`): the stop follows the stride he is in. Out of an upright run it is the upright stop, asked 0.85 m before the spot, 1.09 m from a sprint. In the same frame `setUnitPosWeak "Middle"` and the kneel behind it. The kneel is left out under a mission's upright stance order.
8. **Hand-back** (`hop_end` as shipped): wait for the stop to settle, `doStop` through the cover task while `MOVE` is off, then `MOVE`, `TARGET`, `AUTOTARGET` and the speed back.

| Situation | Expected result | Reason |
| --- | --- | --- |
| Upright run at 3.9 m/s, cover 6 m away at 135°, open ground | Takeover. Stops, turns, runs upright, kneels at the spot | The representative case |
| The same, cover at 45° | `doMove`, as today | Slower than today with the cover ahead |
| The same, a wall in the ground of his stop | `doMove`, noted "stop not clear" | He cannot be steered while he slides |
| The same, a squadmate 1 m past the spot | `doMove`, noted "not clear past the spot" | One stop in fifty carries him there |
| The same, the straight line blocked and a way round one corner | `doMove`, "no room to blend" as today | Corners are not in the first build |
| The same, the switch off | `doMove`, "no room to blend" | `master` |
| The same, his formation leader is moving to cover | `doMove`, "leader moving to cover" | The shipped rule stays in front |
| Crouched run, cover 10 m straight behind | Takeover with the crouched run | Gains least: between 0.3 s sooner and 0.1 s later |
| Going down to prone | `doMove` | A stop would cut the change of posture |
| A new order 0.3 s after the start | The hop ends "order", nothing of the cover is issued | `bcombat_fnc_hop_order_replaced`, unchanged |

### From the prototype to mod code

The prototype wraps six shipped functions in the probe's mission. Each wrapper becomes a branch inside the function it wraps, entered only when the hop record or plan carries `takeover`. All state lives in the hop record, which already ends with the hop. No unit variable is added.

| Prototype | Becomes | Change |
| --- | --- | --- |
| `MS_legs`, `MS_paceAt`, `MS_way`, `MS_takeover` (mode *turn*), `MS_pastFree` in `arc.sqf` and `prototype.sqf` | `bcombat_fnc_hop_stop_ground` in `hop.sqf`: unit, spot, gait, obstacle list → reason and ways | New function. The stride arcs (*carry*) are left out. Past the spot 1.3 m and 0.8 m |
| – | `bcombat_fnc_hop_takeover_wanted` in `predicates.sqf`: unit, first leg → true or false | New. The cheap constraints: switch, variable, speed, bearing, posture, leader. One named function, so that a fight probe can answer it by squad |
| Wrapper of `hop_can_join`, with its answer kept on the unit | `hop_probe` and `hop_start` | Where the shipped rule refuses and the takeover is wanted, the ground check answers. No answer is kept: the start asks afresh |
| Wrapper of `hop_probe` (upright gait, goal noted) | `hop_probe` | Gait by posture for a takeover. New last parameter. The plan carries `takeover` |
| Wrapper of `hop_start` | `hop_start` | The record carries `takeover`, the ways and his speed. A stale plan is probed again with the parameter |
| Wrapper of `hop_steer` (halt, standing turn) | `hop_steer` | Two branches in front of the shipped steering. Turning the long way round (`MS_side`) belongs to the stride arcs and is left out |
| Wrapper of `hop_tick` (progress while he comes round, stop by stride, kneel) | `hop_tick` | Three short branches |
| Wrapper of `hop_check` (look-ahead) | `hop_check` | The slide used for the look-ahead |
| `MS_active`: only the soldier's first hop | The parameter from the cover task | – |

`task.sqf` changes in two places: the first probe passes the parameter, and the owner log's "direct hop" entry says "from motion", so that tests, the fight probe and the funnel can tell the two starts apart.

### Ownership, hand-back and commands

- **Owner.** The cover task, through its movement claim, as for every hop. The takeover adds no claim and no owner. The first stride is claimed in the same unscheduled call as today (`bcombat_fnc_cover_launch` as `_onStart`), and the ground check runs before it, so a refused takeover leaves no claim behind.
- **Commands, all in `hop.sqf`.** New uses of commands the hop already gives: `playMoveNow` with a stop at the start, `setVectorDir` during the stop, `setUnitPosWeak "Middle"` and `playMove` with the kneel at the end. No `doMove`, `doStop`, `forceSpeed` or `disableAI` beyond the shipped hop's.
- **Interruption.** `hop_check` as shipped, on every throttled check from the first frame: a new order, a lock on `PATH` or `ANIM`, captivity, a wound to the legs, something in the way. The hop ends and the cover task falls back as today.
- **Hand-back.** `_hopOnEnd` and `hop_end`, unchanged. A takeover that ends before its run is the one new case: if the test shows a jump onto the old path, `hop_end` holds `MOVE` off for the settle time there too.
- **Records.** The two hop rows of the [command inventory](../command_ownership.md), `task.sqf` → `hop.sqf` and `hop.sqf`, get the takeover when it is built. Nothing changes in them now.

### Mission locks and orders

- Every lock and order the cover task and the hop respect today stands in front: `bcombat_fnc_hop_eligibility` runs before the takeover is considered, and the cover task's own permission checks before and during the hop.
- **Stance.** A mission's `MIDDLE` gives the crouched run. `UP` gives the upright run and no kneel. `DOWN` leaves him prone, and a prone man is not taken over.
- **Speed.** A mission `forceSpeed` below the gait's pace refuses it. The hop restores the speed only if it is still its own value.
- **Orders.** The order he was moving under is what `hop_order_replaced` compares against, as for a hop that joins a run today. A player's order, a waypoint change or a `doStop` from the mission ends the hop.
- **Player squads.** No rule of its own. The takeover is a way to start a hop the cover task was already allowed to start.

### Locality

- The dry run, the start and every frame of the hop run where the soldier is local. The hop record is a local hash map on the unit and is not broadcast.
- **He changes owner during the stop or the turn.** The old machine ends the hop as "remote" and issues nothing for a remote unit. On the new owner he arrives standing or stopping with `MOVE`, `TARGET` and `AUTOTARGET` on and no cap, as the [locality audit](locality_audit.md) describes, and Arma takes him on along his old order. The weak stance of the kneel is the one write that may arrive late or not at all (lost in 17 of 44 handovers in the audit). It is weak, and the cover hold sets its own.
- **Test:** a takeover started on the Headless Client, and a handover in the stop, in `test_hc_framework_guards` beside the hop that starts there today.

### What to take from `claude/leaderless_cover`

Read at `e63e5e08`. That branch is not merged, and this plan does not ask for it.

| On that branch | For this build |
| --- | --- |
| `bcombat_fnc_is_leaderless`: the leader is dead and Arma has not named another | **Take the predicate under the same name** for the leader constraint. If the branch is merged first, use it. If not, add the same five lines so the later merge is trivial |
| `bcombat_fnc_mission_speed` in place of `getForcedSpeed` in `hop_probe` and `hop_start` | **Do not copy.** The takeover reads the cap in the same two places. Whichever lands second rebases onto the other |
| Braking a running man with the cover lock, waiting up to 1.5 s, then the hop from rest | The study measured that order for led squads: 0.1 s sooner at 2 m and 0.2 s later at the cover than `doMove`. For an unled squad it is the only way, since `doMove` is lost. **Once both are merged, an unled moving soldier should be tried for a takeover first and braked only where it refuses.** Not in the first build |
| The lock's `setDestination` with `DoNotPlan` against the jump back | The lock's own. It is the known remedy if the early-end test shows a jump |
| `_runHop` with a further hop, up to three in a row | Text conflict only, in the same lines of `task.sqf`. A further hop starts from rest and is never a takeover |
| The leader rule lifted, and the launch left out, for an unled squad | Independent |

### Rejected for the first build

- **Brake, then hop.** Later at the cover than today.
- **Carry the stride into the run.** Reaches 17% of the refused, and took three forms to keep to its ground. It is the candidate for cover between 45° and 90° once that band is measured.
- **Corners.** Missed the ground criterion in two of eight cells.
- **The last metres of a walk and route hops.** The study's soldiers were taken over on their first hop only.
- **A setting for each part.** One switch for the line; a script variable where a benchmark must tell the parts apart.

## Implementation and verification

| Step | Functions or files | Check and expected outcome |
| --- | --- | --- |
| 1. Characterise today in the harness | New `bench/bench_moving_start.sqf`: gaits sprint, upright run, crouched run and slowing; cover at 0, 45, 60, 75, 90, 135 and 180°; 3, 6 and 10 m. Scenes write the switch themselves | On `master`: 2 m nearer in 2.2 to 2.5 s, weighted as the study did. If not, the lane is wrong, not the mod |
| 2. The ground check, dry | `bcombat_fnc_hop_stop_ground`, `bcombat_fnc_hop_takeover_wanted`. Nobody acts on them | In 16 fights with the dry note of [reach_guard.sqf](../research/probes/moving_start/fights/reach_guard.sqf) pointed at the mod's function: about 53% of the refused. Time of the check: 99th percentile 10 ms or less |
| 3. The takeover | `hop_probe`, `hop_start`, `hop_steer`, `hop_tick`, `hop_check`, the first probe and the log entry in `task.sqf` | The tests below. With the switch off, `bench_moving_start` and `bench_hop` equal `master` |
| 4. Lanes | `ab --base master --head . -k bench_moving_start`, one command, `-j auto` | +0.5 s or more at 2 m and at the cover at 90° and beyond, at 30 and 60 frames. No man more than 0.3 m outside the checked ways. Every man released |
| 5. Fights | Below | The criteria below |
| 6. Records | The two hop rows of `command_ownership.md`, changelog, this plan | – |

Steps 2 and 3 are separate commits. No mechanical preparation is needed. Another contributor is adding funnel records to `hop.sqf` and `task.sqf`; the build starts from `master` after that is merged.

### Tests

New `tests/test_moving_start.sqf`, each case with the switch off and on where it differs:

- Off: a moving soldier with cover at 135° gets `doMove` and "no room to blend". The `master` behaviour.
- On: he is taken over. The log says "from motion". He is never more than 0.3 m outside the checked ways, ends within 1 m of the spot on one knee, and has `MOVE`, `TARGET`, `AUTOTARGET`, speed and stance back.
- On, a table of refusals by dry run: cover at 45° and at 89°, a wall in the stop's ground, a man past the spot, a step past the spot, less than 0.6 m left, prone, going down, a launcher in his hands, a dead leader, the formation leader moving to cover, a mission speed cap, a mission stance `DOWN`.
- On, mission stance `UP`: upright run, no kneel. `MIDDLE`: crouched run.
- On, ended early: a leg hit and a new `doMove` 0.2 s after the start. No state left, no jump of more than 0.5 m in one frame, the new order runs.
- On, a `PATH` lock and a captive set during the stop: the hop ends and nothing is forced.
- On, a body wound of 0.7 with sound legs: taken over, the ground kept.
- Headless Client: started there, and handed over during the stop.

Existing tests that must stay as they are: `test_c3_direct_hop`, `test_c3_hop_guards`, `test_hop_motion`, `test_cover_launch`, `test_wounded_hop`, `test_hc_locality`.

### The fight benchmark

**The run.** The study's [fight probe](../research/probes/moving_start/README.md#fights): nine fields 2,900 m apart, a squad of six in each, an ambush, every cover request followed frame by frame. It already gives the three figures asked for: time from the request to 2 m nearer, time to the hold, and hits between the request and the hold.

**How the two arms are compared.** `ab` gives a forced setting to both builds, so it cannot hold one arm on and one off in a single run. Three ways, in order of preference:

1. **Both arms in every mission** (proposed). `run.py --ref <build> --extra arms.sqf`. The script switches `bcombat_dev_body` on and wraps `bcombat_fnc_hop_takeover_wanted` so that it answers false for the squads of the control fields. Which fields are control alternates with the mission number, five and four. Both arms share the build, the frame rate and the state of the host, and the fields do not see each other. This is why the admission stays one named function.
2. **Before the merge:** `ab --base master --head . --force-setting bcombat_dev_body=true`. `master` has no code that reads the switch, so the base is the off arm. Good for `bench_teamfight` as a whole-fight check for harm. It stops working once the code is on `master`.
3. **Two checkouts that differ in the default** of `bcombat_hop_takeover`. The fallback. Arms then differ by mission, and the spread between missions is large.

**What is compared.** In both arms the dry check is noted for every moving soldier whom the shipped rule refuses. The comparison is between the requests it would take over: acted on in one arm, left to `doMove` in the other. Requests are counted by what they were offered, not by what ran, so a takeover that was refused at the start or ended early counts against the method.

**The funnel**, from the records of the [funnel design](funnel_logging.md) where they are merged, else from the probe's own: would be taken over → admitted at the start → stood → ran → arrived → holds, with the reason at every loss and the time of each step.

**Calibration.** The control arm must show the study's 2.47 s to 2 m nearer, within 0.2 s. If not, the run is read no further.

**Size.** About 70 requests a mission, 17% of them candidates, corners out: 7 a mission, 3 or 4 an arm. The quartiles of today's time to 2 m are 2.11 and 2.76 s, with tails. Taking a spread of 0.8 s, a difference of 0.35 s needs about 80 requests an arm: **24 missions**. Hits need far more: 0.90 a run with a spread of 1.6, so 0.2 hits needs about 1,000 runs an arm, near 300 missions. The first block does not answer hits. It reports them with their interval.

**Order and cost.** Lanes first (step 4, in the order of 150 short missions). Then a first block of 24 fights, 12 at each frame rate, in one command through the queue. A second block of 24 only if the first is between the two limits below. Accelerated runs are not used for the fights: the study's slides and paces were measured at normal speed.

### When to go on, revise or stop

Written before any run.

- **Go on to a playtest** when the taken-over requests are 2 m nearer at least 0.35 s sooner in the median at both frame rates, at least as large a share holds its cover as in the control, at least 80% of those admitted arrive, no takeover leaves its checked ground by more than 0.3 m, and the interval for hits does not lie wholly above +0.2 a run.
- **Revise** when the lanes show the gain and the fights do not. Say at which step of the funnel it is lost before changing anything.
- **Stop** when the gain is under 0.2 s after 48 fights, or more of the taken-over die on the way than of the control beyond the interval, or the check's cost cannot be brought under 10 ms at the 99th percentile.

## Open points

1. **A squad whose leader is dead.** Proposed: no takeover there in the first build. Its arrival `doStop` would be lost, and a moving man has an old path to jump back onto. The cover lock of `claude/leaderless_cover` is the remedy and is not merged. The other choice is to allow it as the shipped hop from rest is allowed today.
2. **Ground past the spot not free.** The decision allows free ground or an earlier brake. Proposed: refuse in the first build, as measured in 3,586 takeovers. The guard costs 20 of 255 candidates. An earlier brake would end most stops 0.45 m short of the spot and has not been run.
3. **The limit at 90°.** As decided. The lanes of step 1 include 60° and 75°, so the question of where the gain begins is answered on the way at no extra build.
4. **A wounded soldier.** The wounded hop is on the same switch, so a body-wounded soldier with sound legs would be taken over too. Proposed: allow it if the one lane cell keeps its ground, else refuse it for the takeover alone.
5. **The upright run under fire.** Whether an upright runner is hit more is not measured, and the first fight block cannot settle a fifth more hits. Proposed: build it as decided, report hits with their interval, and keep the crouched run for everyone one script variable away.
6. **The cost of the check in a frame.** Proposed limit: 10 ms at the 99th percentile, one check for each start. Is that acceptable on a server at 30 frames a second?
7. **Order of merges.** This build, the funnel records and `claude/leaderless_cover` all edit `_runHop`, `hop_probe` and `hop_start`. Proposed: funnel records first, this build on top, the leaderless branch rebased last.

## Delivered with the switch: the wounded hop

Built on `claude/body_dev` at `1d07ec35`: the section **bCombat Dev**, the switch `bcombat_dev_body` (off), and its first part.

**What changed.** `bcombat_fnc_hop_wounded` in `predicates.sqf` answers for both places that refused a wounded soldier: the dry run (`bcombat_fnc_hop_eligibility`) and the running hop (`bcombat_fnc_hop_check`). Off, it is the rule of `master`: overall damage 0.5, leg damage 0.5, or `canMove` false. On, overall damage refuses nobody.

**The bound: none on overall damage.** Leg damage of 0.5 and `canMove` remain.

- Arma slows a soldier with overall damage, and it slows the run a hop plays by the same measure as its own walk. So a hop does not carry a wounded man faster than his body goes.
- Every hop arrived at every level up to 0.97, and its lead over the walk is the same at 0.97 as at 0.7.
- In the fight records the 313 sound-leg refusals are spread evenly from 0.5 to 1.0. A bound at 0.9 would leave out 48 of them for no measured reason.

**Lanes.** `bench_wounded_hop`, `ab --base 27917665 --head 1d07ec35`, run `ab1-2379d6082ae9`: 12 scenes, 4 repeats, 2 builds, 96 missions, no fixture failure and no script error. An earlier run of the same grid on the uncommitted tree (`ab1-3724bd0f8af0`) agrees to 0.05 s for the hops and 0.2 s for the walks. Each scene has 72 soldiers on the head build: prone, crouched and standing starts, cover at 90, 135 and 180° from his facing, 4 and 8 m away. 60 frames a second, no enemy.

| Overall damage, legs sound | Pace of the hop, m/s | Pace of the walk, m/s | 2 m nearer, hop: crouched / prone / standing, s | 2 m nearer, walk, s | Hops arrived |
| --- | ---: | ---: | --- | --- | ---: |
| 0 | 2.93 | 3.75 | 1.24 / 1.93 / 1.60 | 2.64 / 2.68 / 2.53 | 72 of 72 |
| 0.5 | 2.67 | 3.45 (base) | 1.32 / 2.16 / 1.72 | 2.69 / 2.83 / 2.51 (base) | 72 of 72 |
| 0.7 | 2.54 | 3.30 | 1.38 / 2.31 / 1.69 | 2.76 / 2.88 / 2.44 | 72 of 72 |
| 0.85 | 2.45 | 3.12 (base) | 1.37 / 2.34 / 1.76 | 2.84 / 2.81 / 2.77 (base) | 72 of 72 |
| 0.97 | 2.37 | 3.08 | 1.38 / 2.32 / 1.78 | 2.95 / 2.98 / 2.57 | 72 of 72 |

- *Base* marks a walk taken from the base build, where the scene has no off arm on the head. Pace is measured between the soldier's own steps on the 8 m lanes, 12 soldiers a cell.
- **Off equals `master`:** on the head with the switch off, and on the base in every scene, no wounded soldier hopped, 0 of 72 each.
- **Legs.** At leg damage 0.45 with overall 0.7 he hops at 2.55 m/s. At 0.6 he is refused on both builds and limps at 1.15 m/s, 0.8 with overall 0.7.
- **At the spot.** Every wounded hop ended within 0.51 m of it and came within 1 m, 72 of 72 at each level. Walkers end 0.7 to 1.0 m off in the median and 33 to 58 of 72 come within 1 m, since a walk counts as arrived on entering 2 m. So the time until the task notes the hold favours the hop only from a crouch (3.1 against 3.8 s at 0.7). From prone and standing it is 0.3 s later. The sure gain is in the first 2 m.
- **Where the hop does not gain.** From a standing start with the cover ahead, the walk is the faster, as the [body study](../research/body_floor.md) found. An earlier grid of that kind (`ab1-85468946ebdc`, 84 missions) showed it again and was set aside for the starts the fights show: 60% prone, 35% crouched.
- **Not measured.** An upright run under a body wound. Anything under fire. `canMove` stayed true in every wound tried, at leg damage 1.0 too, so *when it turns false for a man on foot is not confirmed*.

**Test.** `test_wounded_hop`: a table of eleven wounds by dry run with the switch off and on, a run to cover each way, a body hit and a leg hit during the hop. 10 of 10 repeats alone.

## Results and handoff

Nothing of the moving start is built. The wounded hop and the switch are delivered and tested at `1d07ec35`:

- `hemtt check` clean, `hemtt build --no-bin` built.
- `python3 tools/run_tests.py self-test`: passed, 4 of 4 stages.
- `python3 tools/run_tests.py --hc -j auto`, twice. The first run failed one of 103 tests, `test_hc_locality` ("observed a real stride before transfer"), with 45 harness servers up, the host swapping and a 659 ms frame in that test. Alone it then passed 6 of 6. The second full run passed 103 of 103 with no script error and `test_hc_locality` passing.

**Next action** — Decide the open points. Then build from `master` once the funnel records are merged, starting with step 1. Last verified ref for this line: `1d07ec35` on `claude/body_dev`.
