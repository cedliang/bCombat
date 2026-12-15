# bCombat A/B benchmark

- Artifact manifest v1 · ab1-33d3902376d4 · dc982b9ad06526b0692987d2f3a5237c51075db499a2aab522faf0d9e9f2e072
- **base**: `Git build` (80981489783ef70dcf991b51c2dc90b2c79fa459)
- **head**: `Git build` (80981489783ef70dcf991b51c2dc90b2c79fa459)
- Benchmarks: bench_close_awareness, bench_cover_launch, bench_cover_route, bench_advance, bench_attack. 3 repeat(s) and 3 container(s) per build, 727 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_close_awareness

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| brief_excluded | before | 0.00 | 0.00 | +0.00 |
| brief_excluded | firstFrames | 31.33 | 31.33 | +0.00 |
| brief_excluded | firstOpen | 0.07 | 0.07 | +0.00 |
| brief_excluded | firstSight | 0.07 | 0.09 | +0.02 |
| brief_excluded | firstKnow | 0.72 | 0.70 (11/12) | -0.03 |
| brief_excluded | firstAim | 0.80 | 0.80 (10/12) | -0.00 |
| brief_excluded | firstAssign | 0.99 (4/12) | 0.80 (3/12) | -0.20 |
| brief_excluded | firstTask | na (0/12) | na (0/12) |  |
| brief_excluded | first | 0.96 (7/12) | 0.94 (6/12) | -0.02 |
| brief_excluded | againFrames | 24.00 | 24.00 | +0.00 |
| brief_excluded | againOpen | 0.07 | 0.07 | +0.00 |
| brief_excluded | againSight | 0.07 | 0.07 | +0.00 |
| brief_excluded | againKnow | 0.07 | 0.07 | +0.00 |
| brief_excluded | againAim | 0.23 | 0.26 | +0.03 |
| brief_excluded | againAssign | 0.18 | 0.32 | +0.14 |
| brief_excluded | againTask | na (0/12) | na (0/12) |  |
| brief_excluded | again | 0.40 | 0.48 | +0.08 |
| brief_excluded | chase | 0.00 | 0.00 | +0.00 |
| brief_excluded | displacement | 0.01 | 0.69 | +0.68 |
| brief_excluded | move | 0.00 | 0.00 | +0.00 |
| brief_excluded | early | 0.50 | 0.50 | +0.00 |
| brief_excluded | scans | 0.00 | 0.00 | +0.00 |
| brief_excluded | candidates | 0.00 | 0.00 | +0.00 |
| brief_excluded | scanMS | 0.00 | 0.00 | +0.00 |
| brief_excluded | boost | 0.00 | 0.00 | +0.00 |
| brief_excluded | radar | 0.00 | 0.00 | +0.00 |

## bench_cover_launch

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| launch_move | started | 1.00 | 1.00 | +0.00 |
| launch_move | delay | 0.04 | 0.03 | -0.00 |
| launch_move | eastPeak | 6.29 | 6.23 | -0.06 |
| launch_move | finalEast | -4.33 | -4.16 | +0.16 |
| launch_move | physical | 0.50 | 0.50 | +0.00 |
| launch_stop | started | 1.00 | 1.00 | +0.00 |
| launch_stop | delay | 0.04 | 0.04 | +0.00 |
| launch_stop | eastPeak | 12.99 | 13.21 | +0.21 |
| launch_stop | finalEast | 12.99 | 13.21 | +0.21 |
| launch_stop | physical | 0.00 | 0.00 | +0.00 |
| launch_clear | started | 1.00 | 1.00 | +0.00 |
| launch_clear | delay | 0.04 | 0.03 | -0.00 |
| launch_clear | eastPeak | 13.04 | 13.00 | -0.04 |
| launch_clear | finalEast | 13.04 | 13.00 | -0.04 |
| launch_clear | physical | 1.00 | 1.00 | +0.00 |

## bench_cover_route

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| turn_in_cover | editInPhase | 1.00 | 1.00 | +0.00 |
| turn_in_cover | turnSeconds | 8.48 | 8.55 | +0.07 |
| turn_in_cover | held | 1.00 | 1.00 | +0.00 |
| turn_in_cover | replayed | 0.00 | 0.00 | +0.00 |
| turn_in_cover | resumed | 1.00 | 1.00 | +0.00 |
| turn_in_cover | leaderGain | 89.96 | 98.43 | +8.48 |
| turn_in_cover | leastGain | 61.22 | 65.15 | +3.93 |
| turn_in_cover | maxGap | 30.38 | 34.37 | +3.98 |
| turn_in_cover | endStop | 0.00 | 0.00 | +0.00 |
| turn_after_cover | editInPhase | 1.00 | 1.00 | +0.00 |
| turn_after_cover | turnSeconds | 17.45 | 17.46 | +0.01 |
| turn_after_cover | held | 1.00 | 1.00 | +0.00 |
| turn_after_cover | replayed | 0.00 | 0.00 | +0.00 |
| turn_after_cover | resumed | 1.00 | 1.00 | +0.00 |
| turn_after_cover | leaderGain | 84.88 | 82.47 | -2.41 |
| turn_after_cover | leastGain | 54.26 | 51.13 | -3.12 |
| turn_after_cover | maxGap | 31.49 | 32.65 | +1.16 |
| turn_after_cover | endStop | 0.00 | 0.00 | +0.00 |

