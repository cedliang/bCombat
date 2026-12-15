# bCombat A/B benchmark

- Artifact manifest v1 · ab1-07fea47c2e41 · f50f70e95bb0b6139001854e4e9eb722327376f5c2d5430e651a012af82bd7d3
- **base**: `Git build` (7bde7bfdfd2d5e95b1862b217be6cb19ce0d8eed)
- **head**: `Git build` (91575ab67064155fbb65504af39040bf87a86842)
- Benchmarks: bench_advance, bench_attack. 3 repeat(s) and 5 container(s) per build, 307 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_advance

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| advance_normal | wAdvance | 48.93 | 46.32 | -2.62 |
| advance_normal | wLeadAdv | 65.87 | 63.68 | -2.18 |
| advance_normal | wStill | 0.65 | 0.66 | +0.01 |
| advance_normal | wPaused | 0.03 | 0.04 | +0.01 |
| advance_normal | wShots | 18.62 | 15.78 | -2.83 |
| advance_normal | wExposed | 0.18 | 0.24 | +0.07 |
| advance_normal | wExpStill | 0.11 | 0.17 | +0.06 |
| advance_normal | wIdle | 0.34 | 0.38 | +0.04 |
| advance_normal | wSlotGap | 8.55 | 7.42 | -1.13 |
| advance_normal | wSlotFar | 0.06 | 0.04 | -0.02 |
| advance_normal | wScreened | 0.63 | 0.55 | -0.08 |
| advance_normal | wReleases | 1.50 | 1.67 | +0.17 |
| advance_normal | wResumed | 1.00 | 1.00 | +0.00 |
| advance_normal | eShots | 5.27 | 7.37 | +2.10 |
| advance_normal | wCutStill | 4.50 | 3.67 | -0.83 |
| advance_normal | wStillTen | 4.50 | 3.67 | -0.83 |
| advance_normal | wTen | 6.00 | 6.00 | +0.00 |
| advance_normal | wTenS | 11.20 | 12.23 | +1.03 |
| advance_normal | wAfter | 105.25 | 99.27 | -5.98 |
| advance_limited | wAdvance | 44.38 | 47.70 | +3.32 |
| advance_limited | wLeadAdv | 53.80 | 66.98 | +13.18 |
| advance_limited | wStill | 0.70 | 0.66 | -0.04 |
| advance_limited | wPaused | 0.07 | 0.13 | +0.05 |
| advance_limited | wShots | 18.53 | 18.88 | +0.35 |
| advance_limited | wExposed | 0.18 | 0.22 | +0.04 |
| advance_limited | wExpStill | 0.13 | 0.15 | +0.02 |
| advance_limited | wIdle | 0.38 | 0.32 | -0.06 |
| advance_limited | wSlotGap | 7.22 | 8.52 | +1.30 |
| advance_limited | wSlotFar | 0.05 | 0.10 | +0.05 |
| advance_limited | wScreened | 0.64 | 0.57 | -0.07 |
| advance_limited | wReleases | 1.00 | 1.33 | +0.33 |
| advance_limited | wResumed | 0.67 | 1.00 | +0.33 |
| advance_limited | eShots | 4.82 | 5.78 | +0.97 |
| advance_normal_damage | wAdvance | 72.35 | 56.32 | -16.03 |
| advance_normal_damage | wLeadAdv | 106.52 | 66.95 | -39.57 |
| advance_normal_damage | wStill | 0.60 | 0.65 | +0.05 |
| advance_normal_damage | wPaused | 0.02 | 0.03 | +0.01 |
| advance_normal_damage | wShots | 16.50 | 19.15 | +2.65 |
| advance_normal_damage | wExposed | 0.16 | 0.18 | +0.01 |
| advance_normal_damage | wExpStill | 0.10 | 0.12 | +0.02 |
| advance_normal_damage | wIdle | 0.39 | 0.37 | -0.02 |
| advance_normal_damage | wSlotGap | 9.75 | 7.32 | -2.43 |
| advance_normal_damage | wSlotFar | 0.12 | 0.05 | -0.08 |
| advance_normal_damage | wScreened | 0.69 | 0.64 | -0.04 |
| advance_normal_damage | wReleases | 2.67 | 1.83 | -0.83 |
| advance_normal_damage | wResumed | 2.33 | 1.50 | -0.83 |
| advance_normal_damage | eShots | 7.72 | 5.12 | -2.60 |
| advance_normal_damage | wAlive | 5.00 | 5.83 | +0.83 |
| advance_normal_damage | eAlive | 2.67 | 2.67 | +0.00 |

