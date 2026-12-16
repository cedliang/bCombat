# Replaying contact-opportunity probes

[Report](../../contact_opportunities.md) · [Research queue](../../README.md) · [Harness prerequisites](../../../../.agents/skills/bcombat-testing/SKILL.md)

These opt-in probes evaluate same-batch contact selection in `bcombat_fnc_process_danger_queue` and `bcombat_fnc_danger_handle_queue` on fresh Linux dedicated servers (and an optional Headless Client). They run in disposable missions with the settings below. The production addon and default suite stay unchanged. Keep generated RPT logs outside Git.

## Pins

Use the commands on this page with the corrected readers at `5b7f6dbab7fef709a8437515816221fdb3ce2d32`. The original delivery `061a3dd` (base `cfe2799`) has identical SQF fixtures but only natural mode wrote its JSON file. Both older copies of the instructions included an unsupported `--hc` flag. The launcher selects the HC from the scene name.

If the addon, harness or probes have moved on, start a separate replay checkout from the repository root. Record the checkout and each log’s overlay hash.

```sh
git worktree add --detach ../bcombat-contact-replay 5b7f6dbab7fef709a8437515816221fdb3ce2d32
cd ../bcombat-contact-replay
```

- **Executable baseline**: `e98f9f6af9529748967afd24addce7d7419d985a` (unreleased build identifying as `1.26`, main PBO SHA-256 `11c2aa2e07a97ce0d05c8f4e567b1acaf8f60a658caefb018ac568f403e35ec1`).
- **Engine and dependencies**: Arma 3 Console `2.22.154089` Stable Linux x64, CBA `[3,20,0,261124]`, danger FSM `x\bcombat\addons\main\fsm\danger.fsm`.
- **Host toolchain**: Python `3.14.10` (standard library), HEMTT `1.22.0`, Docker image `ghcr.io/brettmayson/arma3server/arma3server:latest` (observed local image ID `sha256:9eaf989c200df82dc316cae3ac416f01ef0ad721ac44e13d23dd341cd5076d41`), seeded read-only volume `bcombat_arma3_test`.
- **Launcher safety**: [launch.py](launch.py) checks zero `addons/` and `tools/` drift against `e98f9f6`, builds `e98f9f6` through the harness commit cache, mounts the game volume read-only, runs `--pull=never --network=none`, strips `cba_settings.sqf` and the test init snapshot, sets only `bcombat_degradation_distance = -1` (to keep full-detail danger handling active on an empty server/HC while preserving every other CBA default, including `bcombat_danger_fsm_timeout = 0.1`, `bcombat_allow_lof_safety = false`, `bcombat_allow_lof_sidestep = false`), and refuses to overwrite existing logs.

```sh
git rev-parse HEAD
git diff --exit-code e98f9f6af9529748967afd24addce7d7419d985a -- addons tools
hemtt check && hemtt build --no-bin
python3 tools/run_tests.py self-test
```

Use one worker (`-j 1`) on a quiet host and store raw RPTs in the main checkout's ignored `tmp/` tree:

```sh
P=docs/research/probes/contact_opportunities
ROOT=$(git worktree list --porcelain | sed -n '1s/^worktree //p')
OUT="$ROOT/tmp/contact_opportunity_research_replay"
mkdir -p "$OUT/controlled" "$OUT/calibrated"
```

## Controlled experiments

Runs 36 default-setting cases (`controlled`, ~126 s per repeat) and 6 optional experimental friendly-obstruction controls (`controlled_lof`, `bcombat_allow_lof_safety = true`, `bcombat_allow_lof_sidestep = false`, ~30 s per repeat):

```sh
python3 -B "$P/launch.py" "$OUT/controlled" controlled --obs full --repeat 2
python3 -B "$P/launch.py" "$OUT/controlled" controlled_lof --obs full --repeat 2
python3 -B "$P/analyze.py" controlled "$OUT/controlled"/*.rpt
```

## Calibrated natural-occurrence and observer-interference runs

Run the six server scenes in the observation modes listed below, plus two Headless Client verification runs. The `hc_overlap` scene enables the HC automatically. Keep concurrency serial (`launch.py` runs one fresh server per mission):

```sh
# 4v4 open firefight (adapted from bench_contact.sqf)
python3 -B "$P/launch.py" "$OUT/calibrated" team_open --obs full --repeat 5
python3 -B "$P/launch.py" "$OUT/calibrated" team_open --obs minimal --repeat 3
python3 -B "$P/launch.py" "$OUT/calibrated" team_open --obs quiet --repeat 3

# 4v4 close-quarters wall-lined firefight
python3 -B "$P/launch.py" "$OUT/calibrated" cqb_team --obs full --repeat 5
python3 -B "$P/launch.py" "$OUT/calibrated" cqb_team --obs minimal --repeat 3
python3 -B "$P/launch.py" "$OUT/calibrated" cqb_team --obs quiet --repeat 3

# 1v2 overlapping natural crossing (E0 short ~1.4 s gap overlapping E1 ~7.6 s gap)
python3 -B "$P/launch.py" "$OUT/calibrated" overlap --obs full --repeat 5
python3 -B "$P/launch.py" "$OUT/calibrated" overlap --obs minimal --repeat 3
python3 -B "$P/launch.py" "$OUT/calibrated" overlap --obs quiet --repeat 3

# 1v2 staggered crossing (zero geometric overlap control)
python3 -B "$P/launch.py" "$OUT/calibrated" staggered --obs full --repeat 4
python3 -B "$P/launch.py" "$OUT/calibrated" staggered --obs quiet --repeat 2

# 1v2 simultaneous reveal (both concrete screens deleted on the same frame)
python3 -B "$P/launch.py" "$OUT/calibrated" sudden_pair --obs full --repeat 4

# 1v1 open duel (single-contact control adapted from bench_contact.sqf)
python3 -B "$P/launch.py" "$OUT/calibrated" duel_open --obs full --repeat 3

# Headless Client full-detail owner verification
python3 -B "$P/launch.py" "$OUT/calibrated" hc_overlap --obs full --repeat 2
```

