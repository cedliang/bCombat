# bCombat A/B benchmark

- Artifact manifest v1 · ab1-a2f1f18245b0 · 3e8a8820bb5a835b132d6ab3e0d72b10ff6330aa3e1f88c7cb6a479b19279fe9
- **base**: `Git build` (9dfdb956ab4ee681e38eb2a07177ccf65b79a1be)
- **head**: `Git build` (9832ae1972a914227f67df479bf3ec05dd20fd67)
- Benchmarks: bench_opening, bench_hold_posture, bench_fighting_from_cover. 3 repeat(s) and 8 container(s) per build, 149 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_opening

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| opening_hold | role | hidden×3, higher×3, lower×3, move×3, pressure×3, rise×3, sealed×3, short×3, turn×3 | hidden×3, higher×3, lower×3, move×3, pressure×3, rise×3, sealed×3, short×3, turn×3 |  |
| opening_hold | samples | 201.56 | 201.67 | +0.11 |
| opening_hold | progress | 22.28 | 22.54 | +0.26 |
| opening_hold | claimed | 0.00 | 0.00 | +0.00 |
| opening_hold | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_hold | leak | 0.00 | 0.00 | +0.00 |
| opening_hold | arrive | 4.02 | 4.53 | +0.51 |
| opening_hold | offer | 7.16 (19/27) | 11.36 (19/27) | +4.20 |
| opening_hold | riseDelay | 0.53 (19/27) | 0.55 (19/27) | +0.01 |
| opening_hold | sight | 11.93 (11/27) | 13.71 (9/27) | +1.77 |
| opening_hold | firstLink | 10.55 (13/27) | 9.73 (10/27) | -0.83 |
| opening_hold | obey | 4.03 | 4.02 | -0.01 |
| opening_hold | switches | 2.56 | 1.96 | -0.59 |
| opening_hold | entries | 1.19 | 0.74 | -0.44 |
| opening_hold | shots | 13.85 | 10.37 | -3.48 |
| opening_hold | links | 4.22 | 4.07 | -0.15 |
| opening_hold | fullLinks | 0.07 | 0.00 | -0.07 |
| opening_hold | protectedLinks | 3.56 | 3.26 | -0.30 |
| opening_hold | recoveredLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | earlyLinks | 0.85 | 1.30 | +0.44 |
| opening_hold | heldLinks | 3.52 | 2.63 | -0.89 |
| opening_hold | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | joint | 0.01 | 0.00 | -0.01 |
| opening_hold | usable | 0.13 | 0.09 | -0.04 |
| opening_hold | full | 0.61 | 0.71 | +0.10 |
| opening_hold | open | 0.09 | 0.09 | +0.00 |
| opening_hold | stillOpen | 0.09 | 0.09 | +0.00 |
| opening_hold | exposed | 0.10 | 0.10 | -0.00 |
| opening_hold | blind | 0.44 | 0.43 | -0.01 |
| opening_hold | attack | 0.00 | 0.00 | +0.00 |
| opening_hold | attackHold | 0.00 | 0.00 | +0.00 |
| opening_hold | drift | 0.00 | 0.00 | +0.00 |
| opening_hold | standing | 0.22 | 0.12 | -0.11 |
| opening_hold | looking | 0.00 | 0.06 | +0.06 |
| opening_hold | attackLook | 0.00 | 0.00 | +0.00 |
| opening_hold | direct | 0.22 | 0.13 | -0.08 |
| opening_recovery | role | brief×3, late×3, lost×3, lowGap×3, pressureGap×3, reopen×3 | brief×3, late×3, lost×3, lowGap×3, pressureGap×3, reopen×3 |  |
| opening_recovery | samples | 208.28 | 207.56 | -0.72 |
| opening_recovery | progress | 22.35 | 22.18 | -0.17 |
| opening_recovery | claimed | 0.00 | 0.00 | +0.00 |
| opening_recovery | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_recovery | leak | 0.00 | 0.00 | +0.00 |
| opening_recovery | arrive | 4.19 (15/18) | 3.93 (16/18) | -0.26 |
| opening_recovery | offer | 14.37 (8/18) | 13.25 (11/18) | -1.12 |
| opening_recovery | riseDelay | 0.57 (8/18) | 0.60 (10/18) | +0.02 |
| opening_recovery | sight | 16.34 (6/18) | 13.77 (9/18) | -2.57 |
| opening_recovery | firstLink | 9.89 (8/18) | 11.73 (11/18) | +1.84 |
| opening_recovery | obey | 3.97 | 3.98 | +0.01 |
| opening_recovery | switches | 1.22 | 1.17 | -0.06 |
| opening_recovery | entries | 0.56 | 0.61 | +0.06 |
| opening_recovery | shots | 9.28 | 12.61 | +3.33 |
| opening_recovery | links | 3.28 | 4.50 | +1.22 |
| opening_recovery | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | protectedLinks | 2.61 | 4.06 | +1.44 |
| opening_recovery | recoveredLinks | 1.67 | 3.44 | +1.78 |
| opening_recovery | earlyLinks | 0.94 | 0.61 | -0.33 |
| opening_recovery | heldLinks | 1.67 | 3.50 | +1.83 |
| opening_recovery | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | joint | 0.00 | 0.00 | +0.00 |
| opening_recovery | usable | 0.09 | 0.15 | +0.06 |
| opening_recovery | full | 0.34 | 0.31 | -0.02 |
| opening_recovery | open | 0.50 | 0.47 | -0.03 |
| opening_recovery | stillOpen | 0.45 | 0.45 | -0.01 |
| opening_recovery | exposed | 0.11 | 0.11 | +0.00 |
| opening_recovery | blind | 0.28 | 0.37 | +0.08 |
| opening_recovery | attack | 0.00 | 0.00 | +0.00 |
| opening_recovery | attackHold | 0.00 | 0.00 | +0.00 |
| opening_recovery | drift | 0.00 | 0.00 | +0.00 |
| opening_recovery | standing | 0.12 | 0.14 | +0.02 |
| opening_recovery | looking | 0.00 | 0.04 | +0.04 |
| opening_recovery | attackLook | 0.00 | 0.00 | +0.00 |
| opening_recovery | direct | 0.14 | 0.16 | +0.02 |
| opening_attack | role | red×3, redFlank×3, redMove×3, redWall×3, stop×3, stopFlank×3, stopMove×3, stopWall×3 | red×3, redFlank×3, redMove×3, redWall×3, stop×3, stopFlank×3, stopMove×3, stopWall×3 |  |
| opening_attack | samples | 208.33 | 212.00 | +3.67 |
| opening_attack | progress | 4.47 | 4.46 | -0.01 |
| opening_attack | claimed | 0.08 | 0.08 | +0.00 |
| opening_attack | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_attack | leak | 0.00 | 0.00 | +0.00 |
| opening_attack | arrive | 3.12 (15/24) | 1.96 (14/24) | -1.16 |
| opening_attack | offer | 7.98 (5/24) | 10.11 (8/24) | +2.13 |
| opening_attack | riseDelay | 0.56 (5/24) | 0.41 (7/24) | -0.14 |
| opening_attack | sight | 10.75 (7/24) | 6.91 (8/24) | -3.84 |
| opening_attack | firstLink | 10.05 (17/24) | 9.14 (15/24) | -0.91 |
| opening_attack | obey | 4.93 (12/24) | 5.30 (12/24) | +0.37 |
| opening_attack | switches | 2.38 | 3.29 | +0.92 |
| opening_attack | entries | 0.25 | 0.38 | +0.12 |
| opening_attack | shots | 17.79 | 16.50 | -1.29 |
| opening_attack | links | 6.33 | 5.00 | -1.33 |
| opening_attack | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_attack | protectedLinks | 0.17 | 0.58 | +0.42 |
| opening_attack | recoveredLinks | 0.00 | 0.00 | +0.00 |
| opening_attack | earlyLinks | 0.04 | 0.58 | +0.54 |
| opening_attack | heldLinks | 1.12 | 1.08 | -0.04 |
| opening_attack | attackLinks | 0.92 | 0.75 | -0.17 |
| opening_attack | joint | 0.02 | 0.01 | -0.00 |
| opening_attack | usable | 0.04 | 0.05 | +0.01 |
| opening_attack | full | 0.40 | 0.42 | +0.02 |
| opening_attack | open | 0.53 | 0.51 | -0.02 |
| opening_attack | stillOpen | 0.40 | 0.36 | -0.04 |
| opening_attack | exposed | 0.54 | 0.51 | -0.02 |
| opening_attack | blind | 0.26 | 0.28 | +0.02 |
| opening_attack | attack | 0.32 | 0.37 | +0.05 |
| opening_attack | attackHold | 0.15 | 0.18 | +0.03 |
| opening_attack | drift | 0.06 | 0.05 | -0.01 |
| opening_attack | standing | 0.11 | 0.17 | +0.06 |
| opening_attack | looking | 0.00 | 0.01 | +0.01 |
| opening_attack | attackLook | 0.00 | 0.00 | +0.00 |
| opening_attack | direct | 0.11 | 0.12 | +0.02 |

