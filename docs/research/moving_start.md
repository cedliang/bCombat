# The soldier who is already moving when he needs cover

[Research queue](README.md) · Brief written 24 December 2026 by the coordinator · Tested ref: `cd01b80` · Branch for the work: `claude/moving_start` from `origin/master`

## Answer

**Untested.** This page is a brief. Whoever takes it replaces this section with the answer.

## Question and scope

**Why this.** The [body study](body_floor.md) measured starts from rest. In the fights of the [close-contact study](close_contact.md#the-still-second-of-a-run), 2,483 of 4,481 cover requests came from a soldier who was already moving, and a direct hop was the first order for 17% of them, against 62% of the 1,711 who stood still. 1,620 moving soldiers, 1,443 of them upright, were refused a hop for "no room to blend" and given `doMove` ([the coordinator's reading](../workpad/body_round.md#the-body-study-reviewed)). The rule that refuses them, `bcombat_fnc_hop_can_join` in [`predicates.sqf`](../../addons/main/lib/predicates.sqf), protects the cleared lane: a moving man carries his stride into the new animation. It refuses any sideways or backward gait, any goal nearer than one second of travel, and any goal more than about 43° off his heading at a run. From rest `doMove` gains 2 m toward a goal ahead in 0.9 s, beside in 1.7 to 2.5 s and behind in 3.1 to 3.4 s, and a hop takes 1.0 to 1.6 s in any direction. **From a moving start nothing is measured.**

**The decision this feeds.** Whether the cover executor should take over a moving soldier, how, and under which guards. And what a move to cover costs from motion, so that the cover decision can price it. Nothing is built into the mod here: `addons/` stays as it is, and a prototype lives in the probe's own mission.

**The line** ([charter](../../AGENTS.md#1-charter-what-bcombat-is-and-is-not), [code guide](../../addons/main/AGENTS.md#driving-the-body)). Normal animation speed, nothing a player's soldier could not do, never aim for him. A body that is drawn is turned with `setVectorDir` right after each of his own steps, never with `setDir`.

### Part 1: what a moving soldier's request looks like in a fight

Observe shipped bCombat in fights, at normal speed. The [arms probe](probes/first_contact/arms/run.py) on master already wraps the cover functions and runs nine squads a mission; extend a copy of it or write a reader beside it. Scenes at 80 m and at 200 m, with low cover, with walls that hide a standing man, and with none.

For every cover request record, at the request: the soldier's speed, the heading of his motion and of his body, stance, animation state, overall damage and leg damage; the bearing of the chosen cover from his motion and from his facing, and its distance; what the dry run of the hop answered, with its reason for a refusal; and the first order he was given. Then, until he arrives, is called off or dies: the time to be 0.5 m and 2 m nearer the cover, the time he spends below 0.5 m/s and when, the time to arrive, the hits he takes, and how it ended.

Report the requests by motion, by first order, by the bearing and distance of the cover, and by stance. For the moving soldiers who were refused, show where the time goes after the order. Say how much of the "walk ordered, body not yet moving" of the close-contact study this accounts for.

Three side counts from the same records:

- **The wounded.** How many requests refused as wounded had leg damage below 0.5? A soldier with overall damage of 0.7 and sound legs runs at full speed, and the hop refuses him.
- **A leader moving to cover.** 304 requests were refused for it. What follows for those soldiers, and why does the rule exist? Read the code and its history, and say what is inferred.
- **The crouch.** How many hops start from an upright soldier, still or moving?

### Part 2: three ways to start from motion

A controlled probe on the VR map, at normal speed. A soldier moves along a clear lane at a steady gait: an upright walk, an upright run and a crouched run. A cover point is then named at 0°, 45°, 90°, 135° and 180° from his motion, at 3, 6 and 10 m. Compare:

1. **bCombat today:** what the cover move does with that request, hop or `doMove` as it decides.
2. **Arma's soldier:** plain `doMove`, with no mod.
3. **Brake, then hop:** stop him, then hop from rest. `claude/leaderless_cover` already does this for a squad without a leader ([the coordinator's review](../workpad/evening_round.md#the-soldier-without-a-leader-the-prototype-under-review); its own plan is `docs/plans/leaderless_cover.md` on that branch). Read how it brakes, and what it found about a man set back onto his old path.
4. **Carry the stride:** start the hop from motion, where a check of the ground he would actually sweep, from his speed and the hop's turn rate, finds it clear. Use the diagonal gaits where they fit.

And for a soldier who is upright: the hop as it is, which puts him into the crouched run, against an upright run that crouches on arrival.

Measure, for each cell: time to be 0.5 m and 2 m nearer; time to stand at the cover; the farthest he strays from the straight line and from the ground the method checked; how far he slides at the stop; the largest change of position in one frame, which shows a man set back onto an old path; whether he then accepts a fresh order and has his AI features back; and how evenly he turns, as frames with a change of heading and the largest change in one frame. Then repeat the cells that matter with a wall end or a squadmate inside the ground he would sweep: a method must refuse or brake there, and you must show that it does.

A squad on a `MOVE` waypoint is the case that matters. Show for the methods that drive the body what the soldier does once the cover move ends: does he follow his waypoint again?

### Out of scope

Changing the mod. Changing which cover is chosen. Running any of it accelerated. Indoors, bridges and piers. Whether running upright costs more hits than it saves in time is a fight question: say what a fight panel for it would need, and do not run one.

### When to stop

When Part 1's tables are filled from at least 64 missions and Part 2 has a number, or the reason it could not be measured, in every cell. A method that cannot be made to hand back cleanly is recorded as that, with what went wrong.

## Prior evidence

- [The body study](body_floor.md), parts C, D and F, with its probes and its [timing helper](probes/body_floor/README.md).
- [Close contact](close_contact.md): where 4,481 runs spent their time.
- [Movement execution under fire](movement_execution.md) and [Keep Moving Under Fire](../plans/steady_travel.md): how hops run, turn and hand back, and what was seen and left alone.
- [`hop.sqf`](../../addons/main/lib/hop.sqf), [`predicates.sqf`](../../addons/main/lib/predicates.sqf) and `bcombat_fnc_task_move_to_cover` in [`task.sqf`](../../addons/main/lib/task.sqf).
- [Command ownership](../command_ownership.md) for who may move a soldier and how it is given back.

## Method

- **Follow the [research workflow](README.md#run-one-investigation)** and load the [testing skill](../../.agents/skills/bcombat-testing/SKILL.md) before any run. Probes are opt-in, live under `docs/research/probes/moving_start/`, and each figure replays by one command given in a README there.
- **Write the criteria before the runs** and commit them: what gain in seconds, over which share of Part 1's moving requests, at what straying and with how many clean hand-backs, would make a method worth building. Adjust them only before the runs.
- **Calibrate.** Show that the soldier really moves at the stated gait when the cover is named, and that the measurement tells a method that works from one that does not.
- **Denominators.** At least 16 trials a cell in Part 2, more where the spread is wide. Attempted, valid and excluded, with the reason for each exclusion. A missing crossing is missing, never zero.
- **Frame rate and machine.** Part 2 at 30 and at 60 server frames a second, and its main cells once with the soldier on a Headless Client.
- **Compare what ran at the same moment.** The host is shared.
- **Ground.** Follow the [rule for test ground](../../tools/AGENTS.md).
- **Engine facts are verified, not remembered** ([how](../../AGENTS.md#4-engine-facts-verify-dont-guess)).

## What to hand back

In this page, in place of the brief's "Answer":

1. **The answer:** is a moving takeover worth building, which method, for which requests, and what it would gain a cover run, with the share of requests it reaches.
2. **Part 1's tables**, and the three side counts.
3. **Part 2's table:** gait, bearing, distance and method, with the times, the straying, the slide and the hand-back.
4. **For the method you recommend:** the sequence of commands that started and ended it cleanly, the guards it needs, and every case where it had to refuse.
5. **Costs from a moving start** in the form the [decision model](../decision_roadmap.md#what-the-body-can-deliver) can use.
6. **What could not be measured**, with the smallest next check.
7. A results file with one line a measured cell and its replay command.

Separate what was run from what was read. Commit to `claude/moving_start` and push that branch. No merge into `master` and no pull request: the coordinator reviews and recounts the hand-back.

## Criteria, written before the runs

*24 December 2026. One pilot mission (number 900, not counted) had shown that the records are complete. Nothing else had run.*

### Part 1, the fights

**Panel.** Shipped bCombat (`cd01b80`, no setting changed) in all nine squads of a mission, one wave a mission, 60 s, YELLOW, half the missions at 30 and half at 60 server frames a second. [fights/run.py](probes/moving_start/fights/run.py).

| Scene | 80 m | 200 m |
| --- | ---: | ---: |
| Low barriers | 32 | 24 |
| Walls that hide a standing man | 16 | 16 |
| No cover | 8 | 8 |

These 104 are the panel. Two smaller ones ask how far its answer depends on the scene, and are reported apart: an ambush from the side (100° off the course, low barriers, 80 m, 16 missions) and a squad on patrol in SAFE (8 missions).

**Words.** *Moving* is 0.5 m/s or more at the request, as in the coordinator's count. *Refused* is a dry run that says "no room to blend". A bearing is that of the cover from the direction of motion, 0 to 180°, sides together. Distance is horizontal. A crossing that never came is missing and is counted, never a zero.

**A mission counts** if it passed without a script error and held 27 or 55 frames a second. **The observer is right** if at least 95% of the soldiers bCombat notes as holding stand within 2.8 m of the cover by its own measure, the limit of the mod's own test of arrival. **The scene is the one of the close-contact study** if, at 80 m with low barriers, a hop is the first order for 52 to 72% of the still and 7 to 27% of the moving. If not, the difference is reported and explained before anything is built on it.

**What it decides for Part 2.** A gait that holds 5% of the moving requests or more is tested there, whether the brief names it or not. The cells of Part 2 are weighted by the refused requests of the panel.

### When a method is worth building

All of these, at 30 and at 60 frames a second:

1. **Reach.** It admits at least half of the refused moving requests, and these are at least 10% of all requests.
2. **Gain.** Weighted by those requests, it is at least 0.5 s sooner 2 m nearer than bCombat today and at least 0.3 s sooner at the cover (medians of the cells). No cell with 5% of the weight is more than 0.2 s later at the cover.
3. **Ground.** He never leaves the ground the method checked by more than 0.3 m. With a wall end or a squadmate inside that ground it refuses or brakes in every trial, and no trial runs through either.
4. **Hand-back.** In at least 99% of the trials he has MOVE, TARGET, AUTOTARGET and his speed back, and no trial has a change of position of more than 1 m in one frame. He takes a fresh order as often as after bCombat today, within 5 percentage points. On a `MOVE` waypoint he follows it again as often as after bCombat today, within the same margin.
5. **Turning.** No change of heading in one frame of more than 35°, which is one of his own steps at the hop's turn rate.

A method that passes 3 to 5 and misses 1 or 2 is reported as clean and not worth it. One that fails 3 or 4 is not recommended, whatever it gains.

### Part 2, the lanes: what is run and how it is judged

*Written 24 December 2026 after Part 1 was read and before the first counted run of Part 2. Pilots had run, one to eight trials a cell, to build the scene and the prototype. None of them is counted.*

**What Part 1 changed.** Nine tenths of the refused requests have the cover at 90° or more from the motion and nearly half of them at 3 m. Sprint (38%), upright run (21%), crouched run (13%), a slowing upright man at about 2.7 m/s (13%), a slowing crouched man (8%) and a man on his way down to or up from the ground (9%) each hold 5% or more. The lanes therefore have seven gaits and not three:

| Lane | How he is brought to it | Pace, m/s |
| --- | --- | ---: |
| walk | speed cap | 1.4 |
| tactical | speed cap | 3.0 |
| run | speed cap | 3.9 |
| sprint | full speed mode | 5.05 |
| crouch | stance held | 3.2 |
| stalk | stance held, speed cap | 2.5 |
| dive | a runner ordered prone, asked as he goes down | falling |

**Five methods with the mod, one without.** *today*: the shipped cover move. *arma*: `doMove` without the mod. *brake*: a speed cap until he stands, as `claude/leaderless_cover` does it, then the shipped hop. *carry*: the stride goes on and he turns in it, crouched run. *upright*: the same in the upright run, ended by the upright stop and then a crouch, for a man who is up. *turn*: added after a dry run in two fight missions let a carried stride pass for only 16 to 25% of the refused. The hop itself stops him, turns him from the first step on and asks for the run when 75° or less are left. It needs only the ground of a stop, and a way with a corner in it is open to it. *carry* and *upright* fall back to *turn* where the arc is refused or the way has a corner. Where the ground of the stop is refused too, or he is not on his feet, he is left to bCombat today. A crouched man keeps the crouched run in all of them. While he runs, *carry*, *upright* and *turn* look ahead over the longest way to a halt and one step (1.8 m crouched, 2.4 m upright). In a pilot the shipped look-ahead of the usual slide and a metre let an upright man stop 0.2 m from a squadmate who had stepped into his way.

**The scene.** One soldier on a `MOVE` waypoint in his own lane, at a steady gait and course for a second, no enemy. A high wall 1.45 m beyond the spot stands between him and a threat point 60 m away. He is set to COMBAT when the cover is named, as men in the fights are. At most one man is asked every 0.12 s, because 96 at once held the cover script back by up to nine seconds. 18 trials a cell, so that 16 stay when one or two never reach a steady gait, half to each side. After half of them he gets a fresh `doMove`, after the other half he is left on his waypoint.

**Panels.**

| Panel | Cells | Machine and frames a second |
| --- | --- | --- |
| Main | 7 gaits × 0, 45, 90, 135, 180° × 3, 6, 10 m, and a man who stands still as shipped and upright | server, 30 and 60 |
| Blocked | run and sprint, 90 and 135°, 6 m, with a wall end or a squadmate in the swept ground, a wall end that closes the ground of the stop too, and a squadmate who appears 0.3 s late on the straight rest of the way | server, 30 and 60 |
| Corner | run and sprint, 90 and 135°, 6 m, the end of a wall across the straight line | server, 30 and 60 |
| Squad | run, 90, 135 and 180°, 6 m, the last man of four who run on | server, 30 and 60 |
| Client | run and sprint, 90, 135 and 180°, 3 and 6 m | Headless Client, 60 |

**Reach** is counted in the fights: the panel's scenes again, with the prototype's check asked and noted wherever the shipped rule refuses, and nobody acting on it. At least 32 missions.

**Refinements of the criteria above**, made before the runs:

- *Reach* counts a request the check would take over by carrying or by the stop with a turn. The two are told apart.
- *Gain* is weighted by the refused requests of Part 1 over the cells, and given a second time over the requests the check would take over, each with the method it would choose. A cell with fewer than half of its men past a mark has no median for it and stays out of that mean, with the weight that was measured beside the figure.
- *Stands at the cover* is the first moment after which he stays within 0.3 m for 1.5 s, within 2.2 m of the spot and behind the wall.
- *Checked ground* is the legs the method checked and the 0.45 m round the spot that every hop checks. How far he runs past the spot is told apart, beside bCombat today. It is judged for the hop that took him over, not for what bCombat orders after that hop was called off.
- *Corner legs* are judged against the shipped corner hop from rest, which cuts its corner by up to half a metre: no more than 0.1 m farther from the checked legs than that hop in the same cell, and never nearer to the wall.
- *A change of position in one frame* counts as a jump only for what exceeds his own pace: the engine moves a man far from players in steps of 0.2 s, and a sprinter's ordinary step is 1.01 m. The limit of 1 m applies to the excess.
- *Blocked trials*: a method passes by refusing, by stopping, or by going round the other side, over ground it has checked. He counts as running through when his middle comes within 0.35 m of a squadmate's or within 0.1 m of the wall's face.

**Added after the first read of the main panel, before the runs it asks for.** The read showed two faults of the probe, not of a method alone.

- *The crouched lanes did not show the crouched men of the fights.* On his way in AWARE a crouched man runs with the rifle lowered. None of the 445 crouched men refused in the fights did: they run in combat mood with it raised. Two gaits are added, *crouchup* (2.9 m/s) and *stalkup* (2.3 m/s), and these carry the fights' weight now. The two with the rifle lowered stay as a case of their own.
- *The check missed one way to stop.* In 5 of 3,012 takeovers by *turn*, all crouched with the rifle lowered, he stood one step sooner than the check had allowed for and then ran up to 0.45 m beside the checked ground. The check now covers that stop as well. *turn* and *today* are run again in all cells with the rifle lowered, and both results are reported.
- One mission without the mod had every soldier in the drag pose from the start, the known fault of the test host, and is run again. Four cells of sprinters with 14 or 15 valid trials get six more each.

**Added after that, before its runs: the ground past the spot.** By the letter *turn* misses the third criterion. In 10 of 3,012 takeovers he ran past the spot by more than the 0.75 m it allows, 1.08 m at most (bCombat today: 1.68 m). A stop asked for shortly before his next step takes hold one step later, and nothing in a script shows when that step comes. One more method, *clear*, is *turn* with one more thing to check: straight on past the spot, 1 m for an upright man and 0.6 m for a crouched one, nobody stands and there is no step and no water. A wall may stand there, since it stops him. That metre then counts as checked ground.

| Panel | Cells | Machine and frames a second |
| --- | --- | --- |
| Clear | the six gaits of the fights × 0, 45, 90, 135, 180° × 3, 6, 10 m, *clear* | server, 30 and 60 |
| Past | run and sprint, 90 and 135°, 6 m, a squadmate 1 m or the face of a wall 0.6 m past the spot, straight on. *today*, *turn*, *clear* | server, 30 and 60 |

It is judged by the same criteria. It must refuse the squadmate in every trial, and beside the wall it must neither come nearer than 0.1 m nor hand back worse. How often a man stands there in the fights is asked in 16 more missions with the dry run, 80 m, low barriers.

**Corrected after the first of these runs, before it was run again.** Two things written above were wrong. A wall does not stop him: a driven body goes through walls, as the head of [`hop.sqf`](../../addons/main/lib/hop.sqf) says, and beside the wall one guarded man of 72 ended inside it. And the overruns do not come from stops asked for late, which are asked for farther out. They come from the 2% of stops that take one step more than the others although they were asked for right after a step. *clear* now refuses solid things in the ground past the spot as well, and the panel *Past* is run again with that. The panel *Clear* is not: its soldiers move the same way, and in its scene the cover's own wall stands 0.94 m past the spot when the cover is at 90°, so that all of these would be refused.

## Resume

Part 1 is read. Part 2 is running.