## Validation and analysis

Validate build headers, verdicts, stock startup diagnostics, line-length limits (`< 1020` bytes to reject Arma's 1023-byte `diag_log` truncation), and zero vanilla danger fallback calls on instrumented AI. Quiet controls have no fallback counter. Review the startup messages printed by `records.py` manually. Only the 26 full server missions can classify missed opportunities.

```sh
python3 -B docs/research/probes/records.py "$OUT/controlled"/*.rpt "$OUT/calibrated"/*.rpt
python3 -B "$P/analyze.py" controlled "$OUT/controlled"/*.rpt --json-out "$OUT/controlled_summary.json"
python3 -B "$P/analyze.py" natural --traces \
  "$OUT/calibrated"/team_open-*.rpt \
  "$OUT/calibrated"/cqb_team-*.rpt \
  "$OUT/calibrated"/overlap-*.rpt \
  "$OUT/calibrated"/staggered-*.rpt \
  "$OUT/calibrated"/sudden_pair-*.rpt \
  "$OUT/calibrated"/duel_open-*.rpt \
  --json-out "$OUT/calibrated_summary.json"
python3 -B "$P/analyze.py" hc "$OUT/calibrated"/hc_overlap-*.rpt --json-out "$OUT/hc_summary.json"
```

## Probe files

| File | Role |
| --- | --- |
| [launch.py](launch.py) | Pinned `e98f9f6` launcher: verifies zero drift, packs disposable mission PBO, runs isolated Docker server / optional HC, writes JSON metadata header + RPT. |
| [evidence.py](evidence.py) | Strict log validator: checks the recorded PBO hash, setup, `parse_rpt_log` verdict, Arma `2.22.154089`, CBA `3.20.0.261124`, bCombat `1.26`, `danger.fsm`, `< 1020`-byte truncation guard, row counts, stock roster cleanup and zero fallback calls where measured. |
| [common.sqf](common.sqf) | Pure read-only actor/contact snapshot and eligibility/admission evaluators (`CO_entryEval`, `CO_unitSnap`), fallback counters scoped to `bcombat_fnc_in_scope`, and CBA settings logger. Never calls `reveal`, `random`, or mutating commands. |
| [observe.sqf](observe.sqf) | Pass-through instrumentation supporting `full` (per-entry `bEnt` split rows + wrappers with `canSuspend` -> `CBA_fnc_directCall` guards), `minimal` (bare pre-filter batch logger), and `quiet` (zero wrappers; passive `FiredMan`/`Hit`/`Killed` only). |
| [controlled.sqf](controlled.sqf) | 36 default-setting controlled cases (`controlled`) plus 6 optional friendly-obstruction controls (`controlled_lof`), each in an isolated VR cell with fresh actors. |
| [natural.sqf](natural.sqf) | Six natural scenes (`team_open`, `cqb_team`, `duel_open`, `overlap`, `staggered`, `sudden_pair`) plus a separate 10 Hz visibility observer (`obsU` per-unit rows). |
| [hc_natural.sqf](hc_natural.sqf) | Transfers West observer group to `HC1`, sets `bcombat_degradation_distance = -1` on `HC1`, verifies `local`, `is_ai_unit`, and `is_in_detail_range`, and logs HC-side `danger_handle_queue` batches with zero fallback. |
| [analyze.py](analyze.py) | Parses validated RPTs, mirrors `process_danger_queue` stage-by-stage, computes per-mission denominators, visibility windows, geometric overlaps, 7-bucket classification, discarded traces, and HC verification summaries. |

## Validation and rejection rules

- Every accepted log must pass both `evidence.py` and manual review of `records.py` diagnostics (only expected stock Linux server / HC startup messages; zero SQF errors or warnings; zero vanilla fallback counts wherever instrumented).
- Do not pool exploratory pilots or rejected runs into calibrated denominators. In the original study under `tmp/contact_opportunity_research/`, two rejected pilots (`rejected_pilot_01/controlled-full-01.rpt` with an early screen-placement fixture bug; `rejected_pilot_02/team_open-full-01.rpt` hitting Arma's 1023-byte `diag_log` truncation before split `bEnt`/`obsU` rows) and ten exploratory pilots (`pilot_natural/`, including one pre-fix HC JSON backslash rejection, and `pilot_verify/`) are archived separately from `controlled/` (4 accepted logs) and `calibrated/` (48 accepted logs).
- `overlap`, `staggered`, and `sudden_pair` set `allowDamage false` on the walking East targets so each crossing cycle stays intact across the mission; Arma's `Hit` EH does not fire under `allowDamage false`, so engagement in those three scenes is measured via `FiredMan` shots, `assignedTarget`, `getAttackTarget`, and `task_fire`. `team_open`, `cqb_team`, and `duel_open` run with normal damage enabled.
