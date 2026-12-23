# Comparisons with "plain Arma", run again against Arma's own soldier

[Research queue](README.md) · 24 December 2026 · Branch `claude/true_arma_arms` · Tested builds: v1.29 `67a037c`, the fallback fix `73df3ae`, the combat hand-back `28bd50b` · [Launcher, observer and readers](probes/true_arma_arms/README.md)

## Question

Up to v1.29 a soldier outside bCombat's scope still got a stop of 4 to 8 s to fire from the danger fallback. Four benchmarks called such a soldier plain Arma: `bench_combat_order` (the hand-back's `_vanilla` scenes), `bench_contact` `vanilla_200m`, `bench_lull` `vanilla_180m_damage` and `bench_fighting_from_cover`. What do their figures become when that soldier is Arma's own, and does any conclusion change?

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
- **The hand-back's ambush scene has a second fault, larger than the stop.** The record's figure of 40 m gained before the ambush is a mean of two different scenes. Recounted from its raw rows (`ab1-d49a5ca0d0b3`, `ab1-e3595b32cf75`, `ab1-16fd6ef97896`): 42 of 96 plain squads walked on 246 m, and 54 turned round and walked 121 m back. Only the three lanes inside the map turned back. The fourth lane, which stands outside the VR map (x 10,400 of 8,192), never did in 24 trials. In every one of these missions the plain ambush ran after bCombat's ambush on the same ground. In fresh missions 16 of 16 plain squads walked on.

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