## bench_attack

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| attack_red_damage | wAdvance | 25.37 | 26.03 | +0.67 |
| attack_red_damage | wAttack | 0.83 | 0.65 | -0.18 |
| attack_red_damage | wExposed | 0.32 | 0.28 | -0.03 |
| attack_red_damage | wAtkExpSt | 0.15 | 0.13 | -0.03 |
| attack_red_damage | wIdle | 0.23 | 0.35 | +0.12 |
| attack_red_damage | wCovMove | 0.81 | 0.58 | -0.22 |
| attack_red_damage | wCovArr | 0.58 | 0.28 | -0.30 |
| attack_red_damage | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_damage | wCovLost | 0.19 | 0.06 | -0.14 |
| attack_red_damage | wDecPress | 4.05 | 2.39 | -1.66 |
| attack_red_damage | wDecCover | 0.61 | 0.42 | -0.19 |
| attack_red_damage | wNoCmd | 0.15 | 0.26 | +0.11 |
| attack_red_damage | wIdleHold | 0.01 | 0.02 | +0.01 |
| attack_red_damage | wAlert | 29.78 | 27.10 | -2.68 |
| attack_red_damage | wSupHigh | 0.01 | 0.01 | +0.01 |
| attack_red_damage | wLostShare | 0.23 | 0.12 (4/6) | -0.10 |
| attack_red_damage | wLostSec | 3.22 | 0.62 | -2.60 |
| attack_red_damage | wDragSec | 1.83 | 0.33 | -1.50 |
| attack_red_damage | wShots | 16.82 | 16.20 | -0.62 |
| attack_red_damage | eShots | 18.30 | 16.10 | -2.20 |
| attack_red_damage | wAlive | 5.83 | 4.00 | -1.83 |
| attack_red_damage | eAlive | 3.17 | 3.33 | +0.17 |
| attack_red_heavy | wAdvance | 18.32 | 22.98 | +4.67 |
| attack_red_heavy | wAttack | 0.65 | 0.65 | +0.01 |
| attack_red_heavy | wExposed | 0.46 | 0.35 | -0.11 |
| attack_red_heavy | wAtkExpSt | 0.21 | 0.13 | -0.08 |
| attack_red_heavy | wIdle | 0.23 | 0.25 | +0.02 |
| attack_red_heavy | wCovMove | 0.58 | 0.86 | +0.28 |
| attack_red_heavy | wCovArr | 0.28 | 0.36 | +0.08 |
| attack_red_heavy | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_heavy | wCovLost | 0.11 | 0.39 | +0.28 |
| attack_red_heavy | wDecPress | 6.42 | 5.78 | -0.64 |
| attack_red_heavy | wDecCover | 0.45 | 0.56 | +0.11 |
| attack_red_heavy | wNoCmd | 0.32 | 0.32 | +0.00 |
| attack_red_heavy | wIdleHold | 0.01 | 0.02 | +0.01 |
| attack_red_heavy | wAlert | 46.17 | 38.70 | -7.47 |
| attack_red_heavy | wSupHigh | 0.09 | 0.02 | -0.07 |
| attack_red_heavy | wLostShare | 0.21 (5/6) | 0.45 | +0.24 |
| attack_red_heavy | wLostSec | 1.75 | 5.80 | +4.05 |
| attack_red_heavy | wDragSec | 0.30 | 1.22 | +0.92 |
| attack_red_heavy | wShots | 23.13 | 22.08 | -1.05 |
| attack_red_heavy | eShots | 35.37 | 24.22 | -11.15 |
| attack_red_heavy | wAlive | 2.50 | 4.50 | +2.00 |
| attack_red_heavy | eAlive | 3.67 | 3.83 | +0.17 |
