# Frame-rate audit: working notes

Working notes for [the frame-rate audit](frame_rate_audit.md), kept so that someone starting cold can continue. Remove this file when the report is complete. Branch `claude/frame_rate_audit` from `d7e1241`. The brief is `/home/ced/Projects/bCombat/tmp/ov/briefs/frame_rate_audit.md`, with the rules in `RULES_STATIC.md` beside it. No Arma server may be started.

## State

- **Prediction committed blind** in `1c485b0` (2026-12-23 15:53 +11:00), before any `claude/harness_speed` result was read. Do not edit the prediction section.
- **The report is written in full** (16:10 on 23 December). The README row is added. The successor's plan is in [the handoff](probes/frame_rate_audit/HANDOFF.md).
- No code fix was committed. The designs are in the report.

**Fully audited, do not re-read:**
- every file in `addons/main/lib/`;
- `addons/main/fsm/danger.fsm`, `config.sqf`, `config.cpp` and `XEH_preInit.sqf`/`XEH_postInit.sqf`;
- the CBA files listed below;
- the tests and benchmarks listed below.

**Not read:** every other test and benchmark file. They were searched for `diag_frameNo`, EachFrame and per-frame handlers, and every hit was read. Also not read: `docs/research/engine_knowledge.md`, beyond searching it for update cadence.

## Sources read

- **All of** `addons/main/lib/*.sqf`, `fsm/danger.fsm`, `config.sqf` (defaults), `XEH_*` (no clocks), `config.cpp` (`fsmDanger` only).
- **CBA 3.20.0.261124**, git `c17fa019995a469a60087249bbab6af9d162f539`, unpacked into this worktree's `tmp/cba/` (git-ignored) from the test volume's PBOs. To repeat: copy `cba_common.pbo` from the volume, then `hemtt utils pbo unpack`. Key lines are in `common/init_perFrameHandler.sqf`:
  - 35–41: delayed handlers. The ETA is checked against `diag_tickTime` and advanced as `ETA + delay`, so a long frame is followed by a burst of catch-up calls.
  - 46–48: zero-delay handlers, called every frame.
  - 57–70: `waitAndExecute`, which fires when `CBA_missionTime >=` the deadline.
  - 74–80: the next-frame double buffer.
  - 84–96: `waitUntilAndExecute`, whose condition is evaluated every frame.
  - 114–175: how `CBA_missionTime` advances. On an MP server and client it adds the `diag_tickTime` delta, and only on frames where `time != lastTime`. In SP it multiplies that delta by `accTime`.
  - Also: `fnc_waitAndExecute.sqf:31`, `fnc_waitUntilAndExecute.sqf:52,61` (the timeout runs on `CBA_missionTime`), `fnc_addPerFrameHandler.sqf` (zero-delay array; the first ETA is now).
- **Project docs:** `movement_execution.md:50-113` (engine steps a soldier 5–10 Hz at any fps; `setDestination` failure), `event_delivery.md:100-139` (second `CommandChanged` one local frame later, at 30 and about 950), `performance_profile.md` (`diag_deltaTime` equals the previous exit interval and can read 0 or 2×), `suite_reliability.md` (flaky tests and baseline rates).
- **The archive (data only):** `tmp/bench_speed_6eb6de8/extracted/docs/research/benchmark_frame_rate.md`, `time_acceleration.md`, and the probes `clock.sqf`, `timers.sqf` and `retry.sqf`.
- **The 24 against 24 observer**, `git show claude/teamfight_harness:tools/test_harness/bcombat_test.VR/bench/teamfight_observer.sqf`, copied to `tmp/teamfight_observer.sqf`. It runs `sleep 0.125` steps (line 1033) with four batches, so each soldier is sampled every 4 steps. The doc for it is `larger_fights_baseline.md` on that branch.
- **Tests and benchmarks read:** `helpers.sqf` (`BCT_waitUntil` has a wall deadline and polls in mission time), `hop_motion_helpers.sqf`, `test_hop_motion.sqf`, `bench_hop.sqf`, `bench_steady_travel.sqf`, `openings.sqf`, `bench_peek_return.sqf`, `bench_peek_arrival.sqf`, `bench_advance.sqf` (0.5 s samples), the `initServer.sqf` PERF sampler (lines 207–285), `test_steady_travel.sqf:245-262`, `test_cover_route.sqf:73`, `test_cover_launch.sqf:145`, `test_lof_safety.sqf:525` (time-based), `test_c3_hop_guards.sqf` G8 (per-frame max step of 1.15 m), and `test_bullet_sensor.sqf` (INFO only).
- **Existing output counted:** `/home/ced/Projects/bCombat/.claude/worktrees/agent-a4cff2e9ebb371e0b/.hemttout/test/history.jsonl` (suite reliability, all at 30, 1801 test rows). Readers are in the scratchpad, `perf.py` and `perf2.py`. They are trivial to rewrite: read `perf.fps`, `fpsmin`, `ratiomin`, `lag`, `sim` and `real`.
  - 8 of 1696 rows had `fpsmin` < 10.
  - 18 of 1801 had `lag` > 0.1.
  - Mission time fell behind wall time in two tests over 5 s: `test_alertness` sim 3.39 against real 5.03 (ratiomin 0.28, lag 0.13), and `test_lof_safety` 23.23 against 24.25 (fpsmin 2.3).
  - With `fpsmin` of 5.5–7.3, a test lost 0.01–0.06 s.
  - All of this is consistent with `time` advancing at most about 0.1 s in one frame at 1× (*inferred*; probe below).

