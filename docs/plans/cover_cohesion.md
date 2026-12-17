# Cover hold distance in v1.27.1

[Roadmap](../decision_roadmap.md#formation-and-orders) · [Why soldiers leave](../workpad/leaving_cover.md) · Baseline `51b212f` (v1.27 gameplay)

## Scope and checks

The maintainer requested an 80 m default for the existing 25 m distance check. A soldier can reach shelter and immediately give back movement when already outside the limit. In the [archived CEH patrols](../workpad/leaving_cover.md#distance-at-the-start-of-a-detour), 30 of 46 such soldiers were already beyond 25 m at launch. The patrols had routes. These observations motivate the change but do not establish its effect on v1.27.

Change the shared horizontal distance to the movement anchor in [task_rejoin](../../addons/main/lib/task.sqf), including routed and player-led groups. At or inside 80 m, apply the other release checks. Beyond 80 m retain the existing distance release and hand-back through the owner. Leave mission and player orders, eligibility, suppression, leader departure, halt epochs, hold duration, search radius and slot costs unchanged. No new setting. A separated soldier may spend longer away from formation, especially while suppressed. The distance is a bCombat policy choice. The reported native Away indicator around 150 m remains unverified.

Check both sides of 80 m, ordinary earlier releases, mission replacement, player-led cover and regrouping after combat. Compare the released behaviour with a controlled gap during travel and retain the ordinary moving-leader case. Measure reaching the hold, why and when it ends, exposure and actual rejoin separately. Run the full HC suite, A/B and analyzer on the versioned build.

## Release checks

At `990c240`, HEMTT check, build with `--no-bin` and the harness self-test (3/3) passed. `python3 tools/run_tests.py --hc -j auto` passed 73/73 (`eb99dc76`) including HC locality, with zero skips or harness script diagnostics. Server and HC both reported 1.27.1. The [boundary test](../../tools/test_harness/bcombat_test.VR/tests/test_cover_hold.sqf) retained a fresh hold at 80 m and released to `doFollow` at 81 m. The [player-led squad test](../../tools/test_harness/bcombat_test.VR/tests/test_phase2_cover_stance.sqf) held at 40 m under suppression and released at 85 m.

Clean `990c240` supplied both sides' scenarios on Arma 2.22.154089 with CBA 3.20.0.261124. The full comparison used `python3 tools/run_tests.py ab --base master --head .` (`ab1-eb6de6715462`, one repeat, 514 rows per build across 138 scenarios). The same-build control used `--base master --head master -k cover_hold` (`ab1-b23e8c653778`, 16 rows per side). To replay from `990c240`, replace each `master` with `51b212f`. The [analyzer](../../tools/benchmark_analysis.md#standard-behaviour-review) verified the inputs without exclusions. All 61 cover hold metrics had matching control coverage. Mounted mod digests began `dcab5403fa99` and `53353b115931`.

### What the extra time bought

The [wall experiment](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_hold.sqf) uses passive soldiers, no damage, full detail and cover radius `[40, 25]` on both builds. Each case has four trials sharing a simulation. In `squad_gap_during_travel` the leader teleports 40 m one second into the detour. Close passes continue every 1.5 s through 10.5 s.

| Observation | v1.27 | v1.27.1 |
| --- | ---: | ---: |
| First hold released under fire | 4/4 for distance | 0/4 |
| Mean duration of first hold | 0 s | 10.15 s |
| Mean release relative to last pass | −3.85 s | +6.40 s, threat lost |
| Exposed samples through one second after last pass | 48.5% | 48.0% |
| Within 10 m of leader at 45 s | 0/4 | 0/4 |

Both control sides released immediately in every trial. Neither build retained STOP at the end. Both stayed screened after the fire window and finished far from the teleported leader (mean 30.4 vs 28.4 m). The change kept the hold through incoming fire. This case gives little evidence of added physical protection and cannot test participation.

With a walking leader, 4/4 finished within 10 m on both builds, compared with 3/4 per side in the control. Only 2/4 on each build met the stricter clear path and slot criterion. All eight subjects per build in the single-pass and sustained-fire cases finished within 10 m. In the separate player-led Halt benchmark each build recorded 12 holds with the option enabled and zero with it disabled. Edited routes in `route_edit` scored 8/8 on both builds. The mixed `route_returns` cases stayed at 6/9.

### Live variation and remaining checks

The first two [normal advances with damage](../../tools/test_harness/bcombat_test.VR/bench/bench_advance.sqf) per build gave cause for concern. Of six attackers, mean survivors fell from 6 to 1.5 and mean advance fell from 64.3 to 31.95 m. In the full run without damage, NORMAL progress fell 4.45 m while LIMITED and FULL gained 12.3 and 10.85 m.

We repeated the A/B command with `-k advance --scenario advance_normal_damage --repeat 6` (`ab1-7e81ef6acede`, 12 trials per build, all 16 metrics comparable). Mean survivors were 5.42 vs 5.50. Mean progress was 49.74 vs 53.30 m, with three repeat pairs gaining and three losing ground. Exposed samples averaged 22.8% vs 23.2%. The large survival drop did not repeat. Neither run establishes how often the new distance check affected a fight.

The maintainer authorised release. No human playtest of this hotfix was reported. In play, check for useful fire or observation from the retained position, delayed returns to a walking leader and response to new orders in larger squads. The original cycling observation remains open. [Bohemia’s commanding guide](https://community.bohemia.net/wiki/Arma_3%3A_Field_Manual_-_Commanding) and the tested server’s base configuration did not establish a fixed distance for the Away indicator.

### Package

`hemtt release --no-bin` produced the signed PBO. `hemtt utils verify` accepted its signature. The PBO matched the tested bytes and all nine ZIP payloads matched the release tree.

- Main PBO SHA-256 `25a651b3628ff93a8e9a84340a308f9836286425d7a158ffc052ea0b18edd42c`
- `bcombat-1.27.1.zip` SHA-256 `c6d53d0785fba8b7738ff85ed6318238de7185ec1051a22a7e66976ccbfb3861`
