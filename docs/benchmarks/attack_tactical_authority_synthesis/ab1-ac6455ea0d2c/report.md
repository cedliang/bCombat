# bCombat A/B benchmark

- Artifact manifest v1 · ab1-ac6455ea0d2c · 6e3448149e68bc48b5833d9aed57083c8309eb740cbe5fa5c85d720467417191
- **base**: `Git build` (ceb886e9e97ce8be49ad704b229d7687ddd8e11e)
- **head**: `Git build` (f3ac854ebcba0b214e24585070c4fb4137af2a8b)
- Benchmarks: bench_cover_hold, bench_advance, bench_attack, bench_attack_authority, bench_attack_codex. 3 repeat(s) and 6 container(s) per build, 928 s wall clock.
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
| squad_leader_moves | tHold | 6.28 | 6.27 | -0.01 |
| squad_leader_moves | tRelease | 13.03 | 12.93 | -0.09 |
| squad_leader_moves | releasedUnderFire | 0.00 | 0.00 | +0.00 |
| squad_leader_moves | releaseReason | threat_lost×12 | threat_lost×12 |  |
| squad_leader_moves | exposedDuringFire | 1.00 | 1.00 | +0.00 |
| squad_leader_moves | exposedAfter | 0.43 | 0.47 | +0.04 |
| squad_leader_moves | tRejoin | 25.60 (8/12) | 26.72 (6/12) | +1.12 |
| squad_leader_moves | endDistLeader | 6.67 | 6.73 | +0.05 |
| squad_leader_moves | rejoined | 0.75 | 0.83 | +0.08 |
| squad_leader_moves | endStop | 0.00 | 0.00 | +0.00 |
| squad_leader_moves | leaderMoved | 23.04 | 22.41 | -0.63 |

## bench_advance

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| advance_full | wAdvance | 53.82 | 54.03 | +0.22 |
| advance_full | wLeadAdv | 71.32 | 81.08 | +9.77 |
| advance_full | wStill | 0.65 | 0.64 | -0.01 |
| advance_full | wPaused | 0.02 | 0.04 | +0.02 |
| advance_full | wShots | 16.92 | 21.63 | +4.72 |
| advance_full | wExposed | 0.19 | 0.22 | +0.03 |
| advance_full | wExpStill | 0.13 | 0.15 | +0.02 |
| advance_full | wIdle | 0.37 | 0.32 | -0.05 |
| advance_full | wSlotGap | 7.77 | 8.53 | +0.77 |
| advance_full | wSlotFar | 0.07 | 0.07 | +0.01 |
| advance_full | wScreened | 0.63 | 0.60 | -0.03 |
| advance_full | wReleases | 1.33 | 1.83 | +0.50 |
| advance_full | wResumed | 0.83 | 1.00 | +0.17 |
| advance_full | eShots | 7.38 | 18.45 | +11.07 |
| advance_normal_damage | wAdvance | 49.92 | 62.45 | +12.53 |
| advance_normal_damage | wLeadAdv | 69.20 | 86.03 | +16.83 |
| advance_normal_damage | wStill | 0.66 | 0.61 | -0.04 |
| advance_normal_damage | wPaused | 0.05 | 0.02 | -0.02 |
| advance_normal_damage | wShots | 15.68 | 14.48 | -1.20 |
| advance_normal_damage | wExposed | 0.21 | 0.15 | -0.06 |
| advance_normal_damage | wExpStill | 0.14 | 0.09 | -0.05 |
| advance_normal_damage | wIdle | 0.40 | 0.41 | +0.01 |
| advance_normal_damage | wSlotGap | 7.83 | 9.40 | +1.57 |
| advance_normal_damage | wSlotFar | 0.05 | 0.11 | +0.06 |
| advance_normal_damage | wScreened | 0.61 | 0.71 | +0.10 |
| advance_normal_damage | wReleases | 2.17 | 1.33 | -0.83 |
| advance_normal_damage | wResumed | 1.00 | 1.00 | +0.00 |
| advance_normal_damage | eShots | 9.22 | 5.12 | -4.10 |
| advance_normal_damage | wAlive | 4.83 | 5.67 | +0.83 |
| advance_normal_damage | eAlive | 3.00 | 3.00 | +0.00 |

