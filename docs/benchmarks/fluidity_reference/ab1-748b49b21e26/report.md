# bCombat A/B benchmark

- Artifact manifest v1 · ab1-748b49b21e26 · a5cb3be841f4c59a6f2da34d67419c739ff835a706a1c89895eca61b703267f8
- **base**: `Git build` (3092c492ba2f84dec14335e47ab64a9b10ea5f7d)
- **head**: `Git build` (527e4d969801b751566ffc311f150317ab97b534)
- Benchmarks: bench_advance, bench_formation. 2 repeat(s) and 4 container(s) per build, 122 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_advance

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| advance_full | wAdvance | 47.60 | 55.05 | +7.45 |
| advance_full | wLeadAdv | 66.67 | 76.95 | +10.28 |
| advance_full | wStill | 0.64 | 0.60 | -0.04 |
| advance_full | wPaused | 0.03 | 0.01 | -0.02 |
| advance_full | wShots | 20.30 | 17.70 | -2.60 |
| advance_full | wExposed | 0.24 | 0.27 | +0.03 |
| advance_full | wExpStill | 0.15 | 0.16 | +0.01 |
| advance_full | wIdle | 0.31 | 0.34 | +0.03 |
| advance_full | wSlotGap | 8.28 | 6.30 | -1.98 |
| advance_full | wSlotFar | 0.10 | 0.06 | -0.04 |
| advance_full | wScreened | 0.56 | 0.52 | -0.04 |
| advance_full | wReleases | 2.50 | 2.25 | -0.25 |
| advance_full | wResumed | 1.25 | 1.75 | +0.50 |
| advance_full | eShots | 7.05 | 8.57 | +1.52 |

## bench_formation

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| formation_turn | meanNorth | 131.71 | 126.89 | -4.83 |
| formation_turn | leastNorth | 116.33 | 98.90 | -17.42 |
| formation_turn | fourMoving | 0.45 | 0.42 | -0.02 |
| formation_turn | meanEast | 57.66 | -0.20 | -57.86 |
| formation_turn | leastEast | 25.26 | -3.66 | -28.92 |
| formation_turn | eastPlan | 1.00 | 0.00 | -1.00 |
| formation_turn | maxGap | 51.15 | 97.12 | +45.97 |
