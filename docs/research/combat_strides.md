# Moving faster in COMBAT in towns

[Research queue](README.md) · Last updated 2026-12-22 · Base `f65a95a`, prototypes `6d81994`, real change `99febf8`, default `e687c6a` · v1.25 `527e4d9` · Fixture: [probes/town_fluidity](probes/town_fluidity/README.md) · Follows [the v1.25 comparison](town_fluidity.md) · Built as [long strides](../plans/long_strides.md)

## Answer

**Yes, with one visible cost.** Squads in COMBAT can cross dense towns at v1.25's pace with half its spread, and every leader takes a moved waypoint.

A soldier who has stopped on the squad's route reads AWARE for about a quarter of a second while Arma plans his next stretch. He gets no order. The leader does the same once he has stood for 20 s.

| Quiet travel in COMBAT, 150 s | v1.25 | Combined build | Long strides (20 s, default) | Long strides (12 s) |
| --- | ---: | ---: | ---: | ---: |
| Four or more moving, % of time | 23 | 6 | **45** | 56 |
| Mean gain, m | 114 | 55 | **117** | 158 |
| Slowest soldier's gain, m | 74 | 38 | **97** | 119 |
| Farthest from the leader, m | 105 | 43 | **51** | 92 |
| Leaders on the moved waypoint, % | 0 | 100 | **100** | 100 |

- **Contact** plays the same as on the combined build. Squads get going again better afterwards.
- **The cost** is that followers walk through more house walls, about one passage per squad in 200 s against one per three squads. Arma's own long paths do it. See [Through walls](#through-walls).
- **No order history was needed**, because nothing is ordered.
- Automated runs only. Nobody has played it yet.

## Question and scope

