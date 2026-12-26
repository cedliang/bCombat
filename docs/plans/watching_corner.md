# The watching corner

[Fighting from a corner](corner_routine.md) · [corners against the other enemies he knows of](corner_known_enemies.md) · [a holder without a view](blind_hold_return.md) · 26 December 2026 · Base `21d16ae1` · Work `watching_corner`

**State: the first playable step is built and measured in the towns, not played.** Behind **Dev: Body** (`bcombat_dev_body`).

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
- **Measured with the look built:** somebody shows in about one look in four ([result](#result-in-the-towns)).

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

### As built

[`corner_watch.sqf`](../../addons/main/lib/corner_watch.sqf), with small hooks in [`corner.sqf`](../../addons/main/lib/corner.sqf). Where the text below differs, this holds.

- **A point in the lane takes the enemy's place.** 21 m down the lane. The corner is then looked for against that point by the routine's own search, so his spot, the way out, the lean and his cover are those of a fighting corner. He must be covered from the place of the sighting too.
- **Asked** when a sweep was refused for the line or placed nobody. The two latest sightings under 30 s old, each once a hold unless that enemy has moved some 5 m. Up to three lanes for each. One search a frame, 1.5 ms, as long as the routine's own.
- **"Not seen from behind the edge" is asked of the new corner,** not of the one towards the sighting as the count did. On the open side the two lie apart, and the count refused lanes that serve.
- **A look is worth two thirds of a turn** (`bcombat_corner_look_worth`), so ten points as below where a turn has fifteen, and loses a twelfth of that at 30 s.
- **Two empty looks, then he looks for another corner** and his hold is judged as before. A look that got him hit or suppressed with nobody seen counts as empty. Another enemy, or one who has moved 10 m, starts the count again.
- **He sees an enemy** when Arma dates a sight of his own later than the word to come out *and* the line of his eye to that place is open. The date alone is not enough: beyond 50 m Arma goes on dating an old sight behind a wall. Then he has the ordinary turn, 3.5 s to the first round, which covers the second between sight and knowledge. No longer look is needed.
- **If the line to that man closes** the corner is the lane's again. If an enemy he can place comes into its view it becomes a fighting corner without a look.
- **A friend within 15 m in the lane** bars it whatever the setting for line-of-fire safety says. An enemy he can place more than 30° off the lane who would see him outside bars it too.
- **A player's soldier** looks away from no target his player gave him.

### States

`"look"` is the one state added. The record gets `"kind"`, `"fight"` or `"watch"`, and the lane's bearing.

| State | Entered when | What the body does | Left when |
| --- | --- | --- | --- |
| `ask`, changed | The hold begins, and again as today | Nothing | A fighting corner is found: `watch`, kind `"fight"`. None is, and one of his two latest cues gives a lane: `watch`, kind `"watch"` |
| `watch`, unchanged | He knows a corner | Nothing. Every other comparison goes on | A turn there wins the comparison: `wait` |
| `wait`, `seat`, unchanged | | Kneels, steps to the spot, faces the lane | As today |
| `hold`, changed | Seated, or back from a turn | Kneels hidden, fire held | A look wins against waiting: `out`. None would win any more: `watch`, so that going back to his duty is weighed again. Today three empty turns end the routine |
| `out`, unchanged | | Leans or steps out | Out: `fire` or, kind `"watch"`, `look` |
| **`look`, new** | Out, kind `"watch"` | Stays, faces the lane, may fire | He sees an enemy or fires: `fire`. Four seconds are over, a round near him, a hit, a friend in the lane: `back` |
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
| 2. The lane | `corner_watch.sqf`, after a sweep that failed for the line | Done. 1.5 ms, not under 1 |
| 3. The look | `corner_watch.sqf` | Done, `test_corner_watch` |
| 4. The comparison | `corner_choice` | Done, W6 of the test |
| 5. Playable | | The maintainer plays it in a town with the overlay. The town measure is [done](#result-in-the-towns), the play is open |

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

`test_corner_watch` in VR, a second house before the place of the sighting: two looks at most and he is given back, also for an enemy who died unseen (W1). A man who steps into the lane is seen, becomes the corner's enemy in the same turn and is fired at, the one he remembers and one he knew nothing of (W2). No look at a blank wall, for a sighting 40 s old, past a friend, in view of an enemy aside (W3). Not the lane a squadmate has (W4). An order, hold fire and a `PATH` lock end it in the look (W5). Its worth (W6). Off, nobody looks (W7). Arma's stale sight is no sight (W8). W3 and W8 were seen to fail without their guards.

Not written: a change of machine during a look in `test_hc_corner`, and a leader who moves on. Both go through the same checks as in a turn.

### Benchmark and what counts as harm

Not built: the towns were measured instead. Written before any run. `bench_corner` gets two scenes, 24 lanes each with the switch on and off, 30 and 60 frames:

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

### Result in the towns

`town_looks.py`, twelve pairs, `master` `8bdf1fbf` against this branch, **Dev: Body** on in both. The branch was run twice. In the first run ten of 34 looks were taken for a sight in their first moment and brought no round. Arma still dated an old sight of his. That was repaired, and the second run is the build as it stands. `master` has one run, beside the first, so frames a second compare only there (−0.4 ± 0.9).

| Twelve fights | `master` | First build | As it stands |
| --- | ---: | ---: | ---: |
| Corners offered, seated at | 40, 18 | 111, 51 | 95, 55 |
| – of these lanes | | 60, 32 | 53, 34 |
| Looks that got out | 0 | 34 | 29, nought to eight a fight |
| – showed him somebody or he fired | | at most 21, false ones among them | 7 (24%) |
| – and a round followed in that turn | | 8 | 3 |
| Fighting turns, fired | 18, 6 | 32, 11 | 43, 11 |
| Corner states, share of contact | 0.53% | 1.45% | 1.71% |
| – out of cover | 0.20% | 0.72% | 0.79% |
| Looks and 5 s after: seconds, hits, deaths | | 381, 3, 1 | 352, 0, 0 |
| Same men, rest of their holds | | 487, 0, 0 | 651, 0, 0 |

Of the seven, five were men he saw, 63 to 129 m off, two of them more than 30° off the lane. Four were in nobody's memory in his squad. In the other two he fired and no enemy could be named.

| Per fight, 95% over 12 pairs | `master` | First build | As it stands | Largest difference in one pair, as it stands |
| --- | ---: | ---: | ---: | --- |
| Attackers alive | 0.859 | −0.005 ± 0.048 | −0.018 ± 0.100 | −0.46, a fight with two looks |
| Defenders alive | 0.704 | +0.064 ± 0.081 | +0.049 ± 0.085 | +0.38 |
| Ground gained, m | 53.6 | −8.9 ± 9.2 | −4.3 ± 6.2 | −24.4 |
| Sustained stops | 0.294 | +0.015 ± 0.019 | −0.010 ± 0.035 | +0.11 |
| Hits | 54.6 | −5.9 ± 8.1 | −0.9 ± 7.5 | −21, +20 |

**No line of harm was crossed.** The nearest is ground in the first build, 8.9 m of the 12 allowed. **What this can show:** a look happens two or three times a fight, about one in four shows somebody, and it does not draw many hits. **What it cannot:** whether three hits in twelve minutes of looking are more than chance, whether it saves or costs men, or whether 5 m of ground are lost.

**Offered corners nobody sat down at,** on `master` with the switch on: 22 of 40. No one cause. 16 never chose to go: he was firing, busy with another task, barred, or his hold ended first. Six chose to go and lost it before the seat was taken. One thing is a fault or near it: "mission stance" ended six routines in these fights, one on `master` and five in the first build, where no mission sets a stance. `bcombat_fnc_corner_judge` takes any stance but `AUTO` and `Middle` for a mission's once he has begun to step, also one under bCombat's own tag. Which of its writers did it here was not found.

**Checks.** The whole suite with the Headless Client: 142 passed, no script error. `test_corner_watch` ten times: 10 of 10. An earlier ten had 9, because the test asked that every man hits. Now it asks that each fires and half of them hit.

**Next action** — The maintainer plays it in a town with the overlay. Then: the lean, which Altis ground blocked in 9 of 38 turns to a lane, each costing a second start; and the way to the seat, 4 to 5 s from the lane to the look in holds that last ten.

### The coordinator's review and decision, 26 December 2026

Read: `lib/corner_watch.sqf`, the hooks in `lib/corner.sqf`, `lib/memory.sqf`, the init files and the command inventory. What the review looked for and found:

- **Knowledge.** A lane comes from a remembered sighting and from rays past the end of his own cover. What he fires at in a look is an enemy Arma has dated as seen since he came out, at the place Arma gives him, with an open line from his eye to that place. No enemy's object is asked for its position.
- **Commands.** None are added. A lane takes the place of an enemy in the routine, so the steps, the lean, the fire hold and the release are the routine's own. The enemy of a sighting is given to no command.
- **Permissions.** Every guard of a turn applies to a look. A look is further barred while he sees an enemy Arma gave him, while a player's target stands, with a squadmate at the same lane, a friend in it, or an enemy he can place who would see him from the side.
- **The switch.** With `bcombat_dev_body` off no lane is asked for, no memory is written and the killed handler does nothing. What remains without the switch is state that nothing reads, and one more parameter to the blind holder's offers.

**Gate.** `master` was merged into the branch and changed no file under `addons/` or `tools/`. The builder's suite on the final mod code therefore stands as the one gate: 142 of 142 with the Headless Client, `test_hc_locality` passed, no script error (log read by the coordinator). Build check and self-test were run again on the merged tip: both pass.

**Decision.** Merged into `master` behind `Dev: Body` under the standing word for dev merges. The figures say it is used and has not been shown to hurt. They cannot say that it helps: that is for play.

**Left open, in order of what play is likely to show first.**

1. The "mission stance" ending in `bcombat_fnc_corner_judge`: a repair of its own, bounded, with a test.
2. `bcombat_corner_look_worth` 0.67 and two empty looks before another corner are first guesses, not measured against other values.
3. A lean blocked by Altis ground (9 of 38 turns to a lane), and 4 to 5 s from the lane to the look.

### When the kneel changes under him

In the 36 town fights, “mission stance” occurs 46 times. Fourteen are
seven refused hops logged twice. The rest describe eight corner endings
in the state records, two in `wait`, four in `seat`, one in `out` and one
in `look`. Six also appear in the action close, the owner log and two
squad counts apiece. The records give neither the writer nor the tag.

Four further fights at `b0742847` (Sofia and Neochori, slots 1 and 3)
logged weak requests and changes in `unitPos` and the tag. From `wait`
through the return, the trace shows 11 kneels by the routine, four by
suppression and two releases by suppression. Both failures were in
Neochori, Down over a Middle tag, still crouched. In slot 1 the routine
had taken the kneel from suppression at 49.081 s.
At 52.488 s in `out`, weak AUTO cleared the Down immediately. In slot 3
suppression had asked for Middle at 43.673 s. At 45.132 s in `seat` he
read Down, then Auto at 46.285 s with the same tag. No Down request
from bCombat intervened. This looks like an engine change. Which part
of the engine and how many of the earlier eight remain unknown.

With Body on, after the movement checks, ask for the existing weak
kneel if the conflicting stance matches bCombat's tag or if its Middle
has become Down. Only an immediate readback of Middle lets him go on.
A strong order stands and the routine withdraws its weak request
beneath it. Without a tag he gives way. An external *weak* Down over
the same Middle tag is indistinguishable from the change observed.
The [resolver](corner_routine.md#the-kneel-and-the-rule-that-lays-a-holder-down)
already chooses Middle throughout these states. The checks for
suppression, the physical pose and the step stand as before.

In `test_corner_claims`, Down under the Down tag and under the Middle
tag both kept the soldier kneeling with both places reserved. Strong
Down ended the routine at once and no kneel came back beneath it.
With Body off the control still gave up both places on a tagged Down.
Passed alone and in the full suite, 142 of 142 including locality, no
script errors. The four town fights were diagnostic, before the repair.

### Played by the maintainer, 26 December 2026

`master` at `8556bae2` with Dev: Body on, in a town on Altis. **"Master feels good overall, rough edges aside."** The look seems fine. Corners are used not much more than before, "more than 1.30, I think". No order to his own squad was ignored. Men died while looking and it seemed reasonable: "they fired, and died as active participants in a gunfight, where they were contributing as well". He has seen both known rough edges: the lean that is blocked and becomes a step, and the seconds from a lane to the look. Both are being repaired on `corner_rough_edges`.

**Asked for next:** the look for information in the corner routine on a soldier's own initiative, and a look on memory: where he ducked for suppression or incoming fire and is no longer suppressed, he looks again where he remembers the enemy.

### One start to a look

Starting at `701fc6ce`. The maintainer saw two starts to one look on
Altis and too much of a short hold spent getting there. Keep the offer,
the scoring and all the orders and safety checks. Only with Body on,
test room on the covered side at the actual seat before a lean. If it
fails, let the existing comparison choose between stepping and waiting.
The step still owns its stride. Count the end of the stop animation once,
without starting its whole wait again on one last centimetre. If the pose
alone bars a turn, ask again on the next seated review.

**What took the time.** Count from each lane won (`ask` to `watch` with
kind `watch`) to its first `look`. Include a failed lean, the way back
and another start on that lane. Omit later looks and wins that never
produced a look. The saved fights give 116 wins, 52 first looks and 63
looks altogether. Slow time in the action records spans a whole turn.
For the split within it, six more fights before the change logged the
animation, step phase and position changes. These were slots 4 and 6
in all three towns. Seconds below are lower quartile / median / upper
quartile, interpolated within the sample. Columns need not add.

| State | Saved, 52 | Diagnostic, 14 | Animation | Turn | Waiting |
| --- | --- | --- | --- | --- | --- |
| watch | .02 / .02 / .04 | .02 / .02 / .30 | 0 / 0 / 0 | 0 / 0 / .02 | .02 / .02 / .02 |
| wait | .02 / .72 / 1.29 | .02 / .40 / 1.20 | 0 / .20 / .60 | 0 / 0 / .19 | .02 / .03 / .20 |
| seat | 1.54 / 1.91 / 2.45 | 1.61 / 2.52 / 3.18 | .83 / 1.40 / 2.25 | .09 / .14 / .20 | .70 / .73 / .77 |
| hold | .02 / .03 / 1.07 | .02 / .02 / .02 | 0 / 0 / 0 | 0 / 0 / 0 | .02 / .02 / .02 |
| out | .61 / 1.34 / 1.91 | .61 / 1.65 / 1.78 | .40 / 1.00 / 1.15 | 0 / .02 / .04 | .21 / .57 / .70 |
| back and fix | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |
| All | 3.67 / 4.56 / 6.16 | 3.57 / 4.37 / 5.56 | 2.05 / 2.50 / 3.55 | .17 / .28 / .55 | 1.25 / 1.49 / 1.78 |

The last three columns are the diagnostic fights only. A visible stride,
lean transition or change of stance counts as animation. A turn in place
or the step's turn to a heading counts as turning. The rest includes
guards, the time until a requested stride shows and the wait for the
last movement to reach the soldier's feet. The split estimates what
occupies him. A walking animation can play without advancing. In the
saved seats he moved at least 0.5 m/s for a median 1.00 s and was slower
for 0.91 s. The once-a-frame search precedes the win. The long watch
in the diagnostic fights (4.09 s) waited on suppressive fire and firing.

**The stop.** In 21 of 23 position updates after the stop showed on
the way to a first look, his feet moved 1.3–1.8 cm. The other two moved
about 15 cm. Waiting for that update matters. The small movement then
restarted the entire wait, making the median settle 0.51 s per seat.
Keep 1.3 movement intervals plus 0.04 s from the stop, and at least
0.04 s from the last movement. Only on the walk to the seat and the
step out, allow one shift up to a tenth of a normal jump, at most 2 cm.
Anything larger or repeated restarts the wait. Keep the frame-by-frame
checks, fire hold and turn rates.

**The pose.** In Neochori, slot 6, soldier 21 came back from a blocked
lean and was still kneeling down at 109.23 s. He was ready at 109.36 s.
His next review was due at 109.43 s but `turnAt` barred him until
109.73 s. He stepped at 109.85 s. If the pose alone bars a turn, the
next review in 0.2 s now checks it again, without the extra half-second
delay. No change to waiting on threats, a sighting, a friend, suppression
or the common comparison. In VR use the empty lanes, already kneeling,
and the saved median of 4.56 s. Check both clocks with the observed
movements.

**The blocked lean.** Ten of 76 turns to a lane. Among the 38 leans
that was five of 22 left and five of 16 right.
Four were within 2 m of the same coil in Neochori, three by one man.
At the nearest quiet replay positions the median slope was 1.8° both
on blocked leans and on the rest. Those samples are rounded to 0.1 m
and can already show him leaning. They cannot settle his clearance.
Nine blocked starts that reached a first look took 7.03 s at the median,
against 4.27 s by lean and 4.31 s by step without the restart.

Two failures in the diagnostic fights gave the exact places. Both
finished the lean animation with zero movement, against about 22 cm
right or 27 cm left when clear. At the coil (a right look) the planned
spot passed the 1.20 m check with 1.29 m. At a slanting wall (a left
fighting turn) it passed with 1.24 m. A metre up and 22 cm towards the
covered side from his actual feet, straight ahead and 30° towards
cover, the nearer hits were 1.16 and 1.14 m. Check these too. Within
the [observed reach of a slanting face](corner_routine.md#an-engine-fact-on-the-lean)
of 1.6 m, also distrust a face that comes more than 2 cm closer on the
inward ray from both his middle and his shoulder. Keep the original
fan from the anchor, the check for men and the test of actual movement.

On the recorded rays these extra checks would have caught both failures
and refused one of twelve other leans. On a rough reconstruction from
the saved positions they would have caught five of ten blocked lane
leans and refused three that worked. The latter count is sensitive
to where the replay sampled him. No class of object or slope rules a
lean out by itself.

#### After the change

Same three towns and both orientations, slots 4 and 6 again. The six
before and six after used Body on, the same observer during play and
the same 150 s window. The addon digests begin `b4bf23835264` and
`e543292e8eaa`. All twelve fights completed. The saved builds are
earlier ones. The first had the old sight error described above.

| Fights | Blocked / turns to a lane | Of which tried a lean | Looks out | First looks / wins | Seconds to first look, middle half and median |
| --- | ---: | ---: | ---: | ---: | ---: |
| Saved first 12 | 1/38 (2.6%) | 20 | 34 | 29/61 | 3.53 / 4.56 / 5.73 |
| Saved second 12 | 9/38 (23.7%) | 18 | 29 | 23/55 | 3.76 / 4.56 / 6.31 |
| Saved together | 10/76 (13.2%) | 38 | 63 | 52/116 | 3.67 / 4.56 / 6.16 |
| Before 6 | 1/17 (5.9%) | 7 | 16 | 14/32 | 3.57 / 4.37 / 5.56 |
| After 6 | 1/25 (4.0%) | 10 | 23 | 18/32 | 3.17 / 4.19 / 5.33 |

**The step gave back about 0.20 s per stop.** The median wait
from the stop showing to turning in place fell from 0.51 to 0.31 s
both on the walk to the seat and on a step out. The return is unchanged.
From win to first look the difference in medians was 0.18 s. Different
walks, different men and long waits for permission still matter. Mean
server rates were 60 and 55 frames a second. Both long waits on the
repaired build count. At 14.77 s in Neochori, 11.66 s went on `watch`
with the reason “not permitted”. At 12.70 s in Sofia the soldier
fought an enemy, came back under suppression and later looked down
the lane.

**One blocked lane lean in each six.** Three first steps on the repaired
build came from seats that offered a lean and showed too little room at
the shoulder in the trace. All three reached a look. At the coil in
Neochori, soldier 0 stepped first and looked. Soldier 17 at the same
coil had a man in the way of his first step. A later left lean passed
both checks and failed at 114.33 s. His hold ended before another try.
No first look in these six followed a blocked lean. Two right leans against
actual enemies were blocked in Kavala. These small counts and the
spread between the saved runs leave the size of the gain in doubt.

**Fixture.** In `test_corner_watch` a second face set 1.25 m off the
chosen spot at 30° leaves the original check clear. Body on sends the
soldier out by step first. Body off still allows a lean there and gives
the whole wait again on the small shift. The timing check first passed
eight of ten missions. One observer missed the brief `watch` although
the soldier looked twice. The other empty lane took 4.75 s once.
The revised check dates the win by the presence of the lane point from
that frame. It compares the two lanes' median with 4.56 s and requires
each below the saved upper quartile of 6.16 s. Only the fixture changed.
It passed ten of ten, the twenty first looks taking 2.52–4.05 s.
The build and self-tests passed. The full suite passed 142 of 142
including locality, with no script errors and no skips.

**The coordinator's reading, 26 December 2026.** Both repairs are small and each asks for `bcombat_dev_body` first. The gain is modest and honestly so: a blocked lean in 1 of 25 lane turns against 10 of 76 before, on few cases; the median time to a look 4.19 s against 4.56 s. Most of those four seconds are the body's own: about 1.9 s to the seat, 1.3 s out and 0.7 s to kneel. They are not to be had from timers, and a shorter way to the look would be a change of what he does (a look from where he sits, a seat nearer the edge), not of how fast. Gate: the builder's suite on the final code, 142 of 142 with the Headless Client and no script error (log read); `master` has changed nothing under `addons/` or `tools/` since the branch was cut. Merged behind `Dev: Body` under the standing word. The extraction of the settling wait into `bcombat_fnc_step_rested` and its one exception are in one commit, since they are a few lines of one hunk.