## Ruled sound (class 6), with the reason

- Alert decay is closed form (`fsm.sqf:79-99`).
- `danger.fsm` timeouts are on `time`.
- Predicates caches and windows (`predicates.sqf`), hearing windows and cooldowns, `contact`, `voluntary`, `utility` (1 s reuse), `cover` reservations, `movement`, `grenade_evade`, and `event_handlers` stamps are all time-based. So are the grenade cooldowns, `geometry` freshness windows (1 s and 10 s), suppression recovery (gated by `next_recover` every about 1 s) and the incoming-bullet window (0.1 s, per bullet).
- The hop's running turn and arrival are paced by the soldier's own steps (`hop.sqf:854-861`, `899-904`). Braking is time-based.
- The owner's three-frame window (`owner.sqf:250,111,328,804,587,610`) is in frames, but the engine delivers in frames, so it holds at any rate.
- `test_steady_travel`'s planner check allows for both (`<= 7 frames || <= 0.2 s`).
- `cover_attack_check` (`task.sqf:1289-1320`) is mixed-clock but self-correcting: it re-checks `time` and reschedules with `min (_until - time)`.
- Pause in SP is safe everywhere: `time` and `CBA_missionTime` both stop, and delayed handlers keep firing but read the frozen `time`.
- `serverTime` and `accTime` are not used anywhere in `addons/`. `uiSleep` is not used either.

## Current ranking (to be refined while writing)

1. **Mixed clocks on any long frame or under acceleration.**
   - **Cover retry.** `task.sqf:1925-1928` sets a `time` window of [t+2.05, t+4), scheduled on the CBA clock at 2.1 s. The check at `task.sqf:1931-1943` exits silently if it arrives early, with a 0.05 s margin. On an MP server at 1×, any frame over about 0.15 s inside the wait drops it, because CBA adds the full wall delta while `time` gains only about 0.1. Under MP `setAccTime` it arrives late and is dropped (*archive*). In SP it is dropped when the step cap binds: 4× below 40 fps, 2× below 20 fps (*inferred*).
   - **Landing review**, zero margin. `owner.sqf:955-961` schedules `position_landing` after d seconds on CBA and sets `episode next = time + d`. `initiative.sqf:247` requires `time >= next`. Arriving early falls through to the next maintenance sweep, up to 3 s later. Jitter between the two clocks may matter even without hitches (*verify*).
   - **Early in mission time on a hitch:** `cover_expire` (`task.sqf:1469`) and the throw override restore (`task.sqf:1645-1652`).
   - **Benign:** the lean restore (`lean.sqf:211`, CBA timeout 2.5 against a 0.5 s `time` condition, opt-in) and `stride_adopt` (`stride.sqf:126-130`).
