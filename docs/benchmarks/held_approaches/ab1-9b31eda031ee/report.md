# bCombat A/B benchmark

- Artifact manifest v1 · ab1-9b31eda031ee · 45b11ac260868aa46f883174ee9ce56f8706b66a2391840d7b75703443ec4faa
- **base**: `Git build` (4a6fe4336d0e0695b73343c70dcf0ae17a2f56c3)
- **head**: `Git build` (4a6fe4336d0e0695b73343c70dcf0ae17a2f56c3)
- Benchmarks: bench_hold_posture. 4 repeat(s) and 4 container(s) per build, 357 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_hold_posture

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| hold_lanes | role | attack×4, low×4, moved×4, opposed×4, order×4, renew×4, rise×4, wall×4 | attack×4, low×4, moved×4, opposed×4, order×4, renew×4, rise×4, wall×4 |  |
| hold_lanes | held | 1.00 | 1.00 | +0.00 |
| hold_lanes | tHold | 2.59 | 2.60 | +0.02 |
| hold_lanes | releaseReason | threat_lost×24, max_hold_reached×4, new_order×4 | threat_lost×23, max_hold_reached×4, new_order×4, leader_moved_off×1 |  |
| hold_lanes | tRelease | 18.89 | 19.92 | +1.02 |
| hold_lanes | holdS | 20.36 | 22.50 | +2.13 |
| hold_lanes | jointS | 0.33 | 0.35 | +0.03 |
| hold_lanes | coverViewS | 6.41 | 5.67 | -0.73 |
| hold_lanes | obsS | 7.01 | 8.31 | +1.30 |
| hold_lanes | blindS | 13.35 | 14.19 | +0.84 |
| hold_lanes | exposedHoldS | 6.69 | 8.39 | +1.70 |
| hold_lanes | exposedStillS | 24.74 | 24.68 | -0.06 |
| hold_lanes | upHoldS | 3.60 | 3.71 | +0.11 |
| hold_lanes | upPressS | 0.13 | 0.59 | +0.46 |
| hold_lanes | peekS | 4.05 | 3.46 | -0.58 |
| hold_lanes | driftMax | 1.54 | 1.63 | +0.09 |
| hold_lanes | stanceChanges | 2.50 | 3.00 | +0.50 |
| hold_lanes | peekEnters | 1.41 | 1.09 | -0.31 |
| hold_lanes | shots | 44.59 | 46.47 | +1.88 |
| hold_lanes | screenHits | 0.00 | 0.06 | +0.06 |
| hold_lanes | otherHits | 25.09 | 24.31 | -0.78 |
| hold_lanes | enemyShots | 15.66 | 18.31 | +2.66 |
| hold_lanes | tView | 10.46 (24/32) | 10.57 (24/32) | +0.10 |
| hold_lanes | eventAt | 29.10 (4/32) | 34.05 (4/32) | +4.95 |
| hold_lanes | eventBlind | 3.27 (4/32) | 0.00 (4/32) | -3.27 |
| hold_lanes | tShot | 20.98 (9/32) | 23.69 (14/32) | +2.71 |
| hold_lanes | afterEventPeeks | 1.62 (16/32) | 1.19 (16/32) | -0.44 |
| hold_lanes | afterEventUpS | 9.28 (16/32) | 8.91 (16/32) | -0.37 |
| hold_lanes | orderMoved | 7.38 (4/32) | 8.47 (4/32) | +1.10 |
| hold_lanes | tOrderMove | 5.45 (4/32) | 4.28 (4/32) | -1.17 |
| hold_lanes | orderInLook | 0.75 (4/32) | 0.50 (4/32) | -0.25 |
| hold_lanes | endClaim | 0.25 | 0.25 | +0.00 |
| hold_lanes | seenAtStart | 1.00 | 1.00 | +0.00 |
| hold_lanes | asked | 1.00 | 1.00 | +0.00 |
