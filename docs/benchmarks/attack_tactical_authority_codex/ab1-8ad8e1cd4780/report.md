# bCombat A/B benchmark

- Artifact manifest v1 · ab1-8ad8e1cd4780 · c7872820a5ec8ca5f42f27ff7b3f6b747977cac726221f036d14cb6c970cd9a1
- **base**: `Git build` (ceb886e9e97ce8be49ad704b229d7687ddd8e11e)
- **head**: `Git build` (a5a92aaaab78077cdceb599941b1e0d38af27313)
- Benchmarks: bench_cover_hold, bench_cover_reassessment, bench_hold_posture, bench_fighting_from_cover, bench_advance, bench_attack, bench_attack_codex. 3 repeat(s) and 9 container(s) per build, 631 s wall clock.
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
| squad_leader_moves | tHold | 6.27 | 6.40 | +0.12 |
| squad_leader_moves | tRelease | 12.97 | 12.97 | +0.00 |
| squad_leader_moves | releasedUnderFire | 0.00 | 0.00 | +0.00 |
| squad_leader_moves | releaseReason | threat_lost×12 | threat_lost×12 |  |
| squad_leader_moves | exposedDuringFire | 1.00 | 1.00 | +0.00 |
| squad_leader_moves | exposedAfter | 0.53 | 0.40 | -0.13 |
| squad_leader_moves | tRejoin | 24.88 (9/12) | 22.09 (7/12) | -2.79 |
| squad_leader_moves | endDistLeader | 6.21 | 8.69 | +2.48 |
| squad_leader_moves | rejoined | 0.83 | 0.50 | -0.33 |
| squad_leader_moves | endStop | 0.00 | 0.00 | +0.00 |
| squad_leader_moves | leaderMoved | 22.60 | 24.57 | +1.98 |

