# bCombat A/B benchmark

- Artifact manifest v1 · ab1-f9f4bf316838 · bb93c56e98e831bf72b1d6eeebda68d8daae579135c9c97fc7a509e36fb59461
- **base**: `Git build` (91575ab67064155fbb65504af39040bf87a86842)
- **head**: `Git build` (7bde7bfdfd2d5e95b1862b217be6cb19ce0d8eed)
- Benchmarks: bench_advance, bench_attack. 3 repeat(s) and 5 container(s) per build, 307 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_advance

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| advance_normal | wAdvance | 46.13 | 46.93 | +0.80 |
| advance_normal | wLeadAdv | 57.32 | 59.63 | +2.32 |
| advance_normal | wStill | 0.66 | 0.68 | +0.02 |
| advance_normal | wPaused | 0.05 | 0.05 | -0.01 |
| advance_normal | wShots | 17.88 | 20.12 | +2.23 |
| advance_normal | wExposed | 0.20 | 0.22 | +0.02 |
| advance_normal | wExpStill | 0.15 | 0.15 | +0.00 |
| advance_normal | wIdle | 0.35 | 0.35 | +0.00 |
| advance_normal | wSlotGap | 7.72 | 7.73 | +0.02 |
| advance_normal | wSlotFar | 0.05 | 0.06 | +0.01 |
| advance_normal | wScreened | 0.61 | 0.58 | -0.03 |
| advance_normal | wReleases | 2.17 | 2.50 | +0.33 |
| advance_normal | wResumed | 1.33 | 1.33 | +0.00 |
| advance_normal | eShots | 5.88 | 5.30 | -0.58 |
| advance_normal | wCutStill | 3.50 | 3.67 | +0.17 |
| advance_normal | wStillTen | 3.50 | 3.67 | +0.17 |
| advance_normal | wTen | 6.00 | 6.00 | +0.00 |
| advance_normal | wTenS | 12.83 | 16.42 | +3.58 |
| advance_normal | wAfter | 122.02 | 82.90 | -39.12 |
| advance_limited | wAdvance | 44.38 | 47.27 | +2.88 |
| advance_limited | wLeadAdv | 59.42 | 58.45 | -0.97 |
| advance_limited | wStill | 0.67 | 0.68 | +0.00 |
| advance_limited | wPaused | 0.12 | 0.07 | -0.05 |
| advance_limited | wShots | 18.32 | 19.22 | +0.90 |
| advance_limited | wExposed | 0.23 | 0.20 | -0.03 |
| advance_limited | wExpStill | 0.17 | 0.15 | -0.02 |
| advance_limited | wIdle | 0.33 | 0.35 | +0.02 |
| advance_limited | wSlotGap | 7.12 | 8.05 | +0.93 |
| advance_limited | wSlotFar | 0.03 | 0.07 | +0.04 |
| advance_limited | wScreened | 0.57 | 0.61 | +0.04 |
| advance_limited | wReleases | 1.67 | 1.50 | -0.17 |
| advance_limited | wResumed | 1.33 | 1.33 | +0.00 |
| advance_limited | eShots | 7.77 | 4.88 | -2.88 |
| advance_normal_damage | wAdvance | 44.30 | 46.52 | +2.22 |
| advance_normal_damage | wLeadAdv | 49.35 | 58.33 | +8.98 |
| advance_normal_damage | wStill | 0.69 | 0.69 | -0.00 |
| advance_normal_damage | wPaused | 0.04 | 0.05 | +0.01 |
| advance_normal_damage | wShots | 22.75 | 20.32 | -2.43 |
| advance_normal_damage | wExposed | 0.23 | 0.24 | +0.01 |
| advance_normal_damage | wExpStill | 0.17 | 0.17 | +0.00 |
| advance_normal_damage | wIdle | 0.35 | 0.35 | +0.01 |
| advance_normal_damage | wSlotGap | 6.67 | 7.83 | +1.17 |
| advance_normal_damage | wSlotFar | 0.02 | 0.06 | +0.04 |
| advance_normal_damage | wScreened | 0.58 | 0.57 | -0.01 |
| advance_normal_damage | wReleases | 1.67 | 2.00 | +0.33 |
| advance_normal_damage | wResumed | 1.50 | 1.50 | +0.00 |
| advance_normal_damage | eShots | 7.33 | 7.95 | +0.62 |
| advance_normal_damage | wAlive | 5.33 | 5.17 | -0.17 |
| advance_normal_damage | eAlive | 3.00 | 2.83 | -0.17 |

