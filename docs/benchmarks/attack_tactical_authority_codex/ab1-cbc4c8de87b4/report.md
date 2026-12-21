# bCombat A/B benchmark

- Artifact manifest v1 · ab1-cbc4c8de87b4 · 7bba5fb47b33cbc7e2903caa099ca39fd9d606988f3476ba7e0f8c936b42c007
- **base**: `Git build` (ceb886e9e97ce8be49ad704b229d7687ddd8e11e)
- **head**: `Git build` (2491600333c775145ffb80d8e8e340b7844422be)
- Benchmarks: bench_cover_hold, bench_cover_reassessment, bench_hold_posture, bench_fighting_from_cover, bench_advance, bench_attack, bench_attack_codex. 3 repeat(s) and 9 container(s) per build, 695 s wall clock.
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
| squad_leader_moves | tHold | 6.45 | 6.33 | -0.12 |
| squad_leader_moves | tRelease | 13.03 | 12.97 | -0.06 |
| squad_leader_moves | releasedUnderFire | 0.00 | 0.00 | +0.00 |
| squad_leader_moves | releaseReason | threat_lost×12 | threat_lost×12 |  |
| squad_leader_moves | exposedDuringFire | 1.00 | 1.00 | +0.00 |
| squad_leader_moves | exposedAfter | 0.40 | 0.48 | +0.07 |
| squad_leader_moves | tRejoin | 23.75 (8/12) | 26.60 (4/12) | +2.85 |
| squad_leader_moves | endDistLeader | 6.56 | 6.88 | +0.32 |
| squad_leader_moves | rejoined | 0.92 | 0.83 | -0.08 |
| squad_leader_moves | endStop | 0.00 | 0.00 | +0.00 |
| squad_leader_moves | leaderMoved | 23.24 | 22.83 | -0.41 |

