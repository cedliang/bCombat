# bCombat A/B benchmark

- Artifact manifest v1 · ab1-7d7834d21e21 · b526d1edbd6362edfdca69e49cd0f765c25218c602119b77d1ee4480516d4edd
- **base**: `Git build` (ceb886e9e97ce8be49ad704b229d7687ddd8e11e)
- **head**: `Git build` (ed376d97bbd8e0228b3932127e3191fc9b7d4b95)
- Benchmarks: bench_cover_hold, bench_advance, bench_attack, bench_attack_authority, bench_attack_codex. 2 repeat(s) and 6 container(s) per build, 408 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_cover_hold

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| squad_leader_moves | coverTask | 1.00 | 1.00 | +0.00 |
| squad_leader_moves | coverMoves | 1.00 | 1.00 | +0.00 |
| squad_leader_moves | held | 1.00 | 1.00 | +0.00 |
| squad_leader_moves | holds | 1.00 | 1.00 | +0.00 |
| squad_leader_moves | tHold | 6.25 | 6.21 | -0.04 |
| squad_leader_moves | tRelease | 12.96 | 12.96 | +0.00 |
| squad_leader_moves | releasedUnderFire | 0.00 | 0.00 | +0.00 |
| squad_leader_moves | releaseReason | threat_lost×8 | threat_lost×8 |  |
| squad_leader_moves | exposedDuringFire | 1.00 | 1.00 | +0.00 |
| squad_leader_moves | exposedAfter | 0.38 | 0.53 | +0.16 |
| squad_leader_moves | tRejoin | 25.18 (5/8) | 22.85 (4/8) | -2.33 |
| squad_leader_moves | endDistLeader | 5.62 | 5.81 | +0.19 |
| squad_leader_moves | rejoined | 1.00 | 0.88 | -0.12 |
| squad_leader_moves | endStop | 0.00 | 0.00 | +0.00 |
| squad_leader_moves | leaderMoved | 22.35 | 22.34 | -0.01 |

## bench_advance

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| advance_full | wAdvance | 43.73 | 44.83 | +1.10 |
| advance_full | wLeadAdv | 57.12 | 59.97 | +2.85 |
| advance_full | wStill | 0.66 | 0.66 | +0.01 |
| advance_full | wPaused | 0.03 | 0.03 | +0.00 |
| advance_full | wShots | 18.40 | 19.93 | +1.53 |
| advance_full | wExposed | 0.22 | 0.23 | +0.01 |
| advance_full | wExpStill | 0.15 | 0.16 | +0.01 |
| advance_full | wIdle | 0.35 | 0.36 | +0.01 |
| advance_full | wSlotGap | 7.80 | 8.50 | +0.70 |
| advance_full | wSlotFar | 0.04 | 0.09 | +0.05 |
| advance_full | wScreened | 0.58 | 0.56 | -0.02 |
| advance_full | wReleases | 1.75 | 1.75 | +0.00 |
| advance_full | wResumed | 1.75 | 1.75 | +0.00 |
| advance_full | eShots | 6.57 | 6.00 | -0.57 |
| advance_normal_damage | wAdvance | 52.88 | 53.25 | +0.38 |
| advance_normal_damage | wLeadAdv | 61.70 | 58.33 | -3.38 |
| advance_normal_damage | wStill | 0.64 | 0.66 | +0.02 |
| advance_normal_damage | wPaused | 0.04 | 0.03 | -0.01 |
| advance_normal_damage | wShots | 17.55 | 18.20 | +0.65 |
| advance_normal_damage | wExposed | 0.23 | 0.22 | -0.01 |
| advance_normal_damage | wExpStill | 0.15 | 0.15 | +0.00 |
| advance_normal_damage | wIdle | 0.35 | 0.39 | +0.03 |
| advance_normal_damage | wSlotGap | 8.20 | 7.30 | -0.90 |
| advance_normal_damage | wSlotFar | 0.07 | 0.03 | -0.04 |
| advance_normal_damage | wScreened | 0.59 | 0.59 | +0.00 |
| advance_normal_damage | wReleases | 2.75 | 1.75 | -1.00 |
| advance_normal_damage | wResumed | 1.75 | 1.50 | -0.25 |
| advance_normal_damage | eShots | 8.75 | 7.17 | -1.58 |
| advance_normal_damage | wAlive | 4.75 | 5.25 | +0.50 |
| advance_normal_damage | eAlive | 2.75 | 3.00 | +0.25 |

