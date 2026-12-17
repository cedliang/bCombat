# bCombat A/B benchmark

- Artifact manifest v1 · ab1-af66f91df462 · beea065f4191599acc3673a82a5c3b21a237bf3756ba4c7606d68e51deeb77cf
- **base**: `Git build` (904c537fe16a918ae6b32b2ba5d66decf1a99665)
- **head**: `Git build` (4a6fe4336d0e0695b73343c70dcf0ae17a2f56c3)
- Benchmarks: bench_opening. 6 repeat(s) and 6 container(s) per build, 1090 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_opening

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| opening_hold | role | hidden×6, higher×6, lower×6, move×6, pressure×6, rise×6, sealed×6, short×6, turn×6 | hidden×6, higher×6, lower×6, move×6, pressure×6, rise×6, sealed×6, short×6, turn×6 |  |
| opening_hold | samples | 201.72 | 203.39 | +1.67 |
| opening_hold | progress | 22.14 | 21.39 | -0.75 |
| opening_hold | claimed | 0.00 | 0.00 | +0.00 |
| opening_hold | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_hold | leak | 0.00 | 0.00 | +0.00 |
| opening_hold | arrive | 3.82 | 4.07 | +0.25 |
| opening_hold | offer | 10.71 (39/54) | 10.38 (32/54) | -0.34 |
| opening_hold | riseDelay | 0.53 (32/54) | 0.58 (32/54) | +0.04 |
| opening_hold | sight | 12.14 (19/54) | 14.24 (23/54) | +2.10 |
| opening_hold | firstLink | 9.86 (21/54) | 11.47 (25/54) | +1.61 |
| opening_hold | obey | 4.00 | 4.00 | -0.00 |
| opening_hold | switches | 1.85 | 1.80 | -0.06 |
| opening_hold | entries | 0.78 | 0.70 | -0.07 |
| opening_hold | shots | 11.91 | 12.41 | +0.50 |
| opening_hold | links | 4.04 | 4.13 | +0.09 |
| opening_hold | fullLinks | 0.04 | 0.00 | -0.04 |
| opening_hold | protectedLinks | 3.07 | 3.20 | +0.13 |
| opening_hold | earlyLinks | 0.80 | 0.89 | +0.09 |
| opening_hold | heldLinks | 3.31 | 3.22 | -0.09 |
| opening_hold | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | joint | 0.00 | 0.00 | +0.00 |
| opening_hold | usable | 0.09 | 0.09 | +0.00 |
| opening_hold | full | 0.70 | 0.67 | -0.02 |
| opening_hold | open | 0.09 | 0.09 | +0.00 |
| opening_hold | stillOpen | 0.09 | 0.09 | +0.00 |
| opening_hold | exposed | 0.11 | 0.11 | -0.00 |
| opening_hold | blind | 0.44 | 0.45 | +0.02 |
| opening_hold | attack | 0.00 | 0.00 | +0.00 |
| opening_hold | attackHold | 0.00 | 0.00 | +0.00 |
| opening_hold | drift | 0.00 | 0.00 | +0.00 |
| opening_hold | standing | 0.13 | 0.15 | +0.02 |
| opening_recovery | role | brief×6, late×6, lost×6, lowGap×6, pressureGap×6, reopen×6 | brief×6, late×6, lost×6, lowGap×6, pressureGap×6, reopen×6 |  |
| opening_recovery | samples | 207.83 | 209.97 | +2.14 |
| opening_recovery | progress | 21.84 | 21.95 | +0.11 |
| opening_recovery | claimed | 0.00 | 0.00 | +0.00 |
| opening_recovery | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_recovery | leak | 0.00 | 0.00 | +0.00 |
| opening_recovery | arrive | 4.32 (26/36) | 4.70 (30/36) | +0.38 |
| opening_recovery | offer | 14.18 (15/36) | 22.57 (7/36) | +8.39 |
| opening_recovery | riseDelay | 0.49 (15/36) | 0.47 (7/36) | -0.02 |
| opening_recovery | sight | 16.28 (18/36) | 20.82 (3/36) | +4.54 |
| opening_recovery | firstLink | 11.15 (20/36) | 0.32 (6/36) | -10.83 |
| opening_recovery | obey | 4.19 | 4.07 | -0.12 |
| opening_recovery | switches | 0.75 | 0.31 | -0.44 |
| opening_recovery | entries | 0.42 | 0.19 | -0.22 |
| opening_recovery | shots | 11.61 | 4.97 | -6.64 |
| opening_recovery | links | 4.47 | 1.31 | -3.17 |
| opening_recovery | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | protectedLinks | 3.97 | 1.25 | -2.72 |
| opening_recovery | earlyLinks | 0.97 | 0.69 | -0.28 |
| opening_recovery | heldLinks | 3.00 | 0.61 | -2.39 |
| opening_recovery | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | joint | 0.00 | 0.00 | -0.00 |
| opening_recovery | usable | 0.15 | 0.04 | -0.11 |
| opening_recovery | full | 0.33 | 0.44 | +0.11 |
| opening_recovery | open | 0.49 | 0.45 | -0.04 |
| opening_recovery | stillOpen | 0.45 | 0.43 | -0.02 |
| opening_recovery | exposed | 0.11 | 0.11 | -0.00 |
| opening_recovery | blind | 0.27 | 0.27 | -0.00 |
| opening_recovery | attack | 0.00 | 0.00 | +0.00 |
| opening_recovery | attackHold | 0.00 | 0.00 | +0.00 |
| opening_recovery | drift | 0.00 | 0.00 | +0.00 |
| opening_recovery | standing | 0.13 | 0.01 | -0.11 |
| opening_attack | role | red×6, redFlank×6, redMove×6, redWall×6, stop×6, stopFlank×6, stopMove×6, stopWall×6 | red×6, redFlank×6, redMove×6, redWall×6, stop×6, stopFlank×6, stopMove×6, stopWall×6 |  |
| opening_attack | samples | 209.67 | 211.50 | +1.83 |
| opening_attack | progress | 11.02 | 6.28 | -4.74 |
| opening_attack | claimed | 0.00 | 0.02 | +0.02 |
| opening_attack | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_attack | leak | 0.00 | 0.00 | +0.00 |
| opening_attack | arrive | 4.25 (31/48) | 1.25 (26/48) | -3.00 |
| opening_attack | offer | 2.36 (5/48) | 8.43 (13/48) | +6.07 |
| opening_attack | riseDelay | 0.51 (5/48) | 0.67 (13/48) | +0.16 |
| opening_attack | sight | 14.40 (7/48) | 10.26 (8/48) | -4.14 |
| opening_attack | firstLink | 8.64 (23/48) | 10.54 (31/48) | +1.90 |
| opening_attack | obey | 5.80 (33/48) | 7.80 (26/48) | +2.00 |
| opening_attack | switches | 4.15 | 3.52 | -0.62 |
| opening_attack | entries | 0.17 | 0.33 | +0.17 |
| opening_attack | shots | 13.88 | 15.90 | +2.02 |
| opening_attack | links | 4.04 | 4.83 | +0.79 |
| opening_attack | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_attack | protectedLinks | 0.38 | 0.52 | +0.15 |
| opening_attack | earlyLinks | 0.33 | 0.21 | -0.12 |
| opening_attack | heldLinks | 0.50 | 0.48 | -0.02 |
| opening_attack | attackLinks | 0.21 | 0.75 | +0.54 |
| opening_attack | joint | 0.01 | 0.01 | +0.00 |
| opening_attack | usable | 0.03 | 0.04 | +0.01 |
| opening_attack | full | 0.43 | 0.40 | -0.03 |
| opening_attack | open | 0.50 | 0.53 | +0.03 |
| opening_attack | stillOpen | 0.39 | 0.40 | +0.01 |
| opening_attack | exposed | 0.51 | 0.53 | +0.02 |
| opening_attack | blind | 0.19 | 0.22 | +0.03 |
| opening_attack | attack | 0.23 | 0.34 | +0.11 |
| opening_attack | attackHold | 0.09 | 0.09 | +0.01 |
| opening_attack | drift | 0.04 | 0.05 | +0.01 |
| opening_attack | standing | 0.16 | 0.19 | +0.03 |
