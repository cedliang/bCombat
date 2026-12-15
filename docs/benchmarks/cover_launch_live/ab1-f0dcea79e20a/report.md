# bCombat A/B benchmark

- Artifact manifest v1 · ab1-f0dcea79e20a · 2b02782e38eadaf0d39398b6f7768f943025f48d9e2ce53d2db474c366089e0b
- **base**: `Git build` (3ffd508d5472958ef3d60026beced0287fd9c0f5)
- **head**: `Git build` (80981489783ef70dcf991b51c2dc90b2c79fa459)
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
| brief_excluded | firstSight | 0.08 | 0.09 | +0.01 |
| brief_excluded | firstKnow | 0.76 (11/12) | 0.77 (11/12) | +0.01 |
| brief_excluded | firstAim | 0.92 (11/12) | 0.95 (11/12) | +0.03 |
| brief_excluded | firstAssign | 1.06 (2/12) | 0.93 (5/12) | -0.14 |
| brief_excluded | firstTask | na (0/12) | na (0/12) |  |
| brief_excluded | first | 0.99 (8/12) | 0.99 (6/12) | -0.00 |
| brief_excluded | againFrames | 24.00 | 24.00 | +0.00 |
| brief_excluded | againOpen | 0.07 | 0.07 | +0.00 |
| brief_excluded | againSight | 0.07 | 0.07 | +0.00 |
| brief_excluded | againKnow | 0.07 | 0.07 | +0.00 |
| brief_excluded | againAim | 0.26 | 0.24 (10/12) | -0.02 |
| brief_excluded | againAssign | 0.15 (11/12) | 0.07 (10/12) | -0.08 |
| brief_excluded | againTask | na (0/12) | na (0/12) |  |
| brief_excluded | again | 0.44 | 0.34 (10/12) | -0.10 |
| brief_excluded | chase | 0.00 | 0.00 | +0.00 |
| brief_excluded | displacement | 0.01 | 0.35 | +0.34 |
| brief_excluded | move | 0.00 | 0.00 | +0.00 |
| brief_excluded | early | 0.25 | 0.50 | +0.25 |
| brief_excluded | scans | 0.00 | 0.00 | +0.00 |
| brief_excluded | candidates | 0.00 | 0.00 | +0.00 |
| brief_excluded | scanMS | 0.00 | 0.00 | +0.00 |
| brief_excluded | boost | 0.00 | 0.00 | +0.00 |
| brief_excluded | radar | 0.00 | 0.00 | +0.00 |

## bench_cover_launch

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| launch_move | started | 0.00 | 1.00 | +1.00 |
| launch_move | delay | na (0/12) | 0.03 |  |
| launch_move | eastPeak | 0.00 | 6.40 | +6.40 |
| launch_move | finalEast | -24.54 | -4.35 | +20.19 |
| launch_move | physical | 1.00 | 0.50 | -0.50 |
| launch_stop | started | 0.00 | 1.00 | +1.00 |
| launch_stop | delay | na (0/12) | 0.04 |  |
| launch_stop | eastPeak | 0.00 | 13.00 | +13.00 |
| launch_stop | finalEast | -0.00 | 13.00 | +13.01 |
| launch_stop | physical | 1.00 | 0.00 | -1.00 |
| launch_clear | started | 1.00 | 1.00 | +0.00 |
| launch_clear | delay | 0.04 | 0.04 | -0.01 |
| launch_clear | eastPeak | 14.25 | 13.04 | -1.21 |
| launch_clear | finalEast | 14.25 | 13.04 | -1.21 |
| launch_clear | physical | 1.00 | 1.00 | +0.00 |

## bench_cover_route

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| turn_in_cover | editInPhase | 1.00 | 1.00 | +0.00 |
| turn_in_cover | turnSeconds | 8.32 | 8.63 | +0.32 |
| turn_in_cover | held | 1.00 | 1.00 | +0.00 |
| turn_in_cover | replayed | 0.00 | 0.00 | +0.00 |
| turn_in_cover | resumed | 1.00 | 1.00 | +0.00 |
| turn_in_cover | leaderGain | 98.79 | 91.36 | -7.43 |
| turn_in_cover | leastGain | 65.17 | 64.19 | -0.98 |
| turn_in_cover | maxGap | 34.57 | 28.53 | -6.04 |
| turn_in_cover | endStop | 0.00 | 0.00 | +0.00 |
| turn_after_cover | editInPhase | 1.00 | 1.00 | +0.00 |
| turn_after_cover | turnSeconds | 17.03 | 17.37 | +0.33 |
| turn_after_cover | held | 1.00 | 1.00 | +0.00 |
| turn_after_cover | replayed | 0.00 | 0.00 | +0.00 |
| turn_after_cover | resumed | 1.00 | 1.00 | +0.00 |
| turn_after_cover | leaderGain | 79.71 | 85.08 | +5.37 |
| turn_after_cover | leastGain | 55.04 | 54.08 | -0.96 |
| turn_after_cover | maxGap | 26.05 | 32.24 | +6.19 |
| turn_after_cover | endStop | 0.00 | 0.00 | +0.00 |

