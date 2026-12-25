# Real ground: what a soldier would be offered

[Plan](../../../plans/cover_scenes.md) · Question: how far apart is cover on real ground, may he run there directly, does a corner await him there, and how much of it lies in and behind houses? · Base `9b2ac597`, engine 2.22, 25 December 2026.

A dry run. One soldier is set down at 60 spots of each of six places on Altis and asked with the shipped functions. Nobody fights and nothing is ordered. The enemy is believed at up to four places round each spot, 40 to 150 m off, from where he could have fired at it. The corner is recognised by the prototype of [step and corner](../../step_and_corner.md), kneeling.

## Answers

- **The next cover is near.** Among houses, trees and rocks he would choose one 9 to 12 m off by the median, and from there another stands 7 to 11 m away. Walled fields are the exception: at 7 of 10 questions there is none within the search.
- **The next cover toward the enemy is 10 to 13 m from the first,** and it is there at 5 to 7 of 10 covers. That bears out a spacing of 10 to 20 m for a scene, better nearer to 10.
- **A direct run, straight or round one corner, reaches 14 to 21% of the chosen covers whole.** Too far (over 12 m) and an obstacle on the way are the two main reasons, and on slopes the height. A first leg is possible at 16 to 36% of the rest, and at 91% in the fields. **Toward the next cover ahead it is 2 to 10%.** Cover to cover will hardly run on straight lines: it needs the runs that follow a route of Arma's round what stands in the way. In walled fields, where the way is open, it is 39%.
- **A corner awaits him at 6 to 19% of the chosen covers.** The fights in one Altis village gave 11% ([holds and places](../../holds_and_places.md)). Where there is none, there is mostly no edge within 1.6 m at all: he was offered the middle of something.
- **Houses.** In villages and the town 7 to 19% of the chosen covers are places in a building and 21 to 28% lie under some roof. **Of the next covers toward the enemy 43 to 50% lie under a roof.** So doorways are worth lanes of their own before moving from cover to cover is judged in a village.
- Of the covers in villages and the town 82 to 85% hide him standing, against 46 to 47% in the forest and on rocks.