## bench_cover_reassessment

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| member_damage | caps | 4.67 | 0.33 | -4.33 |
| member_damage | holds | 18.33 | 22.33 | +4.00 |
| member_damage | tracked | 12.67 | 16.67 | +4.00 |
| member_damage | offers | 2.00 | 0.00 | -2.00 |
| member_damage | scored | 0.67 | 0.00 | -0.67 |
| member_damage | checks | 2.00 | 0.00 | -2.00 |
| member_damage | costMs | 1.00 | 0.00 | -1.00 |
| member_damage | recover | 0.00 | 0.00 | +0.00 |
| member_damage | fight | 0.00 | 0.00 | +0.00 |
| member_damage | extra | 0.00 | 0.00 | +0.00 |
| member_damage | extraDrop | 0.00 | 0.00 | +0.00 |
| member_damage | extraJoint | 0.00 | 0.00 | +0.00 |
| member_damage | extraLinks | 0.00 | 0.00 | +0.00 |
| member_damage | extraShots | 0.00 | 0.00 | +0.00 |
| member_damage | trips | 28.00 | 29.33 | +1.33 |
| member_damage | again | 5.33 | 10.00 | +4.67 |
| member_damage | open | 346.81 | 375.41 | +28.60 |
| member_damage | earlyOpen | 83.24 | 80.45 | -2.78 |
| member_damage | leaderOpen | 39.79 | 37.60 | -2.19 |
| member_damage | chest | 197.08 | 239.73 | +42.65 |
| member_damage | screen | 442.77 | 391.06 | -51.71 |
| member_damage | observed | 849.40 | 825.12 | -24.28 |
| member_damage | joint | 10.42 | 3.64 | -6.77 |
| member_damage | sight | 220.70 | 197.53 | -23.17 |
| member_damage | recovered | 330.00 | 203.00 | -127.00 |
| member_damage | shots | 98.33 | 129.00 | +30.67 |
| member_damage | links | 12.00 | 20.67 | +8.67 |
| member_damage | screenLinks | 0.00 | 0.67 | +0.67 |
| member_damage | hits | 11.67 | 3.67 | -8.00 |
| member_damage | gain | 242.51 | 649.17 | +406.66 |
| member_damage | stops | 0.33 | 0.00 | -0.33 |
| member_damage | blueDeaths | 3.67 | 0.67 | -3.00 |
| member_damage | redDeaths | 2.67 | 6.00 | +3.33 |
| member_damage | flankOrder | 1.00 | 1.00 | +0.00 |
| member_damage | flankMoved | 1.00 | 1.00 | +0.00 |
| member_damage | shooters | 11.33 | 11.33 | +0.00 |
| member_damage | contributors | 7.33 | 8.00 | +0.67 |
| member_damage | gap | 192.55 | 426.50 | +233.95 |
| member_damage | heldOrder | 0.67 | 0.33 | -0.33 |
| member_damage | ordered | 1.00 | 1.00 | +0.00 |
| member_damage | turn | 0.67 | 1.00 | +0.33 |
| member_damage | privateAlive | 1.00 | 1.00 | +0.00 |
| member_damage | turnAlive | 0.67 | 1.00 | +0.33 |
| member_damage | privatePlan | 0.67 | 1.00 | +0.33 |
| member_damage | privateGain | 20.14 | 157.12 | +136.97 |
| member_damage | turnPlan | 1.00 (2/3) | 1.00 | +0.00 |
| member_damage | turnGain | 29.17 (2/3) | 128.07 | +98.90 |
| member_damage | leaderGain | 30.36 | 82.48 | +52.12 |
| member_recovery | caps | 1.00 | 1.00 | +0.00 |
| member_recovery | holds | 0.00 | 0.00 | +0.00 |
| member_recovery | tracked | 0.00 | 0.00 | +0.00 |
| member_recovery | offers | 1.00 | 1.00 | +0.00 |
| member_recovery | scored | 1.00 | 1.00 | +0.00 |
| member_recovery | checks | 4.00 | 4.33 | +0.33 |
| member_recovery | costMs | 1.00 | 1.22 | +0.22 |
| member_recovery | recover | 1.00 | 1.00 | +0.00 |
| member_recovery | fight | 0.00 | 0.00 | +0.00 |
| member_recovery | extra | 9.85 | 9.86 | +0.01 |
| member_recovery | extraDrop | 13.00 | 13.00 | +0.00 |
| member_recovery | extraJoint | 0.00 | 0.00 | +0.00 |
| member_recovery | extraLinks | 0.00 | 0.00 | +0.00 |
| member_recovery | extraShots | 7.78 | 6.89 | -0.89 |
| member_recovery | trips | 0.00 | 0.00 | +0.00 |
| member_recovery | again | 0.00 | 0.00 | +0.00 |
| member_recovery | open | 14.97 | 12.50 | -2.47 |
| member_recovery | earlyOpen | 0.00 | 0.00 | +0.00 |
| member_recovery | leaderOpen | 0.00 | 0.00 | +0.00 |
| member_recovery | chest | 14.97 | 12.50 | -2.47 |
| member_recovery | screen | 20.01 | 22.48 | +2.47 |
| member_recovery | observed | 35.00 | 35.00 | +0.00 |
| member_recovery | joint | 0.02 | 0.08 | +0.06 |
| member_recovery | sight | 14.92 | 12.29 | -2.63 |
| member_recovery | recovered | 23.11 | 25.44 | +2.33 |
| member_recovery | shots | 29.00 | 24.33 | -4.67 |
| member_recovery | links | 7.78 | 6.11 | -1.67 |
| member_recovery | screenLinks | 0.00 | 0.00 | +0.00 |
| member_recovery | hits | 0.00 | 0.00 | +0.00 |
| member_recovery | gain | -0.67 | -4.44 | -3.77 |
| member_recovery | stops | 0.00 | 0.00 | +0.00 |
| member_recovery | level10 | 52.00 | 52.00 | +0.00 |
| member_recovery | release | 10.01 | 9.99 | -0.01 |
| member_recovery | finalLevel | 31.89 | 31.11 | -0.78 |
| member_recovery | acquired | 1.00 | 1.00 | +0.00 |
| member_recovery | settled | 1.00 | 1.00 | +0.00 |
| member_recovery | screenStart | 1.00 | 1.00 | +0.00 |
| member_recovery | cross | 13.12 | 13.25 | +0.13 |
| member_recovery | crossLevel | 48.22 | 48.22 | +0.00 |

