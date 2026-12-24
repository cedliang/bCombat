# Where the closed prototypes failed

[Research queue](README.md) · Last updated 2026-12-24 · Reading and recounting only: no mod code, no Arma runs · Branch `claude/funnel_reread` from `cd01b80`

## Answer

**The body did not sink the movement prototypes.** Once chosen, their moves were mostly carried out: 15 of 19 bounds and 97 of 125 forward cover choices arrived, and 17 of 19 long strides got moving. They failed because the move was rarely there to choose, and because one man's move did not bring the squad along. Driving the body better does not repair either.

**The fire prototypes did fail in execution,** at the first round. The soldier chose to fire and nothing left the rifle, or his own cover stood in the line. That is a matter of the fire command and of posture, not of starting to move.

- **None of the ten should be run again because of the work on the moving start.**
- **Two deserve another run now, for other reasons:** renewing formation orders while the alarm is up, which was never closed by a result, and Look Before Lying Down on open ground, where it acted on three men in four and was judged against a mark almost as large as the whole gap.
- **One should wait for a posture change:** covering fire at a remembered place, once a soldier has a reason to rise from his cover.
- **Seven stay closed.**

The largest hole in the record is the first step. **The bound, both covering fires in their bench and the look never logged how often they were offered.** So for the bound "rarely chosen" cannot be split into "never offered" and "offered and outscored".

## Question and scope

