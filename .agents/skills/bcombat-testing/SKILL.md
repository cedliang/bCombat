---
name: bcombat-testing
description: Build, validate, and run bCombat's automated headless Arma 3 test suite (HEMTT checks, offline self-tests, and Docker dedicated-server/Headless Client integration tests). Activate whenever verifying a bCombat refactor, adding new SQF regression tests, or diagnosing test/RPT failures.
compatibility: Requires Linux with python3 (stdlib only), hemtt (>= 1.22), and docker (for Tier 3 headless Arma 3 runs).
---

# bCombat Automated Testing

This skill describes how to run static checks, offline harness verification, and ephemeral headless Arma 3 integration tests (with optional Headless Client) for bCombat without polluting the host machine.

## Test Tiers & Workflow

Run tiers in order during any refactor:

1. **Tier 1 — Static & Build Verification (fast, offline)**
   ```bash
   hemtt check
   hemtt build --no-bin
   ```
   Verifies config rapification, SQF compilation, and lint rules, producing `.hemttout/build/addons/bcombat_main.pbo`.

2. **Tier 2 — Harness Offline Self-Test (fast, offline, no Docker)**
   ```bash
   python3 tools/run_tests.py self-test
   ```
   Packs `tools/test_harness/bcombat_test.VR`, round-trips it through `hemtt utils pbo inspect` and `hemtt utils pbo unpack` (asserting byte-for-byte equality), validates `cba_preset.html`, and runs unit tests on the RPT error/verdict parser.

