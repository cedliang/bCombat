# AGENTS.md — `tools/` (test harness)

The full procedure lives in [`.agents/skills/bcombat-testing/SKILL.md`](../.agents/skills/bcombat-testing/SKILL.md). Load it before running or writing tests. This file lists the rules that are easy to get wrong.

## Running

- **Tier 1**: `hemtt check`, then `hemtt build --no-bin`.
- **Tier 2**: `python3 tools/run_tests.py self-test` (offline).
- **Tier 3**: `python3 tools/run_tests.py --hc -j auto`. For iteration, use `--no-build -k <substr>`.
- A green run needs all of these:
  - `SUITE_DONE`
  - `failed == 0`
  - with `--hc`, `test_hc_locality` **passed**, not skipped
  - **zero** RPT script errors or warnings anywhere

  A passing assertion with an RPT error elsewhere is a failure.
- Tier 3 needs the seeded Docker volume `bcombat_arma3_test`. If it is missing, tell the user to run `python3 tools/run_tests.py seed`, which needs their Steam login. Never ask for, store or log credentials.
- Use `--save-log` and `--verbose` to diagnose. Quote the relevant RPT lines when reporting a failure.

## Writing tests (`tools/test_harness/bcombat_test.VR/tests/`)

- One file per feature, `test_<feature>.sqf`, registered in the `_tests` list in `initServer.sqf`. HC-aware tests must also follow the sharding rules in the skill.
- Use the helpers in `tests/helpers.sqf` (`BCT_assert*`, `BCT_waitUntil`, `BCT_spawnUnit`, `BCT_waitUnitInit`, `BCT_cleanup`).
- **Isolation**: each test gets its own VR coordinates, restores every `bcombat_*` global or setting it changes, and cleans up every unit and group it spawns. Shards run in parallel and tests run in sequence within a shard, so leaked state causes flaky neighbours.
- Test **behavioural outcomes**, not only function return values. Examples:
  - The soldier ends up on the threat-occluded side of the wall.
  - `currentCommand` is not stranded in `STOP` after cover.
  - Hold-fire units never fire.
  - A `PATH`-disabled unit never moves.
- **Every invariant from `addons/main/AGENTS.md` that a change touches needs a test**, especially restoring AI state on every exit path (preemption, death, locality transfer, `bcombat_enable = false`).
- Locality and multiplayer behaviour (HC transfer, hearing across machines) belongs in tests that run with `--hc`.
- Avoid timing flakiness: wait on conditions with deadlines (`BCT_waitUntil`), not fixed sleeps, and give generous but bounded timeouts.
- Fixture traps seen in practice:
  - Keep fixtures well inside the VR terrain. A wall placed at y = 8600 did not block `checkVisibility` (`test_initiative`, December 2026).
- When an engine fact is uncertain (event parameters, command return values), a small probe test that logs the real values is a legitimate deliverable.

## Comparing builds (`run_tests.py ab`)

- `python3 tools/run_tests.py ab --base master --head .` compares the working tree with master on the opt-in benchmarks. `--head` and `--base` take any git ref; `--repeat N` runs N containers per build; `-k` filters benchmarks. The report and CSV land in `.hemttout/test/ab/<run_id>/`.
- Use it whenever a change is meant to alter behaviour. Quote the table, not impressions, in the PR or roadmap entry.
- Benchmarks go in `bcombat_test.VR/bench/bench_<feature>.sqf` and are registered in the `_bench` array of `initServer.sqf`, never in `_tests`.
  - Load `bench\helpers.sqf`, emit metrics with `BCB_emit`, and measure exposure with `BCB_isExposed`, which does not depend on bCombat's own cover code.
  - Assert only fixture sanity. The same file runs against both builds, so only call bCombat entry points that exist in both.
  - Scripted stimuli are deterministic. Live firefights are not: run an A/A comparison (same ref twice) and several `--repeat`s before trusting a live difference.

## Harness code (`run_tests.py`)

- Use the Python standard library only.
- Never mutate `tools/test_harness/bcombat_test.VR/` at runtime; shard manifests are generated into `.hemttout/test/`.
- Keep `self-test` passing whenever you change packing, sharding or RPT parsing. Extend the parser's unit tests along with the code.
