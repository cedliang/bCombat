# bCombat A/B benchmark

- Artifact manifest v1 · ab1-d65d828b337f · 2f30e3b002083223928b7c64d533013a73986129aacc4cae6d25f80e63f1107e
- **base**: `Git build` (80981489783ef70dcf991b51c2dc90b2c79fa459)
- **head**: `Git build` (3ffd508d5472958ef3d60026beced0287fd9c0f5)
- Benchmarks: bench_close_awareness, bench_cover_launch, bench_cover_route, bench_advance, bench_attack. 3 repeat(s) and 3 container(s) per build, 726 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_close_awareness

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| brief_excluded | before | 0.00 | 0.00 | +0.00 |
| brief_excluded | firstFrames | 32.00 | 32.00 | +0.00 |
| brief_excluded | firstOpen | 0.07 | 0.07 | +0.00 |
| brief_excluded | firstSight | 0.08 | 0.08 | +0.00 |
| brief_excluded | firstKnow | 0.74 (11/12) | 0.77 (11/12) | +0.03 |
| brief_excluded | firstAim | 0.77 (11/12) | 0.89 (10/12) | +0.12 |
| brief_excluded | firstAssign | 0.95 (4/12) | 0.99 (3/12) | +0.05 |
| brief_excluded | firstTask | na (0/12) | na (0/12) |  |
| brief_excluded | first | 0.95 (8/12) | 0.95 (4/12) | +0.00 |
| brief_excluded | againFrames | 24.00 | 24.00 | +0.00 |
| brief_excluded | againOpen | 0.07 | 0.07 | +0.00 |
| brief_excluded | againSight | 0.07 | 0.07 | +0.00 |
| brief_excluded | againKnow | 0.07 | 0.07 | +0.00 |
| brief_excluded | againAim | 0.21 (11/12) | 0.28 | +0.07 |
| brief_excluded | againAssign | 0.14 (11/12) | 0.20 | +0.07 |
| brief_excluded | againTask | na (0/12) | na (0/12) |  |
| brief_excluded | again | 0.42 (11/12) | 0.33 (11/12) | -0.09 |
| brief_excluded | chase | 0.00 | 0.00 | +0.00 |
| brief_excluded | displacement | 0.11 | 0.24 | +0.13 |
| brief_excluded | move | 0.00 | 0.00 | +0.00 |
| brief_excluded | early | 0.50 | 0.75 | +0.25 |
| brief_excluded | scans | 0.00 | 0.00 | +0.00 |
| brief_excluded | candidates | 0.00 | 0.00 | +0.00 |
| brief_excluded | scanMS | 0.00 | 0.00 | +0.00 |
| brief_excluded | boost | 0.00 | 0.00 | +0.00 |
| brief_excluded | radar | 0.00 | 0.00 | +0.00 |

## bench_cover_launch

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| launch_move | started | 1.00 | 0.00 | -1.00 |
| launch_move | delay | 0.04 | na (0/12) |  |
| launch_move | eastPeak | 6.35 | 0.00 | -6.35 |
| launch_move | finalEast | -4.15 | -24.44 | -20.29 |
| launch_move | physical | 0.50 | 1.00 | +0.50 |
| launch_stop | started | 1.00 | 0.00 | -1.00 |
| launch_stop | delay | 0.03 | na (0/12) |  |
| launch_stop | eastPeak | 13.07 | 0.00 | -13.07 |
| launch_stop | finalEast | 13.07 | -0.00 | -13.08 |
| launch_stop | physical | 0.00 | 1.00 | +1.00 |
| launch_clear | started | 1.00 | 1.00 | +0.00 |
| launch_clear | delay | 0.03 | 0.03 | +0.00 |
| launch_clear | eastPeak | 12.98 | 14.50 | +1.52 |
| launch_clear | finalEast | 12.98 | 14.50 | +1.52 |
| launch_clear | physical | 1.00 | 1.00 | +0.00 |

## bench_cover_route

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| turn_in_cover | editInPhase | 1.00 | 1.00 | +0.00 |
| turn_in_cover | turnSeconds | 8.59 | 8.39 | -0.20 |
| turn_in_cover | held | 1.00 | 1.00 | +0.00 |
| turn_in_cover | replayed | 0.00 | 0.00 | +0.00 |
| turn_in_cover | resumed | 1.00 | 1.00 | +0.00 |
| turn_in_cover | leaderGain | 99.41 | 93.44 | -5.97 |
| turn_in_cover | leastGain | 66.42 | 65.55 | -0.87 |
| turn_in_cover | maxGap | 33.93 | 29.43 | -4.49 |
| turn_in_cover | endStop | 0.00 | 0.00 | +0.00 |
| turn_after_cover | editInPhase | 1.00 | 1.00 | +0.00 |
| turn_after_cover | turnSeconds | 17.55 | 17.22 | -0.33 |
| turn_after_cover | held | 1.00 | 1.00 | +0.00 |
| turn_after_cover | replayed | 0.00 | 0.00 | +0.00 |
| turn_after_cover | resumed | 1.00 | 1.00 | +0.00 |
| turn_after_cover | leaderGain | 86.44 | 86.03 | -0.41 |
| turn_after_cover | leastGain | 53.84 | 56.18 | +2.34 |
| turn_after_cover | maxGap | 33.35 | 30.86 | -2.49 |
| turn_after_cover | endStop | 0.00 | 0.00 | +0.00 |

