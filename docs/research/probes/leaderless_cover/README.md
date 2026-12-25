# Cover while a squad has no leader

Findings and design: [the plan](../../../plans/leaderless_cover.md). What the engine does in this time: [a squad whose leader has just died](../../leaderless_squad.md).

Use the [seeded Linux test environment](../../../../.agents/skills/bcombat-testing/SKILL.md) and a disposable worktree per build. [prepare.py](prepare.py) puts one probe into it, with the mod of the revision you name. The scaffolding is that of the [sweep and route probes](../sweep_and_routes/README.md).

```sh
git worktree add --detach tmp/new <branch>
python3 docs/research/probes/leaderless_cover/prepare.py tmp/new <hash> walk
cd tmp/new && hemtt build --no-bin
python3 tools/run_tests.py --no-build -j 1 --idle-fps 60 -k test_cm_routes --timeout 1500 --save-log walk.rpt     # or --hc
python3 docs/research/probes/leaderless_cover/walk_report.py walk.rpt
```

| Probe | Question | Build |
| --- | --- | --- |
| [lock.sqf](lock.sqf), [lock_report.py](lock_report.py) | Which lock holds a man in cover while nobody leads, and can he still turn and fire? | `9d67a09` |
| [snap.sqf](snap.sqf) | Under which lock does Arma set him back on his old path? Under every one | `9d67a09` |
| [snap_fix.sqf](snap_fix.sqf) | What done just before MOVE comes back prevents it? Put `LL_kinds = [...]` in front of the script to choose the cases | `9d67a09` |
| [walk.sqf](walk.sqf), [walk_report.py](walk_report.py) | Seven ways into cover around a leader's death: does he get there, is he there when the next leader is named, how far does he walk towards the dead man? | Branch and `9d67a09` |
| `dead_walk` of the [sweep probes](../sweep_and_routes/dead_walk.sqf) | The cases that showed the fault | Branch and `9d67a09` |

## Fights

[fights/run.py](fights/run.py) starts one fresh mission a wave: nine walking squads of six, each ambushed by three of Arma's own soldiers, at the shipped settings. Three of the nine have the leaderless cover, six are two copies of the reference, all in the same build. [fight.sqf](fights/fight.sqf) explains the arms and the `[LLF]` lines, [read.py](fights/read.py) compares them. The scene and the runner follow the first-contact arms of `claude/contact_posture`.

```sh
python3 docs/research/probes/leaderless_cover/fights/run.py 64 --range 80 --mode YELLOW --fps 60 --ref <hash> --out tmp/y80
python3 docs/research/probes/leaderless_cover/fights/read.py tmp/y80
```

After each hold noted, the scene looks 1 s and 5 s later whether the man still stands at the spot and still has the hold. That answers how many "holding" lines of the log are no hold at all.