A benchmark measures a decision and its execution together ([decision model](../decision_roadmap.md#what-the-body-can-deliver)). For each prototype or idea closed with a negative in December 2026: at which step did it fail? The steps are

1. **Offered:** the action stood in the comparison, or its conditions held.
2. **Chosen:** it won.
3. **Started:** admitted, and the first step made or first round fired.
4. **Completed:** he arrived, fired the burst or held the place.
5. **Effective:** what it changed.

**The list, made before counting:**

1. A bound along the route, `claude/advance_under_contact`
2. Cover ahead, `claude/cover_ahead`
3. Covering fire, first attempt, `claude/covering_fire`
4. Covering fire at a remembered place, `claude/covering_fire_volume`
5. Long strides under Arma's alarm, `claude/alarm_strides`
6. A follower's own bound, studied and never built, `claude/follower_bound`
7. Look Before Lying Down, `claude/contact_posture`
8. A repair of bCombat's burst at an unseen enemy, studied and never built, `claude/unseen_suppress`
9. v1.25's recovery routine put back, four measurement arms, `claude/late_stall_legacy_recovery` and `claude/late_stall_leader_resume`
10. Formation renewal while the alarm is up, control arm `5e0656f` and the arm `bridge`. It was set aside rather than closed, and is here because it is easily taken for closed

Left out: Fight From Cover and Answer Close Fire (still open), the return of the hold limit to 25 m (a parameter, not an action), and studies that proposed no new action.

## The table

**How to read a source.** *Recounted*: counted for this page from the raw logs. *Read*: taken from the report. *Inferred*: derived from other figures. Every count is of attackers and defenders together unless it says otherwise.

| Prototype | Offered | Chosen | Started | Completed | Effective | Failed at | The verdict was on |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1. Bound, 24 v 24, 10 missions | Not recorded | 19 bounds, 9 of them by attacking leaders | 19 of 19 | 15 of 19 | Read: leader 12 → 32 m ahead of his squad, squad standing 0.39 against 0.38 | Offered or chosen, then effect | The decision |
| 2. Cover ahead, 32 traced trials of 12 men | 207 of 1,715 decisions (master 185 of 1,612) | 125 of 207 (master 81 of 185) | 113 of 125 | 97 of 125 | 16.4 m along the route a completed move. The extra ones are worth about 1.2 m a man (inferred) | Offered, then effect | The decision |
| 3. Covering fire, first, 84 crossings | Not recorded | 34 of 336 settled soldiers, in 25 crossings | A round in 9 of 25 crossings | 14 rounds, 10 near an enemy | Read: none on the runner | Started, after few were recruited | Both |
| 4a. Remembered place, bench, 319 crossings | Not recorded | 366 of 1,276 settled soldiers, 334 at a remembered place | A round in 209 of 234 crossings with such a soldier (upper bound) | 2,188 rounds, 1,921 near an enemy | Read: enemy fire −12 and −13 % | Effect, narrowly | The decision |
| 4b. The same, 20 whole fights | 720 runs to cover to answer | 0 at a remembered place | 0 | 0 | None possible | Offered: his own cover in the line | Execution, from posture |
| 5. Strides under the alarm, 20 missions | 19 of 152 judged stands of attacking leaders | 19 planned | 17 of 19 moved 5 m in 10 s | 17 of 19 made 20 m in 20 s | Followers typically 5 m while he made 22 | Offered, then effect | The decision |
| 6. Follower's bound, 60 missions, not built | Broken ground: 1 of 473 quiet holds, 137 of 357 late stands. Town: 48 of 100 and 9 of 19 | Would outscore staying in 17 of 61 and 20 of 76 late stands, 30 of 48 town holds (read) | Never built | Never built | Never built | Offered | The decision |
| 7. Look Before Lying Down | Not recorded | It kept 269 of 1,728 men off the ground at 200 m with cover, 424 of 576 on open ground, 100 of 576 at 80 m | Same act as chosen | Not recorded | Read, kills a squad: +0.13 ± 0.08, +0.21 ± 0.10, and +0.34 ± 0.14 at 80 m on clean missions | Offered with cover near, effect on open ground | Both, cannot be split |
| 8. Burst at an unseen enemy, 16 missions, existing action | 969 bursts, 928 without a view | 928 | A round in 82 of 848 rifle bursts | 98 rounds in 848 bursts | Read: silent bursts held back 12 other choices in 24 missions | Started | Execution. The repair was refused for its small worth |
| 9a. Recovery, leader by `doMove`, 20 missions | Every 3 s while its conditions held | 305 orders to attacking leaders | 110 of 152 standing leaders had moved 2 m in 10 s | Not recorded | Read: leader stalls 568 → 234 s, squad standing barely | Effect on the squad, and the charter | The decision |
| 9b. Recovery, leader by `doFollow`, 20 missions | As above | 506 orders | 90 of 170 | Not recorded | Read: no gain | Started | Execution: the wrong command |
| 10. Formation renewal, control arm, 6 pairs | Not recorded | Not recorded | Not recorded | Not recorded | Read: squad standing 0.40 → 0.36 in 5 of 6 pairs | Did not fail | No verdict yet |

Source by row: 1 to 5, 8 and 9 are recounted except where the cell says otherwise. In 6 the offers are recounted by running the study's own reader over its logs again, the scores are read. In 7 the men are recounted, the effects read. In 10 everything is read.

## Prototype by prototype

### 1. A bound along the route

- **Counted from** the cover records and the observer's positions of `ab1-cfaf130d8e2b` (24 against 24, ten missions) and the request rows of `ab1-a07d734e4426` (12 against 6).
- **Chosen.** 19 in ten fights: nine by attacking leaders, seven by attacking followers, three by defenders. In the small scene 17 in 16 trials, 9 in the assault and 8 in the sustained contact. An early build, `ab1-535fe8e05343`, chose none in eight trials.
- **Started.** All 19 got a move order and gained a metre. That metre was first seen after 0.9 to 4.2 s, typically 2.3 s. The observer looks about every 1.25 s, so the true delay is shorter by up to that much.
- **Completed.** 15 were held at the place. The four others ended with "order replaced" after 2.9 to 8.7 s: three leaders and one follower. They kept walking, and gained 18 to 38 m within 20 s.
- **Effective.** The place was good: at least two of the body points screened on arrival in 17 of 19. The leader gained 15 to 30 m in ten seconds. Followers' bounds were aimed at their formation slot and some gained nothing along the route (−29, −10 and −3 m).
- **Never logged.** The offer. The code writes it at a debug level no run used, and no log holds one. The score by which a bound lost was not kept either. For the small scene only the request is logged, not the start or arrival.
- **The verdict rested on** ground gained and standing. It stands: of 36 long leader stands (the report's count, mine gives 30 by a simpler reading of who leads) six were ended by a bound.

### 2. Cover ahead

- **Counted from** the decision trace in `ab1-eec132e99dc2` and `ab1-640d235e5545`, 32 trials a side, soldiers with a route duty. "Forward" is within 45° of the route and at least 2 m along it. This is the only prototype with a full funnel.

| Reactive cover decisions | Master | Prototype |
| --- | ---: | ---: |
| Decisions | 1,612 | 1,715 |
| Any cover compared | 383 | 403 |
| Forward cover offered | 185 | 207 |
| Forward cover chosen, leaders and followers | 81 (58 and 23) | 125 (62 and 63) |
| Admitted and ordered | 76 | 113 |
| … by direct hop, `doMove`, `moveTo` | 69, 6, 1 | 85, 27, 1 |
| Arrived | 69 | 97 |
| Called off | 5 | 13 |
| Superseded or still open at the end | 2 | 3 |
| Mean gain along the route on arrival, m | 14.1 | 16.4 |
| Median time to arrive, s | 6.0 | 6.4 |

- **The choice changed as intended.** Among forward offers it won 60 % of the time against 44 %, nearly all of it from followers.
- **The first step is where it fails.** Cover of any kind was compared in 23 % of decisions and forward cover in 12 %. Pressing on without cover won 1,178 of 1,715.
- **What execution could still give is small** *(inferred)*. The prototype completed 28 more forward moves than master, shared by 384 men: about 1.2 m a man. Had all 125 chosen moves arrived, that adds another 1.2 m. The same build differed from itself by 21 m in the untraced scene.
- **A shorter run would not turn many choices.** The report found forward spots losing by a median 32 points with only 4 of 80 within 10 (read).
- **Never logged.** When the first step was made ("started" in the table means admitted and ordered), and whether the soldier was moving when he chose. 27 of 113 moves fell back to `doMove`, against 6 of 76 on master, which fits men already walking but does not prove it.
- **The verdict rested on** ground gained in eight trials a side. The funnel supports it better than that figure does.

### 3. Covering fire, first attempt

- **Counted from** the crossing rows of `ab1-9f5a6c289cf3` (170 m) and `ab1-0a8986fa7f64` (90 m). The unit is a crossing with contact, with four settled soldiers.

| | Flank, 170 m | Forward, 170 m | Close, 90 m |
| --- | ---: | ---: | ---: |
| Crossings with contact | 26 | 26 | 32 |
| Settled soldiers who chose to cover | 14 | 14 | 6 |
| Crossings with a covering round | 4 | 3 | 2 |
| Covering rounds | 7 | 4 | 3 |

- **Two losses.** One settled soldier in ten chose to cover, and in 16 of the 25 crossings where someone did, not one covering round was fired.
- **Why no round.** In the debug run `ab1-d02be28ba5e6` I count 17 bursts: 9 began with the enemy in view and 8 without. The report has 8 and 9. Four ended for want of a round, the report says five. Both agree on eight refused for a squadmate in the corridor.
- **Never logged.** The other settled soldiers' refusals, outside that one run.
- **The verdict rested on** the enemy's fire at the runner. With 14 rounds in 84 crossings it could say nothing about whether covering fire helps, only that this did not deliver any.

### 4. Covering fire at a remembered place

- **Bench, counted from** `ab1-cc9d3f75ccec` (170 m) and `ab1-8178b3fdbedd` (90 m), 22 missions a side.

| | 170 m | 90 m |
| --- | ---: | ---: |
| Crossings with contact | 149 | 170 |
| Soldiers who covered, and of them at a remembered place | 186, 174 | 180, 160 |
| Crossings with a soldier covering a remembered place | 114 | 120 |
| Crossings with a covering round | 101 | 108 |
| Covering rounds, and of them near an enemy | 919, 798 | 1,269, 1,123 |

- **Here the chain holds** from choice to round. The enemy's fire fell by 12 and 13 % (read, −1.8 and −3.0 standard errors), short of the rule written beforehand. Crossings of the branch with and without a covering round must not be compared to enlarge that: those without one drew more enemy fire than master's, so they differ from the start.
- **Whole fights, counted from** `ab1-053dee021276`, `ab1-e943a36db8f4` and `ab1-aa95214e2426`, 20 fights with the build on both sides. 720 runs to cover gave a cue. No soldier fired at a remembered place. 20 bursts went at an enemy in view, with 15 rounds.
- **Why.** Soldiers' looks at the matter were logged in the last 12 fights only, 1,559 of them. Two thirds ended earlier: ammunition 301, under orders 283, moving 222, suppressed 186. 516 went on to weigh a threat. Over all 20 fights a place was refused 154 times because the line was closed and 39 times for the safety corridor. The report found 67 of 91 lines stopping within three metres of the shooter.
- **The verdict rested on** both parts, and the second decides: the bench gave him an open line that a soldier behind cover in a fight does not have.
- **Not recorded.** Which cue each look belonged to. So the 720 and the 1,559 are different units and cannot be divided.

### 5. Long strides under the alarm

- **Counted from** the stride records and positions of `ab1-2a44d48093b9` (30 fps) and `ab1-a939ea782c81` (60 fps), ten missions of the prototype each.
- **Offered.** Each long stand of an attacking leader was judged once. 133 were refused, 65 and 68: he had fired in the last three seconds (55), was more than 25 m ahead of his squad (20), was under a forced speed (21), Arma held a target (20), was still in his pause (10), other (7). 19 went ahead, 14 and 5. One defender's stride at 60 fps is left out.
- **Started.** The long path came within the planning moment in 15 of 19. The other four timed out. 17 of 19 had moved 5 m after ten seconds.
- **Completed.** 17 of 19 had made 20 m after 20 s. Nobody was hit in the first ten.
- **Effective.** The leader made about 22 m in ten seconds, his followers typically 5 m, over a range of 1.2 to 15 m.
- **Reports and logs.** My seconds of long leader stands are 631 → 583 at 30 fps and 697 → 555 at 60. The report has 626 → 594 and 502 → 418. The definitions of a stand differ at 60 fps, and I did not trace the difference further. Neither reaches the bar of 25 s a mission in 8 of 10 pairs.

### 6. A follower's own bound

- **Counted by** running the study's reader over `ab1-9bc9f71e714d`, `ab1-e63eb89fafa3` (broken ground) and `ab1-de3824691e63` (town), 20 missions each. It gives the report's figures: 1 of 249 and 0 of 224 quiet holds, 61 of 168 and 76 of 189 late stands, 48 of 100 and 9 of 19 in the town.
- Nothing after the offer exists, because no prototype was built. That was right on broken ground. In the town the ground is there half the time, but it makes 2.9 moves a fight for 24 men.

### 7. Look Before Lying Down

- **Counted from** the per-soldier counters of the arms probe, the arm with this setting alone. The counter goes up only where the soldier would otherwise have been told to lie down, so it counts men whose stance the look really changed.

| Scene | Panels | Men | Look kept him up at least once |
| --- | --- | ---: | ---: |
| 200 m, low walls, YELLOW | `BL60`, `BL60b`, `BL30` | 1,728 | 269 (16 %) |
| 200 m, open ground | `O60`, `O30` | 576 | 424 (74 %) |
| 80 m, low walls | `E60`, `E30` | 576 | 100 (17 %) |

  The first row includes missions the report left out for their frame rate.
- **Where cover is near it hardly acts.** The soldier runs to cover first, as its record expected. So the +0.13 there says little about looking before lying down.
- **On open ground it acts and helps a little.** +0.21 ± 0.10 kills of three, and +0.21 ± 0.06 when both arms with the setting are set against both without (read, marked exploratory there). The mark was +0.3. The whole gap to Arma's own handling in that scene is +0.31, so the mark asked for nearly all of it.
- **At 80 m** the first panels gave −0.25 ± 0.14. The later clean ones, one wave a mission, gave [+0.34 ± 0.14](../workpad/evening_round.md) in 128 missions. The mark was not set for that scene.
- **Never logged.** How many looks opened, how long each lasted and what ended it: six seconds, a hit, a near round, suppression, or no view of the shooter. So a look cut short cannot be told from one that ran and found nothing.

### 8. The burst at an unseen enemy

- **Counted from** `ab1-3a9015420c80` and `ab1-926070fc96b8`. 969 bursts, 928 without a view. Of 848 unseen rifle bursts, 766 fired nothing (373 of 412 and 393 of 436). 493 unseen bursts pointed into his own cover, 472 of them silent. All agree with the [report](unseen_suppress.md).
- **An open line was not enough:** 99 of 142 unseen bursts with one were silent too. Why is not known.
- This is an existing action that fails at the first round. The repair was refused because the silent burst costs little and the slower command does not fit into 1.5 s.

### 9. v1.25's recovery routine

- **Counted from** the issue lines and positions of the eight arm runs. "Moved" is 2 m within ten seconds, for a man standing at his first order in 12 s. There is no untreated group with the same conditions, and standing men also walk off by themselves, so these are not success rates of the order.

| Arm | Run, 30 and 60 fps | Orders to attackers | Standing men who moved |
| --- | --- | ---: | ---: |
| Leader, `doMove` | `ab1-299a997db727`, `ab1-d9da31511851` | 152, 153 | 52 of 70, 58 of 82 |
| Leader, `doFollow` | `ab1-7f4ee8f9ed61`, `ab1-730c8941f53d` | 266, 240 | 40 of 85, 50 of 85 |
| Followers only | `ab1-4441c6a9f52f`, `ab1-f3820401bee9` | 441, 347 | 112 of 187, 112 of 174 |
| Everybody | `ab1-e1f3d1e1a562`, `ab1-b8560240b10e` | 1,017, 857 | Not pooled: several commands |

- **A small disagreement.** The [report](late_stall_origin.md) gives 25.4 and 23.5 `doFollow` orders a mission and 524 in all. The lines hold 269 and 255, which is 524, but 18 of those went to defenders, so attackers had 26.6 and 24.0. Nothing hangs on it.
- **The `doMove` version ran** and cut the leader's stall. The squad stood barely less, he went 50 m ahead for 21.6 s a mission, and he kept to the old goal after a moved waypoint (read). It is closed because it takes the group's order away from the mission.
- **The `doFollow` version failed in execution.** The command changed no formation.

### 10. Formation renewal while the alarm is up

- **Read, not recounted.** The [control arm](larger_fights_baseline.md#the-formation-refresh-control), `ab1-6011643155d6`: sustained stops 0.40 → 0.36 in 5 of 6 pairs, leaders standing slightly more. The arm `bridge` in the [contact study](far_away_decisions.md#what-the-shipped-build-does-after-a-contact): +8.9 ± 1.2 m in 16 of 16 blocks, all in YELLOW, with 18 orders a squad.
- **Never logged in the 24 v 24 run:** the orders themselves. Its logs hold no line for one.
- **Here execution may matter.** In towns 75 to 78 % of men who were already walking dropped to a near halt within 1.5 s of a renewed order, against 43 to 44 % without one ([measured there](town_fluidity.md#what-followed-each-order)). Whether that happens in this arm was not looked at.

## Recommendations

| Prototype | Recommendation | Reason | Log next time |
| --- | --- | --- | --- |
| 1. Bound | Leave closed | 15 of 19 arrived. Too few chances and no squad behind him | Every offer with its score and the winner's |
| 2. Cover ahead | Leave closed | Forward cover is in 12 % of decisions. Perfect execution adds about 1 m a man | Speed at the choice, time to the first metre |
| 3. Covering fire, first | Leave closed | Replaced by the second attempt | – |
| 4. Remembered place | Run again after the body work, but only the part on posture: once he rises or steps out from cover to fire | The rounds come when the line is open. In fights it never was | For each run to cover: who could answer, the first rule that stopped each man, the line from kneeling and standing, the first round |
| 5. Strides under the alarm | Leave closed | It executes. 19 of 152 stands qualify and nobody follows | – |
| 6. Follower's bound | Leave closed | Nothing ahead on broken ground, three moves a fight in a town | – |
| 7. Look | Run again now with better instruments, on open ground, one wave a mission. Low priority | Acts on 74 % of men there. A gain of two thirds of the gap was failed by a mark near the whole gap | Each look's start, end and reason, time to the first aimed round. A new mark, set before the run |
| 8. Unseen burst | Leave closed | Little to gain. Comes back with 4 if the line opens | Why a burst with an open line stays silent |
| 9. Recovery routine | Leave closed, both versions | One breaks the charter, the other does nothing | – |
| 10. Formation renewal | Run now, on its own branch: ten pairs of 24 v 24 at each frame rate | Two positive results and no verdict | Each order, whether he was walking, and his speed for 3 s after |

**What the body work could change without a re-run of these.** All cover moves of the mod start and stop through the same executor. If they become faster, the scenes in which these prototypes were judged change as well. The counts here cannot say by how much. They only say that the prototypes' own moves were not lost there.

**A cheap check, if one is wanted.** The trace benchmark of cover ahead can be run once on master before and after the moving start. It has every step but the time to the first metre.

## What the closed work has in common

- **Movement was lost before it began.** Bound: 19 in ten fights of 48 men. Cover ahead: 12 % of decisions. Strides: 19 of 152 stands. Follower's bound: 1 of 473 quiet holds.
- **What was chosen was mostly done.** From chosen to completed: 15 of 19, 97 of 125, 17 of 19.
- **One man's move is not the squad's.** The bounding leader, the striding leader and the leader given a `doMove` all left their squads behind. The squad's standing time moved only with the whole recovery routine and, on six pairs, with the renewal. Orders to followers alone did not move it either (read).
- **Fire was lost at the first round.** In 16 of 25 crossings of the first covering fire, 766 of 848 unseen rifle bursts, and all of the second attempt in whole fights. The line from behind his own cover is the known cause for about half of the unseen bursts and most of the remembered places.
- **Test scenes were kinder than fights** in the one case measured both ways: covering fire at a remembered place, 234 of 319 crossings against none in 720 runs.
- **What this does not show.** The [body study](body_floor.md) found real delays in starting. None of these prototypes logged them, so this page cannot say what they cost, only that most moves arrived in spite of them.

## What could not be found

- **Offers** of the bound, of both covering fires and of the look, in any run used for a verdict.
- **Time from order to first step** in any prototype. For the bound it is bracketed by a 1.25 s sampling interval.
- **Whether the chooser was already moving,** for the cover moves of 2.
- **Looks:** start, end and reason. Also the raw logs of the clean 80 m panel of 128 missions, which I did not locate, so its figure is read.
- **Renewed orders** in `ab1-6011643155d6`.
- **Bounds in the small scene** past the request.
- **Not recounted though the outputs exist:** the effect figures marked read, and the scores of 6. The raw outputs of every other run named here were still on the machine that ran them. No branch was missing.

The readers written for this page were scratch work and are not kept. Definitions are given with each count so that it can be repeated.
