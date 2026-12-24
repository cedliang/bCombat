# G · Standing point watches and first shots

**The partial turn and the delay to first sight repeated.** All 144 off-axis soldiers fired. None reached ±10° at any sampled time up to and including the shot. The two turn clips alone never rotated a body. There is no measured player floor or savings estimate.

Replayed `python3 docs/research/probes/body_floor/g/run.py` at `2025a3e` with the launcher from `5157512`. Gameplay and tools match `58724f7`. Six sequential, dedicated VR missions on 2.22.154089, no clients. Plain Arma includes neither CBA nor bCombat. The other arm loads both with bCombat enabled and 1,250 m detail distance. This tests an explicit point watch at reduced detail.

[Comparison](comparison.tsv) gives original and fresh results. I checked all 198 cell keys and attempt counts for exact agreement. For reproduction I required identical counts at zero or full success and allowed two trials' difference otherwise. Median tolerance was the larger of two nominal frames and 10% of the original median, or 10% alone for angular speed. I also checked for nonoverlapping ranges and found none. Blank times mean no qualifying event. I set the count and median cutoffs before launch. Soldiers shared frames and each arm and cap has one mission.

**180/198 cells reproduced**, including 46/52 timings in the main table. 29/36 additional angular speed and count comparisons reproduced. I independently recalculated every fresh cell from 128 direct and 472 watch-probe rows and matched the replay summary to its printed precision. All 52 original table entries agree with the archived cells. All expected rows appeared exactly once, with no fixture exclusions.

## Fresh medians in seconds

Each empty timing used 16/16 trials, live 18/18. Body means first entry within ±35°. A dagger marks a failed comparison.

| Action | Plain 30 | Plain 60 | Mod 30 | Mod 60 |
| --- | ---: | ---: | ---: | ---: |
| Empty 90° watch → body | 0.784 | 0.815 | 0.801 | 0.809 |
| Empty 180° watch → body | 2.247 | 2.204 | 2.219 | 2.209 |
| Live 0° watch → shot | 1.893 | 1.897 | 1.893 | 1.860 |
| Live 90° watch → body | 0.810 | 0.808 | 0.798 | 0.769 |
| Live 90° body → sight | 2.691 | 2.700 | 2.698 | 2.695 |
| Live 90° sight → shot | 0.381† | 0.637† | 0.530† | 0.604† |
| Live 90° body → shot | 3.075 | 3.343 | 3.110 | 3.284 |
| Live 90° watch → shot | 3.781 | 4.069 | 3.870 | 3.801 |
| Live 180° watch → body | 2.188 | 2.207 | 2.199 | 2.213 |
| Live 180° body → sight | 2.493 | 2.493 | 2.492 | 2.502 |
| Live 180° sight → shot | 0.367† | 0.323† | 0.516 | 0.436 |
| Live 180° body → shot | 2.751 | 2.799 | 2.888 | 2.933 |
| Live 180° watch → shot | 4.927 | 5.011 | 5.068 | 5.091 |

The plain empty 90° speeds were 71.7 and 72.4 °/s, and the 180° speeds were 68.0 and 67.9 °/s, all 16/16. Final median errors were 29.95° and 29.77° respectively at both caps. Live off-axis heading error at the shot was 29.61° [18–30]. In every trial the longer part of the body-to-shot delay preceded sampled personal sight, a median 84.3% [69.8–93.3%]. Using the engine stamp instead gives 83.5% [68.6–92.8%].

**Other exceptions** appear individually in the comparison. Beyond the six daggers, sight to shot missed at 0° plain 30 and mod 60. Live onset missed at 60 for plain 90° and mod 180°. Empty gaze missed at both caps and arms for 90° and at 60 for 180°. At 60 the mod gaze counts rose from 8 to 13 and 9 to 14 out of 16.

A literal 3.000 s window changes the plain 30 fps empty 90° gaze result. Lanes 41 and 53 crossed at 3.026 s before the observer was removed. The replay includes them at 12/16 and median 2.1285 s. A strict cutoff gives 10/16 and 1.763 [0.367–2.960] s against 13/16 and 1.028 s originally. Either reading misses the criterion.

**Round direction varied.** Fresh counts within 5° were 11 and 13 at plain 90°, 10 and 10 at plain 180°, 12 and 14 at mod 90°, 12 and 13 at mod 180°, all out of 18 in 30 then 60 order. Only mod 180° at 30 reproduced among these eight. Facing the mark, all four cells again had 18/18.

## Direct animation and release

Both turn states appeared immediately 16/16 per cap and direction. The third move-info fields repeated exactly at 0.833333 and 0.588235. First exits at 30 and 60 fps took 0.2165 and 0.217 s left, 0.167 and 0.193 s right. Right at 60 missed the criterion against 0.232 s. Across all 96 clip and stationary controls, peak rotation was 0°, and all were ready before and after the reset. The stationary state never exited before reset, so its blank duration is censored.

The east watch reached ±35° in 0.815 and 0.781 s, both 16/16. Its 30 fps onset of 0.200 s missed the tolerance against 0.267 s by 0.00033 s. Clearing the watch after 2.031 and 2.001 s saw heading fall from about 60.05° to 30–31.25° by the later check. Only 7/16 and 9/16 were back in the starting state then, within tolerance against 8/16 both times.

## Mission checks

The six missions passed with no script diagnostics. Before each suite the engine emitted its allowlisted Linux content notice and two animation loop warnings. Achieved rates were 30.02/61.94 direct, 30.09/62.01 plain and 30.03/61.99 mod, all within 1% of the original rates. Simulated time advanced at least 99.95% of wall time. All actors stayed local. Maximum recorded drift was under 9 mm. Every live lane began with zero knowledge, VIEW 1 and an unhidden mark within 8 mm of 80 m. All 216 shots came within 5.776 s.

## What the controls distinguish

- In the main probe the soldier starts standing with a raised rifle, PATH disabled, COMBAT and YELLOW set. The north point is 80 m away and 1.5 m high. Unhiding a target and issuing the watch share one unscheduled block. Angles rotate across the nine lanes and six waves, three copies per angle per wave. Centres are 3,010 m apart and the nearest reused live ground is 790 m away. Only the mod arm checks foreign hearing, assigned targets, suppression and hits. Its four event counts were zero in both missions.
- Fresh zero-angle bodies entered both thresholds immediately. No uncommanded 90° empty control turned 3°. The empty watch isolates turning. Every live lane got a watch, so its contribution to firing cannot be separated from native acquisition. In all 144 live off-axis trials the first sample past 3° already showed 14.4° of progress. Angular speed uses the change actually observed to the ±35° sample. Speed here cannot calibrate a player or a running soldier.
- Per-frame readings stop for the shooter at his first primary-weapon FiredMan event. I also checked heading in the event itself. A personal targetKnowledge reading and its engine stamp are separate from eye direction, aim and a hit. First-shot velocity cannot establish accuracy, watch persistence or target assignment. Control release was checked only on the empty range. No network, player or movement result follows.
