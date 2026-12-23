# Handoff: frame-rate and clock audit

For the successor on branch `claude/frame_rate_audit`. The report is [frame_rate_audit.md](../../frame_rate_audit.md). Working notes, listing what was read and ruled sound, are in [frame_rate_audit_notes.md](../../frame_rate_audit_notes.md). The brief is `/home/ced/Projects/bCombat/tmp/ov/briefs/frame_rate_audit.md`, with its rules in `RULES_STATIC.md` beside it. Both are outside git. This was a code audit: no Arma server was started and none may be in this brief.

## Where it stands

- **Question.** What in bCombat, and in the CBA functions it calls, changes with the server frame rate or with the clock it reads? And what moves between 30 and 60?
- **Answer.** Almost all decisions are in mission time and hold from 20 to 170. Three mechanisms are not:
  1. CBA-timed callbacks judged on `time`. The cover retry has a 0.05 s margin and the landing review has none. Both are lost on a long frame.
  2. Route-planner attempts are effectively counted in frames and cut short by a re-ask after 0.15 s. Fewer answers are lost at 60–170 and more at 20–25.
  3. Everything paced by the maintenance sweep, whose length follows scheduler throughput per frame.

  Finding 5 needs checking: float32 `time` may combine with CBA's paused-game check to slow all CBA timers in long, high-fps missions.
- **Confidence.** The mechanisms are high: read in code. Their size and frequency in play are low: nothing was run. The step cap of about 0.1 s per frame is inferred from existing output.
- **Prediction.** The prediction of what shifts at 60 was **made blind**, committed in `1c485b0` (2026-12-23 15:53 +11:00) before any `claude/harness_speed` result was read. The results will be on branch `claude/harness_speed`, report `docs/research/harness_speed.md`. I have not read them. Score the prediction against them as the report's "What would refute this reading" says.
- **Report state.** Every section is written: answer, prediction, clocks table, ten ranked findings, statements on acceleration, pause and long frames, designs, inventory, tests and benchmarks, probes, and open questions. Only the probes remain, and they need a server.

## Results

| Claim | Evidence | Frame rate | Trust |
| --- | --- | --- | --- |
| The cover retry window is `time` [2.05, 4), scheduled 2.1 s ahead on CBA, and dropped silently if early | `addons/main/lib/task.sqf:1922-1943` | any | code |
| The landing review is scheduled after *d* on CBA, with `next = time + d`, and needs `time >= next` | `owner.sqf:955-961`, `initiative.sqf:247-254`, `voluntary.sqf:151-153` (third argument is the hold flag, not struck) | any | code |
| On an MP server and client, CBA adds the `diag_tickTime` delta only on frames where `time` changed. In SP it is × `accTime` | CBA 3.20.0.261124 `common/init_perFrameHandler.sqf:116-174`, unpacked in `tmp/cba/` | any | code |
| Delayed CBA handlers run on `diag_tickTime` and catch up after a long frame. Zero-delay handlers run every frame. `waitAndExecute` runs on `CBA_missionTime`. The `waitUntilAndExecute` timeout runs on `CBA_missionTime` | the same file, `:35-48`, `:57-96`; `fnc_waitAndExecute.sqf:31`; `fnc_waitUntilAndExecute.sqf:52,61`; `fnc_addPerFrameHandler.sqf` | any | code |
| `time` gains at most about 0.1 s in a long frame at 1× | Suite history `/home/ced/Projects/bCombat/.claude/worktrees/agent-a4cff2e9ebb371e0b/.hemttout/test/history.jsonl`: `test_alertness` sim 3.39 against real 5.03 (`ratiomin` 0.28, lag 0.13); `test_lof_safety` 23.23 against 24.25 (`fpsmin` 2.3); 4 tests at `fpsmin` 5.5–7.3 lost 0.01–0.06 s; 2 of 1,326 tests over 5 s fell below 0.98. Produced by `python3 -I perf_history.py <history.jsonl>` | 30 and about 950 | inferred from counted output; shared machine |
| Long frames are rare in the tests: 8 of 1,696 test runs had `fpsmin` < 10, and 18 of 1,801 had a lag over 0.1 | the same script and file | 30 (and the HC shard) | counted |
| A planner attempt gets about 3, 5, 9 and 26 useful frames at 20, 30, 60 and 170 | `route.sqf:128-130,150-151`, `task.sqf:2376-2381`, `route.sqf:100-122` (answer written to the old record) | — | code plus arithmetic |
| Route answers lost: 9 of 120 at 30, 4–5 of 120 at 62 | archive `tmp/bench_speed_6eb6de8/extracted/docs/research/benchmark_frame_rate.md` | 30, 62 | archive, another machine |
| The sweep runs every 3 s plus its own length; at most 2 position scans start per frame; the first reassessment is "late" after 3 s | `maintenance.sqf:187,331-347`, `position.sqf:137-141`, `task.sqf:1328-1330`; P(late) ≈ S/(3+S) | — | code; size inferred |
| The hop handler is per frame and on by default; it costs 0.057 ms a frame | `hop.sqf:821`, `config.sqf:471-475`, `docs/research/movement_execution.md#cost` | measured at one rate | code plus measured |
| The pre-run turn is 300°/s × `min(elapsed, diag_deltaTime, 0.05)`, capped at 12° | `hop.sqf:660-662,766`; archive turn delay 0.333 s at 30 and 0.553 s at 15 | below 25 | code and archive |
| The 24 against 24 observer steps `sleep 0.125`, so a sample comes about every 0.62 s and a replay frame every 1.25 s at 30 | `git show claude/teamfight_harness:tools/test_harness/bcombat_test.VR/bench/teamfight_observer.sqf`, line 1033 (copy in `tmp/teamfight_observer.sqf`) | 30 | code; the 1.25 s from that branch's report |

