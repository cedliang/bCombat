# Benchmarks run the settings players get

Tooling · 24 December 2026 · Base `d8aa46d` · Work `claude/bench_shipped_defaults`

## Decision and scope

The harness mission's settings file forces riflemen's suppressive bursts to 0.2 s. The shipped default is 1.5 s. One test needs the forced value. The benchmarks loaded the same file, so no benchmark has ever measured the burst a player gets. The [reliability study](../research/benchmark_reliability.md#control-readings) noticed the value. No report or manifest showed it.

`run_tests.py ab` now runs the shipped defaults. `--force-setting NAME=VALUE` forces a bCombat setting for one run. Every server logs what differs from the defaults, and the report and the manifest carry it. Runs with different forced settings cannot be pooled or serve as each other's control.

Unchanged: every default in `addons/main/config.sqf`, every test and its assertions, the settings the suite runs with, and what each benchmark scene sets for itself.

## What a benchmark runs that a game does not

Measured with a log-only observer in stock benchmark missions at `d8aa46d`, then read in the code for the scenes not run ([probes](../research/probes/bench_settings/README.md)). CBA knows 97 settings there, 86 of them bCombat's.

| Source | Value in a benchmark | Shipped or usual | Who needs it | Reaches |
| --- | --- | --- | --- | --- |
| `cba_settings.sqf` | `bcombat_suppressive_fire_duration_infantry` 0.2, so `bcombat_suppressive_fire_duration` [0.2, 4] | 1.5, [1.5, 4] | `test_settings_init` alone. It proves that a forced setting arrives before the first soldier initialises | Every benchmark up to now |
| Scene code | `bcombat_degradation_distance` −1 | 1250 m from a player | No player is connected, so every soldier would count as far away | All scenes but five, see below |
| Scene code | `bcombat_danger_max_distance` −1 | 1250 m | Long scenes | 11 scenes |
| Scene code | `bcombat_allowed_sides` one side or both named | empty, which means every side | One side vanilla as a yardstick, or both on purpose | 7 scenes |
| Scene code | Halt Cover, initiative, smoke, contact cover, direct hops or lean switched | shipped values | Isolating one behaviour | By scene. The report now lists them |
| `server.cfg` | Difficulty Regular, 8 slots, no BattlEye | Regular is the game's own default. What public servers run is *verify* | | Every run. Skill 0.50 gives a final aiming accuracy of 0.46 |
| Launch | Dedicated server, no player, idle cap 30 fps, `-limitFPS=1000` | A connected client lifts the cap to about 48 | | Every run. Recorded since the frame options |
| `mission.sqm`, world | VR, noon, clear, no wind, view distance 1600 m, objects 800 m | Terrain, weather and view distance vary | Reproducible scenes | Every run |

No other setting differed before the first scenario. The file dates from `4166325`, three days before the first benchmark (`256d551`).

Three places read the burst: the reaction burst, `bcombat_fnc_suppress` without a duration, and the fire task.

## Change

| Part | What it does |
| --- | --- |
| `ab` | Writes the frozen mission copy's `cba_settings.sqf`: empty, or one `force` line per `--force-setting`. With an empty file CBA leaves every default. The checked-in file stays as it is for the suite |
| `initServer.sqf` | Logs the shipped defaults once when a benchmark is selected, what differs at boot in every run, and what differs in each scenario whenever that changes |
| `ab` report and manifest | `forced_settings`, what each scenario ran with on each build, and defaults that differ between the two builds |
| Run problems | A setting off its default at boot that the run did not force, a forced one that did not arrive, a scenario without a record. The analyzer leaves such a run out |
| `analyze_benchmarks.py`, `teamfight_analysis.py` | Refuse to compare or pool runs with different forced settings. A manifest from before this change counts as 0.2 s, which is what it ran |

A forced setting holds for the whole mission, but a scene that writes the variable itself still wins. The scenario record shows which value applied.

Two alternatives were dropped. Moving the forced value out of the suite's file would have changed what `test_settings_init` can assert. A named switch between "suite" and "shipped" settings could not express the second question below, whether the far-away scenes give the same results in full detail.

**The mission digest changes for every benchmark.** Reports and controls made before this change cannot be combined with later ones. Every same-build control has to be run again at each frame cap in use.

## Five scenes run in far-away mode

`bench_cover_launch`, `bench_cover_route`, `bench_formation`, `bench_stride` and `bench_waypoint` never touch the detail distance. With no player connected, `bcombat_fnc_is_in_detail_range` is false for every soldier in them (measured in all five). A soldier outside the detail distance skips the bCombat danger queue, incoming-fire reactions, Halt Cover, contact cover and initiative, and `danger.fsm` falls back to its stop to fire. Maintenance, formation renewal and tasks a scene starts itself run at any distance.

This work leaves the five scenes as they are and measures what full detail changes in them, with `--force-setting bcombat_degradation_distance=-1`.

## Criteria, written before the runs

Both comparisons use one build (`d8aa46d`) on both sides of two `ab` runs. The runs start at the same moment with the same seed and differ in one forced setting. Each run is therefore its own same-build control. The unit is the mission: copy N of a side in one run against copy N of the same side in the other. `compare_settings.py` does the arithmetic.

A measure **moves** when the difference is at least 3 standard errors over all missions and has the same sign in both halves (base-side missions and head-side missions). Several hundred measures are compared, so the script also counts how many same-build comparisons pass 3 standard errors. A scene in which no more measures move than that rate predicts shows no effect. For such a scene the plan states what the run could have seen (2 standard errors), not that the effect is zero.

| Question | Runs | Expected | What would change our records |
| --- | --- | --- | --- |
| Burst 1.5 s against 0.2 s, large fight | 24v24 panel, ten mirrored pairs per run at cap 60 | More rounds per soldier. Standing shares unchanged, as in an earlier panel that changed the burst in the build | A standing share, ground gained or losses that move: every conclusion resting on that measure is listed as open |
| The same, small fights | `bench_contact`, `bench_fighting_from_cover`, six repeats per run | More rounds (`wShots`, `eShots`). Hits, suppression and time to first hit open | The same for conclusions resting on these two scenes |
| Detail distance 1250 against −1 | The five scenes, four repeats per run | No difference where nobody is an enemy (cover launch, cover route, formation). Possible difference in the two stride lanes with opponents and in the heard shot of the waypoint scene | A merged decision is named when a measure it was decided on moves, or when the path it changed never ran in the scene |

One more pair of runs with a log-only observer counts which paths the soldiers of the five scenes enter in each mode. Those runs decide nothing about the measures.

## Results

Not yet run.
