# Replaying the ATTACK authority probes

[Report](../../attack_authority_claude.md) · [Testing prerequisites](../../../../.agents/skills/bcombat-testing/SKILL.md) · [Shared runner](../run.py)

These missions measure how native ATTACK starts, what ends or prevents it, and how it interacts with bCombat cover moves in damage-enabled encounters. They run on the shared research runner ([run.py](../run.py), [server.sqf](../server.sqf)): one dedicated server per mission, no HC, the VR terrain, nine sites 3 km apart. Interventions are mission-side, except the `proto` arm, which mounts the experimental lease build.

| Input | Value |
| --- | --- |
| Gameplay under test | `ceb886e9e97ce8be49ad704b229d7687ddd8e11e` (`origin/codex/cover_reassessment`; `addons/` identical to `7094277`) |
| Experimental build (`proto` arm only) | `c1b45c5df772fe8ff9f3640a28eebfb258c67006` on `codex/attack_authority_claude_lease` |
| Benchmarked and playtest build | `54ef7f1363b405e0be76185099637167c98a90c5` on the same branch (production code differs from `c1b45c5` only in a comment), PBO SHA-256 `c82f64299908a9dd890f6362e1cab194b6b6c130e5edadbed2a8da1fdde5a4bb` |
| Engine | Arma 3 2.22.154089 Stable, Linux x64 dedicated server, image `ghcr.io/brettmayson/arma3server/arma3server:latest`, seeded volume `bcombat_arma3_test` |
| CBA | 3.20.0.261124 |
| Build tool | HEMTT 1.22.0 |
| Probe sources | this directory, on branch `codex/attack_authority_claude` |

## Run one mission

From the root of a checkout of this branch (its `addons/` must equal the gameplay revision above; [launch.py](launch.py) pins the runner's baseline to it and mounts that revision's build):

```sh
export XDG_DATA_HOME=/tmp/hemtt-data-$USER
python3 -B docs/research/probes/attack_authority_claude/launch.py fight_base --mode detail --cycles 1 \
  --window 300 --timeout 1140 --log tmp/attack_authority_claude/fight/fight_base-detail-c1.rpt
```

Modes:

- `--mode native` runs the engine without CBA or bCombat.
- `--mode detail` loads the pinned build.
- `--mode noReveal` loads it with `bcombat_allow_reveal = false`.
- `--mode excluded` loads it with `bcombat_allowed_sides = [civilian]`: the danger FSM override is present, but no soldier is processed.

Every loaded fixture forces full bCombat detail (no degradation by player distance), as the benchmarks do. `--cycles N` is the rotation index of the conditions over the nine sites, not a repeat count. `--build REF` mounts another Git revision (a committed object, never the working tree) as the loaded build. The `proto` arm needs `--build c1b45c5`.

The runner checks the script verdict: a mission passes only with no RPT script errors. Its own record reader expects older banners, so [launch.py](launch.py) skips it; [aa_read.py](aa_read.py) parses every log instead and refuses a failed verdict, a wrong engine banner or an addon state that does not match the arm.

Several missions at once: write a job file with one `CASE MODE CYCLE WINDOW OUTDIR [BUILD]` per line and run `docs/research/probes/attack_authority_claude/batch.sh JOBS 3`. It skips logs that already exist. The job files used for the report are under `tmp/attack_authority_claude/` in the evidence archive.

## Cases

| Case | Fixture | What it asks |
| --- | --- | --- |
| `incid`, `incid_notgt` | [aa_incid.sqf](aa_incid.sqf) | Which group settings produce ATTACK, natively and with bCombat. Six-man west line, four-man YELLOW east post at 150 m with PATH disabled, field cover, mutual knowledge of the leaders at level 2, everyone invulnerable, 90 s. Nine conditions rotate over the sites: combat mode × `enableAttack` × MOVE waypoint, plus an AWARE lock. `incid_notgt` lets bCombat's fire task issue no `doTarget` |
| `incidv1` | [aa_incid_v1.sqf](aa_incid_v1.sqf) | The first incidence fixture, kept for its contrary result: a RED east team, crouched, fires from 120 m; west starts AWARE with no supplied knowledge; five barriers in front of the east team |
| `mech_rel_a` … `_d` | [aa_mech.sqf](aa_mech.sqf) | Once a subordinate is in ATTACK (≥ 1 s, target = the contact), does an intervention end it, release a later or buried move, keep the target, keep fire? Four-man group, one harmless standing contact at 90 m. `_d` adds the pulse with a same-frame `doMove`, a repeated pulse, group YELLOW after a pulse, a pulse on the leader and a pulse over a buried `doStop`, and logs the group `CombatModeChanged` event |
| `mech_pre_a` … `_d` | [aa_mech.sqf](aa_mech.sqf) | Does a setting applied before contact prevent ATTACK? `_c`/`_d` treat every subordinate (or only the leader, `leader_*`) |
| `mech_ind_y`, `_r`, `_y90` | [aa_mech.sqf](aa_mech.sqf) | Does a command bCombat itself uses (`doTarget`, `doFire`, `suppressFor`, …) start ATTACK? YELLOW or RED at 220 m, YELLOW at 90 m |
| `fight_ARM` | [aa_fight.sqf](aa_fight.sqf) | Damage-enabled encounters, 300 s. Conditions: YELLOW/RED × MOVE waypoint/none. Arms: `base`; `noatk` (ATTACK-suppressed control); `pulse` (pulse before bCombat cover travel); `commit` (and during bCombat-owned cover moves and holds); `lease` (and during bCombat-owned holds only); `proto` (the experimental lease build, no mission intervention, west only) |