## bench_advance

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| advance_normal | wAdvance | 59.28 | 52.87 | -6.42 |
| advance_normal | wLeadAdv | 73.20 | 62.92 | -10.28 |
| advance_normal | wStill | 0.62 | 0.64 | +0.03 |
| advance_normal | wPaused | 0.07 | 0.05 | -0.02 |
| advance_normal | wShots | 16.53 | 17.52 | +0.98 |
| advance_normal | wExposed | 0.24 | 0.21 | -0.03 |
| advance_normal | wExpStill | 0.17 | 0.14 | -0.02 |
| advance_normal | wIdle | 0.31 | 0.37 | +0.06 |
| advance_normal | wSlotGap | 7.35 | 7.88 | +0.53 |
| advance_normal | wSlotFar | 0.06 | 0.04 | -0.02 |
| advance_normal | wScreened | 0.58 | 0.61 | +0.02 |
| advance_normal | wReleases | 1.33 | 1.17 | -0.17 |
| advance_normal | wResumed | 0.83 | 0.83 | +0.00 |
| advance_normal | eShots | 11.37 | 7.12 | -4.25 |
| advance_normal | wCutStill | 3.33 | 3.83 | +0.50 |
| advance_normal | wStillTen | 3.17 | 3.83 | +0.67 |
| advance_normal | wTen | 5.33 | 6.00 | +0.67 |
| advance_normal | wTenS | 16.33 | 14.63 | -1.70 |
| advance_normal | wAfter | 87.22 | 80.28 | -6.93 |
| advance_limited | wAdvance | 44.68 | 49.67 | +4.98 |
| advance_limited | wLeadAdv | 65.32 | 67.17 | +1.85 |
| advance_limited | wStill | 0.67 | 0.66 | -0.01 |
| advance_limited | wPaused | 0.09 | 0.10 | +0.01 |
| advance_limited | wShots | 16.37 | 16.95 | +0.58 |
| advance_limited | wExposed | 0.17 | 0.19 | +0.02 |
| advance_limited | wExpStill | 0.11 | 0.12 | +0.01 |
| advance_limited | wIdle | 0.39 | 0.35 | -0.04 |
| advance_limited | wSlotGap | 9.53 | 8.25 | -1.28 |
| advance_limited | wSlotFar | 0.11 | 0.07 | -0.03 |
| advance_limited | wScreened | 0.65 | 0.63 | -0.02 |
| advance_limited | wReleases | 1.33 | 1.50 | +0.17 |
| advance_limited | wResumed | 1.17 | 1.33 | +0.17 |
| advance_limited | eShots | 7.50 | 5.92 | -1.58 |
| advance_normal_damage | wAdvance | 61.48 | 50.82 | -10.67 |
| advance_normal_damage | wLeadAdv | 85.13 | 66.37 | -18.77 |
| advance_normal_damage | wStill | 0.65 | 0.66 | +0.02 |
| advance_normal_damage | wPaused | 0.04 | 0.05 | +0.01 |
| advance_normal_damage | wShots | 21.55 | 19.22 | -2.33 |
| advance_normal_damage | wExposed | 0.20 | 0.24 | +0.04 |
| advance_normal_damage | wExpStill | 0.14 | 0.17 | +0.02 |
| advance_normal_damage | wIdle | 0.33 | 0.34 | +0.01 |
| advance_normal_damage | wSlotGap | 7.27 | 7.93 | +0.67 |
| advance_normal_damage | wSlotFar | 0.04 | 0.07 | +0.03 |
| advance_normal_damage | wScreened | 0.61 | 0.56 | -0.05 |
| advance_normal_damage | wReleases | 2.00 | 1.50 | -0.50 |
| advance_normal_damage | wResumed | 0.83 | 1.00 | +0.17 |
| advance_normal_damage | eShots | 7.78 | 8.50 | +0.72 |
| advance_normal_damage | wAlive | 5.00 | 5.67 | +0.67 |
| advance_normal_damage | eAlive | 2.67 | 3.00 | +0.33 |

