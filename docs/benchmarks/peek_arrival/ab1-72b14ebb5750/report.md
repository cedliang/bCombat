# bCombat A/B benchmark

- Artifact manifest v1 · ab1-72b14ebb5750 · 2b12df4ad0da0e87f6284ab4e8eaaef5e8fa40543c50367009d7f004df1e42cf
- **base**: `Git build` (4caed1e3e7458984db6b78e3e7fa1106e4c4e02a)
- **head**: `Git build` (4caed1e3e7458984db6b78e3e7fa1106e4c4e02a)
- Benchmarks: bench_peek_arrival. 4 repeat(s) and 4 container(s) per build, 131 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_peek_arrival

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| screened | admitted | 1.00 | 1.00 | +0.00 |
| screened | planned | 1.00 | 1.00 | +0.00 |
| screened | approached | 0.75 | 0.75 | +0.00 |
| screened | watch | 0.94 | 0.91 | -0.03 |
| screened | fireTask | 0.06 | 0.00 | -0.06 |
| screened | responded | 0.94 | 0.91 | -0.03 |
| screened | delay | 0.34 (22/32) | 0.30 (21/32) | -0.04 |
| screened | screened | 0.91 | 0.97 | +0.06 |
| screened | east | 0.24 | 0.18 | -0.06 |
| visible | admitted | 1.00 | 1.00 | +0.00 |
| visible | planned | 1.00 | 1.00 | +0.00 |
| visible | approached | 0.75 | 0.75 | +0.00 |
| visible | watch | 0.25 | 0.25 | +0.00 |
| visible | fireTask | 0.62 | 0.66 | +0.03 |
| visible | responded | 0.88 | 0.91 | +0.03 |
| visible | delay | 0.20 (20/32) | 0.23 (21/32) | +0.03 |
| visible | screened | 0.25 | 0.25 | +0.00 |
| visible | east | 0.19 | 0.20 | +0.00 |
| replace | admitted | 1.00 | 1.00 | +0.00 |
| replace | planned | 1.00 | 1.00 | +0.00 |
| replace | approached | 0.75 | 0.75 | +0.00 |
| replace | watch | 0.25 | 0.25 | +0.00 |
| replace | fireTask | 0.00 | 0.00 | +0.00 |
| replace | responded | 0.25 | 0.25 | +0.00 |
| replace | delay | na (0/32) | na (0/32) |  |
| replace | screened | 0.25 | 0.25 | +0.00 |
| replace | east | 19.50 | 19.55 | +0.04 |
