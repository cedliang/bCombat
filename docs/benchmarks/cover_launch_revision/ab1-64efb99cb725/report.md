# bCombat A/B benchmark

- Artifact manifest v1 · ab1-64efb99cb725 · 5729f1410a8b9200373f1d5ab2df09e58fa7ca60b2c9c71f976960c1aa3751be
- **base**: `Git build` (3ffd508d5472958ef3d60026beced0287fd9c0f5)
- **head**: `Git build` (23b407c0533b89c8ca6e15c3facfe11c5a8486ce)
- Benchmarks: bench_advance. 3 repeat(s) and 3 container(s) per build, 87 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_advance

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| advance_limited | wAdvance | 46.30 | 46.08 | -0.22 |
| advance_limited | wLeadAdv | 69.02 | 63.87 | -5.15 |
| advance_limited | wStill | 0.65 | 0.69 | +0.04 |
| advance_limited | wPaused | 0.12 | 0.11 | -0.02 |
| advance_limited | wShots | 13.60 | 17.58 | +3.98 |
| advance_limited | wExposed | 0.21 | 0.21 | +0.01 |
| advance_limited | wExpStill | 0.15 | 0.16 | +0.02 |
| advance_limited | wIdle | 0.36 | 0.37 | +0.00 |
| advance_limited | wSlotGap | 9.78 | 7.57 | -2.22 |
| advance_limited | wSlotFar | 0.10 | 0.06 | -0.05 |
| advance_limited | wScreened | 0.62 | 0.61 | -0.02 |
| advance_limited | wReleases | 1.33 | 1.00 | -0.33 |
| advance_limited | wResumed | 1.00 | 0.83 | -0.17 |
| advance_limited | eShots | 6.40 | 6.02 | -0.38 |
