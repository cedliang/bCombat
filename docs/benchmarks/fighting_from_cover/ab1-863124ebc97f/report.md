# bCombat A/B benchmark

- Artifact manifest v1 · ab1-863124ebc97f · 1453f754b371299a0542ed529fc8b6a36d61e65a5bcc29f1e2d43296aaa73d7d
- **base**: `Git build` (4a6fe4336d0e0695b73343c70dcf0ae17a2f56c3)
- **head**: working tree (2f9417019461058d8ba1f8c76407f86969ced1da + uncommitted changes)
- Benchmarks: bench_opening. 6 repeat(s) and 6 container(s) per build, 209 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_opening

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| opening_hold | role | hidden×6, higher×6, lower×6, move×6, pressure×6, rise×6, sealed×6, short×6, turn×6 | hidden×6, higher×6, lower×6, move×6, pressure×6, rise×6, sealed×6, short×6, turn×6 |  |
| opening_hold | samples | 200.44 | 201.87 | +1.43 |
| opening_hold | progress | 22.35 | 22.32 | -0.03 |
| opening_hold | claimed | 0.00 | 0.00 | +0.00 |
| opening_hold | stopEnd | 0.00 | 0.00 | +0.00 |
| opening_hold | leak | 0.00 | 0.00 | +0.00 |
| opening_hold | arrive | 4.10 | 3.82 | -0.29 |
| opening_hold | offer | 10.69 (32/54) | 10.83 (40/54) | +0.14 |
| opening_hold | riseDelay | 0.61 (29/54) | 0.56 (36/54) | -0.05 |
| opening_hold | sight | 14.92 (17/54) | 11.83 (19/54) | -3.09 |
| opening_hold | firstLink | 10.75 (19/54) | 10.06 (20/54) | -0.70 |
| opening_hold | obey | 3.98 | 3.93 | -0.05 |
| opening_hold | switches | 1.63 | 1.72 | +0.09 |
| opening_hold | entries | 0.76 | 0.76 | +0.00 |
| opening_hold | shots | 9.57 | 11.54 | +1.96 |
| opening_hold | links | 3.80 | 3.67 | -0.13 |
| opening_hold | fullLinks | 0.04 | 0.00 | -0.04 |
| opening_hold | protectedLinks | 3.35 | 2.94 | -0.41 |
| opening_hold | earlyLinks | 0.89 | 0.78 | -0.11 |
| opening_hold | heldLinks | 2.81 | 2.81 | +0.00 |
| opening_hold | attackLinks | 0.00 | 0.00 | +0.00 |
| opening_hold | joint | 0.01 | 0.00 | -0.00 |
| opening_hold | usable | 0.10 | 0.10 | -0.01 |
| opening_hold | full | 0.68 | 0.70 | +0.02 |
| opening_hold | open | 0.09 | 0.09 | -0.00 |
| opening_hold | stillOpen | 0.09 | 0.09 | -0.00 |
| opening_hold | exposed | 0.10 | 0.11 | +0.00 |
| opening_hold | blind | 0.40 | 0.42 | +0.02 |
| opening_hold | attack | 0.00 | 0.00 | +0.00 |
| opening_hold | attackHold | 0.00 | 0.00 | +0.00 |
| opening_hold | drift | 0.00 | 0.00 | +0.00 |
| opening_hold | standing | 0.14 | 0.14 | +0.00 |
| opening_hold | looking | 0.00 | 0.06 | +0.06 |
| opening_hold | attackLook | 0.00 | 0.00 | +0.00 |
| opening_hold | direct | 0.15 | 0.13 | -0.02 |
