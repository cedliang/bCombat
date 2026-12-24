# Renewing formation orders while Arma's alarm is up

[Movement fluidity](../decision_roadmap.md#movement-fluidity) · Measured 24 December 2026, [negative in whole fights](#results-and-handoff) · **[Closed](#review-and-closing) 24 December, behaviour not merged.** This record and its [readers](../research/probes/alarm_renewal/README.md) are on `master`. The code, its test and the setting are on `claude/alarm_renewal` at `366e34b` only · Base `a8a0b54`

## Decision and scope

A squad on a Move waypoint stands for long stretches during a contact and after it. In 24 against 24 most of the late standing is followers on a move order with no bCombat task, who hold a formation plan ([baseline](../research/larger_fights_baseline.md)). bCombat has two ways to get such a man going, and in a contact neither runs:

- [Long strides](long_strides.md) plan his next stretch in AWARE. While Arma's own alarm is up he reads COMBAT whatever he is ordered, so they stand aside.
- The [formation refresh](movement_fluidity.md) tells him to follow his leader again. It is off whenever Long Strides is on, which is the shipped state.

This change brings the refresh back exactly where strides cannot act, behind **Experimental: Renew Formation in Contact** (`bcombat_alarm_renewal`, off).

**Unchanged.** Every guard of the refresh. Leaders get no order. Long Strides without the alarm. The refresh with Long Strides off. Player-led squads, a mission's `doStop`, `forceSpeed`, STOP and `disableAI`, a soldier with a task or a cover claim, waypoints, group settings.

## Evidence before implementation

- **Confirmed** (read in the reports, not rerun) — The refresh put back by hand beside strides cut sustained stops from 0.40 to 0.36 in 5 of 6 mission pairs of 24 against 24 ([control arm](../research/larger_fights_baseline.md#the-formation-refresh-control)), and gained 8.9 ± 1.2 m in 16 of 16 blocks on bare contact lanes, all of it in YELLOW ([contact study](../research/far_away_decisions.md#what-the-shipped-build-does-after-a-contact)). Neither run logged an order.
- **Confirmed** (read) — In towns 75 to 78 % of men who were already walking dropped to a near halt within 1.5 s of a renewed order, against 43 to 44 % without one ([measured there](../research/town_fluidity.md#what-followed-each-order)).
- **Confirmed** (code) — `combatBehaviour` on the group reads the alarm, on the soldier the order. Strides test the group. The renewal now asks the same function, `bcombat_fnc_squad_alarmed`.
- **Hypothesis** — Followers stand late in a fight because their formation plan is spent and nothing gives them a new one. Ruled out if men who get the order move no more in the next five seconds than men in the same state who do not.

## Proposed change

The maintenance pass, every three seconds, asks `bcombat_fnc_try_refresh_formation` for each soldier who has no other action. With Long Strides on it goes on only if the squad is under the alarm and no stride is under way, then asks the old guards, then the setting. Everything from the alarm test to the order runs in one unscheduled piece.

| Situation | Result | Reason |
| --- | --- | --- |
| Follower standing, 15 m behind his place, squad under the alarm | `doFollow` his leader again, settings 1 and 2 | The case this is for |
| The same man already walking | Ordered at 1, left alone at 2 | A new order can stop him in his stride. Both are measured |
| The alarm is down | Nothing | Long strides have him |
| A stride he began before the alarm is still being planned | Nothing | One owner at a time |
| The leader | Nothing | His stops are Arma's, and the charter allows him no order here |
| Has just fired, has an enemy in view, is suppressed, has a task, a cover claim or a scout | Nothing | The fight comes first |
| Mission stopped him, sent him elsewhere, locked him or gave him a speed | Nothing | Not ours to move |
| Waypoint moved a moment ago, HOLD, or within 40 m | Nothing | The leader's plan does not match it yet, or he has arrived |
| Player-led squad | Nothing | The player leads it |

**Issuer.** `doFollow` the soldier's own leader, once. No claim, no saved destination and no release. Entry in [command ownership](../command_ownership.md#22-outside-the-task-registry-side-systems).

**The funnel.** The function that gives the order also logs it, at debug level 80 with the word `renewal`. One line for each follower asked about, with the first guard that refused him. For each man whose guards held, ordered or not, a second line with his speed every quarter second for 3 s, metres gained after 5 s and whether he reached his place in 15 s. With the setting off the men who would have been ordered are watched too, so the shipped side of a panel gives the comparison. Both benchmarks switch the level on for both sides. [Reader](../research/probes/alarm_renewal/README.md).

**Rejected.** Ordering the leader (charter, and tried: [the two recovery arms](../research/closed_prototypes_funnel.md)). Letting strides act under the alarm (nobody follows the leader). Asking more often than the maintenance pass.

## Criteria, written before the first panel

**The panels.** `bench_teamfight`, `broken_ground_24v24` and `village_24v24`, ten mirrored mission pairs a scenario, at 60 fps and at 30. Three comparisons: shipped against itself, shipped against setting 1, shipped against setting 2. That gives each arm four panels of ten pairs, and the control the same four. The mission pair is the unit. The two rates are never averaged into one level, only differences are.

**Sustained stops** is the analyser's `aSustStp`: attackers standing for about 4 s or more, as a share of living attacker time.

| | Measure | Size | Pairs |
| --- | --- | --- | --- |
| **Success**, all three | 1. Sustained stops, head minus shipped | Lower in all four panels, by 0.03 or more in at least three | At least 8 of 10 lower in at least three panels |
| | 2. The same over all 40 pairs | At least 3 standard errors, and at least twice what the control moves over its 40 | 40 |
| | 3. Funnel: men standing at the moment who gained 2 m in 5 s, ordered against the shipped side's men in the same state | At least 10 points more, in both scenarios | At least 8 of 10 in at least three panels |
| **Stop**, either one | 4. Sustained stops over all 40 pairs | A fall under 0.015, or a rise | 40 |
| | 5. Funnel measure 3 | Under 5 points in three panels or more: the order does not move him | 10 each |
| **Cost not accepted**, any one | 6. Men already walking who dropped below 0.3 m/s within 1.5 s, ordered against the shipped side's | 10 points more or worse in any panel. Fails setting 1 only | At least 8 of 10 |
| | 7. Attackers alive at the end | Lower by 0.10 in any panel, or by 0.05 and 3 standard errors over 40 pairs | At least 8 of 10 in that panel |
| | 8. Defenders alive at the end | Higher by the same sizes | As 7 |
| | 9. Rounds the attackers fired | Lower by 15 % in any panel | At least 8 of 10 |
| | 10. How far leaders are ahead of their squads | Farther by 10 m in any panel | At least 8 of 10 |

- **Between success and stop** the verdict is "not proved". The setting then stays off, and no more is claimed than the numbers show.
- **A cost only counts beyond the control.** If the control of the same panel meets the same mark, the mark says nothing and that is reported.
- **Ten pairs see only large costs in lives.** One standard error is 5 to 8 points of attackers alive ([floor](../research/larger_fights_baseline.md#same-build-floor)). "None seen" will not mean there is none.
- **Reported but not deciding:** the squad's standing after 90 s and while a defender lives, ground gained, damage on both sides, the lead broken down by phase.
- **Contact lanes** (`bench_stride`, two of its six lanes bare with an enemy, 16 blocks an arm and as many for the control, at 30 fps like the earlier study) support or weaken the verdict. They cannot carry it. Support is at least 5 m more ground on the bare contact lanes in at least 12 of 16 blocks, with no fewer shots.
- **Small counts.** Two pilots, not counted, came before these three rules and after the table: nine mission pairs in all, `ab1-3464413a07e6` for setting 1 and `ab1-d8e0b5ecf162` for setting 2. In them the guards held for attackers 0 to 181 times a mission, typically fewer than 30.
  - Measures 3 and 6 use only pairs with at least three such men on each side. With fewer than six such pairs the panel has not met measure 3 and says nothing on 6.
  - If the median mission of a panel has fewer than five orders to attackers, a difference in that panel is not credited to the renewal.
  - Men are watched afresh every three seconds, so one man standing long counts several times. That is the same on both sides.
- **One revision** is allowed if the first panel shows a clear fault: orders that go mostly to men who cannot use them, or a man ordered again and again without gaining. It is written here before it runs. Otherwise nothing is tuned.
- **A panel is void**, and is run again with fewer missions at once, if a script error appears, a mission is lost, the mean frame rate is under 95 % of the cap or simulated time falls below 0.85 of real time.

**Declared on 24 December after the three panels at 60 fps and before any other result.** Setting 1 lost the village panel by 28 m of ground and 0.27 of the attackers. Four of its ten missions had no order to an attacker, and all four lost, so the rule on small counts does not credit it. A swing of that size still deserves a second look. The village at 60 fps is run once more for setting 1, ten new pairs, same marks. If it meets mark 7 or 8 again, the cost stands whatever the count of orders. No revision of the rule is made: the 60 fps panels show no fault in who gets the order, only that few can.

## Implementation and verification

| Step | Functions or files | Check and expected outcome |
| --- | --- | --- |
| One test for the alarm | `bcombat_fnc_squad_alarmed` in `predicates.sqf`, used by `stride.sqf` | `test_long_strides` unchanged |
| Guards that name their refusal | `bcombat_fnc_refresh_refusal`, `bcombat_fnc_can_refresh_formation` | `test_formation_refresh` unchanged |
| The renewal and its log | `bcombat_fnc_try_refresh_formation`, `bcombat_fnc_renewal_note`, `bcombat_fnc_renewal_watch` in `maintenance.sqf` | `test_alarm_renewal`: setting, exclusivity, each permission, maintenance by itself, the log gives no order |
| Setting | `config.sqf` | `test_settings_init` |

**In play, watch for** a squad that has met an enemy on a Move waypoint: whether the men behind close up after the first shots or stay where they were, and whether anybody walks in short hops, stopping every three seconds.

## Results and handoff

**It does not get a squad moving in a whole fight, with either setting. It does after a contact on open ground.** In 24 against 24 sustained stops did not fall: +0.007 ± 0.008 with setting 1 and +0.011 ± 0.008 with setting 2 over 40 mission pairs each, against −0.004 ± 0.008 for the same build. On bare contact lanes, with the enemy gone after 24 s, both settings gained ground as the earlier study found.

**Where it fails: at the first step.** Few standing men qualify. Of the time followers stand free after 90 s, the conditions hold in 9 % on broken ground and 12 % in the village, and in 1 to 2 % before that (170 missions of the shipped side). If not one of those men had stood, the standing would be 4 to 6 points of follower time lower. In the lanes the conditions hold in 22 % of the asks, in the fights in 1 to 10 %.

| Why a follower who stands free gets no order, share of that standing after 90 s | Broken ground | Village |
| --- | ---: | ---: |
| His place in formation is within 8 m | 29 % | 28 % |
| He has just fired or has an enemy in view | 21 % | 20 % |
| He follows a team-mate and not the leader | 15 % | 16 % |
| His place is not at least 5 m ahead of him | 13 % | 10 % |
| **Conditions hold** | **9 %** | **12 %** |
| Goal within 40 m | 8 % | 1 % |
| Suppressed | 1 % | 9 % |
| Anything else, or not asked | 4 % | 4 % |

Before 90 s "follows a team-mate" leads with 28 and 30 %, and in the village 26 % are suppressed.

### The criteria

| | Setting 1, every follower | Setting 2, only standing |
| --- | --- | --- |
| **Success 1.** Stops lower in all four panels | **Missed.** Lower in 2, by 0.011 and 0.002 | **Missed.** Lower in 1, by 0.012 |
| **Success 2.** 3 SE over 40 pairs | **Missed.** +0.9 SE, the wrong way | **Missed.** +1.4 SE, the wrong way |
| **Success 3.** Ordered men gain 2 m more often, by 10 points | **Missed.** −3, −18, 0 and −13 points | **Missed.** −3, +24, +31 and +10, but only one panel has six pairs to compare |
| **Stop 4.** Fall under 0.015, or a rise | **Met** | **Met** |
| **Stop 5.** Funnel under 5 points in three panels | **Met**, though only two of the four have six pairs to compare | Not met |
| **Cost 6.** Walking men stopped | Never enough pairs for the mark. Over both rates together 88 ± 3 % of ordered men against 39 ± 6 %. **I count it as met** | Does not apply |
| **Cost 7 and 8.** Lives | Met in the village at 60 fps, not credited, and the declared repeat went the other way | Not met |
| **Cost 9.** Rounds fired down 15 % in 8 of 10 | Not met | **Met** in the village at 30 fps: −16 %, 8 of 10, −2.0 SE. The control there gave +4 % |
| **Cost 10.** Leader farther ahead | Not met | Not met. He is nearer: −3.8 ± 2.1 m after 90 s, control +3.9 ± 1.7 |

Both settings miss success and meet a stopping mark. No revision was made. The 60 fps panels showed no fault in who gets the order, and the guards that turn men away were not to be touched.

### 24 against 24

Head minus shipped, mean of ten mission pairs ± standard error, pairs lower/equal/higher. Attackers unless it says otherwise. "Same build" is the control.

| | Broken ground, 60 fps | Broken ground, 30 | Village, 60 | Village, 30 | All 40 |
| --- | ---: | ---: | ---: | ---: | ---: |
| **Sustained stops**, same build | −0.001 ± 0.017 (5/2/3) | +0.012 ± 0.011 (3/0/7) | −0.000 ± 0.012 (4/1/5) | −0.027 ± 0.018 (6/0/4) | −0.004 ± 0.008 |
| Setting 1 | −0.011 ± 0.018 (4/1/5) | −0.002 ± 0.014 (5/2/3) | +0.039 ± 0.012 (0/1/9) | +0.003 ± 0.016 (4/1/5) | +0.007 ± 0.008 |
| Setting 2 | +0.025 ± 0.019 (3/2/5) | +0.017 ± 0.019 (4/1/5) | +0.015 ± 0.013 (3/1/6) | −0.012 ± 0.013 (6/2/2) | +0.011 ± 0.008 |
| **Standing after 90 s**, same build | −0.013 ± 0.015 (7/0/3) | −0.002 ± 0.020 (5/0/5) | −0.026 ± 0.021 (5/0/5) | −0.052 ± 0.025 (8/0/2) | −0.023 ± 0.010 |
| Setting 1 | −0.020 ± 0.020 (7/0/3) | +0.008 ± 0.018 (6/0/4) | +0.068 ± 0.026 (1/0/9) | −0.022 ± 0.032 (6/0/4) | +0.008 ± 0.013 |
| Setting 2 | +0.031 ± 0.022 (4/0/6) | +0.016 ± 0.017 (5/0/5) | −0.009 ± 0.023 (6/0/4) | +0.019 ± 0.019 (4/0/6) | +0.014 ± 0.010 |
| **Ground gained, m**, same build | +7.0 ± 5.7 (3/0/7) | −1.2 ± 7.9 (5/0/5) | +4.0 ± 5.4 (4/0/6) | +10.8 ± 5.0 (2/0/8) | +5.2 ± 3.0 |
| Setting 1 | +5.0 ± 10.8 (4/0/6) | −3.0 ± 5.8 (6/0/4) | −27.9 ± 6.1 (9/0/1) | −0.0 ± 13.3 (5/0/5) | −6.5 ± 5.0 |
| Setting 2 | −14.9 ± 8.5 (7/0/3) | −6.9 ± 9.4 (6/0/4) | −0.7 ± 12.4 (5/0/5) | −8.8 ± 6.1 (8/0/2) | −7.8 ± 4.6 |
| **Leader ahead of his squad after 90 s, m**, same build | +6.7 ± 3.3 (3/0/7) | +3.7 ± 3.7 (3/0/7) | +0.6 ± 3.0 (3/0/7) | +4.6 ± 3.9 (2/0/8) | +3.9 ± 1.7 |
| Setting 1 | +1.0 ± 4.4 (6/0/4) | +0.8 ± 4.5 (6/0/4) | −12.4 ± 4.4 (9/0/1) | +2.6 ± 5.2 (4/0/6) | −2.0 ± 2.4 |
| Setting 2 | −4.2 ± 2.9 (7/0/3) | −4.8 ± 2.4 (8/0/2) | −0.3 ± 7.1 (6/0/4) | −5.9 ± 3.4 (7/0/3) | −3.8 ± 2.1 |
| **Attackers alive**, same build | +0.008 ± 0.068 (2/1/7) | +0.003 ± 0.075 (3/0/7) | +0.031 ± 0.047 (4/0/6) | +0.130 ± 0.085 (4/0/6) | +0.043 ± 0.035 |
| Setting 1 | +0.035 ± 0.071 (4/1/5) | −0.024 ± 0.067 (5/1/4) | −0.267 ± 0.103 (8/0/2) | +0.026 ± 0.128 (7/0/3) | −0.057 ± 0.050 |
| Setting 2 | −0.083 ± 0.053 (7/0/3) | −0.068 ± 0.106 (4/1/5) | −0.019 ± 0.163 (6/0/4) | −0.075 ± 0.072 (5/2/3) | −0.061 ± 0.052 |
| **Defenders alive**, same build | −0.001 ± 0.035 (4/2/4) | −0.044 ± 0.045 (6/1/3) | −0.083 ± 0.048 (5/2/3) | −0.052 ± 0.059 (8/0/2) | −0.045 ± 0.023 |
| Setting 1 | −0.036 ± 0.051 (3/4/3) | +0.062 ± 0.055 (4/0/6) | +0.216 ± 0.085 (2/0/8) | −0.017 ± 0.076 (3/2/5) | +0.056 ± 0.037 |
| Setting 2 | +0.028 ± 0.049 (4/1/5) | +0.048 ± 0.056 (5/1/4) | −0.011 ± 0.126 (5/0/5) | +0.078 ± 0.058 (1/2/7) | +0.036 ± 0.038 |
| **Damage to attackers, men**, same build | −0.4 ± 1.3 (7/0/3) | −0.2 ± 2.1 (5/0/5) | −0.7 ± 1.2 (6/0/4) | −2.9 ± 1.7 (7/0/3) | −1.0 ± 0.8 |
| Setting 1 | −1.1 ± 1.7 (5/0/5) | +1.3 ± 1.5 (3/0/7) | +5.8 ± 2.4 (1/0/9) | −0.6 ± 2.9 (5/0/5) | +1.3 ± 1.1 |
| Setting 2 | +2.4 ± 1.5 (4/0/6) | +1.9 ± 2.2 (4/0/6) | +0.3 ± 3.6 (4/0/6) | +1.9 ± 1.7 (2/0/8) | +1.6 ± 1.2 |
| **Damage to defenders, men**, same build | −0.2 ± 0.4 (5/0/5) | +0.8 ± 0.7 (4/0/6) | +1.7 ± 0.9 (3/0/7) | +0.9 ± 1.2 (2/0/8) | +0.8 ± 0.4 |
| Setting 1 | +0.7 ± 0.8 (5/0/5) | −1.1 ± 0.9 (6/0/4) | −4.0 ± 1.7 (8/0/2) | +0.3 ± 1.5 (7/0/3) | −1.0 ± 0.7 |
| Setting 2 | −0.1 ± 0.7 (6/0/4) | −1.3 ± 1.1 (5/0/5) | +0.9 ± 2.4 (5/0/5) | −1.8 ± 1.1 (7/0/3) | −0.6 ± 0.7 |
| **Rounds the attackers fired**, same build | −74 ± 76 (5/0/5) | −12 ± 67 (7/0/3) | +4 ± 68 (5/0/5) | +33 ± 72 (6/0/4) | −12 ± 35 |
| Setting 1 | +20 ± 54 (6/0/4) | −123 ± 63 (7/0/3) | −99 ± 78 (5/0/5) | +50 ± 48 (3/0/7) | −38 ± 32 |
| Setting 2 | +35 ± 76 (5/0/5) | −52 ± 104 (5/0/5) | +107 ± 66 (2/0/8) | −129 ± 64 (8/0/2) | −10 ± 41 |

- **Levels**, shipped: sustained stops 0.36 to 0.40, standing after 90 s 0.66 to 0.72, attackers alive 0.79 to 0.86 on broken ground and 0.52 to 0.71 in the village.
- **The village at 60 fps, setting 1.** The panel lost 28 m and a quarter of the attackers. In four of its ten missions no attacker got an order, and all four lost. The median was 4.5 orders. The declared repeat, `ab1-378411d1e605`, had 11 to 116 orders in every mission and went the other way: ground +14.5 ± 7.6 m, attackers alive +0.138 ± 0.059, defenders −0.155 ± 0.049, sustained stops +0.008 ± 0.018. Neither is an effect of the renewal. A village fight is won or lost as a whole, and ten pairs can lean 0.27 one way by chance.
- **Orders follow success, not the other way.** A squad that is getting forward has followers behind and a leader on his route, so the conditions hold. One that is pinned gets none. Comparing missions with many orders against those with few would show a gain that is not there.
- **The earlier six pairs do not repeat.** Sustained stops 0.40 to 0.36 at 30 fps on broken ground is −0.002 ± 0.014 here over ten.
- **What else moved with setting 2,** found by going through all 45 or so measures, so a lead and no more. Fewer stragglers: `aLagFrac` 0.147 → 0.104, lower in all four panels, −0.043 ± 0.015 (29/1/10), control +0.014 ± 0.011. More cover moves given up: `covAband` 8.5 → 11.4 a mission, +2.9 ± 0.9 (9/3/28), control −0.7 ± 1.0. The renewal leaves a man with a cover claim alone, so I have no mechanism for the second. Nothing passed 2.5 SE with setting 1 over its 50 pairs.
- **A drift against both settings cannot be excluded.** Ground and attackers alive lean down in most panels, at 1.2 to 1.7 SE over 40 pairs.

### The funnel

Attackers, mean of missions. "Shipped" men met every condition and got no order. The numbers in a cell are setting 1 and setting 2.

| A mission | Broken ground, 60 fps | Broken ground, 30 | Village, 60 | Village, 30 |
| --- | ---: | ---: | ---: | ---: |
| Asked about, every 3 s under the alarm | 597, 471 | 450, 452 | 351, 417 | 553, 435 |
| Conditions held | 26, 17 | 12, 20 | 6, 26 | 48, 21 |
| Orders, mean | 26, 15 | 12, 14 | 6, 19 | 48, 17 |
| Orders, median mission | 19, 11 | 8.5, 6 | 4.5, 6.5 | 25.5, 5 |
| Ordered while standing | 19, 15 | 8, 14 | 6, 19 | 31, 17 |
| Ordered while walking (setting 1) | 7.5 | 4.3 | 0.1 | 17.5 |

Defenders got at most a handful.

| What the man did next, both rates and scenarios together, missions with three such men or more | Shipped side | Ordered | Difference |
| --- | ---: | ---: | ---: |
| **Standing**, setting 1: gained 2 m in 5 s | 0.49 ± 0.03 | 0.45 ± 0.05 | −0.04 ± 0.06 |
| … reached his place in 15 s | 0.10 | 0.13 | +0.03 ± 0.03 |
| … speed in the 1st, 2nd and 3rd second, m/s | 0.24, 0.56, 0.87 | 0.09, 0.57, 0.93 | |
| **Standing**, setting 2: gained 2 m in 5 s | 0.47 ± 0.03 | 0.57 ± 0.04 | +0.10 ± 0.05 |
| … reached his place in 15 s | 0.13 | 0.19 | +0.06 ± 0.04 |
| … speed in the 1st, 2nd and 3rd second, m/s | 0.19, 0.47, 0.79 | 0.09, 0.57, 1.07 | |
| **Walking**, setting 1: near halt within 1.5 s | 0.39 ± 0.06 | **0.88 ± 0.03** | **+0.49 ± 0.07** |
| … standing 3 s later | 0.61 ± 0.06 | 0.33 ± 0.06 | −0.28 ± 0.09 |
| … speed in the 1st, 2nd and 3rd second, m/s | 2.54, 1.91, 1.09 | 1.62, 2.31, 2.10 | |
| … metres nearer in 5 s | 5.5 ± 0.5 | 7.1 ± 0.7 | +1.6 ± 0.9 |

- **A standing man is not moved by it.** Half of those who qualify set off in the next five seconds anyway. The same measure moved by +0.13 ± 0.06 between two sides of one build, so setting 2's +0.10 is no evidence.
- **A walking man hitches and then goes on for longer.** The order stops him for about a second, and gives him a new plan where his old one was about to end. The cost is what a player sees, not lost ground.

### The contact lanes

`bench_stride`, 16 blocks each, 30 fps. Two opponents for 24 s, turn at 47 s.

| Head minus shipped | Same build | Setting 1 | Setting 2 |
| --- | ---: | ---: | ---: |
| **Bare**, north before the turn, m | +0.3 ± 1.3 (7/0/9) | **+8.7 ± 1.5 (1/0/15)** | **+6.8 ± 1.3 (2/0/14)** |
| … of it YELLOW | −0.1 ± 1.0 | +15.2 ± 1.1 (0/0/16) | +11.1 ± 1.2 (0/0/16) |
| … of it RED | +0.7 ± 2.2 | +2.2 ± 2.4 | +2.5 ± 2.1 |
| Bare, east after it, m | +1.4 ± 1.6 | −0.0 ± 1.8 | −3.7 ± 1.1 (13/0/3) |
| Bare, standing from 24 to 47 s, share | −0.02 ± 0.02 | −0.11 ± 0.02 (15/0/1) | −0.07 ± 0.02 (13/0/3) |
| Bare, shots a squad | −4 ± 5 | −7 ± 4 (14/0/2) | +3 ± 2 |
| Walls, north, m | −0.8 ± 2.6 | +0.9 ± 1.5 | −0.2 ± 1.9 |
| Orders a squad, bare | 0 | 20 | 10 |

- **The mark for support is met by setting 2.** After the turn it loses part of the gain again, 3.7 m in 13 of 16 blocks, all of it in RED. Setting 1 has the ground but fired 5 % fewer rounds, lower in 14 of 16 blocks.
- **What the order does here.** With setting 1 a walking man hitches as in the fights (86 ± 1 % against 34 ± 2 %) and is still 11.1 m nearer his place after 5 s, against 7.2 without an order. With setting 2 a standing man is 7.6 m nearer, against 6.0.
- **Why here and not in a fight.** The enemy is gone after 24 s and nobody has fallen, while the alarm stays up. Followers are behind a leader who walks on, and nobody is engaged. In a whole fight that hardly occurs in 150 s. Behind walls it gives nothing.

### How it was run

- **`ab` cannot compare a setting on and off:** a forced setting goes to both builds. Each arm was a clean checkout of `0522841` with the shipped default of the setting changed to 1 or 2 and nothing else, against `0522841`. The manifests record the head as edited. Game code has not changed since that commit.
- **Commands.** `python3 tools/run_tests.py ab --base 0522841 --head . -k bench_teamfight --scenario broken_ground_24v24_w,broken_ground_24v24_e,village_24v24_w,village_24v24_e --repeat 5 -j 8 --idle-fps <60|30> --randomize-order --order-seed <seed>`, and for the lanes `-k bench_stride --repeat 16 -j 8 --idle-fps 30`.

| | 60 fps | 30 fps | Lanes |
| --- | --- | --- | --- |
| Same build | `ab1-85b00ac81c72`, seed 20270701 | `ab1-6c1b6d113162`, 20270704 | `ab1-ea576b416a24`, 20270707 |
| Setting 1 | `ab1-4c9487da9049`, 20270702 | `ab1-fdd8d036de99`, 20270705 | `ab1-5e0b3803d62e`, 20270708 |
| Setting 2 | `ab1-93b5e65d8907`, 20270703 | `ab1-9d3834719aa9`, 20270706 | `ab1-f802df8521c5`, 20270709 |
| Setting 1, village again | `ab1-378411d1e605`, 20270710 | | |

- **Health.** No script error and no lost mission in 260 fights and 96 lane missions. Mean frame rate 59.3 to 61.2 at the 60 cap and 30.0 at the 30 cap. Simulated time matched real time within 1 %, and its slowest stretch averaged 0.89 to 0.95. One round of eight missions in the 60 fps control ran at 55 to 58 fps with single frames of up to 0.24 s. Work outside the benchmark twice took several cores for under a minute, probably a background job of this session. Both sides of a pair were hit alike.
- **Readers.** [Kit](../research/probes/alarm_renewal/README.md). The standard analyzer ran with each panel.

### Verification

| Check | Result |
| --- | --- |
| `hemtt check && hemtt build --no-bin` | Passed, no warning from the changed files |
| `python3 tools/run_tests.py self-test` | Passed |
| `python3 tools/run_tests.py --hc -j 6`, `origin/master` at `a8a0b54` | 99 passed, 0 failed, 0 script errors, `test_hc_locality` passed |
| The same on this branch at `417f4fe` | 100 passed, 0 failed, 0 script errors, `test_hc_locality` passed |
| `test_alarm_renewal`, ten repeats | 10 of 10 |
| `test_alarm_renewal` against eight deliberate faults | Seven caught: the alarm test, the stride test, setting 2, the setting itself, the player's squad, a busy soldier, forced speed. The eighth took out the guard for leaders and changed nothing, because a leader never holds a formation plan |

No test failed, so none had to be rerun alone.

### Limits

Automated only, two VR scenes and one bare lane, dedicated server, no Headless Client in the fights. Ten pairs cannot show a moderate cost in lives. Nobody has watched it in play.

### Recommendation

**Do not merge the behaviour, not even off by default.** It fails its marks in the fights it was built for. As a setting it would be one more switch that nobody could be advised to turn on: setting 1 makes walking men hitch, and setting 2 keeps the squad a little closer together in a fight without getting it to stand less. This record is worth keeping, and so are the readers, although `funnel.py` and `reach.py` need the log lines that only this branch writes.

**What the funnel points to instead:**

1. **The place that is already near.** The largest group of late standers is within 8 m of a place in formation that does not move, because the leader stands. No order to a follower reaches them.
2. **Men who follow a team-mate.** 15 % of the late standing and 30 % before that. Arma splits a squad in COMBAT, and the refresh was written for men who follow the leader. Whether their team-mate has somewhere to go is not known.
3. **The end of a contact.** If the squad that stands about after a won skirmish is the complaint, setting 2 is a candidate for that scene. It would need its own marks, an enemy that dies or withdraws, and cover.

**In play, should anyone try it:** set it to "Only followers standing still", send an AI squad over open ground on a Move waypoint in YELLOW past two or three enemies, and watch the half minute after the last enemy falls. Do the men behind close up, or stand where they were? With "Every follower behind", watch for men who stop short every three seconds while walking.

**Next action** — None on this branch. The coordinator decides whether to keep the record alone.

### Review and closing

*Coordinator, 24 December 2026.*

**Closed. The behaviour is not merged, as its contributor recommends.** `master` has this record and the readers. The setting, `test_alarm_renewal`, the changelog line and the entry in the command inventory stay on the branch, so the sections above describe the branch and not `master`. The first commit of the branch, `85a7f3a`, only makes the refresh's guards name their refusal. Whoever builds [funnel records](funnel_logging.md) can take it.

**Recounted** from each run's table of missions, with a reader of the coordinator's own:

| Head minus shipped, 40 mission pairs | Same build | Setting 1 | Setting 2 |
| --- | ---: | ---: | ---: |
| Sustained stops | −0.004 ± 0.008 | +0.007 ± 0.008 | +0.011 ± 0.008 |
| Ground gained, m | +5.2 ± 3.0 | −6.5 ± 5.0 | −7.8 ± 4.6 |
| Attackers alive | +0.043 ± 0.035 | −0.057 ± 0.050 | −0.061 ± 0.052 |
| Defenders alive | −0.045 ± 0.023 | +0.056 ± 0.037 | +0.036 ± 0.038 |

- Every panel of those four rows, the repeat of the village and the two side leads (`aLagFrac`, `covAband`) came out as written above, signs of the pairs included.
- Run from `master` on copies of the logs, `panel.py` gave the rows of setting 2 and `funnel.py` the table of what a man did next for setting 1.
- The head sides ran with the setting on: their logs open with `bcombat_alarm_renewal=1`.
- *Not recounted:* why a standing follower gets no order (`reach.py`), and the contact lanes.

**One thing has changed since the base.** `a8a0b54` is older than the [COMBAT hand-back](combat_handback.md), merged in `aa1a1ba`. A whole fight is not touched by it: the alarm is up throughout. The contact lanes are. Their gain lies between the enemy's end at 24 s and the turn at 47 s, which is inside the 45 quiet seconds the hand-back waits before it gives the order back. So the lanes measured the stretch that the hand-back leaves alone, and after it Long Strides have the squad again. *Read from the constants, not run.*

**The three leads.**

| Lead | Decision | Why |
| --- | --- | --- |
| A follower within 8 m of a place that does not move, 28 to 29 % of late standing | No study of its own. Evidence for [rejoining the fight](../workpad/rejoining_the_fight.md) | He is where his formation wants him, and the place stands because the leader does. No order to him changes that, and the leader may not be ordered. What is left to him is a choice of his own within the leash: a better position, or his fire |
| A man who follows a team-mate, 15 to 16 % late and about 30 % before | One reading of the logs already made, if the maintainer wants the stalled advance pursued. No new run | Arma pairs men off in COMBAT, and an order to follow the leader would break that pairing. First find out what the man he follows is doing: standing at a near place too, engaged, or without a plan. The logs of the 170 shipped missions hold it |
| Setting 2 in the minute after a won contact | Not now. Watch that minute when the hand-back is played | The hand-back waits 45 s and Arma's own alarm lapses 9 to 15 s after the last round. If squads dawdle there, shortening the wait is one constant on `master`. Setting 2 would be a second mechanism for the same half minute |

The runs are kept outside the repository for the reading in the second row, about 280 MB: in the contributor's worktree on the second development host, and as a copy under the main checkout's `tmp/ov/branch_logs/alarm_renewal/` on dev2.
