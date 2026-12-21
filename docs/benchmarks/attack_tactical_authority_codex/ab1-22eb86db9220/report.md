# bCombat A/B benchmark

- Artifact manifest v1 · ab1-22eb86db9220 · fd5ef9d2b776ca14aac34fc46fb9d50630cc31fd83cfc483a150cf5b65328fde
- **base**: `Git build` (ceb886e9e97ce8be49ad704b229d7687ddd8e11e)
- **head**: `Git build` (ceb886e9e97ce8be49ad704b229d7687ddd8e11e)
- Benchmarks: bench_cover_hold, bench_cover_reassessment, bench_hold_posture, bench_fighting_from_cover, bench_advance, bench_attack, bench_attack_codex. 2 repeat(s) and 9 container(s) per build, 225 s wall clock.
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
| squad_leader_moves | tHold | 6.30 | 6.31 | +0.01 |
| squad_leader_moves | tRelease | 12.96 | 13.03 | +0.06 |
| squad_leader_moves | releasedUnderFire | 0.00 | 0.00 | +0.00 |
| squad_leader_moves | releaseReason | threat_lost×8 | threat_lost×8 |  |
| squad_leader_moves | exposedDuringFire | 1.00 | 1.00 | +0.00 |
| squad_leader_moves | exposedAfter | 0.51 | 0.39 | -0.12 |
| squad_leader_moves | tRejoin | 26.54 (5/8) | 19.70 (4/8) | -6.84 |
| squad_leader_moves | endDistLeader | 7.08 | 7.97 | +0.90 |
| squad_leader_moves | rejoined | 0.75 | 0.75 | +0.00 |
| squad_leader_moves | endStop | 0.00 | 0.00 | +0.00 |
| squad_leader_moves | leaderMoved | 22.46 | 22.74 | +0.28 |

