# bCombat A/B benchmark

- Artifact manifest v1 · ab1-b58aa1bd9d8d · ec7490c23fdc620809851c1f0440842c595b335bf50710e45a9f6e554b2654ca
- **base**: `Git build` (4a6fe4336d0e0695b73343c70dcf0ae17a2f56c3)
- **head**: `Git build` (99b8986e6f0a13053a3ab3ccd5fb672a1ec884b2)
- Benchmarks: bench_opening, bench_hold_posture, bench_fighting_from_cover. 6 repeat(s) and 12 container(s) per build, 342 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_opening

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| opening_hold | role | hidden×6, higher×6, lower×6, move×6, pressure×6, rise×6, sealed×6, short×6, turn×6 | hidden×6, higher×6, lower×6, move×6, pressure×6, rise×6, sealed×6, short×6, turn×6 |  |
| opening_hold | samples | 200.96 | 202.94 | +1.98 |
| opening_hold | progress | 22.03 | 22.48 | +0.45 |
| opening_hold | claimed | 0.00 | 0.00 | +0.00 |
| opening_hold | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_hold | leak | 0.00 | 0.00 | +0.00 |
| opening_hold | arrive | 4.48 | 4.54 | +0.06 |
| opening_hold | offer | 10.71 (31/54) | 10.55 (34/54) | -0.16 |
| opening_hold | riseDelay | 0.51 (30/54) | 0.56 (32/54) | +0.05 |
| opening_hold | sight | 13.96 (21/54) | 13.16 (17/54) | -0.81 |
| opening_hold | firstLink | 11.30 (26/54) | 10.67 (23/54) | -0.63 |
| opening_hold | obey | 4.00 | 4.12 | +0.11 |
| opening_hold | switches | 1.67 | 1.70 | +0.04 |
| opening_hold | entries | 0.65 | 0.67 | +0.02 |
| opening_hold | shots | 13.11 | 11.54 | -1.57 |
| opening_hold | links | 4.17 | 3.56 | -0.61 |
| opening_hold | fullLinks | 0.04 | 0.00 | -0.04 |
| opening_hold | protectedLinks | 3.50 | 2.91 | -0.59 |
| opening_hold | recoveredLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | earlyLinks | 1.09 | 0.96 | -0.13 |
| opening_hold | heldLinks | 2.89 | 2.28 | -0.61 |
| opening_hold | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | joint | 0.01 | 0.01 | +0.00 |
| opening_hold | usable | 0.12 | 0.10 | -0.01 |
| opening_hold | full | 0.67 | 0.69 | +0.03 |
| opening_hold | open | 0.09 | 0.09 | +0.00 |
| opening_hold | stillOpen | 0.09 | 0.09 | -0.00 |
| opening_hold | exposed | 0.10 | 0.10 | +0.00 |
| opening_hold | blind | 0.45 | 0.44 | -0.01 |
| opening_hold | attack | 0.00 | 0.00 | +0.00 |
| opening_hold | attackHold | 0.00 | 0.00 | +0.00 |
| opening_hold | drift | 0.00 | 0.00 | +0.00 |
| opening_hold | standing | 0.15 | 0.13 | -0.02 |
| opening_hold | looking | 0.00 | 0.05 | +0.05 |
| opening_hold | attackLook | 0.00 | 0.00 | +0.00 |
| opening_hold | direct | 0.16 | 0.13 | -0.03 |
| opening_recovery | role | brief×6, late×6, lost×6, lowGap×6, pressureGap×6, reopen×6 | brief×6, late×6, lost×6, lowGap×6, pressureGap×6, reopen×6 |  |
| opening_recovery | samples | 208.36 | 208.03 | -0.33 |
| opening_recovery | progress | 22.78 | 22.65 | -0.12 |
| opening_recovery | claimed | 0.00 | 0.00 | +0.00 |
| opening_recovery | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_recovery | leak | 0.00 | 0.00 | +0.00 |
| opening_recovery | arrive | 3.08 (33/36) | 3.08 (34/36) | -0.00 |
| opening_recovery | offer | 17.59 (15/36) | 11.68 (22/36) | -5.91 |
| opening_recovery | riseDelay | 0.53 (13/36) | 0.52 (21/36) | -0.01 |
| opening_recovery | sight | 10.56 (6/36) | 12.30 (20/36) | +1.74 |
| opening_recovery | firstLink | 4.05 (8/36) | 11.36 (22/36) | +7.30 |
| opening_recovery | obey | 4.00 | 3.99 | -0.01 |
| opening_recovery | switches | 0.89 | 1.36 | +0.47 |
| opening_recovery | entries | 0.42 | 0.64 | +0.22 |
| opening_recovery | shots | 7.14 | 14.50 | +7.36 |
| opening_recovery | links | 2.75 | 5.81 | +3.06 |
| opening_recovery | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | protectedLinks | 2.17 | 5.36 | +3.19 |
| opening_recovery | recoveredLinks | 1.44 | 4.78 | +3.33 |
| opening_recovery | earlyLinks | 0.56 | 0.58 | +0.03 |
| opening_recovery | heldLinks | 1.56 | 4.89 | +3.33 |
| opening_recovery | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | joint | 0.00 | 0.00 | +0.00 |
| opening_recovery | usable | 0.07 | 0.20 | +0.13 |
| opening_recovery | full | 0.41 | 0.30 | -0.11 |
| opening_recovery | open | 0.48 | 0.47 | -0.01 |
| opening_recovery | stillOpen | 0.45 | 0.45 | -0.00 |
| opening_recovery | exposed | 0.11 | 0.11 | +0.00 |
| opening_recovery | blind | 0.35 | 0.38 | +0.03 |
| opening_recovery | attack | 0.00 | 0.00 | +0.00 |
| opening_recovery | attackHold | 0.00 | 0.00 | +0.00 |
| opening_recovery | drift | 0.00 | 0.00 | +0.00 |
| opening_recovery | standing | 0.05 | 0.16 | +0.11 |
| opening_recovery | looking | 0.00 | 0.03 | +0.03 |
| opening_recovery | attackLook | 0.00 | 0.00 | +0.00 |
| opening_recovery | direct | 0.06 | 0.16 | +0.11 |
| opening_attack | role | red×6, redFlank×6, redMove×6, redWall×6, stop×6, stopFlank×6, stopMove×6, stopWall×6 | red×6, redFlank×6, redMove×6, redWall×6, stop×6, stopFlank×6, stopMove×6, stopWall×6 |  |
| opening_attack | samples | 210.00 | 209.67 | -0.33 |
| opening_attack | progress | 8.76 | 8.63 | -0.13 |
| opening_attack | claimed | 0.06 | 0.00 | -0.06 |
| opening_attack | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_attack | leak | 0.00 | 0.00 | +0.00 |
| opening_attack | arrive | 2.62 (30/48) | 2.18 (28/48) | -0.44 |
| opening_attack | offer | 10.20 (11/48) | 5.54 (11/48) | -4.66 |
| opening_attack | riseDelay | 0.66 (11/48) | 0.57 (11/48) | -0.09 |
| opening_attack | sight | 9.70 (9/48) | 11.74 (7/48) | +2.04 |
| opening_attack | firstLink | 11.22 (27/48) | 10.66 (24/48) | -0.56 |
| opening_attack | obey | 6.19 (31/48) | 6.05 (31/48) | -0.13 |
| opening_attack | switches | 3.94 | 3.96 | +0.02 |
| opening_attack | entries | 0.27 | 0.35 | +0.08 |
| opening_attack | shots | 15.29 | 14.21 | -1.08 |
| opening_attack | links | 3.90 | 3.60 | -0.29 |
| opening_attack | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_attack | protectedLinks | 0.40 | 0.23 | -0.17 |
| opening_attack | recoveredLinks | 0.00 | 0.00 | +0.00 |
| opening_attack | earlyLinks | 0.21 | 0.02 | -0.19 |
| opening_attack | heldLinks | 0.79 | 0.35 | -0.44 |
| opening_attack | attackLinks | 0.17 | 0.38 | +0.21 |
| opening_attack | joint | 0.00 | 0.00 | +0.00 |
| opening_attack | usable | 0.03 | 0.02 | -0.01 |
| opening_attack | full | 0.42 | 0.45 | +0.03 |
| opening_attack | open | 0.50 | 0.46 | -0.04 |
| opening_attack | stillOpen | 0.38 | 0.34 | -0.04 |
| opening_attack | exposed | 0.51 | 0.47 | -0.04 |
| opening_attack | blind | 0.27 | 0.26 | -0.00 |
| opening_attack | attack | 0.25 | 0.27 | +0.02 |
| opening_attack | attackHold | 0.11 | 0.06 | -0.05 |
| opening_attack | drift | 0.05 | 0.03 | -0.01 |
| opening_attack | standing | 0.17 | 0.18 | +0.01 |
| opening_attack | looking | 0.00 | 0.02 | +0.02 |
| opening_attack | attackLook | 0.00 | 0.00 | +0.00 |
| opening_attack | direct | 0.10 | 0.10 | +0.00 |