## bench_advance

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| advance_normal | wAdvance | 55.65 | 42.13 | -13.52 |
| advance_normal | wLeadAdv | 71.90 | 56.28 | -15.62 |
| advance_normal | wStill | 0.65 | 0.68 | +0.03 |
| advance_normal | wPaused | 0.06 | 0.06 | +0.01 |
| advance_normal | wShots | 19.72 | 15.42 | -4.30 |
| advance_normal | wExposed | 0.22 | 0.23 | +0.00 |
| advance_normal | wExpStill | 0.16 | 0.16 | +0.00 |
| advance_normal | wIdle | 0.35 | 0.39 | +0.04 |
| advance_normal | wSlotGap | 7.35 | 7.20 | -0.15 |
| advance_normal | wSlotFar | 0.04 | 0.04 | -0.00 |
| advance_normal | wScreened | 0.60 | 0.58 | -0.02 |
| advance_normal | wReleases | 1.83 | 1.17 | -0.67 |
| advance_normal | wResumed | 1.17 | 1.00 | -0.17 |
| advance_normal | eShots | 7.50 | 6.82 | -0.68 |
| advance_normal | wCutStill | 4.00 | 4.17 | +0.17 |
| advance_normal | wStillTen | 4.00 | 4.17 | +0.17 |
| advance_normal | wTen | 6.00 | 6.00 | +0.00 |
| advance_normal | wTenS | 15.95 | 13.70 | -2.25 |
| advance_normal | wAfter | 109.78 | 119.05 | +9.27 |
| advance_limited | wAdvance | 55.08 | 43.82 | -11.27 |
| advance_limited | wLeadAdv | 77.22 | 60.20 | -17.02 |
| advance_limited | wStill | 0.67 | 0.67 | +0.01 |
| advance_limited | wPaused | 0.06 | 0.14 | +0.08 |
| advance_limited | wShots | 13.47 | 16.22 | +2.75 |
| advance_limited | wExposed | 0.13 | 0.22 | +0.09 |
| advance_limited | wExpStill | 0.10 | 0.16 | +0.06 |
| advance_limited | wIdle | 0.43 | 0.38 | -0.06 |
| advance_limited | wSlotGap | 8.08 | 9.45 | +1.37 |
| advance_limited | wSlotFar | 0.08 | 0.08 | -0.00 |
| advance_limited | wScreened | 0.71 | 0.62 | -0.09 |
| advance_limited | wReleases | 0.83 | 1.33 | +0.50 |
| advance_limited | wResumed | 0.33 | 1.17 | +0.83 |
| advance_limited | eShots | 3.83 | 8.60 | +4.77 |
| advance_normal_damage | wAdvance | 51.35 | 49.58 | -1.77 |
| advance_normal_damage | wLeadAdv | 69.08 | 51.08 | -18.00 |
| advance_normal_damage | wStill | 0.63 | 0.65 | +0.02 |
| advance_normal_damage | wPaused | 0.07 | 0.06 | -0.01 |
| advance_normal_damage | wShots | 18.28 | 19.47 | +1.18 |
| advance_normal_damage | wExposed | 0.23 | 0.19 | -0.04 |
| advance_normal_damage | wExpStill | 0.15 | 0.13 | -0.02 |
| advance_normal_damage | wIdle | 0.33 | 0.35 | +0.02 |
| advance_normal_damage | wSlotGap | 7.98 | 8.05 | +0.07 |
| advance_normal_damage | wSlotFar | 0.07 | 0.08 | +0.01 |
| advance_normal_damage | wScreened | 0.58 | 0.62 | +0.05 |
| advance_normal_damage | wReleases | 2.67 | 2.33 | -0.33 |
| advance_normal_damage | wResumed | 1.67 | 1.83 | +0.17 |
| advance_normal_damage | eShots | 8.88 | 6.73 | -2.15 |
| advance_normal_damage | wAlive | 5.17 | 5.33 | +0.17 |
| advance_normal_damage | eAlive | 3.00 | 3.00 | +0.00 |

