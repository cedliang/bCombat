# Renewing formation orders while Arma's alarm is up

[Movement fluidity](../decision_roadmap.md#movement-fluidity) · Experimental, off by default, not merged · Base `a8a0b54` · Work `claude/alarm_renewal`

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

Not run yet.
