# bCombat A/B benchmark

- Artifact manifest v1 · ab1-34fc137f2043 · 02720126a0566cbd4b770349a1e2095677511783bdb6873aee9ff35ff9475dd1
- **base**: `Git build` (ceb886e9e97ce8be49ad704b229d7687ddd8e11e)
- **head**: `Git build` (ceb886e9e97ce8be49ad704b229d7687ddd8e11e)
- Benchmarks: bench_attack_authority. 2 repeat(s) and 2 container(s) per build, 166 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_attack_authority

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| hold_low_productive | preAttack | 1.00 | 1.00 | +0.00 |
| hold_low_productive | stayWithin3mFrac | 0.10 | 0.11 | +0.01 |
| hold_low_productive | screenFrac | 0.44 | 0.41 | -0.03 |
| hold_low_productive | jointFrac | 0.14 | 0.19 | +0.05 |
| hold_low_productive | exposedOpenFrac | 0.53 | 0.45 | -0.08 |
| hold_low_productive | shots | 19.88 | 27.38 | +7.50 |
| hold_low_productive | screenShots | 1.38 | 9.88 | +8.50 |
| hold_low_productive | screenHits | 0.00 | 1.62 | +1.62 |
| hold_low_productive | pinnedFrac | 0.00 | 0.00 | +0.00 |
