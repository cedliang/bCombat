# Cover moves under Arma's own attack order

For the [report](../../cover_under_attack.md). Everything runs in throwaway checkouts or missions. Nothing here is part of the addon or the test mission.

| File | What |
| --- | --- |
| `run.py`, `plans.json`, `server.sqf`, `lanes.sqf` | Controlled lanes: one soldier each, sent to cover under an `ATTACK` of a chosen age, distance and bearing, or without one. `lanes.sqf` describes the options |
| `read.py` | Reads the lanes: arrivals, first metre, time standing, plan changes, rounds |
| `candidates.sqf` | The two candidate remedies, as wrappers around bCombat's functions. "again" repeats the `moveTo` as soon as the plan leaves the spot. "pulse" interrupts the `ATTACK` at the start of every native leg the guards allow |
| `observe.sqf` | Log-only observer of every cover move, for benchmarks and tests. Gives no order |
| `fights.py` | Reads the observer: arrivals by how the move went, `--ends` by the state of the leader |

**Lanes.** `python3 docs/research/probes/cover_under_attack/run.py cand --missions 8 --fps 30,60 --jobs 2`, then `python3 -I read.py LOGS`. The plan `age` varies the age of the `ATTACK`, `cand` compares the candidates.

**Fights and the test.** Make a detached worktree of the build. Copy `observe.sqf` into `tools/test_harness/bcombat_test.VR` and load it in `initServer.sqf` right after `helpers.sqf`: `call compile preprocessFileLineNumbers "observe.sqf";`. For a candidate, copy `candidates.sqf` too and load it just before the observer, with `CUA_default = "again";` or `"pulse"` set first. Empty `cba_settings.sqf`, which forces 0.2 s bursts. Then run the test (`-k test_attack_cover`) or the benchmark (`ab --base a5bbf36 --head a5bbf36 --fresh-missions --randomize-order`) and read the logs with `python3 -I fights.py LOGS`.
