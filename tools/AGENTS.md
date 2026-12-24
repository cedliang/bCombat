# AGENTS.md — `tools/` (test harness)

The full procedure lives in [`.agents/skills/bcombat-testing/SKILL.md`](../.agents/skills/bcombat-testing/SKILL.md). Load it before running or writing tests. This file lists the rules that are easy to get wrong.

## Running

- **Tier 1**: `hemtt check`, then `hemtt build --no-bin`.
- **Tier 2**: `python3 tools/run_tests.py self-test` (offline).
- **Tier 3**: `python3 tools/run_tests.py --hc -j auto`. For focused SQF iteration use `--pool -k <substr>`. Use `--no-build -k <substr>` only if the built PBO is current.
- A green run needs all of these:
  - `SUITE_DONE`
  - `failed == 0`
  - with `--hc`, `test_hc_locality` **passed**, not skipped
  - **zero** RPT script errors or warnings anywhere

  A passing assertion with an RPT error elsewhere is a failure.
- Tier 3 needs the seeded Docker volume `bcombat_arma3_test`. If it is missing, tell the user to run `python3 tools/run_tests.py seed`, which needs their Steam login. Never ask for, store or log credentials.
- Use `--save-log` and `--verbose` to diagnose. Quote the relevant RPT lines when reporting a failure.
- **Frame rate is a property of the run.** A server without a client runs at 30 fps, the engine's idle cap. The shard with the Headless Client runs uncapped, near 950 fps on this host. A live dedicated server runs at about 50 to 70. Three options for `run` and `ab` change this, each off by default: `--idle-fps N` writes `idleFPSLimit = N;` (5 to 60) into a generated copy of `server.cfg`, `--limit-fps N` passes `-limitFPS=N` to the server and the client, and `--step-trace` injects an observer that reports each test's server step times as `STEPS` lines. The summary, `history.jsonl` and the A/B manifest and report record the request and the achieved rate and step tail. `analyze_benchmarks.py` refuses to pool runs or use one as noise when their frame settings differ. What the caps change is in [harness speed](../docs/research/harness_speed.md).
- **A written shard plan.** `--fixed-shards` runs [`test_harness/shard_plan.json`](test_harness/shard_plan.json) instead of the partition from the timing cache: the same tests share a mission in the same order on every host and run, and the Headless Client tests are spread over three server and client pairs. `-j` then sets only how many shards run at once, so runs at different `-j` stay comparable. Each client shard must show its client connected, and no HC test may skip there. After registering a test, add its weight to `DEFAULT_TEST_WEIGHTS` and run `python3 tools/run_tests.py shard-plan --write`. The self-test fails until the plan lists every registered test.
- **Was a run starved?** Judge it by `fps` and `ratiomin` of each test's `PERF` line, then by `maxms`, the longest frame of the test in milliseconds, and `maxat`, the second of the test it ended. `maxms`, `maxat` and `fpsmin` leave out a test's first second. `fpsmin` is the engine's own minimum over its last 16 frames, read every half second, so it can miss a long frame. In records without `maxms` the first second still counts, and an `fpsmin` near 4 is the frame that loaded the mission.
- **Reading a failure.** The summary's *Conditions of failed tests* gives each failed test's server frame rate, simulated against real time, the load on the container and host, the settings it left changed and the earlier tests of its mission that used the same ground. It also says when soldiers stood stuck in the pose for dragging a wounded man: the whole mission broke, so rerun it. The RPT cuts a line at about 1 kB, so each failure is also logged in full as numbered `DETAIL` lines. Every run appends one line per test to `.hemttout/test/history.jsonl`. `python3 tools/suite_history.py -k <test>` compares its failing and passing runs, `--runs` lists runs and `--ground` maps the ground each test used. How to judge a full run is in [suite reliability](../docs/research/suite_reliability.md#judging-a-full-run).

## Writing tests (`tools/test_harness/bcombat_test.VR/tests/`)

- One file per feature, `test_<feature>.sqf`, registered in the `_tests` list in `initServer.sqf`, and placed in the shard plan with `run_tests.py shard-plan --write`. HC-aware tests must also follow the sharding rules in the skill.
- Keep each file under about a minute of in-mission time. Shards run in parallel, so the longest single test sets the suite's wall clock. Split a longer feature by topic into `test_<feature>_<topic>.sqf` files that load a shared `<feature>_helpers.sqf` (see `test_ownership`, `test_ownership_rules`, `test_ownership_fight`), and add each new file to `DEFAULT_TEST_WEIGHTS` in `run_tests.py`.
- Use the helpers in `tests/helpers.sqf` (`BCT_assert*`, `BCT_waitUntil`, `BCT_spawnUnit`, `BCT_waitUnitInit`, `BCT_cleanup`).
- **Isolation**: each test gets its own VR ground, restores every `bcombat_*` global or setting it changes, and cleans up every unit and group it spawns. Shards run in parallel and tests run in sequence within a shard, so leaked state causes flaky neighbours. A `STATE` line in the RPT names any setting a test left changed.
  - Own ground means no other test's soldiers within about 250 m (one cell of `suite_history.py --ground`), and **750 m from a test that needs Arma's own attack order or a walked route**. The engine keeps state tied to a place after a fight there: a side remembers enemies that were deleted alive and treats the ground up to about 600 m around them as dangerous for the rest of the mission ([used ground](../docs/research/used_ground.md)). On 24 December 2026 a new test whose squads met enemies 350 to 450 m from a lane of `test_attack_codex` made that test fail in 6 of 6 missions that ran it afterwards. Where earlier tests had fought, it kept a stopped soldier out of the `ATTACK` that `test_attack_codex` needs ([suite reliability](../docs/research/suite_reliability.md)). In December 2026 three tests moved to free ground: `test_attack_codex` to y 600 m, `test_attack_cover` to x 150-750 m, y 1600-1750 m, and the headless-client lane of `test_hc_locality`'s edge fixture to (250, 7650). Little free ground is left, so check the map before placing a test.
  - Smoke outlives a test by about a minute and AI does not see through it. Soldiers under fire throw it, by bCombat's decision or, with its setting off, now and then by the engine's. The harness deletes smoke that still burns after each test and names the ground in a `SMOKE` line. Take the smoke grenades from soldiers whose sight a test depends on ([late orders](../docs/research/late_orders.md#five-more-tests)).
  - Restore settings in the reverse order of saving them. `test_throwables` saved degradation after a helper had already changed it, restored it after the helper did, and so left degradation off for later tests.
- Test **behavioural outcomes**, not only function return values. Examples:
  - The soldier ends up on the threat-occluded side of the wall.
  - `currentCommand` is not stranded in `STOP` after cover.
  - Hold-fire units never fire.
  - A `PATH`-disabled unit never moves.
- **Every invariant from `addons/main/AGENTS.md` that a change touches needs a test**, especially restoring AI state on every exit path (preemption, death, locality transfer, `bcombat_enable = false`).
- Locality and multiplayer behaviour (HC transfer, hearing across machines) belongs in tests that run with `--hc`.
- Avoid timing flakiness: wait on conditions with deadlines (`BCT_waitUntil`), not fixed sleeps, and give generous but bounded timeouts.
- Prove a new or changed live test is stable with `--no-build -k <test> --repeat 10 --timeout 500`: ten independent copies with shared resource limits. Anything below 10/10 is a flake to fix before merging. Raise `--timeout` with the repeat count, because each copy runs slower under the extra load.
- To diagnose a flake, log a per-frame trace (`currentCommand`, `animationState`, `expectedDestination`, the task state) from a spawned loop and print it only when the assertion fails. Debug logging and busy probes change timings and can hide the failure.
- Fixture traps seen in practice:
  - Keep fixtures well inside the VR terrain. A wall placed at y = 8600 did not block `checkVisibility` (`test_initiative`, December 2026).
  - An AWARE soldier starts a move with the rifle lowered. Raising it mid-move can turn the soldier to face its target and stall the move (`test_lof_safety` sidestep).
  - After sustained fire, the VIEW score to the target can stay below the threshold for 6-7 s, so wait for clear sight before a case that needs it (`test_lof_safety` YELLOW timeout).
  - A script can wait between any two lines. Create a soldier who must not see an enemy, hide him and lock him in one `isNil` block: two frames in the open can be enough (`test_perception`).
  - Do not place a soldier on the edge of sight past a wall. A kneeling soldier's eye settles up to 0.12 m from where he was put (`test_lean`).
  - `setUnitPosWeak` gives way to bCombat's stance refresh under fire. Hold the `SUPPRESSION` lock until a decision that needs his pose (`test_initiative`).
  - Many requests in one frame share the engine's 3 ms of script time. Dispatch the ones that must happen soon first (`test_cover_launch_waypoints`).
  - An engine `ATTACK` can replace a personal order. Switch `enableAttack` off for a group whose soldier must carry one out (`expiry_fixture`).
  - Arma can switch a unit's combat mode back on its own; re-apply it while a hold-fire case waits (`test_tasks`).
  - A cover move must finish inside `task_move_to_cover`'s 10 s outdoor deadline, so keep detours short (`test_phase2_cover_stance`).
  - A task can end and a new task of the same kind start within one frame, so a poll for "no task of that kind" can miss the release. Wait on what the task is doing instead, such as its target (`test_t9_suppression` V08).
  - An engagement can hold a walking soldier for a few seconds while it turns to the target and switches to COMBAT, so "it kept walking" flakes under load. Check what bCombat did (no pause, no `forceSpeed 0`) and leave the distance walked to a benchmark (`test_fire_pause`).
- When an engine fact is uncertain (event parameters, command return values), a small probe test that logs the real values is a legitimate deliverable.

## Comparing builds (`run_tests.py ab`)

- `python3 tools/run_tests.py ab --base master --head .` compares the working tree with master on the opt-in benchmarks. `--repeat N` runs N complete sets of scenarios per build. Workers balance scenario durations across all repeats, using the same assignments for both builds. `-k` filters benchmarks and `--scenario` filters comma-separated substrings of benchmark/scenario IDs. The report, CSV, `plan.json`, `manifest.json` and worker logs land in `.hemttout/test/ab/<run_id>/`. Git builds are cached by commit and HEMTT executable under `.hemttout/test/builds/`. The timeout defaults to twice each worker's scenario windows plus 120 seconds, at least 600.
- For every behavioural comparison, run `python3 tools/analyze_benchmarks.py .hemttout/test/ab/<run_id>` with the ID printed by the runner. Follow the [standard behaviour review](benchmark_analysis.md#standard-behaviour-review) and record the outcome in the [implementation record](../docs/AGENTS.md) or the review for a small fix. Summarise it in the roadmap only when it changes a decision or status.
- Check the tested binary digests, benchmark checkout, fixture compatibility, exclusions and matching A/A evidence. Keep the four original files under their run ID. Leave routine runs ignored. Use [selective archival](../docs/benchmarks/README.md) for release baselines and decisive comparisons.
- When changing benchmark artifact handling, run `python3 tools/test_analyze_benchmarks.py` separately from the harness self-test.
- **Multi-squad fights.** `bench_teamfight` (VR, 24 against 24), `bench_teamfight_cal` (calibration, controls, minimal observer, 48 against 48) and `bench_teamfight_altis` (with `--world Altis`) are whole fights with damage and an observer that logs `[BTF_*]` records. Run them with `--fresh-missions --randomize-order --order-seed <N>`: every scenario repeat gets its own pair of servers, and the order of pairs and of the two builds within a pair is shuffled from the recorded seed. One mirrored scenario pair (`_w` and `_e`) and one repeat make two mission pairs, four containers. The run directory also holds `schedule.json`, the launch order, times and status. After the standard analyzer, run `python3 tools/teamfight_analysis.py <run_dir>` for paired mission-level tables and `python3 tools/teamfight_replay.py <run_dir> --out <file>.html` for an offline replay. Both read the worker logs, which the benchmark archive does not keep, so keep the whole run directory. Run `python3 tools/test_teamfight_tools.py` after changing either. **Start a panel study with a same-build control**: `--base X --head X`, as many pairs as the panel, at each frame cap you will use, on the same host and mission. Then read control and panel with [`paired_floor.py`](../docs/research/probes/larger_fights_baseline/paired_floor.py). A result counts at 3 standard errors or more with nearly every pair on one side, or when a second panel repeats it. Ten pairs do not resolve losses or ground gained. Judge a run's health by `fps`, `ratiomin` and `maxms`, the longest frame. In records without `maxms`, an `fpsmin` near 4 is the mission's loading frame, not a slow fight. Never compare a level of sustained stops between frame caps. The records are positional and read by index, so add a field only at the end of a record and update every reader. The design, its review and what remains are in [teamfight benchmarks](../docs/plans/teamfight_benchmarks.md).
- Benchmarks go in `bcombat_test.VR/bench/bench_<feature>.sqf` and are registered in the `_bench` array of `initServer.sqf`, never in `_tests`.
  - Load `bench\helpers.sqf`, emit metrics with `BCB_emit`, and measure exposure with `BCB_isExposed`, which does not depend on bCombat's own cover code.
  - Assert only fixture sanity. The same file runs against both builds, so only call bCombat entry points that exist in both.
  - Put each `_scenarios` entry on its own line, starting with `["id", windowSeconds, trialCount,`. The runner reads these declarations to assign scenarios and verify that each trial emitted exactly one row. Use `BCB_runScenario` to apply the injected selection while retaining each scenario's original coordinates.
  - Space concurrent live trials 3 km apart and use the isolation helpers to check for cross-trial hearing, assigned targets, suppression and hits. Run separate scenarios sequentially within a mission so they can temporarily apply their own bCombat settings.
  - Scripted stimuli are deterministic. Live firefights are not: run an A/A comparison (same ref twice) and several `--repeat`s before trusting a live difference.

## Manual release matrix

Before tagging or merging a major milestone, check these cases with human players. Record which modes and settings were actually exercised and what remains open. A dedicated server with a Headless Client cannot establish these results.

| Mode | Observe |
| --- | --- |
| Single-player | Mission startup and settings UI, suppression, cover, posture and hearing, degradation distance changes, unchanged player fatigue and NVGs |
| Hosted multiplayer with a remote player | Detail range follows both players, AI react to remote events, orders still work, no unintended global debug chat or markers |
| Human join in progress | Authoritative CBA settings arrive, existing units keep NVGs and skill baselines, no RPT errors |
| Zeus takeover and release | Remote control yields cleanly without forced tasks, stance or rolls. Check baseline skill restoration and normal AI resumption on release |

## Harness code (`run_tests.py`)

- Use the Python standard library only.
- Ordinary runs default to `-j auto`. Same-user Linux runs share startup and live-process budgets via `tools/harness_scheduler.py`. A Headless Client costs another process. Explicit `-j` chooses shard count per test repeat or total benchmark workers, subject to admission. Repeats and warm runs default to one shard per copy.
- Warm iteration is checkout-local. `python3 tools/run_tests.py --pool -k danger_queue` starts a worker as needed. `pool start -j N` prewarms or resizes, `pool status` shows PIDs, and `pool stop` frees RAM. Use `--pool -j N -k ...` for multiple workers. Stop the pool when done. Each revision uses new paths because Arma caches even failed file lookups across mission restarts. Missing revision markers must fail the run. Keep startup tests, HC, flakiness hunts, A/B runs and final verification on fresh processes.
- Never mutate `tools/test_harness/bcombat_test.VR/` at runtime; shard manifests are generated into `.hemttout/test/`.
- Keep `self-test` passing whenever you change packing, sharding or RPT parsing. Extend the parser's unit tests along with the code.
- A new harness behaviour goes behind an option whose default leaves the mounted `server.cfg`, the mission PBO and the server's arguments as they were. Check it with an `ab -k bench_steady_travel` run from the branch and from its base: identical `plan.json`, mission, config and PBO digests.
