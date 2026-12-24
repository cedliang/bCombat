# The soldier who is already moving when he needs cover

[Research queue](README.md) · Brief written 24 December 2026 by the coordinator, answered the same day · Tested ref: `cd01b80` · Branch for the work: `claude/moving_start` from `origin/master`

## Answer

**Yes, a takeover from motion is worth building: let the hop stop him and turn him while he stops, when the cover lies 90° or more off his motion.** It would reach 62% of the moving soldiers who are refused a hop today, 19% of all cover requests. In flat lanes each of them was 2 m nearer the cover 0.8 to 0.9 s sooner and stood at it 0.8 s sooner. He was handed back cleanly in every trial. No fight was run with it.

**What happens today.** Half of all cover requests in the fights come from a soldier who moves. Six in ten of those are refused for "no room to blend" and given `doMove`, 31% of all requests. For more than eight in ten of them the cover lies beside or behind. They run on, stop, turn on the spot, stand and start again: 2.47 s until they are 2 m nearer, against 1.8 to 1.9 s for a soldier who hops.

**What to do instead.** The hop orders the stop itself, turns him from his first step on and asks for the run when he nearly faces the cover. It does so only where the ground of the stop and the ground just past the spot are free. An upright soldier runs upright and kneels on arrival, a crouched one keeps his crouched run.

The table weights the lanes by the refused requests of the fights, at 60 frames a second. The methods were compared in one scene. The recommended form was then run beside bCombat in a second scene, with the cover's wall farther behind the spot. Compare the gains across the two, not the times.

| Method | 2 m nearer, s | At the cover, s | Sooner than today, 2 m / cover | Reaches of the refused |
| --- | ---: | ---: | ---: | ---: |
| *First scene:* bCombat today (`doMove`) | 2.42 | 3.13 | – | – |
| Plain Arma | 2.75 | 4.02 | −0.33 / −0.89 | – |
| Brake, then hop | 2.29 | 3.36 | +0.10 / −0.22 | not asked |
| Carry the stride, crouched run | 1.91 | 2.95 | +0.50 / +0.19 | 17% by the stride alone |
| Carry the stride, upright run | 1.72 | 2.53 | +0.68 / +0.60 | 17% by the stride alone |
| Stop with the turn in it | 1.65 | 2.48 | +0.75 / +0.66 | 71% |
| *Second scene:* bCombat today | 2.19 | 3.01 | – | – |
| **Stop with the turn, ground past the spot free** | **1.46** | **2.27** | **+0.67 / +0.68** | **66%** |

*The gains count the 9% who are going down or prone as no gain, the times leave them out.*

| Gain of the recommended form, 2 m / cover, s | 30 frames | 60 frames |
| --- | ---: | ---: |
| Each soldier it would take over, cover at 90° or more | +0.87 / +0.81 | +0.78 / +0.78 |
| Each soldier it would take over, any bearing | +0.82 / +0.76 | +0.73 / +0.73 |
| All refused, those left to Arma counted as no gain | +0.54 / +0.50 | +0.48 / +0.48 |

**What speaks against it, or is not known.**

