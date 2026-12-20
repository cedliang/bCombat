# bCombat A/B benchmark

- Artifact manifest v1 · ab1-8e84cef2a4ba · 23e2a69c47b620ef26d7c303309b72550b431189fb9b5540fef0f1d07e29a32f
- **base**: `Git build` (400184ac760fb2e7581f9611fd1192c190904652)
- **head**: `Git build` (400184ac760fb2e7581f9611fd1192c190904652)
- Benchmarks: bench_opening, bench_edge_response. 1 repeat(s) and 5 container(s) per build, 68 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_opening

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| opening_hold | role | hidden×1, higher×1, lower×1, move×1, pressure×1, rise×1, sealed×1, short×1, turn×1 | hidden×1, higher×1, lower×1, move×1, pressure×1, rise×1, sealed×1, short×1, turn×1 |  |
| opening_hold | samples | 199.00 | 201.78 | +2.78 |
| opening_hold | progress | 22.44 | 22.69 | +0.26 |
| opening_hold | claimed | 0.00 | 0.00 | +0.00 |
| opening_hold | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_hold | leak | 0.00 | 0.00 | +0.00 |
| opening_hold | arrive | 3.21 | 3.21 | -0.00 |
| opening_hold | offer | 9.62 (7/9) | 9.64 (7/9) | +0.02 |
| opening_hold | riseDelay | 0.53 (7/9) | 0.50 (5/9) | -0.02 |
| opening_hold | sight | 10.40 (3/9) | 8.70 (2/9) | -1.71 |
| opening_hold | firstLink | 10.60 (3/9) | 6.99 (2/9) | -3.62 |
| opening_hold | obey | 4.01 | 3.90 | -0.11 |
| opening_hold | switches | 1.44 | 1.33 | -0.11 |
| opening_hold | entries | 0.78 | 0.78 | +0.00 |
| opening_hold | shots | 11.44 | 7.67 | -3.78 |
| opening_hold | links | 3.00 | 3.33 | +0.33 |
| opening_hold | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | protectedLinks | 2.56 | 2.56 | +0.00 |
| opening_hold | recoveredLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | earlyLinks | 0.11 | 0.33 | +0.22 |
| opening_hold | heldLinks | 3.00 | 3.22 | +0.22 |
| opening_hold | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | joint | 0.01 | 0.00 | -0.01 |
| opening_hold | usable | 0.10 | 0.10 | +0.01 |
| opening_hold | full | 0.72 | 0.72 | -0.00 |
| opening_hold | open | 0.09 | 0.09 | -0.00 |
| opening_hold | stillOpen | 0.09 | 0.09 | -0.00 |
| opening_hold | exposed | 0.11 | 0.11 | +0.00 |
| opening_hold | blind | 0.42 | 0.35 | -0.07 |
| opening_hold | attack | 0.00 | 0.00 | +0.00 |
| opening_hold | attackHold | 0.00 | 0.00 | +0.00 |
| opening_hold | drift | 0.00 | 0.00 | +0.00 |
| opening_hold | standing | 0.11 | 0.12 | +0.01 |
| opening_hold | looking | 0.06 | 0.06 | +0.00 |
| opening_hold | attackLook | 0.00 | 0.00 | +0.00 |
| opening_hold | direct | 0.08 | 0.09 | +0.01 |
| opening_recovery | role | brief×1, late×1, lost×1, lowGap×1, pressureGap×1, reopen×1 | brief×1, late×1, lost×1, lowGap×1, pressureGap×1, reopen×1 |  |
| opening_recovery | samples | 206.50 | 204.67 | -1.83 |
| opening_recovery | progress | 22.66 | 22.67 | +0.02 |
| opening_recovery | claimed | 0.00 | 0.00 | +0.00 |
| opening_recovery | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_recovery | leak | 0.00 | 0.00 | +0.00 |
| opening_recovery | arrive | 3.04 | 2.96 (5/6) | -0.08 |
| opening_recovery | offer | 11.02 (4/6) | 13.42 (3/6) | +2.39 |
| opening_recovery | riseDelay | 0.57 (3/6) | 0.72 (3/6) | +0.15 |
| opening_recovery | sight | 11.79 (4/6) | 14.58 (3/6) | +2.79 |
| opening_recovery | firstLink | 11.18 (4/6) | 11.75 (4/6) | +0.56 |
| opening_recovery | obey | 3.85 | 3.90 | +0.05 |
| opening_recovery | switches | 1.17 | 1.33 | +0.17 |
| opening_recovery | entries | 0.67 | 0.50 | -0.17 |
| opening_recovery | shots | 17.00 | 12.83 | -4.17 |
| opening_recovery | links | 6.33 | 4.67 | -1.67 |
| opening_recovery | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | protectedLinks | 6.33 | 3.50 | -2.83 |
| opening_recovery | recoveredLinks | 6.17 | 3.00 | -3.17 |
| opening_recovery | earlyLinks | 0.17 | 0.50 | +0.33 |
| opening_recovery | heldLinks | 6.17 | 3.00 | -3.17 |
| opening_recovery | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | joint | 0.00 | 0.00 | -0.00 |
| opening_recovery | usable | 0.24 | 0.14 | -0.10 |
| opening_recovery | full | 0.31 | 0.33 | +0.03 |
| opening_recovery | open | 0.44 | 0.53 | +0.09 |
| opening_recovery | stillOpen | 0.44 | 0.45 | +0.01 |
| opening_recovery | exposed | 0.11 | 0.10 | -0.01 |
| opening_recovery | blind | 0.40 | 0.36 | -0.04 |
| opening_recovery | attack | 0.00 | 0.00 | +0.00 |
| opening_recovery | attackHold | 0.00 | 0.00 | +0.00 |
| opening_recovery | drift | 0.00 | 0.00 | +0.00 |
| opening_recovery | standing | 0.16 | 0.14 | -0.01 |
| opening_recovery | looking | 0.03 | 0.03 | -0.00 |
| opening_recovery | attackLook | 0.00 | 0.00 | +0.00 |
| opening_recovery | direct | 0.16 | 0.14 | -0.02 |
| opening_attack | role | red×1, redFlank×1, redMove×1, redWall×1, stop×1, stopFlank×1, stopMove×1, stopWall×1 | red×1, redFlank×1, redMove×1, redWall×1, stop×1, stopFlank×1, stopMove×1, stopWall×1 |  |
| opening_attack | samples | 211.00 | 214.00 | +3.00 |
| opening_attack | progress | 6.21 | 1.84 | -4.37 |
| opening_attack | claimed | 0.12 | 0.12 | +0.00 |
| opening_attack | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_attack | leak | 0.00 | 0.00 | +0.00 |
| opening_attack | arrive | 6.34 (6/8) | 4.53 (6/8) | -1.81 |
| opening_attack | offer | 14.79 (2/8) | 15.10 (3/8) | +0.31 |
| opening_attack | riseDelay | 0.65 (2/8) | 0.53 (3/8) | -0.12 |
| opening_attack | sight | 15.26 (2/8) | 13.75 (4/8) | -1.51 |
| opening_attack | firstLink | 8.94 (4/8) | 11.03 (6/8) | +2.09 |
| opening_attack | obey | 5.25 (5/8) | 5.32 (3/8) | +0.07 |
| opening_attack | switches | 3.12 | 3.12 | +0.00 |
| opening_attack | entries | 0.38 | 0.38 | +0.00 |
| opening_attack | shots | 14.75 | 19.12 | +4.38 |
| opening_attack | links | 3.88 | 6.25 | +2.38 |
| opening_attack | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_attack | protectedLinks | 0.00 | 0.50 | +0.50 |
| opening_attack | recoveredLinks | 0.00 | 0.00 | +0.00 |
| opening_attack | earlyLinks | 0.00 | 0.00 | +0.00 |
| opening_attack | heldLinks | 0.75 | 1.38 | +0.62 |
| opening_attack | attackLinks | 1.12 | 0.25 | -0.88 |
| opening_attack | joint | 0.01 | 0.01 | +0.00 |
| opening_attack | usable | 0.01 | 0.03 | +0.02 |
| opening_attack | full | 0.57 | 0.46 | -0.10 |
| opening_attack | open | 0.40 | 0.51 | +0.11 |
| opening_attack | stillOpen | 0.32 | 0.40 | +0.08 |
| opening_attack | exposed | 0.41 | 0.51 | +0.10 |
| opening_attack | blind | 0.26 | 0.34 | +0.08 |
| opening_attack | attack | 0.33 | 0.28 | -0.06 |
| opening_attack | attackHold | 0.09 | 0.18 | +0.09 |
| opening_attack | drift | 0.05 | 0.07 | +0.02 |
| opening_attack | standing | 0.06 | 0.11 | +0.05 |
| opening_attack | looking | 0.01 | 0.02 | +0.01 |
| opening_attack | attackLook | 0.00 | 0.00 | +0.00 |
| opening_attack | direct | 0.08 | 0.16 | +0.07 |

