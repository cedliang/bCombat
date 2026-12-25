# Scenes with cover close together

[Work plan, stream C](../workpad/workplan.md#c-what-the-features-need) · **Built 25 December 2026, all four parts. Merged 26 December 2026 with the repaired village.** · Base `9b2ac597` · Work `claude/cover_scenes`

## Decision and scope

**Problem.** Three lines of work are about to be judged by fights that hardly contain what they change. The corner routine needs corners a soldier chose himself. Moving from cover to cover needs a next cover within a short run. Moving round structures needs houses he has to go round or through. The panel's open scene has its cover in belts 45 to 50 m apart, and in its village nothing records what the body does at a corner or a door. The ground checks of the direct run have been measured on flat lanes only.

**Outcome.** For each of the three there is a scene that can show the change, shown to do so before a feature is judged by it, and a floor of what two copies of one build differ by there.

**Unchanged.** Nothing under `addons/`. The standard panel, its scenes and its cost. The shelf control. No price or behaviour is proposed here.

## Evidence before implementation

**What exists and is not built again**

| Have | From | It cannot show |
| --- | --- | --- |
| A soldier placed at a corner, a wall's end, a corner with a crate, a jog; still enemy at 40 m; Arma, the mod's hold set up by the scene, the prototype | [Step and corner](../research/step_and_corner.md) `arms.sqf` | Whether he goes there himself, arrives at the spot and is offered the corner. It is a probe with its own runner, not an `ab` comparison |
| Recognising corners at 30 object classes on the VR map, and with bodies | The same, `detect.sqf`, `bodies.sqf` | Real ground |
| The kind of place at each hold in 88 fights, 40 of them in one Altis village | [Holds and places](../research/holds_and_places.md) | A second place. Where nobody happened to hold |
| Soldiers by single walls with an enemy ahead | `bench_lean`, `bench_hold_posture`, `bench_fighting_from_cover`, `bench_cover_intents` | Houses, a next cover, a way round |
| Direct runs by bearing and gait on open ground | `bench_hop`, `bench_steady_travel`, `bench_moving_start` on its branch | Doorways, floors, clutter |

**Measured for this plan** from the layouts in `teamfight_layouts.sqf`: 46 objects on broken ground with the nearest neighbour 22 m away by the median (12 to 38 m), 31 in the village with 19 m (12 to 34 m). The neighbours stand side by side in a belt. Along the axis of the fight the next belt is 45 to 50 m off.

**Not known, and what settles it**

- How far apart usable covers lie on real ground: the dry run below. The scene's spacing of 10 to 20 m is the work plan's figure and is checked against it before the scene is fixed.
- Whether soldiers still see each other over such dense cover: the pilot of the fights.
- Whether 24 against 24 among some 120 objects keeps its frame rate: the pilot. `bench_teamfight_altis` does not at 60 frames.

## Proposed change

Four parts, in the order they are needed. Each can be handed over by itself.

### 1. Lanes at a corner: `bench_corner`

One rifleman a lane, lanes 3 km apart, nobody can be hurt, hits are counted. **He chooses, runs, arrives and fights by the mod's own decisions.** Nothing seats him.

| Scene | Set-up | What a corner routine should change | What must stay |
| --- | --- | --- | --- |
| `corner_house` | He stands about 7 m from the outer corner of a block and sees an enemy 60 m off along the far face, who fires at him. Half the lanes mirrored | Lanes that fire and hit from the hold | He is not walked off the spot |
| `corner_wall` | The same at the end of a free wall | The same | |
| `corner_fence` | The block with a wire fence where he would come out: he sees and fires through it and cannot step through | Nothing that needs the step | Equal on both sides if the step is refused |
| `corner_low` | A sandbag row he can fire over | Little | Rounds and hits as without the routine |
| `corner_red` | `corner_house` in RED | The same as `corner_house` | |
| `round_known`, `round_new` | A MOVE leads him alone round the block toward that enemy, whom he has been told of or not | For a later tool: how far past the edge he is when first seen, seconds from there to his first round, who fires first | |

In the corner scenes he belongs to a leader who stands behind the cover, does not move and may not give attack orders. The file's header lists the columns, one row a lane. For the funnel itself the mod's action records are read, not repeated.

### 2. Dry run on a real map: `docs/research/probes/real_ground/`

No fight. One soldier is set down at spots of six places on Altis: Sofia, a second village, a town centre, a farm with walled fields, a forest edge, a rocky slope. At each of about 60 spots a place, toward four believed positions of an enemy at 60 to 150 m, the shipped functions are asked and nothing is ordered.

| Question | Asked of | Serves |
| --- | --- | --- |
| Which cover would he choose, how far is it, and how far is the next usable one from there | `bcombat_fnc_cover_collect`, `bcombat_fnc_cover_evaluate` | Cover to cover, and the spacing of part 3 |
| May he run there directly, and if not, why | `bcombat_fnc_hop_probe` from rest. The check of the ground a moving soldier's stop crosses, for four headings, once its branch is merged | The body on real ground |
| Is there a corner at the cover he chose | `SCC_find` of the step-and-corner probe, loaded from where it lies | The corner routine: 11% of holds in one village is the only figure |
| How often does the cover, or the straight way to it, lie under a roof or behind a door | Rays, `buildingPos` | Whether the doorway is worth a tool: the count the work plan asks for first |

Output: one table by kind of ground. The reader is a small script beside the probe.

### 3. Fights with cover every 10 to 20 m: `bench_close_fight`

24 against 24 with the same squads, observer and readers as `bench_teamfight`, in a file of its own so that nothing standing changes. About 160 by 180 m. A grid with fixed offsets, no dice: every object has its nearest neighbour at 10 to 20 m **along and across the axis**. Low, tall and house in shares taken from part 2. At the start the scene measures its own spacing and fails if it is not what this record says.

| Scene, each from the west and the east | Orders | For |
| --- | --- | --- |
| `close_free_24v24` | The focal side has no waypoint and begins in COMBAT 75 m from the enemy, who shifts at 45 and 95 s. Each squad knows of the one it faces | Cover to cover with no order |
| `close_attack_24v24` | The focal side has MOVE waypoints through the ground, the enemy defends | Cover to cover under an order, corners in a fight |

Measures: those of the panel, the funnel of the cover run, and by the action records the length of each run from hold to hold.

### 4. Lanes at a doorway: `bench_doorway`

Three house types that can be passed on the VR map: a stone shed, `Land_i_House_Small_02_V1_F`, `Land_i_Stone_HouseSmall_V1_F`. The destination is given, as in `bench_steady_travel`, so both builds go to the same place. An enemy watches from outside.

| Scene | Set-up |
| --- | --- |
| `door_in` | 8 m outside, cover at a place inside |
| `door_out` | Inside, a MOVE order to 20 m outside |
| `door_hold` | Inside at a place that faces the open door, the enemy beyond |

Columns: first movement, seconds until through the door, longest stop within 1.5 m of it, arrived, share of the time seen, frames with his body in a wall, and for `door_hold` those of the corner lanes. Today this gives the baseline: the direct run refuses a roof. If part 2 finds hardly any covers behind doors, this part shrinks to `door_in`.

### Rejected

- **Changing the layouts of `bench_teamfight`.** Every comparison and the shelf control rest on them.
- **Random placement by seed.** It has to be the same in every run and readable in a replay, and a list does that.
- **Fights on more places on Altis now.** Part 2 answers how the places differ at the price of minutes. A fight there is nearly too much for a server at 60 frames.
- **Loading the prototype into the lanes.** The routine is being built in the mod. The lanes compare the mod with its switch on and off.

## Implementation and verification

| Step | Check and expected outcome | Servers, about |
| --- | --- | --- |
| Corner lanes | **They can tell a difference that is known:** the mod's lean setting on against off. In the research's lanes it raised the lanes that hit from 1 to 6 of 12 at a corner. If the lanes do not show it, find out why before anything else is judged by them. Then one build against itself | 2 pilots, 20 lean pairs' missions, 20 same-build: 1.5 server hours |
| Dry run | On the VR lanes of holds and places it gives the answers already known. Two runs give the same table | 8 missions, under 0.5 |
| Close fights | Pilot of 4: frame rate, first contact, soldiers alive, spacing. Then the floor: one build against itself, ten pairs, in the background | 4 and 80 missions: 4.5 |
| Doorway lanes | Pilot. One build against itself | 12 missions: 0.5 |
| Every step | `hemtt check` and build, self-test. The full suite once at the end, because the test mission changes | 0.5 |

A scene is dropped or reworked if it cannot show a known difference, if its spread between copies of one build is wider than any change a feature could make, or if a fight falls below 90% of its frame rate.

**What it costs others.** New benchmark files change the digest of the benchmark mission, as every branch with a scene does. Runs made before and after do not pool. So this should merge together with other scenes and before a new shelf control is run, not after it.

**Conflicts.** `initServer.sqf`, where every branch adds its scenes to one list. No other file is shared.

## Answers and choices

The coordinator's answers of 25 December. The second is a choice made for the maintainer and is open to change.

1. Corner lanes first.
2. The close fights are chosen by name and are not in the standard panel. Built so that adding them to the default is one line.
3. The corner routine has no lanes of its own. It is accepted by `ab` with `--head-setting bcombat_dev_body=true` on these.
4. The close fight without an order is what the cover-to-cover work will be judged on. Its squads know of the enemy and have no waypoint and no command.

## Results and handoff

### Part 1: corner lanes

**They can tell a difference that is known, and it is not the lean.** Lanes of 24 in which he hit the enemy from his hold:

| Scene | Shipped, three runs | Initiative off | Lean on | Dev body on |
| --- | --- | --- | --- | --- |
| `corner_house` | 15, 9, 10 | **0** | 9 | 13 |
| `corner_wall` | 4, 3, 2 | **0** | 2 | 3 |
| `corner_fence` | 10, 9, 14 | **0** | 11 | 11 |
| `corner_low` | 20, 18, 19 | 17 | 18 | 19 |
| `corner_red` | 13, 18, 17 | 13 | 14 | 17 |

- **Initiative in lulls is what steps along cover to a firing angle today.** Without it nobody in YELLOW hits from a corner, and the row he can fire over is as before. That is the known difference and its control.
- **The lean cannot show here.** It reaches 0.2 to 0.45 m inside the edge (`bench_lean`). He holds 0.9 to 1.5 m inside by the mean, and at the block and the wall 5 of 285 holds were within 0.45 m. The research's gain of 1 to 6 of 12 came from a soldier the scene had put inside that reach.
- **The floor.** The shipped columns are one build, and so is dev body here, where nobody is wounded: 9 to 15 lanes at the block, 2 to 4 at the wall. With three repeats a side, a change under about nine lanes of 24 at the block is not a finding: the lanes of one mission move together, and in the review two copies of one build differed by seven lanes or more 15% of the time. The wall has the most room.
- **What today's mod does at a corner:** he holds after 6 to 7 s, nothing of him shows 85 to 90% of the time, and he fires 2 to 7 rounds in the rest of the minute.
- **Going round a corner:** the enemy fires 0.5 to 0.9 s after he comes into view. Of 24 told soldiers 5 to 11 fire back within ten seconds, of those not told at most one. Nobody comes within 5 m of the waypoint in the minute, so `arrived` says nothing here yet.

**How the lanes came to be as they are.** Three things of the first pilot were the scene's and not the corner's:

- A soldier alone has no place to return to, and the mod then lets every cover go on arrival. In YELLOW he held in 0 to 4 of 8 lanes. With a leader he holds in nearly all.
- A leader sent him off to attack: up to 73 m from his hold. The group may not give attack orders now.
- A crate at the corner was itself the cover he chose. The fence is none.

`corner_low` took the place of the long wall without an end, where the enemy cannot see him from the start and nothing happened.

**Runs.** Initiative off `ab1-d57e3058b9df`, lean `ab1-ab3435151158`, dev body `ab1-ab3f24bc4c62`: three repeats of eight lanes each, 42 servers, 0.9 server hours and about three minutes each on 32 CPUs, no script error, no fixture failure.

**For whoever judges a change by them:**
`python3 tools/run_tests.py ab --base . --head . -k bench_corner --repeat 3 --head-setting <switch>=true --randomize-order --order-seed 1` (`<switch>` is the dev feature or variable of the work to be judged. `bcombat_dev_body`, used above, is [gone](body_adoption.md))

### Part 2: dry run on real ground

[Answers, table and replay](../research/probes/real_ground/README.md). What it settles for the rest of this plan:

- **Spacing.** From the cover he would choose the next one toward the enemy stands 10 to 13 m off by the median, the middle half between 7 and 16 m. The close fights keep 10 to 20 m and lean to the near end.
- **Shares.** In villages and the town 82 to 85% of the chosen covers hide a man standing. The close fights take four tall things to one low.
- **Doorways are worth lanes.** 7 to 19% of the chosen covers in villages and the town are places in a building, and 43 to 50% of the next covers toward the enemy lie under a roof. Part 4 is built in full.
- **Corners.** At 6 to 19% of the chosen covers the prototype finds one. The one figure so far, 11% in a fight, lies inside.

Two things differ from the plan. The enemy is believed only where he could have fired from: with any bearing at all, most lay behind another house, and the corners fell to 0 to 3% for want of a line. The lanes on the VR map were not repeated, since the corner's share agrees with the fights. The check of the ground that a moving soldier's stop crosses is not asked, as its branch is not merged.

**Runs.** About 30 missions of one server, 0.3 server hours.

### Part 3: close fights

`bench_close_fight`, run by `python3 tools/panel.py run --only close …`. 160 things, the nearest neighbour 13 m away by the median (10.8 to 15.8), the nearest further along the axis 14 m.

**They can tell a difference that is known.** The direct run on against off, four pairs from each side (`ab1-c8ba73f2d603`). Runs to cover for incoming fire, a mission:

| Scene | Arrived, on | Arrived, off | Request to 2 m nearer, on | off |
| --- | ---: | ---: | ---: | ---: |
| `close_free_24v24_w` | 83 of 109 | 26 of 78 | 1.9 s | 3.1 s |
| `close_free_24v24_e` | 58 of 81 | 35 of 96 | 2.1 s | 3.3 s |
| `close_attack_24v24_w` | 64 of 83 | 41 of 85 | 2.0 s | 3.1 s |
| `close_attack_24v24_e` | 73 of 94 | 40 of 81 | 2.1 s | 3.1 s |

Every one of these intervals misses zero. **The panel's own measures do not show it at that size:** stops, short moves, ground gained and losses all have intervals across zero. So whatever is to be judged here, name a measure of the action records first and take losses as a check.

**The floor.** One build against itself, and half the width of the 95% interval:

| Scene | Measure | Level | 20 mission pairs (`ab1-ee9be82012e3`) | 10 mission pairs (`ab1-5b1ebb2a245a`) |
| --- | --- | ---: | --- | --- |
| `close_free_24v24` | sustained stops | 0.49 | +0.043 ± 0.029 | 0 ± 0.049 |
| | ground gained, m | 2 | +0.3 ± 4.4 | −4.3 ± 7.5 |
| | focal side alive | 0.60 | +0.02 ± 0.10 | +0.05 ± 0.16 |
| `close_attack_24v24` | sustained stops | 0.37 | −0.018 ± 0.026 | +0.02 ± 0.041 |
| | ground gained, m | 51 | +5.3 ± 7.7 | −8.0 ± 9.5 |
| | focal side alive | 0.78 | −0.01 ± 0.07 | −0.05 ± 0.15 |

The first interval of the table misses zero by chance: with some 15 measures one does. The frame rate stays at 57 to 60. Between copies the arrivals differ by at most 13% and the time to be 2 m nearer by at most 0.3 s, against 36 to 69% fewer arrivals and over a second in the comparison above.

The run with the direct run off and that of 20 pairs stood on slightly other ground: every other house was `Land_i_House_Small_01_V1_F`, which can hardly be entered there. It was exchanged for `Land_i_House_Small_02_V1_F` before anybody used the scenes, and the 10 pairs are on the ground as it is now. Levels and spread are the same within chance.

**What is there to be changed.** In the fight without an order the mod makes about 80 to 110 runs to cover for incoming fire a mission. Three in four arrive, after 4.5 s by the median, and on arrival 54 to 58% of the enemies who know the soldier cannot see him. "Effective, observed" is nearly zero in these fights as in the standard ones, so do not judge by it. *Corrected 26 December 2026: both of these figures counted the soldier's own side, a fault of the observer up to its version 3. They say nothing of his enemies. The first fight with the observer mended gave 34 of 42 arrivals effective as observed and 95% of the enemies who know him unable to see him.*

### Part 4: doorway lanes

`bench_doorway`, three scenes of six lanes. Lanes of 24, one build unless said otherwise:

| Scene | Shipped | Initiative off | Plain Arma |
| --- | --- | --- | --- |
| `door_in`, past the door and at the cover in 35 s | 22, 21, 18 | 19 | |
| `door_out`, at the waypoint in 40 s | 14, 20, 20, 18, 20, 15, 15 | 11 | 15, 18 |
| `door_hold`, hit the enemy in 60 s | 11, 8, 18, 9, 10 | 9 | |

- **There is no known difference to show them with.** No setting of today does anything about a door. They are a baseline for a feature that does, and copies of one build set the floor: `door_out` gave 14 against 20 lanes and `door_hold` 18 against 9 in one run. With four repeats a side only a change larger than that counts.
- **The room is in the way in.** The shed's cover is reached in 6 s. In the two houses it takes 17 to 22 s for about 10 m of way, of which 7 to 14 s go by before he is through the door. The direct run refuses a goal under a roof, so this is Arma's own way of going in.
- **On the way out Arma's handling is all there is,** and the mod neither helps nor harms: he is through the door after 5.5 s with and without it. Three in ten do not come to the waypoint in time with either.
- **Behind the open door** he takes a hold in every lane, nearly always indoors, hidden about three quarters of the time.
- **Three things of the pilots were the scene's.** Two houses cannot be entered or left on the VR map by Arma's own moves, so they are not used ([figures](../research/probes/real_ground/README.md#answers)). The mod counts 2.2 m as arrived at a cover, and the lane first asked for 1.5 m. The house's far rooms need more than 25 s.

**Runs.** One build `ab1-37b6a6eabedd` (`door_in` there still with the old limit) and `ab1-cdf97c09d026`, initiative off `ab1-0c14a5788add`, plain Arma `ab1-666950cc72a5` and `ab1-a0df381249eb`: four repeats each, no script error, no fixture failure. `ab1-cdf97c09d026` was meant to have initiative off and named a setting that does not exist. Its report says so, and it counts as one build against itself.

### What others should know

- **The village of `bench_teamfight` had eight houses of twelve that could hardly be entered or left.** *Repaired on `claude/village_houses`:* they stood exactly on level ground, where Arma finds no way through their doors ([figures](../research/probes/real_ground/README.md#houses-on-level-ground)). They now stand 10 cm higher.
  - **The village's fights hardly change.** The build of the shelf (`f21eb230`) against itself on the repaired village, twenty mirrored pairs at 60 frames (`ab1-7002461d5112`) and at 30 (`ab1-2b4bc63758f8`), all kept, set beside the shelf's forty missions each:

    | | 60, shelf | 60, repaired | difference | 30, shelf | 30, repaired | difference |
    | --- | ---: | ---: | ---: | ---: | ---: | ---: |
    | Sustained stops | 0.398 | 0.396 | −0.001 ±0.013 | 0.376 | 0.359 | −0.017 ±0.014 |
    | Short moves | 0.35 | 0.39 | +0.04 ±0.03 | 0.35 | 0.34 | −0.01 ±0.03 |
    | Stride, m | 17.2 | 15.4 | −1.8 ±1.9 | 16.1 | 16.7 | +0.5 ±1.6 |
    | Ground gained, m | 42.0 | 34.3 | −7.7 ±7.7 | 39.3 | 40.9 | +1.6 ±8.4 |
    | Lagging | 0.16 | 0.17 | +0.01 ±0.03 | 0.18 | 0.18 | 0.00 ±0.03 |
    | Attackers alive | 0.58 | 0.53 | −0.06 ±0.10 | 0.55 | 0.58 | +0.03 ±0.10 |
    | Defenders alive | 0.20 | 0.27 | +0.07 ±0.09 | 0.25 | 0.21 | −0.04 ±0.09 |

  - Of 45 measures at each rate no behaviour moved the same way at both beyond its interval. The two sets were run hours apart, not side by side.
  - **Hardly anybody goes into these houses.** Attackers spent under 0.2% of their living time within the footprint of the eight, defenders 5 to 6%, before and after. So the shelf's village figures did not rest on the fault, and the scene still asks little about houses.
  - The floors of the repaired scene, half-widths over twenty pairs at 60 and 30: sustained stops 0.015 and 0.02, stride 2.2 and 2.1 m, ground gained 9.5 and 11 m, lagging 0.035 and 0.04.
- **The digest of the benchmark mission changes with this branch.** Runs from before and after do not pool. The control on the shelf is rerun after the merge ([shelf control](../workpad/shelf_control.md)).

### Checks on the final state

`hemtt check` and build, the self-test and all `tools/test_*.py` pass. **The full suite with a Headless Client failed in three runs of three,** each time by one or two assertions and with no script error; `test_hc_locality` passed in all three. The addon is that of `master`, and the branch adds only benchmark files that the suite does not run.

| Run | Failed |
| --- | --- |
| 1 | `test_peek_arrival` (sibling fire handoff), `test_opening` (move away from the wall on the replacement order) |
| 2 | `test_cover_intents` (I7) |
| 3 | `test_peek_arrival` (coast fire handoff) |

`test_peek_arrival` and `test_opening` alone pass 10 of 10. `test_peek_arrival` and `test_cover_intents` are on record as failing by turns on `master` ([suite reliability](../research/suite_reliability.md), [work plan](../workpad/workplan.md)). `test_opening` is not, and its one failure is unexplained.