## bench_attack

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| attack_red | wAdvance | 30.40 | 33.08 | +2.68 |
| attack_red | wAttack | 0.83 | 0.81 | -0.03 |
| attack_red | wExposed | 0.34 | 0.32 | -0.02 |
| attack_red | wAtkExpSt | 0.18 | 0.14 | -0.04 |
| attack_red | wIdle | 0.27 | 0.28 | +0.01 |
| attack_red | wCovMove | 0.53 | 0.69 | +0.17 |
| attack_red | wCovArr | 0.36 | 0.50 | +0.14 |
| attack_red | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red | wCovLost | 0.14 | 0.06 | -0.09 |
| attack_red | wDecPress | 5.05 | 3.75 | -1.30 |
| attack_red | wDecCover | 0.45 | 0.47 | +0.03 |
| attack_red | wNoCmd | 0.15 | 0.15 | +0.01 |
| attack_red | wIdleHold | 0.01 | 0.03 | +0.02 |
| attack_red | wAlert | 33.87 | 33.88 | +0.02 |
| attack_red | wSupHigh | 0.00 | 0.00 | +0.00 |
| attack_red | wLostShare | 0.39 | 0.05 | -0.34 |
| attack_red | wLostSec | 2.50 | 0.78 | -1.72 |
| attack_red | wDragSec | 1.02 | 0.20 | -0.82 |
| attack_red | wShots | 20.45 | 17.93 | -2.52 |
| attack_red | eShots | 17.02 | 18.03 | +1.02 |
| attack_red_damage | wAdvance | 31.87 | 24.95 | -6.92 |
| attack_red_damage | wAttack | 0.60 | 0.80 | +0.19 |
| attack_red_damage | wExposed | 0.24 | 0.29 | +0.05 |
| attack_red_damage | wAtkExpSt | 0.10 | 0.14 | +0.04 |
| attack_red_damage | wIdle | 0.37 | 0.25 | -0.12 |
| attack_red_damage | wCovMove | 0.33 | 0.45 | +0.11 |
| attack_red_damage | wCovArr | 0.17 | 0.33 | +0.17 |
| attack_red_damage | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_damage | wCovLost | 0.09 | 0.08 | -0.00 |
| attack_red_damage | wDecPress | 2.61 | 3.23 | +0.62 |
| attack_red_damage | wDecCover | 0.30 | 0.28 | -0.03 |
| attack_red_damage | wNoCmd | 0.29 | 0.16 | -0.13 |
| attack_red_damage | wIdleHold | 0.01 | 0.02 | +0.01 |
| attack_red_damage | wAlert | 26.55 | 32.30 | +5.75 |
| attack_red_damage | wSupHigh | 0.01 | 0.00 | -0.01 |
| attack_red_damage | wLostShare | 0.37 (5/6) | 0.11 (5/6) | -0.26 |
| attack_red_damage | wLostSec | 1.30 | 0.95 | -0.35 |
| attack_red_damage | wDragSec | 0.38 | 0.00 | -0.38 |
| attack_red_damage | wShots | 14.83 | 19.20 | +4.37 |
| attack_red_damage | eShots | 15.97 | 10.80 | -5.17 |
| attack_red_damage | wAlive | 4.50 | 5.50 | +1.00 |
| attack_red_damage | eAlive | 3.50 | 3.67 | +0.17 |
| attack_red_heavy | wAdvance | 22.78 | 13.60 | -9.18 |
| attack_red_heavy | wAttack | 0.63 | 0.58 | -0.05 |
| attack_red_heavy | wExposed | 0.40 | 0.51 | +0.11 |
| attack_red_heavy | wAtkExpSt | 0.14 | 0.18 | +0.03 |
| attack_red_heavy | wIdle | 0.23 | 0.23 | -0.01 |
| attack_red_heavy | wCovMove | 0.97 | 0.69 | -0.28 |
| attack_red_heavy | wCovArr | 0.47 | 0.36 | -0.11 |
| attack_red_heavy | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_heavy | wCovLost | 0.28 | 0.17 | -0.11 |
| attack_red_heavy | wDecPress | 6.69 | 6.39 | -0.30 |
| attack_red_heavy | wDecCover | 0.67 | 0.45 | -0.22 |
| attack_red_heavy | wNoCmd | 0.32 | 0.32 | -0.01 |
| attack_red_heavy | wIdleHold | 0.02 | 0.03 | +0.01 |
| attack_red_heavy | wAlert | 40.93 | 41.28 | +0.35 |
| attack_red_heavy | wSupHigh | 0.07 | 0.12 | +0.04 |
| attack_red_heavy | wLostShare | 0.33 | 0.34 (4/6) | +0.01 |
| attack_red_heavy | wLostSec | 4.10 | 1.90 | -2.20 |
| attack_red_heavy | wDragSec | 0.18 | 0.03 | -0.15 |
| attack_red_heavy | wShots | 20.92 | 22.57 | +1.65 |
| attack_red_heavy | eShots | 34.67 | 31.23 | -3.43 |
| attack_red_heavy | wAlive | 3.50 | 2.17 | -1.33 |
| attack_red_heavy | eAlive | 3.83 | 3.83 | +0.00 |

