# Replaying the ATTACK authority probes

[Report](../../attack_authority_claude.md) · [Testing prerequisites](../../../../.agents/skills/bcombat-testing/SKILL.md) · [Shared runner](../run.py)

These missions measure how native ATTACK starts, what ends or prevents it, and how it interacts with bCombat cover moves in damage-enabled encounters. They run on the shared research runner ([run.py](../run.py), [server.sqf](../server.sqf)): one dedicated server per mission, no HC, the VR terrain, nine sites 3 km apart. Interventions are mission-side only. Nothing here changes the addon.

| Input | Value |
| --- | --- |
| Gameplay under test | `ceb886e9e97ce8be49ad704b229d7687ddd8e11e` (`origin/codex/cover_reassessment`; `addons/` identical to `7094277`) |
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

`--mode native` runs the engine without CBA or bCombat. `--mode detail` loads the pinned build. `--mode noReveal` loads it with `bcombat_allow_reveal = false`. Every fixture also forces full bCombat detail (no degradation by player distance), as the benchmarks do. `--cycles N` is the rotation index of the conditions over the nine sites, not a repeat count. `--build REF` mounts another Git revision as the loaded build.

The runner checks the script verdict: a mission passes only with no RPT script errors. Its own record reader expects older banners, so [launch.py](launch.py) skips it; [aa_read.py](aa_read.py) parses every log instead and refuses a failed verdict, a wrong engine banner or an addon state that does not match the arm.

Several missions at once: write a job file with one `CASE MODE CYCLE WINDOW OUTDIR` per line and run `docs/research/probes/attack_authority_claude/batch.sh JOBS 3`. It skips logs that already exist. The job files used for the report are under `tmp/attack_authority_claude/` in the evidence archive.

## Cases

| Case | Fixture | What it asks |
| --- | --- | --- |
| `incid`, `incid_notgt` | [aa_incid.sqf](aa_incid.sqf) | Which group settings produce ATTACK, natively and with bCombat. Six-man west line, four-man east post at 150 m, field cover, everyone invulnerable, 90 s. Nine conditions rotate over the sites: combat mode × `enableAttack` × MOVE waypoint, plus an AWARE lock. `incid_notgt` lets bCombat's fire task issue no `doTarget` |
| `mech_rel_a` … `_d` | [aa_mech.sqf](aa_mech.sqf) | Once a subordinate is in ATTACK (≥ 1 s, target = the contact), does an intervention end it, release a later or buried move, keep the target, keep fire? Four-man group, one harmless standing contact at 90 m |
| `mech_pre_a` … `_d` | [aa_mech.sqf](aa_mech.sqf) | Does a setting applied before contact prevent ATTACK? `_c`/`_d` treat every subordinate (or only the leader, `leader_*`) |
| `mech_ind_y`, `_r`, `_y90` | [aa_mech.sqf](aa_mech.sqf) | Does a command bCombat itself uses (`doTarget`, `doFire`, `suppressFor`, …) start ATTACK? YELLOW or RED at 220 m, YELLOW at 90 m |
| `fight_base`, `fight_noatk`, `fight_pulse`, `fight_commit` | [aa_fight.sqf](aa_fight.sqf) | Damage-enabled encounters, 300 s. Arms: baseline; ATTACK-suppressed control; pulse before bCombat cover travel; pulse during bCombat-owned cover moves and holds. Conditions: YELLOW/RED × MOVE waypoint/none |

The pulse (`AA_pulse` in [aa_common.sqf](aa_common.sqf)) sets the soldier's unit combat mode to BLUE for one frame and restores its previous mode. It is a diagnostic intervention, not a proposal for production as written.

## Read the logs

```sh
cd docs/research/probes/attack_authority_claude
python3 -B incid_summary.py ../../../../tmp/attack_authority_claude/incid --sites
python3 -B mech_summary.py ../../../../tmp/attack_authority_claude/mech --trace
python3 -B fight_summary.py ../../../../tmp/attack_authority_claude/fight --sites --json /tmp/fight.json
python3 -B viz.py /tmp/encounters.html ../../../../tmp/attack_authority_claude/fight
```

[viz.py](viz.py) writes one self-contained HTML page: choose a run and site, then drag the time slider or press play to follow each soldier's command, trail, cover claims, pulses and deaths.

Observers may use ground truth (exposure lines, kills, positions); no soldier's decision does. Rows are prefixed `[BCR]` and are JSON arrays; [aa_read.py](aa_read.py) documents the sample layout (`STATE`).