## bench_advance

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| advance_normal | wAdvance | 60.02 | 47.80 | -12.22 |
| advance_normal | wLeadAdv | 82.72 | 54.65 | -28.07 |
| advance_normal | wStill | 0.61 | 0.68 | +0.07 |
| advance_normal | wPaused | 0.02 | 0.04 | +0.01 |
| advance_normal | wShots | 13.88 | 16.98 | +3.10 |
| advance_normal | wExposed | 0.19 | 0.18 | -0.00 |
| advance_normal | wExpStill | 0.11 | 0.13 | +0.02 |
| advance_normal | wIdle | 0.40 | 0.40 | -0.00 |
| advance_normal | wSlotGap | 10.33 | 7.20 | -3.13 |
| advance_normal | wSlotFar | 0.13 | 0.03 | -0.10 |
| advance_normal | wScreened | 0.66 | 0.64 | -0.02 |
| advance_normal | wReleases | 1.67 | 1.50 | -0.17 |
| advance_normal | wResumed | 1.33 | 1.17 | -0.17 |
| advance_normal | eShots | 10.40 | 5.32 | -5.08 |
| advance_normal | wCutStill | 3.50 | 4.00 | +0.50 |
| advance_normal | wStillTen | 3.50 | 4.00 | +0.50 |
| advance_normal | wTen | 6.00 | 6.00 | +0.00 |
| advance_normal | wTenS | 9.97 | 13.35 | +3.38 |
| advance_normal | wAfter | 118.38 | 113.87 | -4.52 |
| advance_limited | wAdvance | 44.97 | 49.47 | +4.50 |
| advance_limited | wLeadAdv | 79.35 | 81.23 | +1.88 |
| advance_limited | wStill | 0.68 | 0.66 | -0.02 |
| advance_limited | wPaused | 0.09 | 0.09 | -0.01 |
| advance_limited | wShots | 14.75 | 15.27 | +0.52 |
| advance_limited | wExposed | 0.20 | 0.19 | -0.02 |
| advance_limited | wExpStill | 0.14 | 0.12 | -0.02 |
| advance_limited | wIdle | 0.42 | 0.39 | -0.03 |
| advance_limited | wSlotGap | 8.80 | 7.33 | -1.47 |
| advance_limited | wSlotFar | 0.07 | 0.07 | +0.00 |
| advance_limited | wScreened | 0.62 | 0.64 | +0.02 |
| advance_limited | wReleases | 1.33 | 1.33 | +0.00 |
| advance_limited | wResumed | 0.83 | 0.83 | +0.00 |
| advance_limited | eShots | 5.45 | 6.60 | +1.15 |
| advance_normal_damage | wAdvance | 49.08 | 57.47 | +8.38 |
| advance_normal_damage | wLeadAdv | 52.15 | 67.82 | +15.67 |
| advance_normal_damage | wStill | 0.67 | 0.64 | -0.03 |
| advance_normal_damage | wPaused | 0.06 | 0.04 | -0.02 |
| advance_normal_damage | wShots | 24.68 | 20.07 | -4.62 |
| advance_normal_damage | wExposed | 0.22 | 0.22 | +0.00 |
| advance_normal_damage | wExpStill | 0.16 | 0.15 | -0.01 |
| advance_normal_damage | wIdle | 0.34 | 0.35 | +0.02 |
| advance_normal_damage | wSlotGap | 6.80 | 8.05 | +1.25 |
| advance_normal_damage | wSlotFar | 0.04 | 0.07 | +0.03 |
| advance_normal_damage | wScreened | 0.57 | 0.58 | +0.01 |
| advance_normal_damage | wReleases | 2.17 | 2.67 | +0.50 |
| advance_normal_damage | wResumed | 1.50 | 2.00 | +0.50 |
| advance_normal_damage | eShots | 7.93 | 8.95 | +1.02 |
| advance_normal_damage | wAlive | 5.50 | 5.00 | -0.50 |
| advance_normal_damage | eAlive | 2.67 | 3.00 | +0.33 |

