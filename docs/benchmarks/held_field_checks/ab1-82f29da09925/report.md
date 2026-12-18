# bCombat A/B benchmark

- Artifact manifest v1 · ab1-82f29da09925 · 3d80675f1b8f9388e4e3d39bd460125879e164ad20e87d2e380da72cabc32aeb
- **base**: `Git build` (4a6fe4336d0e0695b73343c70dcf0ae17a2f56c3)
- **head**: `Git build` (99b8986e6f0a13053a3ab3ccd5fb672a1ec884b2)
- Benchmarks: bench_lull, bench_advance, bench_attack. 3 repeat(s) and 9 container(s) per build, 215 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_lull

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| teams_200m_yellow | wIdle | 0.43 | 0.49 | +0.06 |
| teams_200m_yellow | wMaxIdleS | 20.57 | 27.62 | +7.05 |
| teams_200m_yellow | wShots | 31.37 | 28.50 | -2.87 |
| teams_200m_yellow | wExposed | 0.56 | 0.58 | +0.02 |
| teams_200m_yellow | wFirstShot | 6.48 | 8.80 | +2.32 |
| teams_200m_yellow | wIniFire | 0.21 | 0.21 | +0.00 |
| teams_200m_yellow | wIniSupp | 0.00 | 0.04 | +0.04 |
| teams_200m_yellow | wIniShift | 0.04 | 0.17 | +0.12 |
| teams_200m_yellow | wIniHand | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | wIniNone | 0.50 | 0.00 | -0.50 |
| teams_200m_yellow | wIniExposed | 0.04 | 0.07 | +0.02 |
| teams_200m_yellow | wSmoke | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | wAway | 3.00 | 3.00 | +0.00 |
| teams_200m_yellow | wOrders | 0.33 | 0.00 | -0.33 |
| teams_200m_yellow | wGoals | 0.33 | 0.00 | -0.33 |
| teams_200m_yellow | wRepeat | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | wliving | 360.63 | 360.63 | +0.00 |
| teams_200m_yellow | wepisodes | 27.50 | 23.67 | -3.83 |
| teams_200m_yellow | wcalls | 22.67 | 12.50 | -10.17 |
| teams_200m_yellow | wrequests | 0.33 | 0.00 | -0.33 |
| teams_200m_yellow | wprogress | 0.33 | 0.00 | -0.33 |
| teams_200m_yellow | wvisit | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | wscouts | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | wexpiry | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | whands | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | wactive | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | wdepart | 3.00 | 3.00 | +0.00 |
| teams_200m_yellow | wback | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | wwalkBack | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | wforms | 9.17 | 6.67 | -2.50 |
| teams_200m_yellow | wtracked | 3.00 | 3.00 | +0.00 |
| teams_200m_yellow | wunitM | 7.98 | 6.45 | -1.53 |
| teams_200m_yellow | wleadM | 6.33 | 4.38 | -1.95 |
| teams_200m_yellow | wslotM | 12.20 | 9.67 | -2.53 |
| teams_200m_yellow | eIdle | 0.43 | 0.49 | +0.05 |
| teams_200m_yellow | eMaxIdleS | 18.45 | 27.82 | +9.37 |
| teams_200m_yellow | eShots | 36.05 | 23.77 | -12.28 |
| teams_200m_yellow | eExposed | 0.54 | 0.50 | -0.04 |
| teams_200m_yellow | eFirstShot | 12.13 | 9.55 | -2.58 |
| teams_200m_yellow | eIniFire | 0.25 | 0.21 | -0.04 |
| teams_200m_yellow | eIniSupp | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | eIniShift | 0.54 | 0.29 | -0.25 |
| teams_200m_yellow | eIniHand | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | eIniNone | 0.21 | 0.17 | -0.04 |
| teams_200m_yellow | eIniExposed | 0.02 | 0.01 | -0.01 |
| teams_200m_yellow | eSmoke | 0.04 | 0.04 | +0.00 |
| teams_200m_yellow | eAway | 3.00 | 3.00 | +0.00 |
| teams_200m_yellow | eOrders | 0.00 | 0.33 | +0.33 |
| teams_200m_yellow | eGoals | 0.00 | 0.33 | +0.33 |
| teams_200m_yellow | eRepeat | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | eliving | 360.63 | 360.63 | +0.00 |
| teams_200m_yellow | eepisodes | 30.33 | 23.50 | -6.83 |
| teams_200m_yellow | ecalls | 38.00 | 24.83 | -13.17 |
| teams_200m_yellow | erequests | 0.00 | 0.33 | +0.33 |
| teams_200m_yellow | eprogress | 0.00 | 0.33 | +0.33 |
| teams_200m_yellow | evisit | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | escouts | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | eexpiry | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | ehands | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | eactive | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | edepart | 3.33 | 3.17 | -0.17 |
| teams_200m_yellow | eback | 0.33 | 0.17 | -0.17 |
| teams_200m_yellow | ewalkBack | 0.17 | 0.17 | +0.00 |
| teams_200m_yellow | eforms | 12.83 | 11.17 | -1.67 |
| teams_200m_yellow | etracked | 3.00 | 3.00 | +0.00 |
| teams_200m_yellow | eunitM | 8.67 | 9.88 | +1.22 |
| teams_200m_yellow | eleadM | 6.30 | 4.32 | -1.98 |
| teams_200m_yellow | eslotM | 11.75 | 8.47 | -3.28 |
| vanilla_180m_damage | wIdle | 0.58 | 0.62 | +0.04 |
| vanilla_180m_damage | wMaxIdleS | 27.20 | 37.57 | +10.37 |
| vanilla_180m_damage | wShots | 19.00 | 24.55 | +5.55 |
| vanilla_180m_damage | wExposed | 0.40 | 0.30 | -0.10 |
| vanilla_180m_damage | wFirstShot | 10.95 | 8.10 | -2.85 |
| vanilla_180m_damage | wIniFire | 0.12 | 0.04 | -0.08 |
| vanilla_180m_damage | wIniSupp | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wIniShift | 0.00 | 0.29 | +0.29 |
| vanilla_180m_damage | wIniHand | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wIniNone | 0.58 | 0.17 | -0.42 |
| vanilla_180m_damage | wIniExposed | 0.02 | 0.02 | -0.00 |
| vanilla_180m_damage | wSmoke | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wAway | 1.83 | 2.17 | +0.33 |
| vanilla_180m_damage | wOrders | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wGoals | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wRepeat | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wliving | 371.73 | 411.38 | +39.65 |
| vanilla_180m_damage | wepisodes | 18.83 | 14.00 | -4.83 |
| vanilla_180m_damage | wcalls | 35.00 | 48.67 | +13.67 |
| vanilla_180m_damage | wrequests | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wprogress | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wvisit | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wscouts | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wexpiry | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | whands | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wactive | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wdepart | 3.17 | 3.17 | +0.00 |
| vanilla_180m_damage | wback | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wwalkBack | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wforms | 9.00 | 12.00 | +3.00 |
| vanilla_180m_damage | wtracked | 1.83 | 2.17 | +0.33 |
| vanilla_180m_damage | wunitM | 11.85 | 18.52 | +6.67 |
| vanilla_180m_damage | wleadM | 4.03 | 4.48 | +0.45 |
| vanilla_180m_damage | wslotM | 13.48 | 18.45 | +4.97 |
| vanilla_180m_damage | wAlive | 2.83 | 3.17 | +0.33 |
| vanilla_180m_damage | eIdle | 0.60 | 0.70 | +0.10 |
| vanilla_180m_damage | eMaxIdleS | 39.77 | 36.90 | -2.87 |
| vanilla_180m_damage | eShots | 40.63 | 26.62 | -14.02 |
| vanilla_180m_damage | eExposed | 0.45 | 0.41 | -0.04 |
| vanilla_180m_damage | eFirstShot | 13.23 | 10.92 | -2.32 |
| vanilla_180m_damage | eIniFire | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eIniSupp | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eIniShift | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eIniHand | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eIniNone | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eIniExposed | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eSmoke | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eAway | 1.50 | 0.50 | -1.00 |
| vanilla_180m_damage | eOrders | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eGoals | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eRepeat | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eliving | 378.75 | 272.00 | -106.75 |
| vanilla_180m_damage | eepisodes | 25.50 | 11.67 | -13.83 |
| vanilla_180m_damage | ecalls | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | erequests | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eprogress | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | evisit | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | escouts | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eexpiry | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | ehands | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eactive | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | edepart | 4.00 | 3.83 | -0.17 |
| vanilla_180m_damage | eback | 1.17 | 0.83 | -0.33 |
| vanilla_180m_damage | ewalkBack | 0.50 | 0.50 | +0.00 |
| vanilla_180m_damage | eforms | 8.50 | 4.00 | -4.50 |
| vanilla_180m_damage | etracked | 1.67 | 0.50 | -1.17 |
| vanilla_180m_damage | eunitM | 17.50 (5/6) | 10.77 (3/6) | -6.73 |
| vanilla_180m_damage | eleadM | 0.20 (5/6) | 0.20 (3/6) | +0.00 |
| vanilla_180m_damage | eslotM | 14.52 (5/6) | 15.73 (3/6) | +1.21 |
| vanilla_180m_damage | eAlive | 2.67 | 1.50 | -1.17 |