## bench_edge_response

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| edge_encounter | role | deep×1, inner×1, innerDuel×1, left×1, leftDuel×1, near×1, nearDuel×1, outer×1, outerDuel×1 | deep×1, inner×1, innerDuel×1, left×1, leftDuel×1, near×1, nearDuel×1, outer×1, outerDuel×1 |  |
| edge_encounter | samples | 181.00 | 179.00 | -2.00 |
| edge_encounter | acquired | 1.00 | 1.00 | +0.00 |
| edge_encounter | choices | 0.33 | 0.44 | +0.11 |
| edge_encounter | steps | 0.33 | 0.44 | +0.11 |
| edge_encounter | responded | 0.22 | 0.11 | -0.11 |
| edge_encounter | obeyed | 1.00 | 1.00 | +0.00 |
| edge_encounter | claimed | 0.00 | 0.00 | +0.00 |
| edge_encounter | stopEnd | 0.00 | 0.00 | +0.00 |
| edge_encounter | arrival | 5.28 | 4.70 (8/9) | -0.58 |
| edge_encounter | first | 22.34 (2/9) | 24.77 (1/9) | +2.42 |
| edge_encounter | obey | 3.78 | 3.76 | -0.02 |
| edge_encounter | stopDrift | na (0/9) | na (0/9) |  |
| edge_encounter | shots | 8.33 | 8.67 | +0.33 |
| edge_encounter | links | 2.67 | 3.11 | +0.44 |
| edge_encounter | heldLinks | 0.44 | 0.33 | -0.11 |
| edge_encounter | protectedLinks | 0.44 | 0.33 | -0.11 |
| edge_encounter | fullLinks | 0.00 | 0.00 | +0.00 |
| edge_encounter | seenLinks | 0.44 | 0.33 | -0.11 |
| edge_encounter | opposition | 3.67 | 1.89 | -1.78 |
| edge_encounter | incoming | 0.00 | 0.11 | +0.11 |
| edge_encounter | full | 0.82 | 0.77 | -0.04 |
| edge_encounter | partial | 0.93 | 0.93 | -0.01 |
| edge_encounter | both | 0.78 | 0.59 | -0.19 |
| edge_encounter | joint | 0.01 | 0.00 | -0.00 |
| edge_encounter | usable | 0.06 | 0.05 | -0.01 |
| edge_encounter | open | 0.06 | 0.07 | +0.01 |
| edge_encounter | stillOpen | 0.05 | 0.06 | +0.01 |
| edge_encounter | exposed | 0.06 | 0.07 | +0.00 |
| edge_encounter | holding | 0.92 | 0.84 | -0.08 |
| edge_encounter | walking | 0.03 | 0.03 | +0.00 |
| edge_encounter | drift | 0.00 | 0.00 | +0.00 |
| edge_changes | role | hidden×1, oblique×1, order×1, pass×1, prior×1, route×1, short×1, stop×1, wall×1 | hidden×1, oblique×1, order×1, pass×1, prior×1, route×1, short×1, stop×1, wall×1 |  |
| edge_changes | samples | 162.78 | 165.00 | +2.22 |
| edge_changes | acquired | 1.00 | 1.00 | +0.00 |
| edge_changes | choices | 0.56 | 0.78 | +0.22 |
| edge_changes | steps | 0.56 | 0.78 | +0.22 |
| edge_changes | responded | 0.00 | 0.11 | +0.11 |
| edge_changes | obeyed | 1.00 | 0.89 | -0.11 |
| edge_changes | claimed | 0.00 | 0.00 | +0.00 |
| edge_changes | stopEnd | 0.00 | 0.00 | +0.00 |
| edge_changes | arrival | 4.79 | 2.99 (8/9) | -1.80 |
| edge_changes | first | na (0/9) | 15.64 (1/9) |  |
| edge_changes | obey | 3.20 | 3.19 (8/9) | -0.01 |
| edge_changes | stopDrift | 0.23 (1/9) | 0.45 (1/9) | +0.21 |
| edge_changes | shots | 2.78 | 6.89 | +4.11 |
| edge_changes | links | 0.56 | 2.78 | +2.22 |
| edge_changes | heldLinks | 0.00 | 2.00 | +2.00 |
| edge_changes | protectedLinks | 0.00 | 1.78 | +1.78 |
| edge_changes | fullLinks | 0.00 | 0.00 | +0.00 |
| edge_changes | seenLinks | 0.00 | 1.78 | +1.78 |
| edge_changes | opposition | 2.11 | 1.56 | -0.56 |
| edge_changes | incoming | 0.22 | 0.00 | -0.22 |
| edge_changes | full | 0.77 | 0.72 | -0.06 |
| edge_changes | partial | 0.77 | 0.79 | +0.02 |
| edge_changes | both | 0.69 | 0.71 | +0.02 |
| edge_changes | joint | 0.00 | 0.00 | -0.00 |
| edge_changes | usable | 0.00 | 0.07 | +0.07 |
| edge_changes | open | 0.22 | 0.20 | -0.02 |
| edge_changes | stillOpen | 0.14 | 0.17 | +0.02 |
| edge_changes | exposed | 0.11 | 0.10 | -0.02 |
| edge_changes | holding | 0.68 | 0.63 | -0.05 |
| edge_changes | walking | 0.03 | 0.06 | +0.03 |
| edge_changes | drift | 0.00 | 0.00 | +0.00 |