## bench_cover_reassessment

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| member_damage | caps | 0.50 | 2.00 | +1.50 |
| member_damage | holds | 9.50 | 25.00 | +15.50 |
| member_damage | tracked | 5.00 | 17.00 | +12.00 |
| member_damage | offers | 0.00 | 1.00 | +1.00 |
| member_damage | scored | 0.00 | 0.50 | +0.50 |
| member_damage | checks | 0.00 | 2.00 | +2.00 |
| member_damage | costMs | 0.00 | 0.50 | +0.50 |
| member_damage | recover | 0.00 | 0.50 | +0.50 |
| member_damage | fight | 0.00 | 0.00 | +0.00 |
| member_damage | extra | 0.00 | 3.93 | +3.93 |
| member_damage | extraDrop | 0.00 | 4.50 | +4.50 |
| member_damage | extraJoint | 0.00 | 0.00 | +0.00 |
| member_damage | extraLinks | 0.00 | 0.00 | +0.00 |
| member_damage | extraShots | 0.00 | 0.00 | +0.00 |
| member_damage | trips | 13.50 | 37.00 | +23.50 |
| member_damage | again | 3.00 | 8.50 | +5.50 |
| member_damage | open | 286.11 | 404.89 | +118.78 |
| member_damage | earlyOpen | 86.53 | 81.30 | -5.22 |
| member_damage | leaderOpen | 28.23 | 39.26 | +11.04 |
| member_damage | chest | 180.15 | 251.87 | +71.72 |
| member_damage | screen | 182.85 | 453.37 | +270.53 |
| member_damage | observed | 500.50 | 935.17 | +434.67 |
| member_damage | joint | 2.26 | 5.76 | +3.50 |
| member_damage | sight | 142.60 | 242.49 | +99.90 |
| member_damage | recovered | 122.00 | 321.00 | +199.00 |
| member_damage | shots | 79.00 | 114.50 | +35.50 |
| member_damage | links | 15.50 | 16.00 | +0.50 |
| member_damage | screenLinks | 1.00 | 0.50 | -0.50 |
| member_damage | hits | 9.50 | 15.00 | +5.50 |
| member_damage | gain | 962.57 | 193.68 | -768.90 |
| member_damage | stops | 0.00 | 0.00 | +0.00 |
| member_damage | blueDeaths | 2.50 | 3.50 | +1.00 |
| member_damage | redDeaths | 4.50 | 4.00 | -0.50 |
| member_damage | flankOrder | 1.00 | 1.00 | +0.00 |
| member_damage | flankMoved | 1.00 | 1.00 | +0.00 |
| member_damage | shooters | 11.50 | 12.00 | +0.50 |
| member_damage | contributors | 7.00 | 7.00 | +0.00 |
| member_damage | gap | 496.53 | 184.94 | -311.58 |
| member_damage | heldOrder | 0.50 | 1.00 | +0.50 |
| member_damage | ordered | 1.00 | 1.00 | +0.00 |
| member_damage | turn | 1.00 | 1.00 | +0.00 |
| member_damage | privateAlive | 1.00 | 1.00 | +0.00 |
| member_damage | turnAlive | 1.00 | 1.00 | +0.00 |
| member_damage | privatePlan | 1.00 | 1.00 | +0.00 |
| member_damage | privateGain | 103.59 | 40.91 | -62.68 |
| member_damage | turnPlan | 1.00 | 1.00 | +0.00 |
| member_damage | turnGain | 93.73 | 27.93 | -65.80 |
| member_damage | leaderGain | 108.30 | 28.17 | -80.13 |
| member_recovery | caps | 1.00 | 1.00 | +0.00 |
| member_recovery | holds | 0.00 | 0.00 | +0.00 |
| member_recovery | tracked | 0.00 | 0.00 | +0.00 |
| member_recovery | offers | 1.00 | 1.00 | +0.00 |
| member_recovery | scored | 1.00 | 1.00 | +0.00 |
| member_recovery | checks | 4.50 | 4.50 | +0.00 |
| member_recovery | costMs | 1.00 | 1.33 | +0.33 |
| member_recovery | recover | 1.00 | 1.00 | +0.00 |
| member_recovery | fight | 0.00 | 0.00 | +0.00 |
| member_recovery | extra | 9.93 | 9.89 | -0.04 |
| member_recovery | extraDrop | 13.00 | 12.50 | -0.50 |
| member_recovery | extraJoint | 0.00 | 0.00 | +0.00 |
| member_recovery | extraLinks | 0.00 | 0.00 | +0.00 |
| member_recovery | extraShots | 4.83 | 4.33 | -0.50 |
| member_recovery | trips | 0.00 | 0.00 | +0.00 |
| member_recovery | again | 0.00 | 0.00 | +0.00 |
| member_recovery | open | 18.93 | 14.46 | -4.47 |
| member_recovery | earlyOpen | 0.00 | 0.00 | +0.00 |
| member_recovery | leaderOpen | 0.00 | 0.00 | +0.00 |
| member_recovery | chest | 18.93 | 14.46 | -4.47 |
| member_recovery | screen | 15.99 | 20.54 | +4.55 |
| member_recovery | observed | 35.00 | 35.00 | +0.00 |
| member_recovery | joint | 0.00 | 0.04 | +0.04 |
| member_recovery | sight | 18.38 | 13.29 | -5.09 |
| member_recovery | recovered | 19.50 | 23.83 | +4.33 |
| member_recovery | shots | 31.50 | 24.50 | -7.00 |
| member_recovery | links | 8.83 | 7.83 | -1.00 |
| member_recovery | screenLinks | 0.00 | 0.00 | +0.00 |
| member_recovery | hits | 0.00 | 0.00 | +0.00 |
| member_recovery | gain | 4.52 | -1.15 | -5.66 |
| member_recovery | stops | 0.00 | 0.00 | +0.00 |
| member_recovery | level10 | 52.00 | 52.00 | +0.00 |
| member_recovery | release | 10.00 | 9.99 | -0.01 |
| member_recovery | finalLevel | 32.67 | 31.00 | -1.67 |
| member_recovery | acquired | 1.00 | 1.00 | +0.00 |
| member_recovery | settled | 1.00 | 1.00 | +0.00 |
| member_recovery | screenStart | 1.00 | 1.00 | +0.00 |
| member_recovery | cross | 12.58 | 13.75 | +1.17 |
| member_recovery | crossLevel | 48.83 | 47.67 | -1.17 |