## bench_cover_reassessment

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| member_damage | caps | 0.33 | 2.33 | +2.00 |
| member_damage | holds | 6.33 | 21.00 | +14.67 |
| member_damage | tracked | 4.67 | 15.67 | +11.00 |
| member_damage | offers | 0.33 | 1.00 | +0.67 |
| member_damage | scored | 0.33 | 0.00 | -0.33 |
| member_damage | checks | 1.00 | 1.00 | +0.00 |
| member_damage | costMs | 0.00 | 0.33 | +0.33 |
| member_damage | recover | 0.33 | 0.00 | -0.33 |
| member_damage | fight | 0.00 | 0.00 | +0.00 |
| member_damage | extra | 2.72 | 0.00 | -2.72 |
| member_damage | extraDrop | 2.67 | 0.00 | -2.67 |
| member_damage | extraJoint | 0.00 | 0.00 | +0.00 |
| member_damage | extraLinks | 0.00 | 0.00 | +0.00 |
| member_damage | extraShots | 0.00 | 0.00 | +0.00 |
| member_damage | trips | 12.00 | 28.33 | +16.33 |
| member_damage | again | 0.33 | 7.67 | +7.33 |
| member_damage | open | 239.81 | 345.68 | +105.87 |
| member_damage | earlyOpen | 81.56 | 81.24 | -0.32 |
| member_damage | leaderOpen | 28.18 | 33.82 | +5.63 |
| member_damage | chest | 155.95 | 196.14 | +40.19 |
| member_damage | screen | 156.93 | 356.70 | +199.77 |
| member_damage | observed | 431.69 | 749.33 | +317.64 |
| member_damage | joint | 2.36 | 3.22 | +0.86 |
| member_damage | sight | 122.36 | 156.63 | +34.27 |
| member_damage | recovered | 82.33 | 233.33 | +151.00 |
| member_damage | shots | 85.00 | 93.33 | +8.33 |
| member_damage | links | 17.00 | 15.00 | -2.00 |
| member_damage | screenLinks | 0.33 | 1.33 | +1.00 |
| member_damage | hits | 4.33 | 6.00 | +1.67 |
| member_damage | gain | 1453.35 | 816.02 | -637.32 |
| member_damage | stops | 0.33 | 0.33 | +0.00 |
| member_damage | blueDeaths | 1.33 | 1.67 | +0.33 |
| member_damage | redDeaths | 5.67 | 5.00 | -0.67 |
| member_damage | flankOrder | 1.00 | 1.00 | +0.00 |
| member_damage | flankMoved | 1.00 | 0.67 | -0.33 |
| member_damage | shooters | 11.00 | 10.67 | -0.33 |
| member_damage | contributors | 7.67 | 7.33 | -0.33 |
| member_damage | gap | 389.74 | 364.41 | -25.33 |
| member_damage | heldOrder | 0.33 | 0.33 | +0.00 |
| member_damage | ordered | 1.00 | 1.00 | +0.00 |
| member_damage | turn | 1.00 | 1.00 | +0.00 |
| member_damage | privateAlive | 1.00 | 0.67 | -0.33 |
| member_damage | turnAlive | 1.00 | 1.00 | +0.00 |
| member_damage | privatePlan | 1.00 | 1.00 (2/3) | +0.00 |
| member_damage | privateGain | 144.06 | 159.80 (2/3) | +15.75 |
| member_damage | turnPlan | 1.00 | 1.00 | +0.00 |
| member_damage | turnGain | 104.68 | 98.46 | -6.22 |
| member_damage | leaderGain | 135.30 | 94.46 | -40.84 |
| member_recovery | caps | 1.00 | 1.00 | +0.00 |
| member_recovery | holds | 0.00 | 0.00 | +0.00 |
| member_recovery | tracked | 0.00 | 0.00 | +0.00 |
| member_recovery | offers | 1.00 | 1.00 | +0.00 |
| member_recovery | scored | 1.00 | 1.00 | +0.00 |
| member_recovery | checks | 4.67 | 4.00 | -0.67 |
| member_recovery | costMs | 1.56 | 1.33 | -0.22 |
| member_recovery | recover | 1.00 | 1.00 | +0.00 |
| member_recovery | fight | 0.00 | 0.00 | +0.00 |
| member_recovery | extra | 9.90 | 9.87 | -0.04 |
| member_recovery | extraDrop | 13.00 | 12.67 | -0.33 |
| member_recovery | extraJoint | 0.00 | 0.00 | +0.00 |
| member_recovery | extraLinks | 0.00 | 0.00 | +0.00 |
| member_recovery | extraShots | 6.78 | 11.22 | +4.44 |
| member_recovery | trips | 0.00 | 0.00 | +0.00 |
| member_recovery | again | 0.00 | 0.00 | +0.00 |
| member_recovery | open | 17.89 | 22.79 | +4.90 |
| member_recovery | earlyOpen | 0.00 | 0.00 | +0.00 |
| member_recovery | leaderOpen | 0.00 | 0.00 | +0.00 |
| member_recovery | chest | 17.91 | 22.79 | +4.88 |
| member_recovery | screen | 17.04 | 12.18 | -4.85 |
| member_recovery | observed | 35.00 | 35.00 | +0.00 |
| member_recovery | joint | 0.08 | 0.02 | -0.06 |
| member_recovery | sight | 17.37 | 21.48 | +4.10 |
| member_recovery | recovered | 20.22 | 16.00 | -4.22 |
| member_recovery | shots | 30.44 | 44.11 | +13.67 |
| member_recovery | links | 7.56 | 12.56 | +5.00 |
| member_recovery | screenLinks | 0.00 | 0.00 | +0.00 |
| member_recovery | hits | 0.00 | 0.00 | +0.00 |
| member_recovery | gain | 1.68 | 9.55 | +7.88 |
| member_recovery | stops | 0.00 | 0.00 | +0.00 |
| member_recovery | level10 | 52.00 | 52.00 | +0.00 |
| member_recovery | release | 10.00 | 10.00 | -0.01 |
| member_recovery | finalLevel | 32.33 | 33.56 | +1.22 |
| member_recovery | acquired | 1.00 | 1.00 | +0.00 |
| member_recovery | settled | 1.00 | 1.00 | +0.00 |
| member_recovery | screenStart | 1.00 | 1.00 | +0.00 |
| member_recovery | cross | 13.21 | 12.29 | -0.92 |
| member_recovery | crossLevel | 48.44 | 49.00 | +0.56 |