- **No fight was run with it.** All gains come from flat lanes without an enemy.
- **Part of the gain is the upright run.** Between the two carried strides it makes 0.2 s at 2 m and 0.4 s at the cover. Whether an upright man is hit more often is [not measured](#not-measured).
- **It took three forms to meet my own criterion for the ground** ([how](#the-criteria-one-by-one)). The last one kept it in all 3,586 takeovers, by 0.02 m at worst.
- **Corners are the weak part.** 38% of the soldiers it would take over have a corner on their way. There it missed my criterion in two of eight cells, by cutting the corner 0.12 and 0.23 m wider than the shipped corner hop. Without corners it reaches 39% of the refused and 12% of all requests.
- **The soldiers it refuses are no safer than today.** They get `doMove` and a later hop, which looks no farther past the spot than before. Two of 159 ended inside a wall 0.6 m past it.
- **A crouched man gains less.** With the cover 10 m away he is between 0.3 s sooner and 0.1 s later there.

## Part 1: the request of a moving soldier

*Run: 104 missions of shipped bCombat, 7,216 cover requests in 936 squads, half at 30 and half at 60 frames a second, all passed. Observer and scene hold by the [criteria](#part-1-the-fights): all 4,313 soldiers noted as holding stood within 2.8 m of their cover, and at 80 m with low barriers a hop was the first order for 68% of the still and 9% of the moving. Two further missions had their soldiers stuck in the drag pose, a [known fault of the test host](suite_reliability.md), and were left out and replaced. In the open nobody asked for a cover, because there was none. Brackets hold the middle half. A subagent recounted the panel as it stood before that replacement, with a reader of its own. It got the same tables and found the two stuck missions.*

### Who asks, and what he is ordered

**Half of all requests come from a soldier who moves, and six in ten of those are refused for "no room to blend".** That is 31% of all requests.

| Scene | Requests | Moving | Moving, hop first | Moving, refused (of all) | Still, hop first |
| --- | ---: | ---: | ---: | ---: | ---: |
| Low barriers, 80 m | 1,969 | 1,109 (56%) | 103 (9%) | 792 (40%) | 589 (68%) |
| Low barriers, 200 m | 2,044 | 1,042 (51%) | 143 (14%) | 669 (33%) | 595 (59%) |
| High walls, 80 m | 1,273 | 644 (51%) | 91 (14%) | 339 (27%) | 390 (62%) |
| High walls, 200 m | 1,930 | 845 (44%) | 155 (18%) | 408 (21%) | 640 (59%) |
| **All** | **7,216** | **3,640 (50%)** | **492 (14%)** | **2,208 (31%)** | **2,214 (62%)** |

| First order | Still | Moving | All |
| --- | ---: | ---: | ---: |
| Hop | 2,214 (62%) | 492 (14%) | 2,706 (38%) |
| Walk: no room to blend | 24 (1%) | 2,205 (61%) | 2,229 (31%) |
| Walk: wounded | 627 (18%) | 272 (7%) | 899 (12%) |
| Walk: obstacle | 136 (4%) | 259 (7%) | 395 (5%) |
| Walk: leader moving to cover | 310 (9%) | 57 (2%) | 367 (5%) |
| Walk: too far, in cover or indoors | 86 (2%) | 248 (7%) | 334 (5%) |
| Walk: nearer than 1.5 m | 122 (3%) | 72 (2%) | 194 (3%) |
| Walk: man in the way, busy animation, mission stance | 27 (1%) | 11 (0%) | 38 (1%) |
| No order | 30 (1%) | 24 (1%) | 54 (1%) |

Two smaller panels ask how far this depends on the scene. In an ambush from the side (16 missions) 26% of all requests and 44% of the moving are refused. On patrol in SAFE (8 missions) it is 22% and 38%, and about half of those soldiers walk at 1.4 to 1.6 m/s.

### What the refused look like

**More than eight in ten have the cover at 90° or more from their motion, and nearly half have it 3 m away.** Two terms of the rule refuse them, and it is nearly always the first: for 98% the turn is too wide, and for a third the cover is too near as well. Only 2% are refused for being near alone. In 99% the body faces along the motion.

| Distance \ bearing from the motion | 0° | 45° | 90° | 135° | 180° | All |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 3 m (up to 4.5 m) | 1% | 3% | **20%** | **16%** | 7% | 47% |
| 6 m (up to 8 m) | 0% | 1% | 5% | **18%** | 5% | 29% |
| 10 m | 0% | 3% | 2% | 5% | **13%** | 24% |
| All | 1% | 7% | 27% | 39% | 26% | 2,208 |

| Gait of the refused | Refused | Pace, m/s |
| --- | ---: | ---: |
| Upright sprint | 840 (38%) | 5.05 |
| Upright run | 454 (21%) | 3.93 |
| Upright walk, or slowing | 280 (13%) | 2.69 |
| Crouched run | 276 (12%) | 2.93 |
| Going down to prone, or already there | 189 (9%) | 1.93 |
| Crouched walk, or slowing | 168 (8%) | 2.09 |

### What it costs him

**A refused soldier is 2 m nearer after 2.47 s. One who hops, moving or still, takes 1.8 to 1.9 s.** Counting those who never got there as late, the medians are 2.58 s and 1.9 to 2.0 s. The time depends on the bearing: 1.33 s at 45°, 2.07 s at 90°, 2.50 s at 135° and 2.72 s at 180°.

| First order | Requests | 0.5 m nearer, s | 2 m nearer, s (cover 3 m or farther) | Below 0.5 m/s, mean s a run | Hits a run, mean | Held | Held after, s | Dead |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Still, hop | 2,214 | 1.30 (1,994) | 1.79 [1.42–2.26] 1,532/1,828 | 1.33 | 0.88 | 68% | 3.22 | 14% |
| Moving, hop | 492 | 1.29 (454) | 1.89 [1.43–2.38] 371/415 | 1.16 | 0.74 | 68% | 3.59 | 13% |
| **Moving, refused, walk** | **2,205** | **2.02 (1,924)** | **2.47 [2.11–2.76] 1,565/1,883** | **1.44** | **0.90** | **65%** | **3.58** | **15%** |
| Moving, other walk | 919 | 2.39 (646) | 2.82 [2.42–3.40] 516/704 | 1.79 | 1.07 | 50% | 5.42 | 25% |
| Still, walk | 1,332 | 2.35 (864) | 2.82 [2.35–4.15] 657/953 | 2.14 | 0.87 | 42% | 4.41 | 23% |

*Held*, *dead* and *hits* compare no methods. The groups differ in where they were and what they had been doing.

**Where the time goes**, for the refused, until they are 2 m nearer or the run ends: 0.38 s running on without closing, 0.25 s standing, 0.69 s standing and turning, 0.31 s changing posture, 0.72 s closing. *Turning* here is a body that changes its heading by 5° or more in 0.3 s. He runs on, stops, turns on the spot, stands once more and only then starts.

| From, s | Moving, not closing | Standing | Standing and turning | Changing posture | Closing |
| --- | ---: | ---: | ---: | ---: | ---: |
| 0 | 85% | 0% | 0% | 8% | 8% |
| 0.5 | 26% | 1% | 54% | 12% | 7% |
| 1.0 | 3% | 1% | 58% | 19% | 20% |
| 1.5 | 4% | 26% | 29% | 12% | 30% |
| 2.0 | 4% | 20% | 4% | 9% | 63% |
| 2.5 | 9% | 7% | 2% | 7% | 74% |

*Shares of those still on their run.*

**Share of "walk ordered, body not yet moving".** By the close-contact study's measure it comes to 0.48 s a run here, over all requests (0.45 s there). The refused moving soldiers account for 39% of it, other moving soldiers for 22%, and soldiers who stood still for 40%. Of that last part two thirds are the wounded.

### The three side counts

**The wounded.** 903 requests were refused as wounded. **313 of them (35%) had leg damage below 0.5**, with a median overall damage of 0.70. The [body study](body_floor.md) found such a man nearly as fast as a healthy one. They were 2 m nearer after 3.27 s (128 of 237), those with bad legs after 4.41 s (254 of 454). 32% of them held and 42% died.

**A leader moving to cover.** 367 requests (5%) were refused for it, 57 of them from moving soldiers.

| | Requests | 2 m nearer, s | Held | Dead | Order replaced |
| --- | ---: | ---: | ---: | ---: | ---: |
| Refused for the leader, group leader alive | 305 | 2.32 [2.10–2.54] 247/266 | 74% | 10% | 12% |
| Followers who hopped, group leader alive | 1,872 | 1.85 [1.46–2.30] 1,347/1,564 | 69% | 12% | 14% |
| Refused for the leader, group leader dead | 62 | 1 of 56 got there | 3% | 0% | **97%** |
| Followers who hopped, group leader dead | 324 | 1.71 [1.29–2.04] 188/248 | 59% | 14% | 26% |

*Read:* the rule came with commit `912483d` ([plan](../plans/cover_launch_integrity.md), item 3) and stands in `_runHop` of [`task.sqf`](../../addons/main/lib/task.sqf). A first hop runs on top of the formation plan the soldier already carries. If his leader leaves for cover as well, Arma may change that plan during the hop, and the hop then ends as "order replaced". *Inferred:* the rule trades 0.5 s for a run that is less often called off. The counts do not show the second half: 12% against 14% are called off, and the two groups are not alike.

**The 62 are a case of their own.** The group's leader was dead at the request, and the living man the soldier follows in formation was on his way to cover. The rule then sends the soldier to a `doMove`, which a [squad without a leader does not take](leaderless_squad.md): 60 of 62 lost the order, half of them within 0.15 s. A hop in the same state is replaced in 26%.

**The crouch.** 484 of 2,706 first hops (18%) start from an upright soldier: 17% of the hops from standstill and 23% of those from motion. 35% start from a crouch and 47% from prone. The refused are the other way round: 71% are upright.

## Part 2: ways to start from motion

*Run: 98 missions of single soldiers in flat lanes, 46,904 trials in 2,548 cells, 46,701 of them valid. All missions passed. The 203 others never reached a steady gait, most of them sprinters. Every cell has at least 16 valid trials. One more mission, without the mod, had its soldiers stuck in the drag pose and was run again. Every cell is a line of [results.tsv](probes/moving_start/results.tsv) with the command that replays it. The server held 30 and 60 frames a second. The Headless Client runs at about 50 whatever it is told.*

**Two scenes.** In the first, 80 missions, the cover's wall stands 1.45 m behind the spot. All methods were compared there. In the second, 18 missions, it stands 2.4 m behind, and only the recommended form and bCombat today ran, side by side. The recommended form needs the second scene: in the first the cover's own wall made it refuse. The [verdict on it](#the-criteria-one-by-one) rests on the second scene alone.

**Calibration.** Before the cover was named every counted man had kept his gait's pace and one course for a second. bCombat today is 2 m nearer after 2.42 to 2.48 s in the first scene and 2.19 to 2.28 s in the second, weighted by the refused requests. In the fights it took 2.47 s.

### By bearing

Medians of the cells, weighted by the refused requests of the fights, 60 frames a second. In each pair: 2 m nearer / standing at the cover, in seconds.

First scene:

| Bearing | Share of the refused | Plain Arma | Today | Brake, hop | Carry, crouched | Carry, upright | Stop with the turn |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 45° | 7% | 1.32 / 3.09 | 1.15 / 2.21 | 1.66 / 3.12 | 1.08 / 2.42 | 0.90 / 1.97 | 1.16 / 2.25 |
| 90° | 27% | 1.99 / 3.27 | 2.05 / 2.40 | 1.91 / 2.50 | 1.64 / 2.19 | 1.22 / 1.66 | 1.30 / 1.74 |
| 135° | 39% | 2.91 / 4.27 | 2.59 / 3.32 | 2.52 / 3.52 | 1.99 / 2.96 | 1.90 / 2.67 | 1.74 / 2.51 |
| 180° | 26% | 3.40 / 4.92 | 2.73 / 3.93 | 2.53 / 4.13 | 2.34 / 3.93 | 2.20 / 3.44 | 2.04 / 3.30 |

Second scene, the recommended form beside today:

| Bearing | Today, 30 frames | Recommended, 30 | Today, 60 frames | Recommended, 60 |
| --- | ---: | ---: | ---: | ---: |
| 0° (1% of the refused) | 0.77 / 1.19 | 1.11 / 1.58 | 0.76 / 1.26 | 1.09 / 1.58 |
| 45° | 1.04 / 2.29 | 1.04 / 2.14 | 1.06 / 2.33 | 1.04 / 2.14 |
| 90° | 1.89 / 2.24 | **1.20 / 1.62** | 1.81 / 2.25 | **1.22 / 1.61** |
| 135° | 2.51 / 3.22 | **1.53 / 2.29** | 2.39 / 3.13 | **1.51 / 2.25** |
| 180° | 2.75 / 4.04 | **1.76 / 3.10** | 2.67 / 3.93 | **1.76 / 3.09** |

**At 90° and beyond it pays, nearer to the motion it does not.** At 90, 135 and 180° its median is sooner at 2 m in every cell, and at the cover in every cell but one: a slowing crouched man with the cover 10 m behind him stands there 0.1 s later. At 0° and 45° the crouched men are 0.4 to 0.5 s later at both marks, because today they simply run on. Bearings between 45° and 90° were not run.

### The cells that carry the answer

These ten hold 54% of the refused requests. Second scene, medians at 30 / 60 frames a second, 17 to 20 trials a cell. *Off* is the farthest anyone left the checked ground and *past* the farthest anyone ran past the spot, both frame rates together.

| Gait, bearing, distance | Share | Today: 2 m | Recommended: 2 m | Today: at the cover | Recommended: at the cover | Off, m: today, rec. | Past, m: today, rec. |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Sprint, 90°, 3 m | 12% | 1.95 / 1.79 | 1.16 / 1.19 | 1.96 / 1.98 | 1.33 / 1.33 | 0.47, 0.12 | 0.24, 0.23 |
| Sprint, 135°, 3 m | 8% | 2.55 / 2.31 | 1.56 / 1.58 | 2.69 / 2.49 | 1.72 / 1.59 | 0.31, 0.24 | 0.48, 0.83 |
| Sprint, 180°, 10 m | 8% | 2.74 / 2.63 | 1.77 / 1.78 | 4.68 / 4.45 | 3.58 / 3.58 | 0.38, 0.20 | 0.46, −0.08 |
| Upright run, 135°, 6 m | 5% | 2.52 / 2.38 | 1.44 / 1.38 | 3.33 / 3.34 | 2.25 / 2.19 | 0.83, 0.14 | 0.28, 0.22 |
| Sprint, 135°, 6 m | 5% | 2.41 / 2.30 | 1.54 / 1.40 | 3.29 / 3.14 | 2.34 / 2.20 | 0.14, 0.18 | 0.25, 0.24 |
| Upright run, 90°, 3 m | 5% | 1.89 / 1.84 | 1.22 / 1.27 | 2.00 / 1.95 | 1.39 / 1.35 | 0.34, 0.09 | 0.27, 1.00 |
| Crouched run, 180°, 3 m | 4% | 2.87 / 2.88 | 1.79 / 1.80 | 3.08 / 3.12 | 2.00 / 2.00 | 0.03, 0.11 | 0.34, 0.34 |
| Crouched run, 135°, 6 m | 3% | 2.60 / 2.58 | 1.56 / 1.60 | 3.41 / 3.41 | 2.81 / 2.88 | 0.21, 0.10 | 0.60, 0.65 |
| Upright run, 180°, 10 m | 2% | 2.66 / 2.57 | 1.56 / 1.58 | 4.61 / 4.51 | 3.56 / 3.59 | 0.06, 0.15 | 0.27, 0.25 |
| Slowing upright, 135°, 6 m | 2% | 2.55 / 2.39 | 1.50 / 1.51 | 3.38 / 3.21 | 2.38 / 2.34 | 0.81, 0.14 | 0.48, 0.27 |

- **Hand-back:** in every one of these cells every man had `MOVE`, `TARGET`, `AUTOTARGET` and his speed back, and took the fresh order or went on along his waypoint.
- **Slide:** 0.79 m at an upright stop and 0.59 m at a crouched one, today and with the takeover alike.
- **Straying:** 0.6 to 1.3 m from the straight line, because he runs on for a step or two before he turns.
- **"At the cover" flatters today** at 3 m. It allows 2.2 m to the spot. From a sprint with the cover at 90° today's men stood 0.65 m from the spot, the others 0.20 m.

### What each method is worth

*First scene, unless said otherwise.*

- **Brake, then hop** saves 0.1 s at 2 m and is 0.2 s later at the cover. The brake takes 0.4 s in which he does not turn, and then the hop starts from rest.
- **Carrying the stride** is quick where it works, but in the fights the arc was free for only 17% of the refused: most were changing pace or had something in the way. While he comes round, the shipped look-ahead sees only 0.9 m. One man of 144 passed 0.23 m from a squadmate who had stepped into his arc.
- **The stop with the turn in it** needs only the ground of the stop, about 1 m ahead. It is as quick as the carried upright stride on the whole, and quicker for a cover behind him.
- **An upright run from standstill** pays as well: at the cover 0.6 s sooner than the shipped hop at 3 m, 0.8 to 1.0 s at 6 m and 1.2 s at 10 m.
- **On a Headless Client** the recommended form gained 0.62 s at 2 m and 0.63 s at the cover in the second scene, over half of the weight (run and sprint, 90 to 180°, 3 and 6 m). All 240 were handed back cleanly.

### With something in the way

Second scene. Run and sprint, 90 and 135°, 6 m, both frame rates. *Nearest* is his middle to a squadmate's middle or to the wall's face, over the whole cover move, for both alike. Below zero is inside the wall.

| What stands where | Taken over | Nearest, recommended, m | Nearest, bCombat today, m |
| --- | ---: | ---: | ---: |
| A squadmate in the ground a turning runner sweeps, clear of the stop | 158 of 158 | 0.43 | 0.53 |
| A wall end there | 160 of 160 | 0.34 | 0.33 |
| A wall end in the ground of the stop | 0 of 158 | 0.27 (refused) | 0.24 |
| A squadmate who steps into the way 0.3 s late | 156 of 156, 132 then called off | 0.53 | 0.04 |
| A squadmate 1 m past the spot | 0 of 155 | 0.24 (refused) | 0.63 |
| The face of a wall 0.6 m past the spot | 0 of 159 | −0.25 (refused) | 0.08 |

- **The guards refuse what they should and nothing else.** With the ground free it took over in all 3,586 open lanes, with something just past the spot in none of 314.
- **A refusal does not protect him.** The last three nearest figures of refused men come from what followed the refusal: `doMove`, then a hop from rest that nothing guards past the spot. Two of these 159 men ended inside the wall, 0.25 m at most. Over all three runs of this case it was 5 of 301 refused men and 2 of 441 with bCombat today. That difference may be chance (p = 0.13).
- **That next hop was not quite the shipped one.** The prototype still made him kneel on arrival, look farther ahead and run upright from rest. It ran past the spot as often as the shipped upright hop: by more than 0.5 m in 14 of 1,128, against 63 of 4,411. The open lanes of the second scene had no refusals, so the verdict is not touched.
- **Within the hop itself** he keeps 0.89 m from a squadmate and 0.50 m from a wall end. The nearer figures come after 28 and 12 hops that were called off.
- **A late squadmate costs time.** The hop is called off, he stops, and bCombat's own move takes over. He stands at the cover 0.4 to 1.3 s later than with today's move in six of the eight cells. For a run at 135°, where most got past, it is 0.9 to 1.0 s sooner.
- **Round a corner** (159 trials) he keeps 0.69 m from the wall and is 2 m nearer after 1.15 to 1.76 s, today 1.60 to 2.42 s. He is 0.7 to 0.9 s sooner at the cover. He cuts the corner by up to 0.49 m, bCombat today by up to 0.99 m. This case matters: 38% of the soldiers it would take over in the fights have a corner on their way. It was run at 6 m only.
- **As the last man of a squad on a `MOVE` waypoint** he went back to his waypoint in 120 of 120 trials, as with bCombat today.

### The criteria, one by one

| Criterion | Stop with the turn in it, first scene | Recommended form, second scene |
| --- | --- | --- |
| 1. Reach: half of the refused, a tenth of all requests | 71%, 22% ✓ | 66%, 20% ✓. At 90° or more alone 62%, 19% ✓ |
| 2. Gain: 0.5 s at 2 m, 0.3 s at the cover, no heavy cell later | 0.72–0.75, 0.57–0.66, none later ✓ | 0.67–0.75, 0.68–0.71, none later ✓ |
| 3. Ground: never more than 0.3 m off it | **12 of 4,064 takeovers, most 0.58 m ✗** | 0 of 3,586, most 0.28 m ✓ |
| 3. Refuses or brakes before an obstacle, in every trial | Not past the spot ✗ | Every trial, with the open lanes as control ✓ |
| 3. Corner: in the same cell at most 0.1 m wider than the shipped corner hop from rest, and no nearer to the wall | ✗ in 2 of 8 cells, 0.26 m wider at worst | **✗ in 2 of 8 cells, 0.12 and 0.23 m wider** |
| 4. Hand-back: 99% clean, no jump over 1 m, takes orders and waypoints as today | All, jump 0.17 m ✓ | All, jump 0.17 m ✓ |
| 5. Turning: at most 35° in one frame | 34° ✓ | 34° ✓ |

**How the recommended form came about.** It is the third, and each change was written down before its runs.

1. *The stop with the turn in it* ran past the spot by more than its checked ground allows in 12 takeovers, 1.03 m at most. In a first run 5 men with a lowered rifle also strayed up to 0.45 m sideways, because the check knew only one of two ways such a man stops. With both checked, 916 takeovers stayed within 0.16 m. None of the 445 crouched men refused in the fights had his rifle lowered.
2. *No squadmate past the spot* refused all squadmates, but took over beside a wall, and one man of 140 ended inside it. A driven body goes through walls.
3. *Nothing solid there either* is what is recommended. The recount below found that it had not yet moved a single man, so it was run again as a whole. That is the second scene.

**The corner criterion is missed.** The shipped corner hop from rest ran in the first scene only (with *brake*). It cut its corner by 0.23 to 0.64 m, the recommended form by 0.43 to 0.49 m. In two of eight cells that is more than the 0.1 m allowed. He also comes up to 0.17 m nearer to the wall than that hop in some cells, though never nearer than 0.69 m. Beside bCombat today, in the same missions, he cuts as little or less in all eight. I would not hold the method back for it, but it is a miss.

**The margin on the ground is thin.** He ran up to 1.28 m past the spot from a sprint, and 1.01 m with the cover at 90° or more. The prototype checks 1 m upright and 0.6 m crouched, and the criterion allows 0.3 m more. A build should check 1.3 m and 0.8 m. The reach with that was not asked.

**Why he runs past the spot.** Two stops in a hundred take one step more than the others, for no reason a script can see. That adds 0.6 m crouched and 0.8 m upright. bCombat's hop has the same fault today: its soldiers ran up to 1.75 m past the spot. It looks for solid things 0.45 m round the spot and for men within 0.8 m, and no farther.

## The recommended method, step by step

*The stop with the turn in it, where the ground past the spot is free*: *clear* in the [prototype](probes/moving_start/start/prototype.sqf), on top of the shipped hop. Everything is decided and started in one unscheduled frame on the machine that owns the soldier, and then carried on once a frame.

**Start**

1. The dry run of the hop as shipped. Where `bcombat_fnc_hop_can_join` refuses a moving soldier and the cover lies 90° or more off his motion, the ground of the stop is checked (guards, below). If it is free, he may join. *The prototype had no such limit on the bearing. It follows from the results.*
2. `bcombat_fnc_hop_start` as shipped: `disableAI` for `MOVE`, `TARGET` and `AUTOTARGET`, `forceSpeed 20`, `setUnitPosWeak`.
3. In the same frame `playMoveNow` with the stop of his own posture, `AmovPercMstpSrasWrflDnon` or `AmovPknlMstpSrasWrflDnon`. It is left out when Arma has already begun a stop.
4. While he still slides, `setVectorDir` towards the cover: on every frame up to his first step, then right after each step, at the hop's 170° a second.
5. Once he stands, the same at 300° a second, the shipped rate for a soldier at rest. When 75° or less are left, `playMoveNow` with the run. Its first step comes 0.3 s later, time enough for the rest of the turn. An upright soldier gets the upright run `AmovPercMrunSrasWrflDf`, a crouched one the crouched run. A man in a crouched tactical pace who was asked for the upright run stood for 1.2 s.
6. From there the shipped steering, and the shipped look-ahead made longer: 1.8 m crouched and 2.4 m upright.

**End**

7. The stop follows the stride he is in. Out of an upright run it is the upright stop, asked for 0.85 m before the spot (1.09 m from a sprint). The crouched stop asked of an upright runner carries him 2.1 m.
8. In the same frame `setUnitPosWeak "Middle"` and `playMove "AmovPknlMstpSrasWrflDnon"` behind it, so that he ends on one knee.
9. `bcombat_fnc_hop_end` as shipped: it waits for the stop to settle, gives `doStop` through the cover task while `MOVE` is still off, then gives back `MOVE`, `TARGET`, `AUTOTARGET` and the speed.

**Guards**

- **The ground of the stop**, worked out before anything is ordered. His way until he stands is taken for four moments of his next step, because Arma moves a man far from players every 0.2 s and nothing in a script shows how far into that he is. From each end the straight rest to the cover is added. Every leg goes through the shipped `bcombat_fnc_hop_path_clear`.
- **The paces of a stop**, as measured: full pace for up to 0.38 s after it is asked for, one step at a twelfth of it, then nothing. A man with the rifle lowered raises it first and stands 0.4 s later, now and then only 0.2 s later. Both are checked.
- **The ground past the spot:** straight on from the last leg no man, nothing solid, no step and no water, for 1 m upright and 0.6 m crouched. The farthest overruns were 1.28 m and 0.79 m, so a build should ask for 1.3 m and 0.8 m.
- At least 0.6 m of straight way must be left after the stop.
- All locks, claims and stance rules of the shipped hop stay in front of it, and its look-ahead goes on while he runs.

**When it refuses**, he gets the `doMove` of today:

| Case | Why |
| --- | --- |
| The cover less than 90° off his motion | Nothing gained at 45°, and a crouched man is 0.4 s later. *Not in the prototype* |
| Going down to prone, prone, or getting up | The stop would cut a change of posture. Not tried |
| Anything in his hands but the rifle | Stops and paces were measured with the rifle |
| A wall, a vehicle or a squadmate in the ground of the stop | He cannot be steered while he slides |
| A squadmate, something solid, a step or water just past the spot | One stop in fifty carries him there |
| The straight rest blocked, and no way round one corner either | As the shipped hop |
| Less than 0.6 m of way left after the stop | He would run past the spot |
| Whatever the shipped hop refuses: wounded, too far, roofs, slopes, water | Unchanged |

## Costs for the cover decision

Seconds until he stands at the cover, as a start plus the distance *d* in metres over a pace. Straight lines through the medians at 3, 6 and 10 m, both frame rates together. They meet the medians within 0.1 s, except where marked. The distance counts from where he is when the cover is named. Moving soldiers come from the second scene, the last three rows from the first.

| Soldier | Method | 0° | 45° | 90° | 135° | 180° |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Sprint, 5.05 m/s | Today | d/2.9 − 0.6 | 0.38 + d/3.3 | 1.04 + d/3.4 | 1.83 + d/4.1 | 2.16 + d/4.2 (±0.1) |
| | Recommended | 0.39 + d/4.3 | 0.41 + d/4.2 | 0.60 + d/4.2 | 0.91 + d/4.2 | 1.10 + d/4.0 |
| Upright run, 3.9 m/s | Today | d/2.9 − 0.3 | 0.46 + d/3.4 (±0.1) | 1.05 + d/3.4 | 1.83 + d/4.0 | 2.12 + d/4.1 |
| | Recommended | 0.36 + d/3.9 | 0.37 + d/3.9 | 0.64 + d/4.3 | 0.98 + d/4.5 | 1.03 + d/3.9 |
| Slowing upright, 3 m/s | Today | d/3.0 − 0.2 | 0.43 + d/3.9 (±0.2) | 1.01 + d/3.3 | 1.87 + d/4.1 | 2.12 + d/4.2 (±0.1) |
| | Recommended | 0.35 + d/3.9 | 0.41 + d/3.9 | 0.58 + d/4.0 | 0.92 + d/4.3 | 1.00 + d/3.9 |
| Upright walk, 1.4 m/s | Today | d/3.0 | d/2.9 | 1.02 + d/3.2 | 1.65 + d/4.0 | 2.22 + d/5.0 (±0.1) |
| | Recommended | 0.57 + d/4.1 | 0.58 + d/4.1 | 0.64 + d/3.9 | 0.64 + d/3.8 | 0.90 + d/4.0 |
| Crouched run, 2.9 m/s | Today | d/2.9 − 0.1 | d/2.9 − 0.1 | 1.20 + d/3.4 | 2.06 + d/4.3 | 2.37 + d/4.5 (±0.1) |
| | Recommended | 0.31 + d/2.9 | 0.34 + d/2.9 | 0.56 + d/2.9 | 0.92 + d/3.1 | 0.95 + d/2.9 |
| Slowing crouched, 2.3 m/s | Today | d/3.0 − 0.1 | d/3.0 | 1.29 + d/3.5 | 2.07 + d/4.3 | 2.39 + d/4.7 (±0.1) |
| | Recommended | 0.38 + d/2.9 | 0.41 + d/2.9 | 0.65 + d/2.9 | 0.89 + d/3.0 | 0.99 + d/2.7 |
| Going down to prone | Today | – | – | 2.8 + d/4.1 | 3.1 + d/4.3 | 3.6 + d/5.3 |
| Standing still, upright | Hop as shipped | 1.30 + d/2.8 | 1.42 + d/3.0 | 1.34 + d/2.9 | 1.64 + d/3.2 | 1.63 + d/3.1 |
| | Hop, upright run | 1.06 + d/3.9 | 1.02 + d/3.8 | 1.01 + d/3.8 | 1.06 + d/4.0 | 1.01 + d/3.8 |

- **A short form for today:** a moving soldier starts 1 s late for a cover beside him and 2 s late for one behind him. With the takeover it is 0.6 s beside, 0.9 s at 135° and 1.0 s straight behind.
- **The run behind that start** is about 4 m/s upright and 2.9 m/s crouched. Today's men run upright once they have turned, which is why a crouched man gains little at 10 m.
- *Slowing crouched* is the least certain row. 27% of these men had the rifle lowered when they were asked, and those stand 0.15 to 0.5 s later.
- These are costs in the open, without an enemy. In the fights 65% of the refused held their cover and 15% died on the way.

## What else showed

- **The shipped hop overruns too.** It sends its men up to 1.75 m past the spot. Beyond 0.45 m nothing solid is looked for there, beyond 0.8 m no man, and a driven body goes through both.
- **The shipped look-ahead uses the usual slide**, 0.59 m crouched or 0.85 m upright, and a metre. The longest way to a halt is a full step longer. The prototype looks 1.8 m and 2.4 m ahead.
- **A stop on the side of the cover.** In the first scene the check refused about half of the covers 3 m straight behind, because the soldier, while turning, slid towards the wall he wanted. With the wall farther back it refused none. Turning to the other side would clear it too. *Not tried.*
- **Dead group leaders and the leader rule**: [60 of 62 such requests](#the-three-side-counts) lost their order at once.

## Not measured

| What | Smallest next check |
| --- | --- |
| Any gain in a fight: fewer hits, more covers reached | The [fight probe](probes/moving_start/README.md#fights) with the prototype in four of its nine squads, 32 missions at 80 m with low barriers. First question: does the 0.8 s appear there? |
| ~~The guard at 1.3 and 0.8 m, and the limit at 90°~~ | Asked in the [review](#run-and-read): 58% of the refused and 18% of all requests are left, 53% and 17% if the limit is drawn at 90° itself |
| Bearings between 45° and 90° | Six gaits at 60 and 75°, 6 m, *today* and *clear*: where does the gain begin? |
| Corners at 3 and 10 m, behind him, or for crouched men | The corner lane with those cells, and the shipped corner hop from rest beside it |
| Whether an upright run is hit more than a crouched one | A panel of its own, below |
| The takeover with a crouched run for an upright man | One more method in the lanes: the stop with the turn, then the crouched run |
| A squad whose leader is dead or has just died | The squad lane with the leader killed as the cover is named. `doMove` is lost there, a hop is not |
| A man going down, prone or getting up (9% of the refused) | A pilot that takes over in each phase of the change of posture and looks for a frozen pose |
| Weapons other than the rifle | [blend.sqf](probes/moving_start/start/blend.sqf) with a launcher and a pistol: do the paces and slides hold? |
| Slopes, streets, forest | The dry run of the check on a real map: how often is the stop's ground free there? |
| A soldier near a player, whom Arma moves in finer steps | The lanes with a client beside them. The slides should get shorter and more even |

**What a fight panel for the upright run needs.** Two arms that differ in the run alone, both with the takeover: upright, then a crouch on arrival, against crouched all the way. Count the hits and deaths from the request until he holds, a run and a second, for upright soldiers only. The scenes of Part 1 at 80 and 200 m will do. A refused run in Part 1 took 0.90 hits, with a spread of 1.6, and about 12 runs a mission would qualify. To see a difference of 0.2 hits a run (a fifth) it needs about 180 missions an arm, for 0.1 about 730. The longer exposure of the slower run must stay in the count, so hits a second alone would mislead.

## Run and read

- **Run for this study:** every table of Part 1 and Part 2, the reach of the check in the fights (44 missions, 3,570 requests, 1,096 of them refused), the paces and slides, the guards. In 16 more missions no man stood just past the spot in any of 288 requests it would have taken over. bCombat `cd01b80` unchanged, Arma 2.22.154089, Linux dedicated server and one Headless Client, normal speed, no script error in any mission.
- **Read only:** why the leader rule exists, and that a driven body goes through walls ([`hop.sqf`](../../addons/main/lib/hop.sqf)). Men who ended inside a wall here agree.
- **Inferred:** that the gains of the lanes carry to fights, since today's times agree in both. That a soldier whose way has a corner gains what one on a straight way gains, wherever the corner lanes have no cell.
- **Not run:** the mod's own test suite. Nothing under `addons/` changed.
- **Recounted.** A subagent read Part 1 and Part 2 again from the logs, each with a reader of its own. Medians, weighted gains, ground and hand-back of the first scene came out the same to the second decimal. It found that the recommended form had not been run as such, that its refusals had no control, and that my reader cut the distance to an obstacle short. The second scene and a corrected reader answer these. *The second scene itself was not recounted.*
- **Reviewed 24 December by the coordinator, second scene recounted.** `results.tsv` comes out of the raw logs byte for byte with this reader, four single-cell replays of the first scene pooled in. A reader of the coordinator's own over the second scene's 18 missions gave the same 1,524 cell medians to 0.005 s, the same gains (+0.67 / +0.68 s at 60 frames, +0.75 / +0.71 at 30), the same reach (720 of 1,096 refused, 683 with the cover at 90° or more) and the same ground: none of 3,586 takeovers more than 0.3 m off what the hop had checked, 0.28 m at most. Those 3,586 are the open lanes. With the blocked and squad lanes it is none of 4,180, and the corner lanes are judged [apart](#the-criteria-one-by-one). Where the method loses: it stood at the cover later than today in 17 of 79 cells, which hold 3% of the refused. Sixteen have the cover ahead, at 0° or 45°, by up to 0.6 s at 60 frames, and the limit at 90° leaves them out. The seventeenth is the crouched man with his rifle lowered and the cover 10 m straight behind, 0.1 s later. Part 1's tables and both weight files reproduce from its logs, and a plain count of the raw request lines gives 7,216 requests and 3,640 moving. Two heavy cells were run again on `master` after the old queue wrapper had been taken out of both runners, 16 trials each: sprint at 90° and 3 m gained 0.60 s at 2 m and 0.59 s at the cover, sprint at 135° and 6 m 0.86 and 0.80 s. The funnel of the fights and the first scene were not recounted again.
- **The guard at 1.3 m and 0.8 m, asked in the review.** 16 further fights, four a scene at 60 frames a second, with [the wider dry run](probes/moving_start/README.md#fights): 1,402 requests, 445 of them (31.7%) a moving soldier refused for want of room. Over those same 445:

  | The takeover reaches | Stop free | Past the spot 1 m, crouched 0.6 m | **1.3 m, crouched 0.8 m** |
  | --- | ---: | ---: | ---: |
  | Any bearing | 320 (72%) | 280 (63%) | 272 (61%) |
  | Cover in the 90° cell or beyond, from 67.5° | 288 (65%) | 265 (60%) | **257 (58%), 18% of all requests** |
  | Cover at 90° or more | 255 (57%) | 242 (54%) | 235 (53%), 17% of all requests |

  The wider guard costs 8 men of 280. Where the limit is drawn costs more: the cell of 90° begins at 67.5°, and the lanes were run at 45° and at 90° with nothing between. These 16 fights hold the four scenes in equal parts, the 44 of the report more of the low barriers, so the 63% here is the 66% there.

## Question and scope

*From here on the page is the brief as it was given and the criteria as they were written before each run.*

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

**Added after the recount, before its runs: the finished method itself.** A subagent recounted Part 2 from the logs with a reader of its own. The figures held, but it found a gap. *clear* with its last change had not moved one man: it refused in every trial it was given, and by the recount's geometry the cover's own wall alone made it refuse, with or without the obstacle. So the refusals had no control, and gain, ground and hand-back were known for the form before it only.

- *The panel "final"* sets the cover's wall 2.4 m behind the spot instead of 1.45 m, which leaves the ground past the spot free. It holds *today* and *clear* side by side in the same missions: the six gaits of the fights in all bearings and distances, and every scene with something in the way, the corner, the squad and the ground past the spot. 20 trials a cell, server, 30 and 60 frames a second. Run and sprint at 90, 135 and 180°, 3 and 6 m, once more on a Headless Client.
- *It is judged by the criteria above*, and the verdict on the method rests on this panel alone. The check past the spot counts as shown only if *clear* takes over at 90 and 135° without an obstacle and refuses with one.
- *How near he comes to an obstacle* is now taken until the cover move is over, not only until he first stands, and a place inside a wall counts as less than zero. It is given for *today* over the same time.

## Resume

Answered. Nothing is running and nothing is built into the mod. A plan for it would start from [the method](#the-recommended-method-step-by-step) and the first line of [what is not measured](#not-measured): the fights with the prototype.