## bench_hold_posture

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| hold_lanes | role | attack×3, low×3, moved×3, opposed×3, order×3, renew×3, rise×3, wall×3 | attack×3, low×3, moved×3, opposed×3, order×3, renew×3, rise×3, wall×3 |  |
| hold_lanes | held | 1.00 | 1.00 | +0.00 |
| hold_lanes | tHold | 2.52 | 2.54 | +0.02 |
| hold_lanes | releaseReason | threat_lost×15, leader_moved_off×3, max_hold_reached×3, new_order×3 | threat_lost×15, max_hold_reached×4, new_order×3, leader_moved_off×2 |  |
| hold_lanes | tRelease | 19.90 | 20.99 | +1.09 |
| hold_lanes | holdS | 23.99 | 21.10 | -2.89 |
| hold_lanes | jointS | 0.36 | 0.27 | -0.09 |
| hold_lanes | coverViewS | 6.37 | 5.01 | -1.35 |
| hold_lanes | obsS | 10.95 | 7.75 | -3.20 |
| hold_lanes | blindS | 13.05 | 12.36 | -0.68 |
| hold_lanes | exposedHoldS | 10.59 | 7.49 | -3.10 |
| hold_lanes | exposedStillS | 25.40 | 23.34 | -2.06 |
| hold_lanes | upHoldS | 3.43 | 2.45 | -0.98 |
| hold_lanes | upPressS | 0.12 | 0.00 | -0.12 |
| hold_lanes | peekS | 3.56 | 2.48 | -1.08 |
| hold_lanes | driftMax | 2.88 | 2.85 | -0.03 |
| hold_lanes | stanceChanges | 2.67 | 2.21 | -0.46 |
| hold_lanes | peekEnters | 1.29 | 1.00 | -0.29 |
| hold_lanes | shots | 47.38 | 45.25 | -2.12 |
| hold_lanes | screenHits | 0.00 | 0.00 | +0.00 |
| hold_lanes | otherHits | 23.92 | 24.17 | +0.25 |
| hold_lanes | enemyShots | 17.38 | 14.25 | -3.12 |
| hold_lanes | tView | 12.94 (21/24) | 7.51 (16/24) | -5.43 |
| hold_lanes | eventAt | 34.07 (3/24) | 34.03 (3/24) | -0.03 |
| hold_lanes | eventBlind | 0.00 (3/24) | 0.00 (3/24) | +0.00 |
| hold_lanes | tShot | 24.40 (13/24) | 12.71 (7/24) | -11.69 |
| hold_lanes | afterEventPeeks | 1.33 (12/24) | 0.92 (12/24) | -0.42 |
| hold_lanes | afterEventUpS | 8.11 (12/24) | 4.91 (12/24) | -3.20 |
| hold_lanes | orderMoved | 12.13 (3/24) | 13.03 (3/24) | +0.90 |
| hold_lanes | tOrderMove | 1.83 (3/24) | 2.37 (3/24) | +0.53 |
| hold_lanes | orderInLook | 1.00 (3/24) | 0.67 (3/24) | -0.33 |
| hold_lanes | endClaim | 0.25 | 0.21 | -0.04 |
| hold_lanes | seenAtStart | 1.00 | 1.00 | +0.00 |
| hold_lanes | asked | 1.00 | 1.00 | +0.00 |

## bench_fighting_from_cover

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| hold_geometry | role | attack_and_order×3, edge_productive×3, low_productive×3, rise_short_window×3, rise_sustained×3, tall_blocked×3, unseen_mover×3 | attack_and_order×3, edge_productive×3, low_productive×3, rise_short_window×3, rise_sustained×3, tall_blocked×3, unseen_mover×3 |  |
| hold_geometry | samples | 369.95 | 370.33 | +0.38 |
| hold_geometry | arrived | 1.00 | 1.00 | +0.00 |
| hold_geometry | joint | 0.13 | 0.09 | -0.04 |
| hold_geometry | screen | 0.43 | 0.43 | -0.00 |
| hold_geometry | partial | 0.18 | 0.19 | +0.01 |
| hold_geometry | shoulders | 0.30 | 0.30 | -0.00 |
| hold_geometry | exposed | 0.35 | 0.35 | +0.00 |
| hold_geometry | stationaryOpen | 0.50 | 0.50 | -0.00 |
| hold_geometry | blindActionable | 0.40 | 0.44 | +0.04 |
| hold_geometry | crouchFrac | 0.83 | 0.84 | +0.01 |
| hold_geometry | standFrac | 0.05 | 0.06 | +0.01 |
| hold_geometry | proneFrac | 0.13 | 0.10 | -0.03 |
| hold_geometry | holdFrac | 0.57 | 0.61 | +0.04 |
| hold_geometry | attackFrac | 0.13 | 0.12 | -0.00 |
| hold_geometry | stanceChanges | 3.76 | 4.24 | +0.48 |
| hold_geometry | peekChanges | 0.95 | 1.24 | +0.29 |
| hold_geometry | shots | 34.76 | 34.76 | +0.00 |
| hold_geometry | lateShots | 32.76 | 32.52 | -0.24 |
| hold_geometry | screenShots | 10.38 | 8.57 | -1.81 |
| hold_geometry | screenHits | 5.38 | 4.24 | -1.14 |
| hold_geometry | screen2Shots | 11.19 | 9.86 | -1.33 |
| hold_geometry | screen2Hits | 5.86 | 5.05 | -0.81 |
| hold_geometry | otherHits | 13.24 | 13.14 | -0.10 |
| hold_geometry | firstShot | 13.30 (18/21) | 12.27 (18/21) | -1.03 |
| hold_geometry | firstRise | 5.86 (8/21) | 6.99 (10/21) | +1.13 |
| hold_geometry | firstReacq | 10.23 (17/21) | 11.38 (18/21) | +1.15 |
| hold_geometry | reacqCount | 1.67 | 1.71 | +0.05 |
| hold_geometry | orderProgress | 1.14 (3/21) | 0.18 (3/21) | -0.96 |
| hold_geometry | adjustedEnd | 0.00 | 0.00 | +0.00 |