## bench_hold_posture

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| hold_lanes | role | attack×3, low×3, moved×3, opposed×3, order×3, renew×3, rise×3, wall×3 | attack×3, low×3, moved×3, opposed×3, order×3, renew×3, rise×3, wall×3 |  |
| hold_lanes | held | 1.00 | 1.00 | +0.00 |
| hold_lanes | tHold | 2.96 | 2.95 | -0.00 |
| hold_lanes | releaseReason | threat_lost×16, max_hold_reached×6, leader_moved_off×1, new_order×1 | threat_lost×20, max_hold_reached×2, new_order×2 |  |
| hold_lanes | tRelease | 19.39 | 16.38 | -3.00 |
| hold_lanes | holdS | 17.15 | 15.57 | -1.57 |
| hold_lanes | jointS | 0.30 | 0.16 | -0.14 |
| hold_lanes | coverViewS | 4.87 | 2.20 | -2.67 |
| hold_lanes | obsS | 6.74 | 3.35 | -3.39 |
| hold_lanes | blindS | 7.81 | 10.23 | +2.42 |
| hold_lanes | exposedHoldS | 7.62 | 4.62 | -3.00 |
| hold_lanes | exposedStillS | 31.17 | 26.72 | -4.45 |
| hold_lanes | upHoldS | 3.93 | 1.20 | -2.73 |
| hold_lanes | upPressS | 0.33 | 0.00 | -0.33 |
| hold_lanes | peekS | 3.81 | 1.21 | -2.60 |
| hold_lanes | driftMax | 1.85 | 1.37 | -0.48 |
| hold_lanes | stanceChanges | 2.83 | 1.71 | -1.13 |
| hold_lanes | peekEnters | 1.12 | 0.46 | -0.67 |
| hold_lanes | shots | 47.42 | 37.38 | -10.04 |
| hold_lanes | screenHits | 0.00 | 0.00 | +0.00 |
| hold_lanes | otherHits | 24.88 | 20.67 | -4.21 |
| hold_lanes | enemyShots | 10.46 | 8.42 | -2.04 |
| hold_lanes | tView | 20.84 (15/24) | 19.05 (10/24) | -1.79 |
| hold_lanes | eventAt | 34.07 (3/24) | 27.43 (3/24) | -6.63 |
| hold_lanes | eventBlind | 0.00 (3/24) | 4.37 (3/24) | +4.37 |
| hold_lanes | tShot | 15.64 (13/24) | 24.06 (7/24) | +8.42 |
| hold_lanes | afterEventPeeks | 0.67 (12/24) | 0.42 (12/24) | -0.25 |
| hold_lanes | afterEventUpS | 7.87 (12/24) | 6.57 (12/24) | -1.30 |
| hold_lanes | orderMoved | 14.33 (3/24) | 11.67 (3/24) | -2.67 |
| hold_lanes | tOrderMove | 4.03 (3/24) | 2.77 (3/24) | -1.27 |
| hold_lanes | orderInLook | 0.00 (3/24) | 0.00 (3/24) | +0.00 |
| hold_lanes | endClaim | 0.38 | 0.38 | +0.00 |
| hold_lanes | seenAtStart | 0.58 | 0.67 | +0.08 |
| hold_lanes | asked | 1.00 | 1.00 | +0.00 |

