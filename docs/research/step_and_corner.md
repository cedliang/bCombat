# The step and the corner

**Draft, handed over unfinished.** The work was stopped part way and passed to another contributor. The section
"Handoff" below is the whole of the report so far: it says what is measured, what is half done, what failed, and what to
do next. Nothing under `addons/` was changed. The prototype lives in the probe scenes under
[`probes/step_and_corner/`](probes/step_and_corner/).

The question: can bCombat drive a soldier's body through a small step that ends where asked, and build on it a first
routine for fighting from a corner (out, fire, back), inside the charter: no animation faster than it plays, no turn
faster than a player's, no aiming for him, no placing him by setting his position.

## Handoff

### How everything here is run and read

All figures are from Arma 3 2.22 on the Linux dedicated server of the test harness, plain Arma (`--plain`, no bCombat)
unless said. Every run went through the run queue.

```
python3 docs/research/probes/step_and_corner/run.py SCENE MISSIONS --fps 30|60 [--plain] [--speed 2]
        [--client idle|owner] [--set "SC_x=...;"] [--jobs N|auto] [--timeout 900] --out .hemttout/sc/NAME
python3 -I docs/research/probes/step_and_corner/read.py survey|fire|clock|step|lean|resight|guards|detect .hemttout/sc/NAME
```

`run.py` packs every `*.sqf` of the directory into the harness mission (`server.sqf` becomes its `initServer.sqf`) at the
reference revision `27917665`. `--client idle` adds a Headless Client that owns nothing, `--client owner` makes it own
the soldiers. Each mission writes a `CLOCK` line; `read.py clock DIR` says whether it kept its clock (mission seconds a
wall second, frames a mission second). A run that did not keep it is only indicative. `read.py` skips a mission in
which the host fault "drag pose" appears (all soldiers in `acinpknlmstpsraswrfldnon`) and says so; rerun it.

**Speed.** The clock check passed both ways (one survey mission at 1× and at 2×: the same results in mission seconds,
`run.py survey.sqf 1 --fps 60 --plain` with and without `--speed 2`, `read.py clock`). All later runs were still made
at 1×: a 2× run puts the shared queue into its quiet mode and holds every other session's servers back, and the machine
was shared. Only the fire lanes (below) were run at 2× and are not retaken at 1×.

**Cost.** 57 missions, 1.23 process hours. Three missions lost to the drag pose and rerun. Three runs did not keep their
clock because the exposure observer cast too many rays (`resight_pilot`, `anchor`, `arms_pilot`); their figures are not
used below except where marked indicative.

### (a) Finished: figures and the command for each

