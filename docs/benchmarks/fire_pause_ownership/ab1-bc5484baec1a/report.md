# bCombat A/B benchmark

- Artifact manifest v1 · ab1-bc5484baec1a · 70843fe7d32760fcd7e28054cd7b6a81e66e0b1a7ca9710c1fdd277cdfb327e9
- **base**: `Git build` (bfc8925549afc45dcf47fe78cf2be40b8fa2f892)
- **head**: `Git build` (bfc8925549afc45dcf47fe78cf2be40b8fa2f892)
- Benchmarks: bench_fire_pause_ownership. 3 repeat(s) and 3 container(s) per build, 424 s wall clock.
- Cells are means over all trials. `(n/N)` means only n of N trials produced a value (for example, the rest were never protected). Δ is head minus base.
- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise.
- Run health: every container finished with no fixture failures and no script errors.

## bench_fire_pause_ownership

| Scenario | Metric | base | head | Δ |
| --- | --- | --- | --- | --- |
| withdraw | heldEnd | 0.00 | 0.00 | +0.00 |
| withdraw | zeroEnd | 0.00 | 0.00 | +0.00 |
| withdraw | exposedStill | 0.00 | 0.00 | +0.00 |
| withdraw | acquired | 1.00 | 1.00 | +0.00 |
| withdraw | settled | 1.00 | 1.00 | +0.00 |
| withdraw | sight | 1.00 | 1.00 | +0.00 |
| withdraw | mg | 0.00 | 0.00 | +0.00 |
| withdraw | attackStart | 0.00 | 0.00 | +0.00 |
| withdraw | admitted | 1.00 | 1.00 | +0.00 |
| withdraw | active | 1.00 | 1.00 | +0.00 |
| withdraw | direct | 1.00 | 1.00 | +0.00 |
| withdraw | timed | 0.00 | 0.00 | +0.00 |
| withdraw | paused | 1.00 | 1.00 | +0.00 |
| withdraw | overwatch | 0.00 | 0.00 | +0.00 |
| withdraw | held | 1.00 | 1.00 | +0.00 |
| withdraw | attackSeen | 0.00 | 0.00 | +0.00 |
| withdraw | originalPause | 1.00 | 1.00 | +0.00 |
| withdraw | laterPause | 0.00 | 0.00 | +0.00 |
| withdraw | free | 1.00 | 1.00 | +0.00 |
| withdraw | drift | 13.70 | 11.85 | -1.84 |
| withdraw | shots | 11.22 | 12.00 | +0.78 |
| withdraw | links | 5.89 | 6.22 | +0.33 |
| withdraw | walkingLinks | 0.00 | 0.00 | +0.00 |
| withdraw | displace3 | 7.96 (8/9) | 9.10 | +1.13 |
| withdraw | moving | 6.93 | 7.49 | +0.56 |
| withdraw | firstEnded | 4.32 | 4.58 | +0.26 |
| withdraw | plan | 0.11 | 0.13 | +0.02 |
| withdraw | gain3 | 8.58 (8/9) | 9.71 | +1.13 |
| withdraw | gain10 | 10.98 (8/9) | 11.23 (6/9) | +0.25 |
| withdraw | gain | 13.53 | 11.76 | -1.77 |
| forward | heldEnd | 0.00 | 0.00 | +0.00 |
| forward | zeroEnd | 0.00 | 0.00 | +0.00 |
| forward | exposedStill | 0.06 | 0.13 | +0.07 |
| forward | acquired | 1.00 | 1.00 | +0.00 |
| forward | settled | 1.00 | 1.00 | +0.00 |
| forward | sight | 1.00 | 1.00 | +0.00 |
| forward | mg | 0.00 | 0.00 | +0.00 |
| forward | attackStart | 0.00 | 0.00 | +0.00 |
| forward | admitted | 1.00 | 1.00 | +0.00 |
| forward | active | 1.00 | 1.00 | +0.00 |
| forward | direct | 1.00 | 1.00 | +0.00 |
| forward | timed | 0.00 | 0.00 | +0.00 |
| forward | paused | 1.00 | 1.00 | +0.00 |
| forward | overwatch | 0.00 | 0.00 | +0.00 |
| forward | held | 1.00 | 1.00 | +0.00 |
| forward | attackSeen | 0.00 | 0.00 | +0.00 |
| forward | originalPause | 1.00 | 1.00 | +0.00 |
| forward | laterPause | 0.00 | 0.00 | +0.00 |
| forward | free | 1.00 | 1.00 | +0.00 |
| forward | drift | 13.10 | 12.45 | -0.65 |
| forward | shots | 15.00 | 16.00 | +1.00 |
| forward | links | 7.22 | 8.67 | +1.44 |
| forward | walkingLinks | 0.00 | 0.00 | +0.00 |
| forward | displace3 | 8.32 | 7.97 | -0.34 |
| forward | moving | 6.68 | 5.91 | -0.76 |
| forward | firstEnded | 4.83 | 4.34 | -0.49 |
| forward | plan | 0.12 | 0.11 | -0.01 |
| forward | gain3 | 8.32 | 7.97 | -0.34 |
| forward | gain10 | 11.46 (8/9) | 10.46 (6/9) | -1.00 |
| forward | gain | 12.90 | 12.11 | -0.79 |
| retarget | heldEnd | 0.00 | 0.00 | +0.00 |
| retarget | zeroEnd | 0.00 | 0.00 | +0.00 |
| retarget | exposedStill | 0.00 | 0.00 | +0.00 |
| retarget | acquired | 1.00 | 1.00 | +0.00 |
| retarget | settled | 1.00 | 1.00 | +0.00 |
| retarget | sight | 1.00 | 1.00 | +0.00 |
| retarget | mg | 0.00 | 0.00 | +0.00 |
| retarget | attackStart | 0.00 | 0.00 | +0.00 |
| retarget | admitted | 1.00 | 1.00 | +0.00 |
| retarget | active | 1.00 | 1.00 | +0.00 |
| retarget | direct | 1.00 | 1.00 | +0.00 |
| retarget | timed | 0.00 | 0.00 | +0.00 |
| retarget | paused | 1.00 | 1.00 | +0.00 |
| retarget | overwatch | 0.00 | 0.00 | +0.00 |
| retarget | held | 1.00 | 1.00 | +0.00 |
| retarget | attackSeen | 0.00 | 0.00 | +0.00 |
| retarget | originalPause | 1.00 | 1.00 | +0.00 |
| retarget | laterPause | 0.00 | 0.00 | +0.00 |
| retarget | free | 1.00 | 1.00 | +0.00 |
| retarget | drift | 2.02 | 0.93 | -1.09 |
| retarget | shots | 21.56 | 22.56 | +1.00 |
| retarget | links | 9.89 | 9.89 | +0.00 |
| retarget | walkingLinks | 0.00 | 0.00 | +0.00 |
| retarget | displace3 | 5.89 (1/9) | 10.79 (1/9) | +4.90 |
| retarget | moving | 4.29 (1/9) | 10.92 (2/9) | +6.63 |
| retarget | firstEnded | 4.29 | 4.83 | +0.54 |
| retarget | plan | 0.12 | 0.13 | +0.01 |
| retarget | gain3 | 6.52 (1/9) | 11.28 (1/9) | +4.76 |
| retarget | gain10 | 8.86 (1/9) | na (0/9) |  |
| retarget | gain | 1.99 | 0.86 | -1.13 |
| retarget | sameRetarget | 1.00 | 1.00 | +0.00 |
| mission_zero | heldEnd | 0.00 | 0.00 | +0.00 |
| mission_zero | zeroEnd | 0.00 | 0.00 | +0.00 |
| mission_zero | exposedStill | 0.00 | 0.00 | +0.00 |
| mission_zero | acquired | 1.00 | 1.00 | +0.00 |
| mission_zero | settled | 1.00 | 1.00 | +0.00 |
| mission_zero | sight | 1.00 | 1.00 | +0.00 |
| mission_zero | mg | 0.00 | 0.00 | +0.00 |
| mission_zero | attackStart | 0.00 | 0.00 | +0.00 |
| mission_zero | admitted | 1.00 | 1.00 | +0.00 |
| mission_zero | active | 1.00 | 1.00 | +0.00 |
| mission_zero | direct | 1.00 | 1.00 | +0.00 |
| mission_zero | timed | 0.00 | 0.00 | +0.00 |
| mission_zero | paused | 1.00 | 1.00 | +0.00 |
| mission_zero | overwatch | 0.00 | 0.00 | +0.00 |
| mission_zero | held | 1.00 | 1.00 | +0.00 |
| mission_zero | attackSeen | 0.00 | 0.00 | +0.00 |
| mission_zero | originalPause | 1.00 | 1.00 | +0.00 |
| mission_zero | laterPause | 0.00 | 0.00 | +0.00 |
| mission_zero | free | 1.00 | 1.00 | +0.00 |
| mission_zero | drift | 12.45 | 10.96 | -1.49 |
| mission_zero | shots | 12.33 | 13.44 | +1.11 |
| mission_zero | links | 7.11 | 7.44 | +0.33 |
| mission_zero | walkingLinks | 0.00 | 0.00 | +0.00 |
| mission_zero | displace3 | 9.02 | 9.54 | +0.52 |
| mission_zero | moving | 7.34 | 7.91 | +0.57 |
| mission_zero | firstEnded | 3.81 | 4.79 | +0.98 |
| mission_zero | plan | 0.11 | 0.10 | -0.01 |
| mission_zero | gain3 | 9.59 | 10.15 | +0.56 |
| mission_zero | gain10 | 10.89 (6/9) | 11.25 (5/9) | +0.36 |
| mission_zero | gain | 12.30 | 10.81 | -1.49 |
| steady | heldEnd | 1.00 | 1.00 | +0.00 |
| steady | zeroEnd | 0.11 | 0.00 | -0.11 |
| steady | exposedStill | 0.00 | 0.00 | +0.00 |
| steady | acquired | 1.00 | 1.00 | +0.00 |
| steady | settled | 1.00 | 1.00 | +0.00 |
| steady | sight | 1.00 | 1.00 | +0.00 |
| steady | mg | 0.00 | 0.00 | +0.00 |
| steady | attackStart | 0.00 | 0.00 | +0.00 |
| steady | admitted | 1.00 | 1.00 | +0.00 |
| steady | active | 1.00 | 1.00 | +0.00 |
| steady | direct | 1.00 | 1.00 | +0.00 |
| steady | timed | 0.00 | 0.00 | +0.00 |
| steady | paused | 1.00 | 1.00 | +0.00 |
| steady | overwatch | 0.00 | 0.00 | +0.00 |
| steady | held | 1.00 | 1.00 | +0.00 |
| steady | attackSeen | 0.00 | 0.00 | +0.00 |
| steady | originalPause | 1.00 | 1.00 | +0.00 |
| steady | laterPause | 0.11 | 0.00 | -0.11 |
| steady | free | 1.00 | 1.00 | +0.00 |
| steady | drift | 0.00 | 0.00 | +0.00 |
| steady | shots | 23.56 | 23.44 | -0.11 |
| steady | links | 12.89 | 12.44 | -0.44 |
| steady | walkingLinks | 0.00 | 0.00 | +0.00 |
| steady | displace3 | na (0/9) | na (0/9) |  |
| steady | moving | na (0/9) | na (0/9) |  |
| steady | firstEnded | 4.06 | 5.07 | +1.01 |
| support_withdraw | heldEnd | 0.00 | 0.00 | +0.00 |
| support_withdraw | zeroEnd | 1.00 | 0.89 | -0.11 |
| support_withdraw | exposedStill | 0.00 | 0.00 | +0.00 |
| support_withdraw | acquired | 1.00 | 1.00 | +0.00 |
| support_withdraw | settled | 1.00 | 1.00 | +0.00 |
| support_withdraw | sight | 0.67 | 0.67 | +0.00 |
| support_withdraw | mg | 1.00 | 1.00 | +0.00 |
| support_withdraw | attackStart | 0.00 | 0.00 | +0.00 |
| support_withdraw | admitted | 1.00 | 1.00 | +0.00 |
| support_withdraw | active | 1.00 | 1.00 | +0.00 |
| support_withdraw | direct | 1.00 | 1.00 | +0.00 |
| support_withdraw | timed | 0.00 | 0.00 | +0.00 |
| support_withdraw | paused | 1.00 | 1.00 | +0.00 |
| support_withdraw | overwatch | 0.00 | 0.00 | +0.00 |
| support_withdraw | held | 1.00 | 1.00 | +0.00 |
| support_withdraw | attackSeen | 0.00 | 0.00 | +0.00 |
| support_withdraw | originalPause | 1.00 | 1.00 | +0.00 |
| support_withdraw | laterPause | 0.00 | 0.00 | +0.00 |
| support_withdraw | free | 0.00 | 0.11 | +0.11 |
| support_withdraw | drift | 0.00 | 0.00 | +0.00 |
| support_withdraw | shots | 51.11 | 51.56 | +0.44 |
| support_withdraw | links | 8.89 | 10.00 | +1.11 |
| support_withdraw | walkingLinks | 0.00 | 0.00 | +0.00 |
| support_withdraw | displace3 | na (0/9) | na (0/9) |  |
| support_withdraw | moving | na (0/9) | na (0/9) |  |
| support_withdraw | firstEnded | na (0/9) | 11.05 (1/9) |  |
| support_withdraw | plan | 0.10 | 0.13 | +0.03 |
| support_withdraw | gain3 | na (0/9) | na (0/9) |  |
| support_withdraw | gain10 | na (0/9) | na (0/9) |  |
| support_withdraw | gain | 0.00 | 0.00 | +0.00 |
| attack_before | heldEnd | 1.00 | 1.00 | +0.00 |
| attack_before | zeroEnd | 0.00 | 0.00 | +0.00 |
| attack_before | exposedStill | 0.20 | 0.26 | +0.06 |
| attack_before | acquired | 1.00 | 1.00 | +0.00 |
| attack_before | settled | 0.89 | 0.78 | -0.11 |
| attack_before | sight | 1.00 | 0.89 | -0.11 |
| attack_before | mg | 0.00 | 0.00 | +0.00 |
| attack_before | attackStart | 0.11 | 0.22 | +0.11 |
| attack_before | admitted | 1.00 | 1.00 | +0.00 |
| attack_before | active | 0.89 | 0.78 | -0.11 |
| attack_before | direct | 1.00 | 0.89 | -0.11 |
| attack_before | timed | 0.00 | 0.00 | +0.00 |
| attack_before | paused | 0.89 | 0.78 | -0.11 |
| attack_before | overwatch | 0.00 | 0.00 | +0.00 |
| attack_before | held | 1.00 | 1.00 | +0.00 |
| attack_before | attackSeen | 1.00 | 1.00 | +0.00 |
| attack_before | originalPause | 0.89 | 0.78 | -0.11 |
| attack_before | laterPause | 0.00 | 0.00 | +0.00 |
| attack_before | free | 1.00 | 1.00 | +0.00 |
| attack_before | drift | 11.14 | 8.93 | -2.21 |
| attack_before | shots | 11.33 | 10.00 | -1.33 |
| attack_before | links | 5.56 | 5.33 | -0.22 |
| attack_before | walkingLinks | 0.00 | 0.00 | +0.00 |
| attack_before | displace3 | 7.00 | 6.27 (7/9) | -0.72 |
| attack_before | moving | 5.11 | 5.38 | +0.27 |
| attack_before | firstEnded | 3.94 | 3.71 | -0.23 |
| attack_after | heldEnd | 1.00 | 1.00 | +0.00 |
| attack_after | zeroEnd | 0.00 | 0.00 | +0.00 |
| attack_after | exposedStill | 0.00 | 0.00 | +0.00 |
| attack_after | acquired | 1.00 | 1.00 | +0.00 |
| attack_after | settled | 1.00 | 1.00 | +0.00 |
| attack_after | sight | 1.00 | 1.00 | +0.00 |
| attack_after | mg | 0.00 | 0.00 | +0.00 |
| attack_after | attackStart | 0.00 | 0.00 | +0.00 |
| attack_after | admitted | 1.00 | 1.00 | +0.00 |
| attack_after | active | 1.00 | 1.00 | +0.00 |
| attack_after | direct | 1.00 | 1.00 | +0.00 |
| attack_after | timed | 0.00 | 0.00 | +0.00 |
| attack_after | paused | 1.00 | 1.00 | +0.00 |
| attack_after | overwatch | 0.00 | 0.00 | +0.00 |
| attack_after | held | 1.00 | 1.00 | +0.00 |
| attack_after | attackSeen | 1.00 | 1.00 | +0.00 |
| attack_after | originalPause | 1.00 | 1.00 | +0.00 |
| attack_after | laterPause | 0.00 | 0.00 | +0.00 |
| attack_after | free | 1.00 | 1.00 | +0.00 |
| attack_after | drift | 0.71 | 0.49 | -0.22 |
| attack_after | shots | 23.56 | 23.67 | +0.11 |
| attack_after | links | 13.11 | 14.67 | +1.56 |
| attack_after | walkingLinks | 0.00 | 0.00 | +0.00 |
| attack_after | displace3 | na (0/9) | na (0/9) |  |
| attack_after | moving | 12.37 (4/9) | 12.68 (5/9) | +0.31 |
| attack_after | firstEnded | 4.69 | 3.93 | -0.75 |
