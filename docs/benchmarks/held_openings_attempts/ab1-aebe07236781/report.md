# bCombat A/B benchmark

- Artifact manifest v1 · ab1-aebe07236781 · 695cfe3f43081d1f937ea9feb2e60fa87737c56f00505e9e89c458135e975849
- **base**: `Git build` (4a6fe4336d0e0695b73343c70dcf0ae17a2f56c3)
- **head**: `Git build` (7e28454930a1974b6c2f764e1e4b8965ee07dc4d)
- Benchmarks: bench_opening, bench_hold_posture, bench_fighting_from_cover. 3 repeat(s) and 8 container(s) per build, 149 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_opening

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| opening_hold | role | hidden×3, higher×3, lower×3, move×3, pressure×3, rise×3, sealed×3, short×3, turn×3 | hidden×3, higher×3, lower×3, move×3, pressure×3, rise×3, sealed×3, short×3, turn×3 |  |
| opening_hold | samples | 202.26 | 201.67 | -0.59 |
| opening_hold | progress | 22.60 | 21.91 | -0.69 |
| opening_hold | claimed | 0.00 | 0.00 | +0.00 |
| opening_hold | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_hold | leak | 0.00 | 0.00 | +0.00 |
| opening_hold | arrive | 3.64 | 3.15 | -0.48 |
| opening_hold | offer | 10.85 (17/27) | 9.48 (19/27) | -1.37 |
| opening_hold | riseDelay | 0.52 (16/27) | 0.47 (18/27) | -0.05 |
| opening_hold | sight | 11.42 (11/27) | 11.23 (15/27) | -0.19 |
| opening_hold | firstLink | 10.12 (12/27) | 11.16 (15/27) | +1.04 |
| opening_hold | obey | 4.17 | 3.98 | -0.19 |
| opening_hold | switches | 1.52 | 1.67 | +0.15 |
| opening_hold | entries | 0.63 | 0.78 | +0.15 |
| opening_hold | shots | 13.63 | 16.33 | +2.70 |
| opening_hold | links | 4.89 | 6.63 | +1.74 |
| opening_hold | fullLinks | 0.04 | 0.00 | -0.04 |
| opening_hold | protectedLinks | 3.41 | 4.63 | +1.22 |
| opening_hold | recoveredLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | earlyLinks | 0.59 | 0.44 | -0.15 |
| opening_hold | heldLinks | 4.30 | 6.37 | +2.07 |
| opening_hold | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | joint | 0.01 | 0.00 | -0.00 |
| opening_hold | usable | 0.12 | 0.15 | +0.03 |
| opening_hold | full | 0.66 | 0.62 | -0.04 |
| opening_hold | open | 0.09 | 0.09 | -0.00 |
| opening_hold | stillOpen | 0.09 | 0.09 | -0.00 |
| opening_hold | exposed | 0.11 | 0.11 | +0.00 |
| opening_hold | blind | 0.42 | 0.43 | +0.01 |
| opening_hold | attack | 0.00 | 0.00 | +0.00 |
| opening_hold | attackHold | 0.00 | 0.00 | +0.00 |
| opening_hold | drift | 0.00 | 0.00 | +0.00 |
| opening_hold | standing | 0.16 | 0.22 | +0.06 |
| opening_hold | looking | 0.00 | 0.00 | +0.00 |
| opening_hold | attackLook | 0.00 | 0.00 | +0.00 |
| opening_hold | direct | 0.16 | 0.20 | +0.04 |
| opening_recovery | role | brief×3, late×3, lost×3, lowGap×3, pressureGap×3, reopen×3 | brief×3, late×3, lost×3, lowGap×3, pressureGap×3, reopen×3 |  |
| opening_recovery | samples | 208.11 | 207.11 | -1.00 |
| opening_recovery | progress | 22.44 | 22.52 | +0.09 |
| opening_recovery | claimed | 0.00 | 0.00 | +0.00 |
| opening_recovery | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_recovery | leak | 0.00 | 0.00 | +0.00 |
| opening_recovery | arrive | 4.41 (17/18) | 4.40 (16/18) | -0.01 |
| opening_recovery | offer | 18.28 (4/18) | 23.36 (1/18) | +5.08 |
| opening_recovery | riseDelay | 0.52 (3/18) | 0.50 (1/18) | -0.03 |
| opening_recovery | sight | 9.70 (2/18) | na (0/18) |  |
| opening_recovery | firstLink | 0.04 (3/18) | 0.29 (3/18) | +0.24 |
| opening_recovery | obey | 3.92 | 3.92 | +0.00 |
| opening_recovery | switches | 0.28 | 0.39 | +0.11 |
| opening_recovery | entries | 0.22 | 0.06 | -0.17 |
| opening_recovery | shots | 6.28 | 4.89 | -1.39 |
| opening_recovery | links | 2.28 | 1.44 | -0.83 |
| opening_recovery | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | protectedLinks | 2.28 | 0.78 | -1.50 |
| opening_recovery | recoveredLinks | 1.50 | 0.00 | -1.50 |
| opening_recovery | earlyLinks | 0.78 | 0.78 | +0.00 |
| opening_recovery | heldLinks | 1.56 | 0.00 | -1.56 |
| opening_recovery | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | joint | 0.00 | 0.00 | +0.00 |
| opening_recovery | usable | 0.06 | 0.02 | -0.04 |
| opening_recovery | full | 0.43 | 0.44 | +0.01 |
| opening_recovery | open | 0.45 | 0.47 | +0.03 |
| opening_recovery | stillOpen | 0.44 | 0.45 | +0.01 |
| opening_recovery | exposed | 0.11 | 0.11 | -0.00 |
| opening_recovery | blind | 0.33 | 0.30 | -0.04 |
| opening_recovery | attack | 0.00 | 0.00 | +0.00 |
| opening_recovery | attackHold | 0.00 | 0.00 | +0.00 |
| opening_recovery | drift | 0.00 | 0.00 | +0.00 |
| opening_recovery | standing | 0.01 | 0.01 | +0.00 |
| opening_recovery | looking | 0.00 | 0.00 | +0.00 |
| opening_recovery | attackLook | 0.00 | 0.00 | +0.00 |
| opening_recovery | direct | 0.04 | 0.03 | -0.01 |
| opening_attack | role | red×3, redFlank×3, redMove×3, redWall×3, stop×3, stopFlank×3, stopMove×3, stopWall×3 | red×3, redFlank×3, redMove×3, redWall×3, stop×3, stopFlank×3, stopMove×3, stopWall×3 |  |
| opening_attack | samples | 209.67 | 209.00 | -0.67 |
| opening_attack | progress | 1.88 | 7.29 | +5.41 |
| opening_attack | claimed | 0.08 | 0.00 | -0.08 |
| opening_attack | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_attack | leak | 0.00 | 0.00 | +0.00 |
| opening_attack | arrive | 3.41 (15/24) | 3.76 (15/24) | +0.35 |
| opening_attack | offer | 9.71 (8/24) | 9.18 (6/24) | -0.53 |
| opening_attack | riseDelay | 0.49 (8/24) | 0.59 (6/24) | +0.09 |
| opening_attack | sight | 6.20 (6/24) | 8.34 (6/24) | +2.14 |
| opening_attack | firstLink | 9.26 (17/24) | 8.89 (16/24) | -0.37 |
| opening_attack | obey | 6.17 (13/24) | 6.02 (14/24) | -0.15 |
| opening_attack | switches | 3.71 | 2.79 | -0.92 |
| opening_attack | entries | 0.46 | 0.25 | -0.21 |
| opening_attack | shots | 18.46 | 17.83 | -0.62 |
| opening_attack | links | 5.12 | 6.21 | +1.08 |
| opening_attack | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_attack | protectedLinks | 0.67 | 0.62 | -0.04 |
| opening_attack | recoveredLinks | 0.00 | 0.00 | +0.00 |
| opening_attack | earlyLinks | 0.50 | 0.54 | +0.04 |
| opening_attack | heldLinks | 1.29 | 1.29 | +0.00 |
| opening_attack | attackLinks | 0.83 | 1.46 | +0.62 |
| opening_attack | joint | 0.01 | 0.01 | +0.00 |
| opening_attack | usable | 0.06 | 0.04 | -0.02 |
| opening_attack | full | 0.38 | 0.39 | +0.00 |
| opening_attack | open | 0.53 | 0.56 | +0.03 |
| opening_attack | stillOpen | 0.38 | 0.42 | +0.04 |
| opening_attack | exposed | 0.54 | 0.56 | +0.02 |
| opening_attack | blind | 0.29 | 0.21 | -0.08 |
| opening_attack | attack | 0.37 | 0.31 | -0.06 |
| opening_attack | attackHold | 0.20 | 0.12 | -0.07 |
| opening_attack | drift | 0.05 | 0.07 | +0.03 |
| opening_attack | standing | 0.20 | 0.13 | -0.07 |
| opening_attack | looking | 0.00 | 0.00 | +0.00 |
| opening_attack | attackLook | 0.00 | 0.00 | +0.00 |
| opening_attack | direct | 0.14 | 0.11 | -0.04 |