## bench_hold_posture

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| hold_lanes | role | attack×2, low×2, moved×2, opposed×2, order×2, renew×2, rise×2, wall×2 | attack×2, low×2, moved×2, opposed×2, order×2, renew×2, rise×2, wall×2 |  |
| hold_lanes | held | 1.00 | 1.00 | +0.00 |
| hold_lanes | tHold | 2.61 | 2.60 | -0.01 |
| hold_lanes | releaseReason | threat_lost×11, max_hold_reached×2, new_order×2, leader_moved_off×1 | threat_lost×9, max_hold_reached×3, leader_moved_off×2, new_order×2 |  |
| hold_lanes | tRelease | 20.46 | 21.71 | +1.24 |
| hold_lanes | holdS | 21.98 | 20.93 | -1.04 |
| hold_lanes | jointS | 0.34 | 0.31 | -0.03 |
| hold_lanes | coverViewS | 6.53 | 5.88 | -0.64 |
| hold_lanes | obsS | 9.97 | 7.10 | -2.88 |
| hold_lanes | blindS | 12.00 | 13.83 | +1.83 |
| hold_lanes | exposedHoldS | 9.63 | 6.79 | -2.84 |
| hold_lanes | exposedStillS | 26.57 | 23.84 | -2.73 |
| hold_lanes | upHoldS | 2.68 | 2.86 | +0.18 |
| hold_lanes | upPressS | 0.00 | 0.00 | +0.00 |
| hold_lanes | peekS | 3.62 | 3.31 | -0.31 |
| hold_lanes | driftMax | 2.48 | 2.03 | -0.45 |
| hold_lanes | stanceChanges | 2.31 | 2.06 | -0.25 |
| hold_lanes | peekEnters | 1.19 | 1.25 | +0.06 |
| hold_lanes | shots | 50.00 | 47.25 | -2.75 |
| hold_lanes | screenHits | 0.00 | 0.00 | +0.00 |
| hold_lanes | otherHits | 27.00 | 25.75 | -1.25 |
| hold_lanes | enemyShots | 16.88 | 18.75 | +1.88 |
| hold_lanes | tView | 11.79 (13/16) | 10.40 (12/16) | -1.39 |
| hold_lanes | eventAt | 34.05 (2/16) | 34.05 (2/16) | +0.00 |
| hold_lanes | eventBlind | 0.00 (2/16) | 0.00 (2/16) | +0.00 |
| hold_lanes | tShot | 19.53 (7/16) | 24.23 (7/16) | +4.70 |
| hold_lanes | afterEventPeeks | 1.12 (8/16) | 1.38 (8/16) | +0.25 |
| hold_lanes | afterEventUpS | 5.79 (8/16) | 7.33 (8/16) | +1.54 |
| hold_lanes | orderMoved | 13.80 (2/16) | 9.10 (2/16) | -4.70 |
| hold_lanes | tOrderMove | 2.15 (2/16) | 2.55 (2/16) | +0.40 |
| hold_lanes | orderInLook | 0.50 (2/16) | 0.50 (2/16) | +0.00 |
| hold_lanes | endClaim | 0.12 | 0.12 | +0.00 |
| hold_lanes | seenAtStart | 1.00 | 1.00 | +0.00 |
| hold_lanes | asked | 1.00 | 1.00 | +0.00 |

