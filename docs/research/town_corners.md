# Where soldiers lose a corner in Altis towns

[Research queue](README.md) · 26 December 2026 · v1.30 `40f68754` · harness `33f9f5e8` · [probe and reproduction](probes/town_corners/README.md)

## Answer

**Most of the time the soldier has no hold.** In 16 fights, 68,813 of 77,139 contact soldier-seconds (89.2%) passed outside one. Even in the fight with the most holding that share was 85.3%. The largest row was standing without confirmed close cover (48.2%). Of more immediate interest, 5,427 seconds passed still, screened within 2 m and without a hold. The “squad stopped” rule accounted for 220 seconds.

**Try letting a stationary soldier in close cover compare a corner from where he is.** Keep permission, fire and line checks. Give the comparison a chance even if he has made no recent cover decision. A stay alone has limited reach. Only 30 of 537 fresh stays outside a hold had an unoffered clear edge within 2.2 m on the replay test. Nine soldiers accounted for all 30, with 29 decisions in Neochori. Count whether such comparisons actually lead to seated turns with fire and whether they cost progress or survival. This is a hypothesis for the next experiment. No change in behaviour was tested.

Inside holds, failed searches took 4,916 seconds, more than the 2,785 before a search, barred or after the routine ended. In 3,105 seconds attributed to a failed line, a usable end could not be reproduced in 1,945 (63%). Only 145 seconds were spent in turns, 59 in turns with fire.

## What counts

