# bCombat A/B benchmark

- Artifact manifest v1 · ab1-8a708d702fcd · e2f920c06b54fdc7b7e43e7c61a392c624ce3ef895c8d5942b565558e1d56234
- **base**: `Git build` (3092c492ba2f84dec14335e47ab64a9b10ea5f7d)
- **head**: `Git build` (9ad144b48a22e056dc0c54e07a79a71dbecd2601)
- Benchmarks: bench_advance, bench_formation. 3 repeat(s) and 4 container(s) per build, 284 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_advance

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| advance_full | wAdvance | 52.27 | 46.75 | -5.52 |
| advance_full | wLeadAdv | 69.72 | 61.48 | -8.23 |
| advance_full | wStill | 0.65 | 0.66 | +0.02 |
| advance_full | wPaused | 0.04 | 0.01 | -0.02 |
| advance_full | wShots | 18.57 | 20.13 | +1.57 |
| advance_full | wExposed | 0.20 | 0.21 | +0.01 |
| advance_full | wExpStill | 0.14 | 0.14 | +0.01 |
| advance_full | wIdle | 0.35 | 0.36 | +0.01 |
| advance_full | wSlotGap | 7.95 | 7.50 | -0.45 |
| advance_full | wSlotFar | 0.06 | 0.05 | -0.01 |
| advance_full | wScreened | 0.61 | 0.59 | -0.02 |
| advance_full | wReleases | 0.83 | 1.83 | +1.00 |
| advance_full | wResumed | 0.67 | 1.17 | +0.50 |
| advance_full | eShots | 6.98 | 6.45 | -0.53 |

## bench_formation

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| formation_turn | meanNorth | 128.76 | 119.20 | -9.56 |
| formation_turn | leastNorth | 113.13 | 103.58 | -9.56 |
| formation_turn | fourMoving | 0.42 | 0.38 | -0.04 |
| formation_turn | meanEast | 59.62 | 61.99 | +2.38 |
| formation_turn | leastEast | 28.07 | 24.53 | -3.53 |
| formation_turn | eastPlan | 1.00 | 1.00 | +0.00 |
| formation_turn | maxGap | 45.02 | 53.80 | +8.78 |