## bench_advance

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| advance_limited | wAdvance | 45.80 | 54.00 | +8.20 |
| advance_limited | wLeadAdv | 59.48 | 75.20 | +15.72 |
| advance_limited | wStill | 0.68 | 0.66 | -0.02 |
| advance_limited | wPaused | 0.12 | 0.07 | -0.05 |
| advance_limited | wShots | 16.78 | 13.82 | -2.97 |
| advance_limited | wExposed | 0.25 | 0.16 | -0.09 |
| advance_limited | wExpStill | 0.19 | 0.11 | -0.07 |
| advance_limited | wIdle | 0.36 | 0.40 | +0.03 |
| advance_limited | wSlotGap | 7.72 | 8.55 | +0.83 |
| advance_limited | wSlotFar | 0.05 | 0.07 | +0.02 |
| advance_limited | wScreened | 0.55 | 0.69 | +0.13 |
| advance_limited | wReleases | 1.67 | 1.50 | -0.17 |
| advance_limited | wResumed | 0.83 | 1.17 | +0.33 |
| advance_limited | eShots | 7.83 | 4.67 | -3.17 |

## bench_attack

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| attack_red | wAdvance | 26.70 | 34.13 | +7.43 |
| attack_red | wAttack | 0.86 | 0.79 | -0.08 |
| attack_red | wExposed | 0.35 | 0.33 | -0.03 |
| attack_red | wAtkExpSt | 0.17 | 0.15 | -0.02 |
| attack_red | wIdle | 0.27 | 0.26 | -0.00 |
| attack_red | wCovMove | 0.75 | 0.78 | +0.03 |
| attack_red | wCovArr | 0.61 | 0.53 | -0.08 |
| attack_red | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red | wCovLost | 0.06 | 0.17 | +0.11 |
| attack_red | wDecPress | 4.78 | 3.86 | -0.92 |
| attack_red | wDecCover | 0.56 | 0.64 | +0.08 |
| attack_red | wNoCmd | 0.12 | 0.19 | +0.06 |
| attack_red | wIdleHold | 0.02 | 0.02 | -0.00 |
| attack_red | wAlert | 35.48 | 31.30 | -4.18 |
| attack_red | wSupHigh | 0.00 | 0.00 | +0.00 |
| attack_red | wLostShare | 0.08 | 0.26 (5/6) | +0.18 |
| attack_red | wLostSec | 0.70 | 2.67 | +1.97 |
| attack_red | wDragSec | 0.45 | 0.45 | +0.00 |
| attack_red | wShots | 16.07 | 18.30 | +2.23 |
| attack_red | eShots | 19.42 | 17.00 | -2.42 |
| attack_red_damage | wAdvance | 14.62 | 12.43 | -2.18 |
| attack_red_damage | wAttack | 0.43 | 0.65 | +0.22 |
| attack_red_damage | wExposed | 0.17 | 0.31 | +0.14 |
| attack_red_damage | wAtkExpSt | 0.08 | 0.14 | +0.06 |
| attack_red_damage | wIdle | 0.56 | 0.41 | -0.15 |
| attack_red_damage | wCovMove | 0.33 | 0.47 | +0.14 |
| attack_red_damage | wCovArr | 0.17 | 0.33 | +0.17 |
| attack_red_damage | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_damage | wCovLost | 0.06 | 0.08 | +0.03 |
| attack_red_damage | wDecPress | 2.00 | 3.58 | +1.58 |
| attack_red_damage | wDecCover | 0.19 | 0.36 | +0.17 |
| attack_red_damage | wNoCmd | 0.51 | 0.32 | -0.18 |
| attack_red_damage | wIdleHold | 0.01 | 0.03 | +0.03 |
| attack_red_damage | wAlert | 17.40 | 24.90 | +7.50 |
| attack_red_damage | wSupHigh | 0.00 | 0.00 | +0.00 |
| attack_red_damage | wLostShare | 0.17 (4/6) | 0.15 (5/6) | -0.02 |
| attack_red_damage | wLostSec | 0.88 | 1.60 | +0.72 |
| attack_red_damage | wDragSec | 0.35 | 1.23 | +0.88 |
| attack_red_damage | wShots | 10.00 | 12.92 | +2.92 |
| attack_red_damage | eShots | 12.25 | 17.75 | +5.50 |
| attack_red_damage | wAlive | 5.17 | 5.50 | +0.33 |
| attack_red_damage | eAlive | 4.00 | 3.67 | -0.33 |
| attack_red_heavy | wAdvance | 10.32 | 17.50 | +7.18 |
| attack_red_heavy | wAttack | 0.59 | 0.72 | +0.14 |
| attack_red_heavy | wExposed | 0.52 | 0.51 | -0.00 |
| attack_red_heavy | wAtkExpSt | 0.16 | 0.25 | +0.09 |
| attack_red_heavy | wIdle | 0.27 | 0.24 | -0.04 |
| attack_red_heavy | wCovMove | 0.59 | 0.58 | -0.00 |
| attack_red_heavy | wCovArr | 0.28 | 0.22 | -0.05 |
| attack_red_heavy | wCovRepl | 0.00 | 0.03 | +0.03 |
| attack_red_heavy | wCovLost | 0.11 | 0.22 | +0.11 |
| attack_red_heavy | wDecPress | 7.44 | 7.70 | +0.25 |
| attack_red_heavy | wDecCover | 0.34 | 0.58 | +0.25 |
| attack_red_heavy | wNoCmd | 0.36 | 0.26 | -0.10 |
| attack_red_heavy | wIdleHold | 0.02 | 0.01 | -0.00 |
| attack_red_heavy | wAlert | 44.48 | 42.20 | -2.28 |
| attack_red_heavy | wSupHigh | 0.18 | 0.12 | -0.06 |
| attack_red_heavy | wLostShare | 0.37 (5/6) | 0.48 (5/6) | +0.11 |
| attack_red_heavy | wLostSec | 2.00 | 3.00 | +1.00 |
| attack_red_heavy | wDragSec | 0.45 | 1.03 | +0.58 |
| attack_red_heavy | wShots | 19.03 | 20.78 | +1.75 |
| attack_red_heavy | eShots | 34.83 | 28.00 | -6.83 |
| attack_red_heavy | wAlive | 2.67 | 3.83 | +1.17 |
| attack_red_heavy | eAlive | 3.50 | 3.67 | +0.17 |
