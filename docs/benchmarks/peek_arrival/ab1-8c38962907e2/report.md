# bCombat A/B benchmark

- Artifact manifest v1 · ab1-8c38962907e2 · a311b8819816d1ee6b6afe473069b7594611643c80eba85d6d54d5c2d042d7e4
- **base**: `Git build` (4caed1e3e7458984db6b78e3e7fa1106e4c4e02a)
- **head**: `Git build` (f9131814b745d258fd366024628aae514dfbd708)
- Benchmarks: bench_peek_arrival. 4 repeat(s) and 4 container(s) per build, 59 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_peek_arrival

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| screened | admitted | 1.00 | 1.00 | +0.00 |
| screened | planned | 1.00 | 1.00 | +0.00 |
| screened | approached | 1.00 | 1.00 | +0.00 |
| screened | watch | 0.81 | 1.00 | +0.19 |
| screened | fireTask | 0.09 | 0.00 | -0.09 |
| screened | responded | 0.81 | 1.00 | +0.19 |
| screened | delay | 0.33 (26/32) | 0.31 | -0.03 |
| screened | screened | 0.94 | 1.00 | +0.06 |
| screened | east | 0.12 | 0.18 | +0.06 |
| visible | admitted | 1.00 | 1.00 | +0.00 |
| visible | planned | 1.00 | 1.00 | +0.00 |
| visible | approached | 1.00 | 1.00 | +0.00 |
| visible | watch | 0.00 | 0.00 | +0.00 |
| visible | fireTask | 0.84 | 1.00 | +0.16 |
| visible | responded | 0.84 | 1.00 | +0.16 |
| visible | delay | 0.20 (27/32) | 0.24 | +0.03 |
| visible | screened | 0.00 | 0.00 | +0.00 |
| visible | east | 0.31 | 0.33 | +0.02 |
| replace | admitted | 1.00 | 1.00 | +0.00 |
| replace | planned | 1.00 | 1.00 | +0.00 |
| replace | approached | 1.00 | 1.00 | +0.00 |
| replace | watch | 0.00 | 0.00 | +0.00 |
| replace | fireTask | 0.00 | 0.00 | +0.00 |
| replace | responded | 0.00 | 0.00 | +0.00 |
| replace | delay | na (0/32) | na (0/32) |  |
| replace | screened | 0.00 | 0.00 | +0.00 |
| replace | east | 25.22 | 26.05 | +0.83 |
