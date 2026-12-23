# What a soldier's aiming and spotting skill buy

[Research queue](README.md) · Last updated 2026-12-24 · Mod where loaded: `67a037c` (1.29), CBA 3.20.0.261124 · Engine: [2.22.154089 Stable, Linux x64](engine_builds/2.22.154089.md), dedicated · Lanes under fire: build `c1302e7` · Branch `claude/skill_hit_curve` · [Range and reader](probes/skill_hit_curve/README.md)

Each statement is marked **measured** (on this range or recounted from a named log), **read in code**, **inferred** or *verify*.

## Answer

**bCombat's aim penalty costs a rifleman little at 50 m, up to about a fifth of his hits a round at 100 m and up to about half at 200 m. Under fire like that of the fire-effect study it explains only a small part of the hits a round he loses.**

| Suppression level | His `aimingAccuracy`, normally 0.5 | Hits a round at 100 m | Share of normal (95%) | Hits a round at 200 m | Share of normal (95%) |
| ---: | ---: | ---: | --- | ---: | --- |
| 0 | 0.50 | 0.488 | 1 | 0.338 | 1 |
| 25 | 0.34 | 0.447 | 0.91 (0.82 to 0.99) | 0.266 | 0.79 (0.70 to 0.87) |
| 50 | 0.20 | 0.397 | 0.81 (0.75 to 0.89) | 0.222 | 0.66 (0.60 to 0.72) |
| 75 and 100 | 0.10 | 0.382 | 0.78 (0.72 to 0.85) | 0.177 | 0.52 (0.48 to 0.58) |

A standing man in the open at the Regular difficulty. The hits are measured, the aim at each level is read in code.