## bench_attack

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| attack_red | wAdvance | 24.72 | 29.07 | +4.35 |
| attack_red | wAttack | 0.71 | 0.88 | +0.17 |
| attack_red | wExposed | 0.32 | 0.34 | +0.02 |
| attack_red | wAtkExpSt | 0.16 | 0.19 | +0.03 |
| attack_red | wIdle | 0.35 | 0.24 | -0.11 |
| attack_red | wCovMove | 0.56 | 0.75 | +0.19 |
| attack_red | wCovArr | 0.45 | 0.61 | +0.16 |
| attack_red | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red | wCovLost | 0.06 | 0.09 | +0.03 |
| attack_red | wDecPress | 4.30 | 4.28 | -0.03 |
| attack_red | wDecCover | 0.53 | 0.47 | -0.06 |
| attack_red | wNoCmd | 0.27 | 0.11 | -0.16 |
| attack_red | wIdleHold | 0.01 | 0.02 | +0.00 |
| attack_red | wAlert | 28.23 | 32.47 | +4.23 |
| attack_red | wSupHigh | 0.00 | 0.00 | +0.00 |
| attack_red | wLostShare | 0.12 (5/6) | 0.17 | +0.05 |
| attack_red | wLostSec | 0.73 | 1.57 | +0.83 |
| attack_red | wDragSec | 0.37 | 1.30 | +0.93 |
| attack_red | wShots | 15.63 | 17.73 | +2.10 |
| attack_red | eShots | 16.88 | 15.57 | -1.32 |
| attack_red_damage | wAdvance | 30.63 | 38.40 | +7.77 |
| attack_red_damage | wAttack | 0.78 | 0.84 | +0.06 |
| attack_red_damage | wExposed | 0.36 | 0.24 | -0.12 |
| attack_red_damage | wAtkExpSt | 0.15 | 0.13 | -0.02 |
| attack_red_damage | wIdle | 0.22 | 0.24 | +0.02 |
| attack_red_damage | wCovMove | 0.75 | 0.67 | -0.08 |
| attack_red_damage | wCovArr | 0.42 | 0.55 | +0.14 |
| attack_red_damage | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_damage | wCovLost | 0.14 | 0.03 | -0.11 |
| attack_red_damage | wDecPress | 3.14 | 1.94 | -1.19 |
| attack_red_damage | wDecCover | 0.69 | 0.53 | -0.17 |
| attack_red_damage | wNoCmd | 0.19 | 0.15 | -0.05 |
| attack_red_damage | wIdleHold | 0.01 | 0.01 | +0.00 |
| attack_red_damage | wAlert | 34.78 | 33.47 | -1.32 |
| attack_red_damage | wSupHigh | 0.00 | 0.00 | -0.00 |
| attack_red_damage | wLostShare | 0.26 | 0.08 | -0.17 |
| attack_red_damage | wLostSec | 2.17 | 0.63 | -1.53 |
| attack_red_damage | wDragSec | 0.98 | 0.13 | -0.85 |
| attack_red_damage | wShots | 16.42 | 22.13 | +5.72 |
| attack_red_damage | eShots | 19.85 | 11.03 | -8.82 |
| attack_red_damage | wAlive | 4.33 | 5.17 | +0.83 |
| attack_red_damage | eAlive | 3.67 | 3.17 | -0.50 |
| attack_red_heavy | wAdvance | 14.23 | 17.42 | +3.18 |
| attack_red_heavy | wAttack | 0.61 | 0.66 | +0.05 |
| attack_red_heavy | wExposed | 0.47 | 0.62 | +0.15 |
| attack_red_heavy | wAtkExpSt | 0.20 | 0.27 | +0.07 |
| attack_red_heavy | wIdle | 0.24 | 0.21 | -0.04 |
| attack_red_heavy | wCovMove | 0.58 | 0.69 | +0.11 |
| attack_red_heavy | wCovArr | 0.36 | 0.47 | +0.11 |
| attack_red_heavy | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_heavy | wCovLost | 0.08 | 0.06 | -0.03 |
| attack_red_heavy | wDecPress | 6.42 | 8.11 | +1.70 |
| attack_red_heavy | wDecCover | 0.53 | 0.58 | +0.06 |
| attack_red_heavy | wNoCmd | 0.34 | 0.26 | -0.08 |
| attack_red_heavy | wIdleHold | 0.02 | 0.01 | -0.01 |
| attack_red_heavy | wAlert | 42.22 | 43.42 | +1.20 |
| attack_red_heavy | wSupHigh | 0.11 | 0.19 | +0.07 |
| attack_red_heavy | wLostShare | 0.15 | 0.10 (4/6) | -0.05 |
| attack_red_heavy | wLostSec | 1.47 | 0.88 | -0.58 |
| attack_red_heavy | wDragSec | 0.03 | 0.00 | -0.03 |
| attack_red_heavy | wShots | 26.53 | 20.98 | -5.55 |
| attack_red_heavy | eShots | 29.42 | 38.48 | +9.07 |
| attack_red_heavy | wAlive | 3.00 | 2.17 | -0.83 |
| attack_red_heavy | eAlive | 3.67 | 4.00 | +0.33 |