## bench_fighting_from_cover

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| hold_geometry | role | attack_and_order×2, edge_productive×2, low_productive×2, rise_short_window×2, rise_sustained×2, tall_blocked×2, unseen_mover×2 | attack_and_order×2, edge_productive×2, low_productive×2, rise_short_window×2, rise_sustained×2, tall_blocked×2, unseen_mover×2 |  |
| hold_geometry | samples | 371.36 | 371.93 | +0.57 |
| hold_geometry | arrived | 1.00 | 1.00 | +0.00 |
| hold_geometry | joint | 0.12 | 0.12 | -0.00 |
| hold_geometry | screen | 0.43 | 0.38 | -0.06 |
| hold_geometry | partial | 0.18 | 0.17 | -0.01 |
| hold_geometry | shoulders | 0.30 | 0.25 | -0.05 |
| hold_geometry | exposed | 0.36 | 0.42 | +0.06 |
| hold_geometry | stationaryOpen | 0.51 | 0.54 | +0.03 |
| hold_geometry | blindActionable | 0.41 | 0.36 | -0.06 |
| hold_geometry | crouchFrac | 0.81 | 0.79 | -0.02 |
| hold_geometry | standFrac | 0.05 | 0.04 | -0.01 |
| hold_geometry | proneFrac | 0.13 | 0.17 | +0.03 |
| hold_geometry | holdFrac | 0.63 | 0.56 | -0.07 |
| hold_geometry | attackFrac | 0.13 | 0.12 | -0.01 |
| hold_geometry | stanceChanges | 4.86 | 5.14 | +0.29 |
| hold_geometry | peekChanges | 1.14 | 1.00 | -0.14 |
| hold_geometry | shots | 34.86 | 37.29 | +2.43 |
| hold_geometry | lateShots | 32.43 | 35.43 | +3.00 |
| hold_geometry | screenShots | 9.64 | 9.79 | +0.14 |
| hold_geometry | screenHits | 4.79 | 5.64 | +0.86 |
| hold_geometry | screen2Shots | 10.29 | 10.07 | -0.21 |
| hold_geometry | screen2Hits | 5.29 | 5.79 | +0.50 |
| hold_geometry | otherHits | 13.36 | 14.64 | +1.29 |
| hold_geometry | firstShot | 12.04 (11/14) | 12.64 (12/14) | +0.60 |
| hold_geometry | firstRise | 12.46 (7/14) | 6.95 (6/14) | -5.51 |
| hold_geometry | firstReacq | 12.37 (12/14) | 10.20 (11/14) | -2.17 |
| hold_geometry | reacqCount | 1.64 | 1.43 | -0.21 |
| hold_geometry | orderProgress | 7.49 (2/14) | 9.93 (2/14) | +2.44 |
| hold_geometry | adjustedEnd | 0.00 | 0.00 | +0.00 |

