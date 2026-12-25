# The upright first hop from standing

[What the body can deliver](../decision_roadmap.md#what-the-body-can-deliver) · **Built** 25 December 2026, [adopted](body_adoption.md) after the maintainer watched it: the mod does this by default and the dev switch is gone · Base `5d9d15ae` · Work `claude/body_upright_start`

## In short

- With the dev feature `bcombat_dev_body` on, a soldier who stands upright when he needs cover runs there upright and kneels at the spot. With it off nothing changes.
- **Lanes: the gain is there.** He is at the cover 0.9 s sooner from an idle animation and 1.1 to 1.2 s from a ready stance.
- **Ambush of a halted squad: he is not hit more on the way, but the second he gains saves nobody.** 96 missions, 983 runs: 1.97 hits until he holds against 2.29, dead 10 s after asking 57% in both arms. By the rule written beforehand the part stays. Afterwards he is hit more at the cover, so that after 20 s the hits are equal, and at 80 m he fires less. The squads lose as many men either way.
- **Since then the arrival was repaired:** he stopped short of the spot, beside his cover. With [one more stride where that happens](arrival_at_cover.md) a fresh panel of 96 missions gives 0.41 fewer hits in 20 s and 6 points fewer dead.
- **24 against 24: hardly anybody is reached,** about one run in 150. No panel can judge it there.
- **Recommendation:** keep it in the dev feature, with the repaired arrival, and play it.

## Decision and scope

A soldier who stands upright and needs cover loses time to the crouch. A hop puts him into the crouched run: 0.98 s to his first half metre against 0.40 s upright, and then 2.9 m/s against 3.9 ([body study](../research/body_floor.md), [lanes](../research/moving_start.md)). In lanes the upright run had him at the cover 0.6 s sooner over 3 m and 0.8 to 1.0 s over 6 m.

With the dev feature `bcombat_dev_body` on, the first hop of a run to cover shall start in the upright run if he stands upright when it starts, and end on one knee at the spot, as a [takeover](moving_start_build.md) of an upright runner does. A script variable of its own, `bcombat_hop_upright_start`, takes the part out for a benchmark. With the dev feature off nothing changes.

The known risk is that more of him shows while he runs, so that he is hit more often. That is what the runs have to answer.

**Unchanged:** which cover is chosen, who may hop, crouched and prone soldiers, later hops of the same run, launches, routes (a long route is run upright already), a mission's stance order.

## Evidence before implementation

**Whom it reaches, counted in records that were already there.** First orders of cover requests, `bench_teamfight` missions of the takeover's panels and ambush missions of its two arms, all without the upright start.

| Fights | Requests a mission | First hop from standing upright | of these on a route, upright already | One straight leg, crouched today |
| --- | --- | --- | --- | --- |
| Broken ground, 24 against 24, attackers, 40 missions | 39.9 | 1.35 | 1.07 | **0.15** |
| The same, defenders | 49.3 | 1.00 | 0.68 | **0.10** |
| Village, 24 against 24, both sides, 40 missions | 56.3 | 1.58 | 1.30 | **0.20** |
| Ambush of a walking squad, 48 missions | 62.3 | 6.3 | 0.6 | **2.3** |

- "One straight leg" leaves out soldiers already on their way down to a knee, half of the upright ones in the ambush, and ways round a corner (0.23 a mission on broken ground, 0.9 in the ambush).
- **In 24 against 24 it is one run in 350.** Men there stand upright only before contact. No panel of any size in reach can show what it does to the lives of either side. The screen of fights is therefore a check that nothing breaks and a count of the reach, not a verdict.
- **It belongs to the first seconds of contact:** a squad that stands somewhere and is fired at. That scene is missing from the benchmarks, so the ambush gets one: the same squads, halted.
- Another group is at least as large in the walking ambush: upright soldiers in *motion* with the cover ahead, whose first hop puts them into the crouched run as well. They are about 3 a mission. It is not part of this work. See [what is left](#results-and-handoff).

**Verify in lanes**

- An idle animation. Soldiers who have stood for some seconds are in one (18 of 25 in two halted missions), and leaving it takes 1.8 to 2.3 s whatever is played. The gain might drown in it.
- A soldier who has just begun to go down on one knee. If the upright run is quicker for him as well, the reach in the ambush doubles.
- The ground past the spot: an upright stop now and then takes one step more, up to 1.28 m past it.

## Proposed change

| Situation | Expected result | Reason |
| --- | --- | --- |
| First hop, he stands upright and still, rifle in hand, one straight leg, 1.3 m past the spot free | Upright run, upright stop, on one knee | The first step comes 0.4 to 0.6 s sooner |
| The same, a solid thing stands 0.4 to 1.3 m past the spot | The same | Most cover has one there, see below |
| A solid thing closer than that, a man, a step or water within 1.3 m past the spot, or an obstacle that only an upright body meets | The crouched hop of today | A crouched stop runs 0.8 m on at most |
| The way needs a corner | The crouched hop of today | The corner's clearances were measured for the crouched run, whose turn is a third tighter |
| Crouched, prone or on his way down | The crouched hop of today | Getting up costs more than it gains |
| Moving, cover beside or behind him | The takeover | Has its own rule |
| Mission stance UP, MIDDLE, DOWN | As today | The mission's word |
| Later hop of the same run, launch, route | As today | He is under fire by then, and mostly down |
| Dev feature off | As the last release | |

- **Where:** `bcombat_fnc_hop_upright_wanted` in `predicates.sqf` says whether he may. `bcombat_fnc_hop_probe` asks it for a first hop only, takes the upright gait, checks the ground past the spot with the takeover's check, and answers as for anyone else where that fails. `bcombat_fnc_hop_start` probes a plan again that has grown old, and one whose soldier has begun to kneel meanwhile.
- **Stop, look-ahead and kneel** are the takeover's: the stop follows the stride he is in, he looks 2.4 m ahead, and "Middle" is asked for as he arrives.
- **The ground past the spot, in three versions.** With 1.3 m free of everything, as the takeover asks, a pilot of four ambush missions refused more soldiers (33) than it let in (18): most cover is a barrier half a metre behind the spot. The second version braked half a metre earlier there. It [failed the first block](#the-first-version-failed-its-panel). The third aims at the spot and asks for 0.4 m free of solid things. One stop in 70 then ends 0.2 to 0.4 m inside the barrier, against one in 360 with the crouched hop, which looks for nothing past the spot.
- **Ownership:** no new issuer and no new state. The hop owns `MOVE`, speed and stance as today and gives them back on the same path. Locality transfer ends a hop as today.
- **Rejected:** the upright run for every first hop (a crouched man takes longer to rise than he gains on a short way), and an upright start that goes on crouched (the crouched run asked of an upright runner costs him the second it was to save).

## Implementation and verification

| Step | Files | Check and expected outcome |
| --- | --- | --- |
| Mechanical: the check past the spot becomes a function of its own | `lib/hop.sqf` | `test_moving_start` unchanged and green |
| The upright start | `lib/hop.sqf`, `lib/predicates.sqf` | New test `test_upright_start`: off, on, each refusal in the table, an early end, everything given back. 10 of 10 |
| Lanes | `bench_moving_start`: soldiers who stand, who idle and who are going down, 0 to 180° and 3, 6, 10 m | Below |
| Ambush, halted squad, arms alternating | `fights/fight.sqf --halt`, `fights/upright_arms.sqf` | Below |
| 24 against 24 | `bench_teamfight`, broken ground, one block | Below |

### Criteria, written before the runs

**1. Lanes**, 30 and 60 frames a second. A soldier standing still is at the cover at least 0.4 s sooner, pooled over bearings and lengths. No bearing is slower by more than 0.1 s. Nobody runs more than 1.3 m past the spot. Everybody is released. Idle and going down: included where they gain, left out where they lose. If the first line fails, the work stops there. The same runs give the takeover's lanes on its final code.

**2. The ambush is the deciding panel.** Squads halted in a wedge, ambushed at 80 m and at 40 m, half of the missions each, 60 frames a second. In every second squad the predicate answers no, and squads change places from mission to mission. In both arms the same dry run says who would start upright, and only those runs are compared, whatever became of them.

Named beforehand, for each run:

- hits from the request until he holds, dies or gives up
- dead 10 s after the request
- hits in the 20 s after the request, for the reason below

Blocks of 24 missions, four at most. After each block the intervals are drawn by whole squads at 98.75%, so that four looks together keep 95%.

- **Harm:** one of the three has its whole interval above nought. The panel stops, and the upright start is switched off in the code.
- **No harm that matters:** the interval of the hits until he holds ends below a fifth of the control's mean, and that of the deaths below +0.08. The panel stops, and the part stays.
- **Open:** neither after four blocks. Reported as open with its intervals.

**3. One block of 24 against 24**, ten missions a side, one-sided: both sides have the dev feature, and the upright start belongs to the attackers in one arm and to the defenders in the other. Its purpose is reach and faults. Attackers alive, defenders alive and total deaths are reported for both and decide nothing.

### Does the measure of exposure take in when Arma looks again?

Another contributor found that beyond 50 m Arma tests a soldier's sight of a man again only when the seconds since the last test plus ten times the metres either has moved reach 20 (not yet checked by the coordinator). Within 50 m it looks at once. For this comparison it means:

- **On the way** both arms are looked at again after every 2 m, so at the same places. The upright man is there sooner, and more of him shows. Hits counted from the request, a run and not a second, contain both.
- **At the spot** he may stay "seen" behind his cover until 20 s have passed, because he no longer moves. Fire that a sighting on the way brings then falls after the hold, where the first measure does not count. Hence the third: hits in the 20 s after the request.
- **At 40 m** the rule does not apply. Two distances show whether the answer hangs on it.
- What it leaves out: whom the shooters would have fired at otherwise. An upright runner may draw fire off his squad or onto it. The dead of a whole squad cannot be compared in this design, since every squad has one arm but only some of its men are in the comparison. They are reported by squad all the same.

## Results and handoff

### The first version failed its panel

Block 1, 24 missions, build `c5f921f7`, 129 control runs and 117 with the upright start: hits until he holds 2.05 and 2.03, dead after 10 s 0.54 and 0.48, **hits in 20 s after asking 2.67 and 3.50, +0.83 [+0.04, +1.67]**. By the rule above that is harm, and the panel stopped.

Looked at afterwards, the hits came after he held: 0.20 a second against 0.06. And they came where he stood short of his spot because of the earlier brake: 0.27 a second and 39% dead within 10 s for the 54 who held more than 0.3 m from it, 0.07 and 5% for the 21 who held closer, as in the control. So the earlier brake was taken out. That reading was made after the fact, so the new version gets a panel of its own, with fresh missions, the same measures and the same rule.

### Lanes

`ab --base master --head HEAD -k bench_moving_start --repeat 4`, 12 soldiers a cell, a build a cell, five bearings and three lengths: `ab1-e6e68336e8fb` (60 frames) and `ab1-09438a79d0e5` (30). Seconds sooner than `master`, every cell counted the same:

| He | 2 m nearer, 60 / 30 | At the cover, 60 / 30 | Past the spot by more than 0.5 m, of 360 | `master`, of 360 |
| --- | ---: | ---: | ---: | ---: |
| stands ready | +0.87 / +0.92 | +1.14 / +1.20 | 5, at most 0.82 m | 2, at most 0.57 m |
| is in an idle animation | +0.64 / +0.63 | +0.92 / +0.90 | 4, at most 0.64 m | 1, at most 0.60 m |
| is going down on a knee, left crouched | 0.00 | 0.00 | – | – |

- **By bearing** the gain at the cover is 0.8 to 1.0 s from idle and 0.9 to 1.4 s from ready. No bearing loses. All 720 arrived, knelt and were released.
- **The idle animation does not drown the gain.** An aware squad that stands is in one nearly always. The gain from it is smaller than from a ready stance, and still 0.9 s at the cover.
- **Going down on a knee he stays with the crouched run.** Sent upright he was 0.18 s later at 2 m, and 0.11 s later at the hold (`ab1-498f97a1a929`).
- **A barrier 0.4 m past the spot**, final code, 360 soldiers a build (`ab1-d9506880c342`): +0.64 s at 2 m, +0.91 s at the cover. Five ended 0.2 to 0.4 m inside it, one with `master`.
- **Tried and dropped: the crouched stop, asked 2.1 m before the spot,** so that he would kneel as he arrives. He held 0.2 s sooner in the median, but ended anywhere from 1.6 m short to 0.8 m past.
- The takeover's lanes on its final code are in [its record](moving_start_build.md#lanes). The changes since those runs touch the upright start alone.

### The panel

Build `1021816b`, missions 5000 to 5095, four blocks, 48 missions each at 80 and at 40 m, no failure. Hits until he holds, dies or gives up. Intervals 98.75%.

| | Control, 491 runs | Upright start, 492 | Difference |
| --- | ---: | ---: | ---: |
| **Hits until he holds** | 2.29 | 1.97 | −0.32 [−0.62, −0.02] |
| **Dead 10 s after asking** | 0.57 | 0.57 | −0.01 [−0.08, +0.07] |
| **Hits in 20 s after asking** | 3.14 | 3.18 | +0.04 [−0.34, +0.41] |
| 2 m nearer, median | 2.13 s | 1.56 s | −0.58 [−0.64, −0.52] |
| Holds within 4 s | 33% | 54% | +21 points [+14, +28] |
| Holds at all | 47% | 56% | +9 points [+1, +16] |
| Men lost of six, whole squad | 5.79 | 5.82 | +0.03 [−0.06, +0.11] |

| | 80 m, control | 80 m, upright | 40 m, control | 40 m, upright |
| --- | ---: | ---: | ---: | ---: |
| Hits until he holds | 1.93 | 1.46 | 2.65 | 2.53 |
| Dead 10 s after asking | 0.44 | 0.43 | 0.69 | 0.71 |
| Hits in 20 s after asking | 2.60 | 2.84 | 3.67 | 3.57 |

**By the rule:** the hits' interval ends below a fifth of the control's mean (+0.46) and that of the deaths below +0.08. No harm that matters, after the fourth block. The first three were open.

**What the rule did not ask, looked at afterwards, 95%:**

- **Hits at the cover, in the first 10 s of holding, are nearly twice as frequent:** 0.16 a second against 0.09. The share dead by then is 30% against 18% of those who held. Part of that is that he holds earlier in the ambush, when it is hottest.
- **At 80 m he ends no better off:** dead 20 s after asking 55% against 48%, +7 points [−1, +16], and 3.4 shots in those 20 s against 6.0, −2.6 [−3.8, −1.3]. At 40 m neither differs clearly.
- **What a watch of eight more missions shows, 34 and 37 men who held:** at the moment he holds he is still standing in half the cases, and kneels 0.3 to 0.5 s later. Four to eight seconds in he lies prone 74% of the time against 50%, from where he cannot shoot over a low barrier. He also stands 0.3 m from his spot in the median, against 0.1 m.
- **Distance from the spot goes with the hits:** 0.23 a second beyond 0.3 m, 0.11 within. It was the same in the version with the earlier brake. *Why a third of a metre should matter is not explained,* and it may be the kind of cover and not the distance.

**What the scene is:** a halted squad in the open under three aimed rifles. It loses nearly all its men in both arms, so it can show what happens to a run, and hardly what the squad gains.

**Sight tests and exposure.** At 80 m, where Arma looks again only after 2 m or 20 s, the hits do move from the way to the cover: 0.47 fewer before the hold and 0.23 *more* over 20 s. At 40 m, where it looks at once, both differences are near nought. That is what the rule predicts for a man who is seen on the way and then sits still. The panel does not prove it: at 80 m he also lives to the hold more often.

### 24 against 24

`ab1-60b07acb58ec`, one block, ten missions with the upright start for the attackers and ten for the defenders, the rest of the switch on for all. No fault, no script error.

| | Attackers have it | Defenders have it |
| --- | ---: | ---: |
| First hops from upright and still, one straight leg, their own side, ten missions | 5 | 1 |
| Attackers lost, of 24 | 2.7 | 5.0 |
| Defenders lost | 20.8 | 20.2 |
| Dead in all | 23.5 | 25.2 |

**The difference in attackers alive, +9 points ± 6, is luck.** It is three standard errors, and five runs in ten missions cannot have saved 23 men. It is worth remembering when another panel of this size shows three.

### Tests

`test_upright_start` 10 of 10 and the full suite passes with a Headless Client, without a script error, at the first attempt. `test_moving_start` shares its helpers now: 9 of 10 beside the new test, then 20 of 20 alone. The one failure ("no room to blend" where the ground past the spot should have refused him) fits the tactical pace, which a run passes through, and was not seen as it happened. The fixture now waits until he is past that pace. 10 of 10 since.

### Handoff

- **Branch** `claude/body_upright_start`, from `5d9d15ae`, with master merged. The addon was last changed at `3a752056`, which is what the panel, the barrier lanes and all three tiers ran on.
- **Script variable** `bcombat_hop_upright_start` (false leaves the takeover and the wounded hop).
- **Cost:** 43 queued runs, 619 server processes, 10.7 process hours in under two hours. Not in the panel: 14 pilot missions, the 24 of the first version, and eight that watched what happens at the cover.
- **The arrival** was looked into next: [the arrival at the cover](arrival_at_cover.md).
- **Waiting for the maintainer,** with what each reaches and costs. All three belong to the switch of the body and need lanes and one panel, about the cost of this part or less:

| What | Reach | Cost and risk |
| --- | --- | --- |
| **The upright runner whose cover lies ahead.** Today his first hop puts him into the crouched run | About 3 a mission in the walking ambush, against 2.3 for the start from standing. Hardly any in 24 against 24 | Small: no new animation, he stays in his run. The same rule for the ground past the spot. Saves less a man, since he skips one change of posture and not the start as well |
| **Corners.** The first leg round an obstacle is always crouched | 0.9 a mission in the ambush, 0.23 on broken ground | The largest: the upright diagonal strides and the arc he cuts at the bend have to be measured first, and he is wider there. Least for the money |
| **The takeover's ground past the spot,** 0.4 m free of solid things as here, in place of 1.3 m | The largest: in the ambush the wide rule turned 33 away and let 18 in, so up to three times as many takeovers | One number and the barrier lanes again. About one stop in 70 ends 0.2 to 0.4 m inside a barrier that stands right behind the spot |

- **Open:** human play. Whether kneeling at a low barrier a moment later looks wrong. High walls, uneven ground and a Headless Client were not measured for the upright start alone.