3. **Tier 3 — Headless Arma 3 Dedicated Server (+ Optional HC) Integration Tests**
   ```bash
   # Dedicated server only (HC test skips cleanly)
   python3 tools/run_tests.py

   # Dedicated server + 1 Headless Client (HC1) — single container
   python3 tools/run_tests.py --hc

   # Parallel sharded run (recommended for full suites on multi-core hosts)
   # The full suite runs the written shard plan (tools/test_harness/shard_plan.json):
   # the same tests share a mission on every host, the HC tests on three server and
   # client pairs, and -j only bounds how many missions run at once.
   # --timed-shards shares the suite out by weight over -j missions instead.
   python3 tools/run_tests.py --hc -j 4
   python3 tools/run_tests.py --hc -j auto

   # Targeted test iteration (substring/comma filter)
   python3 tools/run_tests.py --no-build -k phase2
   python3 tools/run_tests.py --no-build --hc -k hc_locality,mp_hearing

   # Flakiness hunt: queue N independent copies (N × shards containers) and
   # report how many copies each test passed in. Concurrent copies load the host
   # harder than sequential runs, so a test that passes 10/10 here is solid.
   python3 tools/run_tests.py --no-build -k lof_safety --repeat 10 --timeout 500
   python3 tools/run_tests.py --no-build --hc -j 1 --repeat 10 --timeout 1500

   # Useful flags
   python3 tools/run_tests.py --hc -j 4 --verbose --save-log /tmp/bcombat-test.rpt --timeout 400
   python3 tools/run_tests.py --no-build
   ```

   **Parallel Worker Sizing (`-j` / `--jobs` / `BCOMBAT_TEST_JOBS`)**:
   - Ordinary runs default to `-j auto`. Repeats and warm runs default to one shard per copy. `BCOMBAT_TEST_JOBS` overrides the run default. Use `-j 1` for a single mission per copy.
   - On Linux every server waits for its place in the [run queue](../arma-queue/SKILL.md), shared by all checkouts of the user. It weighs free memory, CPU use and CPU pressure, by what each kind of run has cost here, within CPU affinity and cgroup v2 quotas. With `-j auto` the full suite and `ab` run as many missions side by side as there is room for at each moment. A `-k` selection is split into as many shards as would fit when it starts. Queue time is outside the shard timeout. `python3 tools/arma_queue.py status` says why a run waits. Start work that can wait with `python3 tools/arma_queue.py run --background -- COMMAND`. `--on HOST` runs the servers on [another machine](../arma-queue/SKILL.md#another-host).
   - The runner learns from recent successful timings and the measured boot delay. Keep tests shorter than a minute where practical and split longer fixtures by topic.
   - `--timeout` defaults to twice each container's expected in-mission time plus boot margin (at least 120 s for `run`, 600 s for `ab`), from `timings.json` or the scenario windows. Pass it explicitly for `--repeat` runs, where concurrent copies run slower.
   - Shard balancing uses LPT (Longest-Processing-Time-First) bin-packing fed by measured durations cached in `.hemttout/test/timings.json`, and automatically colocates all HC-aware tests (`test_settings_init`, `test_hc_locality`, `test_mp_hearing`) onto a single HC-enabled shard with non-HC warmup tests ordered ahead of HC assertions.
   - When `--save-log PATH` is passed with `-j > 1`, `PATH` receives all shards in deterministic order separated by `===== SHARD i/N (...) =====` headers.

## Warm SQF iteration

```bash
python3 tools/run_tests.py --pool -k danger_queue
# Edit addon SQF, then run again. The PID stays the same.
python3 tools/run_tests.py --pool -k danger_queue
python3 tools/run_tests.py pool status
python3 tools/run_tests.py pool stop
```

- The first call starts a checkout-local server if needed. To prewarm or resize use `pool start -j 2`, then `--pool -j 2 -k danger_queue,degradation`. Stop the pool when done to free RAM. Idle workers request shutdown after 30 minutes.
- Each mission restart loads the working-tree SQF through fresh paths and verifies a generation and content hash marker for every script. Changes to the mission, headers, config, FSM, image or volume replace the worker. Run `pool stop` after reseeding a volume in place.
- This path uses loose SQF with a test loader. Use normal fresh servers for startup, settings, HC, flakiness runs, benchmarks and final verification. Omit `--pool` for those checks. Warm runs reject `--no-build` because they always load current SQF.

## A/B Behaviour Benchmarks (`run_tests.py ab`)

The regression suite proves nothing broke; it cannot show whether behaviour got better. For that, compare two builds on the opt-in benchmarks:

```bash
# Working tree against master, two complete scenario sets per build
python3 tools/run_tests.py ab --base master --head . --repeat 2

# Focus on one scenario and repeat it
python3 tools/run_tests.py ab -k cover_hold --scenario squad_sustained_20s --repeat 3

# Two refs, one benchmark, convenient copies of the report and CSV only
python3 tools/run_tests.py ab --base master --head my_branch -k evasive --report /tmp/ab.md --csv /tmp/ab.csv
```

- Every scenario runs in a fresh mission of its own, on servers at 60 frames a second (`--chained` and `--idle-fps 30` give the behaviour of runs before 24 December 2026; the analysers refuse to mix the two kinds).
- Git refs use cached builds keyed by commit and HEMTT binary. `.` snapshots a fresh working-tree build unless `--no-build` requests the existing one.
- Worker pairs balance scenarios across repeats. `plan.json` maps each pair to the original repeat numbers. `--scenario` matches comma-separated substrings of benchmark/scenario IDs.
- The benchmark scenarios always come from the current checkout, so both builds receive identical stimuli.
- Output: a markdown table per benchmark (base, head, Δ = head − base) and raw rows as CSV, plus each container's log, under `.hemttout/test/ab/<run_id>/`. The command exits non-zero if any container timed out, failed a fixture assertion or logged a script error.
- Benchmarks run the shipped defaults. `--force-setting bcombat_NAME=VALUE` forces a setting for the run. The report and the manifest record both that and what each scenario changed itself.
- Benchmarks live in `tools/test_harness/bcombat_test.VR/bench/` and are registered in the `_bench` array of `initServer.sqf`, so the default suite never runs them. See `tools/AGENTS.md` for how to write one.
- Live scenarios are noisy. Run an A/A comparison (same ref on both sides) to see the noise before reading a difference.

After each behavioural A/B, follow the [standard behaviour review](../../../tools/benchmark_analysis.md#standard-behaviour-review). Run `python3 tools/analyze_benchmarks.py .hemttout/test/ab/<run_id>` with the ID printed by the runner. Keep `rows.csv`, `report.md`, `plan.json` and `manifest.json` together under that ID. Verify the mounted build digests, fixture checkout, exclusions and measured counts before interpreting changes. Record decisive results and variation even if they fall outside the shortlist. Follow the [archive policy](../../../docs/benchmarks/README.md) for release or decision evidence. Leave routine runs ignored.

## Prerequisites & One-Time Seeding

Tier 3 uses the `BrettMayson/Arma3Server` Docker image (`ghcr.io/brettmayson/arma3server/arma3server:latest`, overridable via `--image` or `BCOMBAT_ARMA3_IMAGE`) backed by a persistent named Docker volume (`bcombat_arma3_test`, overridable via `--volume` or `BCOMBAT_ARMA3_VOLUME`). Note: use `:latest` (which includes native `/steamcmd/steamcmd.sh`), not `:v2` (whose legacy `ValvePython/steam` login protocol is rejected by Steam).

Seed the named volume once with a Steam account that owns Arma 3:

```bash
python3 tools/run_tests.py seed
# Or pass credentials via environment (never written to disk):
STEAM_USER=myuser STEAM_PASSWORD=mypass python3 tools/run_tests.py seed
```

Seeding runs native `/steamcmd/steamcmd.sh` inside an ephemeral container (invoked directly via Python `subprocess.run` argv list, safe for special characters in passwords and supporting interactive Steam Guard / 2FA) to install:
- Arma 3 Dedicated Server (`app 233780`) into `/arma3/server/`
- `CBA_A3` (`workshop 450814997`, declared in `tools/test_harness/cba_preset.html`), mirrored with lowercase paths into `/arma3/server/workshop/450814997/`

After seeding, every `run_tests.py` invocation runs completely offline inside an ephemeral `--rm` container with profiles stored in ephemeral `/tmp/arma3_profiles` (never dirtying the volume).

## Container Mount Layout & Direct Launch (`BrettMayson/Arma3Server:latest`)

| Host / Docker Source | Container Mount Path | Mode |
| --- | --- | --- |
| Named volume `bcombat_arma3_test` | `/arma3/server` | rw |
| `.hemttout/build` | `/arma3/server/mods/@bcombat` | ro |
| `tools/test_harness/server.cfg` | `/arma3/server/configs/test.cfg` | ro |
| `.hemttout/test/bcombat_test.VR.pbo` | `/arma3/server/mpmissions/bcombat_test.VR.pbo` | ro |

`tools/run_tests.py` intentionally bypasses upstream `/launch.py` (which has mod-path and HC working-directory bugs) and launches `./arma3server_x64` directly in `/arma3/server`:
- Dedicated server: `./arma3server_x64 -limitFPS=1000 -world=empty -autoInit -port=2302 -name=main -profiles=/tmp/arma3_profiles -config=/arma3/server/configs/test.cfg "-mod=workshop/450814997;mods/@bcombat"`
- Headless Client (when `--hc` is passed): spawned 4s after server startup with `./arma3server_x64 -client -connect=127.0.0.1 -port=2302 -name=hc1 -profiles=/tmp/arma3_profiles "-mod=workshop/450814997;mods/@bcombat"` and cleaned up on `TERM`/`INT`/`EXIT`.

## Adding New SQF Tests

All mission test fixtures live in `tools/test_harness/bcombat_test.VR/`:
- `initServer.sqf` — orchestrator that waits for `bcombat_init_done`, executes each registered test, and emits `[BCOMBAT_TEST] SUITE_START`, `PASS`, `FAIL`, `SKIP`, and `SUITE_DONE total=N passed=P failed=F skipped=S`.
- `tests/helpers.sqf` — assertion & fixture helpers:
  - `BCT_assertTrue`, `BCT_assertFalse`, `BCT_assertEqual`, `BCT_assertNear`
  - `BCT_fail`, `BCT_skip`
  - `BCT_waitUntil` (scheduled polling with `diag_tickTime` deadline)
  - `BCT_longFrame` (holds one frame for the given seconds, for anything timed: mission time then lags behind real time)
  - `BCT_spawnUnit`, `BCT_waitUnitInit`, `BCT_cleanup`

To add a new test:
1. Create `tools/test_harness/bcombat_test.VR/tests/test_<feature>.sqf`.
2. Register `["test_<feature>", "tests\\test_<feature>.sqf"]` in `_tests` inside `tools/test_harness/bcombat_test.VR/initServer.sqf`.
3. Keep each test isolated: use distinct VR coordinates, restore any mutated `bcombat_*` globals, and clean up all spawned units/groups via `BCT_cleanup`.
   Check the ground before committing: `python3 tools/ground_map.py --check <x,y> ... --radius <m>` (`--free 5` finds room; see the isolation rule in `tools/AGENTS.md`).
4. Verify with `python3 tools/run_tests.py self-test` and `python3 tools/run_tests.py` (plus `--hc` for locality/HC tests).

## Pass Criteria & Diagnosing RPT Failures

`tools/run_tests.py` exits `0` **only** when all of the following hold:
1. `[BCOMBAT_TEST] SUITE_DONE` was emitted before `--timeout`
2. `failed == 0` and `passed > 0`
3. When `--hc` is passed, `test_hc_locality` explicitly passed (a `SKIP` fails the run)
4. **Zero** Arma 3 runtime script errors or warnings appeared anywhere in the RPT log (`Error in expression`, `Error Undefined variable`, `Error Type `, `Error Zero divisor`, `Error Generic error`, `Error Foreign error`, `Script ... not found`, `Warning Message:`).

Troubleshooting tips:
- **Re-run with full logs**: `python3 tools/run_tests.py --verbose --save-log /tmp/test.rpt` to inspect the exact RPT lines around any error.
- **Volume missing / stale CBA**: Re-run `python3 tools/run_tests.py seed` (re-runs SteamCMD `validate` and refreshes `/arma3/server/workshop/450814997`).
- **Mod not loaded on Linux**: Ensure every directory and file inside `/arma3/server/workshop/450814997` and `.hemttout/build` is lowercase (`addons/bcombat_main.pbo`).
- **HC test skipped with `--hc`**: Check `--verbose` output for loopback `127.0.0.1` connection messages and increase `--timeout` if the HC takes longer to authenticate on a slow machine.
- **HEMTT read-only data dir in sandboxed environments**: Set `XDG_DATA_HOME=/tmp/hemtt-data` when running `hemtt` directly (`run_tests.py` handles this automatically).
