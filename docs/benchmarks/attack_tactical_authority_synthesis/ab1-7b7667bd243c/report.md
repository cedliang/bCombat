# bCombat A/B benchmark

- Artifact manifest v1 · ab1-7b7667bd243c · 75acd90c2f44a8b2e2bdf4775ab5947e82df1ec5f1f0ac1dcfb2a78ef2e1d1b1
- **base**: `Git build` (ceb886e9e97ce8be49ad704b229d7687ddd8e11e)
- **head**: `Git build` (ceb886e9e97ce8be49ad704b229d7687ddd8e11e)
- Benchmarks: bench_cover_hold, bench_advance, bench_attack, bench_attack_authority, bench_attack_codex. 2 repeat(s) and 8 container(s) per build, 265 s wall clock.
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
| squad_leader_moves | tHold | 6.31 | 6.36 | +0.05 |
| squad_leader_moves | tRelease | 12.95 | 12.95 | +0.00 |
| squad_leader_moves | releasedUnderFire | 0.00 | 0.00 | +0.00 |
| squad_leader_moves | releaseReason | threat_lost×8 | threat_lost×8 |  |
| squad_leader_moves | exposedDuringFire | 1.00 | 1.00 | +0.00 |
| squad_leader_moves | exposedAfter | 0.46 | 0.45 | -0.01 |
| squad_leader_moves | tRejoin | 26.87 (3/8) | 23.00 (5/8) | -3.87 |
| squad_leader_moves | endDistLeader | 7.24 | 7.35 | +0.11 |
| squad_leader_moves | rejoined | 0.75 | 0.75 | +0.00 |
| squad_leader_moves | endStop | 0.00 | 0.00 | +0.00 |
| squad_leader_moves | leaderMoved | 22.49 | 22.39 | -0.10 |

## bench_advance

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| advance_full | wAdvance | 70.25 | 56.25 | -14.00 |
| advance_full | wLeadAdv | 96.58 | 71.15 | -25.42 |
| advance_full | wStill | 0.59 | 0.66 | +0.07 |
| advance_full | wPaused | 0.03 | 0.01 | -0.02 |
| advance_full | wShots | 13.58 | 19.68 | +6.10 |
| advance_full | wExposed | 0.21 | 0.18 | -0.03 |
| advance_full | wExpStill | 0.13 | 0.12 | -0.01 |
| advance_full | wIdle | 0.37 | 0.38 | +0.01 |
| advance_full | wSlotGap | 11.30 | 7.88 | -3.43 |
| advance_full | wSlotFar | 0.14 | 0.05 | -0.09 |
| advance_full | wScreened | 0.65 | 0.62 | -0.02 |
| advance_full | wReleases | 1.00 | 1.00 | +0.00 |
| advance_full | wResumed | 0.75 | 1.00 | +0.25 |
| advance_full | eShots | 10.15 | 4.67 | -5.48 |
| advance_normal_damage | wAdvance | 62.05 | 64.90 | +2.85 |
| advance_normal_damage | wLeadAdv | 77.15 | 94.50 | +17.35 |
| advance_normal_damage | wStill | 0.66 | 0.60 | -0.06 |
| advance_normal_damage | wPaused | 0.06 | 0.04 | -0.02 |
| advance_normal_damage | wShots | 14.30 | 21.82 | +7.52 |
| advance_normal_damage | wExposed | 0.21 | 0.20 | -0.01 |
| advance_normal_damage | wExpStill | 0.16 | 0.13 | -0.03 |
| advance_normal_damage | wIdle | 0.43 | 0.27 | -0.16 |
| advance_normal_damage | wSlotGap | 7.60 | 13.18 | +5.58 |
| advance_normal_damage | wSlotFar | 0.06 | 0.15 | +0.09 |
| advance_normal_damage | wScreened | 0.65 | 0.63 | -0.02 |
| advance_normal_damage | wReleases | 1.25 | 1.75 | +0.50 |
| advance_normal_damage | wResumed | 0.75 | 1.25 | +0.50 |
| advance_normal_damage | eShots | 9.25 | 10.83 | +1.58 |
| advance_normal_damage | wAlive | 5.00 | 5.00 | +0.00 |
| advance_normal_damage | eAlive | 3.00 | 2.25 | -0.75 |

