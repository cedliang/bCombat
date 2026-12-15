# bCombat A/B benchmark

- Artifact manifest v1 · ab1-b5cf82e8d332 · db6a683be20baf4d822e4f4acecf3a32e764666e25df90e03720f8fd666a48f8
- **base**: `Git build` (23b407c0533b89c8ca6e15c3facfe11c5a8486ce)
- **head**: `Git build` (3ffd508d5472958ef3d60026beced0287fd9c0f5)
- Benchmarks: bench_advance. 3 repeat(s) and 3 container(s) per build, 154 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_advance

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| advance_limited | wAdvance | 40.20 | 48.70 | +8.50 |
| advance_limited | wLeadAdv | 54.57 | 71.52 | +16.95 |
| advance_limited | wStill | 0.71 | 0.67 | -0.04 |
| advance_limited | wPaused | 0.11 | 0.09 | -0.02 |
| advance_limited | wShots | 20.02 | 14.15 | -5.87 |
| advance_limited | wExposed | 0.25 | 0.20 | -0.04 |
| advance_limited | wExpStill | 0.18 | 0.15 | -0.03 |
| advance_limited | wIdle | 0.38 | 0.41 | +0.04 |
| advance_limited | wSlotGap | 7.37 | 8.68 | +1.32 |
| advance_limited | wSlotFar | 0.05 | 0.08 | +0.03 |
| advance_limited | wScreened | 0.55 | 0.64 | +0.09 |
| advance_limited | wReleases | 1.17 | 1.17 | +0.00 |
| advance_limited | wResumed | 0.83 | 0.83 | +0.00 |
| advance_limited | eShots | 6.55 | 6.05 | -0.50 |
