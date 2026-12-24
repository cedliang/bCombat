# Why two copies of one build differ

**Question** (25 December 2026): `master` against itself in the 24 against 24 fights showed the copy called head gaining 5.7 m more ground than the copy called base over 160 mission pairs, and the mission launched second gaining 6.8 m more than its partner ([the shelf](../workpad/shelf_control.md#the-two-copies-are-not-quite-equal)). Is that real, and does something in the harness cause it?

**Answer. Chance.**

- **Being called head does nothing.** 316 other pairs of one build against itself, run before or apart from those four runs, give −1.7 m for head, standard error 1.4. At 30 frames, where the lean was +10.3 m, 160 other pairs give +0.3 m, standard error 2.0. No measure of the analyzer leans by name in them.
- **Being launched second does nothing that shows** in those 316 pairs either: +1.2 m, standard error 1.4. Over 1,141 pairs, with comparisons of two builds added, it is +1.8 m, standard error 0.75. If that is real it is under about 3 m in 58, and no physical cause carries it: the two containers of a pair start within 3 ms of each other, and the one "launched second" was up first in 77 of the 160 pairs.
- **The interval the analyzers print is honest.** The means of 44 same-build runs scatter as much as their standard errors say.
- **A change to the harness is proposed** on `claude/pair_symmetry` and waits for the maintainer's word: a randomized order balanced within each scene, not only over the run. It costs nothing and keeps even a small effect of order out of a comparison.

No earlier conclusion needs to be reread because of the name. Ground gained stays a coarse measure: see [the floors](#the-floors-over-every-same-build-pair).

## What was counted

[`pair_symmetry.py`](probes/pair_symmetry/README.md) reads finished `ab` runs. A pair counts if both sides mounted the same mod digest, neither had settings or action records of its own, the run was at normal speed with a fresh mission for each scene, the order was randomized, and both missions finished clean. Copies of a folder count once. Every numeric measure the analyzer reports was read, by name (head minus base) and by order (second minus first).

With 38 measures and two contrasts some stand out by luck, and the one that does gets noticed. So each reading is set against 4,000 random flips of whole pairs. *Family p* is the share of flips in which any measure of either contrast stood out at least as far.

| | Pairs | By name, m | By order, m | Measures beyond 1.96 SE, name and order (1.9 each expected) |
| --- | ---: | ---: | ---: | --- |
| The four runs in which it was noticed | 160 | +5.7 ±2.0 | +6.7 ±2.0 | 13 and 20 |
| Every other same-build pair | 316 | −1.7 ±1.4 | +1.2 ±1.4 | 2 and 1 |
| 30 frames: noticed | 80 | +10.3 ±2.9 | +7.4 ±3.0 | 21 and 12 |
| 30 frames: every other | 160 | +0.3 ±2.0 | +1.8 ±2.0 | 0 and 2 |
| 60 frames: noticed | 80 | +1.1 ±2.7 | +6.1 ±2.6 | 1 and 11 |
| 60 frames: every other | 156 | −3.8 ±2.1 | +0.6 ±2.1 | 6 and 1 |

Ground gained (`aFwdM`), mean ± standard error.

- **The coordinator's figures are reproduced**, 52 of 80 pairs at 30 frames included.
- **By name, the finding was within chance even in the four runs:** family p 0.24. At 30 frames alone it is 0.03, but the 30 frame half was picked after seeing it.
- **By order it was rarer:** family p 0.05 for ground gained and 0.01 for the most striking measure, squad mates moving together. Between one panel in a hundred and one in twenty looks like this. The other pairs do not repeat it.
- **Twenty measures leaning is one event, not twenty.** Ground gained, the slowest man's gain, lagging, moving together, followers' pauses, damage taken and attackers alive follow the same thing: how well the attack went. If the attack goes better in one half of the missions, all of them lean.

**Order over comparisons of two builds.** The order is drawn independently of the build, so any randomized run can say something about it once the build's own effect is taken out. Without the four runs: 1,141 pairs in 121 runs, +1.8 m ±0.75, family p 0.36. Nine of 39 measures are beyond 1.96, which happens in 4% of flips. That is the most there is for an effect of order. Against it:

- It does not grow with the delay. Where the later mission came up 0.15 to 1.5 s after its partner, 324 pairs show −0.6 and −0.3 m. The lean sits in the pairs that came up within 0.05 s of each other (+3.1 ±1.2).
- 50 pairs in which one came up more than 1.5 s later show +9.9 m ±3.7. All are from runs that could not start both at once and launched them up to 84 s apart. With room for two missions the harness starts a pair together, so leave it room for two.

These cuts were made after looking, so read them as descriptions.

## What differs between the copies

Read from the runner, the scheduler and the logs of a pair:

| | base | head |
| --- | --- | --- |
| Mod files | a copy of the cached build in its own temporary folder | the same, equal digest |
| Path inside the container | `/arma3/server/mods/@bcombat` | the same |
| Mission file | one PBO for the pair | the same file |
| Server arguments, port, profile, configuration, volume | the same | the same |
| Container name | `…-base-sN` | `…-head-sN`, not visible to Arma |
| Side of the field | the scene (`_w` or `_e`), the same for both | the same |
| Start | within 3 ms of the partner, order drawn | the same |
| Frame rate, 99th percentile frame | no difference (0.01 frames ±0.02) | |

The two logs are equal but for load times until the first observer record of the fight, half a second in, where soldiers face a few degrees apart. That is the engine's own randomness. The harness gives neither side a seed. `--head-setting` and `--action-records` change files only when they are given, and the lean was as large in the two runs from before they existed.

No candidate was left for an experiment, so none was run. Settling an effect of 1.8 m at three standard errors would take about 1,800 pairs, some 180 server hours. Each ordinary run adds pairs to the count for free.

## The floors, over every same-build pair

The spread of the paired difference is the same in every run within chance, so the pairs can be put together. Half-width of the 95% interval for a comparison of so many pairs:

| | Measure | SD of a pair | 10 pairs | 20 | 40 | 80 |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Broken ground, 353 pairs | Sustained stops | 0.049 | 0.030 | 0.021 | 0.015 | 0.011 |
| | Short moves | 0.083 | 0.052 | 0.036 | 0.026 | 0.018 |
| | Stride, m | 3.6 | 2.2 | 1.6 | 1.1 | 0.8 |
| | Ground gained, m | 25.5 | 16 | 11 | 7.9 | 5.6 |
| | Lagging | 0.072 | 0.045 | 0.032 | 0.022 | 0.016 |
| | Attackers alive | 0.19 | 0.12 | 0.083 | 0.059 | 0.042 |
| | Defenders alive | 0.16 | 0.10 | 0.071 | 0.050 | 0.036 |
| Village, 113 pairs | Sustained stops | 0.041 | 0.025 | 0.018 | 0.013 | 0.009 |
| | Short moves | 0.105 | 0.065 | 0.046 | 0.032 | 0.023 |
| | Stride, m | 5.7 | 3.5 | 2.5 | 1.8 | 1.3 |
| | Ground gained, m | 26.3 | 16 | 12 | 8.2 | 5.8 |
| | Lagging | 0.107 | 0.066 | 0.047 | 0.033 | 0.023 |
| | Attackers alive | 0.31 | 0.19 | 0.14 | 0.097 | 0.069 |
| | Defenders alive | 0.23 | 0.14 | 0.099 | 0.070 | 0.049 |

- These are steadier than the half-widths of a single shelf run, which are themselves estimated from twenty pairs.
- **Two missions of a pair are no more alike than two missions of the same scene** (correlation −0.01 to +0.09). Pairing buys protection against a busy hour, not precision.
- **Read the measures as a family.** One same-build run of two scenes and forty measures shows about four beyond its 95% interval, and because they move together it shows none or a dozen. A difference that was not named beforehand needs three standard errors or a second panel, as the [test guide](../../tools/AGENTS.md#comparing-builds-run_testspy-ab) already asks.

## Limits

- Pairs from several builds and mission versions are together. That is fair for name and order, which are compared inside a pair. The floors assume that the spread did not change with them, and the runs do not say otherwise (their means scatter as their standard errors predict, ratio 0.88 to 1.15).
- 52 more same-build pairs had a fixed order, base first. Name and order cannot be told apart there, so they are left out. Give `--randomize-order` for any fight you want to compare.
- The ambush has 20 randomized same-build pairs. Nothing leans in them (family p 0.5 for the most striking of 28 measures). Steady travel was not read: its measures hardly vary.
