# bCombat A/B benchmark

- Artifact manifest v1 · ab1-7a241b022981 · 0b9e549f81730a2ceca8cb4ed32ea1c2cd7148f7cf80d616339fd102dec61dc4
- **base**: `Git build` (4a6fe4336d0e0695b73343c70dcf0ae17a2f56c3)
- **head**: `Git build` (4a6fe4336d0e0695b73343c70dcf0ae17a2f56c3)
- Benchmarks: bench_opening. 6 repeat(s) and 6 container(s) per build, 535 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_opening

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| opening_hold | role | hidden×6, higher×6, lower×6, move×6, pressure×6, rise×6, sealed×6, short×6, turn×6 | hidden×6, higher×6, lower×6, move×6, pressure×6, rise×6, sealed×6, short×6, turn×6 |  |
| opening_hold | samples | 201.00 | 201.52 | +0.52 |
| opening_hold | progress | 22.48 | 22.34 | -0.14 |
| opening_hold | claimed | 0.00 | 0.00 | +0.00 |
| opening_hold | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_hold | leak | 0.00 | 0.00 | +0.00 |
| opening_hold | arrive | 3.56 | 4.30 | +0.74 |
| opening_hold | offer | 10.50 (34/54) | 10.92 (33/54) | +0.43 |
| opening_hold | riseDelay | 0.49 (32/54) | 0.55 (30/54) | +0.06 |
| opening_hold | sight | 12.37 (24/54) | 15.48 (22/54) | +3.10 |
| opening_hold | firstLink | 10.79 (25/54) | 12.25 (24/54) | +1.46 |
| opening_hold | obey | 3.98 | 4.06 | +0.08 |
| opening_hold | switches | 1.65 | 1.72 | +0.07 |
| opening_hold | entries | 0.69 | 0.78 | +0.09 |
| opening_hold | shots | 13.81 | 10.93 | -2.89 |
| opening_hold | links | 4.76 | 3.89 | -0.87 |
| opening_hold | fullLinks | 0.02 | 0.00 | -0.02 |
| opening_hold | protectedLinks | 3.39 | 3.39 | +0.00 |
| opening_hold | earlyLinks | 0.48 | 0.93 | +0.44 |
| opening_hold | heldLinks | 4.26 | 2.85 | -1.41 |
| opening_hold | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | joint | 0.01 | 0.00 | -0.00 |
| opening_hold | usable | 0.11 | 0.10 | -0.01 |
| opening_hold | full | 0.66 | 0.69 | +0.02 |
| opening_hold | open | 0.09 | 0.09 | -0.00 |
| opening_hold | stillOpen | 0.09 | 0.09 | -0.00 |
| opening_hold | exposed | 0.11 | 0.10 | -0.00 |
| opening_hold | blind | 0.43 | 0.42 | -0.02 |
| opening_hold | attack | 0.00 | 0.00 | +0.00 |
| opening_hold | attackHold | 0.00 | 0.00 | +0.00 |
| opening_hold | drift | 0.00 | 0.00 | +0.00 |
| opening_hold | standing | 0.16 | 0.14 | -0.03 |
| opening_recovery | role | brief×6, late×6, lost×6, lowGap×6, pressureGap×6, reopen×6 | brief×6, late×6, lost×6, lowGap×6, pressureGap×6, reopen×6 |  |
| opening_recovery | samples | 207.72 | 208.61 | +0.89 |
| opening_recovery | progress | 22.05 | 21.93 | -0.12 |
| opening_recovery | claimed | 0.00 | 0.00 | +0.00 |
| opening_recovery | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_recovery | leak | 0.00 | 0.00 | +0.00 |
| opening_recovery | arrive | 4.67 (29/36) | 4.50 (28/36) | -0.16 |
| opening_recovery | offer | 22.33 (7/36) | 22.39 (7/36) | +0.06 |
| opening_recovery | riseDelay | 0.57 (7/36) | 0.56 (7/36) | -0.01 |
| opening_recovery | sight | 21.84 (4/36) | 21.77 (1/36) | -0.06 |
| opening_recovery | firstLink | 0.20 (6/36) | 0.25 (6/36) | +0.05 |
| opening_recovery | obey | 4.03 | 4.03 | -0.00 |
| opening_recovery | switches | 0.28 | 0.33 | +0.06 |
| opening_recovery | entries | 0.19 | 0.19 | +0.00 |
| opening_recovery | shots | 4.58 | 5.03 | +0.44 |
| opening_recovery | links | 1.50 | 1.75 | +0.25 |
| opening_recovery | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | protectedLinks | 1.25 | 0.97 | -0.28 |
| opening_recovery | earlyLinks | 0.92 | 0.81 | -0.11 |
| opening_recovery | heldLinks | 0.33 | 0.17 | -0.17 |
| opening_recovery | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | joint | 0.00 | 0.00 | +0.00 |
| opening_recovery | usable | 0.04 | 0.03 | -0.01 |
| opening_recovery | full | 0.44 | 0.44 | +0.00 |
| opening_recovery | open | 0.46 | 0.49 | +0.03 |
| opening_recovery | stillOpen | 0.44 | 0.45 | +0.01 |
| opening_recovery | exposed | 0.11 | 0.11 | -0.00 |
| opening_recovery | blind | 0.25 | 0.27 | +0.02 |
| opening_recovery | attack | 0.00 | 0.00 | +0.00 |
| opening_recovery | attackHold | 0.00 | 0.00 | +0.00 |
| opening_recovery | drift | 0.00 | 0.00 | +0.00 |
| opening_recovery | standing | 0.02 | 0.02 | +0.00 |
| opening_attack | role | red×6, redFlank×6, redMove×6, redWall×6, stop×6, stopFlank×6, stopMove×6, stopWall×6 | red×6, redFlank×6, redMove×6, redWall×6, stop×6, stopFlank×6, stopMove×6, stopWall×6 |  |
| opening_attack | samples | 209.33 | 209.50 | +0.17 |
| opening_attack | progress | 9.71 | 8.00 | -1.71 |
| opening_attack | claimed | 0.04 | 0.04 | +0.00 |
| opening_attack | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_attack | leak | 0.00 | 0.00 | +0.00 |
| opening_attack | arrive | 2.72 (28/48) | 4.41 (31/48) | +1.70 |
| opening_attack | offer | 6.41 (11/48) | 6.50 (12/48) | +0.09 |
| opening_attack | riseDelay | 0.54 (11/48) | 0.52 (12/48) | -0.02 |
| opening_attack | sight | 10.51 (7/48) | 12.25 (7/48) | +1.74 |
| opening_attack | firstLink | 9.75 (31/48) | 10.01 (31/48) | +0.26 |
| opening_attack | obey | 6.83 (29/48) | 6.30 (27/48) | -0.53 |
| opening_attack | switches | 3.52 | 4.27 | +0.75 |
| opening_attack | entries | 0.29 | 0.42 | +0.12 |
| opening_attack | shots | 17.62 | 15.58 | -2.04 |
| opening_attack | links | 6.17 | 4.67 | -1.50 |
| opening_attack | fullLinks | 0.00 | 0.02 | +0.02 |
| opening_attack | protectedLinks | 0.42 | 0.40 | -0.02 |
| opening_attack | earlyLinks | 0.25 | 0.06 | -0.19 |
| opening_attack | heldLinks | 0.75 | 0.33 | -0.42 |
| opening_attack | attackLinks | 0.79 | 0.62 | -0.17 |
| opening_attack | joint | 0.01 | 0.01 | +0.00 |
| opening_attack | usable | 0.04 | 0.04 | -0.00 |
| opening_attack | full | 0.39 | 0.41 | +0.01 |
| opening_attack | open | 0.54 | 0.52 | -0.02 |
| opening_attack | stillOpen | 0.42 | 0.40 | -0.02 |
| opening_attack | exposed | 0.54 | 0.52 | -0.02 |
| opening_attack | blind | 0.26 | 0.22 | -0.04 |
| opening_attack | attack | 0.24 | 0.30 | +0.06 |
| opening_attack | attackHold | 0.08 | 0.08 | -0.00 |
| opening_attack | drift | 0.05 | 0.04 | -0.02 |
| opening_attack | standing | 0.14 | 0.19 | +0.05 |
