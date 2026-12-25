# The control on the shelf

[Coordinator index](README.md) · [Work plan](workplan.md#how-experiments-are-run) · Kept by the coordinator since 25 December 2026

**What it is.** The same build of `master` run against itself on the scenes of the standard panel. It says how far two runs of one build differ, so that a screen need not run its own control. A screen runs base against head only and reads here what a difference of that size is worth. A deciding panel still runs its own control beside it.

**How to read it.** Each cell is the mean of the base build and the half-width of the 95% interval of the paired difference between the two copies. A difference from a screen that is not clearly larger than the half-width, at the same number of pairs, has shown nothing. With a quarter of the pairs the half-width doubles.

## Master `74949a13`, 26 December 2026

The current floors. The first run on the repaired village, whose houses stand 10 cm higher so that soldiers find routes through their doors ([figures](../research/probes/real_ground/README.md#houses-on-level-ground)), with the order that ends a fire pause merged and with the launch order balanced within each scene. One command, `python3 tools/panel.py run --base master --head master --pairs 10 --seed 261226`, panel `eca8d273`, 9.6 server hours. Every pair kept. Runs `ab1-c7cc7dd667d4` (fights, 60 frames), `ab1-3b690fba1498` (fights, 30), `ab1-a5237fb00f7d` (ambush), `ab1-5c6b7a06df1f` (travel).

| Scene | Frames | Sustained stops | Short moves | Stride, m | Ground gained, m | Lagging | Attackers alive | Defenders alive |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Broken ground | 60 | 0.40 ±0.020 | 0.30 ±0.047 | 27.0 ±1.7 | 68.3 ±14 | 0.08 ±0.035 | 0.83 ±0.087 | 0.12 ±0.045 |
| Village | 60 | 0.40 ±0.025 | 0.36 ±0.047 | 15.9 ±2.6 | 35.7 ±12 | 0.16 ±0.051 | 0.55 ±0.16 | 0.27 ±0.14 |
| Broken ground | 30 | 0.38 ±0.022 | 0.29 ±0.044 | 27.5 ±1.7 | 65.3 ±14 | 0.06 ±0.031 | 0.85 ±0.11 | 0.12 ±0.078 |
| Village | 30 | 0.36 ±0.025 | 0.34 ±0.034 | 16.2 ±2.5 | 41.9 ±13 | 0.16 ±0.052 | 0.61 ±0.15 | 0.21 ±0.13 |

Twenty mirrored pairs a scene, read as in the earlier sections.

| Ambush, ten pairs | Ambushers killed | Own dead | Own hits | Hits taken | Exposed, first 10 s |
| --- | ---: | ---: | ---: | ---: | ---: |
| Cover, 80 m, lethal | 1.68 ±0.68 | 3.73 ±1.05 | 10.0 ±4.1 | 18.2 ±4.9 | 0.89 ±0.027 |
| Cover, 200 m, lethal | 1.85 ±0.66 | 1.40 ±0.58 | 11.7 ±3.0 | 9.5 ±2.4 | 0.86 ±0.043 |

Steady travel, ten pairs: every squad arrived in the four quiet scenes, and the time taken differs by under 0.1 s between the copies. In `travel_ambush` 0.96 of the squad made its way, ±0.024.

- **The floors are those of the earlier runs,** on the repaired village as well. Its attackers and defenders alive stay the widest figures there, ±0.15.
- **Four of 59 intervals leave out zero,** between two copies of one build: stride on broken ground at 30 frames (−1.8 m), exposure in the first 10 s of the ambush at 200 m (+0.04), and two of no weight (frame rate in the village at 30, 0.05 of a frame; exposure in `travel_wall`, 0.02 s). About three are expected by chance.
- **Against the run before it, not side by side:** ground gained on broken ground is 68 and 65 m where it was 58 and 59, and the stride 27 m where it was 25 and 26. The builds differ by the order that ends a fire pause, and the runs lie a day apart, so this shows nothing by itself. That repair's own comparison of 60 pairs found seven of eight figures within the floors ([work plan](workplan.md)).

## Earlier: master `f21eb230`, 25 December 2026

The village rows of this section are of the old village, whose houses soldiers could hardly enter, and no longer pool with new runs.

The first run with the funnel records on, observer version 3 and the changed benchmark mission. One command, `python3 tools/panel.py run --base master --head master --pairs 10 --seed 251225`, panel `9e66e22d`, 9.6 server hours. Every pair kept. Runs `ab1-1a880caa063f` (fights, 60 frames), `ab1-093312a11c25` (fights, 30), `ab1-880606694fa4` (ambush), `ab1-fea4ab63fe58` (travel).

| Scene | Frames | Sustained stops | Short moves | Stride, m | Ground gained, m | Lagging | Attackers alive | Defenders alive |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Broken ground | 60 | 0.41 ±0.023 | 0.32 ±0.048 | 24.9 ±1.4 | 58.4 ±12 | 0.06 ±0.022 | 0.79 ±0.098 | 0.16 ±0.075 |
| Village | 60 | 0.40 ±0.020 | 0.34 ±0.033 | 18.2 ±2.7 | 43.8 ±8.9 | 0.17 ±0.044 | 0.62 ±0.12 | 0.17 ±0.087 |
| Broken ground | 30 | 0.38 ±0.016 | 0.31 ±0.034 | 26.2 ±1.2 | 59.0 ±11 | 0.06 ±0.027 | 0.81 ±0.094 | 0.13 ±0.063 |
| Village | 30 | 0.38 ±0.016 | 0.39 ±0.043 | 15.0 ±2.7 | 32.1 ±13 | 0.15 ±0.049 | 0.49 ±0.18 | 0.30 ±0.14 |

Twenty mirrored pairs a scene, read as in the earlier section. The floors agree with the earlier ones.

| Ambush, ten pairs | Ambushers killed | Own dead | Own hits | Hits taken | Exposed, first 10 s |
| --- | ---: | ---: | ---: | ---: | ---: |
| Cover, 80 m, lethal | 1.35 ±0.85 | 4.25 ±0.96 | 8.8 ±4.7 | 19.4 ±5.5 | 0.91 ±0.026 |
| Cover, 200 m, lethal | 2.15 ±0.68 | 1.10 ±0.80 | 11.5 ±3.0 | 7.3 ±2.2 | 0.90 ±0.037 |

Steady travel, ten pairs: every squad arrived in the four quiet scenes, and the time taken differs by under 0.1 s between the copies. In `travel_ambush` 0.95 of the squad made its way, ±0.037.

### The two copies are not quite equal

**Chance, as far as 466 pairs can say** ([record](../research/pair_symmetry.md), 25 December). In this run and the earlier one the copy called head gained 5.7 m more ground than the copy called base, and the mission launched second 6.7 m more, over 160 pairs. A contributor then counted 316 other same-build pairs the machine already held: −1.7 m by name and +1.2 m by order, each ±1.4. Nothing differs between the copies in the harness.

- **By name it was within chance even in the four runs,** once all 38 measures are allowed for.
- **By order it was rarer,** between one panel in a hundred and one in twenty. Over 1,141 pairs of any builds it is +1.8 m ±0.75: if real, under 3 m in 58, and no cause is known. The launch order is balanced within each scene since 26 December.
- **Many measures lean together** because they follow one thing, how well the attack went. A difference that was not named beforehand needs three standard errors or a second panel.
- **Steadier floors** than one shelf run gives are in the record, from all those pairs: for 20 pairs, ground gained ±11 to 12 m and sustained stops ±0.02.
- **A pair's two missions are no more alike than any two of one scene.** So a control from the shelf loses no precision against one run beside the panel.

## Earlier: master `e7614233`, 24 to 25 December 2026

Behaviour of `master` as accepted by the maintainer on 24 December. All runs healthy: no fixture failure, no script error, every pair kept.

### 24 against 24

`python3 tools/run_tests.py ab --base master --head master -k bench_teamfight --scenario broken_ground_24v24_w,broken_ground_24v24_e,village_24v24_w,village_24v24_e --repeat 10 -j 10 --idle-fps <60|30> --randomize-order --order-seed <241224|241225>`, read with `tools/teamfight_analysis.py`. Twenty mirrored pairs a scene: ten attacks from the west, ten from the east. Runs `ab1-b3e885632a70` (60) and `ab1-ebda852ca8d0` (30).

| Scene | Frames | Sustained stops | Short moves | Stride, m | Ground gained, m | Lagging | Attackers alive | Defenders alive | Frame rate |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Broken ground | 60 | 0.41 ±0.026 | 0.30 ±0.027 | 26.4 ±1.2 | 64.7 ±10 | 0.07 ±0.033 | 0.83 ±0.095 | 0.14 ±0.056 | 61.8 |
| Village | 60 | 0.40 ±0.018 | 0.35 ±0.049 | 17.2 ±2.4 | 42.7 ±12 | 0.16 ±0.044 | 0.60 ±0.14 | 0.17 ±0.086 | 61.7 |
| Broken ground | 30 | 0.39 ±0.021 | 0.33 ±0.036 | 25.8 ±1.9 | 56.1 ±8.8 | 0.06 ±0.034 | 0.75 ±0.075 | 0.22 ±0.052 | 30.1 |
| Village | 30 | 0.39 ±0.022 | 0.35 ±0.043 | 16.1 ±2.5 | 39.0 ±13 | 0.17 ±0.047 | 0.54 ±0.13 | 0.23 ±0.087 | 30.1 |

The analyzer's names for the columns: `aSustStp`, `aShortMv`, `aStrideM`, `aFwdM`, `aLagFrac`, `aAlive`, `dAlive`, `fpsMean`.

- **Twenty pairs see what soldiers do far better than who lives.** Sustained stops are told apart at two to three points, a stride at one to two metres. Attackers alive only at 8 to 14 points, ground gained only at 9 to 13 m.
- **So a feature is screened on what soldiers do.** A change of survival under ten points needs a panel several times this size, and is reported with its interval, not decided on.
- **The frame rate held** with ten of these fights up beside the four assignments, the machine at up to 60% of its CPUs.
- *Not compared here:* the 60 and 30 frame runs with each other. They are different runs with different seeds.

### The ambush

`python3 tools/run_tests.py ab --base master --head master -k bench_first_contact --scenario cover_80,cover_200 --repeat 5 -j 10`. Six soldiers against three ambushers, four trials a mission, five mission pairs a scene. Run `ab1-efd3603e5424`. A mission's value is the mean of its four trials, over the first 60 s.

| Scene | Ambushers killed | Own dead | Own hits | Hits taken | Exposed, first 10 s |
| --- | ---: | ---: | ---: | ---: | ---: |
| Cover, 80 m, lethal | 1.40 ±1.21 | 3.55 ±2.17 | 9.8 ±3.6 | 18.3 ±9.0 | 0.85 ±0.10 |
| Cover, 200 m, lethal | 1.35 ±1.04 | 1.65 ±0.58 | 9.7 ±6.6 | 9.7 ±6.8 | 0.90 ±0.07 |
| Cover, 80 m | not counted | 4.90 ±2.43 | 13.2 ±22 | 23.3 ±8.4 | 0.91 ±0.05 |
| Cover, 200 m | not counted | 2.60 ±0.47 | 10.1 ±6.2 | 13.0 ±1.9 | 0.90 ±0.12 |

- **Five pairs do not see one kill in three.** The gap to Arma's own soldiers measured earlier was about one kill. A screen here needs twenty pairs before it says anything about kills.
- The scenes whose ambushers cannot die count no kills. The plain and bare variants ran too and are in the run's rows.

### Steady travel

`python3 tools/run_tests.py ab --base master --head master -k bench_steady_travel --repeat 5 -j 8`. Run `ab1-b56f329d10cb`. In `travel_ambush` the share of the squad that made its way: 0.93, ±0.079 over five pairs.

## To do when `master` moves

- Run the panel command again when the benchmark mission or the fight observer changes: the analyzer does not pool runs across observer versions.
- The raw runs are kept in the coordinator's checkout under their run ids, not in the repository.