## bench_advance

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| advance_full | wAdvance | 46.95 | 55.02 | +8.07 |
| advance_full | wLeadAdv | 67.78 | 67.58 | -0.20 |
| advance_full | wStill | 0.67 | 0.66 | -0.02 |
| advance_full | wPaused | 0.02 | 0.01 | -0.00 |
| advance_full | wShots | 18.82 | 17.15 | -1.68 |
| advance_full | wExposed | 0.21 | 0.22 | +0.01 |
| advance_full | wExpStill | 0.13 | 0.15 | +0.02 |
| advance_full | wIdle | 0.37 | 0.38 | +0.01 |
| advance_full | wSlotGap | 8.28 | 9.32 | +1.05 |
| advance_full | wSlotFar | 0.06 | 0.12 | +0.06 |
| advance_full | wScreened | 0.58 | 0.61 | +0.03 |
| advance_full | wReleases | 1.50 | 2.25 | +0.75 |
| advance_full | wResumed | 1.50 | 1.75 | +0.25 |
| advance_full | eShots | 7.33 | 5.93 | -1.40 |
| advance_normal_damage | wAdvance | 49.90 | 40.25 | -9.65 |
| advance_normal_damage | wLeadAdv | 67.38 | 30.45 | -36.92 |
| advance_normal_damage | wStill | 0.68 | 0.67 | -0.02 |
| advance_normal_damage | wPaused | 0.04 | 0.04 | +0.00 |
| advance_normal_damage | wShots | 20.57 | 18.90 | -1.68 |
| advance_normal_damage | wExposed | 0.19 | 0.25 | +0.06 |
| advance_normal_damage | wExpStill | 0.14 | 0.17 | +0.03 |
| advance_normal_damage | wIdle | 0.36 | 0.35 | -0.01 |
| advance_normal_damage | wSlotGap | 7.90 | 7.28 | -0.62 |
| advance_normal_damage | wSlotFar | 0.07 | 0.02 | -0.05 |
| advance_normal_damage | wScreened | 0.64 | 0.56 | -0.08 |
| advance_normal_damage | wReleases | 2.25 | 1.50 | -0.75 |
| advance_normal_damage | wResumed | 2.25 | 1.00 | -1.25 |
| advance_normal_damage | eShots | 6.58 | 8.07 | +1.50 |
| advance_normal_damage | wAlive | 6.00 | 4.50 | -1.50 |
| advance_normal_damage | eAlive | 3.00 | 3.00 | +0.00 |