## bench_hold_posture

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| hold_lanes | role | attack×3, low×3, moved×3, opposed×3, order×3, renew×3, rise×3, wall×3 | attack×3, low×3, moved×3, opposed×3, order×3, renew×3, rise×3, wall×3 |  |
| hold_lanes | held | 1.00 | 1.00 | +0.00 |
| hold_lanes | tHold | 2.58 | 2.55 | -0.03 |
| hold_lanes | releaseReason | threat_lost×17, new_order×3, leader_moved_off×2, max_hold_reached×2 | threat_lost×16, max_hold_reached×4, new_order×3, leader_moved_off×1 |  |
| hold_lanes | tRelease | 19.18 | 20.63 | +1.45 |
| hold_lanes | holdS | 20.48 | 22.64 | +2.16 |
| hold_lanes | jointS | 0.29 | 0.29 | +0.00 |
| hold_lanes | coverViewS | 5.16 | 5.74 | +0.58 |
| hold_lanes | obsS | 6.64 | 9.24 | +2.60 |
| hold_lanes | blindS | 13.04 | 13.40 | +0.36 |
| hold_lanes | exposedHoldS | 6.50 | 8.95 | +2.45 |
| hold_lanes | exposedStillS | 23.62 | 25.26 | +1.65 |
| hold_lanes | upHoldS | 2.94 | 2.97 | +0.03 |
| hold_lanes | upPressS | 0.07 | 0.00 | -0.07 |
| hold_lanes | peekS | 2.72 | 3.28 | +0.57 |
| hold_lanes | driftMax | 2.34 | 2.20 | -0.15 |
| hold_lanes | stanceChanges | 2.08 | 2.54 | +0.46 |
| hold_lanes | peekEnters | 1.17 | 1.08 | -0.08 |
| hold_lanes | shots | 42.67 | 47.58 | +4.92 |
| hold_lanes | screenHits | 0.00 | 0.00 | +0.00 |
| hold_lanes | otherHits | 22.67 | 25.62 | +2.96 |
| hold_lanes | enemyShots | 15.25 | 15.75 | +0.50 |
| hold_lanes | tView | 12.03 (20/24) | 9.46 (17/24) | -2.57 |
| hold_lanes | eventAt | 34.10 (3/24) | 34.03 (3/24) | -0.07 |
| hold_lanes | eventBlind | 0.00 (3/24) | 0.00 (3/24) | +0.00 |
| hold_lanes | tShot | 23.41 (9/24) | 18.66 (9/24) | -4.76 |
| hold_lanes | afterEventPeeks | 1.33 (12/24) | 1.08 (12/24) | -0.25 |
| hold_lanes | afterEventUpS | 7.88 (12/24) | 5.90 (12/24) | -1.98 |
| hold_lanes | orderMoved | 8.57 (3/24) | 15.17 (3/24) | +6.60 |
| hold_lanes | tOrderMove | 2.47 (3/24) | 1.97 (3/24) | -0.50 |
| hold_lanes | orderInLook | 0.67 (3/24) | 1.00 (3/24) | +0.33 |
| hold_lanes | endClaim | 0.25 | 0.21 | -0.04 |
| hold_lanes | seenAtStart | 1.00 | 1.00 | +0.00 |
| hold_lanes | asked | 1.00 | 1.00 | +0.00 |

