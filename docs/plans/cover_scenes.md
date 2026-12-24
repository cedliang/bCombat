# Scenes with cover close together

[Work plan, stream C](../workpad/workplan.md#c-what-the-features-need) · **Being built since 25 December 2026. Parts 1 and 2 of 4 are done.** · Base `9b2ac597` · Work `claude/cover_scenes`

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

### 3. Fights with cover every 10 to 20 m: `bench_teamfight_close`

24 against 24 with the same squads, observer and readers as `bench_teamfight`, in a file of its own so that nothing standing changes. About 160 by 180 m. A grid with fixed offsets, no dice: every object has its nearest neighbour at 10 to 20 m **along and across the axis**. Low, tall and house in shares taken from part 2. At the start the scene measures its own spacing and fails if it is not what this record says.

| Scene, each from the west and the east | Orders | For |
| --- | --- | --- |
| `close_free_24v24` | The focal side has no waypoint and begins in COMBAT 100 m from the enemy, who shifts at 45 and 95 s | Cover to cover with no order |
| `close_attack_24v24` | The focal side has MOVE waypoints through the ground, the enemy defends | Cover to cover under an order, corners in a fight |

Measures: those of the panel, the funnel of the cover run, and by the action records the length of each run from hold to hold.

### 4. Lanes at a doorway: `bench_doorway`

Three house types of the layouts. The destination is given, as in `bench_steady_travel`, so both builds go to the same place. An enemy watches from outside.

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
- **The floor.** The shipped columns are one build, and so is dev body here, where nobody is wounded: 9 to 15 lanes at the block, 2 to 4 at the wall. With three repeats a side, a change under about seven lanes of 24 at the block is not a finding. The wall has the most room.
- **What today's mod does at a corner:** he holds after 6 to 7 s, nothing of him shows 85 to 90% of the time, and he fires 2 to 7 rounds in the rest of the minute.
- **Going round a corner:** the enemy fires 0.5 to 0.9 s after he comes into view. Of 24 told soldiers 5 to 11 fire back within ten seconds, of those not told at most one. Nobody comes within 5 m of the waypoint in the minute, so `arrived` says nothing here yet.

**How the lanes came to be as they are.** Three things of the first pilot were the scene's and not the corner's:

- A soldier alone has no place to return to, and the mod then lets every cover go on arrival. In YELLOW he held in 0 to 4 of 8 lanes. With a leader he holds in nearly all.
- A leader sent him off to attack: up to 73 m from his hold. The group may not give attack orders now.
- A crate at the corner was itself the cover he chose. The fence is none.

`corner_low` took the place of the long wall without an end, where the enemy cannot see him from the start and nothing happened.

**Runs.** Initiative off `ab1-d57e3058b9df`, lean `ab1-ab3435151158`, dev body `ab1-ab3f24bc4c62`: three repeats of eight lanes each, 42 servers, 0.9 server hours and about three minutes each on 32 CPUs, no script error, no fixture failure.

**For whoever judges a change by them:**
`python3 tools/run_tests.py ab --base . --head . -k bench_corner --repeat 3 --head-setting bcombat_dev_body=true --randomize-order --order-seed 1`

### Part 2: dry run on real ground

[Answers, table and replay](../research/probes/real_ground/README.md). What it settles for the rest of this plan:

- **Spacing.** From the cover he would choose the next one toward the enemy stands 10 to 13 m off by the median, the middle half between 7 and 16 m. The close fights keep 10 to 20 m and lean to the near end.
- **Shares.** In villages and the town 82 to 85% of the chosen covers hide a man standing. The close fights take four tall things to one low.
- **Doorways are worth lanes.** 7 to 19% of the chosen covers in villages and the town are places in a building, and 43 to 50% of the next covers toward the enemy lie under a roof. Part 4 is built in full.
- **Corners.** At 6 to 19% of the chosen covers the prototype finds one. The one figure so far, 11% in a fight, lies inside.

Two things differ from the plan. The enemy is believed only where he could have fired from: with any bearing at all, most lay behind another house, and the corners fell to 0 to 3% for want of a line. The lanes on the VR map were not repeated, since the corner's share agrees with the fights. The check of the ground that a moving soldier's stop crosses is not asked, as its branch is not merged.

**Runs.** About 30 missions of one server, 0.3 server hours.

**Next action.** Part 3.
