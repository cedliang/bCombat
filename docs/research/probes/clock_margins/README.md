# Replay: clocks, cover timers and route answers

Probes for the [frame-rate audit](../../frame_rate_audit.md#what-was-run-on-23-december-2026) and the [fix that followed](../../../plans/clock_margins.md). They run as tests of the ordinary runner, in a disposable checkout.

| File | What it does |
| --- | --- |
| [clock.sqf](clock.sqf) | Holds one frame for 0.05 to 1 s and records what it adds to each clock |
| [callbacks.sqf](callbacks.sqf) | Cover retries and landing reviews through the mod's own scheduling functions, without and with a long frame during the wait |
| [routes.sqf](routes.sqf) | Route requests in the open, eight at once, and in dense ground, against a planner that is left alive |
| [counter.sqf](counter.sqf) | Counts how often a test or benchmark reaches the two decisions, and how many came early. Pasted into the scene by hand |
| [common.sqf](common.sqf), [run_probe.sqf](run_probe.sqf) | Helpers and the test wrapper. With a client connected the probe runs on the server first, then on the client |
| [prepare.py](prepare.py) | Puts the probes and one revision's `addons/` into the checkout |

From the repository root, with `REV` the build to measure:

```sh
git worktree add --detach tmp/cm 7f4778e          # the first runner with --idle-fps
python3 docs/research/probes/clock_margins/prepare.py tmp/cm REV
cd tmp/cm && hemtt build --no-bin
python3 tools/run_tests.py --no-build --idle-fps 60 -j 1 -k test_cm_callbacks --timeout 700 --save-log cb60.rpt
python3 tools/run_tests.py --no-build --hc -j 1 -k test_cm_callbacks --timeout 1500 --save-log cbhc.rpt
grep -F '[CM]' cb60.rpt
```

- `test_cm_clock` takes about 1 minute, `test_cm_callbacks` 2, `test_cm_routes` 5. Double that with a client.
- `margin ms` is how much later than its earliest time a callback came, in mission time. A negative margin is a decision lost on `67a037c`.
- The counter was checked in the two tests. In `test_long_frame_retry` it reads 3 checks, 2 early on `67a037c` and none on the branch. In `test_long_frame_landing` it reads 2 landings, both early, and 1 landing, not early.
- A long frame is shared by the eight soldiers of a cycle. Count cycles, not soldiers, as independent: 15 an arm for the retry, 30 for the landing.
- `over life` in the route lines means longer than 0.15 s **and** more than 5 frames, which is when the mod deletes its planner.
