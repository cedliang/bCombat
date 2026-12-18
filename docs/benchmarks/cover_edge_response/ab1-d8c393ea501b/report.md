# bCombat A/B benchmark

- Artifact manifest v1 · ab1-d8c393ea501b · 0eadccd024d66bd363f0a1e4a1a53d9a912797f58027ebdbb8a9dc02da3d8eb5
- **base**: `Git build` (4cae5aac4619d933f51a03c428afc8882ebe1bdf)
- **head**: `Git build` (4cae5aac4619d933f51a03c428afc8882ebe1bdf)
- Benchmarks: bench_opening, bench_edge_response. 4 repeat(s) and 8 container(s) per build, 161 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_opening

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| opening_hold | role | hidden×4, higher×4, lower×4, move×4, pressure×4, rise×4, sealed×4, short×4, turn×4 | hidden×4, higher×4, lower×4, move×4, pressure×4, rise×4, sealed×4, short×4, turn×4 |  |
| opening_hold | samples | 201.67 | 200.69 | -0.97 |
| opening_hold | progress | 21.98 | 22.63 | +0.64 |
| opening_hold | claimed | 0.00 | 0.00 | +0.00 |
| opening_hold | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_hold | leak | 0.00 | 0.00 | +0.00 |
| opening_hold | arrive | 4.26 | 3.87 | -0.39 |
| opening_hold | offer | 10.51 (25/36) | 10.00 (24/36) | -0.51 |
| opening_hold | riseDelay | 0.55 (23/36) | 0.53 (21/36) | -0.02 |
| opening_hold | sight | 12.70 (12/36) | 10.95 (10/36) | -1.75 |
| opening_hold | firstLink | 10.05 (14/36) | 9.45 (12/36) | -0.60 |
| opening_hold | obey | 3.98 | 3.98 | -0.00 |
| opening_hold | switches | 1.78 | 1.83 | +0.06 |
| opening_hold | entries | 0.78 | 0.75 | -0.03 |
| opening_hold | shots | 11.31 | 10.92 | -0.39 |
| opening_hold | links | 4.08 | 3.44 | -0.64 |
| opening_hold | fullLinks | 0.00 | 0.03 | +0.03 |
| opening_hold | protectedLinks | 3.25 | 2.50 | -0.75 |
| opening_hold | recoveredLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | earlyLinks | 0.83 | 0.67 | -0.17 |
| opening_hold | heldLinks | 3.22 | 2.78 | -0.44 |
| opening_hold | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | joint | 0.00 | 0.00 | +0.00 |
| opening_hold | usable | 0.12 | 0.07 | -0.05 |
| opening_hold | full | 0.69 | 0.72 | +0.03 |
| opening_hold | open | 0.09 | 0.09 | +0.00 |
| opening_hold | stillOpen | 0.09 | 0.09 | +0.00 |
| opening_hold | exposed | 0.10 | 0.11 | +0.00 |
| opening_hold | blind | 0.40 | 0.43 | +0.02 |
| opening_hold | attack | 0.00 | 0.00 | +0.00 |
| opening_hold | attackHold | 0.00 | 0.00 | +0.00 |
| opening_hold | drift | 0.00 | 0.00 | +0.00 |
| opening_hold | standing | 0.14 | 0.11 | -0.03 |
| opening_hold | looking | 0.05 | 0.05 | -0.00 |
| opening_hold | attackLook | 0.00 | 0.00 | +0.00 |
| opening_hold | direct | 0.16 | 0.11 | -0.05 |
| opening_recovery | role | brief×4, late×4, lost×4, lowGap×4, pressureGap×4, reopen×4 | brief×4, late×4, lost×4, lowGap×4, pressureGap×4, reopen×4 |  |
| opening_recovery | samples | 205.71 | 207.17 | +1.46 |
| opening_recovery | progress | 22.80 | 22.73 | -0.07 |
| opening_recovery | claimed | 0.00 | 0.00 | +0.00 |
| opening_recovery | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_recovery | leak | 0.00 | 0.00 | +0.00 |
| opening_recovery | arrive | 3.65 (21/24) | 3.09 (22/24) | -0.57 |
| opening_recovery | offer | 13.80 (14/24) | 12.35 (15/24) | -1.45 |
| opening_recovery | riseDelay | 0.49 (14/24) | 0.52 (14/24) | +0.03 |
| opening_recovery | sight | 14.58 (11/24) | 12.51 (11/24) | -2.06 |
| opening_recovery | firstLink | 11.05 (14/24) | 10.77 (13/24) | -0.28 |
| opening_recovery | obey | 4.11 | 4.09 | -0.02 |
| opening_recovery | switches | 1.50 | 1.38 | -0.12 |
| opening_recovery | entries | 0.62 | 0.62 | +0.00 |
| opening_recovery | shots | 12.46 | 12.88 | +0.42 |
| opening_recovery | links | 4.08 | 4.29 | +0.21 |
| opening_recovery | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | protectedLinks | 3.21 | 3.62 | +0.42 |
| opening_recovery | recoveredLinks | 2.54 | 3.00 | +0.46 |
| opening_recovery | earlyLinks | 0.58 | 0.62 | +0.04 |
| opening_recovery | heldLinks | 2.62 | 3.08 | +0.46 |
| opening_recovery | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | joint | 0.00 | 0.00 | -0.00 |
| opening_recovery | usable | 0.13 | 0.15 | +0.02 |
| opening_recovery | full | 0.32 | 0.31 | -0.01 |
| opening_recovery | open | 0.51 | 0.49 | -0.02 |
| opening_recovery | stillOpen | 0.46 | 0.46 | -0.01 |
| opening_recovery | exposed | 0.10 | 0.11 | +0.01 |
| opening_recovery | blind | 0.35 | 0.38 | +0.03 |
| opening_recovery | attack | 0.00 | 0.00 | +0.00 |
| opening_recovery | attackHold | 0.00 | 0.00 | +0.00 |
| opening_recovery | drift | 0.00 | 0.00 | +0.00 |
| opening_recovery | standing | 0.15 | 0.14 | -0.01 |
| opening_recovery | looking | 0.04 | 0.05 | +0.01 |
| opening_recovery | attackLook | 0.00 | 0.00 | +0.00 |
| opening_recovery | direct | 0.16 | 0.15 | -0.01 |
| opening_attack | role | red×4, redFlank×4, redMove×4, redWall×4, stop×4, stopFlank×4, stopMove×4, stopWall×4 | red×4, redFlank×4, redMove×4, redWall×4, stop×4, stopFlank×4, stopMove×4, stopWall×4 |  |
| opening_attack | samples | 212.50 | 208.75 | -3.75 |
| opening_attack | progress | 8.20 | 9.96 | +1.76 |
| opening_attack | claimed | 0.03 | 0.06 | +0.03 |
| opening_attack | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_attack | leak | 0.00 | 0.00 | +0.00 |
| opening_attack | arrive | 3.62 (21/32) | 2.47 (20/32) | -1.15 |
| opening_attack | offer | 3.57 (6/32) | 5.02 (7/32) | +1.45 |
| opening_attack | riseDelay | 0.55 (6/32) | 0.49 (7/32) | -0.06 |
| opening_attack | sight | 11.49 (8/32) | 8.20 (7/32) | -3.29 |
| opening_attack | firstLink | 11.44 (21/32) | 10.17 (18/32) | -1.27 |
| opening_attack | obey | 6.05 (21/32) | 6.62 (18/32) | +0.58 |
| opening_attack | switches | 3.78 | 3.81 | +0.03 |
| opening_attack | entries | 0.31 | 0.28 | -0.03 |
| opening_attack | shots | 15.84 | 13.88 | -1.97 |
| opening_attack | links | 5.38 | 3.41 | -1.97 |
| opening_attack | fullLinks | 0.06 | 0.00 | -0.06 |
| opening_attack | protectedLinks | 0.59 | 0.34 | -0.25 |
| opening_attack | recoveredLinks | 0.00 | 0.00 | +0.00 |
| opening_attack | earlyLinks | 0.03 | 0.25 | +0.22 |
| opening_attack | heldLinks | 0.97 | 1.31 | +0.34 |
| opening_attack | attackLinks | 0.72 | 0.12 | -0.59 |
| opening_attack | joint | 0.01 | 0.00 | -0.00 |
| opening_attack | usable | 0.03 | 0.03 | -0.00 |
| opening_attack | full | 0.49 | 0.43 | -0.05 |
| opening_attack | open | 0.43 | 0.48 | +0.05 |
| opening_attack | stillOpen | 0.33 | 0.35 | +0.02 |
| opening_attack | exposed | 0.44 | 0.49 | +0.05 |
| opening_attack | blind | 0.27 | 0.25 | -0.02 |
| opening_attack | attack | 0.28 | 0.30 | +0.01 |
| opening_attack | attackHold | 0.10 | 0.09 | -0.01 |
| opening_attack | drift | 0.06 | 0.04 | -0.02 |
| opening_attack | standing | 0.15 | 0.19 | +0.04 |
| opening_attack | looking | 0.02 | 0.04 | +0.02 |
| opening_attack | attackLook | 0.00 | 0.00 | +0.00 |
| opening_attack | direct | 0.11 | 0.12 | +0.01 |

