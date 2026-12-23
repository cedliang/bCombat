# Replay the larger-fights baseline

[Results](../../larger_fights_baseline.md) · [Harness record](../../../plans/teamfight_benchmarks.md) · [Harness guide](../../../../tools/AGENTS.md#comparing-builds-run_testspy-ab) · [Testing skill](../../../../.agents/skills/bcombat-testing/SKILL.md)

The scene, observer and paired tables are the teamfight harness on `claude/teamfight_harness`. This folder adds only readers. Nothing here is registered in the suite or changes a build.

## Files

| File | Question |
| --- | --- |
| [paired_floor.py](paired_floor.py) | Is a difference more than two sides of one build give? Every measure the report rests on, per mission pair, with its standard error. **Run it first, on a same-build control.** `python3 -I paired_floor.py CONTROL_RUN PANEL_RUN ...` |
| [recount.py](recount.py) | Where in the fight, and in whom, does attacker stillness differ? Pools by defenders alive and by time, splits leaders from followers, lists leader stall episodes, counts per mission pair, and reads the squad line for Arma's alarm and the hand-back record. Reads worker logs, writes nothing but an optional JSON. |
| [who_stands.py](who_stands.py) | Who stands still, leader or follower, and in what state: cover hold, fire pause, free on MOVE, other? Splits the gap between two builds so the parts add up, per mission pair, after 20 s, from 20 to 90 s and after 90 s. Checks every mission's frame rate first. Uses the real leader. `python3 -I who_stands.py RUN_DIR` |
| [followers_by_leader.py](followers_by_leader.py) | When a follower stands free on a move order late in the fight, what is his leader doing, how far away is his planned destination, and what kind of plan does he hold? Separates a knock-on from the leader from the rest. `python3 -I followers_by_leader.py RUN_DIR [--since 90] [--until S]` |
| [holds.py](holds.py) | How long is a soldier held in cover, what lets him go, does the hold outlast the threat, what does he do next, and how much of it lies beyond the old leash and the short cap? `python3 -I holds.py RUN_DIR [--role follower\|leader\|all]` |
| [while_fighting.py](while_fighting.py) | Do the builds win or lose at different speeds, and how much do attackers stand while a defender still lives? Read it before any late row when casualties differ. `python3 -I while_fighting.py RUN_DIR` |
| [leader_profile.py](leader_profile.py) | What does a leader standing on MOVE without a task late in the fight look like, against one walking? Stance, suppression, knowledge, sight, screening, followers and position in the squad. `python3 -I leader_profile.py LABEL RUN_DIR:head RUN_DIR:base ...` |
| [bounds.py](bounds.py) | How often does the advance-under-contact prototype (`claude/advance_under_contact`) bound, who, when, how far, where it lands and what follows? Counts cover tasks with the trigger `advance` from the owner-log events the observer already writes, so both builds run the same mission. Also the leader's lead over the squad per mission pair. `python3 -I bounds.py RUN_DIR [--list late\|all\|none]`; `--trigger 'incoming fire'` checks the reader on ordinary cover moves. |
| [episodes_alarm.py](episodes_alarm.py) | Arma's alarm, the leader's order and the hand-back record through each leader stall, from the squad line. `python3 -I episodes_alarm.py RUN_DIR base\|head` |
| [perf.py](perf.py) | The harness `PERF` line per mission: `fps`, `fpsmin`, `ratiomin`. `python3 -I perf.py RUN_DIR [--each]` |
| [controller_in_chromium.py](controller_in_chromium.py) | The replay controller assertions of `tools/test_teamfight_tools.py`, run in a headless Chromium where node is missing. Needs Docker and the `ghcr.io/flaresolverr/flaresolverr` image; runs without network. |

## Run the panels

From a checkout of `claude/teamfight_harness`. Each command is one big run of 13 to 15 minutes on a 32-thread host. Leave the checkout untouched until the runner has packed both missions: `ab` records the checkout's revision and dirty state at the start and aborts if it changes.

```sh
SC=broken_ground_24v24_w,broken_ground_24v24_e
python3 tools/run_tests.py ab --base 527e4d9 --head c95a855 -k bench_teamfight --scenario $SC \
  --repeat 5 -j 4 --fresh-missions --randomize-order --order-seed 20261223
```

`--repeat 5` with two scenarios gives ten mission pairs. `--repeat` starts every copy at once whatever `-j` says. Keep `--fresh-missions`: without it a worker runs several fights in one log, and `tools/teamfight_analysis.py` now rejects such a log.

## Read a run

```sh
R=.hemttout/test/ab/<run_id>
python3 tools/analyze_benchmarks.py $R
python3 tools/teamfight_analysis.py $R --report /tmp/paired.md --json /tmp/paired.json
python3 -I docs/research/probes/larger_fights_baseline/recount.py $R --json /tmp/recount.json
python3 tools/teamfight_replay.py $R --out /tmp/replay.html          # optional, about 7 MB
```

`recount.py` takes several run directories and reports each separately. On `ab1-e1a6bc5cdf23` (the 22 December panel, frozen under the main checkout's `tmp/field_handoff_9c64f6f/`) it gives the coordinator's recount figure for figure.

## Record layouts the recount relies on

Positional. The observer's version is the eighth element of `BTF_META`; logs without it are version 1. Every reader here takes both versions. Check `tools/test_harness/bcombat_test.VR/bench/teamfight_observer.sqf` before reading a run made with a later one.

- `BTF_TICK [t, squad index, [tuple, ...]]`, one line per squad and second, one tuple per soldier: 0 uid, 1 x, 2 y, 3 dir, 4 speed, 5 stance, 6 observer state, 7 command, 8 task, 9 suppression, 10 damage, 11 alive, 12 screened points, 13 sight opportunity, 14 personal sight, 15 perceived point, 16 expected destination.
- `BTF_SQBEH [t, [squad, ...]]`, from `b31b5ef`, one entry per squad in spawn order (A1, A2, A3, D1, D2, D3): 0 Arma's alarm (`combatBehaviour` of the group), 1 the leader's order (`combatBehaviour` of the leader, −1 if none), 2 living members ordered COMBAT, 3 living members, 4 whether the group holds the hand-back record `bcombat_combat_order` (0 or 1). Codes: CARELESS 0, SAFE 1, AWARE 2, COMBAT 3, STEALTH 4, other 5. A squad with no living member reads `[-1, -1, 0, 0, 0]`.
- `BTF_LEAD [second, time to 0.01 s, squad, leader, waypoint index, [[uid, his formLeader, his formationLeader, plan mode, assigned target, sight of that target, forced speed], ...]]`, version 2, one line per squad and frame, living soldiers only. The leader is the uid of `leader group`, −1 if none. Plan modes: 0 do not plan, 1 do not plan in formation, 2 leader planned (a destination of his own), 3 leader direct, 4 formation planned, 5 vehicle planned, 6 other. Sight is 0 to 100, −1 without a target. Forced speed −1 means free.
- Attackers are uids 0 to 23 and advance toward +y in both orientations. In version 1 the leader is not logged. `recount.real_leaders` rebuilds him from the leader-pause events; `recount.py`, `leader_profile.py` and `bounds.py` still take the lowest living uid, which was wrong in about 9% of squad-frames on v1.25 and 2% on master in `ab1-f6a503c2a9af`.
- `BTF_PERF`'s search fields read −1 unless the scenario times the cover searches (`broken_ground_24v24_searches_w`).
- Frames come about every 1.28 s at 30 fps and 1.14 s at 60. `aSustStp` counts eight half-second samples, which lasts about 5.1 s at 30 and 4.6 s at 60. Never compare its level across frame caps.

## Runs of this study

| Run | Base / head | Seed | Fixture |
| --- | --- | --- | --- |
| `ab1-f6a503c2a9af` | v1.25 `527e4d9` / master `c95a855` | 20261223 | `944039d` |
| `ab1-56e41edb9bf2` | master / master | 20261224 | `944039d` |
| `ab1-cde2b6ef98fa` | master `c95a855` / hand-back `28bd50b`, `--repeat 3` | 20261225 | `6f3fa60` |
| `ab1-c5369f37c142` | `5f6d839` / master `c95a855` | 20261226 | `6f3fa60` |
| `ab1-cfaf130d8e2b` | master `c95a855` / advance under contact `707a734` | 20261227 | `6f3fa60`, shared machine |
| `ab1-6011643155d6` | master `c95a855` / formation-refresh control `5e0656f`, `--repeat 3` | 20261228 | `6f3fa60`, shared machine |

The raw directories stay in the first study's worktree, ignored by Git: the first two under `.hemttout/test/ab/`, the other four under `tmp/runner/.hemttout/test/ab/` (a detached checkout of `6f3fa60`). Copy a run before the worktree is removed if it should outlive it.

The evening of 23 December, after the host's memory upgrade. Directories are relative to the main checkout, and `W` stands for `.claude/worktrees/agent-a5948a8db8696755f/tmp`.

| Run | Base / head | Cap | Seed | Pairs | Directory |
| --- | --- | ---: | --- | ---: | --- |
| `ab1-8555fe01baf0` | v1.25 / master, the coordinator's reference panel, observer 1 | 30 | 20270111 | 10 | `tmp/ov/runner_hs/.hemttout/test/ab/` |
| `ab1-f9be1517fd04` | the same | 60 | 20270112 | 10 | same |
| `ab1-c8d34a056de8` | master / master, the coordinator's same-build control, observer 1 | 30 | 20270113 | 10 | same |
| `ab1-c0f857f2c312` | the same | 60 | 20270114 | 10 | same |
| `ab1-ddcb1da8c53e` | v1.25 / master, observer 2 | 30 | 20270311 | 10 | `W/runner_new/.hemttout/test/ab/` |
| `ab1-c2d2978bc8f4` | the same | 60 | 20270312 | 10 | same |
| `ab1-ae013d18e4f8` | master / master with the hold limit at 25 m `c2518ba`, observer 2 | 30 | 20270511 | 10 | same |
| `ab1-161b3ff97716` | the same | 60 | 20270512 | 10 | same |
| `ab1-1124d144f0c0` | plain Arma `2e7063c` / master, observer 2 | 30 | 20270411 | 10 | `W/runner_off/.hemttout/test/ab/` |
| `ab1-e10d20edb2b3` | the same | 60 | 20270412 | 10 | same |
| `ab1-8e0a0abade74` | master / master, observer 1 | 60 | 20270301 | 6 | `W/runner_old/.hemttout/test/ab/` |
| `ab1-2e830a394da9` | master / master, observer 2 | 60 | 20270301 | 6 | `W/runner_new/.hemttout/test/ab/` |
| `ab1-7087aae34849` | first run of observer 2, `searches_w` | 30 | | 1 | same |
| `ab1-00ffb1cf3614`, `ab1-87e871ebff55` | frame-rate probe, 8 against 8 | 30, 60 | | 1 | `W/runner_probe/.hemttout/test/ab/` |
| `ab1-409c3e9e59c7`, `ab1-ce60b9070ce2` | frame-rate probe, 24 against 24 | 30, 60 | | 1 | same |
