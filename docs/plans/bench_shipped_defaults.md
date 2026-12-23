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

**A repeat, written after the first small fights and before the second.** In `vanilla_200m`, where the west runs bCombat and the east plain Arma, the west hit less with the shipped burst: accuracy 23.0% against 18.1% (2.9 standard errors), 16.2 against 12.8 hits a soldier (2.8). That misses the bar and is the only pattern in the small fights that points one way. It gets a second pair of runs with sixteen repeats of `vanilla_200m` and `open_200m` under a new seedless order. The burst counts as changing this scene if `wAcc` and `wHits` of `vanilla_200m` fall again by 2 standard errors or more in the new missions alone. Otherwise the first reading stands as noise.

One more pair of runs with a log-only observer counts which paths the soldiers of the five scenes enter in each mode. Those runs decide nothing about the measures.

## Results

### Riflemen's burst, 24 against 24

`ab1-4cc8e21933ed` ran the shipped 1.5 s, `ab1-7b0de8decd3c` the forced 0.2 s, side by side at cap 60. Twenty missions each, no failures or script errors, simulation speed never below 0.91 of real time. **No behaviour measure can be told apart.**

| Measure | 0.2 s | 1.5 s | Difference | SE |
| --- | ---: | ---: | ---: | ---: |
| Rounds fired by the attackers | 929 | 983 | +55 | 57 |
| Rounds fired by the defenders | 345 | 351 | +5 | 37 |
| Sustained stops after 20 s, share | 0.457 | 0.463 | +0.006 | 0.014 |
| Sustained stops while fighting, 20 to 60 s | 0.512 | 0.524 | +0.012 | 0.017 |
| Mean hold in cover, s | 14.8 | 13.8 | −1.0 | 0.8 |
| Ground gained, m | 68.7 | 70.4 | +1.7 | 5.6 |
| Attackers alive at the end, share | 0.82 | 0.87 | +0.055 | 0.037 |
| Exposed and idle, share | 0.114 | 0.120 | +0.007 | 0.008 |

Four of 114 measures passed the bar, where the same-build rate (2 of 228) predicts one. Three are the frame rate and frame times of the scene attacked from the west: 59 against 61 frames a second. The burst is an unlikely cause. In an earlier panel at cap 60, where both bursts ran as pairs inside one run, the frame rate was the same (60.9 and 61.1). The fourth is `covUseSh`, 10.9 against 13.2 in the west scene. The mirrored scene shows +0.8 with an error of 1.7, and the earlier panel had opposite signs in the two scenes.

The expected rise in rounds did not come. A change of about 12% in the attackers' rounds would have shown. That earlier panel, which changed the burst in the build, gave −21 rounds of 1,368 with an error of 77 at cap 60, and −26 of 1,344 with 124 at cap 30. The observer counted about 90 burst requests a mission for 48 soldiers, machine-gunners included and refused ones too. The engine's own fire makes up the rest.

### Riflemen's burst, small fights

PENDING_SMALL

### The five scenes in far-away mode

Calls a scene's soldiers made, with the detail distance at its default and at −1, summed over two servers (`ab1-2ad7bf53a5d8`, `ab1-9243eaa640d1`).

| Scene | What it measures and what starts it | Runs at any distance | Only within detail range |
| --- | --- | --- | --- |
| `bench_cover_launch` | Whether a walk to cover starts, how far it gets and whether a late order wins. The scene asks for the walk itself | The whole launch, hop and native fallback. 24 walks in each mode | Nothing asked for it. No enemy, no danger event in either mode |
| `bench_cover_route` | Hold, release and return to an edited waypoint. The scene gives the leader the cover task | Task, hold, release, maintenance. 32 task steps and 1,152 maintenance checks in each mode | Nothing asked for it |
| `bench_formation` | Travel of a squad in COMBAT and a waypoint edit | Engine formation, maintenance, long strides. 1,728 checks in each mode | Nothing asked for it |
| `bench_stride`, two quiet lanes | The same, and stops | The same | Nothing asked for it |
| `bench_stride`, two lanes with opponents | Travel during and after a contact, shots | Maintenance and formation renewal. **The fallback stopped 23 soldiers 28 times to fire. 604 rounds passed without a reaction** | At −1: 848 passes of the danger queue, 489 reactions to incoming fire with a cover choice, 136 cover searches, 403 shots heard, 83 halt checks, 18 bursts and 153 tasks. **None of it ran at the default** |
| `bench_waypoint`, silent | Travel to a new waypoint | Everything it needs | Nothing asked for it |
| `bench_waypoint`, with a sound | Who goes to look, the leader's way to the waypoint after 40 s | The scene calls the hearing function itself, so the choice of scouts runs: 4 calls in each mode | What follows when a scout meets the man. At the default 7 fallback stops. At −1, 36 passes of the danger queue, 43 reactions to fire and 6 tasks |

So in three scenes and in the quiet lanes the mode makes no difference to what runs. In the contact lanes the default measures the engine's fight plus a stop to fire, not bCombat's.

PENDING_FAR

### What recorded conclusions rest on

PENDING_REST

## Handoff

PENDING_HANDOFF
