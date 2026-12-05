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
   # Splits registered tests into balanced shards across isolated containers
   # (only the HC shard launches HC1 when --hc is set).
   python3 tools/run_tests.py --hc -j 4
   python3 tools/run_tests.py --hc -j auto

   # Targeted test iteration (substring/comma filter)
   python3 tools/run_tests.py --no-build -k phase2
   python3 tools/run_tests.py --no-build --hc -k hc_locality,mp_hearing

   # Flakiness hunt: run the selection N times at once (N × shards containers) and
   # report how many copies each test passed in. Concurrent copies load the host
   # harder than sequential runs, so a test that passes 10/10 here is solid.
   python3 tools/run_tests.py --no-build -k lof_safety --repeat 10 --timeout 500
   python3 tools/run_tests.py --no-build --hc -j 1 --repeat 10 --timeout 1500

   # Useful flags
   python3 tools/run_tests.py --hc -j 4 --verbose --save-log /tmp/bcombat-test.rpt --timeout 400
   python3 tools/run_tests.py --no-build
   ```

   **Parallel Worker Sizing (`-j` / `--jobs` / `BCOMBAT_TEST_JOBS`)**:
   - Each Arma 3 VR shard container uses ~1.1 GB RAM but little CPU: the engine simulates in real time, so a container averages 5–30 % of one core and peaks near one core in a firefight (measured December 2026 on 12 logical CPUs). Boot to `SUITE_START` takes ~18–20 s (engine init, ~6 s of it loading `CfgMovesMaleSdr`); `docker run` itself adds ~0.5 s and teardown ~1.5 s. Everything else is the tests' own in-mission time, ~750 s for the full suite.
   - `run -j auto` picks `min(10, cpus)`. The full `--hc` suite (~750 s of tests) took 152 s at `-j 6`, 119 s at `-j 8`, 97 s at `-j 10` and 100 s at `-j 12` on a 12-thread host. Past 10 shards the longest single test sets the pace: `test_halt_cover` (~65–80 s) and the HC shard (`test_hc_locality`, ~65 s, plus HC1's boot). Keep every test under about a minute so it never becomes the critical path; split a longer one into topic files with a shared helper file (as `test_ownership`, `_rules`, `_fight` and `ownership_helpers.sqf` do).
   - `ab -j auto` picks `min(16, cpus)`: benchmark wall clock is the scenario windows (~800 s for the full set), and spare pairs split them, so more workers cut it almost linearly down to the longest scenario (`bench_lull` `vanilla_180m_damage`, 120 s).
   - `--timeout` defaults to twice each container's expected in-mission time plus boot margin (at least 120 s for `run`, 600 s for `ab`), from `timings.json` or the scenario windows. Pass it explicitly for `--repeat` runs, where concurrent copies run slower.
   - Shard balancing uses LPT (Longest-Processing-Time-First) bin-packing fed by measured durations cached in `.hemttout/test/timings.json`, and automatically colocates all HC-aware tests (`test_settings_init`, `test_hc_locality`, `test_mp_hearing`) onto a single HC-enabled shard with non-HC warmup tests ordered ahead of HC assertions.
   - When `--save-log PATH` is passed with `-j > 1`, `PATH` receives all shards in deterministic order separated by `===== SHARD i/N (...) =====` headers.

## A/B Behaviour Benchmarks (`run_tests.py ab`)

The regression suite proves nothing broke; it cannot show whether behaviour got better. For that, compare two builds on the opt-in benchmarks:

```bash
# Working tree against master, two containers per build
python3 tools/run_tests.py ab --base master --head . --repeat 2

# Two refs, one benchmark, report copied somewhere durable
python3 tools/run_tests.py ab --base master --head my_branch -k evasive --report /tmp/ab.md --csv /tmp/ab.csv
```

- Each git ref is checked out into a temporary worktree and built there; `.` uses the working tree (`--no-build` reuses `.hemttout/build` for it).
- The benchmark scenarios always come from the current checkout, so both builds receive identical stimuli.
- Output: a markdown table per benchmark (base, head, Δ = head − base) and raw rows as CSV, plus each container's log, under `.hemttout/test/ab/<run_id>/`. The command exits non-zero if any container timed out, failed a fixture assertion or logged a script error.
- Benchmarks live in `tools/test_harness/bcombat_test.VR/bench/` and are registered in the `_bench` array of `initServer.sqf`, so the default suite never runs them. See `tools/AGENTS.md` for how to write one.
- Live scenarios are noisy. Run an A/A comparison (same ref on both sides) to see the noise before reading a difference.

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
  - `BCT_spawnUnit`, `BCT_waitUnitInit`, `BCT_cleanup`

To add a new test:
1. Create `tools/test_harness/bcombat_test.VR/tests/test_<feature>.sqf`.
2. Register `["test_<feature>", "tests\\test_<feature>.sqf"]` in `_tests` inside `tools/test_harness/bcombat_test.VR/initServer.sqf`.
3. Keep each test isolated: use distinct VR coordinates, restore any mutated `bcombat_*` globals, and clean up all spawned units/groups via `BCT_cleanup`.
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
