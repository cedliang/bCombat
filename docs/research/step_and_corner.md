# The step and the corner

Can bCombat drive a soldier's body through a small step that ends where asked, and build on it a first routine for fighting from a corner: out, fire, back? Inside the charter: no animation faster than it plays, no turn faster than a player's, no aiming for him, no placing him by setting his position.

## Handoff

- **State:** complete, 25 December 2026, on `claude/step_and_corner`. Nothing under `addons/` was changed. The prototype, the scenes, the readers and a mission to watch are under [`probes/step_and_corner/`](probes/step_and_corner/).
- **Not done:** nobody has seen the mission to watch on a screen. Its scenes, its mission file and the compiling of its menu are checked on the server ([below](#the-mission-to-watch)). No fight between squads was run.
- **Next:** the maintainer watches the mission and answers the [decisions](#decisions-for-the-maintainer). Then the routine is built behind `bcombat_dev_body` from [the method](#the-method-to-build).
- **Repeating a figure:** every run has a name, given in brackets after the figure. `python3 docs/research/probes/step_and_corner/panel.py NAME` runs it and reads it, `--show NAME` prints the two commands ([more](#commands-records-and-cost)).

## The answers

**The step works.** A driven sideways, backward or diagonal step of 0.2 to 1.5 m ends within 0.05 m of its mark kneeling, 0.03 prone and 0.07 standing, by the median. The worst of 1,080 steps was 0.14 m off (`step_switch`, `step_switch_near`). It takes 1.1 to 1.4 s, prone 2.2 s. He does not fire while he strides.

**The corner routine works in the lanes.** From a spot 1.3 m behind the wall and 0.30 to 0.42 m inside its edge he comes out, fires his first round 0.7 s after the word by a lean or 1.2 to 1.6 s by a step, and stands at his spot again 1.5 to 1.7 s after the word back, 0.02 to 0.08 m from it, also after ten turns. While he waits nothing of him shows, or at most the edge of him.

| Kneeling and standing at a corner and a wall's end, 40 m, 90 s | Enemy hit, a minute | Lanes that hit | Rounds into his own cover, a minute | Of 63 body cells the enemy sees, over the whole time | Hits taken a minute, from an enemy firing back |
| --- | --- | --- | --- | --- | --- |
| Plain Arma | 0 | 0 of 64 | 10–14 | 0 | 0 |
| Prototype, lean | 13 | 64 of 64 | 0 | 1.6–2.4 | 12 |
| Prototype, step | 10–17 | 128 of 128 | 0 | 2.5–4.0 | 17–26 |
| bCombat as shipped, at the corner (kneeling) | 0–2 | 1 of 24 | 11 | 0 | 0 |
| The same with its lean setting | 3–11 | 12 of 24 | 7–31 | 0.3–0.5 | 2 |

**In RED one change of his combat mode there and back keeps him.** Arma lays an `ATTACK` over his `STOP` within 4 to 8 s in every lane the routine ran in, and walks him up to 31 m away. bCombat's own `attack_pulse`, given when that order shows, kept him at his spot in 64 of 64 lanes, at 3 to 4 pulses a minute.

**He need not have seen the enemy himself.** With only his leader's sighting, passed on by Arma, he fires on his first turn as fast as after his own.

**The lean needs 1.2 to 1.3 m of free ground in front of him.** Nearer to a wall only his head tips and he sees nothing. This also holds for the lean bCombat ships.

## How it was measured

Arma 3 2.22 on the Linux dedicated server of the harness, plain Arma unless said, at normal speed and 60 frames a second unless said, on the VR map. bCombat is the unmodified build of `27917665` (v1.29.1 with the COMBAT hand-back). Every run used here kept its mission clock, except one of the two missions of `arms_red_solo`. Lanes are screened from each other: no soldier knew another lane's enemy.

In the arms the soldier watches his enemy for three seconds without leave to fire. Then the cover appears between them, he may fire, and the arm begins. So he knows the enemy's place from **his own eyes**, and nothing tells him afterwards. One set of lanes gives him his leader's report only ([below](#an-enemy-he-never-saw)). Neither man can be hurt, hits are counted.

What the enemy could hit is asked by 63 rays from his eye through the soldier's outline, counted as "cells". Stepped out past an edge a standing man shows about 13, a kneeling one 10.

## The step as a tool

[`tool.sqf`](probes/step_and_corner/StepAndCorner.VR/tool.sqf): `SCT_step_start [unit, mark ASL, facing, options]`. It checks the locks and the ground, turns him at rest until a stride points at the mark, plays the stride with `MOVE` off, stops it, turns him back and gives him back.

### The strides

By script, `playMoveNow` from the stance's stop, rifle up (`survey60`, `survey30`: 2,496 strides each, the same at 30 and 60 frames).

| Stance | Gait | Direction | Animation | Speed m/s | Jump at 0.2 s, m | Fires during it |
| --- | --- | --- | --- | --- | --- | --- |
| stand | walk | left, right | `AmovPercMwlkSrasWrflDl`, `…Dr` | 1.10 | 0.22 | no |
| stand | walk | back and its diagonals | `…Db`, `…Dbl`, `…Dbr` | 0.96 | 0.19 | no |
| stand | walk | forward and its diagonals | `…Df`, `…Dfl`, `…Dfr` | 1.38 | 0.28 | not run |
| kneel | walk | left, right | `AmovPknlMwlkSrasWrflDl`, `…Dr` | 0.91 | 0.18 | no |
| kneel | walk | back and its diagonals | `…Db`, `…Dbl`, `…Dbr` | 0.80 | 0.16 | no |
| kneel | walk | forward and its diagonals | `…Df`, `…Dfl`, `…Dfr` | 1.08 | 0.22 | not run |
| prone | crawl | all | `AmovPpneMrunSlowWrflD…` | 0.35–0.75 | 0.07–0.15 | no |
| stand, kneel | tactical pace | all | `…Mtac…` | 1.8–3.0 | 0.36–0.61 | only standing, back: 5 of 6 |
| stand, kneel | run | all | `…Mrun…` | 2.6–4.0 | 0.53–0.79 | no |

- **The engine moves him in jumps.** Far from every client his place changes every 0.2 s, within about 100 m of a client's unit every 0.1 s (`step_idle_nearf`, `step_idle_farf`, `step_owner_nearf`, `step_owner_farf`). A step can end only on a jump. Single player and a hosted game could not be measured here. The mission to watch shows the interval.
- **First movement** 0.4 s after the order, 0.27 s near a client, 0.18 s where the client owns him.
- **One order plays one cycle** and he then stops by himself, 1.64 m kneeling and 2.87 m standing. Nothing turns him or pulls him back under `STOP`.
- **The tactical pace and the run are too coarse** for a step: 0.4 to 0.8 m a jump.

### Fire

He fires neither in a walk, a crawl nor a run played by script (`fire60`, `fire30`: 312 lanes). His first round comes 0.7 to 0.95 s after a stride stopped by `playMoveNow`. Four other ways were tried (`fire_ways`, 192 lanes):

| Way | What came of it |
| --- | --- |
| The stop by `switchMove` | First round 0.07 to 0.35 s after it |
| `playActionNow "WalkL"` and the like in place of the animation | He fires late in the stride himself: kneeling left 5 of 6, right 6 of 6, standing back 5 of 6, standing right 1 of 6, left 0 of 6. The cycle has to run about 2 s, so it is no use for a step of a metre |
| His trigger pulled by script (`forceWeaponFire`) in a played stride | He fires in 30 of 35 lanes, the barrel 0.2 to 1.6° off the enemy by the median and now and then far off. Firing for him is a separate question of the charter and is **not proposed** |
| Arma's own walk (`moveTo`) | He turns 50 to 180° away and does not fire on the way |

A step is therefore a pause in his fire of its own length and a little more.

### Stopping

Nine ways, asked in the frame of a jump and between jumps (`stop_pilot`, and `stop_client` as another machine sees it):

| Way | Runs on |
| --- | --- |
| `playMoveNow` of the stop, the action `"Stop"`, `ANIM` off | One more jump, 0.2 m, at times two |
| The same with `setVelocity 0` | The same distance, 0.13 s sooner |
| The stance's action, a queued `playMove` | The whole cycle out, 1.5 to 2.7 m |
| The opposite stride | Nothing in the end, but 0.8 s |
| **`switchMove` of the stop** | **0.000 m, in the same frame, and the other machine sees him in the same place** |

`switchMove` sets the pose at once: no part of the movement is faster, but the last piece of the stride is cut off. Whether that looks acceptable only an eye can say. It is an option of the tool (`stopBy`), off by default.

### How exactly it ends

Marks 0.4 to 1.5 m away in eight directions. All arrived, turned back to within 0.5°.

| | Kneel: error median, 90%, worst, m | s to rest | Prone | s | Stand | s |
| --- | --- | --- | --- | --- | --- | --- |
| Stopped by `playMoveNow` (`step60f`, 720 steps) | 0.045, 0.086, 0.309 | 1.38 | 0.021, 0.052, 0.171 | 2.20 | 0.066, 0.119, 0.131 | 1.23 |
| Stopped by `switchMove` (`step_switch`, 720) | 0.036, 0.081, 0.087 | 1.22 | 0.032, 0.059, 0.071 | 2.21 | 0.066, 0.109, 0.135 | 1.06 |
| The same near a client (`step_switch_near`, 360) | 0.028, 0.041, 0.045 | 1.19 | 0.014, 0.028, 0.050 | 2.20 | 0.020, 0.054, 0.064 | 1.06 |
| Owned by a Headless Client, far (`step_owner_farf`) | 0.045, 0.086, 0.110 | 1.41 | 0.021, 0.050, 0.061 | 2.21 | 0.065, 0.119, 0.131 | 1.24 |

Five times there and back leaves no drift (`step_turnsf`). A machine gunner and a man with a launcher on his back step alike (`step_arms`). On another machine he ends in the same place to the millimetre.

**The turned ends.** The first contributor's draft (in this file's history) had standing men up to 21° off after ten leans. That is Arma turning a man who faces nobody, not the tool: 4 of about 3,240 steps ended 8 to 11.5° off, turned after `MOVE` came back. With an enemy known, none of the 1,864 turns of `final_plain` ended more than 0.5° off.

### Locks, walls and squads

(`guards3`, three lanes a case, kneeling and standing)

- **A played stride obeys no lock.** He moves as far under `disableAI "ANIM"`, `"MOVE"`, `"PATH"` or `"ALL"`, `forceSpeed 0`, captive or with broken legs. So the tool reads each of them itself (`SCT_locked`) and refuses with the reason. A lock, an order or a stop in mid step has him at rest in 0.6 to 0.8 s and given back.
- **A played stride goes through solid things**, and through another soldier. This is the one safety fault, and a check removes it: the tool's own look along the way (`SCT_lane`) refused every one of the seven solid things tried, and the soldier.
- **Weapons:** with a pistol or a launcher in hand, binoculars, or no weapon, the rifle's stride does not play. The tool refuses (`weapon`).
- **A follower in formation** steps like the others and stays where the step ended for the 10 s watched, 1.2 to 3.2 m from his place in the formation. One of six was refused because he had just changed his pose.

## Recognising a corner

[`corner.sqf`](probes/step_and_corner/StepAndCorner.VR/corner.sqf), `SCC_find [unit, place, threat, stance]`. By rays and never by the names of objects, and only toward one place he believes an enemy at. The two rooms of the maintainer's sketch are the test:

1. Along the line across the threat, up to 1.6 m to each side, each place is asked: is a body here covered against the threat within 3 m? Can he get there?
2. The change from covered to open nearest to him is the edge. The face he hides behind is measured there.
3. **Where he stands** is set back from the face so that nothing solid is within 1.2 m ahead of him, in a fan of 60° to each side: 1.3 m, else 1.6 or 1.9 m. A face that lies slantwise needs the longer distances. The edge is found again at that depth.
4. **Room to be hidden:** 0.6 m of covered ground inside the edge that he can reach.
5. **Room to come out:** past the edge a place from which an eye and a muzzle reach the threat, and free ground to it. Asked for the middle of his body and for his eye, which is 0.15 m to its right.

The angle between the two faces is only a label ("corner", "end").

**The maintainer's cases** (`detect9`, 48 places to ask from each, kneeling and standing alike; `auto2` fights them):

| Place | Threat | Offered from | In the fight |
| --- | --- | --- | --- |
| Outer corner of a house, open ground past the edge | along the far face | 48 of 48 | fires and hits |
| The same with a crate where he would come out | along the far face | **0**: no edge at that depth, no line from past it | refused |
| The crate's far corner | on the other side | 40 of 48, the rest too far | fires and hits |
| A jog narrower than a man | | **0**: no room to be hidden | refused |
| The end of a free wall | ahead | 48 of 48 | fires and hits |
| Open ground | | 0 | |

**Round 30 objects** (houses, walls, sandbag walls, containers, crates, rocks, 12 directions of the threat): 657 corners. The brief asked why no anchor there "could be reached by the threat". **That 0 was misread: it counts anchors at which the threat could see him, so 0 was the good result.** It is now 1 of 657. No corner is found at two of the 30: a house on stilts and a low stone.

Rays are asked by rays there, so the answer was checked with bodies: a soldier stood at each anchor and at each place out, and the threat's eye looked at his 63 cells.

| 28 objects, 8 directions of the threat | Corners | Nothing of him shows at the anchor | 1–2 cells | More | From the place out he does not see the threat |
| --- | --- | --- | --- | --- | --- |
| Kneeling (`bodies8`) | 395 | 393 | 1 | 1 | 1 |
| Standing (`bodies9s`) | 314 | 306 | 5 | 3 | 2 |

**An error in the believed place is forgiven.** Moved 1, 2 or 4 m sideways or 20 m nearer or farther, the threat still sees next to nothing of him at 98% of the corners or more. Moved 8 m towards his open side it sees him at 56% (kneeling) and 40% (standing) of those with the open side on his right, and at 13% and 3% of those on his left.

**Whether a lean will do there** is said beforehand and is right in four cases of five: his leaned eye saw the threat at 183 of 223 corners kneeling, 174 of 213 standing. In nearly all of the others his body had not moved, although the fan of rays found the room free. About half of these are at crates, pallets and containers. What stops him there was not found. So the routine also looks: if a lean has not moved his body, it ends the turn at once and takes steps from then on (`blocked2`, spots 0.9 m from the wall: noticed after 0.5 to 0.7 s, the next turn a step, 23 of 24 lanes hit).

**Cost:** 185 to 215 rays, 1.5 to 4.7 ms a call by `diag_codePerformance` on a shared machine, 0.6 to 1.6 ms where there is nothing. Once when he takes the place, not every second.

## Where he stands

"Inside" is how far the middle of his body lies behind the edge, "past" how far beyond it a step out ends.

| Stance, open side | Inside, m | From the face, m | Past, m | First choice | Its first round, s | Cells shown while out: lean, step |
| --- | --- | --- | --- | --- | --- | --- |
| kneel, right | 0.35 | 1.3 | 0.30 | lean | 0.75 | 5, 10 |
| kneel, left | 0.30 | 1.3 | 0.45 | lean | 0.73 | 7, 10 |
| stand, right | 0.42 | 1.3 | 0.30 | lean | 0.69 | 11, 13 |
| stand, left | 0.35 | 1.3 | 0.60 | **step** | 1.2–1.8 | 10, 13 |

- **Nearer to the edge than 0.3 m he shows** (`anchor2`, `left_wall`, `left_corner`). Kneeling to the left at 0.35 m three leans in ten brought no round, at 0.30 m one in 28 (`left_0.35`, `left_0.30`). At 0.30 m one or two of his 63 cells showed at the corner in `left_corner`, none at the wall's end.
- **The full step out** fires and hits in every cell tried (`stepout`, 240 lanes): 0.5 to 1.6 m from the face makes no difference, 0.1 to 0.6 m past the edge hardly any, **except standing to the left**. There the first hit takes 4 to 5 s at 0.3 m, and at 0.45 m now and then still does: a step ends up to 0.1 m short. In the routine at 0.45 m the first round at a corner came after 3.7 s with a quiet enemy, at 0.6 m after 1.6 s, never later than 2 s, with no more of him showing (`stand_left_0.45`, `stand_left_0.6`). `final_plain` below was run before that, at 0.45 m.

### The lean and the wall in front

(`leanwall`, nine weapons, four covers and open ground.) A free lean carries his body 0.21 m kneeling right, 0.27 left, 0.54 standing right, 0.46 left, and his eye 0.42, 0.50, 0.61, 0.67 m. With a thin wall up to 1.1 m ahead, or sandbags, a block or a concrete barrier up to 1.2 m, **his body does not move at all and only his head tips by 0 to 0.27 m**. From 1.3 m on it always moves. The length of the weapon does not matter, nor does the height of the cover. The way back leaves him 0.17 to 0.45 m off (`lean3`), so a step takes him back to his spot after each lean.

### The standing lean to the left

In the draft its first round came after 4.7 s. He is out and his line is clear after 0.44 s, but **Arma renews his sighting only after 4.0 to 5.1 s when his eye is just 0.11 to 0.18 m past the edge**. From 0.37 m past it takes 0.2 to 0.65 s (`trace_lean`, `trace_wall`, `trace_corner`). Why the engine wants more was not found. Nearer to the edge the lean fires at once, but then he is not hidden. So on this side the routine steps out, 0.6 m. In the panel 70 of 149 standing leans to the left brought no round, against 1 to 11 of about 160 in every other case, and against 1 of 144 and 3 of 153 for the two kinds of step.

### Out again after a time hidden

Kneeling, after 1 to 4 s hidden the lean's first round comes 0.5 to 0.7 s after the word, after 10 to 25 s mostly 0.7 to 2.6 s. The step's comes after 1.3 to 2.0 s whatever the time (`hide12`), stopped by `switchMove` after 0.8 to 1.0 s on the right and 1.1 to 2.4 on the left (`hide12_switch`).

### The catchment

(`seat1`, 320 lanes from five sides, facing right or turned by 120°)

| From, m | A corner offered | Seated | s | Error m: median, worst |
| --- | --- | --- | --- | --- |
| 0.2–0.4 | 80 of 80 | all | 0.8–1.1 | 0.05–0.06, 0.15 |
| 0.7–1.0 | 80 of 80 | all | 1.4–1.8 | 0.08, 0.15 |
| 1.5 | 32 of 40 | all offered | 2.1 | 0.06, 0.16 |
| 2.0 | 9 of 40 | all offered | 2.6 | 0.11, 0.14 |
| 2.5 and more | 0 of 80 | | | |

He ends within 0.5° of the facing asked. The limit is how far the recogniser looks to the side. **So 1.5 m is the catchment**: seated by one step on arrival. A cover move should aim at the spot itself, and the step takes up what it missed.

### Stop now

From the word until nothing of him shows (`seat2`): out by a lean 0.8 s kneeling, 1.1 standing, out by a step 1.1 and 1.0, worst 1.4 s. The routine is over, with him at his spot, after 1.5 to 1.7 s, worst 3.0. Out in the open by an order he is given over from where he stands. That is a little over the "about a second" asked.

## The three arms

Lanes as described [above](#how-it-was-measured), YELLOW, Arma's default, 90 s, a turn every 4 s after he is back, a turn ending after 4 rounds, 5 s, 3.5 s without a round, or suppression above 0.5. The prototype holds his fire while hidden and pulses if an `ATTACK` comes. (`final_plain`, 256 lanes; `final_mod`, `final_mod_lean`, 48 lanes each, kneeling.)

| Arm | Enemy | Turns in 90 s | Rounds a minute | Of them into his cover | Hits a minute | Lanes that hit | Cells shown, mean of the time | Hits taken a minute | m from his spot at the end |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Plain Arma | quiet | | 10.1 | 10.1 | 0 | 0 of 32 | 0 | | 0.03 |
| | firing | | 14.0 | 14.0 | 0 | 0 of 32 | 0 | 0 | 0.03 |
| Lean | quiet | 11 | 23.9 | 0 | 12.7 | 32 of 32 | 2.4 | | 0.03 |
| | firing | 8 | 22.6 | 0 | 12.8 | 32 of 32 | 1.6 | 12.3 | 0.12 |
| Step | quiet | 10 | 27.7 | 0 | 17.1 | 32 of 32 | 4.0 | | 0.01 |
| | firing | 8 | 22.0 | 0 | 11.1 | 32 of 32 | 3.1 | 26.2 | 0.03 |
| Step stopped by `switchMove` | quiet | 11 | 27.4 | 0 | 14.3 | 32 of 32 | 3.6 | | 0.04 |
| | firing | 8 | 22.9 | 0 | 9.9 | 32 of 32 | 2.5 | 16.6 | 0.10 |
| bCombat, corner | quiet | | 13.7 | 10.7 | 1.8 | 1 of 12 | 0 | | 0.04 |
| | firing | | 11.2 | 11.2 | 0 | 0 of 12 | 0 | 0 | 0.04 |
| bCombat, wall's end | quiet | | 149 | 4.8 | 110 | 12 of 12 | 9.0 | | **6.9** |
| | firing | | 25.2 | 12.2 | 0.2 | 2 of 12 | 1.2 | 20.6 | **5.4** |
| bCombat with its lean, corner | quiet | | 22.0 | 7.2 | 11.1 | 6 of 12 | 0.5 | | 0.10 |
| | firing | | 72.8 | 30.8 | 3.3 | 6 of 12 | 0.3 | 1.6 | 0.10 |
| bCombat with its lean, wall's end | quiet | | 146 | 6.3 | 108 | 12 of 12 | 8.9 | | **6.9** |
| | firing | | 73.3 | 21.8 | 3.3 | 7 of 12 | 0.8 | 4.9 | 0.27 |

| Turns of the prototype | First round after the word, s | From the word back until at his spot, s | Turns without a round |
| --- | --- | --- | --- |
| Lean | 0.69–0.75 | 1.7–1.8 | kneeling 17 of 324, standing right 1 of 171, **standing left 70 of 149** |
| Step | 1.5–1.8 (standing left with a quiet enemy 3.7, [since repaired](#where-he-stands)) | 1.4–1.7 | 7 of 600 |
| Step stopped by `switchMove` | 1.1–1.2 (left with a quiet enemy 1.5–2.0) | 1.5–1.7 | 18 of 620 |

- **`STOP` stood in all 256 lanes** and the error of the tenth turn and later is that of the first, 0.02 to 0.11 m. Worst single turn 0.26 m.
- **The lean shows about half as much of him** as the step and draws half the hits for the same effect. The step stopped by `switchMove` lies between them.
- **bCombat's figures at the wall come from the open.** There he throws a grenade at the wall in front of him first, and then stands 6.9 m away from the cover ([below](#side-findings)). From there he hits a quiet enemy at 40 m well.
- **bCombat's `STOP` ends** with the hold after 62 to 69 s. The routine has no such end of its own.
- **Holding fire while hidden** is a gain by itself: without it 11 to 20 rounds a minute go into the wall, with it none, and the first round out is no later (`hush`).
- **Left to choose** between lean and step the prototype hit in all 24 lanes it offered a corner in, and refused the 16 with the crate in the way and the jog (`auto2`).

### An enemy he never saw

(`reported`, 48 lanes, quiet enemy.) The cover stands from the start, and a leader on the open side sees the enemy and may not fire. Arma gives the soldier the place, but no sighting of his own. 42 of the 48 had never seen the enemy themselves when they began.

| | Fires on his first turn | First round, s | Lanes that hit in a minute |
| --- | --- | --- | --- |
| Lean | 13 of 14 | 0.6–1.7, one 4.0 | 15 of 16 |
| Step | 14 of 14 | 1.5–2.2 | 16 of 16 |
| Plain Arma | | | 1 of 16 |

The place read from `targetKnowledge` is enough to recognise the corner and to come out on. This is what [coming back from a blind hold](../plans/blind_hold_return.md) needs.

### In RED

An engine `ATTACK` lies on his `STOP` after 4 to 8 s. Seven ways were tried alone and under a leader (`arms_red_solo`, `arms_red_led`, `arms_p2`), the best again with fire held while hidden (`final_red`, `red_hidden`):

| Way | Does he stay | Afterwards |
| --- | --- | --- |
| Nothing | No: 32 of 32 lanes left, 20 m by the median, up to 31 | |
| Letting the `ATTACK` stand; `doStop` again | No | |
| His own combat mode YELLOW | Alone yes, **under a leader no** | |
| `forceSpeed 0.01`, as bCombat's pause does; `PATH` off; `MOVE` off | Yes, within 0.5 m | The `ATTACK` still stands: 8 s after he is given back he is 6 to 8 m out, with `PATH` 1 to 6 m |
| **The pulse:** his combat mode to BLUE and back in one call, whenever `ATTACK` shows | **Yes, 64 of 64**, 3 to 4 a minute. No farther than the step out takes him, 0.8 m | **Still under `STOP`** 8 s later in 95 of 96 |

The pulse is `bcombat_fnc_attack_pulse`, which bCombat has and gives today to a soldier it moves to cover. It changes his own mode for no time at all and takes nothing from the mission. For a hold it needs a guard of its own, the counterpart of `bcombat_fnc_can_interrupt_attack`: the hold is his owner, its claim and its `STOP` stand, the combat mode is his to change, and not more than twice a second. Pulsing only while he is hidden gave the same (`red_hidden`). In RED 11 to 16% of the turns against a quiet enemy brought no round, with either.

bCombat as shipped, in RED: the order was `ATTACK` at the end in 17 of 32 lanes, and he went up to 21 m from the corner (`final_red_mod`).

## The mission to watch

[`probes/step_and_corner/StepAndCorner.VR`](probes/step_and_corner/StepAndCorner.VR). It needs no mod. With CBA and bCombat loaded, "Who fights there" also offers bCombat without the routine and, in a build that has it, [bCombat's own corner routine](../plans/corner_routine.md) in place of the prototype.

1. Copy the folder `StepAndCorner.VR` into the `missions` folder of your Arma profile, on Windows `Documents\Arma 3\missions` (with a named profile `Documents\Arma 3 - Other Profiles\<name>\missions`). Under Proton that is inside the game's prefix, `steamapps/compatdata/107410/pfx/drive_c/users/steamuser/`.
2. Start Arma 3 with CBA and bCombat.
3. Editor, map Virtual Reality, Open, `StepAndCorner`, then Play, Play Scenario (Singleplayer).
4. You are a civilian nobody shoots at. Open the action menu with the mouse wheel.

| In the menu | What it shows |
| --- | --- |
| Step: kneeling, standing, prone | Eight steps to marks on the ground, there and back, with the error of each |
| Seating | Onto the spot from eight sides |
| Corner of a house, End of a free wall | The routine, a turn every few seconds |
| The corner with a crate in the way, A jog in the wall | The refusal and its reason |
| The crate's far corner, A garage | The routine at a place the recogniser finds |
| Again, Tell him to stop now | Repeats the last scene, and the word to stop |
| Stance, open side, lean or step, how a step stops, enemy, combat mode, who fights | Each choice starts the last scene again |
| Camera, Speed | Beside, behind, the enemy's eye, above, walking. Normal speed or a quarter |

Keys: Page Up the next camera, Page Down again, End the word to stop, Home back to walking. The corner of the screen shows his order, rounds, hits and **every how many seconds Arma moves him**. The results also go to the RPT, on lines with `[SCW]`.

**Please look at three things.** Does the step look like a man stepping? Does "A step stops: switched" look wrong (the pose snaps)? What does "Arma moves him every" say in your game: 0.2, 0.1 or less?

Checked on the server: all scenes in both stances and on both hands, without a mod and with the mod, no script error (`watch_end`, `watch_endmod`), and the mission file loaded (`watch_sqm`). **Not checked: the menu, the keys, the camera and the drawing on a screen.**

## The method to build

For the implementer, behind `bcombat_dev_body`. `corner.sqf` and `tool.sqf` hold all of it in working form, with `SCR_…` for the routine, `SCC_…` for the recogniser and `SCT_…` for the tool.

**1. The functions**

| Function | Takes | Returns |
| --- | --- | --- |
| Offer (`SCR_offer`) | Soldier, the threat's believed place, stance, the place to ask from | The corner: side, spot, place out, facing, stance, whether a lean will do, how far he is from it. Or nothing, with the reason |
| Worth (`SCR_worth`) | The offer, lean or step | Seconds to the first round, cells shown meanwhile, seconds until hidden, share of turns that bring a round. From the tables above |
| Begin (`SCR_begin`) | Soldier, offer, options | The running record. Seats him by one step |
| Turn (`SCR_turn`) | Soldier, lean, step or its own choice, the longest time out, the threat's place now | Empty if begun, else why not. It asks again whether he is still covered and still has a line |
| Stop (`SCR_stop`) | Soldier, why | Nothing. Hidden within 1.4 s and then given back |

It decides nothing: not whether, whom or how long.

**2. Its place in the mod.** A task under the cover hold, in place of the held edge walk of `bcombat_fnc_task_peek`. The hold stays the owner, with its `STOP` and its `"move"` claim. The routine borrows `MOVE` and `FIREWEAPON` through `bcombat_fnc_save_ai_state` and gives them back at every end. When the cover is chosen, the move aims at the spot; on arrival within 1.5 m he is seated by one step. The recogniser is asked at the choice of the cover and on arrival, not in the hold's tick.

**3. When it gives way**

| What comes | What it does |
| --- | --- |
| A stop from the hold, a better choice, the hold's end | Back to the spot, then over |
| An order, a lock of the mission (`PATH`, `MOVE`, `ANIM`, `FIREWEAPON`), captive, another machine takes him | The step stops where he is, and he is given over there. With `ANIM` locked nothing more is played |
| A grenade | As an order: the grenade reaction takes him from where he stands |
| Suppression above 0.5 while out, above 0.25 while hidden | Back; no turn begun |
| Hold fire, `FIREWEAPON` locked by the mission | No turn begun |
| The spot no longer covered, or no line from the place out | No turn begun; the hold asks for a new offer |
| A lean that did not move him, a turn by lean without a round | Back; the next turns are steps |

The prototype does all of this except three things: it knows no grenade, it reserves nothing, and it goes over to steps after a blocked lean but not yet after a lean without a round.

**4. Reserved:** the spot and the place out, both by the cover blacklist, for as long as he is seated. Two men at one corner would otherwise step through each other.

**5. The action record**, one act for each turn, in the shape of [funnel logging](../plans/funnel_logging.md):

- `OPEN`: the kind of place, recognised or why not, offered with distance to the spot, chosen lean or step
- `LEG`: seated (error), begun, out, first round, back at the spot (error)
- `CLOSE`: arrived if he was out ("up"), else refused, called off or replaced, with the reason; rounds, hits, why he went back
- One line for a refused offer, so that a place without a routine shows as such

**6. Accepting it in fights.** One build against itself with the switch on one side only. Count for each hold: offered, seated, turns begun and finished; first round after the word; rounds and hits a hold; hits taken while out and while hidden; share of returns within 2 s and of ends within 0.2 m of the spot; moves off the spot he did not decide. **It should come in if** hits a hold rise, hits taken a hold rise by less, and no hold lasts longer because of it than the hold's own rules say. Read the shares first: on a village map an edge lies within reach in only 11% of the holds ([holds and places](holds_and_places.md)).

**Hazards**

- **A feature is one flag.** If the mission locks `MOVE` or `FIREWEAPON` while the routine has it off, nothing shows it, and the routine's hand-back would lift the mission's lock. The mod has this today with the hop ([command ownership](../command_ownership.md), 4.11). Hold the flag for as short as possible: `MOVE` only during a stride, `FIREWEAPON` only while hidden.
- **The stride passes through things and men.** Every step asks the ground anew. A man who walks into the way during the second it takes is not seen.
- **After a lean he is not where he was.** Without the step back he wanders 1.7 to 4.5 m in ten turns.

## Decisions for the maintainer

1. **May a step out stop by `switchMove`?** First round 0.4 s sooner and a third fewer hits taken, but the pose snaps. Proposed: decide by the mission to watch. Without it the routine works as well.
2. **May a hold pulse his combat mode against an engine `ATTACK` in RED?** Proposed: yes, for a soldier seated by a routine first. The hold as shipped would gain from it as well.
3. **Shall he hold his fire while hidden?** Proposed: yes, as part of the routine.
4. **Shall the cover move aim at the spot, 1.3 m behind the face?** Proposed: yes for places where the routine applies, with the step on arrival for the rest. Nearer cover spots, as today's, allow a step but no lean.
5. **Shall the shipped lean ask for 1.2 m of free ground now?** It costs one ray and stops the leans that only tip his head. If the routine comes soon it can wait: the lean's own setting goes when the routine is released.
6. **How long may a routine keep him?** It has no end of its own. Proposed: the hold's rules, unchanged.

## Tried and given up

| What | Where it failed | Else tried |
| --- | --- | --- |
| Tactical pace or run as a step | A jump of 0.4 to 0.8 m is longer than the step | The walk, which works |
| Tactical pace on the way back (`seat3`) | 0.3 s sooner, but it overshoots: in 28 lanes he went on showing | The walk |
| Firing during the step | He does not fire in a stride played by script | Four ways, above. The action's stride fires, too late to be of use |
| A lean close to the wall | His body does not move nearer than 1.1 to 1.2 m | Nine weapons, four covers, both hands; the step instead |
| A standing lean to the left from a hidden place | Arma renews his sight only after 4 to 5 s | Nearer to the edge he shows; the step instead |
| Ending a lean where it began | Three exits leave the same 0.17 to 0.45 m | A step back after each |
| YELLOW, `doStop` again, or nothing against the `ATTACK` in RED | He walks off, under a leader also in YELLOW | The pulse |
| Speed, `PATH` and `MOVE` against it | They hold him, and he walks out when given back | The pulse |
| Aids to seeing the enemy again (a target, a watch, `reveal`) | Not needed: he fires within 0.7 s. Written, not run | |

## Engine facts

Each confirmed by a probe on 2.22, by the run named.

- The engine moves an AI soldier every 0.2 s, near a client's unit every 0.1 s (`step_idle_nearf`, `step_idle_farf`).
- A stride played by script ignores every lock and every solid thing (`guards3`) and he does not fire in it (`fire60`).
- `switchMove` to the stop ends the movement in the same frame, on every machine (`stop_pilot`, `stop_client`).
- The lean's transition moves his body, and does not with a solid thing within 1.1 to 1.2 m ahead (`leanwall`).
- In RED an `ATTACK` replaces the `STOP` shown by `currentCommand` within seconds. A change of his own combat mode to BLUE and back in one call takes it off again (`final_red`).
- A soldier's own sight time is not renewed for 4 to 5 s when his eye is less than about 0.2 m past an edge, standing and leaning left (`trace_corner`).
- A leader's sighting gives his man the place and no sight time (`reported`).
- The animations' speeds stand in `anims_f.pbo`, `config\sdr\config.bin`, read by [`anims.py`](probes/step_and_corner/anims.py) from an unpacked copy.

**Not confirmed:** the interval in single player and on a hosted server. Why the wall blocks the lean, and what blocks it at some crates with free ground ahead. Why Arma renews the sight so late on the left. How the step looks on a hosted player's screen.

## Side findings

- **bCombat's first grenade at a wall.** At the end of a wall 2.4 m high and 1.3 m in front of him, a soldier holding cover threw a grenade by `bcombat_fnc_task_throw` in 8 of 8 lanes 2 to 6 s after the wall appeared. It came back, and he ran 6.9 m into the open. With `bcombat_allow_grenades` off he threw none (`throw_on`, `throw_off`). `bcombat_fnc_throw_envelope` asks one line at 45°, which such a wall just meets or just lets pass: asked by itself at the same wall it refused, at walls of 2.5 m with a thinner top it allowed (`throw2`). Not looked into further.
- **bCombat's lean leans where it cannot work.** Its rule has no distance to the wall ahead ([above](#the-lean-and-the-wall-in-front)).

## What the lanes cannot show

- Single player and hosted play, where Arma may move him more often. Then every step is more exact, not less.
- An enemy who moves or comes round the side, more than one enemy, a squad round him, doors and clutter on real maps, slopes.
- What it is worth in a fight. The enemy here stands still at 40 m and nobody dies.
- Whether it looks right.

## The draft's figures, checked

| Figure of the first contributor | Checked by | Holds |
| --- | --- | --- |
| Error of the step | `step_check`, 72 steps: 0.033, 0.034, 0.074 m against 0.045, 0.021, 0.066 | Yes |
| Locks, walls, weapons | `guards3`, all of it | Yes |
| No fire during a stride, measured at twice the speed | `fire60`, `fire30` at normal speed | Yes, the exception too |
| A lean does not move him near a wall | `leanwall` | Yes. The limit is 1.1 to 1.2 m by the kind of cover, also in front of a low one |
| Standing left 4.7 s to the first round | `trace_wall`, `trace_corner` | Yes at a wall. At a corner mostly 1 s |
| In RED he walks off | `final_red` | Yes, after 4 to 8 s rather than 2 to 4 |
| Only one way of stopping, always with a run-on | `stop_pilot` | No longer: `switchMove` stops at once |
| Normals of rocks 20 to 75° off | Not repeated. [Holds and places](holds_and_places.md) has 3.5° on average | Open, and it does not matter: the angle is a label |

## Commands, records and cost

```
python3 docs/research/probes/step_and_corner/panel.py                   lists every run by name
python3 docs/research/probes/step_and_corner/panel.py NAME              runs it through the queue and reads it
python3 docs/research/probes/step_and_corner/panel.py --read NAME       reads the records already there
python3 docs/research/probes/step_and_corner/panel.py --show NAME       prints the two commands
```

`read.py` takes other groupings, for the arms `--by arm,enemy,kind,side,stance`. The prototype grew during the work: the first runs (`arms_red_…`, `seat…`, `hush`, `left_…`) come out a little different today, the way back in particular 0.2 to 0.3 s sooner.

Rows that no reader covers (`throw2`, `watch_…`) are printed as they stand, and the scene's header says what is in them.

**Records:** `.hemttout/sc/NAME` in the worktree of this branch, not tracked. The first line of each file holds its settings, build and time.

**Cost:** the first contributor 57 missions, 1.23 process hours. This part 108 missions, about 3.5 process hours, all at normal speed. Discarded: three missions of the first part and one of this one, in which the server's soldiers were stuck in one animation ("drag pose"), three runs off their clock, and about a dozen runs of scenes and of the recogniser that a later version replaced.
