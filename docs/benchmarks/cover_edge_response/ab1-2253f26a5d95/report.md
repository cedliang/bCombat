# bCombat A/B benchmark

- Artifact manifest v1 · ab1-2253f26a5d95 · d46a93c46af1c5ba8386ad977da8698e246a075be10045f4191775a301be3d6c
- **base**: `Git build` (4cae5aac4619d933f51a03c428afc8882ebe1bdf)
- **head**: `Git build` (fc2d8fd4ab3f74ce18585d5794b0ace69c0e5083)
- Benchmarks: bench_opening, bench_edge_response. 6 repeat(s) and 8 container(s) per build, 212 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_opening

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| opening_hold | role | hidden×6, higher×6, lower×6, move×6, pressure×6, rise×6, sealed×6, short×6, turn×6 | hidden×6, higher×6, lower×6, move×6, pressure×6, rise×6, sealed×6, short×6, turn×6 |  |
| opening_hold | samples | 199.56 | 200.74 | +1.19 |
| opening_hold | progress | 22.56 | 22.49 | -0.07 |
| opening_hold | claimed | 0.00 | 0.00 | +0.00 |
| opening_hold | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_hold | leak | 0.00 | 0.00 | +0.00 |
| opening_hold | arrive | 4.30 | 3.86 | -0.43 |
| opening_hold | offer | 10.67 (36/54) | 10.02 (38/54) | -0.65 |
| opening_hold | riseDelay | 0.51 (34/54) | 0.58 (31/54) | +0.07 |
| opening_hold | sight | 13.16 (17/54) | 11.59 (17/54) | -1.57 |
| opening_hold | firstLink | 10.00 (20/54) | 10.44 (20/54) | +0.44 |
| opening_hold | obey | 4.13 | 3.95 | -0.17 |
| opening_hold | switches | 1.81 | 1.76 | -0.06 |
| opening_hold | entries | 0.69 | 0.72 | +0.04 |
| opening_hold | shots | 10.61 | 10.74 | +0.13 |
| opening_hold | links | 3.39 | 3.48 | +0.09 |
| opening_hold | fullLinks | 0.00 | 0.06 | +0.06 |
| opening_hold | protectedLinks | 2.91 | 2.74 | -0.17 |
| opening_hold | recoveredLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | earlyLinks | 0.81 | 0.74 | -0.07 |
| opening_hold | heldLinks | 2.44 | 2.74 | +0.30 |
| opening_hold | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | joint | 0.00 | 0.00 | +0.00 |
| opening_hold | usable | 0.09 | 0.08 | -0.01 |
| opening_hold | full | 0.70 | 0.71 | +0.01 |
| opening_hold | open | 0.09 | 0.09 | -0.00 |
| opening_hold | stillOpen | 0.09 | 0.09 | +0.00 |
| opening_hold | exposed | 0.10 | 0.11 | +0.00 |
| opening_hold | blind | 0.42 | 0.43 | +0.01 |
| opening_hold | attack | 0.00 | 0.00 | +0.00 |
| opening_hold | attackHold | 0.00 | 0.00 | +0.00 |
| opening_hold | drift | 0.00 | 0.00 | +0.00 |
| opening_hold | standing | 0.12 | 0.12 | -0.00 |
| opening_hold | looking | 0.05 | 0.06 | +0.00 |
| opening_hold | attackLook | 0.00 | 0.00 | +0.00 |
| opening_hold | direct | 0.13 | 0.11 | -0.01 |
| opening_recovery | role | brief×6, late×6, lost×6, lowGap×6, pressureGap×6, reopen×6 | brief×6, late×6, lost×6, lowGap×6, pressureGap×6, reopen×6 |  |
| opening_recovery | samples | 206.97 | 207.97 | +1.00 |
| opening_recovery | progress | 21.86 | 22.26 | +0.40 |
| opening_recovery | claimed | 0.00 | 0.00 | +0.00 |
| opening_recovery | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_recovery | leak | 0.00 | 0.00 | +0.00 |
| opening_recovery | arrive | 4.24 (28/36) | 4.59 (30/36) | +0.35 |
| opening_recovery | offer | 13.40 (17/36) | 14.16 (18/36) | +0.76 |
| opening_recovery | riseDelay | 0.55 (17/36) | 0.51 (18/36) | -0.04 |
| opening_recovery | sight | 14.29 (14/36) | 15.50 (16/36) | +1.20 |
| opening_recovery | firstLink | 10.77 (18/36) | 11.42 (20/36) | +0.65 |
| opening_recovery | obey | 4.06 | 4.04 | -0.02 |
| opening_recovery | switches | 0.94 | 1.17 | +0.22 |
| opening_recovery | entries | 0.47 | 0.53 | +0.06 |
| opening_recovery | shots | 11.03 | 11.67 | +0.64 |
| opening_recovery | links | 3.56 | 3.86 | +0.31 |
| opening_recovery | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | protectedLinks | 3.28 | 3.36 | +0.08 |
| opening_recovery | recoveredLinks | 2.64 | 2.50 | -0.14 |
| opening_recovery | earlyLinks | 0.64 | 0.83 | +0.19 |
| opening_recovery | heldLinks | 2.69 | 2.56 | -0.14 |
| opening_recovery | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | joint | 0.00 | 0.00 | -0.00 |
| opening_recovery | usable | 0.14 | 0.14 | +0.00 |
| opening_recovery | full | 0.33 | 0.32 | -0.01 |
| opening_recovery | open | 0.48 | 0.47 | -0.00 |
| opening_recovery | stillOpen | 0.45 | 0.44 | -0.01 |
| opening_recovery | exposed | 0.11 | 0.11 | -0.00 |
| opening_recovery | blind | 0.30 | 0.31 | +0.01 |
| opening_recovery | attack | 0.00 | 0.00 | +0.00 |
| opening_recovery | attackHold | 0.00 | 0.00 | +0.00 |
| opening_recovery | drift | 0.00 | 0.00 | +0.00 |
| opening_recovery | standing | 0.12 | 0.14 | +0.02 |
| opening_recovery | looking | 0.04 | 0.03 | -0.00 |
| opening_recovery | attackLook | 0.00 | 0.00 | +0.00 |
| opening_recovery | direct | 0.14 | 0.16 | +0.02 |
| opening_attack | role | red×6, redFlank×6, redMove×6, redWall×6, stop×6, stopFlank×6, stopMove×6, stopWall×6 | red×6, redFlank×6, redMove×6, redWall×6, stop×6, stopFlank×6, stopMove×6, stopWall×6 |  |
| opening_attack | samples | 212.00 | 211.50 | -0.50 |
| opening_attack | progress | 11.59 | 8.93 | -2.67 |
| opening_attack | claimed | 0.06 | 0.02 | -0.04 |
| opening_attack | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_attack | leak | 0.00 | 0.00 | +0.00 |
| opening_attack | arrive | 2.95 (28/48) | 3.54 (30/48) | +0.59 |
| opening_attack | offer | 9.15 (13/48) | 6.77 (9/48) | -2.38 |
| opening_attack | riseDelay | 0.70 (13/48) | 0.54 (9/48) | -0.16 |
| opening_attack | sight | 7.75 (6/48) | 12.11 (7/48) | +4.36 |
| opening_attack | firstLink | 10.16 (32/48) | 10.32 (28/48) | +0.16 |
| opening_attack | obey | 6.39 (32/48) | 7.34 (29/48) | +0.95 |
| opening_attack | switches | 3.98 | 4.44 | +0.46 |
| opening_attack | entries | 0.29 | 0.25 | -0.04 |
| opening_attack | shots | 15.94 | 14.90 | -1.04 |
| opening_attack | links | 4.31 | 4.60 | +0.29 |
| opening_attack | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_attack | protectedLinks | 0.15 | 0.31 | +0.17 |
| opening_attack | recoveredLinks | 0.00 | 0.00 | +0.00 |
| opening_attack | earlyLinks | 0.15 | 0.27 | +0.12 |
| opening_attack | heldLinks | 0.31 | 0.44 | +0.12 |
| opening_attack | attackLinks | 0.33 | 0.54 | +0.21 |
| opening_attack | joint | 0.01 | 0.01 | -0.00 |
| opening_attack | usable | 0.02 | 0.03 | +0.00 |
| opening_attack | full | 0.42 | 0.42 | +0.00 |
| opening_attack | open | 0.52 | 0.49 | -0.03 |
| opening_attack | stillOpen | 0.41 | 0.36 | -0.04 |
| opening_attack | exposed | 0.53 | 0.50 | -0.02 |
| opening_attack | blind | 0.21 | 0.21 | +0.00 |
| opening_attack | attack | 0.22 | 0.29 | +0.07 |
| opening_attack | attackHold | 0.06 | 0.08 | +0.02 |
| opening_attack | drift | 0.05 | 0.04 | -0.01 |
| opening_attack | standing | 0.16 | 0.18 | +0.02 |
| opening_attack | looking | 0.02 | 0.02 | +0.01 |
| opening_attack | attackLook | 0.00 | 0.00 | -0.00 |
| opening_attack | direct | 0.11 | 0.09 | -0.02 |

