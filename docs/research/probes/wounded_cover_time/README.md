# Wounded soldiers and the time limit of a cover move

Measures for the [plan](../../../plans/wounded_cover_time.md). Everything runs in a throwaway checkout, so nothing here is part of the addon or the test mission.

| File | What |
| --- | --- |
| `observe.sqf` | Logs each cover move and follows, for 60 s, every soldier whose move reaches the ordinary limit. Gives no order |
| `read.py` | Compares the arms |

1. Make a detached worktree of the base. Copy `observe.sqf` into the test mission as `wct_observe.sqf`. In `initServer.sqf`, after `helpers.sqf`, add `WCT_wound = 0.5; call compile preprocessFileLineNumbers "wct_observe.sqf";`. `WCT_wound` is the share of soldiers whose legs are wounded when the fight starts, 0 for the fight as it is. Empty `cba_settings.sqf`, which forces 0.2 s bursts.
2. Make one local commit for each rule. Commit `2784518` holds both behind `bcombat_cover_wounded_time` in `addons/main/lib/task.sqf` (1 by distance, 2 by progress). What the branch ships is rule 2 alone.
3. Start two `ab` runs together, each with the base as `--base` and one rule as `--head`. That gives two copies of the reference at the same moment: `python3 tools/run_tests.py ab --base BASE --head RULE --fresh-missions --randomize-order --idle-fps 30 -k bench_teamfight --scenario broken_ground_24v24_w,broken_ground_24v24_e --repeat N -j 4`.
4. `python3 -I read.py ref1=RUN1:base ref2=RUN2:base distance=RUN1:head progress=RUN2:head`, where RUN is the folder in `.hemttout/test/ab/`.
