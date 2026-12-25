# Comparisons with "plain Arma", run again against Arma's own soldier

[Research queue](README.md) · 24 December 2026 · Branch `claude/true_arma_arms` · Tested builds: v1.29 `67a037c`, the fallback fix `73df3ae`, the combat hand-back `28bd50b` · [Launcher, observer and readers](probes/true_arma_arms/README.md)

## Question

Up to v1.29 a soldier outside bCombat's scope still got a stop of 4 to 8 s to fire from the danger fallback. Four benchmarks called such a soldier plain Arma: `bench_combat_order` (the hand-back's `_vanilla` scenes), `bench_contact` `vanilla_200m`, `bench_lull` `vanilla_180m_damage` and `bench_fighting_from_cover`. What do their figures become when that soldier is Arma's own, and does any conclusion change?

## Answer

*Correction, 25 December 2026: every distance from `bench_combat_order` in this study reads short, by 4 m in the walk after contact and by 4 to 7 m before the ambush, in all arms. The −47 m and the 91% stand. [Cause and size](../plans/combat_handback.md#ab-results).*

**The hand-back walks nearly like Arma and is caught like Arma, a little better off. Its return fire is 62% of Arma's, not half.** The other two comparisons stand. The benchmark's second ambush had a fault of its own that mattered more than the stop.

A squad caught walking by a second ambush, 30 fps, shipped bursts, one fresh mission a scene, 12 missions an arm copy. Means ± one standard error over missions, both copies of an arm averaged:

| | v1.29 | Hand-back | Arma's own (the fix) | Old "plain" arm (held) | No mod at all |
| --- | ---: | ---: | ---: | ---: | ---: |
| Trials | 96 | 96 | 96 | 96 | 48 |
| Standing at the first shot, of 6 | 3.4 ±0.1 | 6.0 | 6.0 | 6.0 | 6.0 |
| Half the squad down after, s | 1.4 ±0.1 | 4.4 ±0.3 | 5.6 ±0.1 | 4.7 ±0.2 | 5.1 ±0.2 |
| Rounds a squad in 45 s | 103 ±5 | 67 ±4 | 108 ±6 | 124 ±8 | 95 ±7 |
| Rounds a soldier in the first 10 s | 3.4 ±0.2 | 2.3 ±0.2 | 5.5 ±0.2 | 6.4 ±0.3 | 5.6 ±0.2 |
| Hits on the ambushers | 17.0 ±1.5 | 2.3 ±0.5 | 2.5 ±0.4 | 4.1 ±0.9 | 1.8 ±0.5 |
| Dead of 6 | 2.7 ±0.2 | 3.9 ±0.2 | 4.9 ±0.2 | 4.6 ±0.2 | 5.1 ±0.2 |
| Metres gained before the ambush | 103 ±1 | 204 ±1 | 254 ±1 | 252 ±2 | 256 ±2 |
| Metres gained in 150 s after a fight | 205 ±2 | 481 ±1 | 528 ±1 | 527 ±1 | 531 ±2 |

The last row is the walk after contact, 8 missions a copy.

| Record | Old figure | New figure | Does the conclusion stand? |
| --- | --- | --- | --- |
| Hand-back: "about 95% of plain Arma's pace" | 474 m against 505 m | 481 m against 528 m, 91% (−47 ±2 m) | Yes by the criterion (528 is within 25 m of 505). Say 91% |
| Hand-back: "half as many rounds as plain Arma" | 63 against 127 | 67 against 108, 62% (55 to 68%) | Yes, weaker: under three quarters at 3.4 standard errors, but not half. In the first ten seconds 42% |
| Hand-back: "hit less than half as often" | 2.8 against 6.3 | 2.3 against 2.5, ratio 0.95 (0.58 to 1.52) | **No.** Both hit next to nothing. Hits are too few to say more |
| Hand-back: "a difference in deaths inside the noise" | 3.7 against 4.35 | 3.9 against 4.9 (−1.1 ±0.2) | **No.** The hand-back loses about one man fewer |
| Hand-back: "the ambush finds the squad as it would find a plain squad" | 6.0 standing, half down at 3.8 s against 4.8 s | 6.0 standing, 4.4 s against 5.6 s (−1.2 ±0.3 s) | In part. All stand in both. Afterwards bCombat's squad gets down sooner and loses fewer |
| Hand-back against master: slower down, far fewer hits, more dead | +2.8 s, 22.6 → 2.8 hits, 2.7 → 3.7 dead | +3.0 ±0.3 s, 17 → 2.3 hits, 2.7 → 3.9 dead (+1.2 ±0.2) | Yes, and deaths are now clear of the noise |
| Hand-back, `lull_hidden`: a deficit where no order goes back | 223 → 144 and 232 → 124 rounds | 163 → 157 rounds (−6 ±8), 37 → 35 hits (−2 ±2) | **There is no such deficit** in fresh missions |
| `bench_contact` `vanilla_200m` | opponents held 27% of their life | bCombat's own row unchanged | Yes, for comparing two builds of bCombat. [Not for bCombat against Arma](#west-against-east-is-not-bcombat-against-arma) |
| `bench_lull` `vanilla_180m_damage` | opponents held 22% of their life | bCombat's own row unchanged within the same-build spread | As above |
| `bench_fighting_from_cover` | never held | not run again | Yes |

## First check: is the plain arm held

Two fresh missions of each scene on v1.29, 30 fps, shipped settings (`taa-check-8c44a845`). An observer reads every frame whether a soldier is at forced speed 0 while the fallback's stop runs.

| Scene | Plain soldiers | Held at least once | Stops | Seconds a stop | Seconds a soldier | Share of his life |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `after_contact_vanilla` | 48 | 44 | 53 | 5.9 | 6.5 | 4% |
| `lull_ambush_vanilla` | 48 | 47 | 126 | 5.6 | 14.6 | 11% |
| `vanilla_200m` | 24 | 22 | 41 | 5.1 | 8.7 | 36% |
| `vanilla_180m_damage` | 16 | 11 | 40 | 6.0 | 14.9 | 22% |
| `bench_fighting_from_cover`, both scenes | 22 | 0 | 0 | | 0 | 0 |

- **`bench_fighting_from_cover` never had a plain opponent to correct.** Its enemies are targets: the scene takes their weapons and gives them `disableAI "ALL"`. None was held or signalled. It is dropped, and its results stand.
- **The other three are held** as the plan of the fallback fix says.
- **The hand-back's ambush scene has a second fault, larger than the stop.** The record's figure of 40 m gained before the ambush is a mean of two different scenes. Recounted from its raw rows (`ab1-d49a5ca0d0b3`, `ab1-e3595b32cf75`, `ab1-16fd6ef97896`): 42 of 96 plain squads walked on 246 m, and 54 took a wide detour and ended 121 m behind their start. Only the three lanes inside the map did. The fourth lane, which stands outside the VR map (x 10,400 of 8,192), never did in 24 trials. In every one of these missions the plain ambush ran after bCombat's ambush on the same ground. In fresh missions 16 of 16 plain squads walked on.

## What will count, written before the runs

One server is one fresh mission with one scene. A block holds one server of every arm, started together in shuffled order. The unit is the mission, and differences are paired by block.

- **Arms.** *Old plain* is v1.29. *True plain* is the fallback fix with the same soldiers left out of scope. *bCombat* is v1.29 and, for the hand-back, `28bd50b`. Each runs twice in a block, and the difference between the two copies is the same-build control.
- **The proof.** In each scene: a server without any mod, the fix with bCombat switched off, and v1.29 with bCombat switched off, so that both sides are plain in all three. *The fix stands for Arma* if it lies within two standard errors of no mod on the headline measures below, and the standard error is at most a sixth of the level. If a measure misses that, the no-mod launch is the reference and the difference goes to the review of the fix.
- **A difference is real** at three standard errors, if it is also larger than the difference between the two copies of either arm. Between two and three it is called a lead.
- **Sizes that matter.** 25 m of ground in 150 s. 0.05 in the share of samples with four or more walking. A quarter of the level for rounds, and half for hits. 0.5 of 6 dead.
- **The hand-back's conclusions**, each judged by itself: "about 95% of plain Arma's pace" stands if the true arm's gain is within 25 m of 505 m. "Half as many rounds as plain Arma" stands if the hand-back fires under three quarters of the true arm's rounds by more than three standard errors. "The ambush finds the squad as it would find a plain squad" stands if standing soldiers, time to get down and deaths agree within the sizes above.
- **`vanilla_200m` and `vanilla_180m_damage`** are read as reference rows: bCombat's side against the plain side in rounds, hits and soldiers alive, and whether bCombat's own figures move when its opponent is Arma's own.
- **Rounds per mission.** 12 blocks for the ambush, 8 for the walk after contact, 16 each for contact and lull. Bursts at the shipped 1.5 s. The record ran at 0.2 s, so the bCombat arms of the ambush run once more at 0.2 s.
- A mission under 90% of its frame cap is run again before it is read.

**Added 24 December, before its run, at the coordinator's request.** `lull_hidden` of the hand-back's benchmark, where no order goes back, showed 232 against 124 rounds in one run and 79 rounds and 42 hits fewer in another. Both ran after two ambushes on the same ground. It runs once more in fresh missions: v1.29 and the hand-back, two copies each, 10 blocks. The deficit counts as real at three standard errors and at least 40 rounds a squad, if it is larger than both same-build differences. Under 40 rounds with a standard error of 15 or less, it is not there at the size recorded.

## Results

596 of 596 missions passed and none fell under 90% of its frame cap. Every difference below is paired by block. *Copies* is the difference between two copies of one build.

### Does the fix give Arma's own soldier

With both sides plain, the fix with bCombat switched off against a server without mods:

| | Fix, switched off | No mod | Difference |
| --- | ---: | ---: | ---: |
| Ambush: rounds a squad | 101 | 95 | −6 ±8 |
| Ambush: dead of 6 | 5.0 | 5.1 | +0.1 ±0.2 |
| Ambush: metres gained | 254 | 256 | +2 ±2 |
| Ambush: hits | 2.6 | 1.8 | −0.8 ±0.6 |
| After contact: metres in 150 s | 529 | 531 | +2 ±4 |
| `vanilla_200m`: rounds a soldier, west and east | 16.3, 9.8 | 16.4, 9.6 | +0.0 ±0.7, −0.1 ±0.6 |
| `vanilla_200m`: alive of 4, west and east | 3.6, 0.3 | 3.6, 0.3 | −0.0 ±0.2, −0.1 ±0.2 |
| `vanilla_180m_damage`: rounds a soldier, west and east | 24.3, 15.6 | 24.2, 17.2 | −0.1 ±2.3, +1.6 ±3.3 |

**It does**, on every headline measure within two standard errors. The small counts are not precise enough to pass by themselves: hits in the ambush, soldiers alive in the east, and the east's rounds in `vanilla_180m_damage`.

### The second ambush

- **Hand-back against Arma's own.** Rounds −41 ±5, first ten seconds −3.2 ±0.2 a soldier, dead −1.1 ±0.2, half down 1.2 ±0.3 s sooner, hits −0.1 ±0.6. At the end 0.55 of its soldiers are alive and out of view, against 0.01.
- **Copies.** Rounds −9 ±8 (hand-back) and −12 ±11 (Arma's own). Dead +0.7 ±0.3 and +0.1 ±0.3. The hand-back's two copies differ in deaths by 2.2 standard errors, less than either differs from Arma's own on average.
- **What the stop did.** The held squads got down 0.8 ±0.2 s sooner and walked 4.0 ±0.6 m less in the first 20 s. Rounds −16 ±12, hits −1.6 ±1.0 and dead +0.4 ±0.4 are not resolved.
- **At 60 fps** (6 blocks) the picture is the same. Rounds 109, 69 and 102 for v1.29, hand-back and Arma's own, hits 21, 1.9 and 2.2, dead 3.0, 3.8 and 4.9. With half the missions, rounds (−32 ±11) and dead (−1.2 ±0.4) fall just short of three standard errors.
- **At 0.2 s bursts**, as the record ran (8 blocks): v1.29 100 rounds, 16.9 hits, 2.8 dead. Hand-back 73 rounds, 2.0 hits, 4.1 dead. Burst length is not why the figures moved.

### The walk after contact

Hand-back −47 ±2 m against Arma's own, 0.72 against 0.80 of samples with four or more walking (−0.08 ±0.004). The stop made no difference to ground (+1 ±2 m). The record's 505 m contains one squad of 32 that stopped at 122 m, which takes 12 m off its mean.

### Opponents in `vanilla_200m` and `vanilla_180m_damage`

bCombat's own side, against held opponents and against Arma's own, 16 blocks:

| | Held | Arma's own | Difference | Copies |
| --- | ---: | ---: | ---: | ---: |
| 200 m: rounds a soldier | 17.2 | 17.4 | +0.2 ±0.5 | −1.2 ±1.0, +1.1 ±0.8 |
| 200 m: hits a squad | 14.2 | 13.9 | −0.3 ±0.8 | −1.2 ±1.1, +1.5 ±1.4 |
| 200 m: alive of 4 | 3.1 | 3.0 | −0.1 ±0.2 | +0.3 ±0.3, +0.2 ±0.3 |
| 180 m: rounds a soldier | 25.5 | 30.0 | +4.5 ±2.1 | −6.8 ±3.3, −4.3 ±3.3 |
| 180 m: share of time exposed | 0.32 | 0.39 | +0.06 ±0.02 | −0.05 ±0.02, −0.03 ±0.02 |
| 180 m: alive of 4 | 3.3 | 3.2 | −0.1 ±0.2 | 0.0 ±0.2, −0.4 ±0.2 |

Nothing passes three standard errors and the same-build spread. The opponents themselves fired more in the first seconds while held (200 m: 1.6 against 1.1 rounds in five seconds, −0.55 ±0.10). Over the whole fight the difference is not resolved (−1.4 ±0.7).

### West against east is not bCombat against Arma

**This was not asked and had no criterion of its own.** In both scenes the west wins on a server without any mod: at 200 m 3.6 of 4 are alive against 0.3, and at 180 m 3.0 against 1.8. The two sides carry different rifles and gear. Why the gap is so large was not looked into. So these rows cannot show that bCombat beats Arma. The fair comparison is bCombat's west against Arma's own west, both against Arma's east:

| | Arma's west: no mod, fix switched off | bCombat's west | Difference from each |
| --- | ---: | ---: | ---: |
| 200 m: alive of 4 | 3.6, 3.6 | 3.0 | −0.6 ±0.2, −0.6 ±0.2 |
| 200 m: hits a squad | 17.3, 17.1 | 13.9 | −3.4 ±0.9, −3.2 ±0.7 |
| 200 m: rounds a soldier | 16.4, 16.3 | 17.4 | +1.1 ±0.8, +1.1 ±0.9 |
| 200 m: enemies left of 4 | 0.3, 0.3 | 1.0 | +0.8 ±0.2, +0.7 ±0.2 |
| 180 m: hits a soldier in 45 s | 1.5, 1.8 | 0.9 | −0.6 ±0.2, −0.9 ±0.1 |
| 180 m: rounds a soldier in the first 10 s | 8.0, 8.4 | 4.7 | −3.3 ±0.4, −3.7 ±0.5 |
| 180 m: alive of 4 | 3.0, 3.4 | 3.2 | +0.2 ±0.2, −0.3 ±0.2 |
| 180 m: longest idle stretch, s | 48, 55 | 31 | −18 ±3, −24 ±3 |

In the open at 200 m bCombat's four hit less with as many rounds, lose more men and leave more enemies. Behind barriers at 180 m they fire and hit less early, idle less, and lose as many. v1.29 against held opponents shows the same at 200 m. These are four soldiers a side on flat ground with one pair of rifles. The cause was not traced.

### `lull_hidden` in fresh missions

Ten blocks, two copies each, 160 trials. Rounds 163 → 157 (−6 ±8), hits 37 → 35 (−2 ±2), dead 1.8 → 1.9 (+0.1 ±0.3). Copies: rounds −21 ±15 and −16 ±11, hits −10 ±3 and −3 ±6. The deficit is under 40 rounds with a standard error under 15, so by the criterion it is not there. The archived runs had both ambushes earlier on the same ground: 21 of 96 squads ended them south of where they started. None of these 160 did.

## A trap for benchmark authors: ground that has seen a fight

**A squad that walks over ground where its side met an enemy in an earlier scene of the same mission may take a wide detour.** The scene still completes, and its mean describes no squad.

*Corrected 24 December 2026.* This section first said that squads turn round in the first seconds of contact and that the cause was unknown. They leave their start on a detour, before any contact, and the cause is now measured: Arma plans a side's routes around enemies it believes in, and an enemy deleted alive is believed in for the rest of the mission. See [ground that has seen a fight](used_ground.md).

| Plain squads, second ambush | Ended behind their start |
| --- | ---: |
| After another ambush in the same mission, inside the map (`taa-seq-22921e36`) | 14 of 24 (held 8 of 12, Arma's own 6 of 12) |
| The same, in the lane outside the map | 0 of 8 |
| First scene of a fresh mission, all runs | 0 of 504 |

- **They leave the line at the start.** After 10 s, before anyone sees an enemy, the 8 leaders read stood 10 to 32 m beside it, against at most 2 m in fresh missions. They end about 120 m south of the start. Fresh squads end about 250 m north.
- **bCombat's squads are not immune.** See `lull_hidden` above.
- **The harness does not catch it.** The isolation check looks for effects between lanes that run together, not between scenes that follow each other.
- **A lane outside the map behaves differently.** The VR map ends at 8,192 m. The fourth lanes of `bench_combat_order` (x 10,400), `bench_stride` (10,400) and `bench_formation` (10,500) stand outside.

**Recorded figures that came from such trials**

- The hand-back's *plain Arma* column for the second ambush, in all three runs (`ab1-d49a5ca0d0b3`, `ab1-e3595b32cf75`, `ab1-16fd6ef97896`): 40 m gained, 127 rounds, 6.3 hits, 4.35 dead. The 54 on a detour fired 145 rounds, hit 9.4 times and lost 3.8. The 42 that walked on fired 103, hit 2.4 times and lost 5.0, which is what fresh missions give.
- Its `lull_hidden` figures in the same runs and in the coordinator's.
- **Not affected as far as the figures show:** the walk after contact, which ran first, and bCombat's own ambush rows, which agree with fresh missions (about 100 and 200 m gained).

**The rule.** Give each scene in which a squad walks and meets fire its own mission: `run_tests.py ab --fresh-missions`. Where that costs too much, record how far a squad's planned route leaves the straight line, count the detours, and never average the two kinds.

**Benchmarks on master that put several scenes in one mission.** `ab` does so for every benchmark unless `--fresh-missions` is given. Read from the code. Only `bench_combat_order`, which is on the hand-back's branch, was measured.

| Exposure | Benchmarks |
| --- | --- |
| Squads walk a route, every scene on the same ground | `bench_steady_travel` (`travel_ambush` follows four scenes with shooters near its route), `bench_cover_route`, `bench_launch_repeat` |
| Squads advance or meet, scenes 900 to 1,400 m apart. [Measured since](used_ground.md) | `bench_advance`, `bench_attack`, `bench_waypoint`, `bench_night`, `bench_contact`, `bench_lull` |
| One or a few soldiers on a set task, same ground | `bench_attack_authority`, `bench_detour`, `bench_edge_response`, `bench_fighting_from_cover`, `bench_launch_reaction`, `bench_lean`, `bench_opening`, `bench_peek_arrival`, `bench_peek_return`, `bench_search_return`, `bench_successive_cover` |
| The same, scenes 150 to 850 m apart | `bench_cover_hold`, `bench_cover_intents`, `bench_cover_reassessment`, `bench_evasive_cover`, `bench_fire_bearing`, `bench_fire_pause_ownership`, `bench_halt_cover`, `bench_prefire`, `bench_route_exposure`, `bench_smoke_cost`, `bench_smoke_cover`, `bench_throw` |
| Whole fights on one field | `bench_teamfight`, `bench_teamfight_cal`, `bench_teamfight_altis`. Their instructions already prescribe `--fresh-missions` |

Not placed: `bench_close_awareness`, `bench_contact_loss`, `bench_cover_launch`, `bench_cover_waypoint`, `bench_hop` and `bench_peek_completion`. Benchmarks with one scene (`bench_attack_codex`, `bench_formation`, `bench_hold_posture`, `bench_stride`) can still follow another benchmark on its ground, because one mission may hold several.

## Reproduction

| Run | Scenes | Missions |
| --- | --- | ---: |
| `taa-smoke-1fcf8bea`, `taa-check-8c44a845` | stand-ins, first check | 2, 14 |
| `taa-seq-22921e36` | an ambush after another, and alone | 16 |
| `taa-ambush-826ff0bb`, `taa-ambush-4e75d65c` | second ambush, 30 fps | 66, 66 |
| `taa-sixty-39823585` | second ambush, 60 fps | 48 |
| `taa-burst02-0158c67f` | second ambush, 0.2 s bursts | 32 |
| `taa-after-e5506342`, `taa-after-8a79a118` | walk after contact | 44, 44 |
| `taa-contact-4d4e297f` | `vanilla_200m` | 112 |
| `taa-lull-d69c5662`, `taa-lull-c627e9ff` | `vanilla_180m_damage` | 56, 56 |
| `taa-hidden-06b01c76` | `lull_hidden` | 40 |

The logs were not archived in the repository. The runner writes them to `.hemttout/test/true_arma_arms/`. Commands are in the [probe's index](probes/true_arma_arms/README.md).

## Handoff

- **Nothing under `addons/` or `tools/` changed**, so the suite was not run.
- **Not checked:** other maps, towns, night, larger squads, a Headless Client, why the west beats the east, and why bCombat's soldiers hit less than Arma's in the open.
- **Load.** Other work ran on the host throughout. All arms of a block ran at the same moment, so the load fell on all of them.
- **For a decision on the hand-back**, use the first table. It gives up v1.29's readiness: 17 hits against 2.3, and about one more man dead of six. It gains 277 m in 150 s.