## bench_attack

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| attack_red | wAdvance | 29.53 | 30.27 | +0.73 |
| attack_red | wAttack | 0.87 | 0.48 | -0.39 |
| attack_red | wExposed | 0.30 | 0.21 | -0.10 |
| attack_red | wAtkExpSt | 0.15 | 0.08 | -0.07 |
| attack_red | wIdle | 0.24 | 0.47 | +0.23 |
| attack_red | wCovMove | 0.61 | 0.31 | -0.30 |
| attack_red | wCovArr | 0.47 | 0.19 | -0.28 |
| attack_red | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red | wCovLost | 0.06 | 0.09 | +0.03 |
| attack_red | wDecPress | 3.47 | 3.75 | +0.28 |
| attack_red | wDecCover | 0.50 | 0.28 | -0.22 |
| attack_red | wNoCmd | 0.11 | 0.43 | +0.32 |
| attack_red | wIdleHold | 0.01 | 0.00 | -0.01 |
| attack_red | wAlert | 30.53 | 22.07 | -8.47 |
| attack_red | wSupHigh | 0.00 | 0.02 | +0.02 |
| attack_red | wLostShare | 0.10 | 0.27 (4/6) | +0.17 |
| attack_red | wLostSec | 1.07 | 1.30 | +0.23 |
| attack_red | wDragSec | 0.47 | 0.87 | +0.40 |
| attack_red | wShots | 19.90 | 14.80 | -5.10 |
| attack_red | eShots | 14.70 | 20.72 | +6.02 |
| attack_red_damage | wAdvance | 33.92 | 33.47 | -0.45 |
| attack_red_damage | wAttack | 0.78 | 0.77 | -0.01 |
| attack_red_damage | wExposed | 0.28 | 0.25 | -0.03 |
| attack_red_damage | wAtkExpSt | 0.11 | 0.12 | +0.01 |
| attack_red_damage | wIdle | 0.25 | 0.29 | +0.04 |
| attack_red_damage | wCovMove | 0.44 | 0.61 | +0.17 |
| attack_red_damage | wCovArr | 0.36 | 0.53 | +0.16 |
| attack_red_damage | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_damage | wCovLost | 0.06 | 0.09 | +0.03 |
| attack_red_damage | wDecPress | 3.70 | 2.70 | -1.00 |
| attack_red_damage | wDecCover | 0.36 | 0.42 | +0.06 |
| attack_red_damage | wNoCmd | 0.20 | 0.21 | +0.01 |
| attack_red_damage | wIdleHold | 0.01 | 0.01 | +0.00 |
| attack_red_damage | wAlert | 31.72 | 32.18 | +0.47 |
| attack_red_damage | wSupHigh | 0.00 | 0.00 | +0.00 |
| attack_red_damage | wLostShare | 0.12 | 0.12 | +0.00 |
| attack_red_damage | wLostSec | 1.00 | 0.95 | -0.05 |
| attack_red_damage | wDragSec | 0.77 | 0.13 | -0.63 |
| attack_red_damage | wShots | 18.90 | 18.28 | -0.62 |
| attack_red_damage | eShots | 15.25 | 11.05 | -4.20 |
| attack_red_damage | wAlive | 5.67 | 5.50 | -0.17 |
| attack_red_damage | eAlive | 3.00 | 2.50 | -0.50 |
| attack_red_heavy | wAdvance | 23.18 | 11.85 | -11.33 |
| attack_red_heavy | wAttack | 0.78 | 0.66 | -0.12 |
| attack_red_heavy | wExposed | 0.44 | 0.65 | +0.21 |
| attack_red_heavy | wAtkExpSt | 0.20 | 0.28 | +0.08 |
| attack_red_heavy | wIdle | 0.23 | 0.19 | -0.04 |
| attack_red_heavy | wCovMove | 0.94 | 0.61 | -0.33 |
| attack_red_heavy | wCovArr | 0.56 | 0.36 | -0.20 |
| attack_red_heavy | wCovRepl | 0.03 | 0.00 | -0.03 |
| attack_red_heavy | wCovLost | 0.22 | 0.09 | -0.14 |
| attack_red_heavy | wDecPress | 7.14 | 6.25 | -0.89 |
| attack_red_heavy | wDecCover | 0.67 | 0.22 | -0.45 |
| attack_red_heavy | wNoCmd | 0.17 | 0.27 | +0.11 |
| attack_red_heavy | wIdleHold | 0.02 | 0.02 | -0.01 |
| attack_red_heavy | wAlert | 42.18 | 46.80 | +4.62 |
| attack_red_heavy | wSupHigh | 0.08 | 0.15 | +0.08 |
| attack_red_heavy | wLostShare | 0.43 | 0.21 | -0.22 |
| attack_red_heavy | wLostSec | 3.70 | 1.65 | -2.05 |
| attack_red_heavy | wDragSec | 1.00 | 0.68 | -0.32 |
| attack_red_heavy | wShots | 22.18 | 18.10 | -4.08 |
| attack_red_heavy | eShots | 25.77 | 39.15 | +13.38 |
| attack_red_heavy | wAlive | 3.83 | 1.17 | -2.67 |
| attack_red_heavy | eAlive | 3.67 | 4.00 | +0.33 |
