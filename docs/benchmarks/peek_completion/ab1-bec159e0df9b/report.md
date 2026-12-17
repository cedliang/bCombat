# bCombat A/B benchmark

- Artifact manifest v1 · ab1-bec159e0df9b · 48298cf44e026fa091522984b892fa5b3e39fa5258286f165d41187b31b0e684
- **base**: `Git build` (137aa5b7f19dea45f73cd3e6e450a20b79d2a6c7)
- **head**: `Git build` (137aa5b7f19dea45f73cd3e6e450a20b79d2a6c7)
- Benchmarks: bench_peek_completion. 5 repeat(s) and 5 container(s) per build, 475 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_peek_completion

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| ordinary | admitted | 1.00 | 1.00 | +0.00 |
| ordinary | noticed | 1.00 | 1.00 | +0.00 |
| ordinary | pending | 1.00 | 1.00 | +0.00 |
| ordinary | watched | 1.00 | 1.00 | +0.00 |
| ordinary | fireTask | 0.00 | 0.00 | +0.00 |
| ordinary | screened | 1.00 | 1.00 | +0.00 |
| ordinary | drift | 0.03 | 0.02 | -0.01 |
| ordinary | walked | 13.82 | 13.79 | -0.04 |
| ordinary | east | 0.26 | 0.26 | -0.00 |
| ordinary | moving | 0.00 | 0.00 | +0.00 |
| early | admitted | 1.00 | 1.00 | +0.00 |
| early | noticed | 1.00 | 1.00 | +0.00 |
| early | pending | 1.00 | 1.00 | +0.00 |
| early | watched | 0.00 | 0.00 | +0.00 |
| early | fireTask | 0.00 | 0.00 | +0.00 |
| early | screened | 1.00 | 1.00 | +0.00 |
| early | drift | 18.01 | 15.58 | -2.43 |
| early | walked | 40.41 | 40.15 | -0.26 |
| early | east | -0.08 | -0.05 | +0.03 |
| early | moving | 0.00 | 0.00 | +0.00 |
| sight | admitted | 1.00 | 1.00 | +0.00 |
| sight | noticed | 1.00 | 1.00 | +0.00 |
| sight | pending | 1.00 | 1.00 | +0.00 |
| sight | watched | 0.00 | 0.00 | +0.00 |
| sight | fireTask | 0.00 | 0.00 | +0.00 |
| sight | screened | 0.10 | 0.10 | -0.00 |
| sight | drift | 15.43 | 17.27 | +1.84 |
| sight | walked | 40.44 | 40.10 | -0.34 |
| sight | east | -0.05 | -0.02 | +0.03 |
| sight | moving | 0.00 | 0.00 | +0.00 |
| replacement | admitted | 1.00 | 1.00 | +0.00 |
| replacement | noticed | 1.00 | 1.00 | +0.00 |
| replacement | pending | 1.00 | 1.00 | +0.00 |
| replacement | watched | 0.00 | 0.00 | +0.00 |
| replacement | fireTask | 0.00 | 0.00 | +0.00 |
| replacement | screened | 0.28 | 0.25 | -0.03 |
| replacement | drift | 20.74 | 20.69 | -0.05 |
| replacement | walked | 40.13 | 41.47 | +1.34 |
| replacement | east | 40.13 | 41.47 | +1.34 |
| replacement | moving | 1.00 | 1.00 | +0.00 |