## bench_fighting_from_cover

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| hold_geometry | role | attack_and_order×3, edge_productive×3, low_productive×3, rise_short_window×3, rise_sustained×3, tall_blocked×3, unseen_mover×3 | attack_and_order×3, edge_productive×3, low_productive×3, rise_short_window×3, rise_sustained×3, tall_blocked×3, unseen_mover×3 |  |
| hold_geometry | samples | 369.95 | 371.76 | +1.81 |
| hold_geometry | arrived | 1.00 | 1.00 | +0.00 |
| hold_geometry | joint | 0.13 | 0.13 | -0.00 |
| hold_geometry | screen | 0.46 | 0.45 | -0.00 |
| hold_geometry | partial | 0.17 | 0.17 | +0.00 |
| hold_geometry | shoulders | 0.33 | 0.32 | -0.01 |
| hold_geometry | exposed | 0.34 | 0.34 | +0.00 |
| hold_geometry | stationaryOpen | 0.48 | 0.49 | +0.01 |
| hold_geometry | blindActionable | 0.42 | 0.42 | +0.00 |
| hold_geometry | crouchFrac | 0.84 | 0.81 | -0.03 |
| hold_geometry | standFrac | 0.06 | 0.06 | +0.01 |
| hold_geometry | proneFrac | 0.10 | 0.12 | +0.02 |
| hold_geometry | holdFrac | 0.64 | 0.64 | +0.00 |
| hold_geometry | attackFrac | 0.12 | 0.13 | +0.01 |
| hold_geometry | stanceChanges | 4.14 | 4.95 | +0.81 |
| hold_geometry | peekChanges | 1.24 | 1.33 | +0.10 |
| hold_geometry | shots | 33.24 | 34.10 | +0.86 |
| hold_geometry | lateShots | 31.10 | 31.86 | +0.76 |
| hold_geometry | screenShots | 9.33 | 9.43 | +0.10 |
| hold_geometry | screenHits | 5.86 | 5.24 | -0.62 |
| hold_geometry | screen2Shots | 10.24 | 10.33 | +0.10 |
| hold_geometry | screen2Hits | 6.43 | 5.71 | -0.71 |
| hold_geometry | otherHits | 13.71 | 13.24 | -0.48 |
| hold_geometry | firstShot | 12.51 (18/21) | 11.85 (18/21) | -0.66 |
| hold_geometry | firstRise | 7.44 (10/21) | 11.37 (11/21) | +3.93 |
| hold_geometry | firstReacq | 7.58 (16/21) | 7.38 (16/21) | -0.21 |
| hold_geometry | reacqCount | 1.62 | 1.67 | +0.05 |
| hold_geometry | orderProgress | 4.13 (3/21) | 1.67 (3/21) | -2.46 |
| hold_geometry | adjustedEnd | 0.00 | 0.00 | +0.00 |