**1. How often the engine moves a soldier decides everything about a step.** On a server with no client's unit near, a
soldier's place changes every 0.2 s. Within about 100 m of a client's unit (also a Headless Client's logic unit) it is
0.1 s, for server-owned and for HC-owned soldiers; an HC-owned soldier far from the HC's unit is at 0.2 s. A stride
therefore proceeds in jumps of speed × interval, and a step can end only on a jump. SP and hosted play could not be
measured headless: **open**, the mission to watch must show the interval on the maintainer's machine.
Commands: `run.py survey.sqf 2 --fps 60 --plain --out .hemttout/sc/survey60`, the same with `--fps 30`
(2,496 trials each, identical at 30 and 60 fps); near and far: `run.py step.sqf 1 --fps 60 --plain --client idle --set
'SC_reps=2;SC_origin=[945,965,0];'` and `SC_origin=[2000,2000,0]`, and with `--client owner`. `read.py survey`,
`read.py step`.

**2. The strides, rifle up, script-played with `playMoveNow` from the stance's stop, `disableAI "MOVE"`.**

| stance | gait | direction | animation | speed m/s | jump at 0.2 s m |
| --- | --- | --- | --- | --- | --- |
| stand | walk | left, right | `AmovPercMwlkSrasWrflDl`, `…Dr` | 1.10 | 0.221 |
| stand | walk | back, back-left, back-right | `…Db`, `…Dbl`, `…Dbr` | 0.96 | 0.192 |
| stand | walk | forward, forward-left, forward-right | `…Df`, `…Dfl`, `…Dfr` | 1.38 | 0.276 |
| kneel | walk | left, right | `AmovPknlMwlkSrasWrflDl`, `…Dr` | 0.91 | 0.182 |
| kneel | walk | back and its diagonals | `…Db`, `…Dbl`, `…Dbr` | 0.80 | 0.160 |
| kneel | walk | forward and its diagonals | `…Df`, `…Dfl`, `…Dfr` | 1.08 | 0.216 |
| prone | crawl | all | `AmovPpneMrunSlowWrflD*` | 0.35–0.75 | 0.07–0.15 |
| stand, kneel | tactical pace | all | `…Mtac…` | 1.8–3.0 | 0.36–0.61 |
| stand, kneel | run | all | `…Mrun…` | 2.6–4.0 | 0.53–0.79 |

Bearings of his travel against his facing: left −90°, right 90°, back 180°, back diagonals ±134–139°, forward
diagonals ±42–46°. First movement comes 0.37–0.43 s after the order at the 0.2 s interval (0.27 s near a client,
0.18 s HC-owned near its unit). One `playMoveNow` plays one cycle and he then stops by himself (kneel walk left or
right 1.64 m in 2.2 s, stand walk left 2.87 m, crawl 0.55–1.0 m). Nothing turns him and nothing pulls him back within
2 s under `STOP`. The tactical pace and the run are too coarse for a step (a jump of 0.4–0.8 m); the tool uses the walk
and the crawl. Command: the survey above, `read.py survey`.

**3. Stopping.** Only one way of stopping was tried: `playMoveNow` of the stance's stop state
(`AmovPknlMstpSrasWrflDnon`, `AmovPercMstpSrasWrflDnon`, `AmovPpneMstpSrasWrflDnon`). A stop asked in the frame of a
jump is followed by one more jump in about 96% of trials and by two in the rest. A stop asked before the stride shows as
his animation cancels the stride. Not tried: `switchMove`, `playActionNow "Stop"`, letting a cycle run out. Command:
the survey (`SC_arms` in `survey.sqf` lists the stop timings).

**4. The step tool to a mark** (`tool.sqf`, `SCT_step_start [unit, markASL, facing, options]`, ticked each frame by
`SCT_steps_tick`). It turns him at rest until a stride points at the mark (`setVectorDir`, at most 300°/s), plays the
stride, asks for the stop in the frame of a jump when what is left is at most run-on × speed + half a jump, waits until
the stop shows and he has been still for 1.3 intervals + 0.04 s, takes the step once more if it ended more than
0.62 jump off, turns him back to the facing asked and hands him back. The run-on is learned per stance and interval
class (stand and kneel 0.19–0.22 s, prone 0.4 s).

Final panel, marks 0.4–1.5 m in eight bearings, three stances, 240 lanes a stance, all arrived:

| | error m: median | 90% | worst | across m worst | to first movement s | to rest s (all marks) |
| --- | --- | --- | --- | --- | --- | --- |
| kneel, 60 fps | 0.045 | 0.086 | 0.309 | 0.107 | 0.40 | 1.38 |
| kneel, 30 fps | 0.045 | 0.086 | 0.123 | 0.010 | 0.40 | 1.39 |
| stand, 60 fps | 0.066 | 0.119 | 0.131 | 0.010 | 0.42 | 1.23 |
| stand, 30 fps | 0.065 | 0.119 | 0.230 | 0.010 | 0.43 | 1.26 |
| prone, 60 fps | 0.021 | 0.052 | 0.171 | 0.006 | 0.40 | 2.20 |
| prone, 30 fps | 0.020 | 0.050 | 0.072 | 0.006 | 0.40 | 2.19 |
| kneel, idle client near (0.1 s) | 0.045 | 0.064 | 0.079 | 0.005 | 0.27 | 1.44 |
| stand, idle client near | 0.048 | 0.100 | 0.123 | 0.006 | 0.27 | 1.48 |
| kneel, idle client far (0.2 s) | 0.045 | 0.086 | 0.096 | 0.006 | 0.40 | 1.36 |

Facing at the end within 0.5° (one standing lane at 30 fps ended 9° off: not looked into). Nothing pulled him back
(0.000 m). Frame rate does not matter; the interval does. The worst cases are the stops followed by two jumps. Marks
of one jump (0.2–0.3 m) land within 0.02–0.1 m and about one in ten makes two jumps. A step of one jump out and one
back reverses exactly (0.203 m out, 0.203 m back).
Commands: `run.py step.sqf 2 --fps 60 --plain --out .hemttout/sc/step60f`, the same with `--fps 30`
(`step30f`), the client runs as in 1 (`step_idle_nearf`, `step_idle_farf`); `read.py step DIR --by stance --min-dist 0.4`
(also `--by dist`, `--by bearing`).

**5. What the other machine sees.** A server-owned soldier seen from the HC and an HC-owned one seen from the server end
0.000 m apart (0.3° worst), the walk animation is seen, the watcher sees moves 0.1 s apart near and 0.18 s apart far,
largest jump 0.22 and 0.40 m. A hosted player's view was not measurable. Command: the client runs, last block of
`read.py step`.

**6. Locks, orders, weapons and walls** (`run.py guards.sqf 1 --fps 60 --plain --out .hemttout/sc/guards2`,
`read.py guards`; 3 lanes a cell, kneel and stand):

- A script-played stride moves him 0.91 m kneeling, 1.10 m standing in a second **under every lock**: none,
  `disableAI "ANIM"`, `"MOVE"`, `"PATH"`, `"ALL"`, `forceSpeed 0`, captive, `hitLegs` 1. So the tool must read the locks
  itself. `SCT_locked` does and answers with the reason (`ANIM locked`, `MOVE locked`, `PATH locked`, `speed zero`,
  `captive`, `legs`, `pose`, `mission stance`, `order <command>`, `weapon`, `not ours`, `player`, `vehicle`); with each,
  he moved 0.00 m.
- **A played stride carries him through solid things.** Played for 3 s toward a thing whose face was 0.8 m to his left,
  he travelled the whole cycle, 1.64 m kneeling and 2.87 m standing, exactly as in the empty lane, through a VR block, a
  container, two kinds of wall, a tin wall, a crate, sandbags and another soldier. Nothing in the engine stops it. This
  is the safety fault of a driven step, and a check removes it: the tool's own lane check (`SCT_lane`,
  `SCT_box_blocked`, `SCT_ray_blocked`) answered `box` or `man` for every one of these lanes and would have refused.
  The lean is different, see 8.