## bench_attack

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| attack_red | wAdvance | 30.10 | 29.38 | -0.73 |
| attack_red | wAttack | 0.83 | 0.59 | -0.23 |
| attack_red | wExposed | 0.30 | 0.30 | -0.01 |
| attack_red | wAtkExpSt | 0.16 | 0.13 | -0.03 |
| attack_red | wIdle | 0.27 | 0.38 | +0.11 |
| attack_red | wCovMove | 0.62 | 0.50 | -0.13 |
| attack_red | wCovArr | 0.38 | 0.25 | -0.12 |
| attack_red | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red | wCovLost | 0.12 | 0.17 | +0.04 |
| attack_red | wDecPress | 2.54 | 4.00 | +1.46 |
| attack_red | wDecCover | 0.54 | 0.37 | -0.17 |
| attack_red | wNoCmd | 0.15 | 0.29 | +0.14 |
| attack_red | wIdleHold | 0.01 | 0.02 | +0.01 |
| attack_red | wAlert | 29.52 | 28.48 | -1.05 |
| attack_red | wSupHigh | 0.00 | 0.01 | +0.01 |
| attack_red | wLostShare | 0.18 | 0.43 (3/4) | +0.25 |
| attack_red | wLostSec | 1.95 | 2.15 | +0.20 |
| attack_red | wDragSec | 0.77 | 0.47 | -0.30 |
| attack_red | wShots | 19.98 | 16.15 | -3.83 |
| attack_red | eShots | 16.25 | 27.10 | +10.85 |
| attack_red_damage | wAdvance | 18.77 | 31.90 | +13.12 |
| attack_red_damage | wAttack | 0.63 | 0.82 | +0.19 |
| attack_red_damage | wExposed | 0.24 | 0.36 | +0.12 |
| attack_red_damage | wAtkExpSt | 0.11 | 0.17 | +0.06 |
| attack_red_damage | wIdle | 0.43 | 0.28 | -0.16 |
| attack_red_damage | wCovMove | 0.58 | 0.75 | +0.17 |
| attack_red_damage | wCovArr | 0.29 | 0.62 | +0.33 |
| attack_red_damage | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_damage | wCovLost | 0.09 | 0.04 | -0.04 |
| attack_red_damage | wDecPress | 2.79 | 4.08 | +1.29 |
| attack_red_damage | wDecCover | 0.50 | 0.62 | +0.12 |
| attack_red_damage | wNoCmd | 0.36 | 0.12 | -0.24 |
| attack_red_damage | wIdleHold | 0.01 | 0.03 | +0.02 |
| attack_red_damage | wAlert | 26.05 | 36.75 | +10.70 |
| attack_red_damage | wSupHigh | 0.00 | 0.00 | +0.00 |
| attack_red_damage | wLostShare | 0.28 (3/4) | 0.08 | -0.20 |
| attack_red_damage | wLostSec | 1.95 | 0.57 | -1.38 |
| attack_red_damage | wDragSec | 0.47 | 0.00 | -0.47 |
| attack_red_damage | wShots | 12.57 | 19.50 | +6.93 |
| attack_red_damage | eShots | 10.95 | 15.02 | +4.07 |
| attack_red_damage | wAlive | 5.50 | 5.75 | +0.25 |
| attack_red_damage | eAlive | 3.75 | 3.50 | -0.25 |
| attack_red_heavy | wAdvance | 24.15 | 20.65 | -3.50 |
| attack_red_heavy | wAttack | 0.61 | 0.58 | -0.03 |
| attack_red_heavy | wExposed | 0.44 | 0.35 | -0.09 |
| attack_red_heavy | wAtkExpSt | 0.18 | 0.12 | -0.06 |
| attack_red_heavy | wIdle | 0.21 | 0.22 | +0.01 |
| attack_red_heavy | wCovMove | 0.58 | 0.71 | +0.12 |
| attack_red_heavy | wCovArr | 0.38 | 0.37 | -0.00 |
| attack_red_heavy | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_heavy | wCovLost | 0.04 | 0.09 | +0.04 |
| attack_red_heavy | wDecPress | 6.04 | 6.21 | +0.17 |
| attack_red_heavy | wDecCover | 0.29 | 0.54 | +0.25 |
| attack_red_heavy | wNoCmd | 0.34 | 0.35 | +0.01 |
| attack_red_heavy | wIdleHold | 0.02 | 0.03 | +0.01 |
| attack_red_heavy | wAlert | 42.60 | 41.23 | -1.38 |
| attack_red_heavy | wSupHigh | 0.07 | 0.02 | -0.04 |
| attack_red_heavy | wLostShare | 0.25 | 0.17 | -0.08 |
| attack_red_heavy | wLostSec | 0.85 | 1.00 | +0.15 |
| attack_red_heavy | wDragSec | 0.00 | 0.25 | +0.25 |
| attack_red_heavy | wShots | 25.20 | 31.68 | +6.48 |
| attack_red_heavy | eShots | 26.73 | 25.65 | -1.08 |
| attack_red_heavy | wAlive | 3.75 | 4.25 | +0.50 |
| attack_red_heavy | eAlive | 3.25 | 3.00 | -0.25 |

