# bCombat A/B benchmark

- Artifact manifest v1 · ab1-d526cd00ab8c · 7e36681b83afd80959b6cadc3371d3b3ba438ff4fabda7d1c09a0d5a57eeae6b
- **base**: `Git build` (7bde7bfdfd2d5e95b1862b217be6cb19ce0d8eed)
- **head**: `Git build` (7bde7bfdfd2d5e95b1862b217be6cb19ce0d8eed)
- Benchmarks: bench_advance, bench_attack. 3 repeat(s) and 5 container(s) per build, 307 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_advance

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| advance_normal | wAdvance | 44.17 | 49.75 | +5.58 |
| advance_normal | wLeadAdv | 58.37 | 68.77 | +10.40 |
| advance_normal | wStill | 0.66 | 0.63 | -0.04 |
| advance_normal | wPaused | 0.06 | 0.04 | -0.02 |
| advance_normal | wShots | 15.37 | 17.00 | +1.63 |
| advance_normal | wExposed | 0.23 | 0.22 | -0.01 |
| advance_normal | wExpStill | 0.15 | 0.15 | -0.01 |
| advance_normal | wIdle | 0.39 | 0.34 | -0.04 |
| advance_normal | wSlotGap | 7.92 | 8.68 | +0.77 |
| advance_normal | wSlotFar | 0.05 | 0.07 | +0.02 |
| advance_normal | wScreened | 0.59 | 0.58 | -0.01 |
| advance_normal | wReleases | 1.33 | 2.17 | +0.83 |
| advance_normal | wResumed | 1.17 | 1.83 | +0.67 |
| advance_normal | eShots | 7.93 | 6.73 | -1.20 |
| advance_normal | wCutStill | 4.50 | 4.17 | -0.33 |
| advance_normal | wStillTen | 4.50 | 4.17 | -0.33 |
| advance_normal | wTen | 6.00 | 6.00 | +0.00 |
| advance_normal | wTenS | 12.40 | 12.02 | -0.38 |
| advance_normal | wAfter | 118.37 | 113.23 | -5.13 |
| advance_limited | wAdvance | 49.70 | 52.63 | +2.93 |
| advance_limited | wLeadAdv | 71.87 | 73.93 | +2.07 |
| advance_limited | wStill | 0.67 | 0.64 | -0.03 |
| advance_limited | wPaused | 0.08 | 0.08 | -0.00 |
| advance_limited | wShots | 14.38 | 14.65 | +0.27 |
| advance_limited | wExposed | 0.16 | 0.20 | +0.04 |
| advance_limited | wExpStill | 0.12 | 0.12 | +0.01 |
| advance_limited | wIdle | 0.42 | 0.38 | -0.04 |
| advance_limited | wSlotGap | 8.93 | 9.58 | +0.65 |
| advance_limited | wSlotFar | 0.07 | 0.08 | +0.01 |
| advance_limited | wScreened | 0.67 | 0.64 | -0.04 |
| advance_limited | wReleases | 1.67 | 1.33 | -0.33 |
| advance_limited | wResumed | 1.50 | 1.17 | -0.33 |
| advance_limited | eShots | 4.57 | 10.72 | +6.15 |
| advance_normal_damage | wAdvance | 51.25 | 60.08 | +8.83 |
| advance_normal_damage | wLeadAdv | 59.98 | 75.28 | +15.30 |
| advance_normal_damage | wStill | 0.67 | 0.65 | -0.02 |
| advance_normal_damage | wPaused | 0.04 | 0.05 | +0.01 |
| advance_normal_damage | wShots | 19.05 | 20.10 | +1.05 |
| advance_normal_damage | wExposed | 0.21 | 0.19 | -0.03 |
| advance_normal_damage | wExpStill | 0.15 | 0.12 | -0.03 |
| advance_normal_damage | wIdle | 0.37 | 0.36 | -0.01 |
| advance_normal_damage | wSlotGap | 8.13 | 7.60 | -0.53 |
| advance_normal_damage | wSlotFar | 0.06 | 0.06 | +0.01 |
| advance_normal_damage | wScreened | 0.60 | 0.64 | +0.04 |
| advance_normal_damage | wReleases | 2.00 | 2.83 | +0.83 |
| advance_normal_damage | wResumed | 1.50 | 1.33 | -0.17 |
| advance_normal_damage | eShots | 7.88 | 6.53 | -1.35 |
| advance_normal_damage | wAlive | 5.17 | 5.17 | +0.00 |
| advance_normal_damage | eAlive | 3.00 | 3.00 | +0.00 |

