# The moving start, built into the hop

[What the body can deliver](../decision_roadmap.md#what-the-body-can-deliver) · **Built** 25 December 2026, [adopted](body_adoption.md) after the maintainer watched it: the mod does this by default and the dev switch is gone · Built on `1c7637f1`, merged with `f54856b2` · Work `claude/body_moving_start`

## In short

- A soldier who is moving when he needs cover is refused a hop today for "no room to blend" and given `doMove`. With the dev feature `bcombat_dev_body` on, the first hop of a run to cover may now stop him itself, turn him while he slides and run him there, where the cover lies 90° or more off his motion, one straight leg away, over ground that was checked first. With the switch off nothing changes.
- **Lanes: the gain is there.** 2 m nearer 0.8 s sooner and at the cover 0.8 s sooner at 30 and 60 frames a second, pooled as the fights ask. 1,434 takeovers, nobody more than 0.26 m off the checked ground, everybody handed back. A crouched man gains less at the cover, and nothing over 10 m.
- **Ambushes: the gain is there.** The soldiers it is for are 2 m nearer 0.9 s sooner at 60 frames and 1.2 s at 30, and 60% of them hold their cover against 49%. 62% of the takeovers arrive, where 80% was asked. The shipped hop from rest arrives in 58% in the same fights, so the criterion was [replaced](#the-arrival-criterion-replaced).
- **24 against 24: the loss seen in the first two panels does not come back at that size, and most of it was luck in their control.** Forty more missions a side show attackers alive −0.02 [−0.10, +0.06] and ground −7 m [−16, +2] against their own control. A small loss is not excluded. One thing holds over all 90 missions with the switch: 1.6 more *defenders* live. Both sides have the switch, and the wounded hop serves the defender twice as often. [What was found](#why-the-two-panels-came-out-worse).
- **The wounded hop does in fights what it is for.** A wounded man with sound legs holds his cover in 64% instead of 50% of his first requests and is 2 m nearer half a second sooner, and is not hit more.
- **Where the gain is lost in the ambush:** a third of the soldiers it could take over have a formation leader who is running to cover himself, and the rule of that time gave those no first hop of any kind. [Why it did](#why-a-man-whose-leader-runs-to-cover-gets-no-first-hop). *Since [loosened](leader_rule.md#adopted-26-december).*
- [What was built](#as-built), [what differs from the plan](#deviations-from-the-plan), [results](#results), [the coordinator's answers](#the-coordinators-answers-and-what-followed), [decisions needed](#decisions-needed). The sections before *As built* are the plan as it was written before the build, with the answers to its open points.

## Decision and scope

**Problem.** A moving soldier whose cover lies beside or behind him runs on, stops, turns on the spot and starts again: 2.47 s until he is 2 m nearer in the fights, against 1.8 to 1.9 s for a soldier who hops.

**Decided by the maintainer, 24 December.**

- The hop orders the stop of a moving soldier itself and turns him while he stops.
- He runs upright if he is up and kneels on arrival. A crouched soldier keeps the crouched run.
- Only for cover at 90° or more from his motion.
- The ground of the stop must be free, and the ground past the spot for 1.3 m (0.8 m crouched), or he brakes earlier.
- Straight legs only in the first build.
- All of it behind `bcombat_dev_body`. With the switch off the mod behaves as `master`.

**Outcome that justifies keeping it.** In fights, the soldiers it takes over are 2 m nearer their cover at least 0.35 s sooner than the same kind of soldier left to `doMove`, reach it at least as often, and are not hit more on the way than the count can exclude ([criteria](#when-to-go-on-revise-or-stop), one of them [replaced](#the-arrival-criterion-replaced)).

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

Read at `e63e5e08`, before it was merged. It is now [part of the same switch](leaderless_cover.md#in-the-dev-feature-body): the takeover is asked first, braking second.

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

Answered by the coordinator before the build:

1. **A squad whose leader is dead:** no takeover in this build. *Lifted since:* a speed cap now [holds him at the cover](leaderless_cover.md#in-the-dev-feature-body) until somebody leads, so he is taken over there too. Not in a player's squad.
2. **Ground past the spot not free:** refused. No earlier brake.
3. **The limit at 90°** stays. The lanes include 60° and 75° and say [where the gain begins](#lanes).
4. **A wounded soldier** with sound legs is taken over if his lane cell keeps its ground. It does.
5. **The upright run** as planned, the crouched run one script variable away (`bcombat_hop_takeover_upright`). Hits are reported with their interval.
6. **The ground check** may take 10 ms at the 99th percentile, for one soldier a frame on a machine. A second one waits a frame.
7. **Order of merges:** on top of the funnel records. `claude/leaderless_cover` comes later.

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

## As built

| Function | What it does |
| --- | --- |
| `bcombat_fnc_hop_takeover_wanted` (`predicates.sqf`) | The cheap constraints: switch, `bcombat_hop_takeover`, 1.2 m/s or more, 90° or more (`bcombat_hop_takeover_bearing`), body within 45° of his motion, rifle in hand and raised, on his feet in a run, not at the [upright tactical pace](#the-takeover-during-a-change-of-gait), not between two postures, a leader who lives |
| `bcombat_fnc_is_leaderless` (`predicates.sqf`) | The predicate of `claude/leaderless_cover`, same name and lines |
| `bcombat_fnc_hop_stop_ground` (`hop.sqf`) | The slide to its farthest end, for three moments of his next step, and the run from where he usually stands. Returns the reason, or the legs it found free |
| `bcombat_fnc_hop_run_ground` (`hop.sqf`) | One straight run to the spot and 1.3 m past it, 0.8 m crouched |
| `bcombat_fnc_hop_steer_stop` (`hop.sqf`) | The stop, the turn while he slides and once he stands, the start of the run |
| `hop_probe`, `hop_start`, `hop_tick`, `hop_check`, `hop_end` | Branches entered only for a takeover. `task_move_to_cover` asks for one with its first probe, and its log entry says "from motion" |

He is checked and started in one unscheduled frame. A machine checks one soldier a frame and the next one waits a frame. Once he stands, `hop_check` looks at the run again if he stands more than 0.35 m from where it was checked. A way that is not free ends the hop as "blocked", and he walks.

The hop record keeps the meaning of `path`, `leg`, `dest` and `start`, which the developer overlay reads. The overlay draws a straight line from where he was taken over, not the bow of his slide.

## Deviations from the plan

- **The slide is checked farther, the run later.** The study's check took the usual stop for granted. When a stop is asked for while Arma has already picked the next stride, which nothing shows, it takes hold one or two steps later. With the study's check a fifth of the takeovers during a change of gait left the checked ground by more than 0.3 m, by up to 2.2 m. The slide is now checked to its farthest end and the run again from where he stands. Checking the run from every possible end as well refused 25 of 26 candidates in the first fights, since the cover's own object stands near the way.
- **The ground is checked once**, in the frame of the start. The dry run makes only the cheap checks. The reason for a refusal still reaches the log.
- **More men are refused:** a lowered rifle, a walk, a body turned more than 45° off the motion, a crouched man faster than his stride or slower than a crouched sprint (he is often getting up). The study had measured the lowered rifle, and its stop is the least certain. Since the review also a man at the upright tactical pace.
- **The kneel** comes only after a hop that ended "arrived", and not where a mission's stance order stands.
- **No settle was added** for a takeover ended before its run. A leg hit, a new order, a `PATH` lock and captivity 0.2 s after the start gave no jump.
- **Not tested:** a ground step past the spot, because the VR world is flat. Lanes at 0° were left out: the study has them.
- **The fight comparison** counts as candidates only soldiers whose formation leader is not moving to cover, since the rule in front of the hop refuses the others in both arms. This was fixed after the first twelve missions and before all those reported here. The wider count is given beside it.

## Results

### Lanes

`ab --base master --head HEAD -k bench_moving_start --repeat 4 -j auto`, runs `ab1-a051409e2cba` (60 frames) and `ab1-a8aa6bca85f6` (30), 176 missions together, no failure and no script error. Read with [lanes.py](../research/probes/moving_start/lanes.py). Seconds sooner than `master`, 2 m nearer / standing at the cover, mean of 3, 6 and 10 m, at 60 frames:

| Cover off his motion | Sprint | Run | Slow run | Crouched run |
| ---: | ---: | ---: | ---: | ---: |
| 45° | +0.20 / +0.66 | +0.20 / +0.36 | −0.37 / +0.08 | −0.44 / −0.41 |
| 60° | +0.22 / +0.34 | +0.24 / +0.61 | +0.20 / +0.48 | +0.44 / +0.06 |
| 75° | +0.36 / +0.65 | +0.30 / +0.66 | +0.35 / +0.68 | +0.49 / +0.10 |
| 90° | +0.54 / +0.83 | +0.54 / +0.81 | +0.61 / +0.87 | +0.57 / +0.35 |
| 135° | +0.82 / +0.81 | +0.95 / +0.99 | +0.95 / +0.98 | +0.95 / +0.60 |
| 180° | +0.85 / +0.91 | +1.10 / +1.06 | +0.99 / +1.07 | +0.87 / +0.57 |

- **Once more on the final code**, with the tactical pace refused: `ab1-e6e68336e8fb` (60) and `ab1-09438a79d0e5` (30), 12 to 16 soldiers a cell and build. At 90, 135 and 180° the sprint gains +0.50 / +0.79, +0.89 / +0.87 and +0.88 / +1.00 s, the run +0.51 / +0.74, +0.92 / +0.95 and +1.07 / +1.01, the crouched run +0.50 / +0.31, +0.90 / +0.51 and +0.86 / +0.51. The slow run gains nothing and loses nothing (0.07 s at most). Pooled as below, with the slow run in it, that is +0.71 / +0.70 s at 60 frames and +0.71 / +0.67 s at 30. 1,426 takeovers at 90° and more: at most 0.26 m outside the checked ground and 0.95 m past the spot, all arrived, knelt and released.
- **Pooled at 90° and more by the study's refused requests:** +0.82 / +0.81 s at 60 frames, +0.85 / +0.84 s at 30. `master` is 2 m nearer after 2.30 and 2.34 s, inside the 2.2 to 2.5 s asked for.
- **The gain begins at 60°** for an upright man and is 0.3 to 0.4 s at 2 m and 0.65 s at the cover at 75°. A crouched man gains at 2 m from 60° on and at the cover only from 90°. The limit stays at 90° as decided.
- **Below the 0.5 s asked for:** the crouched run at 90°, 0.35 s at the cover. Over 10 m he gains 0.1 to 0.3 s there.
- **Ground:** 1,434 takeovers at 90° and more, at most 0.26 m outside the checked legs, at most 1.06 m past the spot. All arrived, all knelt, all were given everything back (1,584 of 1,584 soldiers on both builds at both rates). Median of the check 3 ms, 99th percentile 6, most 8.
- **A body wound of 0.7 with sound legs:** upright +0.55 to +1.05 s at 2 m, crouched +0.55 to +0.96 s (runs `ab1-74a1f972f2c9` and `ab1-7f54263c0eb3`). The ground is kept, so he stays admitted.
- **Switch off:** the two scenes with it off differ from `master` by 0.15 s at most, in both directions. `bench_hop` against `master` (`ab1-1f442534df85`, three repeats) shows no change of arrivals.
- **The slow run is no longer taken over.** Its column was measured before the [tactical pace](#the-takeover-during-a-change-of-gait) was refused. Such a man now walks as on `master`.
- **While he changes his gait**, the hard case, 12 missions of a scratch probe on the final rule: 24 of some 2,190 takeovers left the checked ground by more than 0.3 m, 3 by more than 0.6 m, one by 1.25 m, most in the first second of a run or sprint. [Since then](#the-takeover-during-a-change-of-gait) those are refused. The look-ahead of the running hop still stops him in front of an obstacle.

### The ambush

The study's fight probe with [both arms in every mission](../research/probes/moving_start/README.md#the-build-in-two-arms), side by side on one server: 24 missions as planned (`--first 2200` and `2212`) and 12 more on the final rule with only four servers up (`2230` and `2236`), half of each at 60 and half at 30 frames. The arms alternate by field and mission, so neither has a build, a launch order or a server to itself.

| Candidates | Control, 137 | Moving start, 108 | Difference, 95% interval |
| --- | ---: | ---: | ---: |
| 2 m nearer, median, 60 frames | 2.52 s | 1.61 s | −0.90 [−1.98, +0.69] |
| 2 m nearer, median, 30 frames | 2.92 s | 1.73 s | −1.19 [−2.42, −0.27] |
| 2 m nearer, median, both | 2.70 s | 1.66 s | −1.04 [−1.77, −0.53] |
| Holds his cover | 49% | 60% | +11 points [−1, +23] |
| Time to the hold, those who hold, the 24 missions | 3.36 / 2.94 s | 2.54 / 2.32 s | 60 / 30 frames |
| Dies on the way | 36% | 31% | −6 points [−18, +5] |
| Hits between request and hold | 1.96 | 1.71 | −0.25 [−0.72, +0.24] |

A man who never comes 2 m nearer counts as later than all others. With the followers whose leader is running to cover counted against the method, the 24 planned missions give −0.24 s [−0.91, +0.07].

| Criterion | Result |
| --- | --- |
| Control 2 m nearer after 2.47 ±0.2 s | 2.62 and 2.65 s in the 24, 2.35 and 2.52 s in the 12: met |
| 2 m nearer 0.35 s sooner at both rates | 0.90 and 1.19 s: met. At 60 frames the interval includes none |
| As large a share holds | 60% against 49%: met |
| 80% of the admitted arrive | **62%, 53 of 85: missed.** [Replaced](#the-arrival-criterion-replaced) by the share of the shipped hop, 58%: met |
| Nobody more than 0.3 m off the checked ground | 0.27 m at most: met |
| Interval for hits not wholly above +0.2 | Met |
| Check at 10 ms or less, 99th percentile | 6 ms in the lanes and 8 ms with four servers up. **14 ms with twelve servers up beside other work** |

**The funnel.** Of 100 requests 16 were admitted by the dry run, 11 with the leader rule. Of 108 candidates in the treated arm 78 were taken over, 17 had come to a stand before the task's thread got to them and hopped from rest, and 13 walked or got no order. With four servers up it was 32 of 36, so that loss is the crowded host. Of all 85 taken over, 70 came to the run, 53 arrived and 57 held. Of the 32 others 21 died or were wounded, 9 got a new order, one was blocked and one stalled.

**On the 80%.** It was written without knowing how lethal the ambush is. The shipped hop from rest arrived in 461 of 790 in the same missions, 58%.

**Set aside.** 48 earlier missions on nearly the same build. Their dry run was made inside the cover task's thread and held it up, so the control came 2 m nearer after 2.58 to 2.77 s and missed the calibration in three of four blocks. They point the same way: together with the 24 planned missions 0.6 s sooner at 60 frames and 0.9 s at 30.

### The whole fight

`bench_teamfight`, broken ground, 24 against 24, ten mirrored pairs a run at 60 frames. All missions healthy.

| Compared | Takeovers in ten fights | Attackers alive | Defenders alive | Ground gained, m | Sustained stops |
| --- | ---: | ---: | ---: | ---: | ---: |
| Switch on against off, `ab1-1f47c1eda3da` | 4 | −0.10 [−0.20, −0.01] | +0.12 [+0.01, +0.24] | −16 [−34, +3] | +0.02 [−0.01, +0.05] |
| The same, final rule, `ab1-3ac5a912014f` | 12 | −0.07 [−0.14, −0.00] | +0.12 [+0.05, +0.20] | −28 [−43, −13] | +0.05 [+0.02, +0.08] |
| **The moving start alone:** `master` against this build, switch on in both, `ab1-a4f0242e23e7` | 8 | −0.11 [−0.27, +0.03] | +0.01 [−0.09, +0.12] | +5 [−4, +15] | −0.01 [−0.04, +0.02] |
| The wounded hop alone: `master`, switch on against off, `ab1-d81cfcb23af2` | 0 | −0.06 [−0.10, −0.01] | +0.05 [−0.03, +0.11] | −6 [−18, +7] | +0.01 [−0.01, +0.02] |

- Fewer attackers live in all four, and in both panels of the whole switch more defenders live and the attack gains less ground. That raised the question the next section answers.
- **Why so few takeovers here.** Soldiers of a large fight are crouched, prone or at rest when they ask, and nine in ten of those taken over were crouched. In the first panel most of the moving ones were crouched men whom a wound had slowed, and the rule read them as getting up. That is repaired in the final rule.

### Why the two panels came out worse

Read with [switch_funnel.py](../research/probes/moving_start/switch_funnel.py) from the action records and the fight observer: 110 missions with the switch off (40 of them the shelf control of `master`), 20 with the wounded hop alone and 70 with the whole switch, the [deciding panel](#the-deciding-panel-on-the-switch) included.

**What the switch changes,** every path of it, and how often in a fight of 24 against 24:

| Path | Whom it touches | A fight |
| --- | --- | ---: |
| `hop_wounded` in the dry run, for every kind of hop | A soldier at overall damage 0.5 or more with sound legs who asks for cover | 8.4 of 95 requests: 5.5 by defenders, 2.9 by attackers |
| `hop_wounded` in the running hop | A man wounded in the body while he hops is no longer stopped | Part of the row above and of the sound men's runs |
| The takeover: stop, turn, upright run, kneel, longer look ahead, "blocked" from where he stands | A soldier on the move whose cover lies 90° or more off | 1.3, of them 1.1 by defenders |
| "stop not clear", "not clear past the spot", "stop too near", "next frame" | The same man where the ground check says no. He walks, as he does with the switch off for "no room to blend" | 1.2 |

Nothing else reads the switch. A soldier at rest and unhurt meets the same code. The kneel and the upright run belong to the takeover alone.

**1. The control was lucky.** The 30 missions with the switch off in the three earlier panels gained 77 m and lost 11% of the attackers. The 80 missions of `master` on the shelf gained 64 m and lost 18%, with the same behaviour: about 3 standard errors apart. The missions with the switch on sit where the shelf sits, at 61 m. The two missions of a pair are no more alike than any two, so the shelf is as good a control as the partner. This was seen after the fact and explains the size of the loss, not whether a small one is there.

**2. The deciding panel does not repeat the loss** ([below](#the-deciding-panel-on-the-switch)).

**3. What does remain is a shift towards the defender.** All missions together:

| | Off, 110 | Wounded hop alone, 20 | Whole switch, 70 | Whole less off |
| --- | ---: | ---: | ---: | ---: |
| Defenders alive | 0.13 | 0.17 | 0.20 | **+0.08 ±0.04**, 3.6 standard errors |
| Attackers alive | 0.83 | 0.84 | 0.79 | −0.04 ±0.05 |
| Ground gained, m | 68.7 | 63.9 | 60.8 | −7.9 ±5.9 |
| Sustained stops | 0.40 | 0.41 | 0.42 | +0.02 ±0.01 |
| Covers held a fight | 63 | 68 | 72 | +9 ±5 |

Up to the 60th second the attack has come just as far in every arm (34 to 35 m). The ground is gained after the defence breaks, so it follows from who lives. The same number of men die: 25.0 a fight without the switch, 24.2 with it.

**4. The wounded man is better off, not worse.** First request of each man with a body wound and sound legs, both sides, off against on with 95% intervals:

| | Off | On | Difference |
| --- | ---: | ---: | ---: |
| Holds his cover | 0.50 | 0.64 | +0.14 [+0.08, +0.21] |
| Called off, nearly always timed out | 0.18 | 0.05 | −0.13 [−0.18, −0.09] |
| 2 m nearer, median | 3.06 s | 2.54 s | −0.52 [−0.75, −0.33] |
| Hits on the way | 0.44 | 0.37 | −0.07 [−0.18, +0.04] |
| Dead 10 s after asking | 0.32 | 0.31 | −0.01 [−0.07, +0.06] |
| Dead 30 s after asking | 0.50 | 0.45 | −0.05 [−0.12, +0.03] |

- *Attackers alone:* they hold more often too (0.65 to 0.78), but 0.16 against 0.09 are dead 10 s after asking, +0.07 [0.00, +0.15]. At two such men a fight that is at most 0.3 men of 24, so it cannot carry the loss that was seen. And it was the control's luck as well: in the [one-sided panel](#the-switch-for-one-side-only) 0.16 are dead after 10 s with the hop and 0.16 without it.
- *Defenders alone:* of every request with such a wound 0.68 were dead after 30 s without the switch and 0.57 with it, −0.11 [−0.19, −0.03].

**5. Where the men who live come from.** Of the 1.8 defenders more a fight, a third had ever asked for cover with a body wound. The rest never touched a changed path. So most of the shift is what follows in the fight from a few men who hold and fire on, or chance. The records cannot tell the two apart, which is why the [one-sided panel](#the-switch-for-one-side-only) was run.

**The takeovers** in these fights: 91, 95% held, two hits in thirteen runs, 2.2 s to the hold. They do no visible harm and are too few to move a fight.

**Not found:** any path of the switch that acts on men it was not meant for. So there is nothing to repair here.

**How far to trust it.** The tables read some fifteen measures for ten groups of men, so single intervals that just miss zero say little. The defenders' lives were not named beforehand, and stand at 3.6 standard errors over all missions, the first two panels included. The [tactical pace](#the-takeover-during-a-change-of-gait) was refused only after all these fights. It would have touched one of their 91 takeovers.

### The deciding panel on the switch

**Written before its first server started**, 25 December. The question: is the attacker worse off with the switch, as the two panels said? Everything the held records can say comes [first](#why-the-two-panels-came-out-worse).

- **Compared:** this branch with the switch off and on, broken ground, 24 against 24, 60 frames, action records on both sides, in blocks of five mirrored pairs (ten missions a side), four blocks at most.
- **Named beforehand:** attackers alive (`aAlive`) and ground gained (`aFwdM`).
- **Read against:** the missions with the switch off in the same panel and the 40 missions of the shelf control `ab1-1a880caa063f`, which behave the same. The two missions of a pair are no more alike than any two of one scene ([record](../research/pair_symmetry.md)), so nothing is lost by it. The earlier panels are left out: they raised the question. Welch's interval, 98.75% because there may be four looks.
- **The loss is confirmed** if for either measure the whole interval lies below zero and the mean loss is at least 0.06 or 8 m. Then the wounded hop and the moving start run apart at the same size.
- **A loss of the size seen is excluded** if the intervals lie wholly above −0.09 and −15 m. The panel stops.
- **Open** otherwise: another block while blocks are left, then the size that remains is reported.

**Outcome.** Four blocks, 80 missions, all healthy: `ab1-26b7c23f0452`, `ab1-a77fad9e0163`, `ab1-06bf27ce5dbb`, `ab1-9a953d538a49`.

| | Off, this panel, 40 | Off, shelf, 40 | On, 40 | On less off, 98.75% | 95% |
| --- | ---: | ---: | ---: | ---: | ---: |
| Attackers alive | 0.82 | 0.80 | 0.80 | −0.01 [−0.10, +0.07] | [−0.08, +0.05] |
| Ground gained, m | 67.7 | 63.5 | 60.9 | −4.7 [−14.7, +5.4] | [−12.5, +3.2] |
| Defenders alive, not named | 0.13 | 0.15 | 0.20 | +0.06 [−0.01, +0.13] | [+0.01, +0.12] |

Against the panel's own 40 missions alone it reads: attackers alive −0.02 [−0.10, +0.06], ground −6.8 m [−15.6, +2.1], defenders alive +0.07 [+0.01, +0.13], at 95%. The shelf was chosen as part of the control before the run, but after it was known to lie low, so this stricter reading stands beside the other.

The loss is not confirmed. A loss of ground of the size seen (22 m) is excluded either way. For attackers alive the interval ends at −0.098 where the rule asked for −0.09, so by its letter the rule stays **open** there. A loss of 10 points is about the most that is left, one of 5 is well possible.

### The switch for one side only

**Written before its first server started**, 25 December. Both sides of a fight have the switch, so "more defenders alive" can mean that it helps a soldier and the defender has more use for it, or that it harms the attacker. One fight tells them apart: **the switch for the attackers only against the switch for the defenders only.** Two scratch builds of this branch whose two switch predicates ask which side the soldier is on, the setting on in both. Blocks of ten missions a side, four at most.

- **It helps whoever has it** if defenders alive (named beforehand, `dAlive`) are more with the switch on their side, the whole 98.75% interval above zero.
- **It harms whoever has it** if that interval lies below zero, or the whole interval of attackers alive (`aAlive`) lies above zero.
- **Open** otherwise after four blocks, with the size that remains.

**Outcome.** Four blocks, 80 missions, all healthy: `ab1-54846975ce43`, `ab1-7f0b17b5ef3d`, `ab1-9e5c5711ac79`, `ab1-ddcc6f0b0d13`.

| | Off, 110 | Attackers have it, 40 | Defenders have it, 40 | Both, 70 | Defenders less attackers, 98.75% | 95% |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Defenders alive | 0.13 | 0.12 | 0.17 | 0.20 | +0.05 [−0.03, +0.13] | [−0.02, +0.11] |
| Attackers alive | 0.83 | 0.81 | 0.82 | 0.79 | +0.01 [−0.08, +0.10] | [−0.06, +0.08] |
| Ground gained, m | 68.7 | 67.7 | 64.7 | 60.8 | −3.0 [−13.5, +7.5] | [−11.2, +5.1] |

**Open by the rule, and no sign of harm.** With the switch for the attackers alone the fight is the fight without it. The extra defenders and the shorter advance appear where the defenders have it, at about half the size seen with both. That fits a soldier who is helped and a defender who needs it oftener, and is not proven. The intervals would still hide a harm of up to 3 points in the defenders' lives and 10 in the attackers'.

**The wounded attacker,** the open point above: of the first requests 0.74 hold with the hop and 0.56 without, and 0.16 are dead 10 s after asking in both.

### Tests

On the code with the tactical pace refused (`c4f80b52`):

- `hemtt check` clean, `hemtt build --no-bin` built, `self-test` passed.
- `run_tests.py --hc -j auto`: 107 passed, 0 failed, 0 script errors, `test_hc_locality` passed, at the first attempt.
- `test_moving_start`, with a new case for the tactical pace, 10 of 10.

Before it, on `89f650ed`: 107 passed in the third full run. Two earlier ones failed: `test_opening` and `test_hc_locality` in one server with 37 to 41 servers up and the host swapping, and `test_peek_arrival` once. Alone they passed 6 of 6, 6 of 6 and 12 of 12. `test_hc_framework_guards` 10 of 10.

### The unsteady guard test

`test_c3_hop_guards` was reported to fail once in twelve on `master`, in the case "arrival under `ATTACK` must not teleport back". On unchanged `master` it passed 23 of 24, and the one failure was a fixture that never got its `ATTACK` order. The set-back it guards against is real and rare: [open engine fact](#open-engine-fact-the-set-back-after-a-hop-under-attack).

## The coordinator's answers, and what followed

### The arrival criterion, replaced

The plan asked that 80% of the takeovers arrive. **It is replaced by: at least the share of the shipped hop from rest in the same fights.** The 80% were written without a count of how many arrive at all in that ambush. The shipped hop, which nobody disputes, arrives in 58% there (461 of 790), because men are shot on the way. An absolute figure measures the scene, a share beside the shipped hop measures the takeover. By the new criterion it passes with 62% (53 of 85). Changed after the result was known, on the coordinator's word, 25 December.

### The limit and the check's time

The limit stays at 90° until the fights are understood, one variable at a time. 14 ms at the 99th percentile with twelve servers up is accepted; it is 6 to 8 ms otherwise.

### Why a man whose leader runs to cover gets no first hop

*The rule was [loosened on 26 December](leader_rule.md#adopted-26-december). What follows is how it stood before.*

**The rule** stands in `_runHop` of `bcombat_fnc_task_move_to_cover`. It holds for a first hop only, for a formation follower in an AI-led squad whose leader is on this machine and himself on a run to cover. Such a man gets the walk at once. It came with `912483d4` on 17 December, as part **H** of the [cover policy](cover_launch_integrity.md#editable-routes-and-overlapping-cover-moves) the maintainer played and chose for v1.27.

- **The mechanism.** A hop gives no order of its own. Until the walk behind it the man still stands under his formation plan. When his leader leaves for cover, Arma turns that plan into another one in the same moment ([seen](perceived_evidence/movement.md)), and bCombat's guard against a newer order cannot tell this from a word of the mission. His run is then given up. With the walk first he has a destination of his own before the leader's plan changes under him.
- **The evidence.** In the [cover policy study](../research/cover_policy.md#what-earns-its-place) both men of a pair reached shelter in 36 of 36 trials with the rule and in 25 without. The price was known: the partner hopped once instead of 14 times.
- **The test.** `test_cover_followers` holds it: a follower with a viable hop gets `doMove` when both leave together, and leaves first.

**What it refuses.** In 200 missions of 24 against 24, 1.75 first orders a fight, 2% of all. Those men are 2 m nearer after 2.35 s where a hop takes 1.8 s, and 93% of them hold. Only one in twelve was moving, so it costs the takeover 0.14 men a fight there. **In the ambush it is a third:** 114 of the 359 candidates, since a squad of six is shot at together and its leader runs too.

**If it is ever loosened:** a hop that began under the rule's case would have to outlive the change of the formation plan, which `bcombat_fnc_hop_order_replaced` would have to recognise. The pair trials of the cover policy study are the test for it. *Since tried:* the change cannot be told safely from an order, but a run that begins with a `doMove` of its own keeps its plan. The [investigation](leader_rule.md) led to that, and it is now on by default.

### The takeover during a change of gait

**One condition removes the bad cases and it is built:** a soldier at the upright tactical pace (`amovpercmtac…`) is not taken over. Arma passes through that pace for 0.3 s at the start of every run, and there one stop in thirteen left the checked ground.

| [Probe](../research/probes/moving_start/README.md#two-probes-of-the-build), 12 missions each | Taken over | More than 0.3 m off | More than 0.6 m | Most |
| --- | ---: | ---: | ---: | ---: |
| Before | 2,195 | 24 | 3 | 1.25 m |
| With the condition | 2,012 | 10 | 0 | 0.48 m |

- **What it costs.** One of 91 takeovers in 24 against 24 and three of 85 in the ambush. Whoever *keeps* to that pace loses the 0.6 to 1.0 s the lanes show for a slow run. He nearly always has a speed cap, which refuses the takeover anyway.
- **What is left:** 7 of 369 crouched runners, most of them getting up, and 3 of 1,641 upright ones. *The takeover still leaves the criterion of 0.3 m in this hard case, by up to 0.18 m.* No condition was found that shows them beforehand. In steady lanes and in the ambush nobody left the ground by that much (0.26 and 0.27 m).
- Other conditions were tried on the same records and catch less for more: a pace that does not fit the animation (2 of 24 caught, 7% refused), less than 0.3 s in his animation whatever it is (19 of 24, 28% refused).

### Open engine fact: the set-back after a hop under ATTACK

Arma sets a soldier back by about 2 m along his old way, 0.7 to 1.2 s after a hop has handed `MOVE` back under an engine `ATTACK`, during the change of posture of the fire task that follows. **4 of 882 hops on plain `master`.** `setDestination` with `DoNotPlan` at the hand-back does not prevent it (2 of 686). The switch plays no part, and no small repair was found. Probe: [setback.sqf](../research/probes/moving_start/start/setback.sqf), 49 lanes a mission, [how to run it](../research/probes/moving_start/README.md#two-probes-of-the-build).

## Decisions needed

None before the next step. For the maintainer, in their own time:

1. **Loosen the leader rule?** The figures are [above](#why-a-man-whose-leader-runs-to-cover-gets-no-first-hop). Recommended: not now. It matters in small squads, and it needs a hop that outlives a change of the formation plan. *Loosened since, 26 December: [record](leader_rule.md#adopted-26-december).*
2. **75° for upright men?** The lanes would carry it. Recommended: after the upright first hop, as a run of its own.

## Handoff

- **Branch** `claude/body_moving_start`, code last changed and tested at `c4f80b52`. The commits after it change documents only. The lanes and the fights ran on `89f650ed`, before the tactical pace was refused.
- **Script variables:** `bcombat_hop_takeover` (false leaves only the wounded hop), `bcombat_hop_takeover_bearing`, `bcombat_hop_takeover_upright` (false sends everybody in the crouched run).
- **Cost:** 63 queued runs, 1,271 server processes, 25 process hours for the build. 11 runs, 194 processes, 8.5 process hours for the question of the fights, the gait probe and the tests after it. Set aside: the 48 ambush missions above, two pilots of the arms script, and the lanes of two earlier versions of the ground check.
- **Open:** human play. Whether the defender's gain is the switch's doing or chance. Corners, uneven ground. The dead leader has its [answer](leaderless_cover.md#in-the-dev-feature-body).
- **Next:** the [upright first hop from standing](upright_start_build.md), built on `claude/body_upright_start`.
