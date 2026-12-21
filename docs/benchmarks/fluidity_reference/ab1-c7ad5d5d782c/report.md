# bCombat A/B benchmark

- Artifact manifest v1 · ab1-c7ad5d5d782c · d9c7c3295a70cac30ed210f7c4b387843bd8fc9057f8baef21f864c3fbd146c8
- **base**: `Git build` (3092c492ba2f84dec14335e47ab64a9b10ea5f7d)
- **head**: `Git build` (3092c492ba2f84dec14335e47ab64a9b10ea5f7d)
- Benchmarks: bench_advance, bench_formation. 2 repeat(s) and 4 container(s) per build, 123 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_advance

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| advance_full | wAdvance | 43.75 | 43.67 | -0.08 |
| advance_full | wLeadAdv | 52.95 | 57.73 | +4.77 |
| advance_full | wStill | 0.68 | 0.68 | +0.00 |
| advance_full | wPaused | 0.01 | 0.01 | +0.00 |
| advance_full | wShots | 18.32 | 22.88 | +4.55 |
| advance_full | wExposed | 0.21 | 0.24 | +0.03 |
| advance_full | wExpStill | 0.15 | 0.15 | +0.00 |
| advance_full | wIdle | 0.39 | 0.34 | -0.05 |
| advance_full | wSlotGap | 8.68 | 6.88 | -1.80 |
| advance_full | wSlotFar | 0.06 | 0.02 | -0.04 |
| advance_full | wScreened | 0.59 | 0.54 | -0.05 |
| advance_full | wReleases | 1.50 | 1.00 | -0.50 |
| advance_full | wResumed | 1.00 | 1.00 | +0.00 |
| advance_full | eShots | 5.60 | 5.75 | +0.15 |

## bench_formation

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| formation_turn | meanNorth | 130.30 | 118.92 | -11.38 |
| formation_turn | leastNorth | 115.19 | 102.50 | -12.69 |
| formation_turn | fourMoving | 0.45 | 0.34 | -0.11 |
| formation_turn | meanEast | 58.58 | 54.41 | -4.16 |
| formation_turn | leastEast | 24.81 | 24.60 | -0.21 |
| formation_turn | eastPlan | 1.00 | 1.00 | +0.00 |
| formation_turn | maxGap | 49.73 | 48.09 | -1.64 |