## bench_attack

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| attack_red | wAdvance | 32.90 | 39.60 | +6.70 |
| attack_red | wAttack | 0.84 | 0.84 | +0.01 |
| attack_red | wExposed | 0.32 | 0.32 | +0.01 |
| attack_red | wAtkExpSt | 0.14 | 0.15 | +0.01 |
| attack_red | wIdle | 0.29 | 0.27 | -0.02 |
| attack_red | wCovMove | 0.58 | 0.62 | +0.04 |
| attack_red | wCovArr | 0.38 | 0.42 | +0.04 |
| attack_red | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red | wCovLost | 0.13 | 0.17 | +0.04 |
| attack_red | wDecPress | 3.62 | 3.46 | -0.17 |
| attack_red | wDecCover | 0.54 | 0.46 | -0.08 |
| attack_red | wNoCmd | 0.14 | 0.14 | +0.00 |
| attack_red | wIdleHold | 0.01 | 0.01 | -0.00 |
| attack_red | wAlert | 31.40 | 36.00 | +4.60 |
| attack_red | wSupHigh | 0.00 | 0.00 | +0.00 |
| attack_red | wLostShare | 0.26 | 0.29 | +0.03 |
| attack_red | wLostSec | 2.25 | 3.30 | +1.05 |
| attack_red | wDragSec | 1.27 | 1.50 | +0.23 |
| attack_red | wShots | 17.68 | 20.95 | +3.27 |
| attack_red | eShots | 15.32 | 19.38 | +4.05 |
| attack_red_damage | wAdvance | 25.75 | 16.80 | -8.95 |
| attack_red_damage | wAttack | 0.74 | 0.69 | -0.06 |
| attack_red_damage | wExposed | 0.38 | 0.32 | -0.05 |
| attack_red_damage | wAtkExpSt | 0.15 | 0.13 | -0.03 |
| attack_red_damage | wIdle | 0.26 | 0.30 | +0.04 |
| attack_red_damage | wCovMove | 0.92 | 0.29 | -0.62 |
| attack_red_damage | wCovArr | 0.54 | 0.12 | -0.42 |
| attack_red_damage | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_damage | wCovLost | 0.17 | 0.09 | -0.08 |
| attack_red_damage | wDecPress | 4.13 | 3.92 | -0.21 |
| attack_red_damage | wDecCover | 0.75 | 0.29 | -0.46 |
| attack_red_damage | wNoCmd | 0.21 | 0.31 | +0.10 |
| attack_red_damage | wIdleHold | 0.02 | 0.00 | -0.01 |
| attack_red_damage | wAlert | 34.77 | 32.42 | -2.35 |
| attack_red_damage | wSupHigh | 0.00 | 0.00 | +0.00 |
| attack_red_damage | wLostShare | 0.23 | 0.44 (3/4) | +0.21 |
| attack_red_damage | wLostSec | 2.98 | 1.55 | -1.43 |
| attack_red_damage | wDragSec | 0.88 | 0.00 | -0.88 |
| attack_red_damage | wShots | 17.15 | 15.32 | -1.82 |
| attack_red_damage | eShots | 18.55 | 17.80 | -0.75 |
| attack_red_damage | wAlive | 5.50 | 4.00 | -1.50 |
| attack_red_damage | eAlive | 3.75 | 3.50 | -0.25 |
| attack_red_heavy | wAdvance | 8.12 | 19.93 | +11.80 |
| attack_red_heavy | wAttack | 0.50 | 0.61 | +0.11 |
| attack_red_heavy | wExposed | 0.64 | 0.49 | -0.14 |
| attack_red_heavy | wAtkExpSt | 0.14 | 0.18 | +0.03 |
| attack_red_heavy | wIdle | 0.23 | 0.23 | +0.00 |
| attack_red_heavy | wCovMove | 0.59 | 0.92 | +0.33 |
| attack_red_heavy | wCovArr | 0.12 | 0.71 | +0.58 |
| attack_red_heavy | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_heavy | wCovLost | 0.21 | 0.00 | -0.21 |
| attack_red_heavy | wDecPress | 5.21 | 6.58 | +1.38 |
| attack_red_heavy | wDecCover | 0.33 | 0.58 | +0.25 |
| attack_red_heavy | wNoCmd | 0.38 | 0.32 | -0.07 |
| attack_red_heavy | wIdleHold | 0.02 | 0.05 | +0.03 |
| attack_red_heavy | wAlert | 41.50 | 46.15 | +4.65 |
| attack_red_heavy | wSupHigh | 0.27 | 0.06 | -0.21 |
| attack_red_heavy | wLostShare | 0.47 (3/4) | 0.00 | -0.47 |
| attack_red_heavy | wLostSec | 3.55 | 0.00 | -3.55 |
| attack_red_heavy | wDragSec | 0.50 | 0.00 | -0.50 |
| attack_red_heavy | wShots | 11.95 | 23.90 | +11.95 |
| attack_red_heavy | eShots | 30.15 | 37.08 | +6.93 |
| attack_red_heavy | wAlive | 2.25 | 3.25 | +1.00 |
| attack_red_heavy | eAlive | 4.00 | 3.50 | -0.50 |