## bench_hold_posture

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| hold_lanes | role | attack×6, low×6, moved×6, opposed×6, order×6, renew×6, rise×6, wall×6 | attack×6, low×6, moved×6, opposed×6, order×6, renew×6, rise×6, wall×6 |  |
| hold_lanes | held | 1.00 | 1.00 | +0.00 |
| hold_lanes | tHold | 2.66 | 2.91 | +0.25 |
| hold_lanes | releaseReason | threat_lost×34, max_hold_reached×6, new_order×6, leader_moved_off×2 | threat_lost×34, new_order×6, max_hold_reached×5, leader_moved_off×3 |  |
| hold_lanes | tRelease | 18.91 | 16.61 | -2.30 |
| hold_lanes | holdS | 19.38 | 16.09 | -3.29 |
| hold_lanes | jointS | 0.28 | 0.16 | -0.12 |
| hold_lanes | coverViewS | 5.91 | 2.45 | -3.45 |
| hold_lanes | obsS | 6.72 | 4.98 | -1.74 |
| hold_lanes | blindS | 11.74 | 8.57 | -3.17 |
| hold_lanes | exposedHoldS | 6.44 | 4.87 | -1.57 |
| hold_lanes | exposedStillS | 27.36 | 28.35 | +0.99 |
| hold_lanes | upHoldS | 2.59 | 0.97 | -1.61 |
| hold_lanes | upPressS | 0.09 | 0.02 | -0.07 |
| hold_lanes | peekS | 2.97 | 0.98 | -1.99 |
| hold_lanes | driftMax | 2.20 | 2.32 | +0.12 |
| hold_lanes | stanceChanges | 2.29 | 1.79 | -0.50 |
| hold_lanes | peekEnters | 0.94 | 0.46 | -0.48 |
| hold_lanes | shots | 46.50 | 31.17 | -15.33 |
| hold_lanes | screenHits | 0.00 | 0.38 | +0.38 |
| hold_lanes | otherHits | 25.17 | 17.33 | -7.83 |
| hold_lanes | enemyShots | 14.50 | 7.75 | -6.75 |
| hold_lanes | tView | 12.93 (30/48) | 13.38 (17/48) | +0.46 |
| hold_lanes | eventAt | 30.72 (6/48) | 27.45 (6/48) | -3.27 |
| hold_lanes | eventBlind | 2.20 (6/48) | 4.37 (6/48) | +2.17 |
| hold_lanes | tShot | 24.44 (17/48) | 18.00 (11/48) | -6.44 |
| hold_lanes | afterEventPeeks | 1.00 (24/48) | 0.38 (24/48) | -0.62 |
| hold_lanes | afterEventUpS | 5.98 (24/48) | 4.30 (24/48) | -1.69 |
| hold_lanes | orderMoved | 9.12 (6/48) | 10.98 (6/48) | +1.87 |
| hold_lanes | tOrderMove | 5.25 (6/48) | 2.27 (6/48) | -2.98 |
| hold_lanes | orderInLook | 0.83 (6/48) | 0.67 (6/48) | -0.17 |
| hold_lanes | endClaim | 0.23 | 0.17 | -0.06 |
| hold_lanes | seenAtStart | 0.92 | 0.77 | -0.15 |
| hold_lanes | asked | 1.00 | 1.00 | +0.00 |