## bench_advance

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| advance_full | wAdvance | 50.58 | 53.75 | +3.17 |
| advance_full | wLeadAdv | 65.33 | 69.70 | +4.37 |
| advance_full | wStill | 0.64 | 0.67 | +0.04 |
| advance_full | wPaused | 0.03 | 0.03 | +0.00 |
| advance_full | wShots | 17.17 | 18.07 | +0.90 |
| advance_full | wExposed | 0.18 | 0.21 | +0.03 |
| advance_full | wExpStill | 0.12 | 0.15 | +0.03 |
| advance_full | wIdle | 0.36 | 0.39 | +0.03 |
| advance_full | wSlotGap | 8.23 | 7.92 | -0.32 |
| advance_full | wSlotFar | 0.08 | 0.04 | -0.04 |
| advance_full | wScreened | 0.64 | 0.62 | -0.01 |
| advance_full | wReleases | 1.67 | 0.67 | -1.00 |
| advance_full | wResumed | 1.50 | 0.33 | -1.17 |
| advance_full | eShots | 5.35 | 5.78 | +0.43 |
| advance_normal_damage | wAdvance | 61.03 | 51.53 | -9.50 |
| advance_normal_damage | wLeadAdv | 80.18 | 65.27 | -14.92 |
| advance_normal_damage | wStill | 0.64 | 0.68 | +0.04 |
| advance_normal_damage | wPaused | 0.03 | 0.02 | -0.01 |
| advance_normal_damage | wShots | 17.58 | 21.22 | +3.63 |
| advance_normal_damage | wExposed | 0.19 | 0.19 | +0.01 |
| advance_normal_damage | wExpStill | 0.13 | 0.14 | +0.01 |
| advance_normal_damage | wIdle | 0.35 | 0.36 | +0.01 |
| advance_normal_damage | wSlotGap | 8.93 | 7.92 | -1.02 |
| advance_normal_damage | wSlotFar | 0.09 | 0.06 | -0.04 |
| advance_normal_damage | wScreened | 0.61 | 0.63 | +0.02 |
| advance_normal_damage | wReleases | 2.50 | 1.67 | -0.83 |
| advance_normal_damage | wResumed | 1.50 | 1.33 | -0.17 |
| advance_normal_damage | eShots | 8.37 | 7.57 | -0.80 |
| advance_normal_damage | wAlive | 5.17 | 5.33 | +0.17 |
| advance_normal_damage | eAlive | 2.83 | 3.00 | +0.17 |

