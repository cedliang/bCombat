# The watching corner

[Fighting from a corner](corner_routine.md) · [corners against the other enemies he knows of](corner_known_enemies.md) · [a holder without a view](blind_hold_return.md) · 26 December 2026 · Base `21d16ae1` · Work `watching_corner`

**State: probes, memory, two repairs and the count on Altis done, the routine not begun.** Behind **Dev: Body** (`bcombat_dev_body`).

## Decision and scope

In the Altis village a soldier who takes cover has its end within 2.5 m in 56% of the cases, and in 84% another house stands before the place where he takes his enemy to be. The corner routine wants a clear line from past the edge to that place, so it seats almost nobody there. The outcome wanted: he uses the corner all the same, to see who comes. He kneels inside the edge, comes out by a lean or a step towards where an enemy was last seen or would appear, goes back, and when he sees one fights him with the routine as it is.

Decided by the maintainer: such a corner may be taken. He watches towards what he saw himself, what a man of his own squad saw, and the line of fire he took, and never without a cue. A sighting is a place for 30 s and a direction for three minutes. He is not assigned a lane, and nobody predicts where the enemy walks.

Unchanged: the fighting corner, how long a hold lasts, where he takes cover, who may hold, how the corner is recognised on real ground. Others work on the last three.

## Evidence before implementation

Figures and method: [what a soldier sees who only looks](../research/probes/watching_corner/README.md).

