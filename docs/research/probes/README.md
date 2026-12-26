# Isolated research missions

These probes use the [release harness](../../../tools/run_tests.py), its admission controller, mission PBO packer, test helpers, RPT verdicts and disposable dedicated servers. No registration in the normal suite. Use the [pinned v1.25 replay checkout](../engine_builds/replay.md#pin-the-replay-checkout) for the original engine studies. The runtime in master has advanced. See each [report](../README.md) for conditions and interpretation.

## Comparing engine versions

The [build index](../engine_builds/README.md) records which engine each study tested. In the [versioned replay setup](../engine_builds/replay.md), pass `--volume NAME` to the research runner and export `BCOMBAT_RESEARCH_ENGINE` for the runner and readers. Defaults are `bcombat_arma3_test` and `2.22.154089`. A build selector checks the expected version against logs. It never installs or switches binaries. Use `records.py --check-engine LOG ...` to validate headers and list diagnostics. Inspect the topic reader and controls separately. The original research branch predates these options.

## Choose a fixture

Use the linked instructions for the case, observation window, passes and rejection rules. The general runner defaults only suit some cases. Run the readers with Python assertions enabled.

| Topic or entry point | Evidence and reproduction |
| --- | --- |
| `knowledge` | [Personal sight, group reports and memory](../engine_knowledge.md#controls-and-reproduction) |
| `movement` | [Orders, arrival and replacement](../movement_semantics.md#reproduction) |
| `events` | [Multiplayer delivery](../event_delivery.md#reproduction). Each event family has its own controls and reader. |
| `unstuck` | [Recovery at actual maintenance ticks](../unstuck_ablation.md#reproduction) |
| `aa`, `suite` | [Benchmark pairs and isolated test repetitions](../benchmark_reliability.md#reproduction) |
| `performance` | [Comparison and dispatch costs](../performance_profile.md#reproduction). Use [pacing.py](performance/pacing.py) for the separate [frame interval study](../performance_profile.md#what-does-a-frame-reading-time). |
| `formation`, `formation_slots` | [Group travel and independent slot interventions](../native_formation.md#reproduction). Keep the two log sets separate. |
| `formation_plan`, `formation_audit`, `formation_order` | [Frame measurements](../native_formation.md#every-frame-check), [recovery call sites](../native_formation.md#temporary-leaders) and [native command controls](../native_formation.md#is-the-command-itself-sufficient). Each has a separate reader. |
| [utility/compare.py](utility/compare.py) | [Offline decision comparison](../utility_ai_literature.md#reproducible-comparison). No game process. |

The [current gameplay investigations](../README.md#current-gameplay-investigations) use separate entry points and gameplay revisions. Follow the pinned instructions for the experiment you want to replay.

- [Maintenance decisions](maintenance_decisions/README.md), [cover movement under fire](cover_freeze/README.md) and [reachable cover](reachable_cover/README.md)
- [Cover return](cover_return/README.md), [reactive cover and edited orders](cover_policy/README.md) and [participation from cover](cover_participation/README.md)
- [Direct runs of a follower whose leader runs to cover](leader_rule/README.md): the change of plan against real orders, pair trials and an ambush
- [Movement authority](movement_authority/README.md), its [owner-side player and Zeus recorder](movement_authority/manual.md) and [uninterrupted ATTACK travel](attack_launch/README.md)
- [Animation queues](animation_queue/README.md), [formation paths](formation_path/README.md) and [cover path handover](cover_path_handover/README.md)
- [Movement execution under fire](movement_execution/README.md)
- [Simulation speed, frame rate and an idle Headless Client](time_acceleration/README.md)
- [Harness speed: frame cap, shard plan and launch pacing](harness_speed/HANDOFF.md)
- [How long Arma's combat alarm lasts](combat_alarm/README.md)
- [Cover departures](cover_departures/README.md), [stance at release](cover_departures/exit/README.md), [native group turns](group_turn/README.md) and [recognising a productive position](position_value/README.md)
- [Same-batch competing contact opportunities](contact_opportunities/README.md)
- [Squad movement in towns](town_fluidity/README.md) on Altis streets, with its own launcher
- [Ground ahead of a stopped follower](../follower_bound.md#reproduction): a log-only trace for the 24v24 teamfight scenes, with its readers
- [Full-suite reliability](suite_reliability/README.md): engine probes, archive reader and shard replay
- [When Arma looks again](sight_retest/README.md): the clock behind a soldier's sight beyond 50 m
- [Two arms within one fight](corner_routine/README.md) for the corner routine
- [A target he has not seen himself](report_target/README.md): whether `doTarget` makes a soldier fire at an enemy only his squad has seen
- [Who ends the stride of a soldier who is taken twice](brake_release/README.md): claimed in mid-run, then attached or under a remote-control module, and let go
- [Orders carried out late](order_delay/README.md): an order to a firing soldier, and a walk that does not start
- [Finished orders and the fire pause](finished_order/README.md): in 24 against 24, how often an order already carried out costs a soldier in cover his pause to fire
- [Runs to cover that are called off](called_off/README.md): readers for logs already held, no game process
- [How a soldier's skill reads back](skill_readback/README.md) after a write, on the server and a client
- [Firing range](skill_hit_curve/README.md): hits and spotting by sub-skill, difficulty and the engine's own suppression, and every round of the fire-effect lanes, with its own launchers
- [What ends a fire order](fire_order_release/README.md): `doFire` against `doTarget` under hold fire, ways to take an order back, and fire delivered in whole fights
- [Arms that are truly Arma's](true_arma_arms/README.md): benchmark scenes on several builds, with bCombat off and without mods, at the same moment, one fresh mission a scene
- [Who reaches the danger FSM's fallback](danger_fallback/README.md): captives, fleeing soldiers, passengers and others, and whether a soldier under remote control runs the danger FSM
- [Two copies of one build](pair_symmetry/README.md): a reader for every finished fight that asks whether base and head, or first and second, lean
- [Used ground](used_ground/README.md): soldiers walking over ground where an earlier scene ended in different ways, and benchmark scenes chained against fresh
- [What a soldier keeps when he changes machine](locality_audit/README.md): orders, locks, stance, watch and the danger FSM, on both machines
- [Firing range](skill_hit_curve/README.md): hits and spotting by sub-skill, difficulty and the engine's own suppression, with its own launcher
- [One feature on and off, in full detail](far_away_decisions/README.md): one build, a feature switched off per arm, all arms at the same moment, with a half-second trace of what each soldier does
- [Fire at an enemy out of sight](unseen_fire/README.md): what makes a soldier fire at a remembered place, how to end it, and readers for the covering-fire panels and whole fights
- [Late pose after a claim](framework_compatibility/README.md), for the framework guards
- [Paths for the developer overlay](overlay_paths/README.md): which moves raise `PathCalculated` on the soldier, and how closely he keeps to the plan
- [Frame rate and clocks](clock_margins/README.md): long frames, the two cover timers and the route planner's answers, for the ordinary test runner
- [Maintenance sweep and route answers](sweep_and_routes/README.md): the length of a sweep and what waits for it, lost planner answers, orders under a dead leader, and the turn before a hop
- [The first seconds of contact](../first_contact.md#how-the-review-measured-it): `arms/run.py` fights the same ambush with one arm per squad side by side (no mod, mod off, left out, bCombat, bCombat with one thing taken out) at the shipped settings, with three readers. [Trace reader](../first_contact.md#reproduce-the-study) for `bench_first_contact`, and a per-scene server-load reader from its sampler

## Reproduction

Start in the checkout root. Use the existing image and seeded volume described by the [testing skill](../../../.agents/skills/bcombat-testing/SKILL.md). Run `hemtt check`, `hemtt build --no-bin` and `python3 tools/run_tests.py self-test` once on a clean checkout. Build the working tree again before `suite` if its build could be stale. Check for host contention before timing anything.

```sh
python3 docs/research/probes/run.py --help
python3 docs/research/probes/run.py knowledge --mode native --case sight --window 12 --log /tmp/sight.rpt
python3 docs/research/probes/records.py /tmp/sight.rpt
python3 docs/research/probes/knowledge/summarize.py /tmp/sight.rpt
```

The [runner](run.py) checks for runtime and harness drift against `527e4d9`. Every invocation uses one worker, no pulls, container loopback and a read-only game mount. The only subprocess adaptation is local to the runner. A probe uses a fresh mission PBO with in-memory overrides. The mod build comes from the harness's commit cache. Profiles and the probe PBO disappear with the run. Logs are written under `.hemttout/test/research` unless `--log` names a new file. Keep RPTs and generated CSVs outside Git. The first line of a probe log gives the params, Git refs and SHA-256 of injected files including parameters. Compare overlay hashes with identical arguments.

| Arm | Configuration |
| --- | --- |
| `native` | Empty mod list, no CBA, no bCombat. |
| `excluded` | CBA and v1.25 loaded. Server sets `bcombat_allowed_sides = [civilian]` before creating west or east actors. Danger FSM override still installed. |
| `noReveal` | CBA and v1.25 loaded. Server sets only `bcombat_allow_reveal = false`. |
| `detail` | CBA and v1.25 loaded. Server sets only `bcombat_degradation_distance = -1` to exercise full-detail paths in the absence of human players. |
| `normal` | CBA and v1.25 loaded. No general setting overrides. See each scene for local controls. |

[Server bootstrap](server.sqf) checks actual addon presence, FSM and initialization, strips the default test-only settings override and snapshot handler in all probe arms, records settings, then calls the topic's `probe.sqf`. A successful fixture must return `true`, log a completion verdict and pass the harness parser. Check the `[BCR CONFIG]` header for build and FSM. Structured rows use `[BCR]`. [records.py](records.py) rejects failed and incomplete missions before analysis. Report invalid or rejected missions separately. A passing fixture verifies its controls, without establishing a particular research outcome.

Run `records.py LOG [LOG ...]` to list distinct build headers and common diagnostic strings with counts, including stock startup messages. This command is for manual review in addition to the verdict and topic reader. It skips structured test and research payloads. Keep unexpected warnings out of the accepted set even when the harness passes. See [the host calibration](../event_delivery.md#host-change-after-the-command-experiments) for the startup background observed here.

The stock VR mission may start an extra non-player soldier next to the HC slot. `call BCR_clearStock` at the start of an opt-in scene logs the roster, refuses an unexpected actor, clears only those local fixture soldiers and checks that the scene is empty. See [the event study](../event_delivery.md) for an example of unrelated traffic. In `events`, the `relocated` and `effectNaturalRelocated` comparisons move the HC slot only in the generated mission.

For a stock filtered check use `suite -k FILTER`. For a stock benchmark use `aa -k FILTER --scenario SCENARIO`. These two modes retain the normal mission settings, registry, verdicts and log format. Both sides of A/A are pinned to `527e4d9`. Use `--hc` and include `hc_locality` in a stock check when validating the headless connection. A probe with an HC has its own connection controls and does not run that stock assertion. The test suite and a research result answer different questions.

Fresh processes allow comparison across addon lists, initial knowledge, mission starts and HC ownership. A warm worker retains startup configuration and uses a different script loader. Avoid sharing that state across these controls.

For serial same-build comparisons, `--ledger /tmp/unused-name.jsonl` records one line of worker metadata per process. The [reliability study](../benchmark_reliability.md) explains the checks, supplementary `aa --case audit` and `aa --case auditDefault` overlays and analysis. Ordinary `aa` keeps the stock benchmark. For a separate movement trace use `suite -k test_attack_cover --case leg`. The optional observers apply to disposable mission copies only and leave all stock assertions in place.