## bench_attack_authority

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| travel_native_attack | preAttack | 0.50 | 0.33 | -0.17 |
| travel_native_attack | claimed | 1.00 | 0.75 | -0.25 |
| travel_native_attack | arrived | 0.58 | 1.00 | +0.42 |
| travel_native_attack | abandoned | 0.50 | 0.00 | -0.50 |
| travel_native_attack | tProtect | 2.29 (8/12) | 4.03 | +1.74 |
| travel_native_attack | exposedFrac | 0.51 | 0.17 | -0.34 |
| travel_native_attack | screenFrac | 0.49 | 0.83 | +0.35 |
| travel_native_attack | shots | 21.92 | 2.50 | -19.42 |
| travel_native_attack | screenHits | 1.92 | 0.17 | -1.75 |
| travel_native_attack | attackReturned | 0.25 | 0.33 | +0.08 |
| travel_native_attack | endDistCover | 9.32 | 4.59 | -4.72 |
| travel_hop_attack | preAttack | 0.08 | 0.25 | +0.17 |
| travel_hop_attack | arrived | 0.92 | 0.83 | -0.08 |
| travel_hop_attack | tProtect | 1.89 | 3.81 (11/12) | +1.92 |
| travel_hop_attack | screenUnderFire | 0.80 | 0.57 | -0.23 |
| travel_hop_attack | exposedUnderFire | 0.20 | 0.42 | +0.22 |
| travel_hop_attack | tDepartAfterQuiet | 17.56 (11/12) | 19.52 (10/12) | +1.96 |
| travel_hop_attack | shots | 18.00 | 17.25 | -0.75 |
| travel_hop_attack | pinnedFrac | 0.00 | 0.01 | +0.01 |
| hold_tall_blind | preAttack | 1.00 | 1.00 | +0.00 |
| hold_tall_blind | screenUnderFire | 0.80 | 0.93 | +0.13 |
| hold_tall_blind | departed | 1.00 | 1.00 | +0.00 |
| hold_tall_blind | tDepart3m | 0.05 | 2.46 | +2.41 |
| hold_tall_blind | reacqSight | 0.67 | 0.58 | -0.08 |
| hold_tall_blind | shotsAfter | 16.50 | 16.42 | -0.08 |
| hold_tall_blind | impactHits | 5.50 | 5.50 | +0.00 |
| hold_tall_blind | idleHoldFrac | 0.21 | 0.30 | +0.09 |
| hold_tall_blind | pinnedFrac | 0.00 | 0.06 | +0.06 |
| hold_tall_blind | endStop | 0.00 | 0.00 | +0.00 |
| hold_low_productive | preAttack | 1.00 | 1.00 | +0.00 |
| hold_low_productive | stayWithin3mFrac | 0.12 | 0.15 | +0.03 |
| hold_low_productive | screenFrac | 0.37 | 0.30 | -0.07 |
| hold_low_productive | jointFrac | 0.04 | 0.02 | -0.02 |
| hold_low_productive | exposedOpenFrac | 0.47 | 0.60 | +0.13 |
| hold_low_productive | shots | 12.83 | 37.92 | +25.08 |
| hold_low_productive | screenShots | 0.58 | 0.67 | +0.08 |
| hold_low_productive | screenHits | 0.00 | 0.00 | +0.00 |
| hold_low_productive | pinnedFrac | 0.00 | 0.06 | +0.06 |
| hold_contact_loss | preAttack | 1.00 | 0.83 | -0.17 |
| hold_contact_loss | preStayFrac | 0.93 | 1.00 | +0.07 |
| hold_contact_loss | preShots | 21.33 | 21.83 | +0.50 |
| hold_contact_loss | preScreenHits | 14.75 | 14.92 | +0.17 |
| hold_contact_loss | postDeparted | 0.92 | 1.00 | +0.08 |
| hold_contact_loss | tDepartAfterLoss | 4.36 (11/12) | 4.03 | -0.33 |
| hold_contact_loss | postDistMoved | 53.18 | 51.45 | -1.73 |
| hold_contact_loss | reacqAfterLoss | 0.17 | 0.00 | -0.17 |
| hold_contact_loss | pinnedFrac | 0.00 | 0.07 | +0.07 |
| buried_order_compat | preAttack | 0.33 | 0.50 | +0.17 |
| buried_order_compat | attackClaimed | 0.33 | 0.00 | -0.33 |
| buried_order_compat | buriedSurvived | 0.67 | 1.00 | +0.33 |
| buried_order_compat | progressEast | 27.53 | 44.12 | +16.60 |
| buried_order_compat | goalDistEnd | 17.67 | 1.07 | -16.60 |
| player_engage_compat | preAttack | 0.50 | 0.42 | -0.08 |
| player_engage_compat | attackFrac | 0.99 | 0.99 | +0.00 |
| player_engage_compat | sampledBlue | 0.00 | 0.00 | +0.00 |
| player_engage_compat | interruptions | 0.00 | 0.00 | +0.00 |
| player_engage_compat | neverPinned | 1.00 | 1.00 | +0.00 |
| player_engage_compat | fsZeroFrac | 0.00 | 0.00 | +0.00 |
| player_engage_compat | movedAway | 0.67 | 0.00 | -0.67 |

## bench_attack_codex

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| attack_openings_codex | shots | 15.62 | 19.83 | +4.21 |
| attack_openings_codex | links | 4.00 | 6.08 | +2.08 |
| attack_openings_codex | protected | 0.71 | 1.21 | +0.50 |
| attack_openings_codex | sight | 4.61 | 4.67 | +0.06 |
| attack_openings_codex | screen | 4.44 | 4.84 | +0.40 |
| attack_openings_codex | joint | 1.42 | 1.86 | +0.44 |
| attack_openings_codex | openStill | 2.02 | 1.93 | -0.09 |
| attack_openings_codex | pause | 0.00 | 0.46 | +0.46 |
| attack_openings_codex | attack | 5.44 | 5.22 | -0.22 |
| attack_openings_codex | drift | 5.96 | 4.22 | -1.74 |
| attack_openings_codex | contact | 5.97 (23/24) | 4.31 (23/24) | -1.66 |
| attack_openings_codex | gain | 16.66 | 15.32 | -1.34 |