## bench_fighting_from_cover

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| hold_geometry | role | attack_and_order×6, edge_productive×6, low_productive×6, rise_short_window×6, rise_sustained×6, tall_blocked×6, unseen_mover×6 | attack_and_order×6, edge_productive×6, low_productive×6, rise_short_window×6, rise_sustained×6, tall_blocked×6, unseen_mover×6 |  |
| hold_geometry | samples | 364.74 | 366.57 | +1.83 |
| hold_geometry | arrived | 1.00 | 1.00 | +0.00 |
| hold_geometry | joint | 0.02 | 0.01 | -0.01 |
| hold_geometry | screen | 0.34 | 0.37 | +0.03 |
| hold_geometry | partial | 0.13 | 0.08 | -0.04 |
| hold_geometry | shoulders | 0.27 | 0.27 | +0.00 |
| hold_geometry | exposed | 0.48 | 0.44 | -0.05 |
| hold_geometry | stationaryOpen | 0.57 | 0.54 | -0.03 |
| hold_geometry | blindActionable | 0.33 | 0.43 | +0.10 |
| hold_geometry | crouchFrac | 0.73 | 0.73 | +0.00 |
| hold_geometry | standFrac | 0.03 | 0.04 | +0.01 |
| hold_geometry | proneFrac | 0.24 | 0.23 | -0.01 |
| hold_geometry | holdFrac | 0.39 | 0.37 | -0.02 |
| hold_geometry | attackFrac | 0.12 | 0.12 | +0.00 |
| hold_geometry | stanceChanges | 4.69 | 4.79 | +0.10 |
| hold_geometry | peekChanges | 0.05 | 0.24 | +0.19 |
| hold_geometry | shots | 32.02 | 29.74 | -2.29 |
| hold_geometry | lateShots | 30.29 | 28.36 | -1.93 |
| hold_geometry | screenShots | 5.50 | 7.02 | +1.52 |
| hold_geometry | screenHits | 2.60 | 3.38 | +0.79 |
| hold_geometry | screen2Shots | 5.52 | 7.95 | +2.43 |
| hold_geometry | screen2Hits | 2.60 | 3.88 | +1.29 |
| hold_geometry | otherHits | 13.21 | 10.48 | -2.74 |
| hold_geometry | firstShot | 16.25 (34/42) | 16.18 (33/42) | -0.07 |
| hold_geometry | firstRise | 7.52 (1/42) | 15.46 (4/42) | +7.94 |
| hold_geometry | firstReacq | 22.03 (31/42) | 29.03 (30/42) | +7.00 |
| hold_geometry | reacqCount | 1.38 | 1.00 | -0.38 |
| hold_geometry | orderProgress | 1.96 (6/42) | -0.54 (6/42) | -2.49 |
| hold_geometry | adjustedEnd | 0.00 | 0.00 | +0.00 |
| approach_and_recover | role | Land_BagFence_Long_F×12, Land_HBarrier_3_F×12 | Land_BagFence_Long_F×12, Land_HBarrier_3_F×12 |  |
| approach_and_recover | samples | 259.00 | 258.00 | -1.00 |
| approach_and_recover | arrived | 1.00 | 1.00 | +0.00 |
| approach_and_recover | joint | 0.01 | 0.01 | +0.00 |
| approach_and_recover | screen | 0.22 | 0.22 | -0.00 |
| approach_and_recover | partial | 0.56 | 0.55 | -0.01 |
| approach_and_recover | shoulders | 0.22 | 0.21 | -0.00 |
| approach_and_recover | exposed | 0.71 | 0.72 | +0.01 |
| approach_and_recover | stationaryOpen | 0.71 | 0.70 | -0.01 |
| approach_and_recover | blindActionable | 0.19 | 0.19 | -0.01 |
| approach_and_recover | crouchFrac | 0.61 | 0.62 | +0.01 |
| approach_and_recover | standFrac | 0.21 | 0.19 | -0.01 |
| approach_and_recover | proneFrac | 0.18 | 0.19 | +0.01 |
| approach_and_recover | holdFrac | 0.73 | 0.76 | +0.02 |
| approach_and_recover | attackFrac | 0.00 | 0.04 | +0.04 |
| approach_and_recover | stanceChanges | 4.33 | 4.21 | -0.12 |
| approach_and_recover | peekChanges | 2.00 | 1.92 | -0.08 |
| approach_and_recover | shots | 41.88 | 39.71 | -2.17 |
| approach_and_recover | lateShots | 40.54 | 38.50 | -2.04 |
| approach_and_recover | screenShots | 0.12 | 0.00 | -0.12 |
| approach_and_recover | screenHits | 0.00 | 0.00 | +0.00 |
| approach_and_recover | screen2Shots | 20.50 | 20.46 | -0.04 |
| approach_and_recover | screen2Hits | 10.42 | 10.12 | -0.29 |
| approach_and_recover | otherHits | 22.29 | 19.96 | -2.33 |
| approach_and_recover | firstShot | 11.54 | 11.33 | -0.21 |
| approach_and_recover | firstRise | 6.70 | 6.58 (23/24) | -0.12 |
| approach_and_recover | firstReacq | 0.00 | 0.00 | +0.00 |
| approach_and_recover | reacqCount | 2.62 | 3.21 | +0.58 |
| approach_and_recover | orderProgress | 6.99 | 7.36 | +0.37 |
| approach_and_recover | adjustedEnd | 0.00 | 0.00 | +0.00 |
