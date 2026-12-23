# How a soldier's skill reads back after a write

[Plan and results](../../../plans/skill_baseline.md) · [Test guide](../../../../tools/AGENTS.md)

These probes show what `skill` returns after `setSkill`, and what bCombat made of it up to v1.29. They run in the normal harness on the VR map and are in no suite. Engine build of December 2026, 2.22.

| File | Question | Machine |
| --- | --- | --- |
| `test_probe_skill_readback.sqf` | What does a read return after one write, by who writes, who reads and how many frames later? | Server, and a client when one is connected |
| `test_probe_skill_echo.sqf` | The same after writes in frames close together. Read the log with `python3 -I echo_table.py LOG` | Server, and a client when one is connected |
| `test_probe_skill_delay.sqf` | How long until a client gets its own write back, with either machine slowed? | Client |
| `test_probe_skill_client.sqf` | What does one suppression leave behind on each machine? Its part C is an early version of the handover probe | Both |
| `test_probe_skill_handover.sqf` | Can the old owner's last write arrive after the new owner's first? The rows named "silent" have a new owner who writes nothing | Both |
| `skill_watch.sqf` | In a fight, which calls move a soldier's normal skill? | Server |
| `test_hc_skill_fight_w.sqf`, `test_hc_skill_fight_e.sqf` | What does the fault do to a fight whose attackers belong to a client? | Client |

## Running a probe

Use a scratch worktree, so that nothing here is registered in the suite.

1. `git worktree add --detach tmp/probe <build>`. Check out `tools` from the commit that holds this folder if the build is older.
2. Copy the `.sqf` files into `tools/test_harness/bcombat_test.VR/tests/`.
3. Add each `test_*.sqf` to the list in `initServer.sqf`. Add those that need a client to `HC_TESTS` in `tools/run_tests.py`.
4. `python3 tools/run_tests.py --hc -k probe_skill_delay -j 1 --timeout 900 --save-log delay.rpt`. The results are the lines with `INFO`.

`skill_watch.sqf` goes into `bench/` instead. Load it in `bench_teamfight.sqf` after `teamfight_layouts.sqf`:

```sqf
call compile preprocessFileLineNumbers "bench\skill_watch.sqf";
```

Then run `run_tests.py ab -k bench_teamfight` as usual. Each mission's log has a line every 15 s with the calls and losses by caller, and the history of the soldier for each loss. The extra line changes the mission digest, so these runs do not compare with the standard panel.

The client fights run west and then east in one mission. A line every 30 s gives, for the attackers, `[living, lowered normal skill, mean normal skill, mean at the start, rounds, hits taken, client fps, detail distance]`, followed by the living defenders, their rounds, hits on them and the attackers' mean gain in metres.