## bench_attack

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| attack_red | wAdvance | 44.78 | 38.62 | -6.17 |
| attack_red | wAttack | 0.84 | 0.76 | -0.08 |
| attack_red | wExposed | 0.31 | 0.31 | +0.00 |
| attack_red | wAtkExpSt | 0.16 | 0.14 | -0.01 |
| attack_red | wIdle | 0.24 | 0.28 | +0.04 |
| attack_red | wCovMove | 1.03 | 0.92 | -0.11 |
| attack_red | wCovArr | 0.92 | 0.78 | -0.14 |
| attack_red | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red | wCovLost | 0.08 | 0.06 | -0.03 |
| attack_red | wDecPress | 3.06 | 4.30 | +1.25 |
| attack_red | wDecCover | 0.92 | 0.75 | -0.17 |
| attack_red | wNoCmd | 0.13 | 0.17 | +0.04 |
| attack_red | wIdleHold | 0.03 | 0.06 | +0.02 |
| attack_red | wAlert | 32.13 | 29.93 | -2.20 |
| attack_red | wSupHigh | 0.00 | 0.00 | +0.00 |
| attack_red | wLostShare | 0.08 | 0.06 | -0.02 |
| attack_red | wLostSec | 1.57 | 0.78 | -0.78 |
| attack_red | wDragSec | 0.15 | 0.35 | +0.20 |
| attack_red | wShots | 20.05 | 18.65 | -1.40 |
| attack_red | eShots | 15.58 | 15.52 | -0.07 |
| attack_red_damage | wAdvance | 24.03 | 18.10 | -5.93 |
| attack_red_damage | wAttack | 0.82 | 0.83 | +0.01 |
| attack_red_damage | wExposed | 0.31 | 0.27 | -0.03 |
| attack_red_damage | wAtkExpSt | 0.14 | 0.14 | -0.00 |
| attack_red_damage | wIdle | 0.26 | 0.24 | -0.02 |
| attack_red_damage | wCovMove | 0.61 | 0.28 | -0.33 |
| attack_red_damage | wCovArr | 0.39 | 0.20 | -0.19 |
| attack_red_damage | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_damage | wCovLost | 0.06 | 0.03 | -0.03 |
| attack_red_damage | wDecPress | 2.89 | 2.92 | +0.03 |
| attack_red_damage | wDecCover | 0.44 | 0.22 | -0.22 |
| attack_red_damage | wNoCmd | 0.16 | 0.15 | -0.00 |
| attack_red_damage | wIdleHold | 0.02 | 0.01 | -0.01 |
| attack_red_damage | wAlert | 31.60 | 29.47 | -2.13 |
| attack_red_damage | wSupHigh | 0.00 | 0.01 | +0.01 |
| attack_red_damage | wLostShare | 0.20 | 0.07 (5/6) | -0.13 |
| attack_red_damage | wLostSec | 0.68 | 0.23 | -0.45 |
| attack_red_damage | wDragSec | 0.52 | 0.02 | -0.50 |
| attack_red_damage | wShots | 17.20 | 15.72 | -1.48 |
| attack_red_damage | eShots | 14.05 | 14.78 | +0.73 |
| attack_red_damage | wAlive | 4.33 | 5.17 | +0.83 |
| attack_red_damage | eAlive | 3.67 | 3.00 | -0.67 |
| attack_red_heavy | wAdvance | 20.48 | 18.00 | -2.48 |
| attack_red_heavy | wAttack | 0.67 | 0.62 | -0.05 |
| attack_red_heavy | wExposed | 0.47 | 0.45 | -0.02 |
| attack_red_heavy | wAtkExpSt | 0.20 | 0.18 | -0.03 |
| attack_red_heavy | wIdle | 0.27 | 0.21 | -0.06 |
| attack_red_heavy | wCovMove | 0.67 | 1.03 | +0.36 |
| attack_red_heavy | wCovArr | 0.36 | 0.58 | +0.22 |
| attack_red_heavy | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_heavy | wCovLost | 0.14 | 0.17 | +0.03 |
| attack_red_heavy | wDecPress | 5.08 | 5.83 | +0.75 |
| attack_red_heavy | wDecCover | 0.56 | 0.75 | +0.19 |
| attack_red_heavy | wNoCmd | 0.28 | 0.29 | +0.00 |
| attack_red_heavy | wIdleHold | 0.05 | 0.05 | +0.00 |
| attack_red_heavy | wAlert | 42.83 | 42.35 | -0.48 |
| attack_red_heavy | wSupHigh | 0.08 | 0.03 | -0.05 |
| attack_red_heavy | wLostShare | 0.20 | 0.24 | +0.03 |
| attack_red_heavy | wLostSec | 2.67 | 2.13 | -0.53 |
| attack_red_heavy | wDragSec | 0.77 | 0.27 | -0.50 |
| attack_red_heavy | wShots | 21.03 | 20.52 | -0.52 |
| attack_red_heavy | eShots | 24.68 | 28.65 | +3.97 |
| attack_red_heavy | wAlive | 2.33 | 2.50 | +0.17 |
| attack_red_heavy | eAlive | 3.83 | 3.83 | +0.00 |

## bench_attack_codex

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| attack_openings_codex | shots | 15.62 | 14.67 | -0.96 |
| attack_openings_codex | links | 5.08 | 5.08 | +0.00 |
| attack_openings_codex | protected | 1.62 | 1.62 | +0.00 |
| attack_openings_codex | sight | 4.24 | 4.34 | +0.10 |
| attack_openings_codex | screen | 5.62 | 5.49 | -0.13 |
| attack_openings_codex | joint | 2.01 | 2.01 | +0.00 |
| attack_openings_codex | openStill | 1.47 | 1.59 | +0.12 |
| attack_openings_codex | pause | 0.00 | 0.36 | +0.36 |
| attack_openings_codex | attack | 4.38 | 4.04 | -0.34 |
| attack_openings_codex | drift | 3.70 | 2.81 | -0.88 |
| attack_openings_codex | contact | 6.38 (21/24) | 6.91 (21/24) | +0.54 |
| attack_openings_codex | gain | 8.53 | 8.50 | -0.03 |
