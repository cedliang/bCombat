# What a soldier keeps when he changes machine

[Table and results](../../../plans/locality_audit.md) · [Test guide](../../../../tools/AGENTS.md)

These probes read a soldier's state on the server and on a Headless Client before, during and after a transfer. They run in the normal harness on the VR map and are in no suite. Build `d8aa46d`, engine 2.22, December 2026.

| File | Question |
| --- | --- |
| `test_probe_locality_states.sqf` | Fifteen states, one per soldier: which cross, which stay behind, which come back? Both directions, with bCombat and with its `Local` handler taken out. Is there a frame in which the locality has changed and the event has not come? |
| `test_probe_locality_fallback.sqf` | What does the danger FSM do when its soldier leaves during the fallback's pause? Needs `danger_trace.patch`, which only logs |
| `test_probe_locality_orders.sqf` | Do `moveTo`, `doWatch` and `doTarget` come back with the soldier, and for how long? With soldiers who never leave beside them |
| `test_probe_locality_actions.sqf` | The same for a real peek, a dash and a `moveTo` under `ATTACK` |
| `test_probe_locality_holdfire.sqf` | Does a `doFire` order survive the trip and a hold-fire order, and what ends it? Mostly soldiers who never leave |
| `locality_recorder.sqf` | Used by the first two on both machines. Writes a line whenever a soldier's state changes |
| `read_states.py` | Reads the log of the first: `python3 -I read_states.py LOG [state ...]` |

## Running a probe

Use a scratch worktree, so that nothing here is registered in the suite.

1. `git worktree add --detach tmp/probe <build>`
2. Copy the `.sqf` files into `tools/test_harness/bcombat_test.VR/tests/`.
3. Add each `test_*.sqf` to the list in `initServer.sqf` and to `HC_TESTS` in `tools/run_tests.py`.
4. For the fallback, `git apply docs/research/probes/locality_audit/danger_trace.patch`. It needs a build that still has the fallback, up to `ea2cb9d`.
5. `python3 tools/run_tests.py --hc -k probe_locality_states -j 1 --timeout 900 --save-log states.rpt`

## Reading the results

- In the states log, `on=` is the machine that wrote the line and `pass=` the machine the soldiers started on. `-engine` marks the passes without bCombat's handler. `cap` is the forced speed, `off` the disabled features, `tag` and `restore` are bCombat's stance notes.
- A soldier's own fight adds states of its own. In the `burst` rows a cap of 0 can be a new fire pause.
- A follower loses a weak stance within a frame or two, and an inhibit without a fire order is released in under a second. The probe renews these until the soldier leaves.
- A squad of two needs 4 to 9 s to change owner, longer than a peek's look. That is why the peek and the dash use lone soldiers.
- Outside an engine `ATTACK`, `moveTo` moves nobody, with or without a transfer. Its rows in the orders probe say nothing.

The states probe ran three times: twice with 0 script errors, once with an error in the recorder's own shot handler, since fixed. Its scenes were complete and are counted. The others passed with 0 script errors.
