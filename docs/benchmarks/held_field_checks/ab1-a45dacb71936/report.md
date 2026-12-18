# bCombat A/B benchmark

- Artifact manifest v1 · ab1-a45dacb71936 · 266e0e730b283687ceb676040757409a7c43e25d66efd5579f0ef4f0a6c43aa4
- **base**: `Git build` (4a6fe4336d0e0695b73343c70dcf0ae17a2f56c3)
- **head**: `Git build` (4a6fe4336d0e0695b73343c70dcf0ae17a2f56c3)
- Benchmarks: bench_lull, bench_advance, bench_attack. 3 repeat(s) and 9 container(s) per build, 221 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_lull

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| teams_200m_yellow | wIdle | 0.43 | 0.46 | +0.03 |
| teams_200m_yellow | wMaxIdleS | 22.32 | 23.80 | +1.48 |
| teams_200m_yellow | wShots | 33.50 | 30.82 | -2.68 |
| teams_200m_yellow | wExposed | 0.60 | 0.56 | -0.04 |
| teams_200m_yellow | wFirstShot | 13.05 | 7.98 | -5.07 |
| teams_200m_yellow | wIniFire | 0.04 | 0.08 | +0.04 |
| teams_200m_yellow | wIniSupp | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | wIniShift | 0.12 | 0.17 | +0.04 |
| teams_200m_yellow | wIniHand | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | wIniNone | 0.67 | 0.50 | -0.17 |
| teams_200m_yellow | wIniExposed | 0.05 | 0.04 | -0.01 |
| teams_200m_yellow | wSmoke | 0.08 | 0.04 | -0.04 |
| teams_200m_yellow | wAway | 3.00 | 3.00 | +0.00 |
| teams_200m_yellow | wOrders | 0.33 | 0.17 | -0.17 |
| teams_200m_yellow | wGoals | 0.33 | 0.17 | -0.17 |
| teams_200m_yellow | wRepeat | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | wliving | 361.23 | 360.47 | -0.77 |
| teams_200m_yellow | wepisodes | 26.00 | 27.83 | +1.83 |
| teams_200m_yellow | wcalls | 16.67 | 31.67 | +15.00 |
| teams_200m_yellow | wrequests | 0.33 | 0.17 | -0.17 |
| teams_200m_yellow | wprogress | 0.17 | 0.17 | +0.00 |
| teams_200m_yellow | wvisit | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | wscouts | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | wexpiry | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | whands | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | wactive | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | wdepart | 3.17 | 3.17 | +0.00 |
| teams_200m_yellow | wback | 0.17 | 0.17 | +0.00 |
| teams_200m_yellow | wwalkBack | 0.17 | 0.17 | +0.00 |
| teams_200m_yellow | wforms | 6.33 | 9.00 | +2.67 |
| teams_200m_yellow | wtracked | 3.00 | 3.00 | +0.00 |
| teams_200m_yellow | wunitM | 7.72 | 9.03 | +1.32 |
| teams_200m_yellow | wleadM | 4.13 | 4.90 | +0.77 |
| teams_200m_yellow | wslotM | 11.88 | 8.85 | -3.03 |
| teams_200m_yellow | eIdle | 0.39 | 0.49 | +0.10 |
| teams_200m_yellow | eMaxIdleS | 15.35 | 25.08 | +9.73 |
| teams_200m_yellow | eShots | 28.07 | 27.02 | -1.05 |
| teams_200m_yellow | eExposed | 0.64 | 0.50 | -0.13 |
| teams_200m_yellow | eFirstShot | 16.42 | 12.37 | -4.05 |
| teams_200m_yellow | eIniFire | 0.25 | 0.17 | -0.08 |
| teams_200m_yellow | eIniSupp | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | eIniShift | 0.21 | 0.21 | +0.00 |
| teams_200m_yellow | eIniHand | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | eIniNone | 0.17 | 0.62 | +0.46 |
| teams_200m_yellow | eIniExposed | 0.02 | 0.03 | +0.01 |
| teams_200m_yellow | eSmoke | 0.04 | 0.08 | +0.04 |
| teams_200m_yellow | eAway | 3.00 | 2.83 | -0.17 |
| teams_200m_yellow | eOrders | 0.17 | 0.17 | +0.00 |
| teams_200m_yellow | eGoals | 0.17 | 0.17 | +0.00 |
| teams_200m_yellow | eRepeat | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | eliving | 361.23 | 360.47 | -0.77 |
| teams_200m_yellow | eepisodes | 25.17 | 24.67 | -0.50 |
| teams_200m_yellow | ecalls | 26.17 | 37.83 | +11.67 |
| teams_200m_yellow | erequests | 0.17 | 0.17 | +0.00 |
| teams_200m_yellow | eprogress | 0.17 | 0.17 | +0.00 |
| teams_200m_yellow | evisit | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | escouts | 0.33 | 0.00 | -0.33 |
| teams_200m_yellow | eexpiry | 0.33 | 0.00 | -0.33 |
| teams_200m_yellow | ehands | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | eactive | 0.00 | 0.00 | +0.00 |
| teams_200m_yellow | edepart | 3.50 | 3.50 | +0.00 |
| teams_200m_yellow | eback | 0.50 | 0.67 | +0.17 |
| teams_200m_yellow | ewalkBack | 0.00 | 0.17 | +0.17 |
| teams_200m_yellow | eforms | 11.83 | 13.17 | +1.33 |
| teams_200m_yellow | etracked | 3.00 | 3.00 | +0.00 |
| teams_200m_yellow | eunitM | 6.30 | 10.35 | +4.05 |
| teams_200m_yellow | eleadM | 5.93 | 4.37 | -1.57 |
| teams_200m_yellow | eslotM | 8.93 | 11.55 | +2.62 |
| vanilla_180m_damage | wIdle | 0.52 | 0.55 | +0.03 |
| vanilla_180m_damage | wMaxIdleS | 28.62 | 26.30 | -2.32 |
| vanilla_180m_damage | wShots | 26.82 | 20.50 | -6.32 |
| vanilla_180m_damage | wExposed | 0.43 | 0.39 | -0.04 |
| vanilla_180m_damage | wFirstShot | 10.25 | 11.12 | +0.87 |
| vanilla_180m_damage | wIniFire | 0.21 | 0.17 | -0.04 |
| vanilla_180m_damage | wIniSupp | 0.00 | 0.12 | +0.12 |
| vanilla_180m_damage | wIniShift | 0.38 | 0.17 | -0.21 |
| vanilla_180m_damage | wIniHand | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wIniNone | 0.58 | 0.46 | -0.13 |
| vanilla_180m_damage | wIniExposed | 0.04 | 0.01 | -0.02 |
| vanilla_180m_damage | wSmoke | 0.04 | 0.04 | +0.00 |
| vanilla_180m_damage | wAway | 1.83 | 1.50 | -0.33 |
| vanilla_180m_damage | wOrders | 0.50 | 0.00 | -0.50 |
| vanilla_180m_damage | wGoals | 0.50 | 0.00 | -0.50 |
| vanilla_180m_damage | wRepeat | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wliving | 380.82 | 393.87 | +13.05 |
| vanilla_180m_damage | wepisodes | 19.83 | 14.67 | -5.17 |
| vanilla_180m_damage | wcalls | 33.17 | 18.67 | -14.50 |
| vanilla_180m_damage | wrequests | 0.50 | 0.00 | -0.50 |
| vanilla_180m_damage | wprogress | 0.33 | 0.00 | -0.33 |
| vanilla_180m_damage | wvisit | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wscouts | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wexpiry | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | whands | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wactive | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wdepart | 3.17 | 3.17 | +0.00 |
| vanilla_180m_damage | wback | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wwalkBack | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | wforms | 11.17 | 8.33 | -2.83 |
| vanilla_180m_damage | wtracked | 1.83 | 1.50 | -0.33 |
| vanilla_180m_damage | wunitM | 8.54 (5/6) | 15.38 (5/6) | +6.84 |
| vanilla_180m_damage | wleadM | 3.10 (5/6) | 4.36 (5/6) | +1.26 |
| vanilla_180m_damage | wslotM | 8.76 (5/6) | 16.16 (5/6) | +7.40 |
| vanilla_180m_damage | wAlive | 2.83 | 2.50 | -0.33 |
| vanilla_180m_damage | eIdle | 0.60 | 0.67 | +0.07 |
| vanilla_180m_damage | eMaxIdleS | 44.73 | 44.65 | -0.08 |
| vanilla_180m_damage | eShots | 41.23 | 26.42 | -14.82 |
| vanilla_180m_damage | eExposed | 0.43 | 0.39 | -0.05 |
| vanilla_180m_damage | eFirstShot | 10.20 | 11.42 | +1.22 |
| vanilla_180m_damage | eIniFire | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eIniSupp | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eIniShift | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eIniHand | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eIniNone | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eIniExposed | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eSmoke | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eAway | 0.67 | 0.83 | +0.17 |
| vanilla_180m_damage | eOrders | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eGoals | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eRepeat | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eliving | 385.93 | 342.03 | -43.90 |
| vanilla_180m_damage | eepisodes | 21.83 | 10.33 | -11.50 |
| vanilla_180m_damage | ecalls | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | erequests | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eprogress | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | evisit | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | escouts | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eexpiry | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | ehands | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | eactive | 0.00 | 0.00 | +0.00 |
| vanilla_180m_damage | edepart | 3.33 | 3.67 | +0.33 |
| vanilla_180m_damage | eback | 1.00 | 1.00 | +0.00 |
| vanilla_180m_damage | ewalkBack | 0.67 | 0.50 | -0.17 |
| vanilla_180m_damage | eforms | 5.67 | 6.50 | +0.83 |
| vanilla_180m_damage | etracked | 1.00 | 1.00 | +0.00 |
| vanilla_180m_damage | eunitM | 20.23 (3/6) | 18.05 (2/6) | -2.18 |
| vanilla_180m_damage | eleadM | 0.20 (3/6) | 0.20 (2/6) | -0.00 |
| vanilla_180m_damage | eslotM | 24.17 (3/6) | 15.55 (2/6) | -8.62 |
| vanilla_180m_damage | eAlive | 2.00 | 2.00 | +0.00 |