## bench_edge_response

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| edge_encounter | role | deep×4, inner×4, innerDuel×4, left×4, leftDuel×4, near×4, nearDuel×4, outer×4, outerDuel×4 | deep×4, inner×4, innerDuel×4, left×4, leftDuel×4, near×4, nearDuel×4, outer×4, outerDuel×4 |  |
| edge_encounter | samples | 179.50 | 180.50 | +1.00 |
| edge_encounter | acquired | 0.14 | 0.25 | +0.11 |
| edge_encounter | choices | 0.00 | 0.00 | +0.00 |
| edge_encounter | steps | 0.00 | 0.00 | +0.00 |
| edge_encounter | responded | 0.00 | 0.00 | +0.00 |
| edge_encounter | obeyed | 1.00 | 1.00 | +0.00 |
| edge_encounter | claimed | 0.00 | 0.00 | +0.00 |
| edge_encounter | stopEnd | 0.00 | 0.00 | +0.00 |
| edge_encounter | arrival | 3.12 (12/36) | 3.36 (17/36) | +0.24 |
| edge_encounter | first | na (0/36) | na (0/36) |  |
| edge_encounter | obey | 3.88 | 3.87 | -0.01 |
| edge_encounter | stopDrift | na (0/36) | na (0/36) |  |
| edge_encounter | shots | 1.14 | 1.06 | -0.08 |
| edge_encounter | links | 0.50 | 0.58 | +0.08 |
| edge_encounter | heldLinks | 0.00 | 0.00 | +0.00 |
| edge_encounter | protectedLinks | 0.00 | 0.00 | +0.00 |
| edge_encounter | fullLinks | 0.00 | 0.00 | +0.00 |
| edge_encounter | seenLinks | 0.00 | 0.00 | +0.00 |
| edge_encounter | opposition | 0.00 | 0.00 | +0.00 |
| edge_encounter | incoming | 0.00 | 0.00 | +0.00 |
| edge_encounter | full | 0.67 | 0.74 | +0.07 |
| edge_encounter | partial | 0.67 | 0.74 | +0.07 |
| edge_encounter | both | 0.67 | 0.74 | +0.07 |
| edge_encounter | joint | 0.00 | 0.00 | +0.00 |
| edge_encounter | usable | 0.00 | 0.00 | +0.00 |
| edge_encounter | open | 0.33 | 0.26 | -0.07 |
| edge_encounter | stillOpen | 0.32 | 0.26 | -0.06 |
| edge_encounter | exposed | 0.33 | 0.26 | -0.07 |
| edge_encounter | holding | 0.33 | 0.46 | +0.13 |
| edge_encounter | walking | 0.00 | 0.00 | +0.00 |
| edge_encounter | drift | 0.00 | 0.00 | +0.00 |
| edge_changes | role | hidden×4, oblique×4, order×4, pass×4, prior×4, route×4, short×4, stop×4, wall×4 | hidden×4, oblique×4, order×4, pass×4, prior×4, route×4, short×4, stop×4, wall×4 |  |
| edge_changes | samples | 166.89 | 168.25 | +1.36 |
| edge_changes | acquired | 0.81 | 0.75 | -0.06 |
| edge_changes | choices | 0.00 | 0.00 | +0.00 |
| edge_changes | steps | 0.00 | 0.00 | +0.00 |
| edge_changes | responded | 0.00 | 0.00 | +0.00 |
| edge_changes | obeyed | 1.00 | 0.94 | -0.06 |
| edge_changes | claimed | 0.00 | 0.00 | +0.00 |
| edge_changes | stopEnd | 0.00 | 0.00 | +0.00 |
| edge_changes | arrival | 3.77 (26/36) | 3.94 (25/36) | +0.17 |
| edge_changes | first | na (0/36) | na (0/36) |  |
| edge_changes | obey | 6.36 | 4.48 (34/36) | -1.88 |
| edge_changes | stopDrift | 0.00 (4/36) | 0.00 (4/36) | +0.00 |
| edge_changes | shots | 2.75 | 2.58 | -0.17 |
| edge_changes | links | 0.61 | 0.42 | -0.19 |
| edge_changes | heldLinks | 0.00 | 0.00 | +0.00 |
| edge_changes | protectedLinks | 0.00 | 0.00 | +0.00 |
| edge_changes | fullLinks | 0.00 | 0.00 | +0.00 |
| edge_changes | seenLinks | 0.00 | 0.00 | +0.00 |
| edge_changes | opposition | 0.78 | 0.89 | +0.11 |
| edge_changes | incoming | 0.11 | 0.06 | -0.06 |
| edge_changes | full | 0.81 | 0.82 | +0.01 |
| edge_changes | partial | 0.81 | 0.82 | +0.01 |
| edge_changes | both | 0.81 | 0.82 | +0.01 |
| edge_changes | joint | 0.00 | 0.00 | +0.00 |
| edge_changes | usable | 0.00 | 0.00 | +0.00 |
| edge_changes | open | 0.18 | 0.18 | -0.00 |
| edge_changes | stillOpen | 0.15 | 0.14 | -0.01 |
| edge_changes | exposed | 0.08 | 0.07 | -0.01 |
| edge_changes | holding | 0.55 | 0.54 | -0.01 |
| edge_changes | walking | 0.00 | 0.00 | +0.00 |
| edge_changes | drift | 0.00 | 0.00 | +0.00 |
