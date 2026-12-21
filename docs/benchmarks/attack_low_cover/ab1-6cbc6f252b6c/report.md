# bCombat A/B benchmark

- Artifact manifest v1 · ab1-6cbc6f252b6c · c77a5a3771b828dc07da73e61e285db00183e85664c2a76dc65a57b7eb17a85b
- **base**: `Git build` (ceb886e9e97ce8be49ad704b229d7687ddd8e11e)
- **head**: `Git build` (ed376d97bbd8e0228b3932127e3191fc9b7d4b95)
- Benchmarks: bench_attack_authority. 2 repeat(s) and 2 container(s) per build, 154 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_attack_authority

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| hold_low_productive | preAttack | 1.00 | 1.00 | +0.00 |
| hold_low_productive | stayWithin3mFrac | 0.10 | 0.18 | +0.07 |
| hold_low_productive | screenFrac | 0.55 | 0.44 | -0.12 |
| hold_low_productive | jointFrac | 0.21 | 0.14 | -0.06 |
| hold_low_productive | exposedOpenFrac | 0.31 | 0.54 | +0.22 |
| hold_low_productive | shots | 12.50 | 34.00 | +21.50 |
| hold_low_productive | screenShots | 2.50 | 5.38 | +2.88 |
| hold_low_productive | screenHits | 0.00 | 1.38 | +1.38 |
| hold_low_productive | pinnedFrac | 0.00 | 0.05 | +0.05 |