## bench_hold_posture

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| hold_lanes | role | attack×3, low×3, moved×3, opposed×3, order×3, renew×3, rise×3, wall×3 | attack×3, low×3, moved×3, opposed×3, order×3, renew×3, rise×3, wall×3 |  |
| hold_lanes | held | 1.00 | 1.00 | +0.00 |
| hold_lanes | tHold | 2.93 | 2.97 | +0.04 |
| hold_lanes | releaseReason | threat_lost×20, max_hold_reached×2, new_order×2 | threat_lost×21, new_order×2, max_hold_reached×1 |  |
| hold_lanes | tRelease | 16.53 | 14.70 | -1.84 |
| hold_lanes | holdS | 17.06 | 14.60 | -2.46 |
| hold_lanes | jointS | 0.12 | 0.12 | +0.00 |
| hold_lanes | coverViewS | 2.38 | 2.07 | -0.31 |
| hold_lanes | obsS | 3.38 | 2.82 | -0.55 |
| hold_lanes | blindS | 10.69 | 9.60 | -1.10 |
| hold_lanes | exposedHoldS | 5.21 | 3.67 | -1.55 |
| hold_lanes | exposedStillS | 26.45 | 27.56 | +1.11 |
| hold_lanes | upHoldS | 1.24 | 1.55 | +0.31 |
| hold_lanes | upPressS | 0.04 | 0.00 | -0.04 |
| hold_lanes | peekS | 1.35 | 1.25 | -0.10 |
| hold_lanes | driftMax | 1.18 | 1.86 | +0.68 |
| hold_lanes | stanceChanges | 1.62 | 1.83 | +0.21 |
| hold_lanes | peekEnters | 0.50 | 0.54 | +0.04 |
| hold_lanes | shots | 37.67 | 34.67 | -3.00 |
| hold_lanes | screenHits | 0.00 | 0.00 | +0.00 |
| hold_lanes | otherHits | 21.54 | 20.92 | -0.62 |
| hold_lanes | enemyShots | 9.62 | 8.29 | -1.33 |
| hold_lanes | tView | 12.94 (8/24) | 20.70 (10/24) | +7.76 |
| hold_lanes | eventAt | 27.37 (3/24) | 20.70 (3/24) | -6.67 |
| hold_lanes | eventBlind | 4.67 (3/24) | 9.37 (3/24) | +4.70 |
| hold_lanes | tShot | 14.03 (4/24) | 23.82 (5/24) | +9.79 |
| hold_lanes | afterEventPeeks | 0.50 (12/24) | 0.67 (12/24) | +0.17 |
| hold_lanes | afterEventUpS | 6.21 (12/24) | 5.42 (12/24) | -0.79 |
| hold_lanes | orderMoved | 14.60 (3/24) | 14.07 (3/24) | -0.53 |
| hold_lanes | tOrderMove | 4.30 (3/24) | 2.40 (3/24) | -1.90 |
| hold_lanes | orderInLook | 0.33 (3/24) | 0.67 (3/24) | +0.33 |
| hold_lanes | endClaim | 0.33 | 0.25 | -0.08 |
| hold_lanes | seenAtStart | 0.67 | 0.62 | -0.04 |
| hold_lanes | asked | 1.00 | 1.00 | +0.00 |