2. **Route planner attempt life.** The agent lives `time + 0.15 && diag_frameNo + 5` (`route.sqf:150-151`). `route_request` re-asks after 0.15 s without an answer (`route.sqf:126-129`). The steady-travel wait calls it every frame for 0.4 s (`task.sqf:2376-2381`).
   - An answer to a superseded request is written to the old record and lost.
   - Useful frames per attempt: about 3 at 20 fps, 5 at 30, 9 at 60 and 26 at 170.
   - *Archive*: lost 9 of 120 at 30 and 4–5 of 120 at 62.
   - So the real server at 60–170 loses fewer routes than any test at 30, and loses more at 20–25.
3. **Maintenance cadence** is `sleep 3` plus the sweep (`maintenance.sqf:331-347`). The sweep is scheduled, so its length follows scheduler throughput (about 3 ms a frame, *verify*) and the cap of at most 2 position scans per frame (`maintenance.sqf:187`, `position.sqf:137-141`). The sweep drives:
   - the hold release at max hold, through `task_rejoin` (`maintenance.sqf:259`, `task.sqf:1447`);
   - initiative and landing fall-backs;
   - strides, scout expiry, unstuck, and sight samples through `observe_focus`.

   The first cover reassessment must come within `3 min features_clock` of the cap (`task.sqf:1328-1330`), otherwise "late". P(late) is about S/(3+S), where S is the sweep's length. That means more lost reassessments on slow or crowded machines and fewer at 60–170.
4. **Per-frame cost on uncapped machines.** The real server uses `-limitFPS=1000`, and HCs run uncapped. The items:
   - the zero-delay hop handler, one per hopping soldier (`hop.sqf:821`; direct hop is on by default, `config.sqf:471-475`; 0.057 ms a frame per hop, from `movement_execution.md:101`);
   - per-frame `waitUntilAndExecute` conditions (`route.sqf:150`, `stride.sqf:77-85,126-130`, `lean.sqf:211`);
   - scheduled waits with no sleep (`task.sqf:2377-2381`, about 0.4 s of `route_request` every frame; `cover_wait_followers`, `task.sqf:2155-2179`, 0.25 s);
   - the catch-up bursts of delayed handlers after a long frame (suppression and burst at 0.1 s, LOF at 0.2 s, `suppression.sqf:1066,1072,1158`).

   Each is bounded by how many soldiers are doing it, and the cost per second scales with fps.
5. **Float32 `time` after a long mission, combined with CBA's paused-game check.** If the `time` scripts read does not change between two frames (frame shorter than the float32 grid of `time`: 3.9 ms after 9.1 h, 7.8 ms after 18.2 h, 15.6 ms after 36.4 h), CBA skips that frame's delta (`init_perFrameHandler.sqf:120-126`). `CBA_missionTime` would then run at about (frame time / grid) of real speed, and every CBA delay would stretch. At 170 fps after 36 h that is about 0.38, which pushes the 2.1 s retry past its 4 s window. On an HC at 500 fps the same happens after 9 h. Same-frame identity tests (`grenades.sqf:227`, `halt.sqf:136,139`) would also misfire. **Entirely *verify***: whether SQF `time` is float32-quantized, and the real server's mission length.
6. **Hop pre-run turn** (`hop.sqf:660-662`): 300°/s × `min(elapsed, diag_deltaTime, 0.05)`, capped at 12° a frame.
   - Below 25 fps the cap binds: 240°/s at 20. *Archive*: turn delay 0.333 s at 30 and 0.553 s at 15.
   - Taking the minimum with `diag_deltaTime` under-integrates under uneven frames (the field reads 0 or 2×).
   - Under acceleration the turn is paced by the frame, so it takes about 2× longer at 2× (*archive*).
