# The control on the shelf

[Coordinator index](README.md) · [Work plan](workplan.md#how-experiments-are-run) · Kept by the coordinator since 25 December 2026

**What it is.** The same build of `master` run against itself on the scenes of the standard panel. It says how far two runs of one build differ, so that a screen need not run its own control. A screen runs base against head only and reads here what a difference of that size is worth. A deciding panel still runs its own control beside it.

**How to read it.** Each cell is the mean of the base build and the half-width of the 95% interval of the paired difference between the two copies. A difference from a screen that is not clearly larger than the half-width, at the same number of pairs, has shown nothing. With a quarter of the pairs the half-width doubles.

## Master `f21eb230`, 25 December 2026

The current floors: the first run with the funnel records on, observer version 3 and the changed benchmark mission. One command, `python3 tools/panel.py run --base master --head master --pairs 10 --seed 251225`, panel `9e66e22d`, 9.6 server hours. Every pair kept. Runs `ab1-1a880caa063f` (fights, 60 frames), `ab1-093312a11c25` (fights, 30), `ab1-880606694fa4` (ambush), `ab1-fea4ab63fe58` (travel).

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

**The copy called head gained more ground than the copy called base, on the same build.** Over this run and the earlier one, 160 pairs of fights:

| | Ground gained, head minus base, m |
| --- | ---: |
| Broken ground, 60 frames | −0.1 and +10.3 |
| Village, 60 frames | −2.3 and −3.6 |
| Broken ground, 30 frames | +9.4 and +10.1 |
| Village, 30 frames | +7.3 and +14.3 |

- At 30 frames the head copy was ahead in 52 of 80 pairs, by 10.3 m on average with a standard error of 2.9 m.
- **The mission launched second in a pair also gained more.** Fitted together over the 160 pairs: 5.7 m for being called head and 6.8 m for being launched second, each with a standard error of about 2 m.
- In the village at 30 frames this run three intervals exclude zero on one build: short moves −0.085, ground gained +14.3 m, lagging +0.056.
- **Not explained.** Frame rate, boot time and mission length are equal between the copies. Only ground gained was examined this way, and it was picked because it stood out, so some of this is the choosing. A cause is being looked for as a tooling task.
- **Until it is, read ground gained with care:** a gain of ten metres for the head build at 30 frames is what one build shows against itself. Whether the other measures lean has not been checked over all 160 pairs.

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
