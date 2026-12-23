# Handoff: long strides under Arma's alarm, 23 December 2026

**Finished, with a negative result.** The verdict, what is known about the mechanism, every table and the open checks are in the record, [`docs/plans/alarm_strides.md`](../../../plans/alarm_strides.md). This file says what is where.

## Branches and revisions

| What | Where |
| --- | --- |
| Work | `claude/alarm_strides`. The panel measured `f16d225`. Later commits change tests, probe readers and documentation only |
| Instrument, 10 s pause | `claude/alarm_strides_pause10` at `5d127f4`, local, never run in the panel, never to be merged |
| Panel base | master `c95a855` |
| Panel runner and observer | `claude/teamfight_harness` at `7f4778e` |

## Readers

All of them read logs and write nothing.

| File | Answers |
| --- | --- |
| [`fights.py`](fights.py) | Strides by phase of the fight, first refusals, the 10 s after a stride against a long stand and Arma's own set-off, for the leader and for his followers, cohesion, leader hits by activity. Attackers only |
| [`standing.py`](standing.py) | What a standing attacker is doing: fired, sees, round close by, far ahead, idle. Leader stalls and all standing time, by role and state, per pair. `--sustained` for stands of 4 s or more. Needs `recount.py` from `claude/teamfight_harness` (`--recount DIR`) |
| [`read.py`](read.py) | The engine probes: paths, walks, squads, cohesion, change of machine |

## Raw output

Ignored by git, on the machine that made it, under the worktree `/home/ced/Projects/bCombat/.claude/worktrees/agent-ab9cfc522408b246b`:

- Panel: `tmp/runner/.hemttout/test/ab/ab1-2a44d48093b9` (30 fps) and `ab1-a939ea782c81` (60 fps).
- Leash probe: `tmp/as/b3`. Suite, repeats and guard tests: `tmp/as/*.log`.
- The earlier probes `b1` and `h1` and the `bench_stride` run are in the first worktree, `agent-aac539b821c43d4aa`, `tmp/as` and `.hemttout/test/ab/ab1-60fcc0c52810`.

## Worth knowing before touching it again

- `formation_engaged` as merged holds every leader under the alarm, because Arma keeps a target for minutes. The alarm branch passes a lenient flag (`bcombat_fnc_target_holds`). Quiet strides keep the strict rule.
- In a test, `forgetTarget` before `reveal`, or the leader keeps an older belief he can see and is refused as engaged. Give the squad no ammunition and `enableAttack false`, or Arma sends the leader to attack. Allow several moments per case, since one in five gives no path.
- `disableAI "AUTOCOMBAT"` is local to the machine that set it.
- The decision log keeps the first refusal of each long stand, not every reason along the way.
- `run.py` drops a mission with any script error from rows.csv. `read.py` reads the RPTs instead.