The [earlier count](../plans/dev_adoption.md#how-often-the-routines-are-used) found an offer at only 11% of Sofia holds that looked for one. That denominator omits everyone without a search. The [corner routine](../plans/corner_routine.md) is judged here on **time in contact**. One second per living AI soldier on foot while his squad has a corroborated sight within 30 s or he had an incoming enemy round within 15 s. Only the observer sees all soldiers. Geometry uses perceived places throughout.

One sample per second, staggered by squad. A hold starts on arrival, when the movement record has all nine fields. Outside a hold, moving means at least 0.5 m/s horizontally. A still soldier has close cover if a hard screen lies within 2 m towards the perceived place on the low ray at 0.60 m. “Open” includes cases with no point to check, counted separately below. Inside a hold the latest completed attempt applies through its retry delay. Barred includes periods before the first decision and after the routine ends, named separately. A turn with fire includes the whole turn if it produced a round. See [exact tests, observer calls and blind spots](probes/town_corners/README.md#from-arrival-to-a-shot).

## Where the fights took place

The release gameplay and tools have no diff against this checkout. Dedicated Linux x64 [Arma 3 2.22.154089](engine_builds/README.md), CBA 3.20.0.261124, normal speed, 60 idle FPS requested, no client. Shipped settings with the original [Altis fight](../../tools/test_harness/bcombat_test.VR/bench/bench_teamfight_altis.sqf) overrides, including full detail. Each fresh mission ran 150 s. Three squads of eight attack three defending squads of eight. The same goals, formations, modes, directions and reserve move at 50 s apply after translating all eleven points together. East and west swap sides. Height is the range across these points.

| Site | Centre | Houses and buildings in 120 m | Walls and fences in 120 m | Height ASL | First plans, points in each |
| --- | --- | ---: | ---: | --- | --- |
| Sofia, original village | 25690, 21270 | 80 | 207 | 15.6–20.7 m | 14, 13, 15, 11 |
| Neochori, semi-dense | 12465, 14335 | 59 | 202 | 5.5–19.0 m | 25, 16, 31, 13 |
| Kavala, dense | 3400, 13150 | 97 | 174 | 2.3–7.7 m | 49, 18, 26, 28 |

Neochori and Kavala were on [previously walked corridors](probes/town_fluidity/routes.sqf). Local building count, dry anchors and relief guided the choice, using a 50 m grid for Kavala. Separate surveys gave all twelve ordered lanes a plan reaching the goal, counting the first nonempty `calculatePath` result once. This alone cannot establish arrival. See [real ground](probes/real_ground/README.md).

**Rejected site.** At Kavala 3400, 13100 the third attacking lane returned only 12.4 m of route, ending 194 m short. Its squad gained 6.2, 6.2 and 5.2 m in the first three fights including the control. Four of its eight men travelled under 5 m in the first fight. A partial path can be normal. With these repeated stalls the location was doubtful enough to move all anchors 50 m north. At the new site the same squad gained 13.2 to 28.7 m in five fights. Across all retained fights every attacking squad gained at least 12.4 m on average in its fight. The three earlier missions are excluded as a block. The eight-fight cap includes them. The two observed fights there contributed 6,397 contact seconds, 5,762 outside holds, 635 inside and no turn with fire. Including them would still put the largest loss outside holds.

## Table 1. Contact soldier-seconds

All nonzero rows. Percentages use the combined population. Barred and failed are single assignments at each sample, even if more than one condition applied.

| Contact soldier-seconds | Sofia | Neochori | Kavala | All | Pooled % |
| --- | ---: | ---: | ---: | ---: | ---: |
| Moving | 11512 | 9482 | 5228 | 26222 | 33.99 |
| Still, close cover | 2010 | 1821 | 1596 | 5427 | 7.04 |
| Still, open | 14398 | 14672 | 8094 | 37164 | 48.18 |
| Barred / busy | 222 | 174 | 108 | 504 | 0.65 |
| Barred / away from cover | 404 | 609 | 256 | 1269 | 1.65 |
| Barred / command | 1 | 27 | 28 | 56 | 0.07 |
| Barred / expired | 112 | 24 | 27 | 163 | 0.21 |
| Barred / waiting for cover | 3 | 29 | 13 | 45 | 0.06 |
| Barred / squad stopped | 53 | 109 | 58 | 220 | 0.29 |
| Barred / stance | 25 | 16 | 14 | 55 | 0.07 |
| Barred / no threat placed | 132 | 112 | 108 | 352 | 0.46 |
| Barred / pending | 5 | 2 | 1 | 8 | 0.01 |
| Barred / ended | 59 | 41 | 13 | 113 | 0.15 |
| Failed / no edge | 800 | 355 | 150 | 1305 | 1.69 |
| Failed / no face | 74 | 5 | 52 | 131 | 0.17 |
| Failed / off terrain | 72 | 60 | 38 | 170 | 0.22 |
| Failed / soft cover | 44 | 5 | 0 | 49 | 0.06 |
| Failed / no room to hide | 47 | 56 | 0 | 103 | 0.13 |
| Failed / too far | 5 | 5 | 5 | 15 | 0.02 |
| Failed / taken | 17 | 11 | 5 | 33 | 0.04 |
| Failed / solid obstruction on exit | 0 | 5 | 0 | 5 | 0.01 |
| Failed / no line, no end | 746 | 885 | 314 | 1945 | 2.52 |
| Failed / no line, screened | 498 | 473 | 189 | 1160 | 1.50 |
| Offered, not seated | 224 | 93 | 77 | 394 | 0.51 |
| Seated, waiting | 56 | 30 | 0 | 86 | 0.11 |
| Turn without fire | 60 | 26 | 0 | 86 | 0.11 |
| Turn with fire | 34 | 17 | 8 | 59 | 0.08 |
| Total | 31613 | 29144 | 16382 | 77139 | 100 |

| Town | Fights | Contact | No hold % | Close cover % | Turn % | Turns / fired |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Sofia | 6 | 4675–5905 | 85.3–90.7 | 3.6–11.9 | 0.0–0.6 | 19 / 6 |
| Neochori | 6 | 4438–5155 | 86.2–91.6 | 3.0–9.3 | 0.0–0.7 | 9 / 3 |
| Kavala | 4 | 3625–4436 | 88.5–94.7 | 8.6–12.2 | 0.0–0.2 | 1 / 1 |
| All | 16 | 3625–5905 | 85.3–94.7 | 3.0–12.2 | 0.0–0.7 | 29 / 10 |

The second table above gives ranges over individual fights. The last column counts whole actions, including turns missed by the sampling clock. The mod registered 19 of the 29 turns as `up`. Ten fired. One west-attacking Sofia fight had 37 sampled seconds turning, eight with fire. Another with the same attackers had none, despite one turn in the action record. The figures resolve the size of the early losses much better than the chances of a successful turn.

- **Sofia** had the largest share moving (36.4%) and most of the turn time (94 seconds). Applying the earlier method to closed holds gives 30 offers in 261 searches (11.5%).
- **Neochori** had the most time after leaving the held spot but before the claim was cleared (609 seconds). It gave 20 offers in 215 searched holds (9.3%).
- **Kavala** had the highest share still in close cover without a hold (9.7%) and the least turning (8 seconds). Five offers in 72 searched holds (6.9%).

The 14,400 squad samples covered 102,756 living soldier-seconds. 1,553 of the contact seconds entered on incoming fire alone. **835 seconds in the open row had no perceived point** (Sofia 302, Neochori 131, Kavala 402). Even putting them all in close cover would leave open the largest row. The last gate is reconstructed from state in the observer frame. On 507 seconds the routine had already ended while the hold continued. Of these, 394 failed a current gate (including 47 of the 220 “squad stopped” seconds) and 113 passed, recorded as ended. A failing gate now need not have ended the routine earlier. For the 1,603 recorded line refusals, one recheck found no point and 30 individual edges showed a line on recheck. These do not establish a downstream obstruction. The no-end bucket means no *reproduced blocked, usable* end. The split is less certain than its total.

Seven observed fights in the earlier batches ran at 57.9–59.7 frames/s. The last nine shared the machine with other queued runs and ran at 51.7–56.2. All had a rounded mission/wall ratio of 1.00 and no batch was over 0.10 s late. The new frame handler cost 1.23–2.54 s per fight in total and up to 37 ms in one frame, excluding action callbacks and trace work. No hold accounted for 88.4% and 89.9% in those batches. Turn time was 0.30% and 0.09%. The mix of towns also changed. Do not infer that the frame rate caused this difference.

## Table 2. Ends the cover search did not offer

Each cell gives **events with an unoffered end / events with one that also gave a line**. The radii are cumulative. Use the usable column as denominator. The last row of each group is a subset of stays. No contact filter here. Count each fresh choice and each landing during the action stretch, including repeated choices at the same spot.

| Town | Event | Usable / all | No point | No list | 2.2 m | 5 m | 10 m | 20 m |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Sofia | hold | 291 / 324 | 1 | 32 | 1 / 0 | 15 / 0 | 43 / 2 | 118 / 8 |
| Sofia | stay | 609 / 609 | 0 | 0 | 57 / 25 | 71 / 30 | 93 / 34 | 256 / 56 |
| Sofia | stay outside hold | 254 / 254 | 0 | 0 | 10 / 0 | 15 / 0 | 27 / 4 | 105 / 5 |
| Neochori | hold | 222 / 263 | 0 | 41 | 9 / 1 | 26 / 3 | 73 / 19 | 145 / 42 |
| Neochori | stay | 385 / 385 | 0 | 0 | 87 / 53 | 125 / 70 | 191 / 106 | 280 / 154 |
| Neochori | stay outside hold | 224 / 224 | 0 | 0 | 36 / 29 | 51 / 35 | 96 / 53 | 163 / 79 |
| Kavala | hold | 80 / 97 | 0 | 17 | 2 / 0 | 28 / 0 | 33 / 2 | 46 / 3 |
| Kavala | stay | 149 / 149 | 0 | 0 | 29 / 8 | 33 / 19 | 39 / 21 | 57 / 27 |
| Kavala | stay outside hold | 59 / 59 | 0 | 0 | 1 / 1 | 3 / 1 | 9 / 3 | 18 / 9 |
| All | hold | 593 / 684 | 1 | 90 | 12 / 1 | 69 / 3 | 149 / 23 | 309 / 53 |
| All | stay | 1143 / 1143 | 0 | 0 | 173 / 86 | 229 / 119 | 323 / 161 | 593 / 237 |
| All | stay outside hold | 537 / 537 | 0 | 0 | 47 / 30 | 69 / 36 | 132 / 60 | 286 / 93 |

A fresh map replay checked the 1,827 events against exterior house corners and wall ends. The probe tests for a protected kneeling place and a nearby step out using real geometry. To be conservative, any spot on the decision's cover list within 2.2 m of that hiding place disqualifies it. This is a geometric estimate. Fixed offsets miss some corners. It says nothing about the route, the order, another soldier having the place, or the enemy remaining there. [Method and limitations](probes/town_corners/README.md#geometry-replay).

- Each soldier’s count of starts matches the number of actions that closed as holding, 684 overall. The source was incoming fire 577 times, hit 16, reconsideration once, Halt 89 and position once. The last two paths do not expose a full list through the same event. Even assuming all 90 lists empty adds at most 1, 1, 5 and 14 clear events respectively under the replay test. One more landing had no point. The nearest clear unoffered edge within 20 m was a wall in 42 of the 53 usable positive holds.
- **A stay need not be a missed hold.** Of 1,143 stays, 606 came while already holding. Only 308 stays ran a fresh search. For 421, staying or continuing already beat the bound on moving. Another 402 searches were throttled and 12 locked. Four of the 86 stays with a clear edge in reach followed a search, two of those outside holds. A skipped search leaves its candidate list empty. Among all stays, the nearest clear unoffered edge within 20 m was a wall in 236 of 237 cases. Repeated decisions can heavily weight one place.
- The ordinary `covHold` figure sums to 682 in the measured missions. The teamfight observer in `BTF_runObservedFight` polls owner logs. The action tap also caught a hold at elapsed 149.866 s in Neochori slot 6 and one at 150.060 s in Sofia slot 6 before the action flush. The latter adds one end within 5 m, without a line. Table 1 has exactly 150 samples per squad in both missions.

## What the observer changed

Slots 2 and 3 match east attacking, 5 and 4 match west attacking, controls first in each listing. Five pairs after the Kavala exclusion. Both run the full benchmark observer. The new observer also requests the mod's level 2 action trace, so this comparison includes that extra work. The figures are mission means of the ordinary benchmark output.

| Measure | Control | Observed | Range of observed minus control |
| --- | ---: | ---: | ---: |
| Frames/s | 59.04 | 58.86 | −0.9 to +1.1 |
| Mission time / wall time | 1.00 | 1.00 | 0 to 0 |
| Sustained stops, attackers | 32.4% | 31.8% | −12 to +7 points |
| Attacker gain | 41.86 m | 46.88 m | −14.0 to +34.4 m |
| Attackers alive | 81.8% | 81.6% | −17 to +13 points |
| Defenders alive | 68.2% | 72.2% | −4 to +8 points |
| Holds | 43.0 | 44.0 | −7 to +6 |

No gross clock change in the pairs. The fighting varied enough to hide an effect, particularly on ground gained and defender survival. The observer reads, casts rays and records results. It adds no orders or sightings and writes no mod state. Changes to timing can still change a fight. No human playtest or treatment comparison.

## Checks and findings beside the count

- [Action reader](../../tools/action_records.py). `Stretch.take` retains `up` and `summarise` includes it in the raw result map, but only literal `arrived` counts as arrival and `RESULTS` omits `up` in the rendered list. Sofia slot 1 had six turns, four `up` and zero reported arrivals. The [action producer](../../addons/main/lib/action.sqf) in `bcombat_fnc_action_end` and [teamfight observer](../../tools/test_harness/bcombat_test.VR/bench/teamfight_observer.sqf) in `BTF_runObservedFight` also schedule effect checks only for literal `arrived`. This study uses the parser, turn identity and first-round leg. It needs neither arrival summaries nor effect records.
- [Routine use](probes/routine_use/use.py). `observed` collects hit times relative to `BTF_t0`. `read` compares these directly to mission-time OPEN and CLOSE, so the hit window shifts. Sofia slot 1's offset was 2.745 s. This does not affect the earlier offer share. No hits are attributed here. Both tools are unchanged.
- [Corner code](../../addons/main/lib/corner.sqf). `bcombat_fnc_corner_tick_ask` can reject every place on the cheap line test and call `corner_none` without incrementing `asks`. `corner_end` can then count an offer as “not looked” even though a line test failed. The probe reads the change in the failure count. Also, a fresh stay can overlap a hold. In [suppression](../../addons/main/lib/suppression.sqf), `bcombat_fnc_evasive_cover` can call [`bcombat_fnc_task_hold_here`](../../addons/main/lib/task.sqf) when a contact leg yields to staying. An ordinary stay at rest need not start a hold.
- Sofia slot 4 caught an observer race. A scheduled CLOSE yielded during the record of one hold. The next frame logged it too, 16 ms later. The same soldier, place, threat, ten destinations and single holding CLOSE identify one landing. Only the later ID was sampled. The reader verifies both copies before combining them and rejects mismatches. The callback was made atomic before slots 6–8. The earlier observer and the final one differ by that guard. Raw files were retained.

## Reproduction and handoff

[Commands and log format](probes/town_corners/README.md). The runner uses the shared queue. All 24 fights completed with zero harness script diagnostics, 16 observed and five controls retained plus the three at the rejected site. Raw RPTs include the harness-allowlisted Linux pre-init content notice. The measured build's PBO SHA-256 was `e9e2685c0db0d64988202badc352fab5c51da71595d2383ea3f37a173a69b1fc`. Run IDs were `town-9e9e3bba`, `town-589ba01e`, `town-ef1fe055`, `town-175019cf`, `town-c3711cdb`. Final geometry replay `town-df678d75` passed all three missions. Logs remain ignored under `.hemttout/town/` in `fights`, `short` (rejected), and `replay`. Survey evidence is in `verified` and `north`.

HEMTT checks and unbinarised build, harness self-test, existing action reader tests and the probe reader tests passed. This is an opt-in research fixture. No addon, standard harness or production reader changed. No stock HC suite, multiplayer or human verification is claimed. Repeat matched fights on a quiet machine before judging small changes to turn or fire rates.
