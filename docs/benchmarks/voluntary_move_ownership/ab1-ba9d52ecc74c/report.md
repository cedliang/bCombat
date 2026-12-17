# bCombat A/B benchmark

- Artifact manifest v1 · ab1-ba9d52ecc74c · f338e667dafd021710e4e734730c9315770397c1408268526ed52b76f2848849
- **base**: `Git build` (c9f0af4407dc9c2b3d929cb0a166561452c2ca05)
- **head**: working tree (8d1159899fcad42587bb774d337c2f4cb260ede0)
- Benchmarks: bench_search_return. 3 repeat(s) and 3 container(s) per build, 54 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_search_return

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| concealment | input | move×6, none×6, same×6 | move×6, none×6, same×6 |  |
| concealment | early | 0.50 | 0.50 | +0.00 |
| concealment | issued | 1.00 | 1.00 | +0.00 |
| concealment | held | 1.00 | 1.00 | +0.00 |
| concealment | tracked | 0.00 | 1.00 | +1.00 |
| concealment | attack | 0.67 | 0.39 | -0.28 |
| concealment | masked | 0.67 | 0.39 | -0.28 |
| concealment | retained | 0.00 | 0.22 | +0.22 |
| concealment | sweep | 0.00 | 0.22 | +0.22 |
| concealment | replayed | 0.67 | 0.50 | -0.17 |
| concealment | withdrew | 0.33 | 0.50 | +0.17 |
| concealment | north | 0.83 | 0.56 | -0.28 |
| concealment | private | 0.50 | 0.56 | +0.06 |
| concealment | gain | 20.53 | 20.04 | -0.49 |
| concealment | endStop | 0.00 | 0.00 | +0.00 |