## bench_attack_authority

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| travel_native_attack | preAttack | 1.00 | 1.00 | +0.00 |
| travel_native_attack | claimed | 1.00 | 1.00 | +0.00 |
| travel_native_attack | arrived | 0.62 | 0.75 | +0.12 |
| travel_native_attack | abandoned | 0.75 | 0.25 | -0.50 |
| travel_native_attack | tProtect | 16.68 (5/8) | 6.96 (6/8) | -9.71 |
| travel_native_attack | exposedFrac | 0.83 | 0.38 | -0.45 |
| travel_native_attack | screenFrac | 0.16 | 0.61 | +0.45 |
| travel_native_attack | shots | 9.88 | 6.00 | -3.88 |
| travel_native_attack | screenHits | 0.00 | 0.00 | +0.00 |
| travel_native_attack | attackReturned | 0.62 | 0.75 | +0.12 |
| travel_native_attack | endDistCover | 6.23 | 10.55 | +4.33 |
| travel_hop_attack | preAttack | 0.00 | 0.12 | +0.12 |
| travel_hop_attack | arrived | 0.75 | 0.88 | +0.12 |
| travel_hop_attack | tProtect | 1.48 | 2.02 | +0.54 |
| travel_hop_attack | screenUnderFire | 0.86 | 0.77 | -0.09 |
| travel_hop_attack | exposedUnderFire | 0.14 | 0.21 | +0.07 |
| travel_hop_attack | tDepartAfterQuiet | 18.68 (6/8) | 18.74 (7/8) | +0.07 |
| travel_hop_attack | shots | 14.88 | 19.25 | +4.38 |
| travel_hop_attack | pinnedFrac | 0.00 | 0.01 | +0.01 |
| hold_tall_blind | preAttack | 1.00 | 1.00 | +0.00 |
| hold_tall_blind | screenUnderFire | 0.82 | 0.94 | +0.12 |
| hold_tall_blind | departed | 0.75 | 0.88 | +0.12 |
| hold_tall_blind | tDepart3m | 0.55 (6/8) | 1.91 (7/8) | +1.36 |
| hold_tall_blind | reacqSight | 0.38 | 0.75 | +0.38 |
| hold_tall_blind | shotsAfter | 18.88 | 19.00 | +0.12 |
| hold_tall_blind | impactHits | 9.50 | 5.00 | -4.50 |
| hold_tall_blind | idleHoldFrac | 0.32 | 0.36 | +0.04 |
| hold_tall_blind | pinnedFrac | 0.00 | 0.07 | +0.07 |
| hold_tall_blind | endStop | 0.00 | 0.00 | +0.00 |
| hold_low_productive | preAttack | 1.00 | 1.00 | +0.00 |
| hold_low_productive | stayWithin3mFrac | 0.24 | 0.19 | -0.04 |
| hold_low_productive | screenFrac | 0.51 | 0.55 | +0.04 |
| hold_low_productive | jointFrac | 0.18 | 0.15 | -0.03 |
| hold_low_productive | exposedOpenFrac | 0.44 | 0.40 | -0.04 |
| hold_low_productive | shots | 33.25 | 20.12 | -13.12 |
| hold_low_productive | screenShots | 5.62 | 7.00 | +1.38 |
| hold_low_productive | screenHits | 1.75 | 0.88 | -0.88 |
| hold_low_productive | pinnedFrac | 0.00 | 0.04 | +0.04 |
| hold_contact_loss | preAttack | 1.00 | 0.88 | -0.12 |
| hold_contact_loss | preStayFrac | 0.67 | 0.76 | +0.09 |
| hold_contact_loss | preShots | 14.25 | 17.62 | +3.38 |
| hold_contact_loss | preScreenHits | 8.38 | 10.12 | +1.75 |
| hold_contact_loss | postDeparted | 1.00 | 1.00 | +0.00 |
| hold_contact_loss | tDepartAfterLoss | 5.89 | 4.06 | -1.83 |
| hold_contact_loss | postDistMoved | 49.88 | 54.24 | +4.36 |
| hold_contact_loss | reacqAfterLoss | 0.00 | 0.25 | +0.25 |
| hold_contact_loss | pinnedFrac | 0.00 | 0.03 | +0.03 |
| buried_order_compat | preAttack | 0.12 | 0.25 | +0.12 |
| buried_order_compat | attackClaimed | 0.12 | 0.00 | -0.12 |
| buried_order_compat | buriedSurvived | 0.88 | 1.00 | +0.12 |
| buried_order_compat | progressEast | 33.42 | 44.24 | +10.81 |
| buried_order_compat | goalDistEnd | 11.74 | 0.94 | -10.80 |
| player_engage_compat | preAttack | 0.25 | 0.88 | +0.62 |
| player_engage_compat | attackFrac | 0.99 | 1.00 | +0.01 |
| player_engage_compat | sampledBlue | 0.00 | 0.00 | +0.00 |
| player_engage_compat | interruptions | 0.00 | 0.00 | +0.00 |
| player_engage_compat | neverPinned | 1.00 | 1.00 | +0.00 |
| player_engage_compat | fsZeroFrac | 0.00 | 0.00 | +0.00 |
| player_engage_compat | movedAway | 0.00 | 0.26 | +0.26 |

## bench_attack_codex

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| attack_openings_codex | shots | 19.50 | 16.75 | -2.75 |
| attack_openings_codex | links | 6.06 | 5.12 | -0.94 |
| attack_openings_codex | protected | 1.38 | 1.44 | +0.06 |
| attack_openings_codex | sight | 4.80 | 4.82 | +0.02 |
| attack_openings_codex | screen | 5.07 | 4.75 | -0.31 |
| attack_openings_codex | joint | 2.03 | 1.98 | -0.05 |
| attack_openings_codex | openStill | 1.89 | 2.12 | +0.23 |
| attack_openings_codex | pause | 0.00 | 0.45 | +0.45 |
| attack_openings_codex | attack | 4.19 | 5.18 | +1.00 |
| attack_openings_codex | drift | 3.66 | 3.67 | +0.01 |
| attack_openings_codex | contact | 6.63 | 6.38 (15/16) | -0.25 |
| attack_openings_codex | gain | 15.21 | 20.96 | +5.75 |