## bench_attack

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| attack_red_damage | wAdvance | 18.20 | 26.62 | +8.42 |
| attack_red_damage | wAttack | 0.79 | 0.66 | -0.13 |
| attack_red_damage | wExposed | 0.35 | 0.32 | -0.03 |
| attack_red_damage | wAtkExpSt | 0.15 | 0.12 | -0.03 |
| attack_red_damage | wIdle | 0.23 | 0.32 | +0.09 |
| attack_red_damage | wCovMove | 0.64 | 0.56 | -0.08 |
| attack_red_damage | wCovArr | 0.36 | 0.42 | +0.06 |
| attack_red_damage | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_damage | wCovLost | 0.09 | 0.06 | -0.03 |
| attack_red_damage | wDecPress | 2.97 | 4.28 | +1.31 |
| attack_red_damage | wDecCover | 0.47 | 0.45 | -0.03 |
| attack_red_damage | wNoCmd | 0.20 | 0.26 | +0.06 |
| attack_red_damage | wIdleHold | 0.01 | 0.02 | +0.02 |
| attack_red_damage | wAlert | 35.08 | 29.50 | -5.58 |
| attack_red_damage | wSupHigh | 0.01 | 0.00 | -0.01 |
| attack_red_damage | wLostShare | 0.29 (5/6) | 0.15 (5/6) | -0.14 |
| attack_red_damage | wLostSec | 1.97 | 0.83 | -1.13 |
| attack_red_damage | wDragSec | 0.87 | 0.42 | -0.45 |
| attack_red_damage | wShots | 14.80 | 13.48 | -1.32 |
| attack_red_damage | eShots | 16.87 | 17.08 | +0.22 |
| attack_red_damage | wAlive | 4.83 | 4.67 | -0.17 |
| attack_red_damage | eAlive | 3.50 | 3.50 | +0.00 |
| attack_red_heavy | wAdvance | 16.87 | 25.22 | +8.35 |
| attack_red_heavy | wAttack | 0.66 | 0.60 | -0.05 |
| attack_red_heavy | wExposed | 0.47 | 0.38 | -0.09 |
| attack_red_heavy | wAtkExpSt | 0.18 | 0.12 | -0.05 |
| attack_red_heavy | wIdle | 0.20 | 0.22 | +0.02 |
| attack_red_heavy | wCovMove | 1.00 | 0.78 | -0.22 |
| attack_red_heavy | wCovArr | 0.53 | 0.42 | -0.11 |
| attack_red_heavy | wCovRepl | 0.00 | 0.03 | +0.03 |
| attack_red_heavy | wCovLost | 0.25 | 0.20 | -0.05 |
| attack_red_heavy | wDecPress | 6.14 | 6.06 | -0.08 |
| attack_red_heavy | wDecCover | 0.72 | 0.42 | -0.30 |
| attack_red_heavy | wNoCmd | 0.29 | 0.32 | +0.03 |
| attack_red_heavy | wIdleHold | 0.02 | 0.00 | -0.01 |
| attack_red_heavy | wAlert | 44.10 | 42.22 | -1.88 |
| attack_red_heavy | wSupHigh | 0.07 | 0.05 | -0.02 |
| attack_red_heavy | wLostShare | 0.34 | 0.34 | +0.00 |
| attack_red_heavy | wLostSec | 4.72 | 2.65 | -2.07 |
| attack_red_heavy | wDragSec | 0.60 | 0.93 | +0.33 |
| attack_red_heavy | wShots | 21.37 | 24.93 | +3.57 |
| attack_red_heavy | eShots | 32.73 | 25.82 | -6.92 |
| attack_red_heavy | wAlive | 3.00 | 4.67 | +1.67 |
| attack_red_heavy | eAlive | 4.00 | 2.50 | -1.50 |
