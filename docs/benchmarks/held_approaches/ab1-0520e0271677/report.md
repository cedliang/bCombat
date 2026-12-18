# bCombat A/B benchmark

- Artifact manifest v1 · ab1-0520e0271677 · e0b87eeb464d016a214f67002c2252c2db5bf76494ee529f7499564549fb8758
- **base**: `Git build` (4a6fe4336d0e0695b73343c70dcf0ae17a2f56c3)
- **head**: `Git build` (6fa9a17416f13753b6514daebb34567448df7352)
- Benchmarks: bench_hold_posture. 8 repeat(s) and 8 container(s) per build, 331 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_hold_posture

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| hold_lanes | role | attack×8, low×8, moved×8, opposed×8, order×8, renew×8, rise×8, wall×8 | attack×8, low×8, moved×8, opposed×8, order×8, renew×8, rise×8, wall×8 |  |
| hold_lanes | held | 1.00 | 1.00 | +0.00 |
| hold_lanes | tHold | 2.62 | 2.59 | -0.02 |
| hold_lanes | releaseReason | threat_lost×49, new_order×8, max_hold_reached×7 | threat_lost×41, max_hold_reached×10, new_order×8, leader_moved_off×5 |  |
| hold_lanes | tRelease | 18.91 | 20.53 | +1.63 |
| hold_lanes | holdS | 19.98 | 23.11 | +3.13 |
| hold_lanes | jointS | 0.33 | 0.33 | -0.01 |
| hold_lanes | coverViewS | 6.19 | 5.53 | -0.67 |
| hold_lanes | obsS | 6.64 | 8.01 | +1.37 |
| hold_lanes | blindS | 13.35 | 15.10 | +1.75 |
| hold_lanes | exposedHoldS | 6.30 | 8.01 | +1.71 |
| hold_lanes | exposedStillS | 24.91 | 22.06 | -2.85 |
| hold_lanes | upHoldS | 3.52 | 2.47 | -1.05 |
| hold_lanes | upPressS | 0.24 | 0.01 | -0.23 |
| hold_lanes | peekS | 3.84 | 2.90 | -0.94 |
| hold_lanes | driftMax | 1.25 | 2.36 | +1.11 |
| hold_lanes | stanceChanges | 2.23 | 2.44 | +0.20 |
| hold_lanes | peekEnters | 1.14 | 1.00 | -0.14 |
| hold_lanes | shots | 47.55 | 41.09 | -6.45 |
| hold_lanes | screenHits | 0.14 | 0.09 | -0.05 |
| hold_lanes | otherHits | 25.78 | 21.77 | -4.02 |
| hold_lanes | enemyShots | 16.00 | 16.88 | +0.88 |
| hold_lanes | tView | 13.89 (43/64) | 13.90 (47/64) | +0.01 |
| hold_lanes | eventAt | 21.68 (8/64) | 31.55 (8/64) | +9.88 |
| hold_lanes | eventBlind | 8.15 (8/64) | 1.62 (8/64) | -6.53 |
| hold_lanes | tShot | 26.77 (24/64) | 18.18 (25/64) | -8.59 |
| hold_lanes | afterEventPeeks | 1.41 (32/64) | 0.97 (32/64) | -0.44 |
| hold_lanes | afterEventUpS | 10.16 (32/64) | 5.98 (32/64) | -4.18 |
| hold_lanes | orderMoved | 6.21 (8/64) | 9.68 (8/64) | +3.46 |
| hold_lanes | tOrderMove | 4.60 (7/64) | 2.15 (8/64) | -2.45 |
| hold_lanes | orderInLook | 0.62 (8/64) | 0.88 (8/64) | +0.25 |
| hold_lanes | endClaim | 0.17 | 0.27 | +0.09 |
| hold_lanes | seenAtStart | 1.00 | 1.00 | +0.00 |
| hold_lanes | asked | 1.00 | 1.00 | +0.00 |