## bench_advance

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| advance_full | wAdvance | 53.80 | 44.42 | -9.38 |
| advance_full | wLeadAdv | 70.22 | 60.28 | -9.93 |
| advance_full | wStill | 0.62 | 0.69 | +0.06 |
| advance_full | wPaused | 0.02 | 0.05 | +0.03 |
| advance_full | wShots | 17.63 | 20.78 | +3.15 |
| advance_full | wExposed | 0.20 | 0.22 | +0.03 |
| advance_full | wExpStill | 0.12 | 0.16 | +0.03 |
| advance_full | wIdle | 0.34 | 0.36 | +0.02 |
| advance_full | wSlotGap | 8.50 | 6.72 | -1.78 |
| advance_full | wSlotFar | 0.09 | 0.03 | -0.06 |
| advance_full | wScreened | 0.60 | 0.56 | -0.04 |
| advance_full | wReleases | 2.50 | 1.33 | -1.17 |
| advance_full | wResumed | 1.33 | 1.17 | -0.17 |
| advance_full | eShots | 6.98 | 6.90 | -0.08 |
| advance_normal_damage | wAdvance | 61.82 | 45.68 | -16.13 |
| advance_normal_damage | wLeadAdv | 80.80 | 58.98 | -21.82 |
| advance_normal_damage | wStill | 0.65 | 0.69 | +0.05 |
| advance_normal_damage | wPaused | 0.03 | 0.05 | +0.02 |
| advance_normal_damage | wShots | 13.38 | 20.62 | +7.23 |
| advance_normal_damage | wExposed | 0.19 | 0.22 | +0.03 |
| advance_normal_damage | wExpStill | 0.12 | 0.16 | +0.04 |
| advance_normal_damage | wIdle | 0.42 | 0.38 | -0.04 |
| advance_normal_damage | wSlotGap | 9.32 | 6.88 | -2.43 |
| advance_normal_damage | wSlotFar | 0.10 | 0.04 | -0.06 |
| advance_normal_damage | wScreened | 0.65 | 0.58 | -0.07 |
| advance_normal_damage | wReleases | 2.67 | 1.50 | -1.17 |
| advance_normal_damage | wResumed | 1.83 | 1.17 | -0.67 |
| advance_normal_damage | eShots | 6.55 | 7.35 | +0.80 |
| advance_normal_damage | wAlive | 5.33 | 5.33 | +0.00 |
| advance_normal_damage | eAlive | 2.67 | 3.00 | +0.33 |

