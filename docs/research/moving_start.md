# The soldier who is already moving when he needs cover

[Research queue](README.md) · Brief written 24 December 2026 by the coordinator, answered the same day · Tested ref: `cd01b80` · Branch for the work: `claude/moving_start` from `origin/master`

## Answer

**Yes, a takeover from motion is worth building: let the hop stop him and turn him while he stops.** It reaches two thirds of the moving soldiers who are refused a hop today, one in five of all cover requests. Each of them is 2 m nearer the cover 0.8 s sooner and stands at it 0.6 to 0.7 s sooner. In the lanes it handed back cleanly every time.

**What happens today.** Half of all cover requests in the fights come from a soldier who moves. Six in ten of those are refused for "no room to blend" and given `doMove`, 31% of all requests. For more than eight in ten of them the cover lies beside or behind. They run on, stop, turn on the spot, stand and start again: 2.47 s until they are 2 m nearer, against 1.8 to 1.9 s for a soldier who hops.

**What to do instead.** The hop orders the stop itself, turns him from his first step on and asks for the run when he nearly faces the cover. An upright soldier runs upright and kneels on arrival, a crouched one keeps his crouched run. The table weights the lanes by the refused requests of the fights, at 60 frames a second:

| Method | 2 m nearer, s | At the cover, s | Sooner than today, 2 m / cover | Reaches of the refused |
| --- | ---: | ---: | ---: | ---: |
| bCombat today (`doMove`) | 2.42 | 3.13 | – | – |
| Plain Arma | 2.75 | 4.02 | −0.33 / −0.89 | – |
| Brake, then hop | 2.29 | 3.36 | +0.10 / −0.22 | not asked |
| Carry the stride, crouched run | 1.91 | 2.95 | +0.50 / +0.19 | 17% by the stride alone |
| Carry the stride, upright run | 1.72 | 2.53 | +0.68 / +0.60 | 17% by the stride alone |
| Stop with the turn in it | 1.65 | 2.48 | +0.75 / +0.66 | 71% |
| **The same, with the ground past the spot free** | **1.68** | **2.50** | **+0.73 / +0.64** | **66%** |

At 30 frames the last line reads +0.74 and +0.61. Over the requests it would really take over the gain is 0.80 to 0.82 s at 2 m and 0.64 to 0.70 s at the cover. Over all refused requests, with those left to Arma counted as no gain, it is 0.51 s and 0.42 to 0.46 s.

**For which requests.** A cover more than about 70° off his motion. Nearer to it the gain is nil, and those are only 8% of the refused.

**What speaks against it, or is not known.**