## bench_attack

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| attack_red_damage | wAdvance | 16.67 | 24.02 | +7.35 |
| attack_red_damage | wAttack | 0.75 | 0.72 | -0.03 |
| attack_red_damage | wExposed | 0.42 | 0.36 | -0.06 |
| attack_red_damage | wAtkExpSt | 0.18 | 0.15 | -0.03 |
| attack_red_damage | wIdle | 0.26 | 0.24 | -0.02 |
| attack_red_damage | wCovMove | 0.83 | 0.83 | +0.00 |
| attack_red_damage | wCovArr | 0.50 | 0.56 | +0.06 |
| attack_red_damage | wCovRepl | 0.00 | 0.03 | +0.03 |
| attack_red_damage | wCovLost | 0.17 | 0.17 | -0.00 |
| attack_red_damage | wDecPress | 4.55 | 3.97 | -0.58 |
| attack_red_damage | wDecCover | 0.72 | 0.69 | -0.03 |
| attack_red_damage | wNoCmd | 0.23 | 0.19 | -0.04 |
| attack_red_damage | wIdleHold | 0.01 | 0.01 | +0.01 |
| attack_red_damage | wAlert | 32.35 | 31.97 | -0.38 |
| attack_red_damage | wSupHigh | 0.03 | 0.00 | -0.03 |
| attack_red_damage | wLostShare | 0.23 | 0.31 | +0.08 |
| attack_red_damage | wLostSec | 2.28 | 2.93 | +0.65 |
| attack_red_damage | wDragSec | 0.63 | 1.02 | +0.38 |
| attack_red_damage | wShots | 13.68 | 16.78 | +3.10 |
| attack_red_damage | eShots | 22.50 | 18.00 | -4.50 |
| attack_red_damage | wAlive | 4.17 | 5.33 | +1.17 |
| attack_red_damage | eAlive | 3.83 | 3.33 | -0.50 |
| attack_red_heavy | wAdvance | 18.68 | 15.87 | -2.82 |
| attack_red_heavy | wAttack | 0.60 | 0.64 | +0.04 |
| attack_red_heavy | wExposed | 0.47 | 0.54 | +0.06 |
| attack_red_heavy | wAtkExpSt | 0.18 | 0.21 | +0.03 |
| attack_red_heavy | wIdle | 0.21 | 0.22 | +0.01 |
| attack_red_heavy | wCovMove | 0.69 | 0.69 | +0.00 |
| attack_red_heavy | wCovArr | 0.39 | 0.33 | -0.06 |
| attack_red_heavy | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_heavy | wCovLost | 0.06 | 0.14 | +0.08 |
| attack_red_heavy | wDecPress | 7.20 | 7.58 | +0.39 |
| attack_red_heavy | wDecCover | 0.36 | 0.53 | +0.17 |
| attack_red_heavy | wNoCmd | 0.33 | 0.32 | -0.01 |
| attack_red_heavy | wIdleHold | 0.03 | 0.01 | -0.01 |
| attack_red_heavy | wAlert | 42.32 | 46.73 | +4.42 |
| attack_red_heavy | wSupHigh | 0.07 | 0.11 | +0.05 |
| attack_red_heavy | wLostShare | 0.14 | 0.33 | +0.19 |
| attack_red_heavy | wLostSec | 0.83 | 2.40 | +1.57 |
| attack_red_heavy | wDragSec | 0.33 | 0.35 | +0.02 |
| attack_red_heavy | wShots | 23.83 | 18.38 | -5.45 |
| attack_red_heavy | eShots | 28.62 | 36.08 | +7.47 |
| attack_red_heavy | wAlive | 2.67 | 2.50 | -0.17 |
| attack_red_heavy | eAlive | 3.50 | 3.83 | +0.33 |