## bench_fighting_from_cover

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| hold_geometry | role | attack_and_order×3, edge_productive×3, low_productive×3, rise_short_window×3, rise_sustained×3, tall_blocked×3, unseen_mover×3 | attack_and_order×3, edge_productive×3, low_productive×3, rise_short_window×3, rise_sustained×3, tall_blocked×3, unseen_mover×3 |  |
| hold_geometry | samples | 367.52 | 368.95 | +1.43 |
| hold_geometry | arrived | 1.00 | 1.00 | +0.00 |
| hold_geometry | joint | 0.05 | 0.05 | -0.01 |
| hold_geometry | screen | 0.32 | 0.37 | +0.05 |
| hold_geometry | partial | 0.14 | 0.08 | -0.06 |
| hold_geometry | shoulders | 0.23 | 0.28 | +0.05 |
| hold_geometry | exposed | 0.47 | 0.44 | -0.03 |
| hold_geometry | stationaryOpen | 0.61 | 0.55 | -0.06 |
| hold_geometry | blindActionable | 0.42 | 0.37 | -0.05 |
| hold_geometry | crouchFrac | 0.62 | 0.75 | +0.13 |
| hold_geometry | standFrac | 0.06 | 0.04 | -0.02 |
| hold_geometry | proneFrac | 0.32 | 0.21 | -0.11 |
| hold_geometry | holdFrac | 0.46 | 0.41 | -0.05 |
| hold_geometry | attackFrac | 0.12 | 0.11 | -0.01 |
| hold_geometry | stanceChanges | 3.43 | 5.33 | +1.90 |
| hold_geometry | peekChanges | 1.43 | 0.48 | -0.95 |
| hold_geometry | shots | 34.81 | 35.00 | +0.19 |
| hold_geometry | lateShots | 32.57 | 33.62 | +1.05 |
| hold_geometry | screenShots | 6.81 | 6.24 | -0.57 |
| hold_geometry | screenHits | 4.00 | 3.14 | -0.86 |
| hold_geometry | screen2Shots | 8.10 | 7.38 | -0.71 |
| hold_geometry | screen2Hits | 4.43 | 3.71 | -0.71 |
| hold_geometry | otherHits | 12.43 | 13.76 | +1.33 |
| hold_geometry | firstShot | 11.11 (17/21) | 11.96 (17/21) | +0.85 |
| hold_geometry | firstRise | 7.17 (8/21) | 3.72 (5/21) | -3.44 |
| hold_geometry | firstReacq | 18.50 (17/21) | 16.20 (16/21) | -2.30 |
| hold_geometry | reacqCount | 1.43 | 1.29 | -0.14 |
| hold_geometry | orderProgress | 1.30 (3/21) | -1.13 (3/21) | -2.43 |
| hold_geometry | adjustedEnd | 0.00 | 0.00 | +0.00 |
| approach_and_recover | role | Land_BagFence_Long_F×6, Land_HBarrier_3_F×6 | Land_BagFence_Long_F×6, Land_HBarrier_3_F×6 |  |
| approach_and_recover | samples | 258.33 | 258.00 | -0.33 |
| approach_and_recover | arrived | 1.00 | 1.00 | +0.00 |
| approach_and_recover | joint | 0.01 | 0.01 | +0.01 |
| approach_and_recover | screen | 0.33 | 0.21 | -0.12 |
| approach_and_recover | partial | 0.63 | 0.56 | -0.07 |
| approach_and_recover | shoulders | 0.33 | 0.21 | -0.12 |
| approach_and_recover | exposed | 0.53 | 0.72 | +0.19 |
| approach_and_recover | stationaryOpen | 0.63 | 0.72 | +0.08 |
| approach_and_recover | blindActionable | 0.31 | 0.19 | -0.13 |
| approach_and_recover | crouchFrac | 0.72 | 0.59 | -0.13 |
| approach_and_recover | standFrac | 0.25 | 0.20 | -0.04 |
| approach_and_recover | proneFrac | 0.03 | 0.20 | +0.17 |
| approach_and_recover | holdFrac | 0.96 | 0.72 | -0.23 |
| approach_and_recover | attackFrac | 0.00 | 0.00 | +0.00 |
| approach_and_recover | stanceChanges | 4.17 | 4.17 | +0.00 |
| approach_and_recover | peekChanges | 3.00 | 2.00 | -1.00 |
| approach_and_recover | shots | 44.00 | 43.17 | -0.83 |
| approach_and_recover | lateShots | 42.67 | 41.75 | -0.92 |
| approach_and_recover | screenShots | 8.83 | 0.00 | -8.83 |
| approach_and_recover | screenHits | 0.08 | 0.00 | -0.08 |
| approach_and_recover | screen2Shots | 35.75 | 20.17 | -15.58 |
| approach_and_recover | screen2Hits | 13.67 | 10.58 | -3.08 |
| approach_and_recover | otherHits | 18.42 | 22.67 | +4.25 |
| approach_and_recover | firstShot | 6.12 | 11.11 | +4.99 |
| approach_and_recover | firstRise | 3.89 | 6.44 | +2.56 |
| approach_and_recover | firstReacq | 0.00 | 0.00 | +0.00 |
| approach_and_recover | reacqCount | 2.25 | 2.42 | +0.17 |
| approach_and_recover | orderProgress | 6.72 | 6.07 | -0.65 |
| approach_and_recover | adjustedEnd | 0.00 | 0.00 | +0.00 |
