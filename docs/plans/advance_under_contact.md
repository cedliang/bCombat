# Advance under contact: a protected bound along the route

[Roadmap: the advance that stalls during contact](../decision_roadmap.md#movement-fluidity) · Prototype, 23 December 2026, not merged · Base `c95a855` · Work `claude/advance_under_contact` (control arm `claude/advance_under_contact_control` at `5e0656f`)

## Decision and scope

In contact, a squad on a live MOVE waypoint stalls: in ten 24v24 assaults the positioning build stood still more than v1.25, mostly soldiers on a live route with no task. This prototype tests one answer: a soldier who has gained no ground on his squad's route for a while is offered a protected position farther along it, in the shared voluntary comparison, and the existing cover task carries him there.

It is behind one CBA setting, **Experimental: Advance Under Contact** (`bcombat_allow_advance_bounds`), on by default on this branch. Nothing else changes when it is off. No waypoint is created, moved or completed, no order is replayed, and there is no squad-level plan: each soldier decides for himself.

**Outcome.** The bound works mechanically, but it is chosen about once per squad per two-minute fight, and no change in the squad's advance can be told from the noise. The measurement shows the stall is mostly somewhere else. Leaders lose their time to bCombat's own cover moves and holds under fire. Followers lose theirs to Arma's own ATTACK. Standing on MOVE comes in two-second stops, not long stands. The control arm does nothing measurable either. I recommend not merging this as it stands. [Results and handoff](#results-and-handoff) lists the next steps.

## Evidence before implementation

- **Confirmed: the benchmark reproduces the stall on master.** `bench_advance_contact` (below) in an A/A on `c95a855` (`ab1-d04bb2c37ccc`, two repeats, four trials a side per scenario):
  - With damage on, soldiers stood on MOVE without a task 0.43 and 0.39 of the time. Leaders did 0.41 and 0.44, and 0.44 and 0.47 after 90 s.
  - With damage off, the mean gain in 75 s was 25 m and 39 m.
- **Confirmed, entry points at the base.**
  - `bcombat_fnc_initiative_try` (`voluntary.sqf`) runs for every soldier in COMBAT on the maintenance sweep, about every 3.2 s. A soldier on MOVE gets only continue, recover and a fixed "advance" (ordinary travel, 6 + 4·bold) there.
  - `position_free` and `voluntary_free` need an empty command and no active waypoint.
  - `initiative_offer` skips MOVE.
  - Long strides cannot act in COMBAT.
  - The formation refresh is off while strides are on.
- **Confirmed: where the time goes.** A diagnostic probe wrapped the benchmark's damage-off scenario (two trials, not committed). It sampled every west soldier's state every 3 s and every leader's every 0.5 s.
  - **Leaders, 0.5 s samples, about 470 leader-seconds, prototype build.**

    | State | Seconds | Bouts | Median bout | Bouts of 5 s or more |
    | --- | ---: | ---: | ---: | ---: |
    | Standing on MOVE, no task | 132 | 53 | 2.1 s | 4 |
    | Walking | 124 | 51 | 2.1 s | 3 |
    | In a bCombat task (mostly cover moves) | 103 | 27 | 2.6 s | 6 |
    | Holding cover on bCombat's STOP | 82 | 15 | 5.7 s | 9 |
    | Standing in Arma's ATTACK | 21 | 13 | 1.6 s | 0 |

    The leader's stand on MOVE is Arma's COMBAT stop-and-go: short stops between short legs. It is not a long stand. About 40% of his time belongs to bCombat's reactive cover. Most of those moves go sideways, and a hold follows each one.
  - **All west soldiers, 3 s samples (976 soldier-samples, build without the ATTACK extension).**
    - 32% were in Arma's engine ATTACK, the largest single state.
    - 10% had no route duty because their leader was holding, attacking or in a cover move.
    - 9% were under a bCombat speed cap (a fire pause or an attack pause).
    - 8% stood in a bCombat hold.
    - Only 10% were standing on MOVE for less than the wait.
- **Verify, unconfirmed.** Why a leader waits between legs in COMBAT. Arma's waiting for its formation is assumed, not probed.

### The benchmark

[`bench_advance_contact`](../../tools/test_harness/bcombat_test.VR/bench/bench_advance_contact.sqf), committed separately in `ad66029`, runs in the standard harness.

- **Setup.**
  - Two west squads of six (TL, AR, GL, three riflemen) start 56 m apart, in WEDGE, AWARE, at NORMAL speed, with MOVE waypoints 190 m north.
  - Six east defenders stand at about 200 m behind a belt of barriers, in COMBAT and YELLOW, with no waypoint.
  - The ground between has four belts of cover, 27 objects. Both sides are revealed at the start.
- **Scenarios.** Two trials per scenario, 3 km apart.
  - `contact_assault`: damage on, 150 s.
  - `contact_sustained`: damage off, 120 s. Both waypoints move 70 m east at 75 s. Forward metrics freeze at the edit, and `eastGain` and `leadEast` measure following the moved waypoint.
- **Metrics.**
  - Forward gain: mean, slowest man and leader.
  - Shares of man-time:
    - still
    - standing on MOVE without a task (all, leaders, after 90 s)
    - in stops of 4 s or more
  - Counts:
    - stops of 10 s or more per man
    - men moving at once, and the share of time four or more move
  - Exposure:
    - exposed, screened and holding cover
  - Activity:
    - cover moves and bounds per man
    - shots by each side
  - Survivors on both sides (assault only)
  - The leader's plan share (sustained only)

## Proposed change

**Trigger.** On the sweep, in `bcombat_fnc_initiative_try`, `bcombat_fnc_advance_offer` runs for a soldier who meets all of these:

- He is in COMBAT, in detail range and not holding cover.
- He has a perceived enemy more than 15 m away.
- He has a **route duty** (`bcombat_fnc_advance_duty`). For the leader of an AI-led squad on an unfinished MOVE waypoint, whose own command is MOVE and whose plan is LEADER PLANNED within 3 m of the waypoint, that duty is the waypoint. For a follower of such a leader it is his formation slot, if he is in formation (FORMATION PLANNED) or in an engine ATTACK of his own.
- He is more than the least gain plus 2 m from that duty point.
- He has **gained less than 4 m toward the waypoint in 10 s (leader) or 8 s (follower)**. This is the progress clock, `bcombat_fnc_advance_stood_for`.
- He is standing (under 0.3 m/s).
- He is not under fire (suppression 25 or less, no hit or incoming round in 2 s).
- He has not searched in the last 4 s.

**Why a progress clock rather than a stand timer.** A first version counted seconds on one spot (8 s, then 5 s). Leaders almost never qualified, because Arma's stops last about 2 s. The clock now reads the rate: less than 4 m in 10 s is under 0.4 m/s.

- bCombat's own cover moves and holds keep it running. Those are most of what stops a leader, so the first lull after a hold can carry him on.
- It starts over when the waypoint moves.
- It also starts over when a check finds someone else's order, a player-led squad, hold fire, no route duty or the soldier at his duty point, or after a 20 s gap between checks.

**Permissions** (`bcombat_fnc_advance_block`, hard, in this order).

| Reason | What blocks the offer |
| --- | --- |
| "disabled" | The setting, Cover or Initiative is off |
| "not eligible" | Not a local AI soldier |
| "player-led" | A player leads the squad |
| "command" | A command other than none or MOVE. A follower's engine ATTACK is allowed. |
| "mission lock" | `forceSpeed`; cover not allowed (`can_move_to_cover`: HOLD, GUARD and SENTRY waypoints, `PATH`/`MOVE` locks, busy commands, `doStop`); an `AUTOCOMBAT`, `SUPPRESSION`, `COVER`, `FIREWEAPON`, `TARGET` or `AUTOTARGET` lock; a mission `unitPos` |
| "hold fire" | `may_open_fire` fails |
| "no enemy" | No perceived enemy target |
| "no route duty" | As above |
| "there" | He is already at his duty point |
| "moving" | He is moving |
| "not stood long" | The progress clock has not run long enough |
| "not in a fight" | Not in COMBAT or not in detail range |
| "busy" | A task, the movement owner, a cover retry, grenade evasion or a scout |
| "under fire" | As above |
| "searched lately" | A search in the last 4 s |

A first version also barred a soldier who had fired in the last 2 s. That pre-empted the comparison, because fighting from here is one of its options. It was removed: a soldier with a working shot scores 13 to 30 for staying, which a bound rarely beats.

**Candidates.**

1. **Search area.** `cover_collect` in slot-projection mode searches a lane toward the duty point. It reaches up to 40 m, and no more than 10 m past the duty point. It is 20 m wide for a leader and 10 m for a follower. Buildings are left out.
2. **Selection.** Slots that gain at least 8 m (leader) or 4 m (follower) are ranked by gain. Up to ten are checked and four offered.
3. **Filters.**
   - A leader's landing must stay within 50 m of his squad's middle.
   - Reserved, occupied and blocked spots are skipped.
   - The landing must screen two of the three crouched torso heights against the perceived threat point.
   - An engagement pose is taken only where its lane is clear.

**Scores**, on the shared scale.

- **Position value.** Each candidate is scored with `bcombat_fnc_position_value`, the positioning trip's 24 s value, plus a progress term of 0.3 per metre gained. A wall in the straight line adds 3 s of delay.
- **Path exposure.** It is charged against standing still. A soldier who is himself unscreened where he stands pays only for the exposure beyond the run's own length. For a straight run that is nothing, because the same seconds standing would be exposed too. A soldier in cover pays the full charge, so he stays unless the run is protected. Before this change every bound scored below zero (the first measured offer scored −31, with −40 from 34 exposed metres). After it, bounds scored 8 to 23.
- **Ordinary travel.** The "advance" option for a soldier who gets the offer is scaled down by wait ÷ stalled time, to no less than a quarter. Arma is not moving him, so carrying on is worth less.
- **Ties.** The first maximum wins (`utility_best`).

| Situation | Expected result | Reason |
| --- | --- | --- |
| Leader in the open, under 4 m gained in 10 s, a barrier 20 m ahead along the route | Bound to its lee | Protection and progress outweigh the decayed travel |
| Same, he has a working shot from where he stands | Stays and fights | Continuing with a view scores 13 to 30 |
| Same, he already stands in cover | Usually stays | Full exposure charge for the run |
| A HOLD waypoint, `doStop`, `forceSpeed`, a player lead, hold fire or a lock | Nothing | Hard permission |
| Follower in Arma's ATTACK, slot 20 m ahead, cover in the lane | Bound toward the slot by `moveTo` or hop. ATTACK kept. | As a halt does |
| Waypoint moved during the hold | He follows the moved waypoint | Ordinary rejoin, test E1 |

**Commit and ownership.**

- `bcombat_fnc_advance_commit` rechecks `can_move_to_cover`. It then calls `task_set` for `bcombat_fnc_task_move_to_cover` at initiative priority, with trigger `"advance"`, and blacklists the landing for 25 s.
- Reactive tasks preempt it.
- The executor treats `"advance"` like incoming fire for the route hop and the launch hop, so a run can reach 40 m along a planned route. Its travel deadline is 6 s + 0.5 s per metre, as for a positioning trip.
- The ordinary arrival `doStop`, hold and `task_rejoin` hand him back. A leader holds with his prior move and is released "order resumed" by `doFollow` on himself. A follower is anchored to his leader.
- Under an engine ATTACK, `cover_travel` uses `moveTo` and leaves the ATTACK in place.
- There is no new issue site. The [ownership entry](../command_ownership.md) records the trigger, the variables and the cleanup.
- **Variables.**
  - `bcombat_advance_since`: the progress clock.
  - `bcombat_advance_next`: the search charge, stamped only when the comparison commits.
  - Both are cleared on commit (the clock), on locality loss (`on_unit_local`) and out of scope (`maintenance_release_out_of_scope`).

**Rejected alternatives.**

- **A periodic personal move**, as in the v1.25 helper. It is an anti-stall loop that fights later waypoint edits.
- **A squad-level bound order.** That would be a planner, which is an anti-goal.
- **Leaders in engine ATTACK.** Their plan belongs to the group's attack, so this would overrule Arma's group engagement rather than an individual choice. It is left out by design.
- **A stand timer.** Measured not to fire (see above).

## Implementation and verification

| Step | Functions or files | Check and expected outcome |
| --- | --- | --- |
| Measurement | `bench/bench_advance_contact.sqf` (`ad66029`) | Master A/A reproduces the stall (above) |
| Control arm | `maintenance.sqf`: the formation refresh also runs while the group reads COMBAT with strides on (`5e0656f`, reverted in `fd78f02`) | A/B against `c95a855`, below |
| Prototype | `lib/advance.sqf` (new); `voluntary.sqf` (offer, commit, search charge); `task.sqf` (trigger `"advance"` in the route hop, launch hop and travel deadline); `config.sqf`; `unit.sqf`; `maintenance.sqf` cleanup (`76f5365`) | `test_advance_contact` passes. A/B below. |
| Guards | `tests/test_advance_contact.sqf` | G1: each permission off in turn, the clock restarting after a foreign order, and a soldier who has just fired still being compared. G2: the progress clock (too short, long enough, a step gained, a gap, a moved waypoint). O1/O2: a wall ahead earns a bound to its lee that outscores stalled travel. Open ground and a wall behind earn none. E1: the real executor carries the leader to the landing, holds and returns him to an edited waypoint with no STOP left. |
| Settings | `test_settings_init.sqf` | The new setting, default on |

**Not tested automatically.** The engine-ATTACK follower branch of `advance_duty`. An ATTACK under a leader who keeps his MOVE could not be set up deterministically in the time available.

## Results and handoff

All runs used `python3 tools/run_tests.py ab -k advance_contact --repeat 4 -j 2`. Each had four repeats with two trials per scenario, so 8 trials a side per scenario. Every container finished with no fixture failure and no script error. Reviewed with `tools/analyze_benchmarks.py` against the shared baseline `c95a855`. The A/A `ab1-d04bb2c37ccc` used an earlier mission digest, so the analyzer refuses to pair it. **The base side of the two runs is the noise check instead.** The same build gained 82.5 m and 108.1 m in the assault, and its leaders 87.8 m and 135.2 m.

| `contact_assault`, damage on, 150 s | Master (proto run) | Prototype `76f5365` (`ab1-a07d734e4426`) | Master (control run) | Control `5e0656f` (`ab1-4a6e3e196b53`) |
| --- | ---: | ---: | ---: | ---: |
| Mean gain, m | 82.5 | 88.4 (3 of 4 repeats up) | 108.1 | 103.5 |
| Slowest man's gain, m | 40.7 | 37.0 | 67.9 | 53.5 |
| Leader's gain, m | 87.8 | 97.9 | 135.2 | 114.8 (4 of 4 down) |
| Standing on MOVE without a task | 0.43 | 0.37 (4 of 4 down) | 0.41 | 0.40 |
| Same, after 90 s | 0.51 | 0.42 | 0.45 | 0.42 |
| Stops of 10 s or more per man | 2.58 | 2.28 | 2.47 | 2.50 |
| Men moving at once | 3.25 | 3.33 | 3.65 | 3.58 |
| Exposed share | 0.38 | 0.34 | 0.31 | 0.32 |
| Cover moves per man | 0.67 | 0.89 | 0.70 | 0.70 |
| Bounds per man | 0 | 0.09 (about 1 per 12-man trial) | 0 | 0 |
| West alive of 12 | 10.75 | 10.50 | 11.38 | 10.88 |
| East alive of 6 | 1.25 | 1.38 | 1.12 | 0.50 |
| West shots per man | 35.2 | 31.0 | 29.7 | 33.2 |

| `contact_sustained`, damage off, waypoint moved at 75 s | Master (proto run) | Prototype | Master (control run) | Control |
| --- | ---: | ---: | ---: | ---: |
| Mean gain by 75 s, m | 32.2 | 35.2 | 30.0 | 29.6 |
| Slowest man's gain, m | 7.1 | 8.8 | 10.5 | 8.6 |
| Leader's gain, m | 57.4 | 53.0 | 49.7 | 46.1 |
| Standing on MOVE without a task | 0.27 | 0.30 | 0.28 | 0.33 (4 of 4 up) |
| Holding cover | 0.10 | 0.13 (4 of 4 up) | 0.10 | 0.09 |
| Men moving at once | 2.52 | 2.67 (4 of 4 up) | 2.42 | 2.45 |
| Bounds per man | 0 | 0.08 | 0 | 0 |
| East gain after the edit, m | 1.2 | 4.3 | 1.15 | 6.6 (4 of 4 up) |
| Leader's east gain, m | 3.7 | 7.7 | 4.9 | 10.2 |

**Evidence for.**

- The bound runs end to end. In the probe trace, from an earlier build with a 5 s stand timer, a leader who had stood 6.7 s got three offers. They scored 9.7 to 11.5, against 5.6 for travel and 6.5 for recovering. He ran 33 m by hop in 10 s, arrived 0.25 m from the spot, held about 6 s on STOP and walked on toward the waypoint.
- Standing on MOVE without a task fell in the assault in all four repeats (0.43 to 0.37).
- More men moved at once with damage off in all four repeats.
- Following a moved waypoint was not hurt: east gain 1.2 to 4.3 m, test E1.

**Evidence against.**

- About one bound per squad-trial.
- No gain difference beyond the run-to-run spread of the same build (±26 m).
- The slowest man did not gain.
- Holding rose with damage off, because each bound ends in a hold.
- The casualty difference (10.75 to 10.50 west alive) is inside noise, but so small a number of bounds could not show a cost either.

**The control arm** changed nothing measurable in its favour. The leader's gain fell in all four repeats with damage on. Standing on MOVE rose in all four with damage off. East gain rose (1.15 to 6.6 m).

**What is confirmed and what is inferred.**

- **Confirmed.**
  - Master reproduces the stall in this scene.
  - Leaders' stands on MOVE are short.
  - Engine ATTACK is the commonest soldier state.
  - The bound is admitted, executed, held and handed back (test E1 and the probe trace).
  - The guards hold (G1, G2).
- **Inferred.** bCombat's reactive cover cycle (incoming fire, a sideways cover move, then a hold) is the main brake on the leader. This rests on time shares. Reactive cover was not switched off to prove it.
- **Not checked.**
  - Human playtest.
  - The 24v24 teamfight harness.
  - Headless-client locality of the new variables. This was reviewed in the code only; the suite's generic locality test is in the tier 3 run.
  - Town fights.

**Playtest.** Use the branch with the setting on. Compare it with the same scene with the setting off.

- **Scene.** An AI squad on a Move waypoint through scattered cover (walls, sandbags, barriers) toward known defenders 150 to 250 m away.
- **What should happen.** In a lull, a soldier who has been inching forward in the open sprints 10 to 40 m to a wall or sandbag ahead, crouches there for a few seconds, then carries on with his squad. A soldier with a clear shot keeps shooting instead.
- **Signs of failure.**
  - A leader running ahead of his squad. His landing is meant to stay within 50 m of the squad's middle.
  - Bounds into fire: a soldier hit on the run, or several bounds in a row from one man without the squad following.
  - A soldier who ignores a new order, a Hold or a moved waypoint after a bound.
  - A STOP left behind.
  - Bounds while the squad is player-led. There should be none.

**Verification.**

- **Tier 1.** `hemtt check` and `hemtt build --no-bin` pass.
- **Tier 2.** `self-test` passes.
- **Tier 3.** `--hc -j 4` on `76f5365` passed 90 of 92 with no script errors, on a heavily loaded shared machine. The two failures:
  - `test_settings_init` still expected 86 settings. Fixed in the next commit, and passed alone with `test_advance_contact`.
  - `test_hc_locality` failed with "stationary actors personally acquired their contacts" (got false). It is on the list of tests that fail by turns under load. Repeated alone with `--hc -k test_hc_locality --repeat 10`:
  - The branch passed 8 of 10 and master 9 of 10.
  - Every repeated failure, on both, was the same check. A transferred soldier must be within 49 m of his new Move point 10 s after returning from the HC ("new destination and real progress"), and he was 53 to 64 m away.
  - That fixture turns Initiative off, so the bound cannot run in it.
  - The suite's own failure did not recur in those ten.

**Next action.** The prototype code is `76f5365`, and this record follows it on the branch. Do not merge it as it stands. The prototype is safe to keep behind its setting but does not move the stalled assault. Measured from here, the levers are:

1. **Bias the reactive cover choice toward the route.** A soldier on a live MOVE route who takes cover under fire, as he does anyway, would prefer cover ahead along the route. This is the "protected next position along the route" at the moment the leader actually moves. It needs a progress term in the cover decision and its own A/B.
2. **Roadmap item 2.** The cycle runs in COMBAT, so measure handing COMBAT back.
3. **Followers in engine ATTACK.** This prototype already lets them bound toward their slot, but cover in the lane was rarely found. Most follower searches found no slot within 10 m of the lane.
4. **The 24v24 teamfight harness**, before any decision.