The pulse (`AA_pulse` in [aa_common.sqf](aa_common.sqf)) sets the soldier's unit combat mode to BLUE for one frame and restores its previous mode. It is a diagnostic intervention, not a proposal for production as written.

## Read the logs

```sh
cd docs/research/probes/attack_authority_claude
T=../../../../tmp/attack_authority_claude
python3 -B incid_summary.py $T/incid $T/incid3 --sites   # incidence per arm, condition and site
python3 -B decomp.py $T/incid3                           # bCombat calls before each ATTACK onset
python3 -B mech_summary.py $T/mech --trace               # mechanism runs, one row each
python3 -B fight_summary.py $T/fight --sites             # encounter metrics per site and claim records
python3 -B stages.py $T/fight                            # the six stages of each cover claim, by arm
python3 -B tables.py $T                                  # every table of the report, with bootstrap intervals
python3 -B fill.py ../../attack_authority_claude.md $T    # the same tables, written into the report
python3 -B viz.py $T/encounters.html $T/fight
python3 -B summary_viz.py $T/summary.html $T              # the report's summary charts
python3 -B tables.py $T > $T/summaries/tables.md          # keep the reader output with the logs
python3 -B pack.py $T $T/attack_authority_claude_evidence.zip
```

- [tables.py](tables.py) prints each table under `### NAME` (`tables.py $T NAME` prints one). [fill.py](fill.py) replaces the report's `<!-- table:NAME -->` blocks with them. The intervals are percentile bootstraps (10,000 resamples, seed 913) stratified by condition. Differences between arms resample both arms within each condition.
- [viz.py](viz.py) writes one self-contained HTML page: choose a run and site, then drag the time slider or press play to follow each soldier's command, trail, cover claims, pulses and deaths.
- [summary_viz.py](summary_viz.py) writes a self-contained page of the report's main results: the movement authority measures for every arm with 95 % intervals, the combat differences from the pinned build beside a same-build repeat, and the same numbers as tables. It follows the system light or dark theme and has a toggle.
- [pack.py](pack.py) writes the evidence ZIP: logs, job files, benchmark runs, the prototype PBO, these sources, `INDEX.md` and `SHA256SUMS`.

## Benchmarks of the prototype

From a checkout of `codex/attack_authority_claude_lease`, following the [benchmark review](../../../../tools/benchmark_analysis.md#standard-behaviour-review):

```sh
python3 tools/run_tests.py ab --base ceb886e --head 54ef7f1 -k bench_attack,bench_hold_posture,bench_fighting_from_cover --repeat 3 -j 8
python3 tools/run_tests.py ab --base ceb886e --head ceb886e -k bench_attack,bench_hold_posture,bench_fighting_from_cover --repeat 3 -j 8
python3 tools/analyze_benchmarks.py AB1 AB2 --baseline ceb886e --candidate 54ef7f1 --noise AA --report review.md
```

The report used `ab1-29939aee484a` (that command with `bench_cover_hold` added and `--repeat 2`), `ab1-f2e1cf960bdb` and the A/A `ab1-ef31a7174293`. All four files of each run and the review are under `bench/` in the evidence archive.

Observers may use ground truth (exposure lines, kills, positions); no soldier's decision does. Rows are prefixed `[BCR]` and are JSON arrays; [aa_read.py](aa_read.py) documents the sample layout (`STATE`). On the lease build the decision log's `attack released` entries are read as pulse rows, so every reader treats the mission-side arms and the build alike.