The maintainer set it: v1.25's pace in COMBAT in dense towns, without v1.25's waypoint problems. Time spent in COMBAT is outside the question. Part-way through came a second steer. Spread is acceptable up to very roughly 100 m if it comes out of soldiers walking, and not wanted if it takes a distance check, an added wait or a recall. The earlier replacements for the old unstuck routine were judged on open VR ground, so everything here ran on the twelve Altis street routes of the [first study](town_fluidity.md#reproduction).

## Why squads crawl

Path lengths logged from `PathCalculated` in quiet travel:

| Planned while the soldier reads | Leader, median | Follower, median |
| --- | ---: | ---: |
| COMBAT | 7 to 27 m | 6 to 15 m |
| AWARE | about 355 m, the whole route | about 25 m, to his place |

In COMBAT the engine sends each man one short trip ahead and lets him wait there. In a street the trips are shorter and the waits longer. v1.25 escaped by giving stopped men a personal move, which is planned in one piece but belongs to nobody afterwards. That is where its lost edits came from.

A path planned in AWARE stays valid when the soldier is put back in COMBAT. That takes a quarter of a second at the median and at most one.

**An order and an alarm are different things.** A VR probe of seven squads separated them. `combatBehaviour` on a soldier reads the behaviour he was ordered into. On a group it reads Arma's own alarm, which went up within 4 s of an enemy appearing and lapsed about 28 s after he was gone. `behaviour` is the stronger of the two. So under the alarm a soldier ordered into AWARE still reads COMBAT and still plans short trips, and ordering him into COMBAT keeps him there after the alarm has lapsed.

**A moving destination is not the cause.** A follower's planned place moves with the leader, which could look like the reason he freezes. Quiet travel, once a second, with at least 5 m to go:

| Build | Soldier | Planned spot | Standing still | Standing man sets off within 3 s | Walking man stops within 3 s |
| --- | --- | --- | ---: | ---: | ---: |
| No bCombat, COMBAT | Leader | Fixed | 77% | 10% | 35% |
| | Follower | Fixed | 71% | 16% | 51% |
| | Follower | Moving | 68% | 28% | 51% |
| Everybody in AWARE | Follower | Moving | 3% | | 4% |

Leaders stand as much as followers with a destination that never moves, and in AWARE followers chase a moving place without freezing. What does break a stride is a new order to a man who is already walking. After a formation refresh 75 to 78% of them [dropped to a halt within 1.5 s](town_fluidity.md#what-followed-each-order), against 43 to 44% without one. So nothing here touches a walking soldier.

## What was tried

About fifty variants as mission code on the combined build. The first round had two missions of six squads each on the same blocks. Two missions rank ideas. They do not measure them.

| Approach | Four or more moving, % | Mean gain in 150 s, m | Slowest, m | Farthest from the leader, m | Leaders on the moved waypoint, % |
| --- | ---: | ---: | ---: | ---: | ---: |
| v1.25 | 23 | 120 | 81 | 119 | 8 |
| Combined build | 5 | 49 | 35 | 42 | 100 |
| **Plan in AWARE, leader waits beyond 15 m** | 44 | 122 | 104 | 44 | 100 |
| **The same, 25 m (two batches)** | 46 and 50 | 141 and 134 | 125 and 113 | 52 and 53 | 100 |
| **The same, 40 m** | 53 | 166 | 140 | 57 | 100 |
| The same, leader never waits | 78 | 252 | 188 | 154 | 100 |
| The same, leader only, never waits | 61 | 216 | 133 | 211 | 100 |
| Write COMBAT over COMBAT instead | 4 | 59 | 42 | 43 | 100 |
| Personal move for every stopped man, with a record | 30 | 139 | 67 | 120 | 100 |
| The same, called back beyond 40 m | 24 | 116 | 55 | 105 | 67 |
| The same, leader only (record slip not fixed) | 6 | 80 | 51 | 138 | 100 |
| Fifth formation value at 0 for every formation | 25 | 68 | 59 | 32 | 100 |
| The same, with planning in AWARE and 40 m | 67 | 182 | 159 | 58 | 100 |
| DIAMOND formation | 41 | 100 | 92 | 28 | 100 |
| FILE formation | 48 | 126 | 114 | 34 | 100 |
| Everybody in AWARE throughout | 81 | 344 | 333 | 26 | 100 |

**Second round, nobody told to wait.** Four missions each on blocks 1 to 4. Followers plan ahead whenever they are found standing. The variants differ in when the leader does.

| Leader plans ahead | Four or more moving, % | Mean gain in 150 s, m | Slowest, m | Farthest from the leader, m | Squads that ever passed 100 m |
| --- | ---: | ---: | ---: | ---: | ---: |
| Never. His stops stay Arma's own | 35 | 92 | 80 | 35 | 0 of 24 |
| **After standing for 20 s** | 46 | 122 | 104 | 53 | 7 of 24 |
| After 12 s | 58 | 168 | 137 | 84 | 18 of 24 |
| After 8 s | 62 | 184 | 145 | 93 | 20 of 24 |
| After 5 s | 70 | 206 | 152 | 123 | 22 of 24 |
| At once, everybody checked ten times a second | 89 | 284 | 216 | 139 | 22 of 24 |
| One rule for all, after 5 s | 61 | 206 | 143 | 154 | 24 of 24 |
| One rule for all, after 3 s | 73 | 228 | 164 | 169 | 23 of 24 |
| v1.25 | 23 | 119 | 77 | 121 | 19 of 24 |

The leader's stops are what lets a squad catch up, and Arma already makes them. Followers who plan ahead at once shorten those stops by themselves. Cutting only his longest ones buys most of the pace. The same delay for everybody costs spread for nothing, because it holds back the men who are behind. Checking ten times a second instead of every three seconds gets more men moving at once (78% against 62%, with the leader at 8 s) for slightly less spread. It also more than doubles their brief stops, 2.3 against 0.9 per 100 m, and needs four times as many changes of behaviour.

**No useful effect** on four or more moving (3 to 7%): `setDestination` on the leader, `moveTo`, `setCurrentWaypoint`, refreshing whichever follower the leader waits for, FULL speed, standing up, and `COVER` off, which had men shuffling instead of waiting. `FSM` off left 84% of soldier time standing still.

**Why not the runners-up**

- **Personal moves with a record** reach v1.25's pace and keep every edit. They also bring back v1.25's spread, and each soldier's order has to be taken back in every situation that could end it.
- **The fifth formation value** stops followers from hopping between cover on their own. It works by config for every squad in the game, players' included, and turns off a behaviour some people like. It adds to the chosen approach, so it stays available if the pace is still too low.
- **DIAMOND and FILE** already ship that value as 0, which is why they are quicker. Mission makers can use them today. bCombat does not change formations.
- **Staying in AWARE** is the ceiling. It gives up the caution of COMBAT.

**Order history.** The idea of a per-soldier list of past orders came up beforehand. The personal-move approach needed one entry: bCombat's own last move, compared with the live waypoint on each pass. No case called for an older one. The chosen approach gives no order and needs none.

## Later orders

Nine kinds of order, each given at 40 s to squads on the move and watched to 110 s. Six squads per case and build on blocks 21 to 29. A cell counts the soldiers or checks where the later order won.

| Later order | v1.25 | Combined | Strides, 12 s | Strides, 20 s | Combined, walking in AWARE |
| --- | ---: | ---: | ---: | ---: | ---: |
| Three waypoint moves in 8 s, the last one counts | 9 of 42 | 42 of 42 | 42 of 42 | 42 of 42 | 42 of 42 |
| Changed to HOLD on the spot | 8 of 42 | 39 of 42 | 37 of 42 | 37 of 42 | 42 of 42 |
| First waypoint reached, on to the next | 21 of 30 | 24 of 30 | 30 of 30 | 27 of 30 | 30 of 30 |
| Every waypoint deleted | 4 of 42 | 20 of 42 | 4 of 42 | 10 of 42 | 0 of 42 |
| Squad ordered into AWARE | 60 of 60 | 60 of 60 | 60 of 60 | 60 of 60 | 60 of 60 |
| Personal move for the leader, or for one man | 12 of 12 | 12 of 12 | 12 of 12 | 12 of 12 | 12 of 12 |
| `doStop`, or `PATH` off, for one man | 11 of 11 | 11 of 11 | 11 of 11 | 11 of 11 | 11 of 11 |

**A deleted waypoint** is the one case where strides look worse than the combined build. The last column explains it. Arma lets a soldier finish the path he is on, and a squad in AWARE ignores the deletion completely. The combined build scores 20 of 42 mostly because its squads are barely moving.

The 20 s and AWARE columns ran on `99febf8` and `f65a95a` after the others.

## Confirmation

The real change on twelve fresh blocks (21 to 32), six squads each.

**Quiet travel.** Difference with its 95% interval across blocks. Twelve routes, each run six times.

| | 20 s minus v1.25 | 20 s minus combined | 12 s minus v1.25 |
| --- | ---: | ---: | ---: |
| Four or more moving, % | +22 (20 to 25) | +39 (37 to 42) | +33 (29 to 36) |
| Mean gain, m | +3 (−6 to 11) | +61 (51 to 72) | +44 (35 to 52) |
| Slowest soldier's gain, m | +22 (11 to 33) | +59 (46 to 72) | +45 (38 to 52) |
| Leader's gain, m | −26 (−33 to −19) | +69 (58 to 79) | +37 (22 to 52) |
| Farthest from the leader, m | −54 (−65 to −43) | +8 (−3 to 19) | −13 (−28 to 1) |
| Longest near-stall, s | −6 (−9 to −4) | −43 (−51 to −35) | −7 (−10 to −4) |
| Brief stops per 100 m | +0.8 (0.7 to 0.9) | −1.2 (−1.5 to −0.9) | +0.8 (0.7 to 0.9) |
| Soldiers 10 m nearer the moved waypoint, % | +44 (37 to 51) | +16 (7 to 25) | +43 (37 to 49) |

At 50 s after the edit 6% of soldiers on strides were still heading for the old point (9% at 12 s, 41% on v1.25). These are men at the back finishing a path. All 144 leaders had taken the new one.

**A longer march.** 24 squads for 400 s in a straight run of streets, on `6a40580`, which behaves the same without opponents.

| | v1.25 | Combined | Strides, leader never | 20 s | 12 s |
| --- | ---: | ---: | ---: | ---: | ---: |
| Mean gain, m | 382 | 123 | 242 | 387 | 552 |
| Farthest from the leader at 400 s, m | 268 | 47 | 33 | 86 | 118 |
| Squads with a stall of 60 s or more, % | 0 | 62 | 21 | 0 | 0 |

v1.25 kept stretching in a straight line. On strides the spread grew more slowly the longer the march went on, though it had not stopped growing at 12 s. At 20 s 15 of 24 squads passed 100 m at some point and 6 passed 150 m.

**Contact.** Three static opponents up the street for 90 s, then nobody. Damage off.

| | Combined | Strides, 20 s | Strides, 12 s | 20 s minus combined |
| --- | ---: | ---: | ---: | ---: |
| Soldier time exposed, % | 22.3 | 23.0 | 24.3 | +0.6 (−1.5 to 2.7) |
| Shots per soldier | 5.1 | 5.1 | 5.0 | −0.1 (−2.1 to 1.9) |
| Soldier time moving in contact, % | 44.1 | 40.5 | 43.5 | −3.7 (−7.7 to 0.4) |
| Four or more moving once they are gone, % | 25 | 42 | 49 | +17 (9 to 26) |
| Squads out of COMBAT before the end, % | 26 | 24 | 26 | −3 (−13 to 8) |

An earlier version cut that last row to 4%. It gave COMBAT back to soldiers who had only been under Arma's alarm, and so made it last. `99febf8` leaves alarmed squads alone. The table above is that version.

Squads that only Arma had alarmed walked on in AWARE about half a minute after the fight, with four or five of six men moving. Squads that bCombat had *ordered* into COMBAT stayed there, 50 of 72 on the combined build. Strides help those. The order itself is a separate question.

## Through walls

Every quarter of a second the recorder checked whether nine lines between a soldier's last two positions were all blocked by the same kind of thing: a wall, a house or a closed door.

| Quiet travel, 72 squads | Passages | Per km walked | Per squad in 200 s |
| --- | ---: | ---: | ---: |
| v1.25 | 16 | 0.12 | 0.2 |
| Combined | 25 | 0.42 | 0.3 |
| Strides, 20 s | 79 | 0.48 | 1.1 |
| Strides, 12 s | 137 | 0.72 | 1.9 |
| Combined, walking in AWARE (36 squads) | 7 | 0.05 | 0.2 |

In contact all three builds sit at 0.43 to 0.44 per km. Six more blocks also named the part that was hit. Doors and garden gates made up 12 of 79 on strides and 5 of 17 on the combined build. The rest were walls.

**Why.** Logging every path showed that 52 of 56 passages were on a path that ran through the wall by itself. Arma plans the near part of a long path in detail and the far part as one straight line. In AWARE it plans again every second or two and corrects the line in time. In COMBAT it plans again every seven to ten seconds, and a soldier who has started down the straight line keeps to it.

**What was tried**, on the 12 s setting:

| Change | Passages per km |
| --- | ---: |
| None (12 blocks, and 6 of the same with paths logged) | 0.72 and 0.58 |
| AWARE again 8 m before the wall (6 blocks) | 0.57 |
| AWARE again before the leg that hits the wall (12 blocks) | 0.56 |
| The same, and told to follow the leader again (12 blocks) | 0.43 |

A walking man in AWARE for a second got no new path 27 times out of 31, so only the order helped. It takes the rate back to the combined build's, but adds a personal order, a ray check on every path and another timer. It is left out and kept on the local branch `claude/combat_strides_walls` (`1b40102`).

## Reproduction

Environment, routes, scenes, measures and statistics as in the [first study](town_fluidity.md#reproduction).

```sh
K=docs/research/probes/town_fluidity; D=.hemttout/test/town
# Screen. Every p_ name is listed in fluid.sqf.
python3 $K/launch.py $D/screen travel --arms p_pulse_all25 p_pulse_all40 p_all_lease p_slot0 --blocks 2 -j 12
python3 $K/launch.py $D/chal challenge --arms v125 combined p_pulse_all40 p_all_lease --blocks 9 -j 12
# Confirmation
python3 $K/launch.py $D/final travel --arms v125 combined strides strides_20 --start 21 --blocks 12 -j 12
python3 $K/launch.py $D/final contact --arms combined strides strides_20 --start 21 --blocks 12 -j 12
python3 $K/launch.py $D/final aware --arms combined --start 21 --blocks 6 -j 12
python3 $K/read.py $D/final --json $D/final.json
python3 $K/analyse.py $D/final.json --pairs strides_20:v125 strides_20:combined strides:v125
python3 $K/walls.py $D/final
python3 $K/launch.py $D/march march --arms v125 combined strides_rest strides_20 strides --start 21 --blocks 4 -j 12
python3 $K/launch.py $D/orders challenge --arms v125 combined strides strides_20 combined_aware --start 21 --blocks 9 -j 12
python3 $K/challenge.py $D/orders
# Every path logged, with and without the change that was left out
python3 $K/launch.py $D/paths travel --arms strides_paths strides_again_paths --start 21 --blocks 6 -j 12
python3 $K/walls.py $D/paths
```

The 12 s runs use arm `strides`, the 20 s runs `strides_20`.

**What limits this.** Twelve street routes in six Altis towns on one server, six riflemen a squad, no players and no vehicles. The intervals cover repeat runs of these routes and not other places. All arms in a block ran at the same time on the same machine. A second copy of the combined build, run beside the earlier version, showed no clear difference from the first on these measures. The wall check can miss a passage that starts and ends inside one sample, and it says nothing about what a player would notice.

Two slips during the screen, both in the fixture and both corrected before the numbers above were taken. The first prototypes never put soldiers back in COMBAT, because they asked the group for its behaviour. And the recorded moves lost their record when the pass ran twice in a frame, which made that approach look as if it dropped half the edits.

## Implications

- **Worth a playtest.** The version to play has the 20 s pause. The slider covers everything from Arma's own leader stops (60) to the fastest squads (0).
- **Movement fluidity** on the roadmap changes if it is accepted. While strides are on, the formation refresh is off.
- **Per-soldier order history** has no use here.
- **Watch for** men going through houses, squads that stretch on long roads, and leaders who set off too early after a fight.
- **A follow-up with more reach** is the order into COMBAT. Arma's own alarm lapses after half a minute and the squad walks on normally. bCombat's order never does. That was outside this question.
