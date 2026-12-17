# bCombat A/B benchmark

- Artifact manifest v1 · ab1-afc7d8eec2f8 · 50e8bc144db545244e52f3c54285d170b81b626898875b4e4888a1e202d97d60
- **base**: `Git build` (137aa5b7f19dea45f73cd3e6e450a20b79d2a6c7)
- **head**: `Git build` (4caed1e3e7458984db6b78e3e7fa1106e4c4e02a)
- Benchmarks: bench_peek_completion. 5 repeat(s) and 5 container(s) per build, 328 s wall clock.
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
| ordinary | drift | 0.01 | 0.03 | +0.02 |
| ordinary | walked | 13.25 | 13.30 | +0.05 |
| ordinary | east | 0.27 | 0.29 | +0.02 |
| ordinary | moving | 0.00 | 0.00 | +0.00 |
| early | admitted | 1.00 | 1.00 | +0.00 |
| early | noticed | 1.00 | 1.00 | +0.00 |
| early | pending | 1.00 | 1.00 | +0.00 |
| early | watched | 0.00 | 1.00 | +1.00 |
| early | fireTask | 0.00 | 0.00 | +0.00 |
| early | screened | 1.00 | 1.00 | +0.00 |
| early | drift | 18.44 | 0.12 | -18.32 |
| early | walked | 39.88 | 13.59 | -26.29 |
| early | east | 0.00 | 0.17 | +0.17 |
| early | moving | 0.20 | 0.00 | -0.20 |
| sight | admitted | 1.00 | 1.00 | +0.00 |
| sight | noticed | 1.00 | 1.00 | +0.00 |
| sight | pending | 1.00 | 1.00 | +0.00 |
| sight | watched | 0.00 | 0.00 | +0.00 |
| sight | fireTask | 0.00 | 1.00 | +1.00 |
| sight | screened | 0.10 | 0.10 | +0.00 |
| sight | drift | 17.22 | 0.00 | -17.22 |
| sight | walked | 39.99 | 0.83 | -39.16 |
| sight | east | 0.11 | 0.76 | +0.66 |
| sight | moving | 0.20 | 0.00 | -0.20 |
| replacement | admitted | 1.00 | 1.00 | +0.00 |
| replacement | noticed | 1.00 | 1.00 | +0.00 |
| replacement | pending | 1.00 | 1.00 | +0.00 |
| replacement | watched | 0.00 | 0.00 | +0.00 |
| replacement | fireTask | 0.00 | 0.00 | +0.00 |
| replacement | screened | 0.31 | 0.28 | -0.03 |
| replacement | drift | 20.01 | 21.35 | +1.35 |
| replacement | walked | 37.72 | 40.70 | +2.98 |
| replacement | east | 37.71 | 40.69 | +2.98 |
| replacement | moving | 1.00 | 1.00 | +0.00 |
