# bCombat A/B benchmark

- Artifact manifest v1 · ab1-339c827ca19c · cadb14b6aa036795f45a77d8b69f80b42f05ea97ef8e2b336286d27638dc3e53
- **base**: `Git build` (4a6fe4336d0e0695b73343c70dcf0ae17a2f56c3)
- **head**: `Git build` (4a6fe4336d0e0695b73343c70dcf0ae17a2f56c3)
- Benchmarks: bench_opening, bench_hold_posture, bench_fighting_from_cover. 4 repeat(s) and 12 container(s) per build, 369 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_opening

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| opening_hold | role | hidden×4, higher×4, lower×4, move×4, pressure×4, rise×4, sealed×4, short×4, turn×4 | hidden×4, higher×4, lower×4, move×4, pressure×4, rise×4, sealed×4, short×4, turn×4 |  |
| opening_hold | samples | 203.33 | 202.11 | -1.22 |
| opening_hold | progress | 22.45 | 22.14 | -0.31 |
| opening_hold | claimed | 0.00 | 0.00 | +0.00 |
| opening_hold | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_hold | leak | 0.00 | 0.00 | +0.00 |
| opening_hold | arrive | 4.23 | 3.53 | -0.71 |
| opening_hold | offer | 11.40 (22/36) | 10.11 (23/36) | -1.28 |
| opening_hold | riseDelay | 0.52 (20/36) | 0.55 (20/36) | +0.03 |
| opening_hold | sight | 14.08 (11/36) | 12.27 (15/36) | -1.81 |
| opening_hold | firstLink | 9.87 (12/36) | 11.15 (16/36) | +1.28 |
| opening_hold | obey | 3.96 | 3.99 | +0.03 |
| opening_hold | switches | 1.64 | 1.47 | -0.17 |
| opening_hold | entries | 0.72 | 0.69 | -0.03 |
| opening_hold | shots | 10.22 | 13.00 | +2.78 |
| opening_hold | links | 3.39 | 4.08 | +0.69 |
| opening_hold | fullLinks | 0.06 | 0.03 | -0.03 |
| opening_hold | protectedLinks | 3.00 | 3.33 | +0.33 |
| opening_hold | recoveredLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | earlyLinks | 0.94 | 0.42 | -0.53 |
| opening_hold | heldLinks | 2.22 | 3.67 | +1.44 |
| opening_hold | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | joint | 0.00 | 0.01 | +0.00 |
| opening_hold | usable | 0.09 | 0.11 | +0.01 |
| opening_hold | full | 0.69 | 0.67 | -0.02 |
| opening_hold | open | 0.09 | 0.09 | +0.00 |
| opening_hold | stillOpen | 0.09 | 0.09 | +0.00 |
| opening_hold | exposed | 0.10 | 0.11 | +0.00 |
| opening_hold | blind | 0.41 | 0.43 | +0.02 |
| opening_hold | attack | 0.00 | 0.00 | +0.00 |
| opening_hold | attackHold | 0.00 | 0.00 | +0.00 |
| opening_hold | drift | 0.00 | 0.00 | +0.00 |
| opening_hold | standing | 0.14 | 0.16 | +0.03 |
| opening_hold | looking | 0.00 | 0.00 | +0.00 |
| opening_hold | attackLook | 0.00 | 0.00 | +0.00 |
| opening_hold | direct | 0.14 | 0.15 | +0.01 |
| opening_recovery | role | brief×4, late×4, lost×4, lowGap×4, pressureGap×4, reopen×4 | brief×4, late×4, lost×4, lowGap×4, pressureGap×4, reopen×4 |  |
| opening_recovery | samples | 209.38 | 209.71 | +0.33 |
| opening_recovery | progress | 22.81 | 21.98 | -0.83 |
| opening_recovery | claimed | 0.00 | 0.00 | +0.00 |
| opening_recovery | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_recovery | leak | 0.00 | 0.00 | +0.00 |
| opening_recovery | arrive | 4.63 (23/24) | 4.37 (17/24) | -0.25 |
| opening_recovery | offer | 22.78 (7/24) | na (0/24) |  |
| opening_recovery | riseDelay | 0.58 (7/24) | na (0/24) |  |
| opening_recovery | sight | 23.07 (2/24) | 16.26 (1/24) | -6.81 |
| opening_recovery | firstLink | 0.07 (4/24) | 0.23 (4/24) | +0.16 |
| opening_recovery | obey | 3.98 | 4.00 | +0.02 |
| opening_recovery | switches | 0.42 | 0.08 | -0.33 |
| opening_recovery | entries | 0.29 | 0.00 | -0.29 |
| opening_recovery | shots | 4.79 | 5.79 | +1.00 |
| opening_recovery | links | 1.08 | 1.79 | +0.71 |
| opening_recovery | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | protectedLinks | 0.83 | 1.17 | +0.33 |
| opening_recovery | recoveredLinks | 0.04 | 0.21 | +0.17 |
| opening_recovery | earlyLinks | 0.79 | 0.96 | +0.17 |
| opening_recovery | heldLinks | 0.04 | 0.21 | +0.17 |
| opening_recovery | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | joint | 0.00 | 0.00 | +0.00 |
| opening_recovery | usable | 0.03 | 0.04 | +0.01 |
| opening_recovery | full | 0.44 | 0.44 | +0.00 |
| opening_recovery | open | 0.47 | 0.51 | +0.04 |
| opening_recovery | stillOpen | 0.44 | 0.46 | +0.01 |
| opening_recovery | exposed | 0.11 | 0.11 | +0.00 |
| opening_recovery | blind | 0.27 | 0.26 | -0.01 |
| opening_recovery | attack | 0.00 | 0.00 | +0.00 |
| opening_recovery | attackHold | 0.00 | 0.00 | +0.00 |
| opening_recovery | drift | 0.00 | 0.00 | +0.00 |
| opening_recovery | standing | 0.02 | 0.00 | -0.02 |
| opening_recovery | looking | 0.00 | 0.00 | +0.00 |
| opening_recovery | attackLook | 0.00 | 0.00 | +0.00 |
| opening_recovery | direct | 0.04 | 0.03 | -0.01 |
| opening_attack | role | red×4, redFlank×4, redMove×4, redWall×4, stop×4, stopFlank×4, stopMove×4, stopWall×4 | red×4, redFlank×4, redMove×4, redWall×4, stop×4, stopFlank×4, stopMove×4, stopWall×4 |  |
| opening_attack | samples | 211.50 | 209.50 | -2.00 |
| opening_attack | progress | 4.76 | 1.25 | -3.51 |
| opening_attack | claimed | 0.09 | 0.00 | -0.09 |
| opening_attack | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_attack | leak | 0.00 | 0.00 | +0.00 |
| opening_attack | arrive | 3.03 (20/32) | 2.27 (18/32) | -0.76 |
| opening_attack | offer | 8.09 (6/32) | 8.22 (8/32) | +0.12 |
| opening_attack | riseDelay | 0.55 (6/32) | 0.61 (8/32) | +0.06 |
| opening_attack | sight | 7.89 (9/32) | 4.81 (4/32) | -3.08 |
| opening_attack | firstLink | 8.62 (22/32) | 11.25 (25/32) | +2.63 |
| opening_attack | obey | 5.06 (13/32) | 4.70 (17/32) | -0.36 |
| opening_attack | switches | 3.41 | 3.47 | +0.06 |
| opening_attack | entries | 0.22 | 0.38 | +0.16 |
| opening_attack | shots | 17.41 | 17.81 | +0.41 |
| opening_attack | links | 5.75 | 5.53 | -0.22 |
| opening_attack | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_attack | protectedLinks | 0.97 | 0.78 | -0.19 |
| opening_attack | recoveredLinks | 0.00 | 0.00 | +0.00 |
| opening_attack | earlyLinks | 0.44 | 0.38 | -0.06 |
| opening_attack | heldLinks | 1.41 | 0.97 | -0.44 |
| opening_attack | attackLinks | 1.56 | 0.84 | -0.72 |
| opening_attack | joint | 0.02 | 0.01 | -0.00 |
| opening_attack | usable | 0.05 | 0.05 | +0.00 |
| opening_attack | full | 0.43 | 0.39 | -0.04 |
| opening_attack | open | 0.49 | 0.53 | +0.03 |
| opening_attack | stillOpen | 0.36 | 0.38 | +0.02 |
| opening_attack | exposed | 0.50 | 0.53 | +0.03 |
| opening_attack | blind | 0.29 | 0.27 | -0.02 |
| opening_attack | attack | 0.38 | 0.32 | -0.07 |
| opening_attack | attackHold | 0.17 | 0.14 | -0.03 |
| opening_attack | drift | 0.05 | 0.05 | -0.00 |
| opening_attack | standing | 0.15 | 0.18 | +0.03 |
| opening_attack | looking | 0.00 | 0.00 | +0.00 |
| opening_attack | attackLook | 0.00 | 0.00 | +0.00 |
| opening_attack | direct | 0.13 | 0.11 | -0.02 |