- Events in mid step (stop asked, `PATH` or `ANIM` locked, made captive, `doMove`, `doFollow`): at rest 0.61–0.83 s
  after the event and handed back; a `doMove` is then obeyed and starts 0.47 s after the hand-back. Death: the step ends
  `lost` at once.
- After a 1 m step, nothing moved him in 10 s: under `STOP`, standing after a finished `doMove`, squad at a `HOLD`
  waypoint, leader at a reached waypoint. **The follower in formation is not shown**: in both runs he was still under
  `STOP` when the step began (see b).
- Weapons: rifleman, machine gunner, AT rifleman with the rifle in hand and marksman stride alike. With a pistol in
  hand, a launcher in hand, unarmed or with binoculars the rifle stride does not play properly (0–0.46 m, and Arma then
  moves him itself): the tool refuses with `weapon`. In CARELESS the rifle is down and the stride does not play
  (`pose`).

**7. Fire during a stride (2× speed only, to be retaken).** 300 lanes, an enemy at 60 m he found himself. With the
stride played by script and `MOVE` off he fired in none of the lanes during the stride (walk, tactical pace, run, crawl;
one exception, stand tactical pace backward, 2 of 6). His first round came 0.5–0.95 s after the stop. `MOVE` off alone,
with no animation, does not stop his fire. So a step is a pause in his fire of its own length plus about 0.7 s, and
"fire on the move" is not to be had from these animations. Commands: `run.py fire.sqf 2 --fps 60 --plain --speed 2
--out .hemttout/sc/fire_x2` (a second run of two missions is `fire2_x2`; any `--set` it had is not recorded, the
options are in the header of `fire.sqf`), `read.py fire`.