- **Arma's own `doMove` gets a soldier through the doors of Altis.** Within a minute 29 of 31 reached a place in a house from 14 to 28 m outside, and 25 of 31 came out.
- **Two houses cannot be passed when they stand exactly on level ground:** `Land_i_House_Small_01_V1_F` and `Land_i_House_Big_01_V1_F` ([below](#houses-on-level-ground)). A script that sets a house at height 0 on flat ground hits it, on any map. 10 cm higher they work.

## Table

Median, and the middle half in brackets.

| Question | village core (Sofia) | village edge (Kalochori) | town (Kavala) | walled fields | forest | rocky slope |
| --- | --- | --- | --- | --- | --- | --- |
| questions, directions nobody could have fired from | 108, 132 | 114, 126 | 156, 84 | 234, 6 | 213, 27 | 142, 98 |
| some hard cover within the search | 100% | 100% | 99% | 29% | 98% | 100% |
| covers within 25 m of the spot | 8 (6 to 10) | 8 (5 to 9) | 5 (4 to 7) | 1 (1 to 2) | 6 (3 to 8) | 5 (3 to 7) |
| nearest usable cover, m | 7 (5 to 10) | 7 (4 to 9) | 8 (6 to 12) | 17 (9 to 20) | 9 (7 to 13) | 8 (6 to 12) |
| the one he would choose, m | 10 (6 to 12) | 9 (6 to 12) | 11 (7 to 14) | 19 (11 to 26) | 12 (9 to 15) | 10 (7 to 14) |
| chosen within 12 m | 70% | 75% | 59% | 26% | 50% | 63% |
| it hides him standing | 82% | 85% | 83% | 35% | 47% | 46% |
| he can fire from it over the top | 17% | 12% | 16% | 38% | 22% | 41% |
| it is a place in a building | 19% | 7% | 12% | 0% | 0% | 0% |
| it lies under a roof | 28% | 21% | 26% | 0% | 9% | 8% |
| corner there, within the prototype's reach | 6% | 11% | 19% | 6% | 9% | 12% |
| - otherwise | none 49%, no line from past the edge 19%, no edge at the standoff 16%, no face 6% | none 43%, no edge at the standoff 17%, no line from past the edge 16%, no face 10% | none 34%, no edge at the standoff 20%, no room to be hidden 10%, no face 8% | none 88%, no line from past the edge 6% | none 69%, no face 10%, no edge at the standoff 5%, no line from past the edge 4% | none 47%, no line from past the edge 20%, no edge at the standoff 12%, no room to be hidden 6% |
| the whole way as a direct run | 17% | 18% | 14% | 21% | 19% | 15% |
| - why not | obstacle 36%, too far 31%, off terrain 11%, under roof 6% | obstacle 43%, too far 27%, under roof 7%, off terrain 3%, height 2% | too far 41%, obstacle 35%, off terrain 7%, under roof 3%, too short 1% | too far 75%, obstacle 4% | too far 50%, height 21%, obstacle 10%, too short 0% | too far 37%, obstacle 25%, height 23% |
| a first leg as a direct run, of the rest | 28% | 23% | 32% | 91% | 36% | 16% |
| from there: another cover 5 to 25 m off | 99% | 100% | 100% | 76% | 98% | 99% |
| - the nearest, m | 7 (6 to 9) | 7 (6 to 8) | 7 (6 to 10) | 8 (6 to 9) | 8 (6 to 11) | 11 (8 to 13) |
| from there: one 5 m or more nearer to the enemy | 70% | 64% | 49% | 26% | 46% | 46% |
| - the nearest, m | 12 (9 to 15) | 10 (8 to 12) | 11 (9 to 15) | 10 (7 to 12) | 12 (8 to 16) | 13 (11 to 16) |
| - the whole way as a direct run | 5% | 10% | 8% | 39% | 2% | 3% |
| - it hides him standing | 78% | 82% | 84% | 72% | 27% | 37% |
| - under a roof | 50% | 44% | 43% | 0% | 19% | 2% |
| the search, ms | 7 (6 to 8) | 6 (5 to 6) | 5 (4 to 6) | 2 (1 to 5) | 5 (5 to 6) | 5 (4 to 6) |

## Houses on level ground

Eight of the twelve houses of the village in `bench_teamfight` could hardly be entered. The map has nothing to do with it, nor the script that sets them up, but the height.

Soldiers who got in, and out, of eight houses at each height over the level ground of the VR map:

| Height, m | small house 01, in | out | big house 01, in | out | stone house, in | out | stone shed, in | out |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| −0.30 | 8 | 6 | 5 | 7 | 8 | 6 | 8 | 8 |
| −0.20 | 6 | 8 | 5 | 7 | 8 | 7 | 7 | 7 |
| **−0.10** | **2** | **1** | **1** | **4** | 7 | 6 | 8 | 8 |
| **−0.05** | **0** | **0** | **0** | **1** | 8 | 8 | 7 | 8 |
| **0** | **0** | **0** | **3** | **4** | 7 | 7 | 7 | 8 |
| 0.03 | 8 | 8 | 7 | 7 | 5 | 5 | 5 | 7 |
| 0.05 | 8 | 8 | 7 | 8 | 5 | 6 | 8 | 6 |
| 0.10 | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 7 |
| 0.20 | 8 | 8 | 6 | 6 | 6 | 7 | 8 | 7 |
| 0.40 | 8 | 8 | 8 | 7 | 6 | 8 | 8 | 7 |

- He stands where he is with `DoNotPlan`: Arma finds no way and says nothing.
- **It is the same on Altis.** Set up by a script on the salt lake at height 0 the small house let 0 of 8 in and 0 of 8 out, the big one 2 and 5. At 0.10 m all 32 passed.
- **It is Arma's.** With bCombat switched off: at height 0 the small house 0 and 0 of 8, the big one 1 and 4. At 0.10 m 8 and 8, 8 and 7.
- Nothing else helped, four houses each way: doors opened beforehand, the order 25 s later, a slight tilt, `createVehicle` with `"NONE"`, `allowDamage false`.
- **On real ground it hardly matters.** On Altis 36% of these houses stand within 5 cm of the ground, but the ground under them slopes. Of 21 such houses the soldier got into 20 and out of 17. The one that let nobody through stood where the ground rises less than 0.1 m from side to side.
- *Likely, not shown:* the way out of these houses is a flight of points that runs down below the ground, for sloping sites. The point that meets the ground must not lie just under it.

**The village now.** `BTF_placeProp` sets the two classes 10 cm up. One soldier for each place, in and out: before 21 of 64 got in and 43 of 64 out, now 62 and 64 of 64.

## Limits

- Spots are spread evenly and not where soldiers happen to be. The four directions weigh equally.
- The run along a route of Arma's is not asked: its answer takes frames. So the shares above are what he has without one.
- He stands at rest with his rifle up. The running soldier's stop is not asked: its check of the ground is on a branch not yet merged.
- "Under a roof" is anything solid within 25 m above him, in a forest also a crown.
- "Usable" is what the search returns: one place for each of the 16 nearest objects, four houses and one fold of the ground, hard cover only.
- Six places of one map. Two runs differ in 3 of 1,760 lines.

## Running

```bash
D=docs/research/probes/real_ground
python3 $D/run.py scout.sqf --out OUT/scout          # what stands where on the map; how the places were picked
python3 $D/run.py survey.sqf --place 0 --place 1 --place 2 --place 3 --place 4 --place 5 --out OUT/survey
python3 $D/read.py OUT/survey
python3 $D/run.py passable.sqf --out OUT/in_and_out                    # plain moves into and out of houses of the map
python3 $D/run.py passable_vr.sqf --world VR --out OUT/in_and_out_vr
python3 $D/run.py houses.sqf --world VR --out OUT/houses               # one class at each height; --set 'RG_classes=["Land_i_House_Big_01_V1_F"];'
python3 $D/run.py village.sqf --world VR --out OUT/village             # the village of bench_teamfight as it is built
python3 $D/run.py houses_of_the_map.sqf --out OUT/map_houses           # the two classes where they stand on Altis
python3 $D/run.py house_heights.sqf --out OUT/heights
```

`survey.sqf` names its places and the lines it writes. A run of all six takes a minute and 0.05 server hours. `--set "RG_spots=20;"` makes it shorter.