## Dead ends

- **Code fix.** I considered committing the cover-retry fix (schedule on a `time` condition) and dropped it. It changes reactive cover behaviour, needs Tier 3, and `test_attack_cover`, which covers the retry, already fails about 22% of the time for an unrelated reason. The design is in the report.
- **SP acceleration.** I tried to settle single-player acceleration from the archive. Its probes ran only MP `setAccTime`, so every single-player statement is from CBA's source.
- **History search.** I looked for landing-review or sweep timings in existing output. None is logged anywhere.

## What cost you time

- `hemtt utils pbo extract` extracts a single file. Use `hemtt utils pbo unpack <pbo> <dir>`.
- zsh treats `--include=*.sqf` as a glob and fails. Grep without it, or quote it.
- In `ls`, `ls` is aliased; use `command ls`.
- Some worktrees hold 60-fps results: `claude/harness_speed` is `agent-aa25ea32e0e6c4349`, and `agent-aac539b821c43d4aa/tmp/fps60` exists too. Keep away from both while the prediction is being scored.
- `diag_fpsMin` can exceed the test's mean `fps` in `PERF` (see `test_alertness`). The sampler runs only while mission time runs.

## Runs

None. This brief forbids starting a server. The probes are written in the report's "Probes to schedule", in order of value:

1. Step cap at 1×: 2 short missions.
2. Cover retry and landing review against a forced 0.3 s frame: about 4 missions; 20 trials an arm.
3. Route answers by frame at `idleFPSLimit` 20, 30, 45 and 60, plus the HC shard: 5 missions × 120 asks.
4. Sweep length in `bench_teamfight` at 30 and 60: 4 missions with a wrapper.
5. Float32 `time`: one line first. Then, only if it is positive, a 5 h idle soak of a server and HC pair.
6. Pre-run turn under uneven load: `bench_hop long_turn`, 2 arms × 6.

The probes are described, not implemented. None has a command yet. Each needs a small probe file under `docs/research/probes/frame_rate_audit/` and the research runner. Queue kind is ordinary, not `big`, except probe 4, which is `big`.

## The remaining plan

1. **Score the prediction** against `docs/research/harness_speed.md` and its raw runs. Record hits and misses in a new section of the report.
   - If any suite test fails at one cap in every run and passes at the other, find the mechanism. It is either a missed timing assumption or a frame-based mechanism I ruled sound (the notes list them).
   - If `bench_hop` `turn`/`inStride` move, finding 6 is wrong above 25 fps.
   - If the sustained-stop gap between master and v1.25 closes at 60, the stall is partly frame-paced. That would contradict finding 3's "size small" and needs probe 4 first.
2. **Run probe 1.** Its answer decides the hitch part of finding 1.
   - A cap near 0.1 s confirms it.
   - If `time` follows wall time in long frames, the hitch drop does not happen at 1×. Finding 1 then reduces to acceleration, plus the landing review's zero margin, which probe 2 tests.
3. **Run probe 5's one-line check.** If SQF arithmetic is not float32-quantized at 2^16, drop finding 5.
4. **Run probes 3 and 2.** If the cover retry or landing review is lost in probe 2's forced arm, write a fix plan following the report's designs; it is a behaviour change, so it needs a plan record and tests.
5. **Run probe 4** if the teamfight stall work wants to know whether 30 understates responsiveness.
6. **Then remove** `frame_rate_audit_notes.md` and this file's "remaining plan".

## Where I would doubt this work

- **The landing review.** The weakest inference is that it misses on ordinary frame jitter at high frame rates. That needs `time` and `CBA_missionTime` to disagree by part of a frame at 1×, which nothing measured shows. Probe 2's unforced arm at about 950 fps breaks it: zero misses there means only long frames and acceleration matter.
- **Finding 5.** It rests on two unverified premises: float32 `time`, and long missions.
- **The 0.1 s cap.** It is inferred from six rows of history. A probe-1 result showing `time` following wall time would weaken finding 1's hitch case.

## State

- **Branch.** `claude/frame_rate_audit` from `d7e1241`, pushed to origin. The tip is in the final commit message log.
  - `1c485b0` is the blind prediction.
  - `82eb847` is the notes.
- No other branches.
- **Worktree.** `/home/ced/Projects/bCombat/.claude/worktrees/agent-a8b9cd2ead861f903`. Its git-ignored `tmp/` holds:
  - `tmp/cba/`: CBA 3.20 unpacked from the test volume `bcombat_arma3_test` (find the PBO with `docker run --rm -v bcombat_arma3_test:/v:ro <a local image> find /v -name cba_common.pbo`, copy it out, then `hemtt utils pbo unpack`);
  - `tmp/teamfight_observer.sqf`.

  Nothing needed lies under `/tmp`. The scratchpad readers were replaced by the committed `perf_history.py`.
- **Raw output.** None of mine. The history read is in the suite-reliability worktree named above.