**8. The lean as a move** (`SCT_lean_in [unit, "R"|"L", command]`, `SCT_lean_out [unit, "action"|"move"]`; entry by the
transition `Amov…Dnon_Aadj…Dright/left`, exit by the action `PlayerCrouch`/`PlayerStand` or by `playMoveNow` of the
stop). In the open, 72 lanes of ten turns (`run.py lean.sqf 1 --fps 60 --plain --out .hemttout/sc/lean3`,
`read.py lean`):

| | in s | out s | eye moves m | place moves while leaned m | left over after each turn: sideways, ahead m | after ten turns m |
| --- | --- | --- | --- | --- | --- | --- |
| kneel right | 0.6 | 0.5–0.9 | 0.42 | 0.207 | 0.169, −0.050 | 1.69 right, 0.50 back |
| kneel left | 0.6 | 0.5–0.9 | 0.50 | 0.271 | 0.221, 0.027 | 2.21 left, 0.27 ahead |
| stand right | 0.6 | 0.5–0.9 | 0.62 | 0.536 | 0.437, 0.125 | 4.37 right, 1.25 ahead |
| stand left | 0.6 | 0.5–0.9 | 0.67 | 0.458 | 0.374, −0.138 | 3.74 left, 1.38 back |

**A lean does not bring him back to where he was.** Every exit tried (action, move, and the stop state) leaves the same
residue. With a tool step back to the start after each turn the error stays 0.05–0.07 m (worst 0.13) and he ends ten
turns within 0.04–0.09 m; a turn then takes 4.0–4.8 s with 1.5 s held. Half done: standing lanes with the fix ended up
to 21° turned (see b).

**9. Next to a wall the lean does not move his body.** Kneeling or standing behind the end of a free-standing wall
(`Land_Wall_IndCnc_4_F`), 40 m from the enemy, 16 lanes a cell, clock kept, no lane knew another lane's enemy
(`run.py resight.sqf 2 --fps 60 --plain --set 'SC_reps=4;SC_mode="YELLOW";SC_squad="solo";SC_aids=["none"];
SC_hides=[6];SC_enemies=["quiet"];SC_methods=["lean"];SC_stances=["kneel","stand"];SC_mirrors=[1,-1];SC_perWave=32;
SC_anchors=[[0.1,0.8],…,[0.4,1.7]];' --out .hemttout/sc/anchor2`, the anchors being inside 0.1–0.4 m × from the face
0.8, 1.0, 1.2, 1.4, 1.7 m; `read.py resight DIR --by stance,side,face` and `--by stance,side,face,inside`):

| his centre from the wall's face | kneel right: place, eye m | kneel left | stand right | stand left | lanes that fired |
| --- | --- | --- | --- | --- | --- |
| 0.8 m | 0.000, 0.210 | 0.000, 0.233 | 0.000, 0.079 | 0.000, 0.215 | 12, 4, 8, 0 of 16 |
| 1.0 m | 0.103, 0.307 (mixed) | 0.008, 0.237 | 0.000, 0.078 | 0.458, 0.670 | 12, 4, 8, 16 |
| 1.2 m | 0.208, 0.414 | 0.271, 0.497 | 0.536, 0.615 | 0.458, 0.675 | 16, 16, 16, 16 |
| 1.4 m, 1.7 m | as at 1.2 | as at 1.2 | as at 1.2 | as at 1.2 | all |

