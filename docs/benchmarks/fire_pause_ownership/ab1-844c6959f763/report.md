# bCombat A/B benchmark

- Artifact manifest v1 · ab1-844c6959f763 · 5b8b5b31c1f62be90b8c7f5ab377289540d37c2b270918b7ee15aacc5a142044
- **base**: `Git build` (bfc8925549afc45dcf47fe78cf2be40b8fa2f892)
- **head**: working tree (c28eea07e95df94694cfad535d9cf1adf9bd6910)
- Benchmarks: bench_fire_pause_ownership. 3 repeat(s) and 3 container(s) per build, 227 s wall clock.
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
| withdraw | timed | 0.00 | 1.00 | +1.00 |
| withdraw | paused | 1.00 | 0.00 | -1.00 |
| withdraw | overwatch | 0.00 | 0.00 | +0.00 |
| withdraw | held | 1.00 | 1.00 | +0.00 |
| withdraw | attackSeen | 0.00 | 0.00 | +0.00 |
| withdraw | originalPause | 1.00 | 0.00 | -1.00 |
| withdraw | laterPause | 0.00 | 0.00 | +0.00 |
| withdraw | free | 1.00 | 1.00 | +0.00 |
| withdraw | drift | 11.89 | 17.74 | +5.85 |
| withdraw | shots | 13.33 | 2.33 | -11.00 |
| withdraw | links | 7.33 | 1.56 | -5.78 |
| withdraw | walkingLinks | 0.00 | 0.00 | +0.00 |
| withdraw | displace3 | 9.32 | 4.03 | -5.29 |
| withdraw | moving | 7.71 | 2.41 | -5.29 |
| withdraw | firstEnded | 4.66 | 3.01 | -1.65 |
| withdraw | plan | 0.10 | 0.12 | +0.02 |
| withdraw | gain3 | 9.92 | 4.60 | -5.32 |
| withdraw | gain10 | 11.80 (7/9) | 7.02 | -4.78 |
| withdraw | gain | 11.82 | 17.70 | +5.88 |
| forward | heldEnd | 0.00 | 0.00 | +0.00 |
| forward | zeroEnd | 0.00 | 0.00 | +0.00 |
| forward | exposedStill | 0.12 | 0.38 | +0.25 |
| forward | acquired | 1.00 | 1.00 | +0.00 |
| forward | settled | 1.00 | 1.00 | +0.00 |
| forward | sight | 1.00 | 1.00 | +0.00 |
| forward | mg | 0.00 | 0.00 | +0.00 |
| forward | attackStart | 0.00 | 0.00 | +0.00 |
| forward | admitted | 1.00 | 1.00 | +0.00 |
| forward | active | 1.00 | 1.00 | +0.00 |
| forward | direct | 1.00 | 1.00 | +0.00 |
| forward | timed | 0.00 | 1.00 | +1.00 |
| forward | paused | 1.00 | 0.00 | -1.00 |
| forward | overwatch | 0.00 | 0.00 | +0.00 |
| forward | held | 1.00 | 1.00 | +0.00 |
| forward | attackSeen | 0.00 | 0.00 | +0.00 |
| forward | originalPause | 1.00 | 0.00 | -1.00 |
| forward | laterPause | 0.00 | 0.00 | +0.00 |
| forward | free | 1.00 | 1.00 | +0.00 |
| forward | drift | 12.88 | 17.64 | +4.76 |
| forward | shots | 15.22 | 12.56 | -2.67 |
| forward | links | 5.89 | 5.22 | -0.67 |
| forward | walkingLinks | 0.00 | 0.22 | +0.22 |
| forward | displace3 | 7.82 | 2.70 | -5.12 |
| forward | moving | 6.12 | 0.66 | -5.46 |
| forward | firstEnded | 5.09 | 3.90 | -1.20 |
| forward | plan | 0.10 | 0.11 | +0.01 |
| forward | gain3 | 7.82 | 2.70 | -5.12 |
| forward | gain10 | 10.92 (6/9) | 7.76 | -3.17 |
| forward | gain | 12.49 | 17.62 | +5.13 |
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
| retarget | timed | 0.00 | 1.00 | +1.00 |
| retarget | paused | 1.00 | 0.00 | -1.00 |
| retarget | overwatch | 0.00 | 0.00 | +0.00 |
| retarget | held | 1.00 | 1.00 | +0.00 |
| retarget | attackSeen | 0.00 | 0.00 | +0.00 |
| retarget | originalPause | 1.00 | 0.00 | -1.00 |
| retarget | laterPause | 0.00 | 0.00 | +0.00 |
| retarget | free | 1.00 | 1.00 | +0.00 |
| retarget | drift | 4.53 | 8.52 | +3.99 |
| retarget | shots | 18.67 | 14.22 | -4.44 |
| retarget | links | 8.11 | 5.78 | -2.33 |
| retarget | walkingLinks | 0.00 | 0.00 | +0.00 |
| retarget | displace3 | 9.51 (4/9) | 6.94 (5/9) | -2.58 |
| retarget | moving | 7.96 (4/9) | 5.36 (5/9) | -2.60 |
| retarget | firstEnded | 4.29 | 4.36 | +0.07 |
| retarget | plan | 0.11 | 0.13 | +0.02 |
| retarget | gain3 | 10.15 (4/9) | 7.54 (5/9) | -2.61 |
| retarget | gain10 | 8.56 (1/9) | 9.10 (4/9) | +0.53 |
| retarget | gain | 4.48 | 8.45 | +3.97 |
| retarget | sameRetarget | 1.00 | 1.00 | +0.00 |
| mission_zero | heldEnd | 0.00 | 0.00 | +0.00 |
| mission_zero | zeroEnd | 0.00 | 1.00 | +1.00 |
| mission_zero | exposedStill | 0.00 | 0.00 | +0.00 |
| mission_zero | acquired | 1.00 | 1.00 | +0.00 |
| mission_zero | settled | 1.00 | 1.00 | +0.00 |
| mission_zero | sight | 1.00 | 1.00 | +0.00 |
| mission_zero | mg | 0.00 | 0.00 | +0.00 |
| mission_zero | attackStart | 0.00 | 0.00 | +0.00 |
| mission_zero | admitted | 1.00 | 1.00 | +0.00 |
| mission_zero | active | 1.00 | 1.00 | +0.00 |
| mission_zero | direct | 1.00 | 1.00 | +0.00 |
| mission_zero | timed | 0.00 | 1.00 | +1.00 |
| mission_zero | paused | 1.00 | 0.00 | -1.00 |
| mission_zero | overwatch | 0.00 | 0.00 | +0.00 |
| mission_zero | held | 1.00 | 1.00 | +0.00 |
| mission_zero | attackSeen | 0.00 | 0.00 | +0.00 |
| mission_zero | originalPause | 1.00 | 0.00 | -1.00 |
| mission_zero | laterPause | 0.00 | 0.00 | +0.00 |
| mission_zero | free | 1.00 | 0.00 | -1.00 |
| mission_zero | drift | 13.62 | 0.00 | -13.62 |
| mission_zero | shots | 10.78 | 23.56 | +12.78 |
| mission_zero | links | 6.00 | 10.67 | +4.67 |
| mission_zero | walkingLinks | 0.00 | 0.00 | +0.00 |
| mission_zero | displace3 | 7.61 (8/9) | na (0/9) |  |
| mission_zero | moving | 6.59 | na (0/9) |  |
| mission_zero | firstEnded | 4.13 | 0.14 | -3.98 |
| mission_zero | plan | 0.11 | 0.10 | -0.01 |
| mission_zero | gain3 | 8.23 (8/9) | na (0/9) |  |
| mission_zero | gain10 | 10.07 (7/9) | na (0/9) |  |
| mission_zero | gain | 13.41 | 0.00 | -13.41 |
| steady | heldEnd | 1.00 | 1.00 | +0.00 |
| steady | zeroEnd | 0.00 | 0.00 | +0.00 |
| steady | exposedStill | 0.00 | 0.00 | +0.00 |
| steady | acquired | 1.00 | 1.00 | +0.00 |
| steady | settled | 1.00 | 1.00 | +0.00 |
| steady | sight | 0.89 | 1.00 | +0.11 |
| steady | mg | 0.00 | 0.00 | +0.00 |
| steady | attackStart | 0.00 | 0.00 | +0.00 |
| steady | admitted | 1.00 | 1.00 | +0.00 |
| steady | active | 1.00 | 1.00 | +0.00 |
| steady | direct | 1.00 | 1.00 | +0.00 |
| steady | timed | 0.00 | 1.00 | +1.00 |
| steady | paused | 1.00 | 0.00 | -1.00 |
| steady | overwatch | 0.00 | 0.00 | +0.00 |
| steady | held | 1.00 | 1.00 | +0.00 |
| steady | attackSeen | 0.00 | 0.00 | +0.00 |
| steady | originalPause | 1.00 | 0.00 | -1.00 |
| steady | laterPause | 0.00 | 0.00 | +0.00 |
| steady | free | 1.00 | 1.00 | +0.00 |
| steady | drift | 0.00 | 0.00 | +0.00 |
| steady | shots | 23.44 | 23.11 | -0.33 |
| steady | links | 13.22 | 13.33 | +0.11 |
| steady | walkingLinks | 0.00 | 0.00 | +0.00 |
| steady | displace3 | na (0/9) | na (0/9) |  |
| steady | moving | na (0/9) | na (0/9) |  |
| steady | firstEnded | 5.04 | 5.38 | +0.34 |
| support_withdraw | heldEnd | 0.00 | 0.00 | +0.00 |
| support_withdraw | zeroEnd | 1.00 | 0.33 | -0.67 |
| support_withdraw | exposedStill | 0.00 | 0.00 | +0.00 |
| support_withdraw | acquired | 1.00 | 1.00 | +0.00 |
| support_withdraw | settled | 1.00 | 1.00 | +0.00 |
| support_withdraw | sight | 0.67 | 0.67 | +0.00 |
| support_withdraw | mg | 1.00 | 1.00 | +0.00 |
| support_withdraw | attackStart | 0.00 | 0.00 | +0.00 |
| support_withdraw | admitted | 1.00 | 1.00 | +0.00 |
| support_withdraw | active | 1.00 | 1.00 | +0.00 |
| support_withdraw | direct | 1.00 | 1.00 | +0.00 |
| support_withdraw | timed | 0.00 | 0.67 | +0.67 |
| support_withdraw | paused | 1.00 | 0.33 | -0.67 |
| support_withdraw | overwatch | 0.00 | 0.00 | +0.00 |
| support_withdraw | held | 1.00 | 1.00 | +0.00 |
| support_withdraw | attackSeen | 0.00 | 0.00 | +0.00 |
| support_withdraw | originalPause | 1.00 | 0.33 | -0.67 |
| support_withdraw | laterPause | 0.00 | 0.00 | +0.00 |
| support_withdraw | free | 0.00 | 0.67 | +0.67 |
| support_withdraw | drift | 0.00 | 12.01 | +12.01 |
| support_withdraw | shots | 51.67 | 18.22 | -33.44 |
| support_withdraw | links | 8.89 | 2.78 | -6.11 |
| support_withdraw | walkingLinks | 0.00 | 0.00 | +0.00 |
| support_withdraw | displace3 | na (0/9) | 3.54 (6/9) |  |
| support_withdraw | moving | na (0/9) | 1.92 (6/9) |  |
| support_withdraw | firstEnded | na (0/9) | 5.44 (6/9) |  |
| support_withdraw | plan | 0.12 | 0.11 | -0.01 |
| support_withdraw | gain3 | na (0/9) | 4.12 (6/9) |  |
| support_withdraw | gain10 | na (0/9) | 6.52 (6/9) |  |
| support_withdraw | gain | 0.00 | 12.00 | +12.00 |
| attack_before | heldEnd | 1.00 | 1.00 | +0.00 |
| attack_before | zeroEnd | 0.00 | 0.00 | +0.00 |
| attack_before | exposedStill | 0.21 | 0.39 | +0.18 |
| attack_before | acquired | 1.00 | 1.00 | +0.00 |
| attack_before | settled | 1.00 | 0.56 | -0.44 |
| attack_before | sight | 1.00 | 1.00 | +0.00 |
| attack_before | mg | 0.00 | 0.00 | +0.00 |
| attack_before | attackStart | 0.00 | 0.44 | +0.44 |
| attack_before | admitted | 1.00 | 1.00 | +0.00 |
| attack_before | active | 1.00 | 0.56 | -0.44 |
| attack_before | direct | 1.00 | 1.00 | +0.00 |
| attack_before | timed | 0.00 | 0.56 | +0.56 |
| attack_before | paused | 1.00 | 0.00 | -1.00 |
| attack_before | overwatch | 0.00 | 0.00 | +0.00 |
| attack_before | held | 1.00 | 1.00 | +0.00 |
| attack_before | attackSeen | 1.00 | 1.00 | +0.00 |
| attack_before | originalPause | 1.00 | 0.00 | -1.00 |
| attack_before | laterPause | 0.00 | 0.00 | +0.00 |
| attack_before | free | 1.00 | 1.00 | +0.00 |
| attack_before | drift | 6.49 | 9.91 | +3.42 |
| attack_before | shots | 13.67 | 13.67 | +0.00 |
| attack_before | links | 6.56 | 6.67 | +0.11 |
| attack_before | walkingLinks | 0.00 | 0.00 | +0.00 |
| attack_before | displace3 | 7.37 (6/9) | 4.88 | -2.48 |
| attack_before | moving | 6.80 | 3.66 | -3.14 |
| attack_before | firstEnded | 5.01 | 2.11 | -2.91 |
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
| attack_after | timed | 0.00 | 1.00 | +1.00 |
| attack_after | paused | 1.00 | 0.00 | -1.00 |
| attack_after | overwatch | 0.00 | 0.00 | +0.00 |
| attack_after | held | 1.00 | 1.00 | +0.00 |
| attack_after | attackSeen | 1.00 | 0.89 | -0.11 |
| attack_after | originalPause | 1.00 | 0.00 | -1.00 |
| attack_after | laterPause | 0.00 | 0.00 | +0.00 |
| attack_after | free | 1.00 | 1.00 | +0.00 |
| attack_after | drift | 1.04 | 0.50 | -0.54 |
| attack_after | shots | 23.67 | 23.67 | +0.00 |
| attack_after | links | 13.22 | 13.89 | +0.67 |
| attack_after | walkingLinks | 0.00 | 0.00 | +0.00 |
| attack_after | displace3 | 12.43 (2/9) | na (0/9) |  |
| attack_after | moving | 12.23 (4/9) | 12.58 (4/9) | +0.34 |
| attack_after | firstEnded | 4.28 | 4.76 | +0.47 |