- **Against the 0.66 of the fire-effect recount.** On those lanes bCombat's lowered aim alone predicts **0.94** (0.92 to 0.96) of normal hits a round. Arma's own suppression alone predicts 0.85, both together 0.81. Measured on the same lanes with the same weighting: 0.64 (0.54 to 0.74).
- **The largest single cause is his change of posture.** The lanes ran again with every round logged, and he kept 0.60 (0.54 to 0.66). Of that loss, bCombat's lowered aim takes 0.11, Arma's suppression 0.22 and the change of posture **0.36** (0.26 to 0.49). The first round after he gets up is fired before the weapon is on the target: 0.02 to 0.17 of normal hits. [What the rest is](#what-the-rest-of-the-loss-is).
- **About three tenths stay unnamed** (0.31, 0.13 to 0.43). Most of it sits in later rounds that he fires with the weapon still swinging. What keeps it swinging is not known.
- **Arma's own suppression costs far more aim than bCombat's level does.** Held at 0.5 it leaves 0.06 of normal hits a round at 100 m and 0.43 at 200 m. Held at 0.75 it leaves next to none.
- **`spotDistance` moves a limit and nothing else.** Inside it every soldier knew the man, in the median after 3 to 7 s. Beyond it none did in 30 s. For a man who stands still and silent, a soldier in COMBAT reaches 300 m at 0.5 and 260 m at 0.10, the floor of the penalty. A man who runs or fires was known to everyone up to 400 m at every value tried.
- **On a Headless Client the curve is the same.**
- **Difficulty moves every number.** At Veteran the same soldier hits half as often again at 100 m, and the penalty at the floor costs him more there (0.65 of normal against 0.78).

The main limitation: one crouched rifleman with one rifle, firing single shots by day at a man who does not move.

## Question and scope

bCombat's suppression lowers `aimingAccuracy` and `spotDistance`. Two results asked what that buys: a fault that left attackers on a client with less than half their aim changed no outcome that ten fights a side could show, and most hits lost under fire were rounds not fired. Nobody had measured the curve from skill to hits.

Out of scope: whether suppression should cost aim at all, which is the maintainer's decision, and any fight scene.

## Prior evidence

**Fights on a Headless Client.** Recounted from the raw log of the skill-baseline work (branch `claude/skill_baseline_fix`, `docs/plans/skill_baseline.md`).

- Stated fairly: 194 of 198 living attackers lowered with a mean normal aim of 0.22, none of 200 with the fix, and 9.13 against 9.03 hits per 100 rounds (ten fights a side, standard error of the difference 1.32).
- The 0.22 is their normal skill at the end of the fight, not their aim at each shot. It was 0.28 after 30 s, and those first 30 s hold 44% of v1.29's hits.
- **The range now explains the null.** Aim 0.22 instead of 0.50 leaves 0.94 of the hits a round at 50 m, 0.82 at 100 m, 0.68 at 200 m and 0.61 at 300 m (measured here). The fights could show a change of about two fifths, so a loss of this size was below what they could see (inferred).

**The fire-effect recount.** Branch `claude/fire_effect`, case F1, log `.claude/worktrees/agent-a47b554c30d82c76b/tmp/fe/F1-bcombat.rpt`. bCombat rifleman behind a low barrier, 50 to 200 m, 20 to 40 s under fire, 76 lanes.

- Rounds 0.34, hits a round 0.66 and 72% of the loss through rounds all reproduce. Weighted by rounds fired, as this study does, hits a round are 0.64.
- 6% of his rounds under fire struck his own barrier, 23% at 100 m and none in the control. Without them hits a round are 0.67.
- His level averaged only about 17 to 20 over that window, so his aim averaged about 0.40.

**The penalty**, read in code in `bcombat_fnc_suppression_apply_skills`, [`suppression.sqf`](../../addons/main/lib/suppression.sqf):

- `k = ((100 - level) / 100) ^ 1.33`
- `spotDistance = normal × k`
- `aimingAccuracy = normal × (1 - (1 - k) × (1 - 0.5 × getSuppression))`, so Arma's own suppression softens it
- Neither falls below 0.1, or below the normal value if that is lower.

| Level | 0 | 25 | 50 | 75 | 100 |
| --- | ---: | ---: | ---: | ---: | ---: |
| `aimingAccuracy`, Arma's suppression 0 | 0.50 | 0.34 | 0.20 | 0.10 | 0.10 |
| `aimingAccuracy`, Arma's suppression 1 | 0.50 | 0.42 | 0.35 | 0.29 | 0.25 |
| `spotDistance` | 0.50 | 0.34 | 0.20 | 0.10 | 0.10 |

**The difficulty** scales a sub-skill before the engine uses it. Read from the game's `CfgAILevelPresets` and measured with `skillFinal`:

| Setting | `skillAI`, `precisionAI` | `aimingAccuracy` 0.10 / 0.22 / 0.50 / 1.00 becomes | `spotDistance` 0.10 / 0.50 / 1.00 becomes |
| --- | --- | --- | --- |
| Regular | 0.7, 0.5 | 0.10 / 0.22 / 0.46 / 0.90 | 0.18 / 0.58 / 0.94 |
| Veteran | 0.8, 0.7 | 0.18 / 0.37 / 0.58 / 0.94 | 0.22 / 0.64 / 0.96 |

The test server sets `difficulty = "Regular"` in `tools/test_harness/server.cfg` and has no profile file. Regular is also the game's default preset (read in config). That a typical dedicated server runs Regular, or a Custom preset from its profile (0.5 and 0.5 by default), is *verify*.

## Reproduction

**The scene.** Flat VR terrain at noon, clear. 112 lanes a wave, 500 m apart, 30 s of fire a wave.

- *Shooter*: `B_Soldier_F` with his MX and ACO, crouched, unable to move, no grenades, invulnerable. COMBAT for the aim cells. He starts with full knowledge of the target (`reveal`, 4).
- *Target*: `O_Soldier_F` standing, all AI off, invulnerable, hidden until 0.3 s before the start.
- *Wall to the chest*: hides him up to 1.3 m. *Wall to the thigh*: up to 0.7 m. Both are measured by rays from the shooter's eye.
- *Spotting*: nothing is revealed. The soldier faces the man. He "knows" him when his own `targetKnowledge` or his group says so. The clock also logs his first own sight.
- *Hits* are counted by the round's own `HitPart` event.

**How the skill was held.** The main tables ran with **no mods at all**, so bCombat could not touch a skill. The skill was read back in every frame of all lanes. In every lane counted, minimum and maximum equal the value set (about 1,020 reads a lane at 30 fps, exact on the server). On the client it holds the nearest step of 1/254: 0.0984, 0.2205 and 0.5000. Arma's suppression stayed at 0 outside the case that sets it. Nobody moved.

**With bCombat loaded** (`loaded.json`) half the shooters were bCombat soldiers and half were excluded through `bcombat_allowed_sides`. Both held their skill, since nobody shot at them.

**Settings.** The harness's `cba_settings.sqf` forces riflemen's suppressive burst to 0.2 s. It was in the harness and is unchanged, but the range drops it, so the loaded case ran on shipped defaults.

**Commands.** `python3 docs/research/probes/skill_hit_curve/run.py CASE --seed N --log LOG`, then the [reader](probes/skill_hit_curve/README.md#reading). Script digests, the first eight characters:

| Runs (seed) | Digests | Lanes run | Left out |
| --- | --- | ---: | --- |
| `main` 1, 2, 3 | `d2c2becc` `c2ce75dc` `91284fa3` | 2,256 | 142 without a shooter or target |
| `client` 1, 2 | `04086d52` `23af0368` | 576 | 1, same reason |
| `loaded` 1, 2 | `e4c4e5dd` `923bcada` | 640 | 32 same reason, 2 knew the target early |
| `veteran` 1 | `1773e91b` | 288 | 1, same reason |
| `chest_wall` 1 | `36828eea` | 432 | 0 |
| `arma_suppression` 1, 2 | `0d2e5a65` `a48ad540` | 1,072 | 0 |
| `spot` 1, `reach` 1 | `41713b0b` `63bc5f28` | 1,285 | 99 without a soldier or target |
| `spot_fire` 2, `spot_pilot` 1 | `a2faa85f` `af4f2768` | 400 | 0 |

These 15 missions passed with no script error. Simulated and real time agreed to 0.1%, and the longest frame was 0.049 s.

- **The missing lanes** came from the engine's limit of 288 groups a side. They follow the order of the schedule, which is shuffled, not the cell. The later runs delete empty groups and lose none.
- `arma_suppression` seed 1 ran a shorter list of values (0, 0.15, 0.3, 0.5, 0.75, 1 at 100 and 200 m, 24 a cell).
- The firing man in `spot_pilot` and in one discarded run of `spot_fire` never fired. Only `spot_fire` seed 2 counts for him.

## Results

All measured. Brackets are 95% bootstrap intervals over shooters.

### Aim: a standing man in the open

Hits a round, with the shooters counted. `main` 1 to 3 and the server's shooters of `client` 1 and 2.

| `aimingAccuracy` | 50 m | 100 m | 200 m | 300 m |
| ---: | --- | --- | --- | --- |
| 0.10 | 0.743 (0.718 to 0.766), 34 | 0.382 (0.360 to 0.405), 83 | 0.177 (0.163 to 0.192), 83 | 0.084 (0.064 to 0.109), 34 |
| 0.22 | 0.821 (0.796 to 0.843), 32 | 0.400 (0.375 to 0.426), 83 | 0.232 (0.214 to 0.250), 82 | 0.123 (0.098 to 0.149), 32 |
| 0.35 | 0.823 (0.795 to 0.851), 32 | 0.450 (0.411 to 0.489), 34 | 0.268 (0.242 to 0.294), 33 | 0.162 (0.134 to 0.192), 35 |
| 0.50 | 0.870 (0.846 to 0.892), 33 | 0.488 (0.456 to 0.519), 83 | 0.338 (0.320 to 0.357), 81 | 0.201 (0.172 to 0.230), 33 |
| 0.75 | 0.917 (0.902 to 0.933), 34 | 0.566 (0.503 to 0.632), 32 | 0.559 (0.522 to 0.592), 34 | 0.341 (0.298 to 0.384), 36 |
| 1.00 | 0.937 (0.916 to 0.956), 34 | 0.701 (0.630 to 0.776), 34 | 0.883 (0.862 to 0.905), 35 | 0.708 (0.673 to 0.745), 35 |

Rounds in 30 s, hits in 30 s and the median time to the first hit:

| `aimingAccuracy` | 50 m | 100 m | 200 m | 300 m |
| ---: | --- | --- | --- | --- |
| 0.10 | 62.3, 46.2, 0.6 s | 44.5, 17.0, 2.5 s | 26.9, 4.8, 5.9 s | 18.5, 1.6, 13.1 s |
| 0.22 | 61.2, 50.2, 0.5 s | 44.6, 17.9, 2.1 s | 26.7, 6.2, 5.2 s | 18.5, 2.3, 8.6 s |
| 0.35 | 60.4, 49.7, 0.5 s | 44.8, 20.2, 1.8 s | 26.5, 7.1, 5.5 s | 18.7, 3.0, 8.4 s |
| 0.50 | 60.0, 52.2, 0.5 s | 44.3, 21.6, 2.1 s | 26.7, 9.0, 3.7 s | 18.7, 3.8, 6.7 s |
| 0.75 | 57.1, 52.4, 0.6 s | 44.8, 25.4, 1.4 s | 26.7, 14.9, 3.2 s | 18.6, 6.3, 6.1 s |
| 1.00 | 49.9, 46.7, 0.7 s | 44.1, 30.9, 2.0 s | 26.8, 23.6, 2.7 s | 18.3, 13.0, 3.7 s |

- **The curve is shallow below 0.5 and steep above it.** bCombat's penalty works on the shallow part for a soldier whose normal is 0.5.
- **Aim does not change the rate of fire** except at 50 m near 1.0.
- Lying down makes no difference: 0.502 and 0.330 at 0.5, 100 and 200 m (27 and 26 shooters).

### Aim: a man behind a wall to the chest

`chest_wall`, 36 shooters a cell, hits a round.

| `aimingAccuracy` | 0.10 | 0.22 | 0.35 | 0.50 | 0.75 | 1.00 |
| --- | --- | --- | --- | --- | --- | --- |
| 100 m | 0.139 (0.118 to 0.160) | 0.173 (0.150 to 0.201) | 0.184 (0.158 to 0.208) | 0.214 (0.189 to 0.238) | 0.272 (0.237 to 0.310) | 0.373 (0.318 to 0.429) |
| 200 m | 0.046 (0.031 to 0.062) | 0.082 (0.065 to 0.100) | 0.103 (0.083 to 0.121) | 0.135 (0.117 to 0.156) | 0.254 (0.230 to 0.278) | 0.474 (0.423 to 0.522) |

- Rounds in 30 s are as in the open. At 200 m, 13 of 36 soldiers at 0.10 never hit him, 3 at 0.22 and none at 0.50.
- **Between 45 and 50% of the rounds strike the wall at every aim.** The rounds centre on the same height as in the open, a little below the wall's edge. The soldier aims at the middle of the man and does not lift his aim to the part he can see (inferred from the spread).
- The penalty costs somewhat more here. At level 50, 0.78 of normal at 100 m and 0.56 at 200 m. At 75 and 100, 0.65 and 0.34 (0.23 to 0.48).
- A wall to the thigh (31 to 36 shooters a cell) gives nearly the open figures: 0.319, 0.365, 0.462, 0.432, 0.586, 0.561 at 100 m and 0.150, 0.161, 0.241, 0.318, 0.547, 0.903 at 200 m.

### The other two aiming skills

`main`, 24 to 30 shooters a cell, `aimingAccuracy` 0.5, hits a round.

| Value | 0.10 | 0.22 | 0.35 | 0.50 | 0.75 | 1.00 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `aimingSpeed`, 100 m | 0.242 | 0.329 | 0.282 | 0.468 | 0.729 | 0.698 |
| `aimingSpeed`, 200 m | 0.343 | 0.327 | 0.321 | 0.324 | 0.386 | 0.364 |
| `aimingShake`, 100 m | 0.508 | 0.472 | 0.463 | 0.573 | 0.497 | 0.470 |
| `aimingShake`, 200 m | 0.330 | 0.322 | 0.338 | 0.340 | 0.311 | 0.360 |

- **At 200 m `aimingAccuracy` moves hits most, at 100 m `aimingSpeed` does.** Over the full scale `aimingAccuracy` multiplies hits a round by 5.0 at 200 m and by 1.8 at 100 m. `aimingSpeed` multiplies them by 2.9 at 100 m and does nothing at 200 m.
- `aimingShake` does nothing for a rested, crouched man. Whether it matters for a tired or wounded one was not tested.
- The cells at 0.5 and 100 m are the same soldier and read 0.488, 0.468 and 0.573. The last is outside the first's interval, so a single cell of 30 can be off by a sixth.

### On a Headless Client

Same missions, `client` 1 and 2, 47 or 48 shooters a cell, hits a round.

| Owner | 100 m: 0.10 / 0.22 / 0.50 | 200 m: 0.10 / 0.22 / 0.50 |
| --- | --- | --- |
| Client | 0.378 / 0.398 / 0.503 | 0.204 / 0.212 / 0.349 |
| Server | 0.402 / 0.418 / 0.497 | 0.184 / 0.219 / 0.345 |

The server ran at 225 to 450 fps here and the client at 50. The main runs had 30. The curve did not change.

### With bCombat loaded

`loaded` 1 and 2, 36 to 40 shooters a cell, hits a round at 0.10, 0.22, 0.35 and 0.50.

| Shooter | 100 m | 200 m |
| --- | --- | --- |
| bCombat soldier | 0.362, 0.409, 0.447, 0.529 | 0.173, 0.219, 0.265, 0.360 |
| Excluded | 0.339, 0.420, 0.475, 0.475 | 0.174, 0.229, 0.279, 0.328 |

### At Veteran

`veteran` 1, 23 or 24 shooters a cell, hits a round.

| `aimingAccuracy` | 0.10 | 0.22 | 0.35 | 0.50 | 0.75 | 1.00 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 100 m | 0.479 | 0.619 | 0.669 | 0.732 | 0.890 | 0.965 |
| 200 m | 0.208 | 0.312 | 0.379 | 0.451 | 0.640 | 0.938 |

Share of normal through the penalty at levels 25, 50 and 75 or more: 0.91, 0.81 and 0.65 at 100 m, 0.83, 0.65 and 0.46 at 200 m.

### Spotting

`spotDistance` varied, aim 0.5, Regular, by day. Soldiers who knew of a **standing, silent man** within 30 s, in COMBAT:

| `spotDistance` | 100 m | 200 m | 300 m | 400 m | Furthest with all, nearest with none |
| ---: | --- | --- | --- | --- | --- |
| 0.10 | 17 of 17 | 18 of 18 | 0 of 21 | 0 of 20 | 260, 270 m |
| 0.22 | 18 of 18 | 19 of 19 | 0 of 18 | 0 of 18 | 0.20: 280, 290 m |
| 0.35 | 19 of 19 | 15 of 15 | 0 of 17 | 0 of 19 | 0.34: 290, 300 m |
| 0.50 | 19 of 19 | 26 of 26 | 22 of 22 | 0 of 19 | 300, 310 m |
| 0.75 | 20 of 20 | 17 of 17 | 18 of 18 | 0 of 19 | 300, 350 m |
| 1.00 | 16 of 16 | 22 of 22 | 22 of 22 | 0 of 20 | 340, 350 m |

The last column comes from steps of 10 m with 4 soldiers each. The values 0.34, 0.20 and 0.10 are those of levels 25, 50 and 75.

- **Time.** The median was 2.6 to 3.6 s at 100 m, 4.2 to 5.6 s at 200 m and 5.8 to 6.7 s at 300 m. From 1.0 down to 0.10 it grew by about 1 s at 100 m and 1.4 s at 200 m. Of the 935 soldiers who knew their man in any scene, 21 first saw him only after 18 to 22 s, at low and high skill alike.
- **In AWARE the reach is about half.** All knew him up to 130 m at 0.10, 140 m at 0.20 and 0.34, 150 m at 0.50 and 170 m at 1.00. The next step of 5 or 10 m had none (3 soldiers a step). `doWatch` at him or standing up did not help at 200 m (8 soldiers a cell).
- **A man who runs or fires** was known to all in COMBAT at 200, 300 and 400 m, at 0.10, 0.22, 0.50 and 1.00 (6 to 8 soldiers a cell, medians 3.9 to 9.8 s). In AWARE all knew him at 200 m, and at 300 m only at 1.00.

### Arma's own suppression

An addition to the brief, because the penalty could not explain the loss. `setSuppression` held the value every frame, aim 0.5. Share of the hits a round at 0:

| Range | 0.08 | 0.15 | 0.22 | 0.30 | 0.50 | 0.75 | 1.00 | At 0, shooters |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| 50 m | 0.78 | 0.68 | 0.59 | 0.29 | 0.06 | 0.03 | 0.04 | 0.843, 20 |
| 100 m | 0.67 | 0.51 | 0.46 | 0.29 | 0.06 | 0.03 | 0.01 | 0.484, 44 |
| 200 m | 1.10 | 0.96 | 0.90 | 0.98 | 0.43 | 0.00 | 0.00 | 0.358, 44 |
| 300 m | 0.89 | 0.82 | 0.83 | 0.93 | 0.91 | 0.00 | 0.04 | 0.198, 20 |

20 shooters a cell for 0.08 and 0.22 and for everything at 50 and 300 m, otherwise 44. In a fight the value falls between passes. Here it was held, so this is the cost while it lasts.

## From the penalty to the hits lost under fire

`read.py fire` takes each 5 s of the F1 lanes with its logged mean level and mean Arma suppression, and asks what the range says such a soldier hits. Share of the control's hits a round, weighted by rounds fired:

| Cause | bCombat behind the barrier | Plain Arma in the open |
| --- | --- | --- |
| Measured in F1 | 0.64 (0.54 to 0.74) | 0.82 (0.75 to 0.89) |
| Expected from bCombat's lowered aim | **0.94** (0.92 to 0.96) | none |
| Expected from Arma's suppression | 0.85 (0.82 to 0.88) | **0.81** (0.79 to 0.83) |
| Both, multiplied | 0.81 (0.77 to 0.84) | 0.81 |

- **The method passes its own test.** For plain Arma it predicts the measured loss from Arma's suppression alone.
- **bCombat's lowered aim is about a seventh of the loss in hits a round** (0.14 on a log scale). Arma's suppression is about a third.
- **About half is neither.** It appears at every level: measured 0.74 against 0.87 below level 15 (318 rounds), 0.69 against 0.82 from 15 to 29 (222), and 0.16 against 0.57 from 30 up (103). The next section takes it apart.
- **Uncertainty.** Multiplying the two causes is an approximation. With aim at 0.2 the range gave 0.62 and 0.47 of normal at Arma suppression 0.15 and 0.30 at 100 m, milder than the 0.51 and 0.29 at aim 0.5. At 200 m it gave 0.81 and 0.90 against 0.96 and 0.98 (24 shooters a cell).

## What the rest of the loss is

**Case F1 again, with a row for every round.** Same scene, passes, launcher and build as the fire-effect study, and an observer that gives no order ([how](probes/skill_hit_curve/README.md#every-round-of-the-fire-effect-lanes)). 228 lanes under fire with 1,973 rounds and 48 control lanes with 1,266, all from 20 to 40 s at 50 to 200 m.

**The loss came back.** Hits a round were 0.60 of the control (0.54 to 0.66), against 0.64 in the study. Rounds fired were 0.34 of the control, exactly the study's figure. Rounds not fired remain about two thirds of all hits lost, and this section is about the other third.

### What each cause takes

Aim and Arma's suppression are read at each shot and valued with the range's curves. The change of posture is valued with the [schedule](#the-check-on-posture) below. Parts are on a log scale, averaged over the order in which the causes are added. All measured.

| Cause | Hits a round it would leave by itself | Part of the loss (95%) |
| --- | --- | --- |
| bCombat's lowered aim | 0.94 (0.93 to 0.96) | 0.11 (0.07 to 0.15) |
| Arma's suppression | 0.89 (0.87 to 0.91) | 0.22 (0.17 to 0.28) |
| **Change of posture** | 0.83 (0.78 to 0.88) | **0.36** (0.26 to 0.49) |
| All three | 0.70 (0.66 to 0.74) | 0.69 |
| Unnamed | | 0.31 (0.13 to 0.43) |
| *Measured* | *0.60 (0.54 to 0.66)* | |

Counted in single hits instead of on a log scale, the parts are 0.13, 0.26, 0.36 and 0.25 unnamed.

### Rounds after a change of posture

Hits a round as a share of a crouched soldier who is not shot at, by the number of the round since his stance last changed. Rounds fired crouched, with their number:

| | 1st | 2nd | 3rd | 4th to 6th | 7th and later |
| --- | --- | --- | --- | --- | --- |
| bCombat under fire | **0.02**, 265 | 0.39, 229 | 0.57, 211 | 0.68, 451 | 0.84, 698 |
| Schedule, nobody shoots at him | **0.17**, 143 | 0.76, 140 | 0.87, 139 | 0.96, 380 | 1.00, 2,069 |
| Schedule, rounds pass at 1.5 and 3 m | **0.10**, 318 | 0.79, 321 | 0.90, 325 | 0.92, 865 | 0.93, 3,869 |

- **He fires before the weapon is on the target.** The first round leaves 0.9 s after his stance changed (median). The weapon is still swinging by 45 mrad in a quarter of a second, and the round goes 15 mrad to the side. That is 1.5 m at 100 m.
- **It happens often.** In 20 s under fire he changes stance and fires again 1.4 times. Half of these spells last five rounds or fewer. 40% of his rounds are among the first three after a change.
- **The changes follow bCombat's stance orders.** 293 of the 315 first rounds were fired crouched under an order for *Middle* or prone under *Down*. Under fire, `bcombat_fnc_stance_set` answers *Down* while the suppression window is open (read in code). The control never changed stance.
- Together, the six rounds after a change hold 0.48 (0.42 to 0.55) of all lost hits beyond what aim and suppression predict. This is the upper limit for posture, because it counts whatever else happens in those rounds. The groups were chosen on the first run. The other two runs alone give 0.49.

### The check on posture

**A schedule on plain Arma, not bCombat with its stance orders off.** With the orders off he lay down behind the barrier as Arma's own soldier does, and could not see over it. In 76 lanes under close passes he fired no round between 20 and 40 s, and none in the 16 control lanes. That arm says nothing about accuracy. It does say that **in this scene the stance orders are what lets him fire at all**.

On the schedule he crouches for 6 s, lies down for 5 s, and so on. His skill stays at 0.5. Nothing differs from the crouched soldier beside him but the posture (60 crouched lanes, 60 on the schedule, 312 on it under passes).

- **Getting up from prone costs nearly the whole first round and a fifth to a quarter of the second.** From the fourth round on nothing is left of it.
- **Between standing and crouching it costs less.** First round 0.52 from standing to crouched and 0.66 from crouched to standing (268 rounds each).
- **The pause is not the cause.** A soldier who stays crouched and only holds his fire for 5 s hits *more* often with his first round, 1.26 (296 rounds).
- **Passes do not slow the recovery.** Compare the last two rows of the table. An early run with 19 to 23 rounds a step had suggested they do. Two more runs did not bear it out. These passes left a mean Arma suppression of only 0.02 at those rounds, against 0.09 to 0.13 in the fight, so stronger suppression is not covered.

### Where the unnamed part sits

What aim, suppression and the scheduled change of posture predict, against what he hit:

| His rounds | Number | Measured | Predicted | Part of all lost hits left over |
| --- | ---: | --- | --- | --- |
| Later than the first, weapon settled | 1,256 | 0.83 (0.77 to 0.89) | 0.85 (0.81 to 0.90) | 0.04 (-0.09 to 0.14) |
| **Later than the first, weapon swinging more than 10 mrad** | 333 | 0.30 (0.22 to 0.38) | 0.70 (0.64 to 0.77) | **0.18** (0.15 to 0.23) |
| First after a change, prone, standing, or into his barrier | 384 | | | 0.03 |

- **Once the weapon is settled, nothing is left to explain.**
- In the fight it still swings at 41% of the second and 31% of the third rounds. On the schedule under passes it is 19% and 5%.
- A swinging weapon is how the round misses, not why. **The cause stays open** after two attempts, the schedule without passes and the one with them.
- **It is not strong suppression at the shot.** From 0.15 up, the swinging rounds hold less than 0.01 of the lost hits beyond the prediction. Of the 0.18, 0.13 sits below 0.05, and 0.13 at 50 m.
- **Small movements are the best lead** (inferred, looked for after the fact). His body had moved within the last second at 31% of the swinging rounds against 8% of the settled ones. These 103 rounds hold half of the 0.18. 0.13 of it fell while his current command was `MOVE`.

### The other candidates

| Candidate | Finding |
| --- | --- |
| Rounds into his own barrier | 110 of 1,973, and 54 of 398 at 100 m. They hold 0.09 (0.07 to 0.12) of the lost hits. This is the same cause again: 58 were fired prone, and the other 52 were first rounds after getting up. On the schedule prone rounds strike the barrier too |
| He sees less of the target | **Ruled out.** At 1,902 rounds his eyes had both head and chest. The other 71 all struck his barrier |
| Averages over 5 s hid short peaks | **Ruled out.** Read at the shot, aim and suppression predict 0.84, no lower than the 0.81 from the averages. The highest suppression of the last second would predict 0.76, but for plain Arma it predicts 0.75 where 0.90 was measured |
| Another rate of fire | **Ruled out.** Within a string his rounds follow each other as in the control, at each range |

**Plain Arma in the open** changed no stance in 76 lanes and 1,844 rounds. It kept 0.90 (0.78 to 1.07), and its suppression at the shot predicts 0.85 (0.80 to 0.90). The control is small there (16 lanes).

### Runs

`fire_shots.py`, one server each, about 10 minutes. No script errors, all passed. The missions have no seed.

| Run | Run id, digest | Arm |
| --- | --- | --- |
| `b1`, `b2`, `b3` | `fe-82ce375f` `bd52ee52`, `fe-10be576c` `3dfcf330`, `fe-0da7a4d9` `3dfcf330` | bCombat |
| `n1` | `fe-27d7f450` `e78d4622` | Plain Arma in the open |
| `s1` | `fe-72b109dc` `89c76781` | bCombat without its stance orders |
| `p1`, `p2` | `fe-5338a07b` `1c2a5baf`, `fe-1930ad3e` `4b33f22e` | Schedule without passes |
| `x1`, `x2`, `x3` | `fe-95542cae` `2f5f4674`, `fe-38ae70f0` `e6b6abcc`, `fe-ed463f91` `e6b6abcc` | Schedule under passes |

Between `b1` and the later runs only the observer changed. Each run also holds 32 lanes at 300 m or with rounds into the barrier, left out here as in the recount above.

## Implications

**The decision this informs** is whether bCombat's suppression should cost aim, and at what level. That is the maintainer's. The measurement says:

- At levels of 10 to 30, where most of the fire-effect study's soldiers stood, the aim penalty is worth 3 to 11% of hits a round at 100 m and 9 to 24% at 200 m, for a soldier whose normal is 0.5. From level 50 up it is worth a third to a half at 200 m.
- The engine already takes aim away under close passes, more sharply than bCombat, and most within 100 m.
- Below 0.5 aim, half of the skill costs less than half of the hits. A soldier whose mission gives him 0.75 or 1.0 sits on the steep part. The same level costs him more: level 25 takes 1.0 to 0.68, which leaves 0.78 of his normal hits a round at 100 m and 0.57 at 200 m.
- The spotting penalty matters only for a man standing still between about 260 and 300 m. It does not blind a suppressed soldier to anyone who fires at him within 400 m.
- A fight scene of ten pairs cannot see the aim penalty. Judge a change to it on the range first.

**For the decisions on when a soldier lies down:**

- **Each trip down costs accuracy as well as rounds.** It wastes about one and a quarter rounds of what he fires after he is up again. A soldier who fires five rounds and drops loses about a quarter of them. One who stays up for ten loses about an eighth (inferred from the schedule).
- **One knee is cheaper than flat.** From standing to one knee costs about half of one round (measured on the schedule). On accuracy alone this favours the crouch in the look-before-lying-down prototype and the finished burst in the fight-from-cover prototype, both on `claude/contact_posture` (inferred). Neither was run here.
- **It is one mechanism behind two results, not three.** It links this loss with the first-contact review's slow start, where the stance orders cost 1.7 rounds in the first ten seconds with Reactive Cover off. The kills lost at 200 m have another main cause by that review's own figures: Reactive Cover's blind hold cost 0.71 kills, the stance orders 0.09 to 0.19, below its threshold.
- **Its size:** posture's accuracy is about a tenth of all hits lost under fire here. Rounds not fired are about two thirds.

**What would change this**: automatic fire, a moving target, marksman's optics, fatigue, night, or a soldier who has just run.

## Limits

- One rifleman class, one rifle and optic, single shots at every range, noon on flat ground.
- Shooter and target were invulnerable and still. The shooter had full knowledge of the target from the start.
- Difficulty was tested at two of the game's presets. Custom's 0.5 and 0.5 was only read in config.
- Spotting on a client, at Veteran and with bCombat loaded was not measured.
- The curve between measured values is a straight line, and it was made to never fall as aim rises.
- The share of posture rests on one low barrier, one rifle and passes of about one round a second. The schedule's changes were ordered with `setUnitPosWeak` or `setUnitPos` on plain Arma. Whether bCombat's forced prone animation adds to the cost was not tested.
- Arma's suppression was valued while held at a steady level. A fresh pass may throw the weapon off differently from a held value (untested).

## Handoff

Complete. Nothing under `addons/`, `tools/` or the test registry changed, so the suite was not run. **Open:** what keeps the weapon swinging in the second to sixth round under fire. The smallest next check is the same schedule on plain Arma with a short step to the side in place of the change of stance.
