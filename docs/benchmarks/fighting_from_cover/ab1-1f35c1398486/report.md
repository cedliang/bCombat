# bCombat A/B benchmark

- Artifact manifest v1 · ab1-1f35c1398486 · 879af326be80b8962f2d1ef13462423bc338b584e303f72c93051a37a8d1f604
- **base**: `Git build` (4a6fe4336d0e0695b73343c70dcf0ae17a2f56c3)
- **head**: `Git build` (4a6fe4336d0e0695b73343c70dcf0ae17a2f56c3)
- Benchmarks: bench_opening. 6 repeat(s) and 6 container(s) per build, 687 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_opening

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| opening_hold | role | hidden×6, higher×6, lower×6, move×6, pressure×6, rise×6, sealed×6, short×6, turn×6 | hidden×6, higher×6, lower×6, move×6, pressure×6, rise×6, sealed×6, short×6, turn×6 |  |
| opening_hold | samples | 203.26 | 201.07 | -2.19 |
| opening_hold | progress | 22.43 | 22.35 | -0.08 |
| opening_hold | claimed | 0.00 | 0.00 | +0.00 |
| opening_hold | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_hold | leak | 0.00 | 0.00 | +0.00 |
| opening_hold | arrive | 3.83 | 4.04 | +0.21 |
| opening_hold | offer | 10.19 (33/54) | 10.67 (32/54) | +0.48 |
| opening_hold | riseDelay | 0.54 (30/54) | 0.48 (32/54) | -0.05 |
| opening_hold | sight | 12.47 (23/54) | 12.85 (22/54) | +0.38 |
| opening_hold | firstLink | 10.66 (24/54) | 11.32 (26/54) | +0.67 |
| opening_hold | obey | 3.93 | 3.94 | +0.00 |
| opening_hold | switches | 1.61 | 1.65 | +0.04 |
| opening_hold | entries | 0.67 | 0.69 | +0.02 |
| opening_hold | shots | 13.37 | 13.67 | +0.30 |
| opening_hold | links | 4.28 | 5.04 | +0.76 |
| opening_hold | fullLinks | 0.00 | 0.02 | +0.02 |
| opening_hold | protectedLinks | 3.17 | 3.89 | +0.72 |
| opening_hold | earlyLinks | 0.70 | 0.83 | +0.13 |
| opening_hold | heldLinks | 3.57 | 4.02 | +0.44 |
| opening_hold | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | joint | 0.00 | 0.01 | +0.00 |
| opening_hold | usable | 0.11 | 0.12 | +0.01 |
| opening_hold | full | 0.67 | 0.66 | -0.00 |
| opening_hold | open | 0.09 | 0.09 | +0.00 |
| opening_hold | stillOpen | 0.09 | 0.09 | +0.00 |
| opening_hold | exposed | 0.11 | 0.11 | -0.00 |
| opening_hold | blind | 0.44 | 0.44 | -0.00 |
| opening_hold | attack | 0.00 | 0.00 | +0.00 |
| opening_hold | attackHold | 0.00 | 0.00 | +0.00 |
| opening_hold | drift | 0.00 | 0.00 | +0.00 |
| opening_hold | standing | 0.16 | 0.16 | -0.00 |
| opening_hold | looking | 0.00 | 0.00 | +0.00 |
| opening_hold | attackLook | 0.00 | 0.00 | +0.00 |
| opening_hold | direct | 0.16 | 0.17 | +0.01 |
| opening_recovery | role | brief×6, late×6, lost×6, lowGap×6, pressureGap×6, reopen×6 | brief×6, late×6, lost×6, lowGap×6, pressureGap×6, reopen×6 |  |
| opening_recovery | samples | 210.89 | 209.83 | -1.06 |
| opening_recovery | progress | 22.17 | 21.76 | -0.41 |
| opening_recovery | claimed | 0.00 | 0.00 | +0.00 |
| opening_recovery | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_recovery | leak | 0.00 | 0.00 | +0.00 |
| opening_recovery | arrive | 4.19 (27/36) | 4.16 (26/36) | -0.03 |
| opening_recovery | offer | 22.39 (6/36) | 23.44 (6/36) | +1.05 |
| opening_recovery | riseDelay | 0.51 (6/36) | 0.45 (6/36) | -0.05 |
| opening_recovery | sight | 23.09 (2/36) | 24.15 (3/36) | +1.07 |
| opening_recovery | firstLink | 0.09 (6/36) | 0.15 (6/36) | +0.06 |
| opening_recovery | obey | 4.01 | 4.09 | +0.08 |
| opening_recovery | switches | 0.31 | 0.28 | -0.03 |
| opening_recovery | entries | 0.17 | 0.17 | +0.00 |
| opening_recovery | shots | 4.50 | 4.11 | -0.39 |
| opening_recovery | links | 1.33 | 1.28 | -0.06 |
| opening_recovery | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | protectedLinks | 0.69 | 0.78 | +0.08 |
| opening_recovery | earlyLinks | 0.64 | 0.78 | +0.14 |
| opening_recovery | heldLinks | 0.06 | 0.03 | -0.03 |
| opening_recovery | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | joint | 0.00 | 0.00 | +0.00 |
| opening_recovery | usable | 0.03 | 0.02 | -0.01 |
| opening_recovery | full | 0.44 | 0.44 | -0.00 |
| opening_recovery | open | 0.50 | 0.48 | -0.03 |
| opening_recovery | stillOpen | 0.46 | 0.45 | -0.00 |
| opening_recovery | exposed | 0.11 | 0.11 | -0.00 |
| opening_recovery | blind | 0.25 | 0.26 | +0.02 |
| opening_recovery | attack | 0.00 | 0.00 | +0.00 |
| opening_recovery | attackHold | 0.00 | 0.00 | +0.00 |
| opening_recovery | drift | 0.00 | 0.00 | +0.00 |
| opening_recovery | standing | 0.02 | 0.02 | -0.00 |
| opening_recovery | looking | 0.00 | 0.00 | +0.00 |
| opening_recovery | attackLook | 0.00 | 0.00 | +0.00 |
| opening_recovery | direct | 0.04 | 0.03 | -0.01 |
| opening_attack | role | red×6, redFlank×6, redMove×6, redWall×6, stop×6, stopFlank×6, stopMove×6, stopWall×6 | red×6, redFlank×6, redMove×6, redWall×6, stop×6, stopFlank×6, stopMove×6, stopWall×6 |  |
| opening_attack | samples | 210.83 | 209.50 | -1.33 |
| opening_attack | progress | 8.65 | 6.54 | -2.11 |
| opening_attack | claimed | 0.02 | 0.04 | +0.02 |
| opening_attack | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_attack | leak | 0.00 | 0.00 | +0.00 |
| opening_attack | arrive | 4.16 (30/48) | 2.24 (27/48) | -1.92 |
| opening_attack | offer | 7.68 (12/48) | 8.14 (14/48) | +0.45 |
| opening_attack | riseDelay | 0.57 (12/48) | 0.49 (13/48) | -0.08 |
| opening_attack | sight | 10.63 (7/48) | 8.61 (7/48) | -2.02 |
| opening_attack | firstLink | 8.07 (29/48) | 10.44 (34/48) | +2.37 |
| opening_attack | obey | 6.58 (29/48) | 6.08 (26/48) | -0.51 |
| opening_attack | switches | 3.67 | 3.44 | -0.23 |
| opening_attack | entries | 0.33 | 0.38 | +0.04 |
| opening_attack | shots | 16.40 | 17.46 | +1.06 |
| opening_attack | links | 5.58 | 5.54 | -0.04 |
| opening_attack | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_attack | protectedLinks | 0.71 | 1.02 | +0.31 |
| opening_attack | earlyLinks | 0.52 | 0.29 | -0.23 |
| opening_attack | heldLinks | 0.50 | 0.67 | +0.17 |
| opening_attack | attackLinks | 0.44 | 0.62 | +0.19 |
| opening_attack | joint | 0.01 | 0.01 | +0.00 |
| opening_attack | usable | 0.05 | 0.07 | +0.02 |
| opening_attack | full | 0.40 | 0.41 | +0.01 |
| opening_attack | open | 0.52 | 0.50 | -0.02 |
| opening_attack | stillOpen | 0.39 | 0.38 | -0.02 |
| opening_attack | exposed | 0.52 | 0.51 | -0.01 |
| opening_attack | blind | 0.22 | 0.21 | -0.01 |
| opening_attack | attack | 0.32 | 0.27 | -0.05 |
| opening_attack | attackHold | 0.09 | 0.08 | -0.01 |
| opening_attack | drift | 0.04 | 0.05 | +0.00 |
| opening_attack | standing | 0.17 | 0.20 | +0.02 |
| opening_attack | looking | 0.00 | 0.00 | +0.00 |
| opening_attack | attackLook | 0.00 | 0.00 | +0.00 |
| opening_attack | direct | 0.12 | 0.15 | +0.03 |
