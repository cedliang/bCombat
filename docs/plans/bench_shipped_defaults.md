# Benchmarks run the settings players get

Tooling · 24 December 2026 · Base `d8aa46d` · Work `claude/bench_shipped_defaults`

## Decision and scope

The harness mission's settings file forces riflemen's suppressive bursts to 0.2 s. The shipped default is 1.5 s. One test needs the forced value. The benchmarks loaded the same file, so no benchmark on the stock mission measured the burst a player gets. The [reliability study](../research/benchmark_reliability.md#control-readings) noticed the value. No report or manifest showed it.

`run_tests.py ab` now runs the shipped defaults. `--force-setting NAME=VALUE` forces a bCombat setting for one run. Every server logs what differs from the defaults, and the report and the manifest carry it. Runs with different forced settings cannot be pooled or serve as each other's control.

Unchanged: every default in `addons/main/config.sqf`, every test and its assertions, the settings the suite runs with, and what each benchmark scene sets for itself.

## What a benchmark runs that a game does not

Measured with a log-only observer in stock benchmark missions at `d8aa46d`, then read in the code for the scenes not run ([probes](../research/probes/bench_settings/README.md)). CBA knows 97 settings there, 86 of them bCombat's.

| Source | Value in a benchmark | Shipped or usual | Who needs it | Reaches |
| --- | --- | --- | --- | --- |
| `cba_settings.sqf` | `bcombat_suppressive_fire_duration_infantry` 0.2, so `bcombat_suppressive_fire_duration` [0.2, 4] | 1.5, [1.5, 4] | `test_settings_init` alone. It proves that a forced setting arrives before the first soldier initialises | Every benchmark up to now |
| Scene code | `bcombat_degradation_distance` −1 | 1250 m from a player | No player is connected, so every soldier would count as far away | All scenes but five, see below |
| Scene code | `bcombat_danger_max_distance` −1 | 1250 m | Long scenes | 11 scenes |
| Scene code | `bcombat_allowed_sides` one side or both named | empty, which means every side | One side out of scope as a yardstick, or both on purpose | 7 scenes |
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

`bench_cover_launch`, `bench_cover_route`, `bench_formation`, `bench_stride` and `bench_waypoint` never touch the detail distance. With no player connected, `bcombat_fnc_is_in_detail_range` is false for every soldier in them (measured in all five). A soldier outside the detail distance skips the bCombat danger queue, incoming-fire reactions, Halt Cover, contact cover and initiative, and `danger.fsm` falls back to its stop to fire. Maintenance, formation renewal and tasks a scene starts itself run at any distance. A sixth, `bench_cover_waypoint`, sets it only in its two scenes with incoming fire. The other six scenes have no enemy.

This work leaves the five scenes as they are and measures what full detail changes in them, with `--force-setting bcombat_degradation_distance=-1`.

## Criteria, written before the runs

Both comparisons use one build (`d8aa46d`) on both sides of two `ab` runs. The runs start at the same moment with the same seed and differ in one forced setting. Each run is therefore its own same-build control. The unit is the mission: copy N of a side in one run against copy N of the same side in the other. `compare_settings.py` does the arithmetic.

A measure **moves** when the difference is at least 3 standard errors over all missions and has the same sign in both halves (base-side missions and head-side missions). Several hundred measures are compared, so the script also counts how many same-build comparisons pass 3 standard errors. A scene in which no more measures move than that rate predicts shows no effect. For such a scene the plan states what the run could have seen (2 standard errors), not that the effect is zero.

| Question | Runs | Expected | What would change our records |
| --- | --- | --- | --- |
| Burst 1.5 s against 0.2 s, large fight | 24v24 panel, ten mirrored pairs per run at cap 60 | More rounds per soldier. Standing shares unchanged, as in an earlier panel that changed the burst in the build | A standing share, ground gained or losses that move: every conclusion resting on that measure is listed as open |
| The same, small fights | `bench_contact`, `bench_fighting_from_cover`, six repeats per run | More rounds (`wShots`, `eShots`). Hits, suppression and time to first hit open | The same for conclusions resting on these two scenes |
| Detail distance 1250 against −1 | The five scenes, four repeats per run | No difference where nobody is an enemy (cover launch, cover route, formation). Possible difference in the two stride lanes with opponents and in the heard shot of the waypoint scene | A merged decision is named when a measure it was decided on moves, or when the path it changed never ran in the scene |

**A repeat, written after the first small fights and before the second.** In `vanilla_200m`, where the west runs bCombat and the east is outside its scope, the west hit less with the shipped burst: accuracy 23.0% against 18.1% (2.9 standard errors), 16.2 against 12.8 hits a soldier (2.8). That misses the bar and is the only pattern in the small fights that points one way. It gets a second pair of runs with sixteen repeats of `vanilla_200m` and `open_200m`. The burst counts as changing this scene if `wAcc` and `wHits` of `vanilla_200m` fall again by 2 standard errors or more in the new missions alone. Otherwise the first reading stands as noise.

**The large fight at cap 30, written while its missions were still running.** The same panel at the frame cap the recorded panels used most, under the same rule. It also gives the first same-build control on the new mission at that cap. A measure that moved at cap 60 counts as an effect of the burst only if it moves here too, in the same direction.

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

The expected rise in rounds did not come. A change of about 12% in the attackers' rounds would have shown. That earlier panel, which changed the burst in the build, gave −21 rounds of 1,368 with an error of 77 at cap 60, and −26 of 1,344 with 124 at cap 30. The reason is known from [a study on shipped lengths](../research/unseen_suppress.md): in these fights nine in ten rifle bursts are asked for at an enemy out of sight and fire nothing, and bursts are 1% of all rounds. The observer here counted about 90 requests a mission for 48 soldiers.

**The same at cap 30.** `ab1-7408d2f73d58` shipped, `ab1-dc0693339790` at 0.2 s, twenty missions each, no failures or script errors, full speed throughout. **None of 114 measures passed the bar**, and 3 of 228 same-build comparisons did. The four that passed at cap 60 did not repeat: `covUseSh` in the west scene is +1.2 with an error of 0.9 and −1.6 with 1.0 in the mirrored one, and the frame rate is the same in both arms.

| Measure | 0.2 s | 1.5 s | Difference | SE |
| --- | ---: | ---: | ---: | ---: |
| Rounds fired by the attackers | 954 | 946 | −8 | 48 |
| Rounds fired by the defenders | 410 | 374 | −36 | 37 |
| Sustained stops after 20 s, share | 0.484 | 0.474 | −0.010 | 0.011 |
| Sustained stops while fighting, 20 to 60 s | 0.549 | 0.516 | −0.032 | 0.016 |
| Mean hold in cover, s | 16.1 | 13.8 | −2.3 | 1.0 |
| Ground gained, m | 60.3 | 65.7 | +5.4 | 5.6 |
| Attackers alive at the end, share | 0.77 | 0.83 | +0.057 | 0.041 |
| Exposed and idle, share | 0.119 | 0.113 | −0.006 | 0.005 |

**Possible small effects, picked after seeing the figures.** With the two earlier panels that changed the burst in the build (`ab1-57163a556b35` at 60, `ab1-6ae815044a53` at 30) there are four, two at each cap. Weighted by their errors, the shipped burst comes out like this:

| Measure over all four panels | 1.5 s minus 0.2 s | SE | Same direction |
| --- | ---: | ---: | --- |
| Sustained stops, 20 to 90 s, share | −0.019 | 0.007 | 3 of 4 |
| Attackers alive at the end, share | +0.060 | 0.024 | 4 of 4 |
| Mean hold in cover, s | −1.2 | 0.5 | 3 of 4 |

None reaches 3 standard errors, and these are the three largest of 24 measures that partly go together. Chance would put about one beyond 2 errors, and five are. So a small effect of the burst on the level is possible and not shown. It would bear on the figure a scene reads, not on a comparison of two builds.

### Riflemen's burst, small fights

`ab1-57444835d240` shipped, `ab1-995e2a71f8de` at 0.2 s, twelve missions each. Two of 117 measures passed the bar, where the same-build rate (2 of 234) predicts one.

| Scene | 0.2 s → 1.5 s, difference in standard errors | Reading |
| --- | --- | --- |
| `open_200m`, bCombat on both sides | West's shots 19.4 → 17.4 (−1.1), hits 16.3 → 14.3 (−1.2), east's shots 12.8 → 11.6 (−0.7) | No difference. More rounds were expected and did not come |
| `vanilla_200m`, the west against soldiers outside bCombat's scope | West's accuracy 23.0 → 18.1% (−2.9), hits 16.2 → 12.8 (−2.8), survivors 3.4 → 2.8 of 4 (−1.8) | Below the bar, one direction. Repeated below |
| `duel_120m` | East's suppression 35 → 18 (−3.1) and at his first shot 28 → 8 (−3.6) | Passed the bar on the 5 of 12 mission pairs with a value. No duellist asked for a burst in six observed duels, so the setting has no way to act there. Read as chance |
| `hold_geometry` | None of its measures reaches 2 | No soldier asked for a burst in 14 observed lanes |
| `approach_and_recover` | None reaches 2 | 4 requests in 8 observed trials |

In the team scenes a soldier asked for a burst about once in four 45 s meetings. That is why a sevenfold change of the setting is so hard to see.

**The repeat found nothing.** `ab1-59dd4d6ce363` shipped, `ab1-687ab545a954` at 0.2 s, 32 missions each. In `vanilla_200m` the west's accuracy went from 20.3 to 19.2% (−0.7 standard errors) and its hits from 13.6 to 12.9 (−0.8), survivors 3.0 to 2.9 (−0.6). The criterion asked for −2 on accuracy and hits, so the first reading stands as noise. None of the 40 measures of the two scenes passed the bar. A drop of about 3 points in accuracy or 1.7 hits would have shown.

**A caution about `vanilla_200m`.** Four of the 80 same-build comparisons in the repeat passed 3 standard errors, all in this scene, on the shipped arm, and on measures that go together. The head side's eastern soldiers hit 8.4 times against 4.6 (4.9 standard errors by pairs, 4.0 without pairing), with one and the same build on both sides. The 0.2 s run beside it had −0.9 hits, the first two runs +2.1 and +1.9. The two servers of a pair started within a millisecond of each other and booted in the same time, so launch order is an unlikely cause. Chance is the best reading. One run of this scene is not proof of a difference, even at 4 standard errors.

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

`ab1-daa02bbfe10f` ran the default detail distance, `ab1-3ab3b33e89e4` −1, eight missions each.

- **Cover launch, cover route, formation, waypoint: no difference.** Every yes-or-no measure is identical in all eight mission pairs: a late order wins 100% of the time, the leader holds, resumes and takes the edited waypoint, two members go to look and the leader never does. The launch passed the bar with 15 ms less delay and 0.23 m more travel. That is half a frame, the same-build pairs of the scene moved as much, and three measures of 69 is what same-build pairs give (5 of 138). In the waypoint scene with a sound the leader's 64.0 and 64.8 m could have hidden a difference of about 6 m.
- **`bench_stride`, the yellow contact lane: a large difference.** The other three lanes: none beyond chance.

| Yellow contact lane, one squad per mission | Far away (default) | Full detail | Difference in SE |
| --- | ---: | ---: | ---: |
| Mean gain north before the turn, m | 41.8 | 22.8 | −5.7, lower in 8 of 8 |
| Slowest man's gain, m | 28.4 | 11.8 | −5.0, 8 of 8 |
| Mean longest stride, m | 16.2 | 10.3 | −4.7, 7 of 8 |
| Samples in which the leader stood | 60.6 | 49.8 | −7.0, 8 of 8 |
| Gain after the opponents are gone, m | 25.5 | 17.1 | −3.0, 7 of 8 |
| Gain east after the turn, m | 22.6 | 28.8 | +3.0, 6 of 8 |
| Shots | 155 | 147 | −1.3 |

In full detail the squad returns fire and goes prone, and gets up less for half a minute after, so it covers half the ground ([traced later](../research/far_away_decisions.md#the-lost-ground-in-the-stride-lane)). Averaged over the four lanes, as the report prints it, the same change is 48.0 to 43.7 m and stays under the bar. Read this scene by lane.

### What recorded conclusions rest on

**The burst.** Every recorded comparison ran 0.2 s on both arms. A difference between two builds therefore does not depend on it, unless the change was to the bursts themselves. The two closed [covering-fire prototypes](../research/closed_contact_prototypes.md#covering-fire-from-individual-decisions) are the nearest case. Their covering burst lasts as long as the squadmate's run and not as long as the setting (read in code), so their result does not hang on it. The studies of [fire at an unseen enemy](../research/unseen_fire.md) and of [the unseen burst](../research/unseen_suppress.md) already ran shipped lengths. What could shift is the level a scene reads, and in the 24 against 24 fights no level passed the bar at both caps: standing, holds, ground gained, losses and rounds. The conclusions that rest on them stand ([larger fights](../research/larger_fights_baseline.md), [harness speed](../research/harness_speed.md), [skill baseline](skill_baseline.md), [teamfight benchmarks](teamfight_benchmarks.md)). The one small-fight level that looked lower, bCombat's shooting in `vanilla_200m`, did not repeat. The east there is [not quite Arma's own soldier](../research/true_arma_arms.md): the fallback still stops him to fire. That holds in both arms here. The same study ran the second ambush with both bursts, and its figures did not move with the burst either.

**The five scenes.**

| Decision | Recorded in | What it took from the scene | Could full detail change it? |
| --- | --- | --- | --- |
| Long strides | [plan](long_strides.md), [study](../research/combat_strides.md) | Nothing. Its evidence is the town and march probe, which switches the detail distance off itself. Its contact figures come from there too | No |
| Formation renewal behind a pausing leader, merged in `8b239cc` | [movement fluidity](movement_fluidity.md#paired-trial) | Everything in its paired trial | The quiet lanes stand. **The two contact rows describe far-away soldiers**, and the plan says the tactical choices were on ordinary defaults. It already calls contact mixed. Long strides replaced the renewal in the default build, so little hangs on it |
| Voluntary positioning, merged in `8b239cc` | [synthesis](voluntary_positioning_synthesis.md), [comparison](voluntary_positioning_kestrel.md) | A control that squads keep moving | **The control could not fail.** Voluntary moves need detail range, so none can run in this scene. The cost to a travelling squad in contact is unmeasured |
| Movement and successive cover combined | [playtest checks](fluidity_cover_playtest.md#paired-sanity-checks) | Four soldiers advancing, progress after the edit | The quiet half stands. The same holds for the contact half |
| Steady travel | [plan](steady_travel.md) | One sentence: travel after the waypoint edit is level, 28.4 m on both in 80 trials | **That check could not show a cost in contact**, because no soldier starts a walk to cover in the scene. The decision rests on `bench_steady_travel`, `bench_hop` and `bench_advance`, which run in full detail |
| Launch integrity and late orders | [plan](cover_launch_integrity.md) | All of `bench_cover_launch` and `bench_cover_route` | No. The same code runs in both modes, with the same results |
| A sound at the moment of a new waypoint | [follow-up](perceived_evidence.md#waypoint-activation-follow-up) | Who goes to look, the leader's way | No. The choice is identical in both modes, the travel level within about 6 m |
| Following and turning in COMBAT, v1.26 | [formation](perceived_evidence.md) | `bench_formation` | No |

Unmerged work: the quiet-lane result of `claude/alarm_strides` stands. Its gains on the contact lanes of `bench_stride`, if they are used, are far-away gains.

A fix on `claude/fallback_scope` narrows who gets the fallback's stop to fire. It keeps the stop for a soldier who is in scope and beyond the detail distance, so it does not change these five scenes.

## Handoff

**State.** Built and tested on `claude/bench_shipped_defaults`, merged in `a6926fa`. Tier 1 and the self-test, analyzer and teamfight tool tests pass. The full suite passes 95 of 95 under both plans on the branch merged with master (`3a611d6`), no script errors and `test_hc_locality` passed: 478 s with `--hc -j 4`, 504 s with `--fixed-shards` added. Tools and addon are unchanged since, apart from two guide files. The suite still runs with 0.2 s.

**When it merges**

- Every control made with an earlier mission is void for new panels, the one of 24 December (`ab1-df6797743508`, `ab1-88598576db22`) included. The shipped arms of the 24 against 24 comparison can serve as the new controls: `ab1-4cc8e21933ed` at cap 60 and `ab1-7408d2f73d58` at cap 30, build `d8aa46d` on both sides, mission `1117841425645a84`. That holds as long as no other mission change and no addon change merges first. Switching the five scenes below is such a mission change: it would cost these two controls, about 15 minutes each to run again.
- A branch keeps running 0.2 s until it takes master in. Its earlier runs cannot be pooled with later ones.

**For the maintainer: should the five scenes run in full detail?** Recommended: yes, all five, as part of the merge, one line in each scene. Three of them give the same results either way. `bench_stride` in contact would then show what a player sees nearby, and its yellow lane reads about half the ground it used to. The mission digest changes with this merge anyway, so the old series ends whatever is chosen. Far-away behaviour deserves a scene of its own if it is to be measured. The scenes are unchanged here. Until the choice is made, `--force-setting bcombat_degradation_distance=-1` runs them in full detail.

**Open**

- ~~The cost of voluntary positioning and of steady travel to a squad travelling in contact, in full detail.~~ Measured since, [with the other decisions that rest on `bench_stride`](../research/far_away_decisions.md).
- The settings of a real server's difficulty and a connected player's view distance are not reproduced by any benchmark.
- Settings are recorded on the server alone. No benchmark uses a Headless Client today.

**Next action** — Decide on the five scenes, then review and merge. Merging first also works, but then the mission digest changes twice.