## bench_attack

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| attack_red | wAdvance | 41.85 | 37.87 | -3.98 |
| attack_red | wAttack | 0.87 | 0.73 | -0.14 |
| attack_red | wExposed | 0.31 | 0.28 | -0.04 |
| attack_red | wAtkExpSt | 0.16 | 0.13 | -0.03 |
| attack_red | wIdle | 0.21 | 0.30 | +0.08 |
| attack_red | wCovMove | 0.67 | 0.89 | +0.22 |
| attack_red | wCovArr | 0.45 | 0.69 | +0.25 |
| attack_red | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red | wCovLost | 0.14 | 0.06 | -0.08 |
| attack_red | wDecPress | 3.72 | 2.58 | -1.14 |
| attack_red | wDecCover | 0.50 | 0.78 | +0.28 |
| attack_red | wNoCmd | 0.11 | 0.19 | +0.08 |
| attack_red | wIdleHold | 0.02 | 0.03 | +0.02 |
| attack_red | wAlert | 33.12 | 31.02 | -2.10 |
| attack_red | wSupHigh | 0.00 | 0.01 | +0.01 |
| attack_red | wLostShare | 0.14 | 0.07 | -0.07 |
| attack_red | wLostSec | 2.25 | 0.95 | -1.30 |
| attack_red | wDragSec | 0.77 | 0.65 | -0.12 |
| attack_red | wShots | 22.88 | 19.63 | -3.25 |
| attack_red | eShots | 17.93 | 21.58 | +3.65 |
| attack_red_damage | wAdvance | 23.18 | 27.32 | +4.13 |
| attack_red_damage | wAttack | 0.81 | 0.79 | -0.02 |
| attack_red_damage | wExposed | 0.35 | 0.33 | -0.02 |
| attack_red_damage | wAtkExpSt | 0.18 | 0.16 | -0.02 |
| attack_red_damage | wIdle | 0.26 | 0.27 | +0.01 |
| attack_red_damage | wCovMove | 0.61 | 0.47 | -0.14 |
| attack_red_damage | wCovArr | 0.39 | 0.33 | -0.06 |
| attack_red_damage | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_damage | wCovLost | 0.08 | 0.11 | +0.03 |
| attack_red_damage | wDecPress | 4.58 | 3.97 | -0.61 |
| attack_red_damage | wDecCover | 0.58 | 0.30 | -0.28 |
| attack_red_damage | wNoCmd | 0.17 | 0.16 | -0.01 |
| attack_red_damage | wIdleHold | 0.02 | 0.02 | +0.00 |
| attack_red_damage | wAlert | 31.10 | 30.48 | -0.62 |
| attack_red_damage | wSupHigh | 0.00 | 0.01 | +0.00 |
| attack_red_damage | wLostShare | 0.12 (5/6) | 0.15 | +0.03 |
| attack_red_damage | wLostSec | 1.68 | 1.42 | -0.27 |
| attack_red_damage | wDragSec | 0.50 | 0.38 | -0.12 |
| attack_red_damage | wShots | 15.83 | 15.83 | +0.00 |
| attack_red_damage | eShots | 18.23 | 21.07 | +2.83 |
| attack_red_damage | wAlive | 5.17 | 5.17 | +0.00 |
| attack_red_damage | eAlive | 3.83 | 3.50 | -0.33 |
| attack_red_heavy | wAdvance | 15.03 | 13.37 | -1.67 |
| attack_red_heavy | wAttack | 0.67 | 0.65 | -0.02 |
| attack_red_heavy | wExposed | 0.49 | 0.49 | +0.01 |
| attack_red_heavy | wAtkExpSt | 0.18 | 0.20 | +0.02 |
| attack_red_heavy | wIdle | 0.23 | 0.26 | +0.02 |
| attack_red_heavy | wCovMove | 0.53 | 0.64 | +0.11 |
| attack_red_heavy | wCovArr | 0.11 | 0.36 | +0.25 |
| attack_red_heavy | wCovRepl | 0.03 | 0.00 | -0.03 |
| attack_red_heavy | wCovLost | 0.17 | 0.14 | -0.03 |
| attack_red_heavy | wDecPress | 7.78 | 6.72 | -1.06 |
| attack_red_heavy | wDecCover | 0.39 | 0.61 | +0.22 |
| attack_red_heavy | wNoCmd | 0.29 | 0.29 | -0.01 |
| attack_red_heavy | wIdleHold | 0.00 | 0.04 | +0.03 |
| attack_red_heavy | wAlert | 42.90 | 41.48 | -1.42 |
| attack_red_heavy | wSupHigh | 0.05 | 0.07 | +0.03 |
| attack_red_heavy | wLostShare | 0.67 (4/6) | 0.20 (5/6) | -0.47 |
| attack_red_heavy | wLostSec | 2.90 | 1.97 | -0.93 |
| attack_red_heavy | wDragSec | 0.53 | 0.35 | -0.18 |
| attack_red_heavy | wShots | 24.03 | 18.73 | -5.30 |
| attack_red_heavy | eShots | 27.37 | 30.32 | +2.95 |
| attack_red_heavy | wAlive | 3.17 | 3.50 | +0.33 |
| attack_red_heavy | eAlive | 2.83 | 4.00 | +1.17 |

## bench_attack_codex

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| attack_openings_codex | shots | 15.62 | 17.75 | +2.12 |
| attack_openings_codex | links | 4.96 | 5.79 | +0.83 |
| attack_openings_codex | protected | 1.62 | 1.75 | +0.12 |
| attack_openings_codex | sight | 4.19 | 4.16 | -0.03 |
| attack_openings_codex | screen | 5.49 | 5.63 | +0.15 |
| attack_openings_codex | joint | 1.83 | 1.98 | +0.15 |
| attack_openings_codex | openStill | 1.57 | 1.55 | -0.02 |
| attack_openings_codex | pause | 0.00 | 0.30 | +0.30 |
| attack_openings_codex | attack | 4.00 | 4.16 | +0.16 |
| attack_openings_codex | drift | 3.34 | 2.78 | -0.56 |
| attack_openings_codex | contact | 5.89 (22/24) | 5.25 | -0.63 |
| attack_openings_codex | gain | 17.57 | 11.48 | -6.08 |