## bench_edge_response

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| edge_encounter | role | deep×6, inner×6, innerDuel×6, left×6, leftDuel×6, near×6, nearDuel×6, outer×6, outerDuel×6 | deep×6, inner×6, innerDuel×6, left×6, leftDuel×6, near×6, nearDuel×6, outer×6, outerDuel×6 |  |
| edge_encounter | samples | 180.00 | 180.67 | +0.67 |
| edge_encounter | acquired | 0.41 | 0.48 | +0.07 |
| edge_encounter | choices | 0.00 | 0.11 | +0.11 |
| edge_encounter | steps | 0.00 | 0.11 | +0.11 |
| edge_encounter | responded | 0.00 | 0.11 | +0.11 |
| edge_encounter | obeyed | 1.00 | 1.00 | +0.00 |
| edge_encounter | claimed | 0.00 | 0.00 | +0.00 |
| edge_encounter | stopEnd | 0.00 | 0.00 | +0.00 |
| edge_encounter | arrival | 4.05 (25/54) | 4.46 (27/54) | +0.41 |
| edge_encounter | first | na (0/54) | 18.90 (6/54) |  |
| edge_encounter | obey | 3.90 | 3.85 | -0.05 |
| edge_encounter | stopDrift | na (0/54) | na (0/54) |  |
| edge_encounter | shots | 2.87 | 5.43 | +2.56 |
| edge_encounter | links | 1.06 | 2.31 | +1.26 |
| edge_encounter | heldLinks | 0.00 | 0.78 | +0.78 |
| edge_encounter | protectedLinks | 0.00 | 0.76 | +0.76 |
| edge_encounter | fullLinks | 0.00 | 0.33 | +0.33 |
| edge_encounter | seenLinks | 0.00 | 0.46 | +0.46 |
| edge_encounter | opposition | 0.94 | 2.24 | +1.30 |
| edge_encounter | incoming | 0.06 | 0.19 | +0.13 |
| edge_encounter | full | 0.73 | 0.68 | -0.05 |
| edge_encounter | partial | 0.73 | 0.73 | -0.00 |
| edge_encounter | both | 0.73 | 0.65 | -0.08 |
| edge_encounter | joint | 0.00 | 0.00 | +0.00 |
| edge_encounter | usable | 0.00 | 0.04 | +0.04 |
| edge_encounter | open | 0.27 | 0.27 | -0.00 |
| edge_encounter | stillOpen | 0.26 | 0.26 | -0.00 |
| edge_encounter | exposed | 0.27 | 0.28 | +0.01 |
| edge_encounter | holding | 0.45 | 0.48 | +0.03 |
| edge_encounter | walking | 0.00 | 0.01 | +0.01 |
| edge_encounter | drift | 0.00 | 0.00 | +0.00 |
| edge_changes | role | hidden×6, oblique×6, order×6, pass×6, prior×6, route×6, short×6, stop×6, wall×6 | hidden×6, oblique×6, order×6, pass×6, prior×6, route×6, short×6, stop×6, wall×6 |  |
| edge_changes | samples | 166.07 | 165.24 | -0.83 |
| edge_changes | acquired | 0.63 | 0.65 | +0.02 |
| edge_changes | choices | 0.00 | 0.28 | +0.28 |
| edge_changes | steps | 0.00 | 0.26 | +0.26 |
| edge_changes | responded | 0.00 | 0.00 | +0.00 |
| edge_changes | obeyed | 0.94 | 0.94 | +0.00 |
| edge_changes | claimed | 0.02 | 0.00 | -0.02 |
| edge_changes | stopEnd | 0.02 | 0.00 | -0.02 |
| edge_changes | arrival | 5.06 (41/54) | 4.45 (41/54) | -0.61 |
| edge_changes | first | na (0/54) | na (0/54) |  |
| edge_changes | obey | 4.19 (51/54) | 4.88 (51/54) | +0.69 |
| edge_changes | stopDrift | 0.00 (6/54) | 0.07 (6/54) | +0.07 |
| edge_changes | shots | 2.72 | 3.09 | +0.37 |
| edge_changes | links | 0.37 | 0.52 | +0.15 |
| edge_changes | heldLinks | 0.00 | 0.00 | +0.00 |
| edge_changes | protectedLinks | 0.00 | 0.00 | +0.00 |
| edge_changes | fullLinks | 0.00 | 0.00 | +0.00 |
| edge_changes | seenLinks | 0.00 | 0.00 | +0.00 |
| edge_changes | opposition | 1.70 | 1.44 | -0.26 |
| edge_changes | incoming | 0.17 | 0.26 | +0.09 |
| edge_changes | full | 0.80 | 0.82 | +0.01 |
| edge_changes | partial | 0.80 | 0.82 | +0.01 |
| edge_changes | both | 0.78 | 0.79 | +0.01 |
| edge_changes | joint | 0.00 | 0.00 | +0.00 |
| edge_changes | usable | 0.00 | 0.00 | +0.00 |
| edge_changes | open | 0.19 | 0.18 | -0.01 |
| edge_changes | stillOpen | 0.14 | 0.14 | -0.00 |
| edge_changes | exposed | 0.08 | 0.07 | -0.01 |
| edge_changes | holding | 0.50 | 0.52 | +0.01 |
| edge_changes | walking | 0.00 | 0.02 | +0.02 |
| edge_changes | drift | 0.00 | 0.00 | -0.00 |
