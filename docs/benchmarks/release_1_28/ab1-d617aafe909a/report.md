# bCombat A/B benchmark

- Artifact manifest v1 · ab1-d617aafe909a · fcc4e6925212b78bd9af793585a7aab9833776649b847992cf618a21589286bf
- **base**: `Git build` (4a6fe4336d0e0695b73343c70dcf0ae17a2f56c3)
- **head**: `Git build` (400184ac760fb2e7581f9611fd1192c190904652)
- Benchmarks: bench_opening, bench_edge_response. 1 repeat(s) and 5 container(s) per build, 75 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_opening

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| opening_hold | role | hidden×1, higher×1, lower×1, move×1, pressure×1, rise×1, sealed×1, short×1, turn×1 | hidden×1, higher×1, lower×1, move×1, pressure×1, rise×1, sealed×1, short×1, turn×1 |  |
| opening_hold | samples | 203.67 | 201.67 | -2.00 |
| opening_hold | progress | 22.54 | 22.68 | +0.14 |
| opening_hold | claimed | 0.00 | 0.00 | +0.00 |
| opening_hold | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_hold | leak | 0.00 | 0.00 | +0.00 |
| opening_hold | arrive | 4.49 | 3.23 | -1.26 |
| opening_hold | offer | 12.41 (5/9) | 9.53 (7/9) | -2.87 |
| opening_hold | riseDelay | 0.75 (4/9) | 0.64 (6/9) | -0.12 |
| opening_hold | sight | 14.08 (2/9) | 7.37 (2/9) | -6.71 |
| opening_hold | firstLink | 9.98 (3/9) | 0.63 (1/9) | -9.36 |
| opening_hold | obey | 4.01 | 3.89 | -0.12 |
| opening_hold | switches | 1.78 | 1.89 | +0.11 |
| opening_hold | entries | 0.67 | 0.78 | +0.11 |
| opening_hold | shots | 10.22 | 6.56 | -3.67 |
| opening_hold | links | 3.67 | 2.67 | -1.00 |
| opening_hold | fullLinks | 0.00 | 0.22 | +0.22 |
| opening_hold | protectedLinks | 3.67 | 1.67 | -2.00 |
| opening_hold | recoveredLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | earlyLinks | 1.00 | 0.44 | -0.56 |
| opening_hold | heldLinks | 2.33 | 2.56 | +0.22 |
| opening_hold | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | joint | 0.00 | 0.00 | +0.00 |
| opening_hold | usable | 0.10 | 0.04 | -0.06 |
| opening_hold | full | 0.69 | 0.75 | +0.06 |
| opening_hold | open | 0.09 | 0.09 | +0.00 |
| opening_hold | stillOpen | 0.09 | 0.09 | +0.00 |
| opening_hold | exposed | 0.10 | 0.11 | +0.01 |
| opening_hold | blind | 0.43 | 0.42 | -0.01 |
| opening_hold | attack | 0.00 | 0.00 | +0.00 |
| opening_hold | attackHold | 0.00 | 0.00 | +0.00 |
| opening_hold | drift | 0.00 | 0.00 | +0.00 |
| opening_hold | standing | 0.12 | 0.10 | -0.02 |
| opening_hold | looking | 0.00 | 0.06 | +0.06 |
| opening_hold | attackLook | 0.00 | 0.00 | +0.00 |
| opening_hold | direct | 0.12 | 0.07 | -0.05 |
| opening_recovery | role | brief×1, late×1, lost×1, lowGap×1, pressureGap×1, reopen×1 | brief×1, late×1, lost×1, lowGap×1, pressureGap×1, reopen×1 |  |
| opening_recovery | samples | 209.50 | 208.33 | -1.17 |
| opening_recovery | progress | 22.48 | 21.85 | -0.62 |
| opening_recovery | claimed | 0.00 | 0.00 | +0.00 |
| opening_recovery | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_recovery | leak | 0.00 | 0.00 | +0.00 |
| opening_recovery | arrive | 3.03 (5/6) | 3.02 (5/6) | -0.00 |
| opening_recovery | offer | 22.57 (2/6) | 14.15 (4/6) | -8.42 |
| opening_recovery | riseDelay | 0.50 (2/6) | 0.56 (4/6) | +0.06 |
| opening_recovery | sight | na (0/6) | 14.50 (3/6) |  |
| opening_recovery | firstLink | 0.10 (1/6) | 11.77 (4/6) | +11.67 |
| opening_recovery | obey | 4.10 | 4.04 | -0.06 |
| opening_recovery | switches | 1.00 | 1.83 | +0.83 |
| opening_recovery | entries | 0.33 | 0.67 | +0.33 |
| opening_recovery | shots | 4.83 | 13.00 | +8.17 |
| opening_recovery | links | 2.00 | 3.83 | +1.83 |
| opening_recovery | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | protectedLinks | 0.50 | 3.50 | +3.00 |
| opening_recovery | recoveredLinks | 0.00 | 2.67 | +2.67 |
| opening_recovery | earlyLinks | 0.50 | 0.33 | -0.17 |
| opening_recovery | heldLinks | 0.00 | 2.67 | +2.67 |
| opening_recovery | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | joint | 0.00 | 0.00 | +0.00 |
| opening_recovery | usable | 0.01 | 0.17 | +0.15 |
| opening_recovery | full | 0.43 | 0.29 | -0.14 |
| opening_recovery | open | 0.53 | 0.51 | -0.03 |
| opening_recovery | stillOpen | 0.46 | 0.46 | -0.00 |
| opening_recovery | exposed | 0.10 | 0.10 | +0.00 |
| opening_recovery | blind | 0.31 | 0.36 | +0.05 |
| opening_recovery | attack | 0.00 | 0.00 | +0.00 |
| opening_recovery | attackHold | 0.00 | 0.00 | +0.00 |
| opening_recovery | drift | 0.00 | 0.00 | +0.00 |
| opening_recovery | standing | 0.03 | 0.19 | +0.15 |
| opening_recovery | looking | 0.00 | 0.05 | +0.05 |
| opening_recovery | attackLook | 0.00 | 0.00 | +0.00 |
| opening_recovery | direct | 0.05 | 0.18 | +0.13 |
| opening_attack | role | red×1, redFlank×1, redMove×1, redWall×1, stop×1, stopFlank×1, stopMove×1, stopWall×1 | red×1, redFlank×1, redMove×1, redWall×1, stop×1, stopFlank×1, stopMove×1, stopWall×1 |  |
| opening_attack | samples | 209.00 | 212.00 | +3.00 |
| opening_attack | progress | 0.36 | 5.58 | +5.22 |
| opening_attack | claimed | 0.00 | 0.12 | +0.12 |
| opening_attack | stopEnd | 0.00 | 0.12 | +0.12 |
| opening_attack | leak | 0.00 | 0.00 | +0.00 |
| opening_attack | arrive | 1.02 (5/8) | 3.71 (5/8) | +2.69 |
| opening_attack | offer | 9.40 (4/8) | 1.26 (1/8) | -8.14 |
| opening_attack | riseDelay | 0.55 (4/8) | 0.76 (1/8) | +0.22 |
| opening_attack | sight | 5.28 (4/8) | 13.33 (2/8) | +8.05 |
| opening_attack | firstLink | 8.96 | 6.71 (4/8) | -2.25 |
| opening_attack | obey | 13.10 (4/8) | 5.83 (4/8) | -7.27 |
| opening_attack | switches | 3.88 | 3.62 | -0.25 |
| opening_attack | entries | 0.62 | 0.12 | -0.50 |
| opening_attack | shots | 19.12 | 11.12 | -8.00 |
| opening_attack | links | 6.88 | 2.50 | -4.38 |
| opening_attack | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_attack | protectedLinks | 1.50 | 0.12 | -1.38 |
| opening_attack | recoveredLinks | 0.00 | 0.00 | +0.00 |
| opening_attack | earlyLinks | 0.62 | 0.12 | -0.50 |
| opening_attack | heldLinks | 2.88 | 0.12 | -2.75 |
| opening_attack | attackLinks | 1.00 | 0.88 | -0.12 |
| opening_attack | joint | 0.01 | 0.01 | -0.00 |
| opening_attack | usable | 0.07 | 0.01 | -0.06 |
| opening_attack | full | 0.33 | 0.41 | +0.08 |
| opening_attack | open | 0.57 | 0.55 | -0.02 |
| opening_attack | stillOpen | 0.41 | 0.34 | -0.07 |
| opening_attack | exposed | 0.57 | 0.55 | -0.01 |
| opening_attack | blind | 0.26 | 0.20 | -0.06 |
| opening_attack | attack | 0.38 | 0.51 | +0.13 |
| opening_attack | attackHold | 0.12 | 0.12 | -0.00 |
| opening_attack | drift | 0.00 | 0.04 | +0.04 |
| opening_attack | standing | 0.23 | 0.24 | +0.01 |
| opening_attack | looking | 0.00 | 0.01 | +0.01 |
| opening_attack | attackLook | 0.00 | 0.00 | +0.00 |
| opening_attack | direct | 0.15 | 0.05 | -0.10 |

