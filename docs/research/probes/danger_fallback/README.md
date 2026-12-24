# Who reaches the danger FSM's fallback

[Results](../../../plans/fallback_scope.md#who-is-left) · [Test guide](../../../../tools/AGENTS.md)

These probes run in the normal harness on the VR map and are in no suite. Engine 2.22, December 2026. The fallback was removed after them: on a later build the reach probe shows no signal at all, and holds only where bCombat itself runs the soldier.

| File | Question | Machine |
| --- | --- | --- |
| `test_probe_fallback_reach.sqf` | Which soldiers that bCombat does not run are held by the fallback's stop, or give its freeze signal? In which seats does the gesture show? | Server |
| `test_probe_fallback_zeus.sqf` | Does the engine run the danger FSM for a soldier under `remoteControl`, and after his release? | Server, then a Headless Client |

Both replace `bcombat_fnc_is_ai_unit` with a version that also counts. `danger.fsm` asks it whenever danger reaches it, and code called from an FSM sees the FSM's variables, so a call with `_dangerCause` in sight is the FSM's. The columns of a row are listed at the top of each file.

## Running

1. `git worktree add --detach tmp/probe <build>`, then `hemtt build --no-bin` there.
2. Copy both files into `tools/test_harness/bcombat_test.VR/tests/`, add them to `_tests` in `initServer.sqf`, and add `test_probe_fallback_zeus` to `HC_TESTS` in `tools/run_tests.py`.
3. `python3 tools/run_tests.py --no-build -k probe_fallback_reach --timeout 400 --save-log reach.rpt`, about two minutes.
4. `python3 tools/run_tests.py --no-build --hc -j 1 -k probe_fallback_zeus --timeout 560 --save-log zeus.rpt`, about four minutes.

The results are the lines with `INFO`.

## Traps met on the way

- `allowFleeing 1`, no courage and heavy losses to riflemen did not make a squad flee in 90 s. An enemy tank it could not hurt did within 6 to 12 s. With an enemy rifleman in view beside the tank, nobody fled.
- A soldier created into a group of another side keeps his class's side until `joinSilent`.
- A lone soldier turns to his formation direction. Without `setFormDir` he looked north and never saw the enemy.
