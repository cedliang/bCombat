# bCombat A/B benchmark

- Artifact manifest v1 · ab1-34c5114c2644 · 0c20c92f199480f25bc4301b3bb68e6dd7582217294b82bd4883f5813497091e
- **base**: `Git build` (bfc8925549afc45dcf47fe78cf2be40b8fa2f892)
- **head**: working tree (1a9150845229f49762040ab9bca76372d791c327)
- Benchmarks: bench_fire_pause_ownership. 3 repeat(s) and 3 container(s) per build, 207 s wall clock.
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
| withdraw | drift | 14.53 | 18.00 | +3.46 |
| withdraw | shots | 9.67 | 1.11 | -8.56 |
| withdraw | links | 5.44 | 0.44 | -5.00 |
| withdraw | walkingLinks | 0.00 | 0.00 | +0.00 |
| withdraw | displace3 | 7.92 | 3.40 | -4.52 |
| withdraw | moving | 6.29 | 1.80 | -4.49 |
| withdraw | firstEnded | 4.02 | 3.19 | -0.83 |
| withdraw | plan | 0.12 | 0.10 | -0.02 |
| withdraw | gain3 | 7.92 (8/9) | 3.99 | -3.93 |
| withdraw | gain10 | 10.29 (8/9) | 6.42 | -3.87 |
| withdraw | gain | 14.35 | 17.97 | +3.61 |
| forward | heldEnd | 0.00 | 0.00 | +0.00 |
| forward | zeroEnd | 0.00 | 0.00 | +0.00 |
| forward | exposedStill | 0.13 | 0.33 | +0.20 |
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
| forward | drift | 13.17 | 17.58 | +4.41 |
| forward | shots | 15.44 | 13.78 | -1.67 |
| forward | links | 7.33 | 5.22 | -2.11 |
| forward | walkingLinks | 0.00 | 0.00 | +0.00 |
| forward | displace3 | 7.79 | 3.01 | -4.78 |
| forward | moving | 5.75 | 1.32 | -4.43 |
| forward | firstEnded | 4.44 | 3.27 | -1.17 |
| forward | plan | 0.11 | 0.11 | +0.00 |
| forward | gain3 | 7.81 | 3.01 | -4.81 |
| forward | gain10 | 10.58 (6/9) | 8.04 | -2.54 |
| forward | gain | 12.89 | 17.56 | +4.67 |
| retarget | heldEnd | 0.00 | 0.00 | +0.00 |
| retarget | zeroEnd | 0.00 | 0.00 | +0.00 |
| retarget | exposedStill | 0.00 | 0.01 | +0.01 |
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
| retarget | drift | 0.64 | 13.84 | +13.20 |
| retarget | shots | 22.56 | 7.89 | -14.67 |
| retarget | links | 11.00 | 2.78 | -8.22 |
| retarget | walkingLinks | 0.00 | 0.00 | +0.00 |
| retarget | displace3 | 12.90 (1/9) | 6.01 (7/9) | -6.88 |
| retarget | moving | 11.32 (2/9) | 4.28 (8/9) | -7.03 |
| retarget | firstEnded | 4.76 | 5.09 | +0.33 |
| retarget | plan | 0.11 | 0.11 | +0.00 |
| retarget | gain3 | na (0/9) | 6.61 (7/9) |  |
| retarget | gain10 | na (0/9) | 9.04 (7/9) |  |
| retarget | gain | 0.33 | 13.81 | +13.48 |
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
| mission_zero | drift | 15.30 | 0.00 | -15.30 |
| mission_zero | shots | 8.89 | 23.78 | +14.89 |
| mission_zero | links | 3.89 | 13.78 | +9.89 |
| mission_zero | walkingLinks | 0.00 | 0.00 | +0.00 |
| mission_zero | displace3 | 7.53 | na (0/9) |  |
| mission_zero | moving | 5.93 | na (0/9) |  |
| mission_zero | firstEnded | 4.35 | 0.13 | -4.22 |
| mission_zero | plan | 0.11 | 0.11 | -0.00 |
| mission_zero | gain3 | 8.14 | na (0/9) |  |
| mission_zero | gain10 | 10.55 | na (0/9) |  |
| mission_zero | gain | 15.25 | 0.00 | -15.25 |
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
| steady | timed | 0.00 | 1.00 | +1.00 |
| steady | paused | 1.00 | 0.00 | -1.00 |
| steady | overwatch | 0.00 | 0.00 | +0.00 |
| steady | held | 1.00 | 1.00 | +0.00 |
| steady | attackSeen | 0.00 | 0.00 | +0.00 |
| steady | originalPause | 1.00 | 0.00 | -1.00 |
| steady | laterPause | 0.11 | 0.00 | -0.11 |
| steady | free | 1.00 | 1.00 | +0.00 |
| steady | drift | 0.00 | 0.00 | +0.00 |
| steady | shots | 23.44 | 23.22 | -0.22 |
| steady | links | 14.56 | 11.89 | -2.67 |
| steady | walkingLinks | 0.00 | 0.00 | +0.00 |
| steady | displace3 | na (0/9) | na (0/9) |  |
| steady | moving | na (0/9) | na (0/9) |  |
| steady | firstEnded | 5.00 | 5.19 | +0.19 |
| support_withdraw | heldEnd | 0.00 | 0.00 | +0.00 |
| support_withdraw | zeroEnd | 0.89 | 0.00 | -0.89 |
| support_withdraw | exposedStill | 0.00 | 0.00 | +0.00 |
| support_withdraw | acquired | 1.00 | 1.00 | +0.00 |
| support_withdraw | settled | 1.00 | 1.00 | +0.00 |
| support_withdraw | sight | 0.67 | 0.67 | +0.00 |
| support_withdraw | mg | 1.00 | 1.00 | +0.00 |
| support_withdraw | attackStart | 0.00 | 0.00 | +0.00 |
| support_withdraw | admitted | 1.00 | 1.00 | +0.00 |
| support_withdraw | active | 1.00 | 1.00 | +0.00 |
| support_withdraw | direct | 1.00 | 1.00 | +0.00 |
| support_withdraw | timed | 0.00 | 1.00 | +1.00 |
| support_withdraw | paused | 1.00 | 0.00 | -1.00 |
| support_withdraw | overwatch | 0.00 | 0.00 | +0.00 |
| support_withdraw | held | 1.00 | 1.00 | +0.00 |
| support_withdraw | attackSeen | 0.00 | 0.00 | +0.00 |
| support_withdraw | originalPause | 1.00 | 0.00 | -1.00 |
| support_withdraw | laterPause | 0.00 | 0.00 | +0.00 |
| support_withdraw | free | 0.11 | 1.00 | +0.89 |
| support_withdraw | drift | 0.00 | 18.03 | +18.03 |
| support_withdraw | shots | 50.00 | 2.11 | -47.89 |
| support_withdraw | links | 8.44 | 0.56 | -7.89 |
| support_withdraw | walkingLinks | 0.00 | 0.00 | +0.00 |
| support_withdraw | displace3 | na (0/9) | 3.47 |  |
| support_withdraw | moving | na (0/9) | 1.87 |  |
| support_withdraw | firstEnded | 12.68 (1/9) | 5.25 | -7.44 |
| support_withdraw | plan | 0.11 | 0.12 | +0.01 |
| support_withdraw | gain3 | na (0/9) | 4.09 |  |
| support_withdraw | gain10 | na (0/9) | 6.48 |  |
| support_withdraw | gain | 0.00 | 17.98 | +17.98 |
| attack_before | heldEnd | 1.00 | 1.00 | +0.00 |
| attack_before | zeroEnd | 0.00 | 0.00 | +0.00 |
| attack_before | exposedStill | 0.30 | 0.17 | -0.13 |
| attack_before | acquired | 1.00 | 1.00 | +0.00 |
| attack_before | settled | 0.89 | 0.67 | -0.22 |
| attack_before | sight | 1.00 | 1.00 | +0.00 |
| attack_before | mg | 0.00 | 0.00 | +0.00 |
| attack_before | attackStart | 0.11 | 0.33 | +0.22 |
| attack_before | admitted | 1.00 | 1.00 | +0.00 |
| attack_before | active | 0.78 | 0.89 | +0.11 |
| attack_before | direct | 1.00 | 1.00 | +0.00 |
| attack_before | timed | 0.00 | 0.78 | +0.78 |
| attack_before | paused | 0.78 | 0.22 | -0.56 |
| attack_before | overwatch | 0.00 | 0.00 | +0.00 |
| attack_before | held | 1.00 | 1.00 | +0.00 |
| attack_before | attackSeen | 1.00 | 1.00 | +0.00 |
| attack_before | originalPause | 0.78 | 0.22 | -0.56 |
| attack_before | laterPause | 0.00 | 0.00 | +0.00 |
| attack_before | free | 1.00 | 1.00 | +0.00 |
| attack_before | drift | 6.44 | 10.63 | +4.19 |
| attack_before | shots | 12.78 | 13.00 | +0.22 |
| attack_before | links | 4.56 | 6.00 | +1.44 |
| attack_before | walkingLinks | 0.00 | 0.11 | +0.11 |
| attack_before | displace3 | 6.93 (6/9) | 7.58 | +0.65 |
| attack_before | moving | 5.38 | 5.85 | +0.47 |
| attack_before | firstEnded | 3.62 | 3.87 | +0.25 |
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
| attack_after | attackSeen | 1.00 | 1.00 | +0.00 |
| attack_after | originalPause | 1.00 | 0.00 | -1.00 |
| attack_after | laterPause | 0.00 | 0.00 | +0.00 |
| attack_after | free | 1.00 | 1.00 | +0.00 |
| attack_after | drift | 0.76 | 1.25 | +0.49 |
| attack_after | shots | 23.44 | 23.33 | -0.11 |
| attack_after | links | 13.11 | 12.44 | -0.67 |
| attack_after | walkingLinks | 0.00 | 0.00 | +0.00 |
| attack_after | displace3 | na (0/9) | na (0/9) |  |
| attack_after | moving | 12.42 (4/9) | 12.22 (6/9) | -0.20 |
| attack_after | firstEnded | 5.39 | 4.89 | -0.50 |
