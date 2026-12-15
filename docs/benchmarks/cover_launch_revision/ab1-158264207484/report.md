# bCombat A/B benchmark

- Artifact manifest v1 · ab1-158264207484 · 1b4a6b08d83904d0c81448446c86a4c35e577e920097d0dd53b880a87ef5f7c2
- **base**: `Git build` (23b407c0533b89c8ca6e15c3facfe11c5a8486ce)
- **head**: `Git build` (23b407c0533b89c8ca6e15c3facfe11c5a8486ce)
- Benchmarks: bench_advance. 3 repeat(s) and 3 container(s) per build, 87 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_advance

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| advance_limited | wAdvance | 40.88 | 44.42 | +3.53 |
| advance_limited | wLeadAdv | 52.23 | 54.88 | +2.65 |
| advance_limited | wStill | 0.72 | 0.70 | -0.02 |
| advance_limited | wPaused | 0.10 | 0.07 | -0.02 |
| advance_limited | wShots | 17.55 | 19.68 | +2.13 |
| advance_limited | wExposed | 0.19 | 0.18 | -0.01 |
| advance_limited | wExpStill | 0.14 | 0.13 | -0.01 |
| advance_limited | wIdle | 0.39 | 0.38 | -0.01 |
| advance_limited | wSlotGap | 7.12 | 7.42 | +0.30 |
| advance_limited | wSlotFar | 0.03 | 0.05 | +0.02 |
| advance_limited | wScreened | 0.64 | 0.65 | +0.01 |
| advance_limited | wReleases | 1.00 | 0.67 | -0.33 |
| advance_limited | wResumed | 0.50 | 0.50 | +0.00 |
| advance_limited | eShots | 3.95 | 4.55 | +0.60 |