## bench_attack

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| attack_red | wAdvance | 33.60 | 29.73 | -3.87 |
| attack_red | wAttack | 0.76 | 0.84 | +0.09 |
| attack_red | wExposed | 0.29 | 0.30 | +0.01 |
| attack_red | wAtkExpSt | 0.14 | 0.15 | +0.01 |
| attack_red | wIdle | 0.28 | 0.24 | -0.04 |
| attack_red | wCovMove | 0.61 | 0.58 | -0.03 |
| attack_red | wCovArr | 0.47 | 0.50 | +0.03 |
| attack_red | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red | wCovLost | 0.11 | 0.06 | -0.06 |
| attack_red | wDecPress | 3.61 | 4.75 | +1.14 |
| attack_red | wDecCover | 0.58 | 0.42 | -0.17 |
| attack_red | wNoCmd | 0.18 | 0.15 | -0.03 |
| attack_red | wIdleHold | 0.01 | 0.01 | -0.01 |
| attack_red | wAlert | 27.87 | 30.60 | +2.73 |
| attack_red | wSupHigh | 0.01 | 0.02 | +0.01 |
| attack_red | wLostShare | 0.20 (5/6) | 0.06 | -0.14 |
| attack_red | wLostSec | 2.28 | 1.18 | -1.10 |
| attack_red | wDragSec | 0.98 | 0.67 | -0.32 |
| attack_red | wShots | 19.25 | 22.40 | +3.15 |
| attack_red | eShots | 27.38 | 19.38 | -8.00 |
| attack_red_damage | wAdvance | 34.13 | 38.37 | +4.23 |
| attack_red_damage | wAttack | 0.59 | 0.68 | +0.09 |
| attack_red_damage | wExposed | 0.27 | 0.24 | -0.02 |
| attack_red_damage | wAtkExpSt | 0.12 | 0.12 | -0.00 |
| attack_red_damage | wIdle | 0.39 | 0.33 | -0.06 |
| attack_red_damage | wCovMove | 0.58 | 0.64 | +0.06 |
| attack_red_damage | wCovArr | 0.31 | 0.56 | +0.25 |
| attack_red_damage | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_damage | wCovLost | 0.11 | 0.08 | -0.03 |
| attack_red_damage | wDecPress | 3.42 | 2.42 | -1.00 |
| attack_red_damage | wDecCover | 0.45 | 0.39 | -0.06 |
| attack_red_damage | wNoCmd | 0.34 | 0.26 | -0.08 |
| attack_red_damage | wIdleHold | 0.02 | 0.02 | +0.00 |
| attack_red_damage | wAlert | 24.73 | 28.27 | +3.53 |
| attack_red_damage | wSupHigh | 0.00 | 0.00 | +0.00 |
| attack_red_damage | wLostShare | 0.22 (4/6) | 0.09 (5/6) | -0.12 |
| attack_red_damage | wLostSec | 1.13 | 1.25 | +0.12 |
| attack_red_damage | wDragSec | 0.03 | 0.27 | +0.23 |
| attack_red_damage | wShots | 12.15 | 17.63 | +5.48 |
| attack_red_damage | eShots | 14.58 | 13.75 | -0.83 |
| attack_red_damage | wAlive | 4.83 | 5.17 | +0.33 |
| attack_red_damage | eAlive | 3.83 | 3.00 | -0.83 |
| attack_red_heavy | wAdvance | 11.82 | 14.30 | +2.48 |
| attack_red_heavy | wAttack | 0.60 | 0.62 | +0.02 |
| attack_red_heavy | wExposed | 0.68 | 0.42 | -0.26 |
| attack_red_heavy | wAtkExpSt | 0.26 | 0.16 | -0.11 |
| attack_red_heavy | wIdle | 0.18 | 0.25 | +0.07 |
| attack_red_heavy | wCovMove | 0.64 | 0.78 | +0.14 |
| attack_red_heavy | wCovArr | 0.25 | 0.53 | +0.28 |
| attack_red_heavy | wCovRepl | 0.00 | 0.03 | +0.03 |
| attack_red_heavy | wCovLost | 0.17 | 0.09 | -0.08 |
| attack_red_heavy | wDecPress | 8.00 | 5.58 | -2.42 |
| attack_red_heavy | wDecCover | 0.39 | 0.50 | +0.11 |
| attack_red_heavy | wNoCmd | 0.37 | 0.34 | -0.04 |
| attack_red_heavy | wIdleHold | 0.01 | 0.02 | +0.01 |
| attack_red_heavy | wAlert | 43.18 | 42.28 | -0.90 |
| attack_red_heavy | wSupHigh | 0.12 | 0.05 | -0.07 |
| attack_red_heavy | wLostShare | 0.47 (5/6) | 0.15 | -0.31 |
| attack_red_heavy | wLostSec | 2.70 | 1.62 | -1.08 |
| attack_red_heavy | wDragSec | 0.75 | 0.83 | +0.08 |
| attack_red_heavy | wShots | 21.73 | 21.03 | -0.70 |
| attack_red_heavy | eShots | 34.33 | 26.82 | -7.52 |
| attack_red_heavy | wAlive | 1.83 | 3.83 | +2.00 |
| attack_red_heavy | eAlive | 4.17 | 3.33 | -0.83 |