- **No fight was run with it.** All gains come from flat lanes without an enemy.
- **Part of the gain is the upright run.** Between the two carried strides it makes 0.2 s at 2 m and 0.4 s at the cover. Whether an upright man is hit more often is [not measured](#not-measured).
- **The first form failed my own criterion for the ground**, in 12 of 4,064 takeovers. The recommended form is the third, with two guards added after such failures ([below](#the-criteria-one-by-one)).
- **A crouched man gains less.** With the cover 10 m away he is only 0.1 to 0.3 s sooner there.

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

*Run: 80 missions of single soldiers in flat lanes, 36,744 trials in 2,040 cells, 36,594 of them valid. All missions passed. The 150 others never reached a steady gait, most of them sprinters. Every cell has at least 16 valid trials. One more mission, without the mod, had its soldiers stuck in the drag pose and was run again. Every cell is a line of [results.tsv](probes/moving_start/results.tsv) with the command that replays it. The server held 30 and 60 frames a second. The Headless Client runs at about 50 whatever it is told.*

**Calibration.** Before the cover was named every counted man had kept his gait's pace and one course for a second. The lanes repeat the fights: bCombat today takes 2.42 to 2.48 s to be 2 m nearer there, weighted by the refused requests, and 2.47 s in the fights.

### By bearing

Medians of the cells, weighted by the refused requests of the fights, 60 frames a second. In each pair: 2 m nearer / standing at the cover, in seconds.

| Bearing | Share of the refused | Plain Arma | Today | Brake, hop | Carry, crouched | Carry, upright | **Recommended** |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 45° | 7% | 1.32 / 3.09 | 1.15 / 2.21 | 1.66 / 3.12 | 1.08 / 2.42 | 0.90 / 1.97 | 1.15 / 2.24 |
| 90° | 27% | 1.99 / 3.27 | 2.05 / 2.40 | 1.91 / 2.50 | 1.64 / 2.19 | 1.22 / 1.66 | **1.31 / 1.74** |
| 135° | 39% | 2.91 / 4.27 | 2.59 / 3.32 | 2.52 / 3.52 | 1.99 / 2.96 | 1.90 / 2.67 | **1.74 / 2.50** |
| 180° | 26% | 3.40 / 4.92 | 2.73 / 3.93 | 2.53 / 4.13 | 2.34 / 3.93 | 2.20 / 3.44 | **2.13 / 3.38** |

### The cells that carry the answer

These ten hold 54% of the refused requests. Times are medians at 30 / 60 frames a second. *Off* is the farthest anyone left the checked ground and *past* the farthest anyone ran past the spot, both caps together.

| Gait, bearing, distance | Share | Today: 2 m | Recommended: 2 m | Today: at the cover | Recommended: at the cover | Off, m: today, rec. | Past, m: today, rec. |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Sprint, 90°, 3 m | 12% | 2.12 / 1.98 | 1.22 / 1.19 | 1.75 / 2.12 | 1.31 / 1.30 | 0.61, 0.12 | 1.03, 0.26 |
| Sprint, 135°, 3 m | 8% | 2.47 / 2.52 | 1.59 / 1.50 | 2.57 / 2.62 | 1.65 / 1.68 | 0.14, 0.20 | 0.26, 0.26 |
| Sprint, 180°, 10 m | 8% | 2.58 / 2.59 | 1.79 / 1.78 | 4.38 / 4.46 | 3.60 / 3.59 | 0.05, 0.21 | 0.27, −0.08 |
| Upright run, 135°, 6 m | 5% | 2.34 / 2.41 | 1.49 / 1.53 | 3.33 / 3.34 | 2.34 / 2.34 | 0.45, 0.15 | 0.90, 0.24 |
| Sprint, 135°, 6 m | 5% | 2.39 / 2.39 | 1.56 / 1.41 | 3.29 / 3.29 | 2.38 / 2.23 | 0.04, 0.19 | 0.20, 0.25 |
| Upright run, 90°, 3 m | 5% | – / 2.14 | 1.19 / 1.21 | 1.85 / 1.98 | 1.36 / 1.37 | 1.23, 0.09 | 1.67, 0.50 |
| Crouched run, 180°, 3 m | 4% | 2.87 / 2.72 | 2.12 / 2.50 | 3.06 / 2.92 | 2.32 / 2.70 | 0.03, 0.09 | 0.20, 0.52 |
| Crouched run, 135°, 6 m | 3% | 2.60 / 2.62 | 1.63 / 1.59 | 3.41 / 3.53 | 2.84 / 2.80 | 0.82, 0.13 | 0.92, 0.40 |
| Upright run, 180°, 10 m | 2% | 2.68 / 2.55 | 1.54 / 1.60 | 4.64 / 4.43 | 3.55 / 3.59 | 0.06, 0.16 | 0.22, 0.20 |
| Slowing upright, 135°, 6 m | 2% | 2.33 / 2.45 | 1.42 / 1.48 | 3.21 / 3.38 | 2.22 / 2.38 | 0.19, 0.11 | 0.19, 0.72 |

In every one of these cells every man had `MOVE`, `TARGET`, `AUTOTARGET` and his speed back, took the fresh order or went on along his waypoint. He slides 0.79 m at an upright stop and 0.59 m at a crouched one, today and with the takeover alike. He strays about 1 m from the straight line, because he runs on for a step or two before he turns.

### What each method is worth

- **Brake, then hop** saves 0.1 s at 2 m and is 0.2 s later at the cover. The brake takes 0.4 s in which he does not turn, and then the hop starts from rest. For a crouched man with the cover 3 m behind him it is as good as anything (1.8 to 1.9 s).
- **Carrying the stride** is quickest where it works, but in the fights the arc was free for only 17% of the refused: most were changing pace or had something in the way. While he comes round, the shipped look-ahead sees only 0.9 m. One man of 144 passed 0.23 m from a squadmate who had stepped into his arc.
- **The stop with the turn in it** needs only the ground of the stop, about 1 m ahead. It is as quick as the carried upright stride on the whole, and quicker for a cover behind him.
- **An upright run from standstill** pays as well: at the cover 0.6 s sooner than the shipped hop at 3 m, 0.8 to 1.0 s at 6 m and 1.2 s at 10 m.
- **On a Headless Client** the stop with the turn gained 0.66 s at 2 m and 0.51 s at the cover, over half of the weight (cells at 3 and 6 m, run and sprint).

### With something in the way

Run and sprint, 90 and 135°, 6 m, both frame rates. *Nearest* is his middle to a squadmate's middle or to the wall's face, in the hop that took him over. The first four rows ran without the guard for the ground past the spot. It changes nothing there.

| What stands where | Taken over | Left to bCombat today | Nearest, m | bCombat today, nearest, m |
| --- | ---: | ---: | ---: | ---: |
| A squadmate in the ground a turning runner sweeps, clear of the stop | 143 of 143 | 0 | 0.89 | 0.02 |
| A wall end there | 143 of 143 | 0 | 0.51 | 0.35 |
| A wall end in the ground of the stop | 0 of 141 | 141 | – | 0.34 |
| A squadmate who steps into the way 0.3 s late | 143 of 143, 128 then called off | 0 | 0.62 | 0.06 |
| A squadmate 1 m past the spot | 0 of 144 | 144 | – | 0.80 |
| The face of a wall 0.6 m past the spot | 0 of 142 | 142 | – | 0.00 |

- **A late squadmate costs time.** The hop is called off, he stops, and bCombat's own move takes over. He then stands at the cover 0.5 to 1.1 s later than with today's move alone, in seven of the eight cells.
- **Round a corner** (143 trials) he keeps 0.67 m from the wall and is 2 m nearer after 1.17 to 1.59 s, today 1.63 to 2.55 s. He cuts the corner by up to 0.49 m, as the shipped corner hop does (0.64 m). One man was called off at the corner and slid 0.82 m past it.
- **As the last man of a squad on a `MOVE` waypoint** a man taken over by the first form went back to his waypoint in 54 of 54 trials at each frame rate, as with bCombat today.

### The criteria, one by one

| Criterion | Stop with the turn in it | Recommended form |
| --- | --- | --- |
| 1. Reach: half of the refused, a tenth of all requests | 71%, 22% ✓ | 66%, 20% ✓ |
| 2. Gain: 0.5 s at 2 m, 0.3 s at the cover, no heavy cell later | 0.72–0.75, 0.57–0.66, none later ✓ | 0.73–0.74, 0.61–0.64, none later ✓ |
| 3. Ground: never more than 0.3 m off it | **12 of 4,064 takeovers, most 0.58 m ✗** | 0 of 3,148, most 0.27 m ✓ |
| 3. Refuses or brakes before an obstacle, in every trial | Not past the spot ✗ | Refuses all 286 past the spot. In the swept ground as the first form ✓ |
| 4. Hand-back: 99% clean, no jump over 1 m, takes orders and waypoints as today | All of them, jump 0.17 m ✓ | All of them, jump 0.17 m ✓ |
| 5. Turning: at most 35° in one frame | 34° ✓ | 34° ✓ |

**How the recommended form came about.** It is the third, and each change was written down before its runs.

1. *The stop with the turn in it* ran past the spot by more than its checked 0.45 m allows in 12 takeovers, 1.03 m at most. In a first run 5 men with a lowered rifle also strayed up to 0.45 m sideways, because the check knew only one of two ways such a man stops. With both checked, 916 takeovers stayed within 0.16 m. None of the 445 crouched men refused in the fights had his rifle lowered.
2. *No squadmate past the spot* refused all 141 squadmates, but took over beside a wall, and one man of 140 ended inside it. A driven body goes through walls.
3. *Nothing solid there either* is what is recommended. It was run against the obstacles only. The lanes of the table ran with form 2, whose soldiers move the same way. In that scene form 3 would refuse the covers at 90°, because the wall they belong to stands 0.94 m past the spot. In the fights this ground was free for 92% of those the stop could take over.

**One miss remains.** Round corners the criterion allowed 0.1 m more than the shipped corner hop. The man who slid 0.82 m missed that by 0.08 m.

**Why he runs past the spot.** Two stops in a hundred take one step more than the others, for no reason a script can see. That adds 0.6 m crouched and 0.8 m upright. bCombat's hop has the same fault today: its soldiers ran up to 1.68 m past the spot. It looks for solid things 0.45 m round the spot and for men within 0.8 m, and no farther.

## The recommended method, step by step

*The stop with the turn in it, where the ground past the spot is free*: *clear* in the [prototype](probes/moving_start/start/prototype.sqf), on top of the shipped hop. Everything is decided and started in one unscheduled frame on the machine that owns the soldier, and then carried on once a frame.

**Start**

1. The dry run of the hop as shipped. Where `bcombat_fnc_hop_can_join` refuses a moving soldier, the ground of the stop is checked (guards, below). If it is free, he may join.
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
- **The ground past the spot:** straight on from the last leg no man, nothing solid, no step and no water, for 1 m upright and 0.6 m crouched. The farthest overruns were 1.11 m and 0.78 m, so a build may as well ask for 1.1 m and 0.8 m.
- At least 0.6 m of straight way must be left after the stop.
- All locks, claims and stance rules of the shipped hop stay in front of it, and its look-ahead goes on while he runs.

**When it refuses**, he gets the `doMove` of today:

| Case | Why |
| --- | --- |
| Going down to prone, prone, or getting up | The stop would cut a change of posture. Not tried |
| Anything in his hands but the rifle | Stops and paces were measured with the rifle |
| A wall, a vehicle or a squadmate in the ground of the stop | He cannot be steered while he slides |
| A squadmate, something solid, a step or water just past the spot | One stop in fifty carries him there |
| The straight rest blocked, and no way round one corner either | As the shipped hop |
| Less than 0.6 m of way left after the stop | He would run past the spot |
| Whatever the shipped hop refuses: wounded, too far, roofs, slopes, water | Unchanged |

## Costs for the cover decision

Seconds until he stands at the cover, as a start plus the distance *d* in metres over a pace. Straight lines through the medians at 3, 6 and 10 m, both frame rates together. They meet the medians within 0.1 s, except where marked. The distance counts from where he is when the cover is named.

| Soldier | Method | 0° | 45° | 90° | 135° | 180° |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Sprint, 5.05 m/s | Today | d/2.7 − 0.8 | d/2.7 − 0.4 | 1.05 + d/3.3 | 1.88 + d/4.2 | 2.21 + d/4.5 |
| | Recommended | 0.39 + d/4.3 | 0.39 + d/4.1 | 0.57 + d/4.1 | 0.88 + d/4.0 | 1.68 + d/5.5 (±0.2) |
| Upright run, 3.9 m/s | Today | d/2.9 − 0.3 | d/2.6 − 0.3 (±0.1) | 1.03 + d/3.3 | 1.88 + d/4.1 | 2.17 + d/4.3 |
| | Recommended | 0.37 + d/3.9 | 0.38 + d/3.9 | 0.62 + d/4.2 | 0.87 + d/4.1 | 1.67 + d/5.4 |
| Slowing upright, 3 m/s | Today | d/2.9 − 0.4 | d/3.0 − 0.2 | 0.63 + d/2.9 (±0.2) | 1.91 + d/4.3 | 2.22 + d/4.3 |
| | Recommended | 0.40 + d/3.9 | 0.44 + d/4.0 | 0.62 + d/4.1 | 0.87 + d/4.2 | 2.14 + d/7.8 (±0.4) |
| Crouched run, 2.9 m/s | Today | d/2.9 − 0.1 | d/2.9 − 0.1 | 0.89 + d/3.1 (±0.1) | 2.07 + d/4.2 | 2.27 + d/4.3 |
| | Recommended | 0.32 + d/2.9 | 0.35 + d/2.9 | 0.58 + d/2.9 | 0.89 + d/3.1 | 1.51 + d/3.5 (±0.2) |
| Going down to prone | Today | – | – | 2.8 + d/4.1 | 3.1 + d/4.3 | 3.6 + d/5.3 |
| Standing still, upright | Hop as shipped | 1.30 + d/2.8 | 1.42 + d/3.0 | 1.34 + d/2.9 | 1.64 + d/3.2 | 1.63 + d/3.1 |
| | Hop, upright run | 1.06 + d/3.9 | 1.02 + d/3.8 | 1.01 + d/3.8 | 1.06 + d/4.0 | 1.01 + d/3.8 |

- **A short form for today:** a moving soldier starts 1 s late for a cover beside him and 2 s late for one behind him. With the takeover it is 0.6 s beside, 0.9 s at 135° and 1.7 s straight behind.
- The start of the recommended method straight behind is uneven because the check refuses about half of the covers 3 m behind, and those men cost what they cost today.
- These are costs in the open, without an enemy. In the fights 65% of the refused held their cover and 15% died on the way.

## What else showed

- **The shipped hop overruns too.** It sends its men up to 1.68 m past the spot, and 1 in 100 by more than 0.6 m. Beyond 0.45 m nothing solid is looked for there, beyond 0.8 m no man, and a driven body goes through both.
- **The shipped look-ahead uses the usual slide**, 0.59 m crouched or 0.85 m upright, and a metre. The longest way to a halt is a full step longer. The prototype looks 1.8 m and 2.4 m ahead.
- **A stop on the side of the cover.** Straight behind at 3 m, the check mostly refused because the soldier, while turning, slid towards the wall he wanted. Turning to the other side would clear it. *Not tried.*
- **Dead group leaders and the leader rule**: [60 of 62 such requests](#the-three-side-counts) lost their order at once.

## Not measured

| What | Smallest next check |
| --- | --- |
| Any gain in a fight: fewer hits, more covers reached | The [fight probe](probes/moving_start/README.md#fights) with the prototype in four of its nine squads, 32 missions at 80 m with low barriers. First question: does the 0.8 s appear there? |
| Whether an upright run is hit more than a crouched one | A panel of its own, below |
| The takeover with a crouched run for an upright man | One more method in the lanes: the stop with the turn, then the crouched run |
| A squad whose leader is dead or has just died | The squad lane with the leader killed as the cover is named. `doMove` is lost there, a hop is not |
| A man going down, prone or getting up (9% of the refused) | A pilot that takes over in each phase of the change of posture and looks for a frozen pose |
| Weapons other than the rifle | [blend.sqf](probes/moving_start/start/blend.sqf) with a launcher and a pistol: do the paces and slides hold? |
| Slopes, streets, forest | The dry run of the check on a real map: how often is the stop's ground free there? |
| A soldier near a player, whom Arma moves in finer steps | The lanes with a client beside them. The slides should get shorter and more even |

**What a fight panel for the upright run needs.** Two arms that differ in the run alone, both with the takeover: upright, then a crouch on arrival, against crouched all the way. Count the hits and deaths from the request until he holds, a run and a second, for upright soldiers only. The scenes of Part 1 at 80 and 200 m will do. A refused run in Part 1 took 0.90 hits, with a spread of 1.6, and about 12 runs a mission would qualify. To see a difference of 0.2 hits a run (a fifth) it needs about 180 missions an arm, for 0.1 about 730. The longer exposure of the slower run must stay in the count, so hits a second alone would mislead.

## Run and read

- **Run for this study:** every table of Part 1 and Part 2, the reach of the check in the fights (60 missions, 4,592 requests), the paces and slides, the guards. bCombat `cd01b80` unchanged, Arma 2.22.154089, Linux dedicated server and one Headless Client, normal speed, no script error in any mission.
- **Read only:** why the leader rule exists, and that a driven body goes through walls ([`hop.sqf`](../../addons/main/lib/hop.sqf)). One guarded man ended inside a wall here, which agrees.
- **Inferred:** that the gains of the lanes carry to fights, since today's times agree in both. That form 3 moves as form 2 does.
- **Not run:** the mod's own test suite. Nothing under `addons/` changed.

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