## bench_attack_authority

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| travel_native_attack | preAttack | 0.50 | 0.50 | +0.00 |
| travel_native_attack | claimed | 1.00 | 0.88 | -0.12 |
| travel_native_attack | arrived | 0.88 | 0.62 | -0.25 |
| travel_native_attack | abandoned | 0.25 | 0.50 | +0.25 |
| travel_native_attack | tProtect | 1.01 (6/8) | 7.65 (5/8) | +6.63 |
| travel_native_attack | exposedFrac | 0.33 | 0.62 | +0.29 |
| travel_native_attack | screenFrac | 0.66 | 0.38 | -0.28 |
| travel_native_attack | shots | 8.12 | 15.50 | +7.38 |
| travel_native_attack | screenHits | 0.00 | 0.00 | +0.00 |
| travel_native_attack | attackReturned | 0.62 | 0.38 | -0.25 |
| travel_native_attack | endDistCover | 5.86 | 10.38 | +4.51 |
| travel_hop_attack | preAttack | 1.00 | 1.00 | +0.00 |
| travel_hop_attack | arrived | 0.75 | 0.75 | +0.00 |
| travel_hop_attack | tProtect | 5.27 (7/8) | 2.79 (6/8) | -2.47 |
| travel_hop_attack | screenUnderFire | 0.40 | 0.45 | +0.05 |
| travel_hop_attack | exposedUnderFire | 0.58 | 0.53 | -0.05 |
| travel_hop_attack | tDepartAfterQuiet | 4.00 (6/8) | 1.51 (6/8) | -2.49 |
| travel_hop_attack | shots | 22.12 | 23.25 | +1.12 |
| travel_hop_attack | pinnedFrac | 0.00 | 0.00 | +0.00 |
| hold_tall_blind | preAttack | 1.00 | 1.00 | +0.00 |
| hold_tall_blind | screenUnderFire | 0.87 | 0.71 | -0.16 |
| hold_tall_blind | departed | 1.00 | 1.00 | +0.00 |
| hold_tall_blind | tDepart3m | 0.18 | 0.06 | -0.12 |
| hold_tall_blind | reacqSight | 0.88 | 0.88 | +0.00 |
| hold_tall_blind | shotsAfter | 22.75 | 13.88 | -8.88 |
| hold_tall_blind | impactHits | 8.00 | 4.50 | -3.50 |
| hold_tall_blind | idleHoldFrac | 0.21 | 0.28 | +0.07 |
| hold_tall_blind | pinnedFrac | 0.00 | 0.00 | +0.00 |
| hold_tall_blind | endStop | 0.00 | 0.00 | +0.00 |
| hold_low_productive | preAttack | 1.00 | 1.00 | +0.00 |
| hold_low_productive | stayWithin3mFrac | 0.23 | 0.12 | -0.11 |
| hold_low_productive | screenFrac | 0.42 | 0.36 | -0.06 |
| hold_low_productive | jointFrac | 0.12 | 0.13 | +0.01 |
| hold_low_productive | exposedOpenFrac | 0.51 | 0.51 | +0.00 |
| hold_low_productive | shots | 30.00 | 25.62 | -4.38 |
| hold_low_productive | screenShots | 3.38 | 1.12 | -2.25 |
| hold_low_productive | screenHits | 0.38 | 0.00 | -0.38 |
| hold_low_productive | pinnedFrac | 0.00 | 0.00 | +0.00 |
| hold_contact_loss | preAttack | 1.00 | 1.00 | +0.00 |
| hold_contact_loss | preStayFrac | 0.75 | 0.75 | +0.00 |
| hold_contact_loss | preShots | 13.38 | 14.38 | +1.00 |
| hold_contact_loss | preScreenHits | 9.62 | 7.62 | -2.00 |
| hold_contact_loss | postDeparted | 1.00 | 1.00 | +0.00 |
| hold_contact_loss | tDepartAfterLoss | 2.96 | 3.18 | +0.22 |
| hold_contact_loss | postDistMoved | 55.14 | 49.27 | -5.86 |
| hold_contact_loss | reacqAfterLoss | 0.12 | 0.00 | -0.12 |
| hold_contact_loss | pinnedFrac | 0.00 | 0.00 | +0.00 |
| buried_order_compat | preAttack | 0.88 | 0.88 | +0.00 |
| buried_order_compat | attackClaimed | 0.88 | 0.88 | +0.00 |
| buried_order_compat | buriedSurvived | 0.12 | 0.12 | +0.00 |
| buried_order_compat | progressEast | -0.46 | -12.26 | -11.80 |
| buried_order_compat | goalDistEnd | 45.65 | 57.42 | +11.77 |
| player_engage_compat | preAttack | 0.62 | 0.75 | +0.12 |
| player_engage_compat | attackFrac | 0.99 | 1.00 | +0.01 |
| player_engage_compat | sampledBlue | 0.00 | 0.00 | +0.00 |
| player_engage_compat | interruptions | 0.00 | 0.00 | +0.00 |
| player_engage_compat | neverPinned | 1.00 | 1.00 | +0.00 |
| player_engage_compat | fsZeroFrac | 0.00 | 0.00 | +0.00 |
| player_engage_compat | movedAway | 0.00 | 1.14 | +1.14 |

## bench_attack_codex

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| attack_openings_codex | shots | 21.94 | 12.94 | -9.00 |
| attack_openings_codex | links | 6.44 | 3.81 | -2.62 |
| attack_openings_codex | protected | 1.12 | 1.38 | +0.25 |
| attack_openings_codex | sight | 4.19 | 4.08 | -0.11 |
| attack_openings_codex | screen | 5.16 | 5.35 | +0.20 |
| attack_openings_codex | joint | 1.44 | 1.55 | +0.11 |
| attack_openings_codex | openStill | 1.92 | 1.68 | -0.24 |
| attack_openings_codex | pause | 0.00 | 0.00 | +0.00 |
| attack_openings_codex | attack | 5.09 | 5.16 | +0.07 |
| attack_openings_codex | drift | 4.12 | 3.40 | -0.72 |
| attack_openings_codex | contact | 3.69 (14/16) | 7.38 (15/16) | +3.69 |
| attack_openings_codex | gain | 17.16 | 12.10 | -5.05 |