## bench_attack

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| attack_red | wAdvance | 44.50 | 38.90 | -5.60 |
| attack_red | wAttack | 0.82 | 0.59 | -0.23 |
| attack_red | wExposed | 0.30 | 0.17 | -0.13 |
| attack_red | wAtkExpSt | 0.13 | 0.08 | -0.05 |
| attack_red | wIdle | 0.23 | 0.48 | +0.26 |
| attack_red | wCovMove | 0.58 | 0.71 | +0.13 |
| attack_red | wCovArr | 0.54 | 0.62 | +0.08 |
| attack_red | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red | wCovLost | 0.00 | 0.00 | +0.00 |
| attack_red | wDecPress | 3.75 | 1.38 | -2.37 |
| attack_red | wDecCover | 0.54 | 0.46 | -0.08 |
| attack_red | wNoCmd | 0.17 | 0.39 | +0.22 |
| attack_red | wIdleHold | 0.01 | 0.02 | +0.01 |
| attack_red | wAlert | 31.70 | 21.15 | -10.55 |
| attack_red | wSupHigh | 0.01 | 0.00 | -0.01 |
| attack_red | wLostShare | 0.00 | 0.00 (3/4) | +0.00 |
| attack_red | wLostSec | 0.00 | 0.00 | +0.00 |
| attack_red | wDragSec | 0.00 | 0.00 | +0.00 |
| attack_red | wShots | 24.88 | 14.10 | -10.78 |
| attack_red | eShots | 19.45 | 10.12 | -9.32 |
| attack_red_damage | wAdvance | 30.40 | 26.12 | -4.27 |
| attack_red_damage | wAttack | 0.81 | 0.61 | -0.20 |
| attack_red_damage | wExposed | 0.33 | 0.24 | -0.09 |
| attack_red_damage | wAtkExpSt | 0.15 | 0.11 | -0.04 |
| attack_red_damage | wIdle | 0.21 | 0.42 | +0.20 |
| attack_red_damage | wCovMove | 0.67 | 0.50 | -0.17 |
| attack_red_damage | wCovArr | 0.46 | 0.46 | -0.00 |
| attack_red_damage | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_damage | wCovLost | 0.17 | 0.04 | -0.12 |
| attack_red_damage | wDecPress | 4.54 | 2.75 | -1.79 |
| attack_red_damage | wDecCover | 0.59 | 0.41 | -0.17 |
| attack_red_damage | wNoCmd | 0.16 | 0.38 | +0.21 |
| attack_red_damage | wIdleHold | 0.02 | 0.03 | +0.01 |
| attack_red_damage | wAlert | 32.20 | 25.35 | -6.85 |
| attack_red_damage | wSupHigh | 0.00 | 0.00 | +0.00 |
| attack_red_damage | wLostShare | 0.36 | 0.11 (3/4) | -0.25 |
| attack_red_damage | wLostSec | 3.12 | 0.47 | -2.65 |
| attack_red_damage | wDragSec | 2.02 | 0.10 | -1.92 |
| attack_red_damage | wShots | 15.32 | 14.50 | -0.82 |
| attack_red_damage | eShots | 21.73 | 13.12 | -8.60 |
| attack_red_damage | wAlive | 5.00 | 4.75 | -0.25 |
| attack_red_damage | eAlive | 3.25 | 3.75 | +0.50 |
| attack_red_heavy | wAdvance | 20.20 | 16.10 | -4.10 |
| attack_red_heavy | wAttack | 0.63 | 0.64 | +0.01 |
| attack_red_heavy | wExposed | 0.55 | 0.55 | +0.00 |
| attack_red_heavy | wAtkExpSt | 0.18 | 0.22 | +0.04 |
| attack_red_heavy | wIdle | 0.15 | 0.26 | +0.11 |
| attack_red_heavy | wCovMove | 0.79 | 0.62 | -0.17 |
| attack_red_heavy | wCovArr | 0.33 | 0.34 | +0.00 |
| attack_red_heavy | wCovRepl | 0.00 | 0.00 | +0.00 |
| attack_red_heavy | wCovLost | 0.17 | 0.13 | -0.04 |
| attack_red_heavy | wDecPress | 6.04 | 7.83 | +1.79 |
| attack_red_heavy | wDecCover | 0.75 | 0.50 | -0.25 |
| attack_red_heavy | wNoCmd | 0.34 | 0.27 | -0.07 |
| attack_red_heavy | wIdleHold | 0.04 | 0.06 | +0.02 |
| attack_red_heavy | wAlert | 40.35 | 44.62 | +4.27 |
| attack_red_heavy | wSupHigh | 0.04 | 0.23 | +0.19 |
| attack_red_heavy | wLostShare | 0.33 (3/4) | 0.26 | -0.07 |
| attack_red_heavy | wLostSec | 1.73 | 1.88 | +0.15 |
| attack_red_heavy | wDragSec | 0.62 | 0.05 | -0.57 |
| attack_red_heavy | wShots | 16.85 | 24.82 | +7.97 |
| attack_red_heavy | eShots | 27.93 | 37.88 | +9.95 |
| attack_red_heavy | wAlive | 2.00 | 2.00 | +0.00 |
| attack_red_heavy | eAlive | 4.25 | 4.25 | +0.00 |

## bench_attack_codex

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| attack_openings_codex | shots | 17.38 | 15.69 | -1.69 |
| attack_openings_codex | links | 4.44 | 3.75 | -0.69 |
| attack_openings_codex | protected | 1.50 | 0.38 | -1.12 |
| attack_openings_codex | sight | 5.66 | 5.48 | -0.18 |
| attack_openings_codex | screen | 3.84 | 3.09 | -0.75 |
| attack_openings_codex | joint | 1.64 | 1.01 | -0.63 |
| attack_openings_codex | openStill | 2.82 | 3.00 | +0.19 |
| attack_openings_codex | pause | 0.00 | 0.00 | +0.00 |
| attack_openings_codex | attack | 7.75 | 7.70 | -0.05 |
| attack_openings_codex | drift | 5.37 | 8.11 | +2.74 |
| attack_openings_codex | contact | 4.83 (14/16) | 2.72 (12/16) | -2.11 |
| attack_openings_codex | gain | 17.00 | 18.23 | +1.23 |
