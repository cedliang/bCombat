# bCombat A/B benchmark

- Artifact manifest v1 · ab1-f047c2cdb6cc · 99a22c5335d76a0bcc178cac07d775a2ce9ee6dd13c60699362375d7ee950d61
- **base**: `Git build` (4ddf275b1b492cbedc580ac2755f2525dfc8eb49)
- **head**: `Git build` (4a6fe4336d0e0695b73343c70dcf0ae17a2f56c3)
- Benchmarks: bench_opening. 6 repeat(s) and 6 container(s) per build, 555 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_opening

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| opening_hold | role | hidden×6, higher×6, lower×6, move×6, pressure×6, rise×6, sealed×6, short×6, turn×6 | hidden×6, higher×6, lower×6, move×6, pressure×6, rise×6, sealed×6, short×6, turn×6 |  |
| opening_hold | samples | 200.09 | 201.91 | +1.81 |
| opening_hold | progress | 22.36 | 22.46 | +0.10 |
| opening_hold | claimed | 0.00 | 0.00 | +0.00 |
| opening_hold | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_hold | leak | 0.00 | 0.00 | +0.00 |
| opening_hold | arrive | 3.83 | 4.27 | +0.45 |
| opening_hold | offer | 10.20 (39/54) | 11.33 (32/54) | +1.13 |
| opening_hold | riseDelay | 0.55 (37/54) | 0.56 (28/54) | +0.01 |
| opening_hold | sight | 11.77 (22/54) | 13.55 (19/54) | +1.79 |
| opening_hold | firstLink | 10.77 (25/54) | 10.27 (22/54) | -0.50 |
| opening_hold | obey | 4.00 | 4.08 | +0.08 |
| opening_hold | switches | 1.87 | 1.61 | -0.26 |
| opening_hold | entries | 0.78 | 0.69 | -0.09 |
| opening_hold | shots | 13.54 | 12.00 | -1.54 |
| opening_hold | links | 4.69 | 3.91 | -0.78 |
| opening_hold | fullLinks | 0.02 | 0.00 | -0.02 |
| opening_hold | protectedLinks | 3.31 | 3.54 | +0.22 |
| opening_hold | earlyLinks | 0.74 | 1.02 | +0.28 |
| opening_hold | heldLinks | 3.85 | 2.76 | -1.09 |
| opening_hold | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | joint | 0.01 | 0.01 | +0.00 |
| opening_hold | usable | 0.10 | 0.11 | +0.02 |
| opening_hold | full | 0.68 | 0.68 | +0.00 |
| opening_hold | open | 0.09 | 0.09 | +0.00 |
| opening_hold | stillOpen | 0.09 | 0.09 | +0.00 |
| opening_hold | exposed | 0.11 | 0.10 | -0.00 |
| opening_hold | blind | 0.45 | 0.43 | -0.01 |
| opening_hold | attack | 0.00 | 0.00 | +0.00 |
| opening_hold | attackHold | 0.00 | 0.00 | +0.00 |
| opening_hold | drift | 0.00 | 0.00 | +0.00 |
| opening_hold | standing | 0.16 | 0.14 | -0.02 |
| opening_hold | looking | 0.06 | 0.00 | -0.06 |
| opening_hold | attackLook | 0.00 | 0.00 | +0.00 |
| opening_hold | direct | 0.15 | 0.15 | -0.00 |
| opening_recovery | role | brief×6, late×6, lost×6, lowGap×6, pressureGap×6, reopen×6 | brief×6, late×6, lost×6, lowGap×6, pressureGap×6, reopen×6 |  |
| opening_recovery | samples | 209.64 | 210.86 | +1.22 |
| opening_recovery | progress | 22.08 | 21.95 | -0.13 |
| opening_recovery | claimed | 0.00 | 0.00 | +0.00 |
| opening_recovery | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_recovery | leak | 0.00 | 0.00 | +0.00 |
| opening_recovery | arrive | 4.73 (30/36) | 4.96 (29/36) | +0.23 |
| opening_recovery | offer | 15.26 (15/36) | 22.33 (6/36) | +7.07 |
| opening_recovery | riseDelay | 0.48 (15/36) | 0.54 (6/36) | +0.06 |
| opening_recovery | sight | 16.43 (14/36) | 18.98 (2/36) | +2.55 |
| opening_recovery | firstLink | 10.64 (18/36) | 0.47 (6/36) | -10.18 |
| opening_recovery | obey | 4.06 | 4.00 | -0.06 |
| opening_recovery | switches | 0.69 | 0.19 | -0.50 |
| opening_recovery | entries | 0.42 | 0.17 | -0.25 |
| opening_recovery | shots | 9.25 | 5.31 | -3.94 |
| opening_recovery | links | 3.03 | 1.50 | -1.53 |
| opening_recovery | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | protectedLinks | 2.78 | 1.22 | -1.56 |
| opening_recovery | earlyLinks | 0.75 | 0.64 | -0.11 |
| opening_recovery | heldLinks | 2.03 | 0.58 | -1.44 |
| opening_recovery | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_recovery | joint | 0.00 | 0.00 | -0.00 |
| opening_recovery | usable | 0.11 | 0.04 | -0.07 |
| opening_recovery | full | 0.35 | 0.44 | +0.09 |
| opening_recovery | open | 0.46 | 0.46 | -0.00 |
| opening_recovery | stillOpen | 0.44 | 0.44 | -0.00 |
| opening_recovery | exposed | 0.11 | 0.11 | +0.00 |
| opening_recovery | blind | 0.29 | 0.28 | -0.01 |
| opening_recovery | attack | 0.00 | 0.00 | +0.00 |
| opening_recovery | attackHold | 0.00 | 0.00 | +0.00 |
| opening_recovery | drift | 0.00 | 0.00 | +0.00 |
| opening_recovery | standing | 0.10 | 0.01 | -0.09 |
| opening_recovery | looking | 0.03 | 0.00 | -0.03 |
| opening_recovery | attackLook | 0.00 | 0.00 | +0.00 |
| opening_recovery | direct | 0.12 | 0.04 | -0.08 |
| opening_attack | role | red×6, redFlank×6, redMove×6, redWall×6, stop×6, stopFlank×6, stopMove×6, stopWall×6 | red×6, redFlank×6, redMove×6, redWall×6, stop×6, stopFlank×6, stopMove×6, stopWall×6 |  |
| opening_attack | samples | 209.67 | 210.50 | +0.83 |
| opening_attack | progress | 12.93 | 9.01 | -3.92 |
| opening_attack | claimed | 0.02 | 0.04 | +0.02 |
| opening_attack | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_attack | leak | 0.00 | 0.00 | +0.00 |
| opening_attack | arrive | 4.95 (33/48) | 4.86 (33/48) | -0.09 |
| opening_attack | offer | 2.47 (3/48) | 9.60 (10/48) | +7.13 |
| opening_attack | riseDelay | 0.52 (3/48) | 0.46 (10/48) | -0.05 |
| opening_attack | sight | 11.31 (7/48) | 12.83 (9/48) | +1.53 |
| opening_attack | firstLink | 11.95 (33/48) | 9.71 (32/48) | -2.24 |
| opening_attack | obey | 5.19 (34/48) | 5.24 (31/48) | +0.05 |
| opening_attack | switches | 3.96 | 3.96 | +0.00 |
| opening_attack | entries | 0.08 | 0.27 | +0.19 |
| opening_attack | shots | 13.75 | 15.92 | +2.17 |
| opening_attack | links | 4.96 | 4.96 | +0.00 |
| opening_attack | fullLinks | 0.00 | 0.00 | +0.00 |
| opening_attack | protectedLinks | 0.08 | 0.62 | +0.54 |
| opening_attack | earlyLinks | 0.08 | 0.21 | +0.12 |
| opening_attack | heldLinks | 1.12 | 1.06 | -0.06 |
| opening_attack | attackLinks | 0.60 | 0.21 | -0.40 |
| opening_attack | joint | 0.01 | 0.01 | +0.00 |
| opening_attack | usable | 0.01 | 0.05 | +0.03 |
| opening_attack | full | 0.44 | 0.40 | -0.04 |
| opening_attack | open | 0.51 | 0.53 | +0.02 |
| opening_attack | stillOpen | 0.37 | 0.40 | +0.03 |
| opening_attack | exposed | 0.52 | 0.54 | +0.02 |
| opening_attack | blind | 0.19 | 0.21 | +0.02 |
| opening_attack | attack | 0.25 | 0.23 | -0.02 |
| opening_attack | attackHold | 0.07 | 0.09 | +0.02 |
| opening_attack | drift | 0.02 | 0.04 | +0.01 |
| opening_attack | standing | 0.15 | 0.17 | +0.02 |
| opening_attack | looking | 0.01 | 0.00 | -0.01 |
| opening_attack | attackLook | 0.00 | 0.00 | +0.00 |
| opening_attack | direct | 0.05 | 0.10 | +0.04 |