## bench_advance

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| advance_limited | wAdvance | 57.88 | 46.17 | -11.72 |
| advance_limited | wLeadAdv | 69.53 | 58.43 | -11.10 |
| advance_limited | wStill | 0.63 | 0.68 | +0.04 |
| advance_limited | wPaused | 0.12 | 0.11 | -0.01 |
| advance_limited | wShots | 12.57 | 19.57 | +7.00 |
| advance_limited | wExposed | 0.18 | 0.19 | +0.02 |
| advance_limited | wExpStill | 0.12 | 0.14 | +0.01 |
| advance_limited | wIdle | 0.37 | 0.36 | -0.00 |
| advance_limited | wSlotGap | 8.68 | 7.45 | -1.23 |
| advance_limited | wSlotFar | 0.09 | 0.05 | -0.04 |
| advance_limited | wScreened | 0.66 | 0.61 | -0.05 |
| advance_limited | wReleases | 1.50 | 1.33 | -0.17 |
| advance_limited | wResumed | 1.17 | 1.00 | -0.17 |
| advance_limited | eShots | 4.88 | 5.20 | +0.32 |

## bench_attack

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| attack_red | wAdvance | 29.25 | 34.55 | +5.30 |
| attack_red | wAttack | 0.84 | 0.83 | -0.02 |
| attack_red | wExposed | 0.32 | 0.33 | +0.02 |
| attack_red | wAtkExpSt | 0.15 | 0.15 | +0.00 |
| attack_red | wIdle | 0.28 | 0.26 | -0.02 |
| attack_red | wCovMove | 0.61 | 0.80 | +0.19 |
| attack_red | wCovArr | 0.50 | 0.64 | +0.14 |
| attack_red | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red | wCovLost | 0.06 | 0.14 | +0.08 |
| attack_red | wDecPress | 4.22 | 5.20 | +0.97 |
| attack_red | wDecCover | 0.41 | 0.72 | +0.31 |
| attack_red | wNoCmd | 0.15 | 0.15 | -0.00 |
| attack_red | wIdleHold | 0.02 | 0.02 | +0.00 |
| attack_red | wAlert | 32.88 | 33.77 | +0.88 |
| attack_red | wSupHigh | 0.00 | 0.01 | +0.00 |
| attack_red | wLostShare | 0.11 | 0.12 (5/6) | +0.01 |
| attack_red | wLostSec | 0.75 | 1.87 | +1.12 |
| attack_red | wDragSec | 0.00 | 0.85 | +0.85 |
| attack_red | wShots | 19.95 | 20.55 | +0.60 |
| attack_red | eShots | 18.70 | 21.38 | +2.68 |
| attack_red_damage | wAdvance | 14.78 | 15.67 | +0.88 |
| attack_red_damage | wAttack | 0.87 | 0.62 | -0.25 |
| attack_red_damage | wExposed | 0.39 | 0.26 | -0.13 |
| attack_red_damage | wAtkExpSt | 0.21 | 0.11 | -0.10 |
| attack_red_damage | wIdle | 0.27 | 0.39 | +0.12 |
| attack_red_damage | wCovMove | 0.47 | 0.42 | -0.06 |
| attack_red_damage | wCovArr | 0.25 | 0.33 | +0.08 |
| attack_red_damage | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_damage | wCovLost | 0.09 | 0.03 | -0.06 |
| attack_red_damage | wDecPress | 4.80 | 2.50 | -2.30 |
| attack_red_damage | wDecCover | 0.36 | 0.34 | -0.03 |
| attack_red_damage | wNoCmd | 0.11 | 0.34 | +0.23 |
| attack_red_damage | wIdleHold | 0.01 | 0.03 | +0.02 |
| attack_red_damage | wAlert | 34.68 | 25.00 | -9.68 |
| attack_red_damage | wSupHigh | 0.01 | 0.01 | -0.01 |
| attack_red_damage | wLostShare | 0.21 (5/6) | 0.08 (4/6) | -0.12 |
| attack_red_damage | wLostSec | 1.02 | 0.50 | -0.52 |
| attack_red_damage | wDragSec | 0.07 | 0.00 | -0.07 |
| attack_red_damage | wShots | 13.70 | 11.55 | -2.15 |
| attack_red_damage | eShots | 20.45 | 16.15 | -4.30 |
| attack_red_damage | wAlive | 5.00 | 5.17 | +0.17 |
| attack_red_damage | eAlive | 3.33 | 3.50 | +0.17 |
| attack_red_heavy | wAdvance | 22.62 | 21.02 | -1.60 |
| attack_red_heavy | wAttack | 0.61 | 0.62 | +0.01 |
| attack_red_heavy | wExposed | 0.46 | 0.39 | -0.06 |
| attack_red_heavy | wAtkExpSt | 0.18 | 0.13 | -0.05 |
| attack_red_heavy | wIdle | 0.20 | 0.23 | +0.04 |
| attack_red_heavy | wCovMove | 0.69 | 0.83 | +0.14 |
| attack_red_heavy | wCovArr | 0.34 | 0.47 | +0.14 |
| attack_red_heavy | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_heavy | wCovLost | 0.17 | 0.20 | +0.03 |
| attack_red_heavy | wDecPress | 5.64 | 6.00 | +0.36 |
| attack_red_heavy | wDecCover | 0.56 | 0.61 | +0.05 |
| attack_red_heavy | wNoCmd | 0.33 | 0.34 | +0.02 |
| attack_red_heavy | wIdleHold | 0.02 | 0.02 | +0.00 |
| attack_red_heavy | wAlert | 40.17 | 41.52 | +1.35 |
| attack_red_heavy | wSupHigh | 0.08 | 0.07 | -0.01 |
| attack_red_heavy | wLostShare | 0.35 (5/6) | 0.42 | +0.07 |
| attack_red_heavy | wLostSec | 2.82 | 2.98 | +0.17 |
| attack_red_heavy | wDragSec | 0.45 | 0.85 | +0.40 |
| attack_red_heavy | wShots | 18.12 | 19.63 | +1.52 |
| attack_red_heavy | eShots | 28.15 | 26.10 | -2.05 |
| attack_red_heavy | wAlive | 2.17 | 2.83 | +0.67 |
| attack_red_heavy | eAlive | 3.50 | 3.50 | +0.00 |