## bench_fighting_from_cover

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| hold_geometry | role | attack_and_order×3, edge_productive×3, low_productive×3, rise_short_window×3, rise_sustained×3, tall_blocked×3, unseen_mover×3 | attack_and_order×3, edge_productive×3, low_productive×3, rise_short_window×3, rise_sustained×3, tall_blocked×3, unseen_mover×3 |  |
| hold_geometry | samples | 370.14 | 367.90 | -2.24 |
| hold_geometry | arrived | 1.00 | 1.00 | +0.00 |
| hold_geometry | joint | 0.02 | 0.05 | +0.03 |
| hold_geometry | screen | 0.34 | 0.34 | +0.00 |
| hold_geometry | partial | 0.16 | 0.11 | -0.04 |
| hold_geometry | shoulders | 0.28 | 0.26 | -0.03 |
| hold_geometry | exposed | 0.43 | 0.48 | +0.04 |
| hold_geometry | stationaryOpen | 0.58 | 0.53 | -0.04 |
| hold_geometry | blindActionable | 0.33 | 0.40 | +0.07 |
| hold_geometry | crouchFrac | 0.71 | 0.77 | +0.06 |
| hold_geometry | standFrac | 0.06 | 0.04 | -0.02 |
| hold_geometry | proneFrac | 0.23 | 0.18 | -0.04 |
| hold_geometry | holdFrac | 0.45 | 0.47 | +0.02 |
| hold_geometry | attackFrac | 0.10 | 0.12 | +0.02 |
| hold_geometry | stanceChanges | 4.67 | 4.24 | -0.43 |
| hold_geometry | peekChanges | 0.67 | 0.57 | -0.10 |
| hold_geometry | shots | 33.81 | 34.43 | +0.62 |
| hold_geometry | lateShots | 31.67 | 32.62 | +0.95 |
| hold_geometry | screenShots | 5.67 | 6.10 | +0.43 |
| hold_geometry | screenHits | 2.24 | 4.00 | +1.76 |
| hold_geometry | screen2Shots | 8.00 | 6.10 | -1.90 |
| hold_geometry | screen2Hits | 3.33 | 4.00 | +0.67 |
| hold_geometry | otherHits | 13.29 | 13.76 | +0.48 |
| hold_geometry | firstShot | 13.02 (16/21) | 12.66 (16/21) | -0.36 |
| hold_geometry | firstRise | 8.31 (6/21) | 16.01 (5/21) | +7.70 |
| hold_geometry | firstReacq | 17.35 (15/21) | 18.58 (17/21) | +1.23 |
| hold_geometry | reacqCount | 1.62 | 1.57 | -0.05 |
| hold_geometry | orderProgress | 0.53 (3/21) | 7.78 (3/21) | +7.25 |
| hold_geometry | adjustedEnd | 0.00 | 0.00 | +0.00 |
| approach_and_recover | role | Land_BagFence_Long_F×6, Land_HBarrier_3_F×6 | Land_BagFence_Long_F×6, Land_HBarrier_3_F×6 |  |
| approach_and_recover | samples | 257.33 | 256.67 | -0.67 |
| approach_and_recover | arrived | 1.00 | 1.00 | +0.00 |
| approach_and_recover | joint | 0.01 | 0.01 | -0.00 |
| approach_and_recover | screen | 0.22 | 0.24 | +0.02 |
| approach_and_recover | partial | 0.56 | 0.54 | -0.02 |
| approach_and_recover | shoulders | 0.22 | 0.24 | +0.02 |
| approach_and_recover | exposed | 0.71 | 0.71 | -0.00 |
| approach_and_recover | stationaryOpen | 0.69 | 0.69 | -0.00 |
| approach_and_recover | blindActionable | 0.20 | 0.22 | +0.02 |
| approach_and_recover | crouchFrac | 0.62 | 0.66 | +0.04 |
| approach_and_recover | standFrac | 0.20 | 0.16 | -0.04 |
| approach_and_recover | proneFrac | 0.19 | 0.19 | -0.00 |
| approach_and_recover | holdFrac | 0.74 | 0.74 | -0.00 |
| approach_and_recover | attackFrac | 0.00 | 0.00 | +0.00 |
| approach_and_recover | stanceChanges | 4.17 | 3.67 | -0.50 |
| approach_and_recover | peekChanges | 2.00 | 1.50 | -0.50 |
| approach_and_recover | shots | 41.25 | 40.58 | -0.67 |
| approach_and_recover | lateShots | 40.08 | 39.33 | -0.75 |
| approach_and_recover | screenShots | 0.17 | 0.17 | +0.00 |
| approach_and_recover | screenHits | 0.08 | 0.00 | -0.08 |
| approach_and_recover | screen2Shots | 20.92 | 21.08 | +0.17 |
| approach_and_recover | screen2Hits | 10.92 | 11.50 | +0.58 |
| approach_and_recover | otherHits | 20.67 | 22.08 | +1.42 |
| approach_and_recover | firstShot | 11.04 | 11.27 | +0.22 |
| approach_and_recover | firstRise | 6.80 | 6.44 (9/12) | -0.36 |
| approach_and_recover | firstReacq | 0.00 | 0.00 | +0.00 |
| approach_and_recover | reacqCount | 2.83 | 3.33 | +0.50 |
| approach_and_recover | orderProgress | 8.19 | 8.62 | +0.43 |
| approach_and_recover | adjustedEnd | 0.00 | 0.00 | +0.00 |