Nearer than about 1.2 m to the face (1.0 m for standing left) the lean's state is reached but his place does not move
and only his head tips by 0.08–0.23 m; from 1.2 m on it moves as in the open. The cause is not established (the wall
is ahead of him, not beside him; presumably the engine's own obstruction test for an adjusted stance). The earlier run
`shift` showed the same at 0.6 m. This bears on the shipped lean of the mod as well: it leans wherever its cover spot
lies.

**10. Where the anchor for a lean lies, and what a lean turn gives** (same run, the cells at 1.2 m and more from the
face; "inside" is how far his centre is behind the edge, measured along the wall):

- Inside 0.1 m he is not hidden on either side (the enemy reaches 2–7 of 63 body cells while he is "back", and on the
  right he sees and fires from there). Inside 0.2 m a kneeling man is hidden, a standing man is not (right 7 cells,
  left 2), and after one turn the residue leaves him showing ("hidden again" never). **Inside 0.3–0.4 m is the anchor**;
  0.4 m is hidden again sooner (0.8–0.9 s after the word against 1.4–1.7 s at 0.3 m, kneeling).
- Kneeling, inside 0.3–0.4 m, after 6 s hidden: first round 0.7–1.4 s left side, 1.0–1.8 s right side (single lanes up
  to 2.7 s), first hit 1.0–2.7 s, all 16 lanes fired and hit, 16–19 rounds and 10–14 hits in a 7 s window. Shown:
  3–7 of 63 cells, against 0 hidden.
- Standing right, inside 0.3–0.4 m: first round 0.54–0.72 s, all lanes hit, 11 cells shown.
- **Standing left, inside 0.3–0.4 m: first round 4.4–4.7 s** in every lane though his head shows from 0.65 s on. Not
  explained (see b). At inside 0.1–0.2 m it is 0.6 s, but he is not hidden there.
- Back at the anchor within 0.00–0.10 m after the fix step.

**11. Out again after a time hidden, lean against step** (kneeling at a wall end, 40 m, anchor 0.33 m inside and 0.8 m
from the face, right side, combat mode YELLOW, 24 lanes a squad variant, clock kept; `run.py resight.sqf 1 --fps 60
--plain --set 'SC_mode="YELLOW";SC_squad="solo";SC_aids=["none"];'` and the other three squad variants, outputs
`resight_y_solo`, `resight_y_soloNoAttack`, `resight_y_led`, `resight_y_ledNoAttack`; `read.py resight DIR`):

| | lean | step out (0.3 m past the edge) |
| --- | --- | --- |
| first round after the word | 0.4–0.55 s with a fresh sighting, 1–3 s (to 5.5 s) after 4–10 s hidden | 1.25–1.5 s whatever the time hidden |
| first hit | with or just after the first round in most lanes | 1.6–2.4 s |
| body cells shown of 88 (older observer) | 3 | 12 |
| hidden again after the word back | 0.5–0.8 s | 1.1–1.4 s |
| hits taken in a 7 s window from an enemy firing back | 1–2 | about 10 |
| back at the anchor within | 0.08–0.10 m | 0.08–0.10 m |

No rounds went into the wall while he was hidden. These lanes were at 0.8 m from the face, where by 9 the kneeling
right lean moves only his head: they should be retaken at 1.2 m. The earlier lean study's 11–17 s to the first round
(75 m, a wall appearing in front of him) was not reproduced here; the conditions differ.

**12. Combat mode decides whether he stays at the corner.** In RED, an engine `ATTACK` replaces `STOP` within 2–4 s of
his knowing the enemy, in all four squad variants (alone, alone with `enableAttack false`, under a leader, both), and he
walks 5–20 m off; a lean or step asked then is refused `order ATTACK`. In YELLOW, Arma's default, `STOP` held in 96 of
96 lanes. Commands: the four runs `resight_solo`, `resight_soloNoAttack`, `resight_led`, `resight_ledNoAttack`
(as in 11 with `SC_mode="RED"`), column "order at the time: STOP" of `read.py resight`.

**13. Recognising a corner by rays** (`corner.sqf`: `SCC_find [unit, place, threat, stance]`, checked independently by
`SCC_check`; `run.py detect.sqf 1 --fps 60 --plain --out .hemttout/sc/detect2`, `read.py detect`). The lanes are the
maintainer's three cases and two more; 48 places asked from in each (24 a mirror, up to 2.2 m from the anchor):

| lane | threat | corner offered from | anchor in the lane's frame m | place out m | else |
| --- | --- | --- | --- | --- | --- |
| outer corner, open past the edge | along the far face | 48 of 48 | 0.39 inside, 0.80 from the face | 0.26 past the edge | angle read 90° |
| the same with a crate where he would come out | along the far face | 0 | | | "no edge at the standoff", "no line from past the edge" |
| the same crate | from the other side | 40 of 48 (8 places beyond reach) | at the crate's far corner | | the maintainer's light blue box |
| jog narrower than a man | | 0 | | | "no room to be hidden" (40), nothing (8) |
| end of a free-standing wall | ahead | 48 of 48 | 0.37 inside, 0.80 from the face | 0.28 past | kind "end" |
| open ground | | 0 | | | |

In every corner offered, the threat reached 0 of the body's places at the anchor and the place out saw the threat.
Kneeling and standing alike. Round 30 objects at 12 threat bearings (houses, walls, H-barriers, containers, crate
stacks, rocks): 13–28 corners an object, **0 anchors the threat reaches and 0 blind places out**, rocks included. The
angle between the two faces, read from the rays' normals, lies within 70–110° for 22 of 26 box corners, 60–90% on
houses, 10–35% on rocks (rock normals are 20–75° off, `run.py shapes.sqf 1`). So the two rooms (room to be hidden, room
to come out and see) are the test, and the angle is only a label. None found at `Land_Cargo_House_V1_F` (on stilts) and
a low stone. A call costs 160–290 rays. Its time is not measured: the server's `diag_tickTime` steps by about 15 ms.

The recogniser's standoff is still 0.8 m (`SCC_standoff`), which by 9 is too near for the lean: **set it to 1.2 m** for
a lean anchor and rerun `detect.sqf`. For a step out 0.8 m works (11).

### (b) Half done, and its state

- **The corner routine** (`corner.sqf`, `SCR_offer`, `SCR_worth`, `SCR_begin [unit, offer, options]`, `SCR_turn [unit,
  "lean"|"step", window]`, `SCR_stop [unit, why]`, `SCR_tick`; states seat → hold → out → fire → back → fix; a funnel
  note at each: seated, begun, out, fired, back ordered, back, ended and why). It runs: in `arms_pilot` it was offered
  "corner" and "end" 0.01–0.07 m from the anchor, made 6–9 turns in 60 s and ended on "time" or "suppressed". It yields
  on a lock, an order other than `STOP`, a stop asked, `getSuppression > 0.5`, the window, a burst of 4 rounds after
  1 s, and no round in 3.5 s. `SCR_worth` and `SCR_figures` are placeholders, to be filled from 10 and 11.
- **The three arms on the same lanes** (`arms.sqf`, header says what each arm is and its records A, R, E, U). Piloted
  once (`arms_pilot`), the clock failed (11.5 fps: the observer, since lightened to 63 rays every 0.4 s), so only the
  code is shown to work. Indicative: plain Arma stays at the anchor under `STOP` and fires 10–49 rounds into the cover
  with 0 hits at the corner; the step arm 7–22 hits of 25–68 rounds; the lean arm hits on the right side and not on the
  left. **The mod arm has never been run.** There is **no reader** for the A, R, E, U records yet. The walls that screen
  a lane from its neighbours (`SCL_screen`) work in `resight.sqf` (`anchor2`: 0 cross-lane knowledge) and are in
  `arms.sqf` unverified.
- **Anchor for the step out**: only the run `anchor` (clock failed, 6% of lanes knew a neighbour's enemy) and the small
  clean run `shift`. Indicative: step-outs fire in nearly all cells, first round 1.2–1.7 s on the right, slower and
  more variable on the left. Needs a clean sweep like `anchor2` with `SC_methods=["step"]`.
- **Catchment** (from how far a seating step fetches him onto the anchor): not measured as such. The recogniser offers
  from 3 m (`SCC_reach`); the tool's panel in 4 says how exactly a step of 0.2–1.5 m ends.
- **The follower in formation after a step**: `guards.sqf` now has a case `followerFree` and writes `F` rows (his
  orders by phase, his distance from `formationPosition` before and after). **Written, never run**, and `read.py guards`
  ignores `F` rows. In the two runs made he read `STOP` although `doFollow` was given 1.5 s after he joined.
- **Standing lean with the fix step ends turned** by up to 21° (`lean3`, column "turned deg worst"); kneeling ends 0°.
  The tool's "face" state after a diagonal fix step does not finish in these lanes. Not looked into.
- **Standing left lean, first round 4.7 s** (10): a trace of his animation and aim in one such lane is the next thing to
  look at. `resight.sqf` writes no `P` trace.
- **Mission to watch: not begun.** Notes: the harness mission (`tools/test_harness/bcombat_test.VR/mission.sqm`) is the
  template for a hand-written `mission.sqm` with one playable unit; the scenes can be loaded from `init.sqf` as `run.py`
  packs them (`sc_tool.sqf`, `sc_corner.sqf`). It must show the engine's interval on that machine (4 and 1 depend on
  it) and the error of each step.
- **Method to build: not written.** Notes in (d) and (e).
- `step_owner_nearf` has run and is unread; see (f).

### (c) Tried and given up, or failed, and why

- **Stopping a stride**: only `playMoveNow` of the stop state, at eleven timings (survey arms `anim`, `min`,
  0.05–1.0 s). It always runs on by one engine interval, sometimes two; the tool allows for it. Other ways were not
  tried (3).
- **A stride ended by time** instead of by position: ends within a jump at best; replaced by the stop by position.
- **Tactical pace and run as a step**: jumps of 0.36–0.79 m; not usable under 1.5 m.
- **Lean exits**: action, `playMoveNow` of the stop, and the stop state directly. All leave the same residue (8). The
  fix that works is a tool step back.
- **A lean nearer than 1.2 m to the face**: the body does not move (9). Not a matter of the exit or the side.
- **Holding him at the corner in RED**: `enableAttack false`, a leader, and both: `ATTACK` still replaces `STOP` (12).
  Not tried: `disableAI "AUTOCOMBAT"` or `"TARGET"`, a hold-fire mode, re-issuing `doStop`.
- **Aids to seeing the enemy again** (`SC_aids` in `resight.sqf`: target, watch, reveal gated on his own clear eye line,
  told, suppress, forget): written, only "none" was run.
- **The exposure observer at 88 rays every frame**: overloaded the server (20 fps, mission clock at 0.62–0.9 of wall
  time). Now 63 rays every 0.4 s and 24–48 lanes a wave.
- **Lanes 300 m apart without screens**: 20 of 307 soldiers knew another lane's enemy. Screens fixed it.
- **2× speed**: works for the clock, not used because of the shared machine.
- Records over about 1 kB are cut in the RPT: long records are written in rows (`SC_rows`).

### (d) Engine facts and how each was confirmed; hunches not written elsewhere

Confirmed by probe on 2.22 (commands above):

- The engine moves an AI soldier every 0.2 s, or 0.1 s within about 100 m of a client's unit (1).
- One `playMoveNow` of a stride plays one cycle; a stop asked before the stride shows cancels it (2, 3).
- A script-played stride ignores `disableAI "ANIM"`, `"MOVE"`, `"PATH"`, `"ALL"`, `forceSpeed 0`, captivity and broken
  legs, and passes through walls, objects and men (6).
- He does not fire during a script-played stride with `MOVE` off (7, at 2× only).
- The lean transition shifts his place (0.21–0.54 m) and leaves a residue on every exit (8); within about 1.2 m of a
  wall face ahead the shift does not happen (9).
- In RED an engine `ATTACK` replaces `STOP`; in YELLOW it does not (12).
- Ray normals are true to 0–3° on houses, walls, containers and VR blocks and 20–75° off on rocks (13).
- After `doFollow` given in mid step, `currentCommand` reads `JOIN` (6).

From the unpacked configs (scratch directory, not the repository): the animation states and their speeds are in
`anims_f.pbo`, `config\sdr\config.bin`, not in `characters_f.pbo` as the brief has it. `anims.py` parses the
derapified file.

Not confirmed: the interval in SP and on a hosted server; why the wall blocks the lean; whether a hosted player sees
the step as the HC does; the cost of `SCC_find` in milliseconds.

Hunches:

- The standing left lean probably shows his head before his muzzle clears the edge, and Arma waits. If so the anchor
  for it must lie nearer the edge than he can be hidden, and standing left should be a step, not a lean.
- A step out exposes four times the body of a lean and drew about five times the hits under return fire (11). The
  routine should lean where the anchor allows (1.2 m from the face) and step only where a lean cannot see.
- Because the lean needs 1.2 m and the mod's cover spots lie nearer walls, the seating step onto a routine's own anchor
  is not an extra: without it the lean variant cannot work at most real corners.
- For the method: the routine belongs under the cover hold as its owner (the hold keeps `STOP`; the routine gives way
  to anything that ends the hold), must refuse in RED while `ATTACK` is on him or the hold must settle that first, must
  reserve the anchor and the place out (two men at one corner would step through each other, 6), and should write one
  funnel record a turn: recognised, offered, begun, out, fired, back, why it ended. To accept it in fights: turns begun
  and finished a hold, rounds and hits a turn against the hold without it, hits taken while out, time to be back after
  "stop now" (measured here: 0.6–0.8 s from mid step, 0.5–0.9 s from a lean), and that he ends at the anchor.
- What lanes cannot show: the interval in SP and hosted play, a moving or flanking enemy, squads, real houses with
  doors and clutter at the place out, and whether it looks right.

### (e) Next steps, in order

1. Set `SCC_standoff` to 1.2 m for the lean (keep 0.8 m for the step), `SCC_inside` 0.35–0.4 m; rerun `detect.sqf` and
   check the crate and jog lanes still refuse.
2. A clean step-out anchor sweep (`resight.sqf`, `SC_methods=["step"]`, anchors as in `anchor2`), and retake 11 at
   1.2 m from the face.
3. Trace one standing left lean lane to settle the 4.7 s; decide lean or step for that case.
4. Write the `arms` reader (rounds, hits, first round and hit, shown cell-seconds, hits taken, turns begun and done,
   funnel, end distance). Run `arms.sqf` at 1× with a kept clock: `--plain` (plain, lean, step) and with the mod
   (`SC_arms=["mod"]`, `SC_lean=false` and `true`), quiet and firing, seen and told, corner and wall, both mirrors;
   one RED variant to show the walk-off; the crate and jog lanes through the routine (offer refused).
5. Catchment: seating from start places 0.5–2.2 m off, error at the anchor; ten turns of each variant for the drift.
6. Retake the fire lanes at 1× at 30 and 60 fps. Run the follower case. Fix the standing fix-step turn.
7. Other ways of stopping (3) and a loop to time `SCC_find`.
8. The mission to watch, then the method to build, then this report in full and its row in the index.

### (f) Runs stopped, results unread, where the records lie

- Stopped: the batch that would have run `step_owner_farf` (HC owner far), `step_turnsf` (five there-and-back turns)
  and `step_arms` (machine gunner and AT rifleman to marks). None of the three was started. Commands:
  `run.py step.sqf 1 --fps 60 --plain --client owner --set 'SC_reps=2;SC_origin=[2000,2000,0];'`,
  `run.py step.sqf 1 --fps 60 --plain --set 'SC_turns=5;SC_dists=[0.3,0.6,1.0];SC_bearings=[-90,90,180];'`,
  `run.py step.sqf 1 --fps 60 --plain --set 'SC_reps=2;SC_classes=["B_soldier_AR_F","B_soldier_LAT_F"];
  SC_stances=["kneel","stand"];SC_dists=[0.3,0.6,1.0,1.5];SC_bearings=[-90,90,180];'`.
- Unread: `step_owner_nearf` (finished, HC owner near, after the tool's last fixes). The earlier `step_owner_near`,
  `step_owner_far` and `step_turns` are from before those fixes.
- Raw records: `.hemttout/sc/` in the worktree of this branch, untracked, 14 MB: one directory of RPT files and one
  `.log` a run, named as in the commands above, and `discarded/` with the three drag-pose missions. They are not in
  the repository; every table above can be made again from its command.
