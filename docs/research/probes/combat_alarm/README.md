# Combat alarm probes

Fixture for [How long Arma's combat alarm lasts](../../combat_alarm.md). The commands, the scene and the case names are in its [reproduction](../../combat_alarm.md#reproduction).

| File | What it does |
| --- | --- |
| [run.py](run.py) | Runs isolated missions on the test image, at most `-j` live servers, and collects `[ROW]` lines as CSV. `--mode excluded` (the default) leaves both sides out of bCombat. `--param` sets the duration probe's watch window in seconds. |
| [server.sqf](server.sqf) | The mission's entry: reads the parameters, applies the mode and runs one probe. |
| [common.sqf](common.sqf) | Squads, opponents, screens, synthetic rounds and the 0.25 s sampler of `[combatBehaviour group, combatBehaviour leader, behaviour leader]`. |
| [probe_semantics.sqf](probe_semantics.sqf) | Nine single cases: which read shows the alarm and which the order, and where each ends. |
| [probe_duration.sqf](probe_duration.sqf) | Nine identical squads per case: when the alarm rises and lapses, and the leader's knowledge over time. |
| [probe_near_miss.sqf](probe_near_miss.sqf) | Near misses from a hidden shooter who stands where the rounds come from, created or fired: whether the alarm is up at the first one and when it lapses. Its `pause` cases time bCombat's order with rounds a set time apart. |
| [alarms.py](alarms.py) | One table row per case from any number of `rows.csv`. |

The synthetic rounds are created and given a shooter with `setShotParents`, not fired. In `--mode normal` no squad got bCombat's COMBAT order from them: the leader's order read AWARE throughout. Where a hit raised Arma's alarm first, `bcombat_fnc_danger` has nothing to order. Why near misses did not trigger it in the duration probe was not checked. In the near-miss probe Arma's alarm was up first. Use the [benchmark](../../../../tools/test_harness/bcombat_test.VR/bench/bench_combat_order.sqf) for bCombat's own escalation.
