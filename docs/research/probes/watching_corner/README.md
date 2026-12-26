# What a soldier sees who only looks

[The plan these decide](../../../plans/watching_corner.md) · [Arma's sight test](../../sight_retest.md) · [the step and the corner](../../step_and_corner.md)

Three questions to plain Arma and a [count in Altis fights](#how-often-is-there-a-lane-in-an-altis-town). Engine 2.22.154089, on the VR map at 60 fps, 26 December 2026. The lane, the lean and the step are those of the step-and-corner study. One rifleman a lane kneels inside the edge of a house in COMBAT, free to fire. The harness gives riflemen 0.5 of each skill, which the game makes 0.58 of `spotDistance` and `spotTime`.

```bash
python3 docs/research/probes/watching_corner/run.py unseen.sqf 8 --fps 60 --plain --set "SC_reps=16;" --out DIR
python3 docs/research/probes/watching_corner/run.py unseen.sqf 6 --fps 60 --plain --set "SC_reps=12;SC_dwells=[14];SC_skill=0.3;" --out DIR
python3 docs/research/probes/watching_corner/run.py gaze.sqf 8 --fps 60 --plain --out DIR
python3 docs/research/probes/watching_corner/run.py gaze.sqf 4 --fps 60 --plain --set 'SC_bearings=[-15,-30,15,30];SC_knows=["told"];SC_aids=["once","kept"];SC_lanesOf=["still"];' --out DIR
python3 docs/research/probes/watching_corner/run.py death.sqf 1 --fps 60 --plain --out DIR
python3 docs/research/probes/watching_corner/read.py unseen DIR
```

## Does he see a man he did not know of?

**Yes. Within 50 m in any look. At 75 m a man who crosses is seen in a look of 2 to 4 s, one who stands still in about one of three.**

He is hidden for 8 to 20 s, comes out by a lean or a step, stays out for the time given and goes back, up to three times until he has seen the man. The enemy stands, or walks slantwise across the lane. "Knows" is `knowsAbout` above 0, which he needs before he fires. First looks, 16 each:

| Enemy | Out for | Lean: sees, knows, fires before he is told back | Step |
| --- | --- | --- | --- |
| 30 m, still | 2 s | 16, 14, 13 | 16, 16, 16 |
| | 3 or 4 s | 32, 32, 31 of 32 | 32, 32, 32 of 32 |
| 30 m, walks | 2 s | 16, 16, 15 | 16, 16, 16 |
| | 3 or 4 s | 32, 32, 32 of 32 | 32, 32, 32 of 32 |
| 75 m, still | 2 s | 8, 3, 3 | 8, 8, 8 |
| | 3 s | 6, 4, 4 | 6, 6, 6 |
| | 4 s | 5, 5, 5 | 3, 3, 3 |
| | 14 s | 13, 10, 10 | 15, 15, 15 |
| 75 m, walks | 2 s | 15, 14, 9 | 15, 15, 15 |
| | 3 s | 16, 12, 12 | 16, 15, 14 |
| | 4 s | 16, 16, 16 | 16, 16, 16 |

- **The second and third looks at the still man at 75 m** did no worse than the first: he was seen in 15 of 41 by lean and 23 of 35 by step.
- **From sight to knowledge takes a fixed time,** which grows with the distance and falls with skill: 0.9 s at 30 m and 1.7 s at 75 m here, 1.1 and 2.2 s at skill 0.3, 0.6 and 1.1 s at 0.8. The first round follows 0.1 to 0.3 s later. A look of 2 s at 75 m can therefore end between seeing and knowing.
- **The still man at 75 m is Arma's sight test again:** beyond 50 m it is repeated only when the seconds since the last one and ten for each metre moved come to 20. The body's own way out counts, so a step brings the test sooner than a lean. Out for 14 s, half of those who saw him did so after more than 8 s.
- He is often seen before the body has arrived, by up to a second with a step.

## Does he keep looking where he was turned?

**His body does, with a turn whenever it drifts. His weapon does not, and his eyes only partly.** While Arma knows an enemy behind a wall, it lays the weapon on that place.

An enemy stands 30 m off, hidden by a wall, at an angle to the lane: positive on the open side of the corner, negative on the closed one. The soldier has been told of him, or has seen him and fired. He is turned down the lane once, or back to it whenever he is more than 5° off, or has a `doWatch` at a point 100 m down it. He is hidden for 5 s and out for 4 s. Median degrees off the lane while he is out, with nobody in the lane, eight looks a row by lean:

| Knows of | Turned | Body | Weapon | Eyes |
| --- | --- | --- | --- | --- |
| nobody | once | 0 | 0 | 8, looks about |
| told, 45° | once | 15 | 42 | 16 |
| | kept | 0 | 30 | 13 |
| | `doWatch` | 0 | 30 | 13 |
| seen, 45° | once | 16 | 43 | 14 |
| | kept | 0 | 30 | 13 |
| told, 90° | once | 57 | 86 | 58 |
| | kept | 0 | 30 | 57 |

The torso lets the weapon go 30° from the body and no further. With a step it is the same, except that at 90° the turns could not hold the body (34° off).

Does he still see a second enemy, unknown to him, who appears in the lane at 30 m? Eight looks a cell, seen and fired at within the look and 4 s after:

| Hidden enemy at | Lean: once, kept, `doWatch` | Step |
| --- | --- | --- |
| 15° and 30°, closed side | 16, 16 of 16, not asked, all fired | the same |
| 30°, open side | 8, 8, not asked, all fired | the same |
| 45°, open side | 8, 8, 8, all fired | 8, 8, 8, all fired |
| 45°, closed side | 0, 0, 8 without a round | 8, 8, 8, all fired |
| 90°, open side | 8, 8, 0 | 8, 8, 0, those seen fired at |
| 90°, closed side | 0, 0, 0 | 7, 8, 0, fired 1, 8, 0 |

- **Up to 30° to either side a lean serves as well as a step.** The man in the lane is seen as soon as by a soldier who knows of nobody, and fired at within a second later.
- At 45° that holds on the open side alone. On the closed side the lean does not serve, the step does. A corner that looks past a screen has the hidden enemy on the closed side as a rule.
- Up to 30° the body needs no second turn: it stays on the lane by itself. Between 30 and 45° it begins to turn away.
- **The 90° rows on the open side say less than they seem:** in all four cells with a sight most have it at the word itself, because the soldier had turned out of his corner while he was "hidden", before he was told to look.
- `doWatch` holds the body as well as the turns do and gives nothing more. At 90° it is worse. It also has no end of its own.
- In no look was the hidden enemy his assigned target at the word back.

## What does he know of a death he did not see?

**Arma tells the whole squad within two seconds, seen or not.** Two soldiers of one squad, one of whom sees the enemy and one who never does. The enemy goes behind a wall and dies there 6 s later, dies in the open, or lives. Four lanes each.

In all eight lanes with a death, both men's `targetKnowledge` still gave EAST half a second after it and CIV two seconds after it, and `targetsQuery` listed him no more. Known by group and by himself stayed true, and `knowsAbout` 4.0, for the two minutes watched. The living enemy stayed EAST and listed.

So the engine's own record cannot serve as "what the soldier can know of a death", and neither can `alive`.

## How often is there a lane in an Altis town?

**In a third of the seconds in which a hold is refused a corner for its line, and in a sixth of those in which a man stands in close cover without a hold.** Together with the holds that have nobody placed that is 1,326 of 54,919 contact soldier-seconds, 2.4%. Turns took 263 seconds in the same fights, 0.5%.

Twelve fights of the [town count](../town_corners/README.md), four a town (slots 1, 3, 4 and 6), 24 against 24 for 150 s, with its observer and its rows. The build is `4e73870c`: v1.30 and the memory, which nothing reads, so the soldiers fight as in v1.30. The observer gives no order. 54 to 60 frames a second.

```bash
python3 docs/research/probes/watching_corner/town_lanes.py fight --slots 1 3 4 6 --out DIR
python3 docs/research/probes/watching_corner/town_lanes.py read DIR
```

Once a second for each man in a row below: for each enemy in `bcombat_fnc_memory_known` the ends of cover within 2.2 m are found towards the remembered place, or 60 m along the bearing once only that is left. **A lane** is the first bearing, 0 to 30° off the cue in steps of 5°, on which a kneeling man past the edge sees 20 m over the ground and a man behind the edge does not. The columns go by the latest sighting that gives one. Percentages are of the row.

| Contact soldier-seconds | Row | Under 30 s | 30 to 60 s | 60 to 180 s | Any | Of all contact |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Hold refused, no line | 2,072 | 558 (26.9%) | 55 (2.7%) | 39 (1.9%) | 652 (31.5%) | 1.19% |
| – an end in reach, screened | 868 | 495 (57.0%) | 35 (4.0%) | 33 (3.8%) | 563 (64.9%) | 1.03% |
| – no end found again | 1,204 | 63 (5.2%) | 20 (1.7%) | 6 (0.5%) | 89 (7.4%) | 0.16% |
| Hold with no enemy placed | 310 | 25 (8.1%) | 11 (3.5%) | 13 (4.2%) | 49 (15.8%) | 0.09% |
| Close cover, still, no hold | 3,714 | 467 (12.6%) | 99 (2.7%) | 59 (1.6%) | 625 (16.8%) | 1.14% |

- **By town,** any lane: refused for the line and screened, Sofia 72%, Neochori 66%, Kavala 49%. Close cover without a hold 25, 27 and 7%. By fight 10 to 50% of all refusals for the line and 5 to 39% of close cover.
- **By hold:** of 466 holds sampled 295 were refused for the line at some time, 110 had a lane then, and 79 of those were held for 6 s more.
- **By stretch:** 247 in which one man kept a lane, half of them 3 s or less, 94 of 6 s or more.
- **The lane lies near the cue:** 591 of the 652 within 15°. In 611 one of the two latest sightings gives it. In close cover it is 569 and 485 of 625.
- **A screen within 8 m of the remembered place** stood there in 8 seconds of all, and each had a lane anyway. At the median the screen is 11 m from him, 6 m in close cover, and the place some 90 m behind it.
- **A fighting corner towards the remembered place,** clear as far as it, was there in 87 of the 2,072 seconds and 139 of the 3,714.
- **Two of one squad within 10 m** with a lane on the same side less than 20° apart: 68 of the 1,326 seconds (5.1%), 32 of them at one edge within 3 m.

**Holds are short, and end while the sighting is fresh.** 486 holds, of which 404 were given up, 53 ran to the end of the fight, 20 fell between two samples and 9 men fell. In seconds:

| | 10% | 25% | 50% | 75% | 90% | Under 30 s | 30 to 60 | 60 to 180 | None |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Length, given up | 5 | 7 | 10 | 17 | 32 | | | | |
| His own last remembered sighting at the end | 2 | 7 | 22 | 37 | 61 | 176 | 56 | 29 | 143 |
| His squad's, the latest | 0 | 2 | 5 | 11 | 22 | 352 | 21 | 6 | 25 |

Of the contact seconds in holds 88.0% have a sighting by the squad under 30 s old, 6.2% one of 30 to 60 s, 1.6% an older one, 4.2% none.

**Limits.** A lane says he could look down it, not that anybody comes. Geometry only: no lean or stance is tried, no friend in the lane, nobody else who sees the spot. The hold refused for its line may get a corner a few seconds later. Sightings are those the mod confirms, about three of four. The men in close cover are where they happen to stand, and with a hold they would stay longer or stand elsewhere. In the ages at the end of a hold, a sighting confirmed by nobody of the squad and a death he saw both count as none or as the older one.

## Looks in the towns

`town_looks.py` runs the same fights on one build and follows every corner by its changes of state, whom a look met, and every hit and death. The figures are [in the plan](../../../plans/watching_corner.md#result-in-the-towns).

```bash
python3 docs/research/probes/watching_corner/town_looks.py fight --build master --slots 1 3 4 6 --out BASE
python3 docs/research/probes/watching_corner/town_looks.py fight --build HEAD --slots 1 3 4 6 --out WATCH
python3 docs/research/probes/watching_corner/town_looks.py read BASE WATCH
```

## Limits of the first three

One man alone, on level ground, by day, with the harness's ordinary riflemen. Nobody shoots at him, and he is not suppressed. The enemy is unarmed, upright and in the open. Ranges of 30 and 75 m only. The rows with the enemy at 15° on the open side are left out: he was in view there. The hidden enemy is at 30 m, and only one is known. `gaze.sqf` gives no metres of the eye past the edge while he is out, so why the lean fails at 45° on the closed side is not measured. Probably the head turns towards the hidden enemy and takes the eye back behind the edge.