## bench_hold_posture

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| hold_lanes | role | attack×4, low×4, moved×4, opposed×4, order×4, renew×4, rise×4, wall×4 | attack×4, low×4, moved×4, opposed×4, order×4, renew×4, rise×4, wall×4 |  |
| hold_lanes | held | 1.00 | 1.00 | +0.00 |
| hold_lanes | tHold | 2.58 | 2.58 | +0.01 |
| hold_lanes | releaseReason | threat_lost×23, max_hold_reached×4, new_order×4, leader_moved_off×1 | threat_lost×22, max_hold_reached×5, new_order×4, leader_moved_off×1 |  |
| hold_lanes | tRelease | 20.07 | 19.40 | -0.67 |
| hold_lanes | holdS | 20.88 | 21.19 | +0.31 |
| hold_lanes | jointS | 0.28 | 0.32 | +0.04 |
| hold_lanes | coverViewS | 5.54 | 5.83 | +0.29 |
| hold_lanes | obsS | 6.95 | 7.88 | +0.93 |
| hold_lanes | blindS | 13.93 | 13.31 | -0.62 |
| hold_lanes | exposedHoldS | 6.69 | 7.78 | +1.09 |
| hold_lanes | exposedStillS | 25.06 | 23.37 | -1.70 |
| hold_lanes | upHoldS | 2.77 | 3.51 | +0.74 |
| hold_lanes | upPressS | 0.25 | 0.58 | +0.33 |
| hold_lanes | peekS | 2.99 | 3.72 | +0.73 |
| hold_lanes | driftMax | 1.48 | 2.38 | +0.91 |
| hold_lanes | stanceChanges | 2.47 | 2.56 | +0.09 |
| hold_lanes | peekEnters | 1.06 | 1.22 | +0.16 |
| hold_lanes | shots | 47.75 | 41.84 | -5.91 |
| hold_lanes | screenHits | 0.00 | 1.00 | +1.00 |
| hold_lanes | otherHits | 25.88 | 22.84 | -3.03 |
| hold_lanes | enemyShots | 16.72 | 15.19 | -1.53 |
| hold_lanes | tView | 9.75 (20/32) | 10.60 (22/32) | +0.85 |
| hold_lanes | eventAt | 34.05 (4/32) | 19.12 (4/32) | -14.92 |
| hold_lanes | eventBlind | 0.00 (4/32) | 9.78 (4/32) | +9.78 |
| hold_lanes | tShot | 23.28 (11/32) | 21.47 (12/32) | -1.82 |
| hold_lanes | afterEventPeeks | 1.25 (16/32) | 1.38 (16/32) | +0.12 |
| hold_lanes | afterEventUpS | 8.63 (16/32) | 7.94 (16/32) | -0.69 |
| hold_lanes | orderMoved | 6.15 (4/32) | 6.00 (4/32) | -0.15 |
| hold_lanes | tOrderMove | 4.33 (4/32) | 5.72 (4/32) | +1.40 |
| hold_lanes | orderInLook | 0.50 (4/32) | 1.00 (4/32) | +0.50 |
| hold_lanes | endClaim | 0.16 | 0.22 | +0.06 |
| hold_lanes | seenAtStart | 1.00 | 1.00 | +0.00 |
| hold_lanes | asked | 1.00 | 1.00 | +0.00 |

