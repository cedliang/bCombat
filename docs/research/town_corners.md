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

## What soldiers in the open were doing

**Start with soldiers who have stopped for several seconds without shooting.** The mod had no running task in 79.1% of still-open seconds and no cover decision on record in this contact in 50.1%. In only 2.4% did the last recorded search run and offer no spot. An ATTACK order was visible in 49.5%. It need not be what kept the soldier there.

**A possible first experiment.** From the sixth consecutive still-open sample, count a soldier with no current bCombat task, no shot in five seconds and suppression at most 25. That leaves 8,341 seconds, 31.1% of the row. Of these, 5,620 had no decision on record and 3,872 had ATTACK. A screened spot was within 5 m in 337 of 717 sampled seconds in this group, subject to the geometry limits below. Test a short voluntary cover comparison there, including staying put, with the existing order, permission and fire checks. Count actual starts, arrivals and firing from shelter, loss of open stretches over ten seconds, and any cost in shots, progress or survival. The sample does not establish a right to move or a causal benefit.

### Population

Twelve additional fights, four per final site, two attacks by each side. One second per soldier, with the same row definitions as Table 1. The first logs can answer the duration question. They lack the perceived point, the full decision note and the exact body and command at the same tick. The new observer adds fields to each of the two rows and records impacts. [Method, commands and log format](probes/town_corners/README.md#activity-on-open-ground).

| Measure | Sofia | Neochori | Kavala | All |
| --- | ---: | ---: | ---: | ---: |
| Fights | 4 | 4 | 4 | 12 |
| Contact seconds | 20,665 | 19,302 | 17,597 | 57,564 |
| Still, open | 8,869 | 8,882 | 9,046 | 26,797 |
| Moving | 7,263 | 6,731 | 5,560 | 19,554 |
| Stretches | 1,627 | 1,574 | 1,281 | 4,482 |
| Median / upper quartile, s | 3 / 7 | 4 / 7 | 4 / 8 | 4 / 7 |
| Seconds in stretches over 10 s | 3,455 (39.0%) | 3,695 (41.6%) | 5,094 (56.3%) | 12,244 (45.7%) |
| Seconds in stretches over 30 s | 1,008 (11.4%) | 942 (10.6%) | 2,254 (24.9%) | 4,204 (15.7%) |

Still and open took 46.6% of contact, moving 34.0%. In the original 16 fights these were 48.2% and 34.0%. The original 37,164 open seconds formed 5,979 stretches with median 4 s, upper quartile 8 s, 46.1% of seconds in stretches over 10 s and 16.8% over 30 s. Kavala stands out in both sets. Its new over-30 share was 24.9%, against 11.4% in Sofia and 10.6% in Neochori. Within Kavala alone the over-10 share ranged from 48.2% to 67.7% across fights.

### Who and what they were doing

Each split below has all still-open seconds in its column as denominator. An active waypoint was always MOVE. For the squad split, moving means at least a quarter of the squad on foot at 0.5 m/s or faster at that tick. Requiring half instead reduces that row from 12,289 to 3,522 seconds. A waypoint is firmer evidence than an instantaneous judgement of the squad's pace.

| Measure | Sofia | Neochori | Kavala | All |
| --- | ---: | ---: | ---: | ---: |
| attacking | 4,961 (55.9%) | 5,411 (60.9%) | 4,711 (52.1%) | 15,083 (56.3%) |
| defending | 3,908 (44.1%) | 3,471 (39.1%) | 4,335 (47.9%) | 11,714 (43.7%) |
| leader | 1,262 (14.2%) | 1,330 (15.0%) | 1,377 (15.2%) | 3,969 (14.8%) |
| follower | 7,607 (85.8%) | 7,552 (85.0%) | 7,669 (84.8%) | 22,828 (85.2%) |
| MOVE, squad moving | 4,441 (50.1%) | 4,328 (48.7%) | 3,520 (38.9%) | 12,289 (45.9%) |
| MOVE, squad halted | 1,781 (20.1%) | 1,423 (16.0%) | 1,697 (18.8%) | 4,901 (18.3%) |
| no waypoint | 2,647 (29.8%) | 3,131 (35.3%) | 3,829 (42.3%) | 9,607 (35.9%) |
| All on MOVE | 6,222 (70.2%) | 5,751 (64.7%) | 5,217 (57.7%) | 17,190 (64.1%) |
| PRONE | 3,024 (34.1%) | 2,675 (30.1%) | 2,969 (32.8%) | 8,668 (32.3%) |
| CROUCH | 3,645 (41.1%) | 3,911 (44.0%) | 3,819 (42.2%) | 11,375 (42.4%) |
| STAND | 2,200 (24.8%) | 2,296 (25.9%) | 2,258 (25.0%) | 6,754 (25.2%) |
| Fired within 5 s | 1,689 (19.0%) | 1,836 (20.7%) | 1,030 (11.4%) | 4,555 (17.0%) |
| No shot within 5 s | 7,180 (81.0%) | 7,046 (79.3%) | 8,016 (88.6%) | 22,242 (83.0%) |
| Suppression zero | 7,266 (81.9%) | 6,844 (77.1%) | 7,513 (83.1%) | 21,623 (80.7%) |
| Suppression 1–25 | 1,156 (13.0%) | 1,504 (16.9%) | 1,002 (11.1%) | 3,662 (13.7%) |
| Suppression above 25 | 447 (5.0%) | 534 (6.0%) | 531 (5.9%) | 1,512 (5.6%) |

### Task and native command

Task names omit `bcombat_fnc_task_`. The command split starts at ATTACK, which was the only engine attack command observed. No task and no recent shot coincided in 17,914 seconds (66.9%). Of those, 11,232 also had no cover decision on record in this contact. A soldier can still be aiming, watching or following an order.

| Measure | Sofia | Neochori | Kavala | All |
| --- | ---: | ---: | ---: | ---: |
| No task | 7,118 (80.3%) | 6,924 (78.0%) | 7,152 (79.1%) | 21,194 (79.1%) |
| Move to cover | 1,280 (14.4%) | 1,465 (16.5%) | 1,547 (17.1%) | 4,292 (16.0%) |
| Fire | 467 (5.3%) | 471 (5.3%) | 342 (3.8%) | 1,280 (4.8%) |
| Throw | 1 (0.0%) | 22 (0.2%) | 5 (0.1%) | 28 (0.1%) |
| Peek | 3 (0.0%) | 0 (0.0%) | 0 (0.0%) | 3 (0.0%) |
| ATTACK | 5,006 (56.4%) | 3,960 (44.6%) | 4,295 (47.5%) | 13,261 (49.5%) |
| MOVE | 2,937 (33.1%) | 3,878 (43.7%) | 2,527 (27.9%) | 9,342 (34.9%) |
| empty | 828 (9.3%) | 836 (9.4%) | 1,896 (21.0%) | 3,560 (13.3%) |
| STOP | 35 (0.4%) | 124 (1.4%) | 186 (2.1%) | 345 (1.3%) |
| SUPPORT | 32 (0.4%) | 43 (0.5%) | 88 (1.0%) | 163 (0.6%) |
| HEAL SOLDIER | 13 (0.1%) | 39 (0.4%) | 43 (0.5%) | 95 (0.4%) |
| HEAL SELF | 17 (0.2%) | 0 (0.0%) | 10 (0.1%) | 27 (0.1%) |
| JOIN | 1 (0.0%) | 2 (0.0%) | 1 (0.0%) | 4 (0.0%) |

### Last decision during this contact

These are seconds carrying the last result, so a single answer may count for a long time. Take the last cover note, or a newer voluntary cover action if one started. A covered move can end while its note stays. Of 5,528 seconds whose last request returned early because a trip was already running, 3,385 no longer had a current cover trip. No note does not establish that no decision was ever attempted. Early refusals and overwrites, and voluntary proposals which never left an action, limit what can be recovered. Contact begins after the previous non-contact tick, uncertain by up to a sample.

| Measure | Sofia | Neochori | Kavala | All |
| --- | ---: | ---: | ---: | ---: |
| No record | 4,427 (49.9%) | 3,988 (44.9%) | 5,008 (55.4%) | 13,423 (50.1%) |
| Early exit | 2,097 (23.6%) | 2,443 (27.5%) | 1,913 (21.1%) | 6,453 (24.1%) |
| cover | 1,248 (14.1%) | 1,794 (20.2%) | 1,689 (18.7%) | 4,731 (17.7%) |
| stay | 629 (7.1%) | 301 (3.4%) | 379 (4.2%) | 1,309 (4.9%) |
| continue | 0 (0.0%) | 18 (0.2%) | 1 (0.0%) | 19 (0.1%) |
| press | 468 (5.3%) | 338 (3.8%) | 56 (0.6%) | 862 (3.2%) |
| smoke | 0 (0.0%) | 0 (0.0%) | 0 (0.0%) | 0 (0.0%) |
| Age through 5 s | 1,357 (15.3%) | 1,333 (15.0%) | 1,043 (11.5%) | 3,733 (13.9%) |
| Age over 5 through 15 s | 907 (10.2%) | 1,119 (12.6%) | 807 (8.9%) | 2,833 (10.6%) |
| Age over 15 through 30 s | 912 (10.3%) | 1,052 (11.8%) | 855 (9.5%) | 2,819 (10.5%) |
| Age over 30 s | 1,266 (14.3%) | 1,390 (15.6%) | 1,333 (14.7%) | 3,989 (14.9%) |
| Request from incoming fire | 4,056 (45.7%) | 4,154 (46.8%) | 2,977 (32.9%) | 11,187 (41.7%) |
| Request from hit | 95 (1.1%) | 289 (3.3%) | 96 (1.1%) | 480 (1.8%) |
| Halt move | 279 (3.1%) | 449 (5.1%) | 965 (10.7%) | 1,693 (6.3%) |
| Position move | 12 (0.1%) | 2 (0.0%) | 0 (0.0%) | 14 (0.1%) |

Age and request source each omit the same no-record row. Cover comprises 3,024 seconds carrying a queued choice and 1,707 carrying a voluntary move. A request can also be answered from cache or return an existing move. The next table partitions all still-open seconds by the search or reason for exiting. The last two rows are subsets showing which throttled and locked requests ended before comparison.

| Measure | Sofia | Neochori | Kavala | All |
| --- | ---: | ---: | ---: | ---: |
| No record | 4,427 (49.9%) | 3,988 (44.9%) | 5,008 (55.4%) | 13,423 (50.1%) |
| Search offered a spot | 1,286 (14.5%) | 1,572 (17.7%) | 824 (9.1%) | 3,682 (13.7%) |
| Search offered none | 358 (4.0%) | 253 (2.8%) | 30 (0.3%) | 641 (2.4%) |
| voluntary halt | 279 (3.1%) | 449 (5.1%) | 965 (10.7%) | 1,693 (6.3%) |
| voluntary position | 12 (0.1%) | 2 (0.0%) | 0 (0.0%) | 14 (0.1%) |
| Already running to cover | 1,780 (20.1%) | 1,991 (22.4%) | 1,757 (19.4%) | 5,528 (20.6%) |
| throttled | 319 (3.6%) | 308 (3.5%) | 158 (1.7%) | 785 (2.9%) |
| locked | 0 (0.0%) | 4 (0.0%) | 47 (0.5%) | 51 (0.2%) |
| Move could not beat a held option | 296 (3.3%) | 127 (1.4%) | 213 (2.4%) | 636 (2.4%) |
| protected cache | 78 (0.9%) | 105 (1.2%) | 0 (0.0%) | 183 (0.7%) |
| press cache | 0 (0.0%) | 13 (0.1%) | 0 (0.0%) | 13 (0.0%) |
| unavailable | 0 (0.0%) | 64 (0.7%) | 44 (0.5%) | 108 (0.4%) |
| Explicit order | 33 (0.4%) | 0 (0.0%) | 0 (0.0%) | 33 (0.1%) |
| no anchor | 1 (0.0%) | 6 (0.1%) | 0 (0.0%) | 7 (0.0%) |
| Of throttled, early exit | 205 (2.3%) | 260 (2.9%) | 89 (1.0%) | 554 (2.1%) |
| Of locked, early exit | 0 (0.0%) | 4 (0.0%) | 23 (0.3%) | 27 (0.1%) |

In the 6,453 seconds carrying an early exit, 5,528 had returned an existing move, 183 reused a protected position, 13 reused press, 33 preserved an explicit order and 696 returned no choice. The last group comprised 554 seconds throttled, 108 unavailable, 27 locked and 7 without an anchor. A scored press can also leave the soldier where he is when no spot was available. No smoke winner appeared.

### Where the nearest screen was

The first distance is along the ray from his current position to his perceived threat, at 0.60 m. Within 2 m is zero by definition. For a separate question, the second distance is how far he would have to shift in **any direction** to a place with its own screen within 2 m towards that same point.

| Measure | Sofia | Neochori | Kavala | All |
| --- | ---: | ---: | ---: | ---: |
| ≤2 m | 0 (0.0%) | 0 (0.0%) | 0 (0.0%) | 0 (0.0%) |
| 2–5 m | 1,123 (12.7%) | 1,048 (11.8%) | 1,816 (20.1%) | 3,987 (14.9%) |
| 5–10 m | 927 (10.5%) | 828 (9.3%) | 838 (9.3%) | 2,593 (9.7%) |
| 10–20 m | 2,174 (24.5%) | 1,859 (20.9%) | 1,647 (18.2%) | 5,680 (21.2%) |
| None within 20 m | 4,611 (52.0%) | 5,103 (57.5%) | 4,410 (48.8%) | 14,124 (52.7%) |
| No point | 34 (0.4%) | 44 (0.5%) | 335 (3.7%) | 413 (1.5%) |

The next denominator is the one-in-twelve sample of still-open seconds, selected by a fixed hash of the observation key, including unknowns. Search a one-metre grid for a dry spot with body clearance and a hard screen. This is a possible place. It can be inaccessible, inside a building or outside the soldier's orders. Narrow or elevated places can be missed.

| Measure | Sofia | Neochori | Kavala | All |
| --- | ---: | ---: | ---: | ---: |
| Sample | 771 | 736 | 753 | 2,260 |
| ≤2 m | 146 (18.9%) | 124 (16.8%) | 128 (17.0%) | 398 (17.6%) |
| 2–5 m | 199 (25.8%) | 295 (40.1%) | 213 (28.3%) | 707 (31.3%) |
| 5–10 m | 215 (27.9%) | 250 (34.0%) | 243 (32.3%) | 708 (31.3%) |
| 10–20 m | 190 (24.6%) | 58 (7.9%) | 140 (18.6%) | 388 (17.2%) |
| >20 m | 17 (2.2%) | 1 (0.1%) | 0 (0.0%) | 18 (0.8%) |
| unknown | 2 (0.3%) | 2 (0.3%) | 25 (3.3%) | 29 (1.3%) |
| disagreement | 2 (0.3%) | 6 (0.8%) | 4 (0.5%) | 12 (0.5%) |

With the stated clearance check, 1,105 of 2,260 sampled seconds (48.9%) had a screened place within 5 m. Using the mod's two shorter-height crossbars in place of the vertical and lateral room check gives 1,545 (68.4% of the sample). The choice of body test matters. No path or permission was tested.

**Calibration finding.** On a fresh server a bare grid replay reproduced the original forward distance band in only 1,483 of 2,231 checkable samples. It missed 732 screens outright. Querying nearby terrain objects and their FireGeometry boxes before casting recovered 2,219 agreements. The 12 remaining disagreements are excluded from the distance bins. The engine mechanism behind this difference is unknown. The earlier [corner replay](probes/town_corners/replay.sqf) in `TC_measure` queries local model boxes, but does not check the entire downrange ray against a live observation. Its sensitivity to unloaded obstructions is unknown. Table 2 and its replay are unchanged.

### How much the original screen test misses

Each check uses the same open seconds and the same perceived point. The count is how many gain a screen. The 413 seconds without a point remain unknown. The actual stance test uses the mod's nominal body height for that pose.

| Measure | Sofia | Neochori | Kavala | All |
| --- | ---: | ---: | ---: | ---: |
| 0.60 m, within 4 m | 885 (9.98%) | 732 (8.24%) | 1,160 (12.82%) | 2,777 (10.36%) |
| Own pose, within 2 m | 41 (0.46%) | 53 (0.60%) | 12 (0.13%) | 106 (0.40%) |
| Own pose, within 4 m | 705 (7.95%) | 732 (8.24%) | 1,067 (11.80%) | 2,504 (9.34%) |

Among 8,668 prone seconds, lowering the ray at the original 2 m recovered **62** (0.23% of the whole open row). Twelve were terrain, none identified as wall or fence, 50 other solids. At 4 m and prone height 781 seconds had a screen, including 37 behind terrain and 118 behind a mapped wall or fence. Only 102 of the 781 needed the lower ray when both reached 4 m, including 25 terrain and four wall or fence. Most of the gain came from distance. A wall hit alone cannot tell its height.

### What ended a stretch

Take the next observed transition. A death or hit in the final interval takes priority, then a new hold, then the next sample. A hit followed by another still-open sample leaves the stretch intact. The first column below counts stretches. The second weights each ending by the length of that stretch. A transition alone cannot establish the cause of a stop.

| Next observation | Stretches / 4,482 | Seconds / 26,797 |
| --- | ---: | ---: |
| moves on attack | 1,611 (35.9%) | 9,431 (35.2%) |
| moves to cover | 1,178 (26.3%) | 6,385 (23.8%) |
| moves with squad | 958 (21.4%) | 4,947 (18.5%) |
| fight ends | 181 (4.0%) | 2,302 (8.6%) |
| moves otherwise | 165 (3.7%) | 916 (3.4%) |
| close screen | 157 (3.5%) | 1,016 (3.8%) |
| contact lapses | 101 (2.3%) | 1,284 (4.8%) |
| dies | 60 (1.3%) | 323 (1.2%) |
| hold | 41 (0.9%) | 74 (0.3%) |
| hit | 30 (0.7%) | 119 (0.4%) |

### Moving

The denominator changes to moving seconds. A mod cover trip wins overlaps. Otherwise count ATTACK, formation, MOVE with waypoint and leader planning, then the remainder. The order and task can outlast the actual step or be replaced while it continues.

| Measure | Sofia | Neochori | Kavala | All |
| --- | ---: | ---: | ---: | ---: |
| Seconds | 7,263 | 6,731 | 5,560 | 19,554 |
| cover hop | 708 (9.7%) | 419 (6.2%) | 232 (4.2%) | 1,359 (6.9%) |
| other cover travel | 1,163 (16.0%) | 1,583 (23.5%) | 1,147 (20.6%) | 3,893 (19.9%) |
| attack | 3,389 (46.7%) | 2,673 (39.7%) | 2,517 (45.3%) | 8,579 (43.9%) |
| formation | 1,033 (14.2%) | 1,153 (17.1%) | 1,109 (19.9%) | 3,295 (16.9%) |
| waypoint | 614 (8.5%) | 523 (7.8%) | 399 (7.2%) | 1,536 (7.9%) |
| other | 356 (4.9%) | 380 (5.6%) | 156 (2.8%) | 892 (4.6%) |
| hold in 5 s | 715 (9.8%) | 613 (9.1%) | 309 (5.6%) | 1,637 (8.4%) |
| No hold in next 5 s | 6,320 (87.0%) | 5,912 (87.8%) | 5,052 (90.9%) | 17,284 (88.4%) |
| Fight ended before 5 s | 228 (3.1%) | 206 (3.1%) | 199 (3.6%) | 633 (3.2%) |

An attack order was visible in 10,864 moving seconds (55.6%), including 2,285 assigned to bCombat cover travel above. A hold started within 5 s for 1,637 seconds. Of these, 1,548 were already on a mod cover trip. The five-second window uses mission time and the same soldier, with ties resolved by log order. The final 633 incomplete windows without an observed hold are shown separately.

### Checks and limits

All twelve dedicated-server fights passed the harness with zero script diagnostics. Same v1.30 PBO, sites, 150 s, orders and settings as the first count. They ran at 53.8–59.5 frames/s with rounded mission time / wall time 1.00. The queue was shared. The new fights averaged 47.85 m of attacker gain and 31.6% sustained stops against 47.7 m and 31.6% in the original observed fights. These are unpaired runs with a different town mix. They cannot rule out an observer effect. The new frame handler took 1.50 to 3.31 s over a fight, up to 35 ms in one frame. Same-frame records matter. Two soldiers died just after a tick at its exact mission timestamp.

Run IDs `town-78de13c2`, `town-3ac8f867`, `town-490d992a`. The new fight logs are in `.hemttout/town/activity`. Use the validated `town-dad1fa40` under `.hemttout/town/loaded` for the nearby distances. Discard the earlier `nearby`, `groundcheck` and `raycheck` calibration outputs for that purpose. The only changes are to the opt-in probe and this report. No gameplay change or human playtest.

## Voluntary cover before incoming fire

Halt Cover did nearly all the work. Allowing 20 m trips almost eliminated empty Halt searches in the observed comparisons. The extra reach gave no consistent shift from still-open time into holds or corners. Contact Cover never issued a trip. Free positioning seldom got as far as a search. **The common loss came before geometry.** Often the squad had contact and the soldier knew of a target, but he had no usable date for it.

### Comparison and spread

Use the twelve activity fights above as A. Add 36 new fights on the same v1.30 PBO and final sites. Each arm has four fights per town, west attacking twice and east twice. Slots match the orders, location and attacking side, with no common random seed. The earlier 16 observed fights have a different mix. All percentages below use the activity definition of contact and the original screen test.

B enabled `bcombat_allow_contact_cover`. C widened `bcombat_halt_radius` from [8, 6] to [20, 20] m for members and leaders and `bcombat_halt_max_travel` from 10 to 20 m. D did both. These are mission overrides. The two Halt values are script variables. They also bound Contact. The unchanged global `bcombat_cover_radius` already allows 40 m for objects and 25 m for houses. The two local searches allow up to 5 m extra to find object centres. Free positioning retains the global radii. No change to the 3 m shortest trip, 15 m minimum threat range, orders or behaviour code. [Runner, readbacks and measurement](probes/town_corners/README.md#how-the-three-voluntary-ways-to-cover-fare).

First compare two fights of **the same arm, town and direction**. Six absolute gaps per arm. Median and largest gap, percentage points for shares.

| Arm | Still open | Hold | Turns | Attackers alive | Dead | Gain m | Sustained stops |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| A | 2.49 / 10.11 | 2.63 / 5.75 | 1 / 4 | 2 / 9 | 4 / 9 | 11.1 / 21.8 | 6.5 / 11 |
| B | 4.22 / 9.21 | 3.32 / 4.94 | 0.5 / 3 | 3 / 5 | 4.5 / 6 | 11.6 / 21.2 | 4.5 / 7 |
| C | 2.44 / 5.84 | 1.81 / 3.20 | 2.5 / 7 | 2.5 / 7 | 2 / 5 | 15.35 / 40.2 | 1.5 / 4 |
| D | 2.67 / 11.15 | 1.58 / 4.89 | 2 / 8 | 1 / 3 | 4.5 / 7 | 6 / 28.2 | 2.5 / 7 |

### Where the time went

Pooled percentages of contact seconds. The first four shares partition the clock. Offered means unseated and seated means waiting. Turn includes the subset with fire. The last column counts actions per fight and gives the range, including turns between samples.

| Arm | Contact s | Moving | Still open | Close | Hold | Offered | Seated | Turn | With fire | Turns per fight |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| A defaults | 57,564 | 33.97 | 46.55 | 7.61 | 11.87 | 0.500 | 0.233 | 0.342 | 0.191 | 3.00 (0–6) |
| B Contact | 56,896 | 33.78 | 48.24 | 8.41 | 9.58 | 0.501 | 0.079 | 0.130 | 0.046 | 1.25 (0–4) |
| C wide | 55,966 | 33.31 | 47.87 | 8.12 | 10.70 | 0.563 | 0.175 | 0.272 | 0.080 | 2.67 (0–7) |
| D both | 57,130 | 33.09 | 46.88 | 7.57 | 12.45 | 0.800 | 0.254 | 0.273 | 0.123 | 2.42 (0–11) |

Fight means and individual ranges. Survivors are out of 24 attackers, deaths out of 48 soldiers. Gain and sustained stops use the benchmark's attacker figures. The stop share counts samples from four seconds into a stop below 0.3 m/s.

| Arm | Attackers alive | Dead | Gain m | Sustained stops % | Turns with fire per fight |
| --- | ---: | ---: | ---: | ---: | ---: |
| A | 19.33 (11–23) | 10.67 (5–18) | 47.85 (35.4–68.5) | 31.58 (25–43) | 1.50 (0–4) |
| B | 20.08 (14–23) | 10.42 (7–18) | 46.14 (29–60.7) | 32.50 (24–43) | 0.42 (0–1) |
| C | 19.83 (15–23) | 10.33 (3–15) | 46.52 (26–74.4) | 33.33 (27–39) | 0.58 (0–4) |
| D | 19.67 (17–23) | 10.50 (6–15) | 46.54 (36.5–71.6) | 30.50 (22–41) | 1.00 (0–3) |

Change within the twelve matched slots. Each cell gives the mean change, range and number of slots higher / lower, omitting ties. This weights each fight equally. The last row isolates the extra reach with Contact enabled.

| Comparison | Still open, points | Hold, points | Turns per fight |
| --- | ---: | ---: | ---: |
| B less A | +1.58 (−4.48 to +10.60) 7/5 | −2.39 (−8.26 to +4.27) 2/10 | −1.75 (−5 to +1) 1/10 |
| C less A | +1.23 (−7.37 to +10.44) 8/4 | −1.11 (−6.98 to +3.60) 6/6 | −0.33 (−6 to +5) 4/6 |
| D less A | +0.27 (−9.93 to +12.75) 5/7 | +0.61 (−5.77 to +6.50) 8/4 | −0.58 (−6 to +7) 2/8 |
| D less B | −1.31 (−10.24 to +11.00) 4/8 | +3.00 (−3.41 to +8.27) 9/3 | +1.17 (−3 to +9) 6/5 |

D against A gave more hold time in Sofia (15.53% against 14.97%) and Kavala (10.98% against 6.98%), less in Neochori (10.38% against 12.99%). Neochori provided one turn in D against nine in A. Sofia provided 21 of D's 29 turns. B had fewer turns than A in ten slots despite issuing no Contact move. The within-arm spread, reversals between sites and different result of widening with Contact off make a causal reading unsafe.

### First failed check on a still-open second

There were 26,797 such seconds in A, 27,444 in B, 26,793 in C and 26,785 in D. A lacks the active target, group clock, work deadlines and comparison traces. Its activity records show a task on 20.91%, engine attack on 49.49% and an active waypoint on 64.15%. Just 11.82% had no task, command or waypoint, three necessary conditions for free positioning. Contact was off on 100% of A and C. The full count below therefore covers **81,022 seconds for Halt and free positioning** in B through D, **54,229 for Contact** in B and D. Detail distance was −1 in every fight, so the detail gate accounts for zero.

Each column gives the percentage of **all** its enabled seconds failing first at that check. A candidate got through the sampled checks. The three columns are separate questions about the same soldier. A dash means zero or inapplicable. Read the shared rows first, then the relevant branch. The branch tables combine the same check across arms. The reader prints the counts and percentages by arm as well.

| Shared check | Halt % | Contact % | Free position % |
| --- | ---: | ---: | ---: |
| Outside COMBAT | 0.02 | 0.01 | 0.02 |
| Active task | 18.46 | 18.72 | 18.46 |
| Movement already held | 1.18 | 1.31 | 1.18 |
| No live target | 1.72 | 1.58 | 1.72 |
| Knowledge flags clear | 0.03 | 0.02 | 0.03 |
| Knows of target, no date | 30.23 | 28.83 | 30.23 |
| Date at least 30 s old | 12.19 | 12.54 | 12.19 |
| Unsplit date or knowledge refusal in pilot | 1.10 | 1.64 | 1.10 |
| Cannot place threat reliably | 4.66 | 4.59 | 4.66 |

| Further check in each branch | Halt % | Contact % | Free position % |
| --- | ---: | ---: | ---: |
| MOVE outside formation | 5.11 | – | – |
| Search cooldown | 4.73 | 0.92 | 0.41 |
| Other movement owner or evasion | 0.04 | – | – |
| 3D speed at least 0.5 m/s | &lt;0.01 | – | &lt;0.01 |
| Other command | 0.42 | – | 0.27 |
| Engine attack | – | 13.10 | 11.58 |
| Is leader | – | 5.56 | – |
| Leader missing or dead | – | 1.03 | – |
| Movement permission | – | 0.57 | – |
| Grenade evasion | – | &lt;0.01 | &lt;0.01 |
| Outside formation | – | 2.06 | – |
| Leader below 0.5 m/s | – | 5.50 | – |
| Squad halted | – | 0.21 | – |
| Squad not halted | 15.47 | – | 0.25 |
| Target closer than 8 m | – | – | 0.03 |
| Beyond weapon range | – | – | &lt;0.01 |
| MOVE | – | – | 11.32 |
| Busy command, includes MOVE in pilot | – | – | 0.86 |
| Scouting | – | – | 0.03 |
| No ammunition | – | – | 0.16 |
| Above initiative suppression threshold | – | – | 0.49 |
| Already has a working view | – | – | 1.96 |
| No recent sight evidence | – | – | 1.10 |
| Suppression above 25 | 1.51 | 0.42 | 0.31 |
| Inside 15 m at distance check | 0.03 | 0.01 | 0.02 |
| Active movement plan | – | – | &lt;0.01 |
| Active waypoint | – | – | 0.01 |
| Fire inhibited | – | – | 0.03 |
| Different assigned target | – | – | 0.32 |
| Different attack target | – | – | &lt;0.01 |
| Mission stance | – | – | 0.44 |
| Fired within 2 s | – | – | 0.16 |
| Hit within 2 s | – | 0.01 | &lt;0.01 |
| Suppressed within 2 s | 0.53 | 0.20 | 0.07 |
| Sighting already used | – | – | 0.02 |
| Outside slot radius | 0.80 | – | – |
| Fix at least 10 s old | – | 0.52 | – |
| Fix too uncertain | – | 0.01 | – |
| No permitted peek stance | – | 0.27 | – |
| Already sheltered | 0.25 | 0.04 | – |
| Another choice dominates search | – | &lt;0.01 | – |
| No qualifying spot, combined | 0.11 | 0.33 | – |
| Winner below 3 m | 0.25 | – | – |
| Winner beyond limit | &lt;0.01 | – | – |
| No projected firing lane | – | – | 0.49 |
| Lane found, no usable trip | – | – | 0.02 |
| Candidate survives | 1.17 | – | 0.05 |

The rows reflect each function's order of tests even where the table groups like checks together. Earlier checks hide later ones. Counting them independently, the squad failed the mod's halt test in **54,907 of 81,022 seconds (67.77%)**, the soldier had an engine attack in **39,342 (48.56%)** and both applied in 26,382 (32.56%). The mod looks for a leader who has settled for 3 s with no outstanding travel, or is under the mod's own movement control. An engine attack permits Halt at the soldier's own position. Contact refuses it. Free positioning allows a stalled ATTACK into the initiative checks, then requires an empty command. The held positioning path cannot apply to a still-open soldier.

The target and placement rows together account for 40,453 seconds (49.93%). `initiative_target` uses the attack target or nearest known enemy. `knowledge_from_raw` needs a dated sighting or endangerment. Of the 24,492 clearly undated seconds, 7,594 were already at a mod halt. Of these, **6,437** had a recent squad sight, a perceived point, no incoming fire counted in 15 s, no shot in 5 s, suppression at most 25 and a compatible Halt command. Of these, 3,472 had an engine attack. The squad sight or the observer's point might belong to another target. No claim that all 6,437 are eligible. The first Sofia B log groups 892 earlier knowledge refusals and includes MOVE in the busy command row. All subsequent logs split these.

Halt's sampled slot refusals were 292 / 27,444 in B, 161 / 26,793 in C and 196 / 26,785 in D. The 3 m floor rejected 72, 60 and 68 returned winners respectively. Contact checks the destination against the slot and travel limits during selection, with no separate test of whether the soldier starts in the slot. In D, 83 sampled searches lacked a qualifying destination. Of these, 24 returned no finalist, none had only sub-3 m finalists, two failed the remaining destination or pose filters and 57 had a filtered spot but no surviving engagement option. The last group can include pruning by the existing comparison and the evaluation budget as well as a blocked lane. The B logs combine these failures. A missing option alone cannot distinguish them.

### How often the mod tried

A try here means the mod actually charged the work clock. The denominator is minutes spent still and open, assigning work to the last sample before the charge. Returns before that point leave no work record. The shared comparison ran after such a sample 6.51, 5.77 and 5.32 times per minute in B, C and D respectively. One comparison can try several searches or none. The one-second checks above measure states that can prevent a search. They do not count literal function entries.

| Mechanism | B tries / rate | C tries / rate | D tries / rate | Pooled rate when on | Issued from tries |
| --- | ---: | ---: | ---: | ---: | ---: |
| Halt | 317 / 0.693 | 293 / 0.656 | 314 / 0.703 | 0.684 | 346 / 924 |
| Contact | 50 / 0.109 | off | 51 / 0.114 | 0.112 | 0 / 101 |
| Free positioning | 62 / 0.136 | 48 / 0.107 | 60 / 0.134 | 0.126 | 9 / 170 |

| Outcome among charged tries | Halt % | Contact % | Free position % |
| --- | ---: | ---: | ---: |
| Already sheltered | 12.23 | – | – |
| No spot | 7.14 | – | – |
| Travel or destination refused | 13.96 | – | – |
| No offer, reason unresolved | – | 100 | 91.18 |
| Continue won | 19.70 | – | 1.18 |
| Advance won | 3.68 | – | – |
| Fire won | 2.38 | – | – |
| Recover won | 2.27 | – | 0.59 |
| Suppress won | 0.97 | – | – |
| Position won | 0.22 | – | – |
| Halt won | – | – | 1.76 |
| Issued | 37.45 | – | 5.29 |

Of the 317 actual Halt tries in B, 63 found no spot and 92 issued. C had one empty search in 293 and issued 138. D had two in 314 and issued 116. Continue beat the Halt offer 55, 46 and 81 times respectively. A larger search can find a place too expensive to reach. The work clock is charged even then. Contact charged 193 tries across **all** states in B and D. No Contact offer appeared in any logged comparison.

### From a request to a corner

All states in the twelve fights per arm. Each cell is requests / starts / recorded arrivals. A start requires an admitted leg and 0.5 m progress towards the goal, following the action reader. Free positioning borrows the Halt trigger. Identify it from the request intent. An explicit position trigger denotes travel from an existing hold.

| Arm | Halt | Contact | Free position | Held transfer |
| --- | ---: | ---: | ---: | ---: |
| A | 162 / 125 / 92 | 0 / 0 / 0 | 5 / 3 / 1 | 4 / 2 / 0 |
| B | 110 / 79 / 60 | 0 / 0 / 0 | 1 / 1 / 1 | 5 / 4 / 2 |
| C | 158 / 126 / 93 | 0 / 0 / 0 | 4 / 4 / 0 | 7 / 6 / 3 |
| D | 141 / 114 / 83 | 0 / 0 / 0 | 9 / 8 / 5 | 8 / 7 / 5 |

Every request in these rows had an admitted leg except one Halt request in D. Across C and D, 68 Halt requests had a recorded goal beyond 10 m. Of these 37 arrived and 16 timed out. No such trip occurred in A or B. The longer journeys are a visible cost. The ordinary fight figures provide no stable estimate of a casualty or progress cost.

Now restrict to requests after a **still-open tick**. Count contact seconds on the resulting hold, including the subset spent at any stage of a corner and the subset in a turn. A previous open tick does not establish that those seconds would otherwise have stayed open.

| Arm | Halt requests | Holds observed | Hold s | Corner s | Turn s | Free requests / holds / hold s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| A | 141 | 79 | 1,194 | 0 | 0 | 1 / 1 / 103 |
| B | 92 | 48 | 688 | 33 | 10 | 0 / 0 / 0 |
| C | 138 | 79 | 1,085 | 0 | 0 | 4 / 0 / 0 |
| D | 116 | 68 | 1,097 | 55 | 11 | 5 / 3 / 122 |

Free positioning produced three corner seconds in D, none turning. C's Halt trips as a whole produced 22 turn seconds, all from trips without a preceding still-open tick. Across all arms, only 21 sampled turn seconds followed a still-open tick into a voluntary trip. Most turn time came by other routes. Widening with Contact enabled gave 34 more seconds per fight on those Halt holds on average, ranging from 61 fewer to 139 more. With Contact off it gave nine fewer, ranging from 210 fewer to 130 more.

### What to try next

1. Halt was the only substantial route from this row into a hold. A had the most time on those holds.
2. Increasing its reach to 20 m removed most empty searches, with 16 timeouts on the 68 longer requests.
3. D had the most total hold time. It still had more open time and fewer turns than A. No setting reliably converted open time into corners.
4. Test one small change to Halt alone. For a known but undated enemy, accept a fresh `squad_view_age` for **that same enemy** at target selection and the Halt recheck. Use only the soldier's own perceived place. Keep orders, the halt test, the comparison and the normal leash.
5. Count newly dated eligible samples, offers, actual arrivals, resulting hold and firing-turn seconds, then compare matched open time, deaths, progress and sustained stops. Do not grant a personal sighting or permission to fire.

### Checks and limits of this comparison

The 36 new fights passed the harness with no reported script errors or warnings. They ran at 56.1–60.3 frames/s with rounded mission/wall ratio 1.00. The new frame handler took 1.75–3.63 s per 150 s fight and peaked at 39 ms in one frame. The saved fights had the earlier observer and no extra decision logging. An effect from timing or extra geometry work remains possible. There were 227,556 contact seconds, 107,819 still open. Seconds on one soldier are correlated. There are only twelve fights per arm.

Two discrepancies are left for the owning code.

- `BTF_runObservedFight` in `tools/test_harness/bcombat_test.VR/bench/teamfight_observer.sqf` drains the owner log in samples. In C, Sofia slot 3, the request for soldier 11 at 149.49 s has no owner event before the end. A matching work clock and actual Halt decision identify it. It had no measured start.
- In D, Neochori slot 1, soldier 30, `action.sqf` in `bcombat_fnc_action_backstop` recorded a cancellation with no reason at 36.15 mission seconds. The hold appeared at 36.149 and persisted across samples until a Halt release. `task.sqf` in `bcombat_fnc_task_move_to_cover` normally logs holding after `cover_hold_begin`. The cause of the missing transition is unresolved. Preserve 83 recorded arrivals and 84 observed Halt holds for D. Only an independently sampled hold for the same soldier within 10 ms and without a matching holding CLOSE qualifies for this exception.

The saved A logs remain under `.hemttout/town/activity`. New logs are under `.hemttout/town/arms`, in B (`town-0b64d218`, `town-2a98d6f1`, `town-6d80d652`), C (`town-2e7aeed2`) and D (`town-208e03a0`). All use the same build digest. No change to the mod or harness and no human playtest.

## Both dev switches in the towns

Before the first fight I set the same limits as in the [Halt panel](../plans/own_halt_cover.md).
The harm lines are 10 m less ground gained by the attackers, five percentage
points more sustained stops or 1.5 more dead on the two sides per fight.
For each of all minus body, body minus none and all minus none, take the
twelve differences matched by town and slot and a two-sided 95% Student
interval on their mean. An interval wholly beyond the line counts as harm.
A line inside the interval leaves that size of harm unresolved.

**What the extra holds bought.** Of 636 contact seconds on a hold begun with a
squad date or a personal halt, 90 (14.2%) were in an active corner state.
Watching a lane accounts for 75 of them. Six looks showed nobody and drew
no shot. There was one other turn, with fire. Of the 122 choices leading
to those trips, only three had a different finalist with a direct corner
or usable lane when the chosen spot had neither, against the original
threat point. Changing the order of those finalists alone has little room
to help.

### The three arms

[Reproduction and definitions](probes/town_corners/README.md#both-dev-switches-in-the-towns).
One working build at `8556bae2`. Thirty-six 150 s fights, 24 against 24,
in Sofia, Neochori and Kavala. Each arm ran slots 1, 3, 4 and 6 in each town,
twice each way. Match the scene and attacking side. The engine makes its own
random choices. **None** has both dev switches off. **Body** adds the hold
in place, lifted bars, memory and watching corner together. **All** adds
both parts of Dev Cover to Body. There is no Cover-only arm on this build.

Pooled totals, weighting each contact soldier-second equally. The first four
time columns partition contact. Active counts only `seat`, `hold`, `out`,
`look`, `fire`, `back` and `fix`, all within holds.

| Arm | Contact s | Moving % | Still open % | Still close % | Holding % | Active s (%) | Halt requests / starts / arrivals | Halt hold s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| None | 54,905 | 33.19 | 48.84 | 7.63 | 10.35 | 229 (0.42) | 146 / 101 / 76 | 1,285 |
| Body | 56,954 | 34.74 | 45.85 | 7.24 | 12.16 | 880 (1.55) | 133 / 99 / 62 | 637 |
| All | 56,514 | 32.63 | 46.65 | 6.94 | 13.79 | 1,155 (2.04) | 263 / 186 / 138 | 1,477 |

Count direct offers and lane wins separately. Seats are arrivals at either.
A turn starts when he tries to come out. A look is a turn that got out to
watch. A change to fire or any round on that look counts once under
“showed or fired”. The named sightings and shots can overlap. Counts
include brief actions between samples and actions outside contact.

| Arm | Direct offers | Lanes won | Seats (as watcher) | Turns / with fire | Looks | Showed a man | Fired | Showed or fired |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| None | 46 | 0 | 21 (0) | 19 / 7 | 0 | 0 | 0 | 0 |
| Body | 53 | 69 | 62 (28) | 83 / 30 | 35 | 5 | 6 | 8 |
| All | 57 | 76 | 72 (42) | 99 / 29 | 47 | 6 | 9 | 10 |

**Means per fight and paired changes**, with 95% intervals. Here each
fight has equal weight. Differences in percentages are points. A Halt
start requires a movement leg and 0.5 m progress toward the goal.
Ground and sustained stops are the attackers' ordinary benchmark measures.
Total dead includes both sides. Intervals are separate, with no adjustment
for multiple comparisons. A symmetrical interval on a rare count can
extend below zero.

| Measure | None | Body | All | All − Body | Body − None | All − None |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Moving % | 32.99 [31.09, 34.88] | 34.63 [32.57, 36.70] | 32.48 [31.35, 33.61] | −2.15 [−4.25, −0.06] | 1.65 [−0.73, 4.02] | −0.51 [−1.72, 0.71] |
| Still open % | 49.11 [46.42, 51.79] | 46.03 [43.65, 48.40] | 46.85 [44.20, 49.51] | 0.83 [−1.72, 3.37] | −3.08 [−5.49, −0.67] | −2.25 [−5.58, 1.08] |
| Still close % | 7.92 [5.88, 9.96] | 7.59 [5.42, 9.77] | 7.28 [4.81, 9.75] | −0.31 [−1.66, 1.04] | −0.33 [−1.49, 0.84] | −0.64 [−2.13, 0.85] |
| Holding % | 9.99 [7.34, 12.64] | 11.75 [9.30, 14.19] | 13.38 [10.60, 16.17] | 1.64 [−0.89, 4.16] | 1.76 [−0.32, 3.84] | 3.40 [−0.10, 6.90] |
| Corner active % | 0.41 [0.16, 0.66] | 1.48 [0.84, 2.12] | 1.99 [1.43, 2.54] | 0.51 [−0.11, 1.13] | 1.06 [0.40, 1.73] | 1.57 [0.93, 2.21] |
| Halt starts | 8.42 [6.47, 10.36] | 8.25 [4.72, 11.78] | 15.50 [12.32, 18.68] | 7.25 [1.91, 12.59] | −0.17 [−3.94, 3.61] | 7.08 [4.86, 9.31] |
| Halt arrivals | 6.33 [4.53, 8.14] | 5.17 [2.47, 7.86] | 11.50 [9.11, 13.89] | 6.33 [3.14, 9.53] | −1.17 [−4.60, 2.27] | 5.17 [3.79, 6.54] |
| Halt hold s | 107.08 [21.63, 192.54] | 53.08 [13.89, 92.27] | 123.08 [89.32, 156.84] | 70.00 [27.12, 112.88] | −54.00 [−158.78, 50.78] | 16.00 [−74.65, 106.65] |
| Direct offers | 3.83 [2.10, 5.56] | 4.42 [2.14, 6.69] | 4.75 [2.78, 6.72] | 0.33 [−1.53, 2.20] | 0.58 [−1.05, 2.22] | 0.92 [−0.74, 2.57] |
| Seats | 1.75 [1.03, 2.47] | 5.17 [2.78, 7.56] | 6.00 [4.22, 7.78] | 0.83 [−1.02, 2.69] | 3.42 [1.09, 5.74] | 4.25 [2.35, 6.15] |
| Turns | 1.58 [0.59, 2.58] | 6.92 [3.53, 10.31] | 8.25 [5.87, 10.63] | 1.33 [−1.50, 4.17] | 5.33 [2.00, 8.67] | 6.67 [3.99, 9.34] |
| Turns with fire | 0.58 [0.16, 1.01] | 2.50 [0.91, 4.09] | 2.42 [1.58, 3.25] | −0.08 [−1.28, 1.11] | 1.92 [0.47, 3.36] | 1.83 [1.03, 2.64] |
| Lanes won | 0 | 5.75 [3.43, 8.07] | 6.33 [3.50, 9.17] | 0.58 [−0.61, 1.78] | 5.75 [3.43, 8.07] | 6.33 [3.50, 9.17] |
| Looks | 0 | 2.92 [1.42, 4.41] | 3.92 [2.30, 5.53] | 1.00 [−0.48, 2.48] | 2.92 [1.42, 4.41] | 3.92 [2.30, 5.53] |
| Showed or fired | 0 | 0.67 [0.10, 1.23] | 0.83 [0.30, 1.36] | 0.17 [−0.20, 0.53] | 0.67 [0.10, 1.23] | 0.83 [0.30, 1.36] |
| Look with fire | 0 | 0.50 [−0.01, 1.01] | 0.75 [0.20, 1.30] | 0.25 [−0.14, 0.64] | 0.50 [−0.01, 1.01] | 0.75 [0.20, 1.30] |
| Attackers alive | 19.33 [17.59, 21.08] | 20.67 [19.33, 22.00] | 20.83 [19.86, 21.80] | 0.17 [−1.10, 1.43] | 1.33 [−1.03, 3.70] | 1.50 [−0.76, 3.76] |
| Total dead | 11.42 [9.35, 13.49] | 10.25 [8.76, 11.74] | 9.67 [8.42, 10.92] | −0.58 [−2.51, 1.34] | −1.17 [−4.03, 1.70] | −1.75 [−4.26, 0.76] |
| Ground gained m | 51.58 [43.50, 59.65] | 48.30 [43.23, 53.37] | 50.70 [44.96, 56.44] | 2.40 [−3.51, 8.31] | −3.28 [−13.06, 6.51] | −0.88 [−10.20, 8.45] |
| Stops % | 30.83 [27.97, 33.70] | 31.17 [28.35, 33.98] | 30.08 [27.73, 32.44] | −1.08 [−4.26, 2.09] | 0.33 [−2.35, 3.02] | −0.75 [−3.32, 1.82] |

Body alone put 1.06 more points of contact time into active corners and
brought 5.33 more turns and 1.92 more turns with fire per fight than None.
Adding Cover to Body brought 6.33 more Halt arrivals and 70 more seconds
on Halt holds per fight. The corresponding intervals for active corner
time, turns, turns with fire and still-open time all cross zero. The
reduction in moving time need not mean lost ground.

**Harm.** No contrast establishes harm at any declared size. All against
Body excludes all three sizes. Body against None leaves both a 10 m loss
and 1.5 more dead unresolved. All against None leaves the 10 m loss
unresolved, by 0.20 m at the lower end. All three exclude five more stop
points. There is considerable variation even between the two fights of
one arm in the same town and direction. The largest such gaps were 31.8 m,
seven stop points, seven deaths, eight turns and 431 contact seconds on
Halt holds, taken separately.

### What the extra holds delivered with Body

Match the date and personal dispatch to the movement, then the observed
hold to each subsequent turn. “Offered” here uses the earlier wider time
measure, including `watch`, `wait` and `away`. Active lane seconds count
only while his corner was still a watch. A lane that became a fight then
counts with direct corners.

| Route into Halt in All | Requests | Starts | Arrivals | Hold s | Offered s | Active s | Of which lane s | Turns / with fire | Looks / showed or fired |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Squad date only | 67 | 49 | 33 | 366 | 45 | 40 | 25 | 3 / 1 | 2 / 0 |
| Personal halt only | 32 | 23 | 19 | 202 | 43 | 37 | 37 | 3 / 0 | 3 / 0 |
| Both needed | 23 | 16 | 12 | 68 | 16 | 13 | 13 | 1 / 0 | 1 / 0 |
| Distinct trips | 122 | 88 | 64 | 636 | 104 | 90 | 75 | 7 / 1 | 6 / 0 |

Neither of the first two arms admits these trips. Their values and the
Body minus None change for these rows are zero. The All means also give
both changes from those arms. Per fight, hold time was 53.00 s [31.60,
74.40], offered 8.67 [−0.78, 18.12], active 7.50 [−0.43, 15.43] and
watching 6.25 [−1.43, 13.93]. There were 0.58 turns [−0.05, 1.22],
0.08 with fire [−0.10, 0.27], 0.50 looks [−0.14, 1.14] and zero that
showed a man or fired.

Five fights contributed active seconds and four contributed turns.
Sofia gave 23 active seconds of 232, Neochori 49 of 186 and Kavala 18
of 218. The single firing turn came in Kavala. On the earlier build
[with Body off](../plans/own_halt_cover.md), just two of 1,703 seconds
had even an offer. Here 104 of 636 (16.4%) did. That is a historical
comparison across builds and a different mix of routes into Halt.
It cannot isolate what switching on Body did to the same men.

On those 636 seconds the leading losses were no line with no usable
end reproduced (284), away from the held place (60), an end with the
place screened (57), no edge (42), stance (24) and busy (21). The
[original split](#table-1-contact-soldier-seconds) can miss a physical
end. In rechecking failed lines across all arms no sweep lacked a
point, but 46 individual edges had a line when checked again.
**Squad stopped** accounted for 113 barred seconds across all holds
in None, zero in Body and zero in All. The retention flag itself was
still present for 572 and 741 seconds in the enabled arms, including 31
and 47 in active corners. Of the 86 such seconds on the extra holds,
eight were active. This confirms that a retained follower can use a corner.

### Was an end within reach when he chose?

**Changing the score alone.** Of 396 checked Halt choices with Body on,
368 lacked both a usable lane and a direct corner on the test below.
Only 21 of those 368 (5.7%) had either at another eligible finalist.
On trips using a squad date or personal halt the corresponding count
was **3 of 109 (2.8%)**. Under fire it was **496 of 1,385 (35.8%)**
even with a six-place cap. For Halt, test bringing outside ends into the
candidate set earlier, inside the existing travel limits and leash.
Under fire, first try ranking the places already available. In either
case count arrivals, seats and turns with fire against extra travel,
stops and losses. A clear lane alone may show nobody.

Keep the search's own perceived point. On an issued Halt, read the winner
and point at the request, before the caller reserves it. Rebuild the
other finalists immediately. The private top agreed on all 542 requests,
including one whose geometry was still queued at the end. Under fire the
decision gives the whole scored list. The destination tested is the
chosen spot before any shift to an edge on approach. Test as if he had
arrived there. A later hold may face a different enemy, try other points
or receive a new sighting.

**Which searches enter.** Of 1,557 Halt charges, 542 led to a request.
Searches without one leave no event carrying their inputs. Repeat the
search at the first frame showing the charge, using only his own
perceived focus, up to 55 ms later. This recovered the presence or
absence of a Halt option on 1,014 of 1,015 comparisons. In Body, Sofia
slot 6, soldier 27 at mission time 34.677 had a live offer that lost to
recovery. The reconstruction rejected its first place. Exclude this
search. Agreement does not prove the same point or identical runners-up.

| Halt stage | Searches |
| --- | ---: |
| Issued and checked | 541 |
| Offered but another action won, reconstructed | 236 |
| Travel or destination rejected the top, legal runner-up, reconstructed | 146 |
| No eligible place, including 290 already sheltered, 261 without a spot and 81 rejected tops without a legal runner-up | 632 |
| Disagreement or pending geometry | 2 |

The first three rows give 923 searches with 1,774 distinct eligible
places across them. Of these searches 396 had only one place, and just
one had more than six. The cap left one place untested. The 541 issued
searches had 1,077 places, all tested. Under fire there were 2,494
choices on incoming rounds or hits. Exclude 51 without a point and one
pending. Of 15,792 places, 12,766 were tested, with 1,103 of 2,442
searches capped. A separate reconsideration is outside this count.

**What the recognisers returned.** Percent of searches, pooling all
three arms for direct tests and only Body and All for lanes. “Chosen”
is the search's pick, even when another action won. “Another” requires
a hit elsewhere and none at the pick. A rejected top leaves no pick,
so such a search contributes only to Another or None. “None” always
means among the tested finalists. The first test is the holder's
`corner_offer` itself. Only after that fails, count any direction
returned by `corner_lanes`. A direction may fail the full lane test.

| Population | Test | Searches | Passing places / tested | Chosen % | Another % | None % |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Eligible Halt | Offer | 923 | 47 / 1,773 | 1.19 | 2.93 | 95.88 |
| Issued Halt | Offer | 541 | 19 / 1,077 | 0.92 | 2.03 | 97.04 |
| Extra trips | Offer | 122 | 5 / 261 | 0.82 | 1.64 | 97.54 |
| Under fire | Offer | 2,442 | 624 / 12,766 | 5.57 | 12.90 | 81.53 |
| Eligible Halt | Direction | 676 | 143 / 1,291 | 8.28 | 8.28 | 83.43 |
| Issued Halt | Direction | 396 | 76 / 776 | 10.61 | 5.30 | 84.09 |
| Extra trips | Direction | 122 | 25 / 261 | 13.93 | 2.46 | 83.61 |
| Under fire | Direction | 1,685 | 1,139 / 8,770 | 17.21 | 26.35 | 56.44 |

**What the holder could use.** Now require the cheap line test
`corner_hope` as well as the offer for a direct corner. The cheap
test missed seven of the 19 offers at issued Halt destinations and
their alternatives. After either test fails, look for a lane. Require
an offer facing the lane, shelter from the original point and no
competing watcher. This lets a place rejected by the cheap test supply
a lane. Count either kind at a place only once. The live routine
also needs a suitable fresh sighting and permission to ask. The
geometry tests grant neither.

| Population | Test | Searches | Passing places / tested | Chosen % | Another % | None % |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Eligible Halt | Direct | 923 | 38 / 1,773 | 0.98 | 2.28 | 96.75 |
| Issued Halt | Direct | 541 | 12 / 1,077 | 0.55 | 1.29 | 98.15 |
| Extra trips | Direct | 122 | 2 / 261 | 0 | 0.82 | 99.18 |
| Under fire | Direct | 2,442 | 529 / 12,766 | 4.59 | 11.06 | 84.36 |
| Eligible Halt | Lane | 676 | 88 / 1,291 | 5.03 | 5.92 | 89.05 |
| Issued Halt | Lane | 396 | 54 / 776 | 6.57 | 4.80 | 88.64 |
| Extra trips | Lane | 122 | 20 / 261 | 10.66 | 2.46 | 86.89 |
| Under fire | Lane | 1,685 | 831 / 8,770 | 13.00 | 21.84 | 65.16 |
| Eligible Halt | Either | 676 | 117 / 1,291 | 5.77 | 8.14 | 86.09 |
| Issued Halt | Either | 396 | 61 / 776 | 7.07 | 5.30 | 87.63 |
| Extra trips | Either | 122 | 22 / 261 | 10.66 | 2.46 | 86.89 |
| Under fire | Either | 1,685 | 1,193 / 8,770 | 17.80 | 29.44 | 52.76 |

**Check against actual arrivals.** Join each issued Halt in Body and All
to its own landing. Count a hold once if any contact sample was active
and once if any turn began on it, however many turns it had.

| Against the original point | Trips | Reached hold | Active holds | Holds with a turn |
| --- | ---: | ---: | ---: | ---: |
| Chosen place had either | 28 | 17 | 9 | 6 |
| Another place only | 21 | 14 | 2 | 2 |
| Neither anywhere tested | 347 | 169 | 2 | 2 |

Of 17 arrivals at places that passed, nine became active, against four
of 183 elsewhere. The association makes this a promising selection test.
The cases are few. They differ in threat and surroundings and tell us
nothing directly about the outcome of a trip to a rejected alternative.

Among rejected tops with eligible runners-up, 8 of 146 had a direct
alternative. Of the 107 with Body, 14 had a usable lane and 21 had
either. Checking travel before ranking could let those alternatives
enter the comparison. On issued Halt searches the leading full-test
refusals were no edge (513 places), off terrain (302) and no line
past the edge (114). No edge includes losing the transition at the
required standing distance from the face. No line here means the man
could hide but could not get both eye and muzzle clear. A lane can
still fail if its anchor leaves him visible from the original point.

**Distance when only another place passed**, in horizontal metres,
lower quartile / median / upper quartile. Separation measures from the
chosen place to the nearest alternative. Added trip measures from
the soldier to the nearest alternative less the original distance.
The two nearest alternatives can differ. No route is implied.

| Population | Test | Choices | Separation m | Added trip m |
| --- | --- | ---: | ---: | ---: |
| Halt with a pick | Offer | 19 | 3.88 / 6.00 / 7.54 | 0.06 / 1.63 / 2.33 |
| Issued Halt | Offer | 11 | 3.76 / 6.00 / 7.54 | 0.46 / 1.67 / 2.33 |
| Halt with a pick | Direct | 13 | 3.88 / 5.63 / 7.29 | 0.37 / 1.64 / 2.28 |
| Issued Halt | Direct | 7 | 3.88 / 6.00 / 7.37 | 1.05 / 1.67 / 1.99 |
| Issued Halt | Either | 21 | 3.39 / 5.61 / 9.61 | −0.01 / 0.47 / 2.31 |
| Under fire | Direct | 270 | 7.64 / 11.47 / 17.22 | −2.18 / 1.37 / 5.95 |
| Under fire | Either | 496 | 7.58 / 12.20 / 17.46 | −1.43 / 2.93 / 7.27 |

### Observation cost and checks

One shortlist a frame at most. Of 3,366 retained scans, 3,242 ran in
the capture frame or the next. The longest delay was six frames. Nearby
men or reservations can change that quickly. The median scan took
8.0 ms and 785 exceeded the 16.7 ms frame budget. Do not put this
whole sweep on the live decision path without a cheaper screen.

| Arm | Extra work ms/frame | Peak extra ms | Whole frame handler ms/frame | Mean frames/s across fights |
| --- | ---: | ---: | ---: | ---: |
| None | 0.158 | 32 | 0.432 | 53.1–60.4 |
| Body | 0.238 | 110 | 0.522 | 53.2–60.7 |
| All | 0.258 | 81 | 0.557 | 52.3–60.0 |

The two timings overlap. Extra work also includes synchronous candidate
capture. The handler includes the census. Body has additional lane rays.
All rounded simulation / wall ratios were 1.00. The observer gives no
order and changes no mod state. The timing difference can affect a fight.
These are automated fights on three layouts, with no human playtest.

Two boundaries in the records matter. The benchmark drains owner
events in samples. In Body, Neochori slot 4, soldier 9 stayed after
the last drain. The explicit “holding here” decision at 152.801 and
his hold observed at 152.838 confirm the start. It adds no sampled
second. Also, final clock reads picked up four Halt charges after the
action END, one a request. Exclude all four. The two pending searches
inside the recording were in None, Kavala slot 4, one Halt and one
under fire. No fight was rerun.

All 36 fights passed with one addon digest and no reported script
diagnostics. Logs are under `.hemttout/town-both`. The reader prints
both digests. The second covers the concatenated saved logs, in arm
order None, Body, All, sorted by file name within each.

- Addon SHA-256 `b4bf238352649b0cf1952873c6ec6301ab82d1596834d3daf34a7d9770e7b6fe`
- Logs SHA-256 `af08e9caf1ee63053bf799249dec84ab4cfbd349ab2c968fd7eb16826624a14f`

## Refused ends and the outside of enterable houses

[Build record](../plans/corner_places.md) · [Probe and reproduction](probes/town_corners/README.md#refused-ends-and-the-outside-of-enterable-houses) · 26 December 2026

**At Halt the missing end seldom lies on an enterable house.** Where
nothing in the existing pool worked, a house added one direct corner
and nine watches in 538 searches. Under fire there were 160 additional
openings in 728 searches, often requiring a long trip. Of 20 extra
ends refused for lack of an edge in a separate live sample, 15 had
another solid surface nearby.

### What survives in the four arms

The saved 48 fights identify every answer to `corner_place`. A look
here is one question about a destination, before anyone moves. A watch
is a possible lane. Neither is an action by a holder.

| Arm and search | Calls | Fight | Watch | Blank | Credited winner, fight / watch |
| --- | ---: | ---: | ---: | ---: | ---: |
| halt, at halt | 346 | 11 | 21 | 314 | 10 / 17 |
| all, at halt | 265 | 9 | 16 | 240 | 9 / 12 |
| fire, under fire | 116 | 4 | 9 | 103 | 4 / 6 |
| all, under fire | 122 | 11 | 16 | 95 | 11 / 13 |
| Total | 849 | 35 | 62 | 752 | 34 / 48 |

No calls in base or with the evade intent. Of the 44 selected extra ends,
two won with fight and three with watch. Of the rest, **ten searches
spent neither look**, five in each arm. Seven searches made one blank
call, 22 made two. Those 51 answers have no place identifier. Nothing
in the saved calls distinguishes a miss on the chosen end from a miss
on a different finalist. The later debug lines concern the holder,
possibly at a different point against a different enemy. They cannot
supply the missing 752 reasons.

Under fire only a challenger gets the question. Match the 40 positive
answers to the scored options of the same soldier at the same time.
Remove the term to recover the deficit to the previous leader. All
15 direct corners won with five points. **19 of 25 watches won with
three**. Median deficits were 3.24 points for winning corners, 0.39 for
winning watches, 4.01 for losing watches. The last six trailed by
3.26–4.83. Three of the six were actually shorter trips. Approach,
protection, path and direction also affect value. The signed change in
straight trip had median −0.23 m for the 15 and +0.28 m for the 19.

### What stopped a live look

Six fresh fights in all, one each way per town. Of 334 Halt requests
and 600 reactive searches, the solver made 158 calls. Record the actual
reply, and for a blank take the first side returned by `corner_find`
in reach order. The pre-sweep guards are grouped. A call can find a
lane after the direct attempt fails. Count that once as watch. The
last two columns are subsets of the first.

| Reply or first refusal | Halt | Under fire | Extra end | Chosen extra end |
| --- | ---: | ---: | ---: | ---: |
| fight | 1 | 2 | 0 | 0 |
| watch | 7 | 5 | 1 | 1 |
| no edge | 66 | 21 | 20 | 7 |
| not permitted before the sweep | 18 | 4 | 3 | 0 |
| no room to hide | 9 | 1 | 2 | 0 |
| no line past the edge | 8 | 3 | 1 | 0 |
| no face | 6 | 4 | 1 | 1 |
| soft cover | 2 | 0 | 0 | 0 |
| taken | 0 | 1 | 0 | 0 |
| Total calls | 117 | 41 | 28 | 9 |

No first refusal of too far, out of bounds, off terrain or no room to
come out. Pricing itself skips feet over 0.35 m off terrain. Of **12**
extra ends selected in this sample, nine were asked. Two had engagement
status ineligible and the search never reached pricing. One had a
clear firing stance. Its only look went to an ordinary challenger
4.15 points behind and found no edge. These are examples of what the
old records cannot distinguish.

**Is the wall continuous?** At the nearer end of the object's long box,
probe a one-metre radius at 0.35, 0.75 and 1.10 m with 12 diameters
at each height, ignoring that object, men and ground. Another solid
surface is evidence of adjacency. It need not be a continuation in
the same direction. A gap between rays or an inaccurate box can also
miss one. Count observations, including repeated walls.

| Why no edge at an extra end | Another surface | Apparently free | Of these, chosen (adjoining / free) |
| --- | ---: | ---: | ---: |
| Screened across every reachable sample | 8 | 0 | 3 / 0 |
| No sample screened at all three heights | 4 | 4 | 0 / 1 |
| Transition lost on moving to lean distance | 3 | 1 | 2 / 1 |
| Total | 15 | 5 | 5 / 2 |

The sweep goes 2.4 m each side in 0.3 m steps until shut. The screen
must lie within 3 m on all three rays towards the point. At four free
ends the centre rays missed even out to 6 m. No complete screen appeared
at 0.15 m spacing either. The Halt test only needs a hard obstruction
somewhere on the line at 0.60 m. At the fifth free end the two lower
rays met a face about 0.85 m away, the top ray missed, and covered
samples to the sides gave an edge which failed the second bracket.
The finer grid still had transitions there. Its final bracket was
not recorded in that pilot. Across all 16 missing initial transitions,
the finer grid added one, at an adjoining object. In the two later
losses at lean distance where both bracket ends were logged, both
were open at 1.30 m standoff. Both still failed on the finer grid.
There is little evidence here for changing the spacing.

### Who got the one look under fire

The [earlier 496 opportunities](#was-an-end-within-reach-when-he-chose)
were in other fights. To put opportunity, call and winner in the same
search, repeat the earlier test on the first six distinct places in
score order before the credit. Keep the actual stance and path work.
Include moves from hits and incoming fire with a point (397 of 405).
A direct corner here must pass the old cheap line test and full offer.
The old lane test can succeed after a wider set of refusals than the
live price admits.

| Intent | Moves | Leader already has either | Only another has either | Neither | In the other-only cases, look / matched place / credited / won |
| --- | ---: | ---: | ---: | ---: | ---: |
| evade | 284 | 42 | 98 | 144 | 0 / 0 / 0 / 0 |
| fight | 113 | 11 | 39 | 63 | 16 / 6 / 5 / 4 |
| Both | 397 | 53 | 137 | 207 | 16 / 6 / 5 / 4 |

Of the 39, four never reached pricing, two found the frame busy and
17 reached a free frame without a call. The latter still require detail
range and a blind or blocked hard challenger within five points that
passes all guards. The logs do not split those checks. Ten of the 16
calls went to a different place. Of the six matches one was taken,
both fights and two watches won, and a watch 4.62 points behind lost.
Thus only **6/137** of the earlier kind of openings got the matching
look. Even within fight it was **6/39**. The five credits measure a
much narrower opportunity than simply spotting a nearby edge.

### The outside of an enterable house

Twelve fresh base fights. Both dev switches on, all three place variables
off. At Halt 172 of 749 requests stopped because the soldier was
already covered. Use the 577 that reached collection. Including the
vetoes as hypothetical searches gives 132 passes, two fights and
11 watches in 749. Of those, 710 had no existing answer and 125
had a house place in that subset, with the same 13 positive answers.
Under fire 49 of 1,229 searches lacked a point. Leave those out. Keep
empty pools, moves that lost to other actions, and both fight and evade. A geometry answer on evade does not confer
permission to price a corner.

Use each search's own perceived point. Test existing eligible places
with the full question to the first success. For every enterable house
in the outdoor object radius ask the outdoor evaluator as for a hard
obstacle, including ends. Ask all these houses separately, without
displacing other objects from the live list capped at 16. A build
sharing those 16 places could do worse. Count a pass for a returned
hard place inside the travel, area and order limits. The table counts
**searches**, each at most once per column. Fight and watch can occur at different places
in one search. “Missing” means no eligible place returned by today's
solver answered either way.

| Searches | N | House in radius | Pass | Fight | Watch | Either | Added trip in m, lower quartile / median / upper quartile (pairs) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| Halt | 577 | 291 (50.4%) | 92 (15.9%) | 1 (0.2%) | 9 (1.6%) | 10 (1.7%) | −2.93 / −0.55 / 0.87 (9) |
| Halt, missing | 538 | 263 (48.9%) | 85 (15.8%) | 1 (0.2%) | 9 (1.7%) | 10 (1.9%) | −2.93 / −0.55 / 0.87 (9) |
| Under fire | 1,180 | 958 (81.2%) | 907 (76.9%) | 79 (6.7%) | 263 (22.3%) | 320 (27.1%) | 4.09 / 10.37 / 16.49 (239) |
| Under fire, missing | 728 | 514 (70.6%) | 481 (66.1%) | 49 (6.7%) | 124 (17.0%) | 160 (22.0%) | 5.28 / 10.45 / 16.63 (112) |
| Of these, fight intent | 311 | 218 (70.1%) | 202 (65.0%) | 26 (8.4%) | 44 (14.1%) | 63 (20.3%) | 6.89 / 12.82 / 17.23 (32) |

Added trip is the shortest straight horizontal trip from the start to
a positive house place less the trip to the legal live winner. Leave
it undefined without that winner. Among the missing searches 317 Halt
and 413 reactive had a live destination. The 145 Halt and 157 reactive
searches with no eligible finalist at all supplied **zero** positives.
Restricting the missing row to those with an eligible finalist gives
10/393 and 160/571. Of the 112 comparable reactive trips only 27
would add at most 5 m. Restrict further to fight intent and that is
four of 32. Of the 11 moves with a direct corner, two would add at
most 5 m. The median extra trip for those 11 was 10.62 m.

| Town | Missing Halt searches with a new answer | Missing under-fire searches with a new answer |
| --- | ---: | ---: |
| Sofia | 1/200 | 48/447 |
| Neochori | 5/209 | 27/128 |
| Kavala | 4/129 | 85/153 |

All four Kavala Halt successes were in one fight. In that town the
under-fire yield ranged from 11/29 to 34/44. Repeated searches share
soldiers, houses and lines. The town mix matters.

### Where the house places went

There were 387 house visits at Halt and 7,166 under fire. Classify each
raw outdoor sample once, before the cheap score. The first failed test
in this diagnostic order gets it. Orders include permission at the
destination. Halt needs hard protection on the line at 0.60 m, incoming
fire needs close protection there. The full evaluator still chooses its
ordinary winner before the final Halt travel check.

| Raw samples | Total | Outside area | Travel | Reserved | Occupied | Not clear | Not protected | Pass | Returned and legal |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Halt | 1,197 | 960 | 42 | 0 | 8 | 31 | 2 | 154 | 102 |
| Under fire | 22,010 | 0 | 3,185 | 148 | 182 | 2,459 | 2,088 | 13,948 | 3,600 |

No extra rejection by water, slope or orders. Only elongated objects
at least 3 m long and at least twice as long as wide generate explicit
tips. Other large boxes get the radial lee and two points at ±30°.
The evaluator's additional tip itself still has the Halt travel cap,
even when called with reactive arguments. Only five returned Halt
places and three reactive places carried the extra-end mark. Just one
of those eight gave a watch. These are places beside a house. The
actual edge may belong to a neighbouring object.

**Before cheap selection.** The eleven fights after the pilot also
tested every passing sample discarded by the evaluator. Among missing
searches, retaining all of them raised the number with either answer
from 10 to 13 of 486 at Halt and from 154 to 316 of 669 under fire.
With all samples, two and 90 respectively had a direct corner. This
is an upper bound within the sampled geometry. It ignores the price
of the trip and the work of evaluating so many places.

**Inside, above and around the house.** A box can run over a porch or
beside steps. A ray up from head height met the same building at five
Halt and 719 reactive samples still up for clearance. Five and 540
of those failed clearance. In the eleven later fights one and 185
respectively also met the same house in four horizontal directions
within 14 m. This suggests enclosure but cannot distinguish a room,
a doorway and a covered recess. It overlaps the first failures above.
Doors were left as found. There is no evidence here about opening one.

Outdoor feet are set to terrain. That makes the 0.35 m test easy to
pass even where the walkable surface is raised. At the returned places
a downward ray found a surface facing up between 0.35 and 1.70 m above
31 reactive places, none positive. A roof was detected over 40, seven
positive. Neither flag occurred at a returned Halt place. Of the 10
positive Halt places and 380 positive reactive places a knee or chest
ray straight from the start was obstructed at two and 267 respectively.
Only 59 of the 160 additional reactive searches had any positive
place clear of all three warnings. These tests can indicate a detour.
No hypothetical destination was ordered or path-planned, so no place
is proved reachable or unreachable. A route and arrival check on
loaded ground, including open and shut doors, would have to follow.

### Reading and limits

**Neither a larger end bonus nor treating houses like other hard
objects looks promising for Halt.** The leash rules out most house
samples. A nearby wall often continues, and even a free end can lack
height. Under fire the existing places deserve attention first. Most
of the earlier opportunities fall outside the pricing question, and
the bonus usually wins when the answer is positive. House places
look worth investigating only for a short, clear approach in dense
streets. Compare the cost of actually getting there and the turns
delivered. A possible watch can stay empty for the entire hold.

All 18 new fights passed on the unmerged build `7ae17654`, with the
same addon digest as the saved 48. Same three layouts and 150 s, slots
1 and 3 for all, 1, 3, 4 and 6 for base. No repeats. Scored move
counts matched the ordinary action records by trigger per fight.
No reported script diagnostics. The startup content and animation
warnings also appear in the older logs.

Extra geometry ran for at most one search per frame. All queues
drained. Of 934 all and 1,978 base observations, 777 and 1,626 ran
on the search frame. The greatest lags were seven and six frames.
The actual call and first refusal were captured synchronously. For
house observations restricted to no lag, missing searches gained
10/512 at Halt and 106/524 under fire. Permissions, other men and
reservations can change while waiting. Extra scan time in ms was
7.0 / 29 / 61 for all and 30.5 / 107 / 190 for base (mean / 95th
percentile / maximum). In base 138 scans exceeded 100 ms. Mean frame
rates across fights ranged from 54.2 to 59.7 in all and 49.9 to 60.1
in base. Simulation to wall ratios rounded to 0.99–1.00. The probe
does not change a choice or issue an order, but that cost can affect
the fight. These are geometry counts, with no test of changed behaviour.

Saved logs in `.hemttout/places/towns` match the [build record](../plans/corner_places.md).
New logs in `.hemttout/end-study`, SHA-256 in file-name order per arm.

- Addon `d0708043320ac5a27b1633ee6d3fd5b99a6c97bcdbdfab5d5a700a06bbaaf250`
- All `cf2227473ff15784f212067477f4882064e77181fee8a8c4537e55a1229998a6`
- Base `f01d2edfd79e59bd29b1375d84a801c5c72755ab6506222a3665232ca1e2c68c`
