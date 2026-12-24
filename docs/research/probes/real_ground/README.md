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

- **Arma's own `doMove` gets a soldier through the doors of Altis.** Within a minute 29 of 31 reached a place in a house from 14 to 28 m outside, and 25 of 31 came out. **Two houses of the VR scenes are the exception there and only there:** set up on the VR map, `Land_i_House_Small_01_V1_F` was entered 2 times in 12 and left 0 in 12, `Land_i_House_Big_01_V1_F` entered 1 time in 12 and left 9 in 12, at any of four directions. On Altis they work: 7 of 8 in and 7 of 8 out for the small one in its variants, 4 of 4 and 3 of 4 for the big one. Three other houses passed 24 of 24 each on the VR map. Why is not known. They stand at the same height over the ground on both maps. Whether it is the map or that they were set up by a script is not known either. They are 8 of the 12 houses in the village of `bench_teamfight`, so covers in those can hardly be reached there.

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
```

`survey.sqf` names its places and the lines it writes. A run of all six takes a minute and 0.05 server hours. `--set "RG_spots=20;"` makes it shorter.