## bench_fighting_from_cover

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| hold_geometry | role | attack_and_order×4, edge_productive×4, low_productive×4, rise_short_window×4, rise_sustained×4, tall_blocked×4, unseen_mover×4 | attack_and_order×4, edge_productive×4, low_productive×4, rise_short_window×4, rise_sustained×4, tall_blocked×4, unseen_mover×4 |  |
| hold_geometry | samples | 364.25 | 362.04 | -2.21 |
| hold_geometry | arrived | 1.00 | 1.00 | +0.00 |
| hold_geometry | joint | 0.01 | 0.00 | -0.00 |
| hold_geometry | screen | 0.36 | 0.32 | -0.04 |
| hold_geometry | partial | 0.09 | 0.12 | +0.03 |
| hold_geometry | shoulders | 0.31 | 0.28 | -0.03 |
| hold_geometry | exposed | 0.44 | 0.50 | +0.06 |
| hold_geometry | stationaryOpen | 0.54 | 0.57 | +0.03 |
| hold_geometry | blindActionable | 0.36 | 0.35 | -0.01 |
| hold_geometry | crouchFrac | 0.70 | 0.71 | +0.02 |
| hold_geometry | standFrac | 0.02 | 0.03 | +0.00 |
| hold_geometry | proneFrac | 0.28 | 0.26 | -0.02 |
| hold_geometry | holdFrac | 0.31 | 0.34 | +0.02 |
| hold_geometry | attackFrac | 0.12 | 0.12 | -0.00 |
| hold_geometry | stanceChanges | 4.18 | 4.36 | +0.18 |
| hold_geometry | peekChanges | 0.14 | 0.14 | +0.00 |
| hold_geometry | shots | 27.46 | 27.14 | -0.32 |
| hold_geometry | lateShots | 25.96 | 26.04 | +0.07 |
| hold_geometry | screenShots | 4.89 | 2.46 | -2.43 |
| hold_geometry | screenHits | 1.36 | 1.50 | +0.14 |
| hold_geometry | screen2Shots | 7.04 | 2.93 | -4.11 |
| hold_geometry | screen2Hits | 1.96 | 1.68 | -0.29 |
| hold_geometry | otherHits | 9.11 | 12.00 | +2.89 |
| hold_geometry | firstShot | 16.63 (21/28) | 20.01 (21/28) | +3.38 |
| hold_geometry | firstRise | 1.33 (1/28) | 0.86 (1/28) | -0.47 |
| hold_geometry | firstReacq | 26.72 (19/28) | 25.11 (20/28) | -1.61 |
| hold_geometry | reacqCount | 1.21 | 0.93 | -0.29 |
| hold_geometry | orderProgress | -4.46 (4/28) | -5.99 (4/28) | -1.52 |
| hold_geometry | adjustedEnd | 0.00 | 0.00 | +0.00 |
| approach_and_recover | role | Land_BagFence_Long_F×8, Land_HBarrier_3_F×8 | Land_BagFence_Long_F×8, Land_HBarrier_3_F×8 |  |
| approach_and_recover | samples | 257.25 | 254.75 | -2.50 |
| approach_and_recover | arrived | 1.00 | 1.00 | +0.00 |
| approach_and_recover | joint | 0.01 | 0.01 | +0.00 |
| approach_and_recover | screen | 0.21 | 0.21 | -0.00 |
| approach_and_recover | partial | 0.56 | 0.55 | -0.00 |
| approach_and_recover | shoulders | 0.21 | 0.20 | -0.00 |
| approach_and_recover | exposed | 0.72 | 0.72 | +0.00 |
| approach_and_recover | stationaryOpen | 0.70 | 0.70 | +0.00 |
| approach_and_recover | blindActionable | 0.19 | 0.18 | -0.00 |
| approach_and_recover | crouchFrac | 0.62 | 0.61 | -0.01 |
| approach_and_recover | standFrac | 0.19 | 0.19 | +0.01 |
| approach_and_recover | proneFrac | 0.20 | 0.19 | -0.00 |
| approach_and_recover | holdFrac | 0.77 | 0.77 | +0.00 |
| approach_and_recover | attackFrac | 0.05 | 0.05 | +0.00 |
| approach_and_recover | stanceChanges | 4.25 | 4.06 | -0.19 |
| approach_and_recover | peekChanges | 1.88 | 1.75 | -0.12 |
| approach_and_recover | shots | 39.75 | 41.25 | +1.50 |
| approach_and_recover | lateShots | 38.31 | 39.81 | +1.50 |
| approach_and_recover | screenShots | 0.00 | 0.06 | +0.06 |
| approach_and_recover | screenHits | 0.00 | 0.00 | +0.00 |
| approach_and_recover | screen2Shots | 21.50 | 21.19 | -0.31 |
| approach_and_recover | screen2Hits | 11.75 | 11.94 | +0.19 |
| approach_and_recover | otherHits | 20.94 | 22.06 | +1.12 |
| approach_and_recover | firstShot | 11.41 | 11.05 | -0.36 |
| approach_and_recover | firstRise | 6.41 (15/16) | 6.67 (14/16) | +0.26 |
| approach_and_recover | firstReacq | 0.00 | 0.00 | +0.00 |
| approach_and_recover | reacqCount | 3.12 | 2.75 | -0.38 |
| approach_and_recover | orderProgress | 6.70 | 7.32 | +0.62 |
| approach_and_recover | adjustedEnd | 0.00 | 0.00 | +0.00 |