7. **Delayed handlers follow wall time** (`diag_tickTime`). Under SP 4× they tick every 0.4 mission seconds, so suppression recovery is about 10–20% slower, and opt-in continuous line-of-fire checks come every 0.8 mission seconds. Catch-up bursts follow a long frame.
8. **Scheduled polls wake on frame boundaries.** `sleep 0.1` takes 0.133 s at 30, 0.1 at 60+, 0.1 at 20 and 0.2 at 10. `sleep 0.05` takes 0.067 at 30 and 0.05 at 60. Under a busy scheduler at low fps they are later still. This covers the cover-travel loop `task.sqf:2527-2716`, the fire loop `1742-1838`, peek, throw `2954-2991` and the hop wait `2343`. The effect is small.
9. **Stride AWARE borrow** (`stride.sqf:70-85`). It lasts until `PathCalculated` or 1 s, so it is a few frames: shorter in time at high fps. Probably harmless.
10. **Lean** (opt-in): `HitPart` is handled the next frame and `Penetrated` in the same frame (`lean.sqf:296,304`). This is frame ordering and holds at any rate if the engine delivers both in the same frame (*verify*).

## Designs to write (one paragraph each)

- **Cover retry:** schedule with `CBA_fnc_waitUntilAndExecute` on `time >= earliest` (the expiry is also on `time`). The cost is one comparison per pending retry per frame. A lesser fix: if the check arrives early, reschedule for `earliest - time` instead of exiting. That fixes hitches and the SP step cap, but not MP acceleration, where the callback is late.
- **Landing review:** pass "this is the landing callback" into `initiative_try`, or reschedule when early, instead of the zero-margin `time >= next`.
- **Route planner:** count an attempt's life in frames *and* time, and keep the old request alive (do not supersede it while its agent lives), or let a late answer to a superseded request for the same `pos` and `from` fill the new one.
- **Maintenance window:** measure "late" from the sweep that should have seen the cap (for example, record the sweep start time), not from the wall time since the cap.

## Probes to write down (none run)

1. **Step cap at 1×.** On a dedicated server, `-limitFPS` uncapped, with a client. Force single long frames of 0.2, 0.5 and 1.0 s with a busy unscheduled loop inside `isNil`. Log `time`, `CBA_missionTime` and `diag_tickTime` before and after, 5 repeats each. That gives the cap value.
2. **Cover retry under a forced 0.3 s frame** inside the 2.1 s wait, against a control. Count retries that run, over 20 trials each. Also SP is not possible on a dedicated server; the archive's MP `setAccTime` runner covers acceleration.
3. **Route answers by frame:** the frames from ask to `PathCalculated`, at caps of 20, 30, 45 and 60 (idleFPSLimit 20, 30, 45, 60), with 120 asks each. That gives the loss and the distribution in frames against time.
4. **Maintenance sweep length** in the 24 against 24 scene, at 30 and at 60: log the sweep's start and end `diag_tickTime` and `time`, and the count of "late" reassessments.
5. **Float32 time:** first `diag_log str ((65536 + 0.005) - 65536)` in any mission. Then a soak, if that shows quantization: a server and HC uncapped at about 950 fps for 5 h, logging every 60 s the deltas of `time`, `CBA_missionTime` and `diag_tickTime`. At 4.6 h the grid is 1.95 ms, so CBA would run at about 54% if the hypothesis holds.
6. **`diag_deltaTime` and the pre-run turn under uneven load:** `bench_hop long_turn` with and without a periodic 10 ms unscheduled load, at 60.

## Next action

Write the remaining sections of `frame_rate_audit.md` from the ranking above. Then add the inventory table (classes 1–5 listed; class 6 counted by file, using the counts below), the README row, the checks, the push and the hand-back.

Clock-reading lines per file. The pattern is `time` as a word, `diag_tickTime`, `diag_frameNo`, `diag_deltaTime`, `CBA_missionTime`, `serverTime`, `accTime`, `sleep`, `uiSleep`, `waitAndExecute`, `waitUntilAndExecute`, `addPerFrameHandler`, `execNextFrame` and `EachFrame`; 470 lines in all.

| File | Lines |
| --- | ---: |
| task | 155 |
| suppression | 49 |
| position | 26 |
| owner | 23 |
| debug | 21 |
| voluntary | 17 |
| predicates | 17 |
| geometry | 17 |
| lean | 16 |
| hop | 13 |
| stride | 12 |
| initiative | 11 |
| fsm | 11 |
| maintenance | 10 |
| utility, hearing, halt, event_handlers | 8 each |
| movement, grenades | 7 each |
| cover | 6 |
| route, grenade_evade, contact, `danger.fsm` | 5 each |
| `unit`, `weapons`, `XEH_*`, `config.cpp` | 0 |