## bench_edge_response

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| edge_encounter | role | deep×1, inner×1, innerDuel×1, left×1, leftDuel×1, near×1, nearDuel×1, outer×1, outerDuel×1 | deep×1, inner×1, innerDuel×1, left×1, leftDuel×1, near×1, nearDuel×1, outer×1, outerDuel×1 |  |
| edge_encounter | samples | 182.00 | 182.00 | +0.00 |
| edge_encounter | acquired | 1.00 | 1.00 | +0.00 |
| edge_encounter | choices | 0.00 | 0.56 | +0.56 |
| edge_encounter | steps | 0.00 | 0.56 | +0.56 |
| edge_encounter | responded | 0.00 | 0.44 | +0.44 |
| edge_encounter | obeyed | 1.00 | 1.00 | +0.00 |
| edge_encounter | claimed | 0.00 | 0.00 | +0.00 |
| edge_encounter | stopEnd | 0.00 | 0.00 | +0.00 |
| edge_encounter | arrival | 4.53 | 3.08 (8/9) | -1.44 |
| edge_encounter | first | na (0/9) | 19.27 (4/9) |  |
| edge_encounter | obey | 3.88 | 4.08 | +0.20 |
| edge_encounter | stopDrift | na (0/9) | na (0/9) |  |
| edge_encounter | shots | 4.56 | 10.78 | +6.22 |
| edge_encounter | links | 2.33 | 3.44 | +1.11 |
| edge_encounter | heldLinks | 0.00 | 2.22 | +2.22 |
| edge_encounter | protectedLinks | 0.00 | 2.22 | +2.22 |
| edge_encounter | fullLinks | 0.00 | 0.11 | +0.11 |
| edge_encounter | seenLinks | 0.00 | 2.22 | +2.22 |
| edge_encounter | opposition | 0.00 | 4.78 | +4.78 |
| edge_encounter | incoming | 0.00 | 0.00 | +0.00 |
| edge_encounter | full | 0.96 | 0.71 | -0.24 |
| edge_encounter | partial | 0.96 | 0.97 | +0.01 |
| edge_encounter | both | 0.96 | 0.57 | -0.39 |
| edge_encounter | joint | 0.00 | 0.06 | +0.06 |
| edge_encounter | usable | 0.00 | 0.21 | +0.21 |
| edge_encounter | open | 0.04 | 0.03 | -0.02 |
| edge_encounter | stillOpen | 0.04 | 0.02 | -0.02 |
| edge_encounter | exposed | 0.04 | 0.03 | -0.02 |
| edge_encounter | holding | 0.95 | 0.89 | -0.06 |
| edge_encounter | walking | 0.00 | 0.04 | +0.04 |
| edge_encounter | drift | 0.00 | 0.00 | +0.00 |
| edge_changes | role | hidden×1, oblique×1, order×1, pass×1, prior×1, route×1, short×1, stop×1, wall×1 | hidden×1, oblique×1, order×1, pass×1, prior×1, route×1, short×1, stop×1, wall×1 |  |
| edge_changes | samples | 162.22 | 164.78 | +2.56 |
| edge_changes | acquired | 1.00 | 1.00 | +0.00 |
| edge_changes | choices | 0.00 | 0.67 | +0.67 |
| edge_changes | steps | 0.00 | 0.67 | +0.67 |
| edge_changes | responded | 0.00 | 0.11 | +0.11 |
| edge_changes | obeyed | 0.89 | 1.00 | +0.11 |
| edge_changes | claimed | 0.00 | 0.00 | +0.00 |
| edge_changes | stopEnd | 0.00 | 0.00 | +0.00 |
| edge_changes | arrival | 3.06 (8/9) | 3.02 (8/9) | -0.04 |
| edge_changes | first | na (0/9) | 14.94 (1/9) |  |
| edge_changes | obey | 3.41 (8/9) | 5.69 | +2.28 |
| edge_changes | stopDrift | 0.00 (1/9) | 0.45 (1/9) | +0.45 |
| edge_changes | shots | 2.00 | 5.33 | +3.33 |
| edge_changes | links | 0.33 | 1.89 | +1.56 |
| edge_changes | heldLinks | 0.00 | 1.89 | +1.89 |
| edge_changes | protectedLinks | 0.00 | 1.89 | +1.89 |
| edge_changes | fullLinks | 0.00 | 0.00 | +0.00 |
| edge_changes | seenLinks | 0.00 | 1.89 | +1.89 |
| edge_changes | opposition | 0.11 | 0.44 | +0.33 |
| edge_changes | incoming | 0.00 | 0.11 | +0.11 |
| edge_changes | full | 0.84 | 0.73 | -0.11 |
| edge_changes | partial | 0.84 | 0.81 | -0.03 |
| edge_changes | both | 0.84 | 0.73 | -0.11 |
| edge_changes | joint | 0.00 | 0.00 | +0.00 |
| edge_changes | usable | 0.00 | 0.07 | +0.07 |
| edge_changes | open | 0.16 | 0.19 | +0.03 |
| edge_changes | stillOpen | 0.13 | 0.13 | +0.01 |
| edge_changes | exposed | 0.05 | 0.08 | +0.03 |
| edge_changes | holding | 0.65 | 0.64 | -0.01 |
| edge_changes | walking | 0.00 | 0.06 | +0.06 |
| edge_changes | drift | 0.00 | 0.00 | +0.00 |
