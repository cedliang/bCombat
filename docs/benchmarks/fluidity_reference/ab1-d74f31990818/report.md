# bCombat A/B benchmark

- Artifact manifest v1 · ab1-d74f31990818 · 65244c2655c9edc1cdb958aa987ac64007795562e8603f0375b5879d157c2bf3
- **base**: `Git build` (3092c492ba2f84dec14335e47ab64a9b10ea5f7d)
- **head**: `Git build` (25f808d8f49814171aad8b687e584fed43f02f7f)
- Benchmarks: bench_advance, bench_formation. 2 repeat(s) and 4 container(s) per build, 130 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_advance

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| advance_full | wAdvance | 47.77 | 51.90 | +4.12 |
| advance_full | wLeadAdv | 63.55 | 67.53 | +3.98 |
| advance_full | wStill | 0.67 | 0.61 | -0.06 |
| advance_full | wPaused | 0.01 | 0.02 | +0.00 |
| advance_full | wShots | 19.80 | 16.60 | -3.20 |
| advance_full | wExposed | 0.22 | 0.21 | -0.01 |
| advance_full | wExpStill | 0.14 | 0.14 | +0.00 |
| advance_full | wIdle | 0.36 | 0.32 | -0.04 |
| advance_full | wSlotGap | 7.58 | 7.42 | -0.15 |
| advance_full | wSlotFar | 0.04 | 0.08 | +0.04 |
| advance_full | wScreened | 0.59 | 0.58 | -0.01 |
| advance_full | wReleases | 1.25 | 2.75 | +1.50 |
| advance_full | wResumed | 1.00 | 1.75 | +0.75 |
| advance_full | eShots | 6.50 | 7.03 | +0.53 |

## bench_formation

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| formation_turn | meanNorth | 126.51 | 121.69 | -4.82 |
| formation_turn | leastNorth | 111.20 | 94.85 | -16.35 |
| formation_turn | fourMoving | 0.44 | 0.38 | -0.07 |
| formation_turn | meanEast | 64.86 | 0.50 | -64.36 |
| formation_turn | leastEast | 27.04 | -6.58 | -33.61 |
| formation_turn | eastPlan | 1.00 | 0.00 | -1.00 |
| formation_turn | maxGap | 52.21 | 110.76 | +58.55 |