- **Confirmed: he sees whom he did not know of.** At 30 m in every look of 2 to 4 s, by lean or step. At 75 m a man who crosses in 94 of 96, one who stands still in 36 of 96. Knowledge, and with it the first round, comes 0.9 s after the sight at 30 m and 1.7 s at 75 m.
- **Confirmed: his body stays on the lane, his weapon does not.** With an enemy known behind a wall the weapon goes to that enemy, up to 30° from the body. A man who appears in the lane is seen and fired at all the same, as long as the known enemy lies within 30° of the lane to either side. At 45° on the closed side the lean fails, at 90° everything does.
- **Confirmed: `doWatch` gives nothing more** than facing him that way.
- **Confirmed: Arma tells the squad of every death within two seconds,** seen or not. Its lists and `alive` are no evidence of what he knows.
- **Confirmed earlier:** Arma's place for a man out of sight runs on, 31 to 45 m off in nine seconds ([knowledge](../research/engine_knowledge.md)). Beyond 50 m it tests sight again only after some time or movement ([sight test](../research/sight_retest.md)).
- **Counted: how often there is a lane in Altis towns** ([twelve fights](../research/probes/watching_corner/README.md#how-often-is-there-a-lane-in-an-altis-town)). A hold refused for its line has one in 32% of its seconds, 65% where an end is in reach. A man in close cover without a hold has one in 17%. Both together with the holds that place nobody are 2.4% of contact time, five times what turns take today.
- **Not known:** how often somebody shows in such a lane while he looks.

**So watching down a lane is built, not only the look past a near screen.** With one limit from the probes: the lane lies within 30° of the cue. A wider street is not watched from here, since Arma would look elsewhere.

## The memory

Built: [`memory.sqf`](../../addons/main/lib/memory.sqf), test `test_sight_memory`. Off, nothing is stored.

| Question | Answer |
| --- | --- |
| What | For each enemy the place as it was when he was seen, the mission time, who saw him, the side he was taken for. Eight enemies, the latest |
| Where written | Where the mod confirms a sighting anyway: `bcombat_fnc_position_observe` and `bcombat_fnc_observe_focus`. No loop of its own. Soldiers of a player's squad are included |
| Whose | One entry on the soldier, the same on his squad. He keeps his own when he changes squads, the squad keeps it when he falls |
| How read | `bcombat_fnc_memory_known [soldier, from]`: enemy, age, bearing, place, who saw him, the latest first. The place is empty from 30 s on, so a reader cannot aim at an old one |
| Forgotten | After 180 s. An old one within 25 m of `from` is left out: he could be on any side by then. Also with `forgetTarget`, `ignoreTarget`, a captive, a changed alliance or a deleted man |
| A death | Known if a man of the squad had the spot in view when it happened. Else he goes on remembering the place, and a look there shows nobody |
| Another machine | Nothing goes along. The squad's next sighting there starts it again |

**What it misses.** The mod confirms sightings of the enemy a soldier is given or fires at, not of all he sees. In two fights of 16 against 16, 61 to 69% of what men saw at a moment was in their squad's memory from the last 5 s, and 76 to 79% from the last 30 s. For a direction to watch that is enough. **Cost:** 0.06 ms a sighting, about five a second in those fights, 0.14 ms to read eight enemies, 0.1 ms a death.

## Proposed change

### Towards what

He asks in this order and takes the first answer that gives a corner.

1. **A place he can see from past the edge,** as today. That is the fighting corner, and nothing below is asked.
2. **The latest sighting he remembers,** his own or his squad's, whose place is screened, or which is only a direction by now.
3. **The line of the fire he took,** from `bcombat_fnc_get_fire_bearing` with its error. Not in the first step.

For 2 and 3 the corner is found as today, with the bearing of the cue in place of the enemy's direction. `bcombat_fnc_corner_covered` and the edge finding look 3 m far and need no change. Only the line to the enemy is replaced by a lane:

- From past the edge, at a kneeling eye, one ray a step of 5°, from the cue's bearing outwards to 30°, the open side first.
- **The lane is the first that is open for 20 m** over the ground as it runs, and that he does not see from behind his edge. The least angle wins, not the longest street.
- A near screen needs no rule of its own. One within 8 m of the remembered place stood there in 8 of 6,096 seconds counted, each with an open lane as well.
- No lane, no corner. He never watches a wall.

### States

`"look"` is the one state added. The record gets `"kind"`, `"fight"` or `"watch"`, and the lane's bearing.

| State | Entered when | What the body does | Left when |
| --- | --- | --- | --- |
| `ask`, changed | The hold begins, and again as today | Nothing | A fighting corner is found: `watch`, kind `"fight"`. None is, and one of his two latest cues gives a lane: `watch`, kind `"watch"` |
| `watch`, unchanged | He knows a corner | Nothing. Every other comparison goes on | A turn there wins the comparison: `wait` |
| `wait`, `seat`, unchanged | | Kneels, steps to the spot, faces the lane | As today |
| `hold`, changed | Seated, or back from a turn | Kneels hidden, fire held | A look wins against waiting: `out`. None would win any more: `watch`, so that going back to his duty is weighed again. Today three empty turns end the routine |
| `out`, unchanged | | Leans or steps out | Out: `fire` or, kind `"watch"`, `look` |
| **`look`, new** | Out, kind `"watch"` | Stays, faces the lane, may fire | He sees an enemy or fires: `fire`. Four seconds are over, a round near him, a hit, a friend in the lane: `back`. Up to 2.5 s more while he has a sight that Arma has not yet made knowledge |
| `fire`, unchanged | Out, kind `"fight"`, or from `look` | Arma aims and fires | As today |
| `back`, `fix`, unchanged | | Goes back and to the spot | As today. An empty look counts as an empty turn |
| `away`, unchanged | Another task has him | | As today |

### A look against waiting

The comparison stays that of `bcombat_fnc_corner_choice`, with a worth of its own for a look:

`look = 10 × (1 − age / 360) × share − 3 − 0.2 × cells − 2 × empty + 0.55 × recover`, against `wait = 2 + recover`.

| Case | Result |
| --- | --- |
| Calm, sighting just now | Goes. After an empty look once more, then no longer |
| Calm, sighting two minutes old | One look, if a lean shows the lane. A step is not worth it |
| Suppressed at about 25 or more, bold 35, cautious 18 | None |
| A newer sighting by anybody of his squad | The count of empty looks begins again |

- **The lean comes first wherever it shows the lane.** The step is for a lane it does not show and for the look after an empty lean. He never stands.
- Between looks he rests as between turns, longer after an empty one. There is no timer: nothing new, no look.
- **The look on a squadmate's report becomes a turn of this** for whoever knows a corner: the report is a cue, a place in view gives the fighting corner, a screened one the watching corner. The look over a low top stays with the [blind hold](blind_hold_return.md).
- To a holder without a view it is offered as today through `bcombat_blind_offers`. There the score must leave out what is left of his suppression once "recover" is set to nought ([repaired](#two-faults-claimed-in-v130)).

### When he sees someone

In `look` the squad's list is asked five times a second for a hostile man on foot with a sight of his own newer than the word to come out. Arma lists him the moment he sees him, a second or more before it lets him fire. Then in place, without a new task or an order: the kind becomes `"fight"`, the corner is for that enemy, the sighting goes into the memory, and `fire` begins with its full window. Afterwards the routine asks what it asks today: a line from past the edge to him, and it is a fighting corner; none, and it watches again with a fresh cue. An enemy within 10 m, or one who sees him behind his edge, ends the routine and leaves him to the fire task.

### Guards

Orders, locks, stance, hold fire, a leader who moves on, detail range and the mission's area end it by `bcombat_fnc_corner_judge` in the same frame, as they do now. Added for a watch:

- No friend within 15 m in the lane, and none of his squad already watching it: seated or out within 10 m, on the same side, less than 20° apart. He sees that man and chooses otherwise. Both ends of one house stay free.
- No other enemy he knows of may see the spot, or him outside it (`bcombat_fnc_corner_opens` at both places).
- The hold is not made longer. An old memory keeps no threat alive.
- The memory gives a bearing. Nothing here may pass its enemy to a command.

No command is added, so the ownership entry of the routine holds.

## What the count says

- **It is worth a look, not a large change.** 110 of 466 holds had a lane while they were refused for the line, 79 of them for 6 s more: six or seven holds in a fight of 48. Close cover without a hold has as many lane seconds again, 1.14% of contact against 1.19%, and they count only once a hold begins there.
- **The first 30 s are nearly all of it.** In holds refused for the line 86% of the lane seconds come from a sighting under 30 s old, in close cover 75%. A hold given up lasts 10 s at the median, and in 87% the squad's last sighting is then under 30 s old. A longer memory begins to matter when holds get longer, and then the direction is there already.
- **The search can be small.** Two latest sightings find 94% of the lanes of refused holds, and 15° to either side 91%. The 30° stay as the limit, asked last.
- **Two men on one lane are rare,** 5% of the seconds. The guard is one comparison and no reason for more.

## The first playable step

**In:** a hold that is refused a fighting corner for its line, or places nobody, and remembers a sighting. Its two latest cues, the lane, the state `look`, its score, the hand-over, the guards. A man in close cover comes in by himself once a hold begins where he stands. For soldiers led by an AI, and by a player once the hold admits them.

**Out:** the line of fire as a cue, looks over a low top, longer holds, a wider lane, any search for a corner further off, anything tuned for sightings older than 30 s.

| Step | Where | Check |
| --- | --- | --- |
| 1. Count without acting | [`town_lanes.sqf`](../research/probes/watching_corner/town_lanes.sqf) | Done, above. Whether it is enough is the coordinator's decision |
| 2. The lane | `corner.sqf`, after a sweep that failed for the line | Agrees with the count's lane on a VR house and screen. Under 1 ms, one search a frame |
| 3. The look | `corner.sqf` | `test_corner_watch`, below |
| 4. The comparison | `corner_choice`, `corner_blind_offer` | The four cases of the table, as numbers |
| 5. Playable | | The maintainer plays it in a town with the overlay. The town count once more: looks, whom they show, hits taken in them |

### The measure in the towns

Written before the first fight. Twelve fights an arm in Sofia, Neochori and Kavala, slots 1, 3, 4 and 6 of the [town count](../research/probes/town_corners/README.md), paired by town and slot: `master` against this branch, **Dev: Body** on in both. [`town_looks.py`](../research/probes/watching_corner/town_looks.py).

| Asked | Harm |
| --- | --- |
| Hits of the men who look, from the word out until 5 s after they are back, against the same men's rate in the rest of their holds | More than twice that rate, and at least 5 hits more than it would give |
| Fighting turns that fire, a fight | Fewer than half of `master`'s: looks take the corner's place |
| Attackers alive | Down by more than 0.16, with a 95% interval that leaves out nought |
| Ground gained, sustained stops | Down by more than 12 m, up by more than 0.025, with such an interval |
| Frames a second | Down by more than 2 |

Not harm but the end of the idea: fewer than one look in ten shows him anybody. Twelve pairs can show how often it happens and a large difference in hits taken while looking. In twelve earlier fights of one arm attackers alive varied by 0.17 and ground by 13 m from fight to fight, so a change under 0.1 or 8 m will not be seen, nor will a few deaths.

### Tests

`test_corner_watch` in VR: a second house screens the place, he is seated, looks out down the street and returns; nobody comes, at most two looks and he is given back; a man steps into the street and is seen, fired at and becomes the corner's enemy; a newer report wakes him; blank wall ahead, no corner; two men behind one house take its two ends, a third nothing; a friend in the lane; hold fire, `doMove`, `PATH` off and a moving leader each end it in the look; off, no search and no look. `test_hc_corner` gets a change of machine during a look.

### Benchmark and what counts as harm

Written before any run. `bench_corner` gets two scenes, 24 lanes each with the switch on and off, 30 and 60 frames:

- `corner_watch`: a house 18 m ahead screens the enemy, who was seen for a moment before. After 12 to 25 s he steps into the street and fires back.
- `corner_watch_empty`: the same, and nobody comes. A second enemy he was not told of looks at the corner from the side in half the lanes.

| Question | Gain | Harm |
| --- | --- | --- |
| `corner_watch` | In 8 of 24 lanes more he hits the man who comes | He is hit in 5 lanes more, or hits less often than without |
| `corner_watch_empty` | None is expected | More than three looks a lane, or hit in 5 lanes more |
| Old `corner_*` lanes | | Outside the known spread of nine lanes in 24 |
| Whole fights, 20 pairs each on broken ground and in the village, once | | Attackers alive down by more than 0.087 and 0.16, ground gained down by more than 14 m and 12 m, sustained stops up by more than 0.020 and 0.025, with an interval that leaves out nought ([floors](../workpad/shelf_control.md)) |
| Frame time | | A search above 1 ms, or more than one search a frame |

Fights in the Altis village are read for how often it happens, not for harm: no floor is known there.

### What closes the idea

- In the Altis fights fewer than one look in ten shows him anybody, and it costs hits.
- The maintainer sees men bob at empty streets, and fewer looks do not cure it.

Not a reason to close it: no gain in whole fights, where few soldiers get to it.

## Two faults claimed in v1.30

Both true, and both repaired behind the switch. Off, v1.30 stands. Each case fails without its repair.

- **`bcombat_fnc_corner_threats` dropped an enemy by the soldier's own old sighting** before the squad's fresh one could date him. Whoever had seen the enemy himself 40 s ago got no corner against a man his squadmate sees now, while a soldier who never saw him did. Now the squad's date stands in when his own is 30 s old or more. `test_corner_others`, E7.
- **`bcombat_fnc_corner_blind_offer` exported a score with 0.55 of what his suppression pays,** while `bcombat_fnc_blind_offer` sets "recover" to nought for a man calm enough to go back. The corner was up to 5.5 points too high against "resume". Now that share is taken off for him, and stays where "recover" stands beside it. `test_corner_others`, E8.

## Where this leaves the filed designs

The filed [build plan of the watching corner](../workpad/proposals/README.md) is followed in the edge finding, the two latest cues, the hand-over in place, no `doWatch`, and the two probes first. Otherwise:

| Filed | Here | Why |
| --- | --- | --- |
| Lane within ±45° | ±30° | The lean sees nobody at 45° on the closed side |
| States `peek`, `post`, `retreat` | One state, `look` | `hold` and `watch` already are the two others. A retreat deeper is a second playable step, if flank hits ask for it |
| Looks of 2 to 3.5 s | 4 s, more while a sight is not yet knowledge | At 75 m a look of 2 s ended between sight and knowledge in 9 of 55 |
| Sleeping at the corner until a report comes | Given back to `watch` | While seated he weighs nothing else, his duty included |
| A 120 s sight log in `geometry.sqf` | `memory.sqf`, 180 s, one store for both designs | Decided |
| Memory copied to each man (the filed memory design) | One entry on the squad | One write, and it outlives the man who saw as well |
| Uncertainty radius, confidence, miss count, heard shots | Place for 30 s, then direction | Nobody reads them yet |
| Halt memory to 120 s | Not touched | Changes how long squads stand |
| 48 fights by coin, then 40 pairs | One set of whole fights | A count, one scene and the maintainer's eye come first |

## Results and handoff

| Work | Result |
| --- | --- |
| Whole suite on the branch with both repairs, Headless Client included | Passed, no script error |
| Lane count, twelve fights | [Tables](../research/probes/watching_corner/README.md#how-often-is-there-a-lane-in-an-altis-town) |

**Not checked:** the two repairs in whole fights. Neither has been played.

**Next action** — The coordinator decides on the figures. Then the lane and the state `look` for holds refused for their line. Nothing of the routine is written.
