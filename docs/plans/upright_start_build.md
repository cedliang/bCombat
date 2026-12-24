# The upright first hop from standing

[What the body can deliver](../decision_roadmap.md#what-the-body-can-deliver) · **Planned** · 25 December 2026 · Base `5d9d15ae` · Work `claude/body_upright_start`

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
- **The ground past the spot, in three versions.** With 1.3 m free of everything, as the takeover asks, a pilot of six ambush missions refused more soldiers (33) than it let in (18): most cover is a barrier half a metre behind the spot. The second version braked half a metre earlier there. It [failed the first block](#the-first-version-failed-its-panel). The third aims at the spot and asks for 0.4 m free of solid things. One stop in 70 then ends 0.2 to 0.4 m inside the barrier, against one in 360 with the crouched hop, which looks for nothing past the spot.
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

**Next action** — Build, then lanes.
