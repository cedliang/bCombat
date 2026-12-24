# What in bCombat depends on the frame rate or on which clock it reads

[Research queue](README.md) · Last updated 2026-12-23 · Code read at `d7e1241` · CBA 3.20.0.261124 (git `c17fa01`) from the PBOs of the test volume · The audit itself ran no server. [Its probes 1, 2 and 3](#what-was-run-on-23-december-2026) were run afterwards on `67a037c`, whose mod code is the same

## Answer

**Most of bCombat decides in mission time (`time`) and holds from 20 to 170 frames a second. The exceptions are the places where a CBA timer, a frame count or the script scheduler decides when something happens. None of them is exercised by tests at a steady 30.** Three are most likely to be changing play on a server at 60 to 170:

1. **Callbacks scheduled on the CBA clock but judged on `time`.** These are the reactive cover retry (`task.sqf:1925-1943`) and the landing review after a cover move (`owner.sqf:955-961` with `initiative.sqf:247-254`).
   - On a dedicated server the CBA clock follows wall time. `time` gains only about 0.1 s in a long frame. The 0.1 s figure is inferred from existing output and needs a probe to confirm.
   - The retry has a 0.05 s margin. It is silently dropped if any frame in its 2.1 s wait lasts more than about 0.15 s.
   - The landing review has no margin at all. If the callback lands a hair early on `time`, the review waits for the next maintenance sweep, up to 3 s later. With zero margin, sub-frame disagreement between the clocks may be enough. That would happen more often the higher the frame rate (*verify*).
   - Tests at 30 almost never see a long frame. In the suite study's history, 8 of 1,696 test runs recorded a minimum frame rate under 10, which means a frame of more than 0.1 s. A loaded persistent mission does see them.
2. **Route answers are lost less often at 60 to 170 than in any test at 30, and more often at 20 to 25.** The planner gets a fresh request after 0.15 s without an answer. An answer to the superseded request is written where nobody reads it (`route.sqf:126-151`, `task.sqf:2376-2381`). Answers come within a few frames. An attempt therefore has about 3 frames at 20 fps, 5 at 30, 9 at 60 and 26 at 170. The archive counted 9 lost in 120 at 30 and 4 or 5 at 62. The steady walk to cover under fire depends on these answers.
3. **Everything the maintenance sweep paces comes round sooner at 60 to 170.** The sweep runs every 3 s plus its own length. Its length follows the scheduler's throughput per frame and a cap of two position scans per frame (`maintenance.sqf:187,331-347`). The sweep releases holds at their cap, gives initiative and strides their turn, and has 3 s to catch the first cover reassessment before it is lost as "late" (`task.sqf:1328-1330`). In a crowded fight at 30 fps these decisions come later than on a server at 60 to 170. How much later has not been measured.

Also in the ranked findings below:
- Per-frame cost, which scales with the frame rate on uncapped machines (many dedicated servers and their Headless Clients).
- A possible slowdown of every CBA timer once a mission has run for many hours at a high frame rate. It is entirely *verify*.
- The hop's turn before the run, which slows below 25 fps and under acceleration.
- The wall-paced CBA handlers.
- Scheduled polls.
- Frame-counted windows that are sound.

**Single-player pause is safe.** Every clock the mod uses either stops or is read against `time`, which stops. **Time acceleration is not entirely safe, but nothing breaks.**
- At 2× with 20 or more frames a second, and at 4× with 40 or more, the CBA delays follow mission time and the retry works.
- Below those rates the engine's per-frame cap on simulated time binds, CBA runs ahead of `time`, and the retry is dropped (*inferred*).
- At any acceleration:
  - Turns before a direct hop take about 2× (at 2×) or 4× (at 4×) as long in mission time. The archive measured this at 2× in multiplayer.
  - Suppression recovery is a little slower.
  - The opt-in continuous line-of-fire check samples 2× or 4× less often per mission second.
- **A server frame of 0.5 s:**
  - It drops every cover retry waiting at that moment.
  - It sends every landing review waiting at that moment to the next sweep.
  - It runs the CBA handlers in a burst of up to five calls over the next frames.
  - It leaves the CBA clock 0.4 s ahead of `time` for good.

## What was run on 23 December 2026

The ranked findings below stand as written from the code. This section says what the first three probes made of them. Builds: the mod of `67a037c` (v1.29; the same code as `d7e1241`), runner `7f4778e`. [Probes](probes/clock_margins/), one mission a row.

| Finding | Status | In short |
| --- | --- | --- |
| [1. Callbacks timed by CBA and judged on `time`](#1-callbacks-timed-by-cba-and-judged-on-time) | **Reproduced**, server and Headless Client | One frame of 0.2 s loses every cover retry waiting at that moment and sends every landing review to the sweep. A fast server also puts off some reviews without a long frame, 15 in a hundred at 837 fps. [Fixed](../plans/clock_margins.md) |
| [2. Route-planner attempts](#2-route-planner-attempts-are-counted-in-frames-and-superseded-after-015-s) | **Reproduced at 20 and 25, and in dense ground from 20 to 60. Refuted for clean lanes at 30 and above** | Below about 33 fps an answer can arrive after its request was replaced. In dense ground the planner itself needs longer than it lives, up to 60 fps. Measured, not changed |
| [3. The maintenance sweep's pace](#3-the-maintenance-sweep-paces-many-decisions-and-its-length-follows-the-frame-rate) | Not run | Pacing, not a fault |
| [4. Per-frame work](#4-per-frame-work-scales-with-the-frame-rate-on-uncapped-machines) | Not run | |
| [5. Slower CBA timers in a long mission](#5-a-long-mission-may-slow-every-cba-timer-at-high-frame-rates-verify) | Not run, still *verify* | Only the first premise holds: SQF arithmetic is float32 |
| [6. The turn before a hop](#6-the-turn-before-a-direct-hop-slows-below-25-fps-under-uneven-load-and-under-acceleration) | Not run | One input confirmed: `diag_deltaTime` reads 0 in the frame after a long one |
| 7 to 10 | Not run | |

**The long-frame statements** under [a server whose frame time spikes to 0.5 s](#acceleration-pause-and-a-long-frame) are confirmed for the clocks, the retry and the review. It is not a separate fault: it is finding 1 with a longer frame. The lead of 0.4 s that the CBA clock keeps is real and harmless by itself.

### The clocks

One frame held for a given length by a busy loop, six of each length from 0.05 to 1 s.

| Machine | Frames of 0.12 s or more | `time` gained | `CBA_missionTime`, `serverTime`, `diag_tickTime` gained |
| --- | ---: | --- | --- |
| Server, no client, 62 fps | 36 | 100 ms in 36 of 36 | The whole length |
| Server with a client, uncapped (about 930 fps) | 36 | 100 ms in 36 of 36 | The whole length |
| Headless Client, engine default (about 50 fps) | 36 | 100 ms in 36 of 36 | The whole length |

Up to 0.1 s all four clocks agree. Nothing is caught up in the following half second. `(65536 + 0.005) - 65536` gives 0.0078, so SQF numbers are float32.

### The cover retry and the landing review

Eight soldiers a cycle through the mod's own scheduling functions. Every other condition of the retry is stubbed to hold. An arm has 15 long frames for the retry and 30 for the review. **The long frames are the independent trials**: the eight soldiers of a cycle meet the same one.

| Machine | Long frame | Retries acted on | Reviews called too early |
| --- | --- | ---: | ---: |
| Server, 30 fps | None | 120 of 120 | 2 of 240, by at most 0.8 ms |
| | 0.2 s | **0 of 120** (15 long frames) | **240 of 240** (30 long frames) |
| | 0.5 s | **0 of 120** (15) | **240 of 240** (30) |
| Server, 60 fps | None | 120 of 120 | 5 of 240, by at most 0.8 ms |
| | 0.2 s | **0 of 120** (15) | **240 of 240** (30) |
| | 0.5 s | **0 of 120** (15) | **240 of 240** (30) |
| Server with a client, uncapped (837 fps) | None | 120 of 120 | **36 of 240**, by at most 0.8 ms |
| | 0.2 s | **0 of 120** (15) | **240 of 240** (30) |
| | 0.5 s | **0 of 120** (15) | **240 of 240** (30) |
| Headless Client, engine default (45 fps) | None | 120 of 120 | 2 of 240, by at most 0.5 ms |
| | 0.2 s | **0 of 120** (15) | **240 of 240** (30) |
| | 0.5 s | **0 of 120** (15) | **240 of 240** (30) |

**The review's zero margin costs something without any long frame, and more the faster the server.** The clocks differ by a fraction of a millisecond, and the callback comes within one frame of its time. So one or two reviews in a hundred came too early at 28 to 57 fps, and 15 in a hundred at 837. The rates are those measured over the arm, long frames included.

### Route answers

Every walk is asked twice from the same spot: through `route_request`, polled as the walk under fire polls it, and with `calculatePath` alone, waiting 3 s and deleting nobody. 120 walks a scene and rate. *Open*: 14 and 40 m round one or two walls. *Crowd*: the same, eight askers in one frame. *Dense*: 196 seeded houses, sheds, containers and walls on a 10 m grid, runs of 8 to 55 m whose straight lane is blocked, the same runs at every rate.

| Frames a second | Walks without an answer in 0.4 s: open | Crowd | Dense | Answers to a replaced request: open | Crowd | Dense |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 20 | **27 of 120** | 23 | **34** | 55 of 175 requests | 39 of 172 | 43 of 195 |
| 25 | **15** | 8 | **27** | 30 of 150 | 16 of 146 | 18 of 178 |
| 30 | 0 | 0 | **23** | 0 of 120 | 4 of 155 | 15 of 167 |
| 49, Headless Client | 0 | 0 | **15** | 0 of 120 | 0 of 137 | 0 of 150 |
| 60 | 0 | 0 | **15** | 0 of 120 | 0 of 120 | 0 of 150 |
| 866, client connected | 0 | 0 | 1 | 0 of 120 | 0 of 120 | 0 of 122 |

| Frames a second | Dense, planner left alive: longer than its life of 0.15 s and 5 frames | Longer than the wait of 0.4 s | Never | Frames to the answer, median / 90% / longest | Longest |
| ---: | ---: | ---: | ---: | --- | ---: |
| 20 | 23 of 120 | 14 | 1 | 2 / 12 / 20 | 0.95 s |
| 25 | 25 of 120 | 14 | 1 | 2 / 13 / 20 | 0.76 s |
| 30 | 23 of 120 | 9 | 1 | 2 / 12 / 20 | 0.63 s |
| 49, Headless Client | 14 of 120 | 1 | 1 | 2 / 11 / 21 | 0.40 s |
| 60 | 14 of 120 | 0 | 1 | 2 / 12 / 20 | 0.31 s |
| 866, client connected | 0 of 120 | 0 | 1 | 2 / 19 / 40 | 0.06 s |

- **The answer takes a number of frames, not a time.** From 20 to 60 fps the same runs need the same 2, 12 and 20 frames. In the open it is 3, 5 and at most 5. Only at 866 fps does it take more frames, and there they are over in 60 ms.
- **Two losses, one below the other.**
  1. *At 20 and 25 the request is replaced after 0.15 s, which is three to four frames, while its planner still lives.* The planner answered every request in the open, and up to a third of the answers went to a request nobody read.
  2. *In dense ground the planner needs up to 20 frames and lives for 5 to 9.* That happens at every rate a loaded server runs at, and does not go away at 60.
- **What it costs.** A walk without an answer has stood for 0.4 s and then falls back to the engine's `doMove`.
- **The candidate, not built: count the planner's life in frames.** Replace a request only when its planner is deleted, and let it live for at least about 20 frames. In the open the first half alone should remove the loss at 20 and 25, since no answer took more than 5 frames. In dense ground a life as long as the 0.4 s wait could answer all but 15 walks at 20 and 25, 10 at 30 and 1 at 60 (*inferred* from the second table). The price is a planner that stands on the spot for longer and, if the wait grows too, a soldier who stands for longer: 20 frames are 1 s at 20 fps. `claude/route_planner_agent` replaces `calculatePath` with another agent, keeps the same life, and changes the same lines, so the choice belongs with that branch. Its agent should be timed in the same scene first.
- **A correction to the "9 lost in 120 at 30" quoted below.** The other machine's count came through a planner of class `VirtualMan_F` from that branch, not through master's `calculatePath`. The table above is master's own.

### How often it happens in play

**Open.** The effect of a long frame is certain, but how often a live server has one while a retry (2.1 s) or a review (0.5 to 0.9 s) is waiting is not known. No live server has been measured. The test servers have next to none: 8 of 1,696 test runs had a frame of more than 0.1 s.

The two decisions are also rare in the scenes measured. Four 24 against 24 missions of 150 s had one retry asked for and two landing reviews, and twelve `travel_ambush` missions had none ([counts](../plans/clock_margins.md#fights)). Whether missions with other orders have more is not known.

A server owner could settle it with a few lines on the server and on every Headless Client, for an evening. The frame that matters is one of more than 0.15 s for the retry, and of more than 0.1 s for the review. Tested on a server without a client, with three forced frames of 0.12, 0.2 and 0.5 s: it reported 3, 2 and 0.5 s.

```sqf
MyLongFrames = [diag_tickTime, 0, 0, 0, diag_tickTime];
addMissionEventHandler ["EachFrame", {
	private _now = diag_tickTime;
	private _step = _now - (MyLongFrames select 0);
	MyLongFrames set [0, _now];
	if (_step > 0.1) then { MyLongFrames set [1, (MyLongFrames select 1) + 1]; };
	if (_step > 0.15) then { MyLongFrames set [2, (MyLongFrames select 2) + 1]; };
	MyLongFrames set [3, _step max (MyLongFrames select 3)];
	if (_now - (MyLongFrames select 4) >= 60) then {
		diag_log format ["long frames in 60 s: over 0.1 s %1, over 0.15 s %2, longest %3 s, fps %4, players %5, local AI %6",
			MyLongFrames select 1, MyLongFrames select 2, MyLongFrames select 3, diag_fps, count allPlayers, { local _x } count allUnits];
		MyLongFrames = [_now, 0, 0, 0, _now];
	};
}];
```

With *n* such frames a minute at random moments, a retry meets at least one with probability 1 − e^(−2.1 *n* / 60): 3% at one a minute, 30% at ten. Saving, spawning and joins come in bursts, so the log should be read against the fights.

## Prediction for 30 against 60

This section was written and committed before reading any result of `claude/harness_speed`. It turns that run into a test of the reading below. The findings, inventory and probes follow in later sections.

**Assumed conditions.** The no-client shards and benchmark servers move from the idle cap of 30 (about 30.1 fps) to 60 (about 62 fps, from the archive study's own measurements). Builds, host and scenes are the same, and the Headless Client shard keeps running uncapped unless stated. Labels: *code* means read in the code, *archive* means counted in the study from another machine (`tmp/bench_speed_6eb6de8/extracted/docs/research/benchmark_frame_rate.md`), *inferred* means reasoned from code and engine facts, and *guess* means low confidence.

### The suite

| Test or line | At 30 | Expected at 60 | Why |
| --- | --- | --- | --- |
| Pass or fail, every test | — | **Same pattern within noise.** No test should fail at 60 in every run and pass at 30, or the reverse. `test_attack_cover` should still fail about one full run in five. `test_c3_hop_guards` G8 and `test_hc_locality`'s hand-back walk should stay rare at both caps | The decision logic is in mission time (`time`). The engine moves a soldier 5 to 10 times a second at any frame rate ([movement execution](movement_execution.md#turning-on-the-run)). The frame-count assertions I found allow for 60 (below). *Inferred* |
| `PERF` `fps` | 30.1 | 61–63 | *archive* |
| `PERF` `lag`, the overshoot of the sampler's `sleep 0.5` | 0.03 typical | **0.02 typical**, one frame | A scheduled script wakes on the first frame past its time. *code* `initServer.sqf` sampler |
| `PERF` `sim`/`real` and `ratiomin` | 1.00 / 0.95–1.0 | Unchanged | Tests are paced by mission time |
| `test_steady_travel` planner agent without an answer | 5 frames, 0.167 s | **9–10 frames, 0.150–0.167 s.** Still passes, through the `<= 0.2 s` branch | The agent lives 0.15 s and at least 5 frames. *code* `route.sqf:151`, test line 255 |
| `test_hop_motion`, `test_c3_direct_hop` | Pass | Pass. "Limit the largest turn in one frame" (`peak <= 12.01`) has more margin, since a frame's turn halves | The pre-run turn is 300° a second times the frame time, capped at 0.05 s and 12°. *code* `hop.sqf:660-662` |
| `test_cover_route`, `test_cover_launch`, `test_hc_locality` waits of more than 3 frames | 4 frames, 0.13 s | 4 frames, 0.067 s, with no effect on the result | The engine sends the second `CommandChanged` one local frame after the order, at 30 and at about 950 ([event delivery](event_delivery.md#orders-on-a-stable-owner)) |
| `test_bullet_sensor` `minBulletDist` (INFO only) | — | Smaller on average | An EachFrame sample of a bullet crossing 35 m in about 0.04 s |
| Route-dependent cover tests | — | No visible change in three runs. If anything, fewer fall-backs | Fewer route answers lost at 60 (below) |

**If the Headless Client shard is capped at 60**, its eight tests should pass the same way. Waits counted in frames become about 16 times longer in time (four frames take about 4 ms at 950 and 67 ms at 60) with no effect. Route answers would be lost at the 60 rate (about 4 in 120) instead of almost never. That could slow `test_hc_steady_travel` and `test_hc_cover_launch` a little but not fail them. *Inferred.*

**Suite wall time** should not change by more than a few percent on an unsaturated host. Each test runs in mission time. Each server costs about 37% more CPU (*archive*), which can show only if the host is near saturation.

### Benchmarks

| Benchmark and measure | At 30 | Expected at 60 | Why |
| --- | --- | --- | --- |
| `bench_steady_travel` `travel_ambush`, same build: `made` | — | **+1 to +3 points** | *archive*: 73.1 → 76.0% (parent), 94.6 → 96.4% (merged). Fewer route answers lost |
| … `slow` (walks of 8 s or more) | — | **−2 to −5 points** | *archive*: 42.1 → 37.1%, 11.6 → 7.1% |
| … `timedOut` | — | Same within ±1 point | *archive*: 18.9 → 18.4%, 0.6 → 0.4% |
| … `stops` per squad, `still` | — | `stops` same, `still` −1 to −2 points | *archive*: 3.21 → 3.08 and 0.29 → 0.29; 39.5 → 38.3%, 32.0 → 30.0% |
| Positive control `72629aa` against `c95a855` on `travel_ambush` | Gain about +21 points | **Same sign, within ±3 points of the gain at 30** | *archive*: +21.5 at 30, +20.4 at 60 |
| `bench_steady_travel` scripted scenes: `wall` | Small counts | **About double wherever it is not zero** | It counts frames with the body centre inside a wall. The body moves only on the soldier's own steps, so each step's position is seen by twice as many frames. *code* bench line 92 |
| … `first` (time to the first 0.4 m) | — | Up to one frame (0.02 s) shorter | Sampled once a frame |
| … `arrived`, `took`, `still`, `longest`, `seen`, `exposedFor` | — | Hold within noise | Summed in seconds of mission time each frame |
| `bench_hop` `turnFrames` | `long_turn` about 14 | **About 28–29.** Doubles in every scene with a turn | A frame count. *archive*: 14, 23 and 29 at 30, 50 and 60 |
| … `peak` (largest change in one frame) | About 10° on a pre-run turn | **About 5°** on pre-run turns. Straight and running scenes stay at 2° or less | 300° a second times 1/60 s |
| … `delay` (time to the first animation request) | `long_turn` about 0.43–0.45 s | Same in seconds. `0` stays `0`. Other short delays up to 0.017 s shorter | *archive* |
| … `turn`, `inStride`, `gap`, `duration`, `miss`, `drift` | — | Hold | Totals in degrees, metres and seconds. Running turns are paced by the soldier's steps. *code* `hop.sqf:854-861` |
| `openings.sqf` (`bench_close_awareness`, `bench_halt_cover`): `firstFrames`, `againFrames` | — | **About double** | Frames elapsed in a phase of fixed mission time. *code* `openings.sqf:44,67` |
| … `firstOpen`, `firstSight`, `firstKnow`, `firstAim`, `firstAssign`, `firstTask` and the same for `again` | — | About 0.01 s shorter on average, otherwise the same | The loop polls with `sleep 0.05`, which takes two frames (0.067 s) at 30 and three (0.05 s) at 60 |
| `bench_peek_return` frame-stamped events (`[PEEK-ISSUE]` lines) | — | `sync` and `clear` hold. A gap between two events in frames doubles if time sets it, and stays at one frame if the engine's delivery sets it | *code* bench lines 67, 114, 119 |
| Benchmarks sampled every 0.5 s of mission time (`bench_advance`, `bench_contact`, `bench_stride`, `bench_cover_hold` at 0.1 s) | — | Shares hold. Same-build spread about as at 30 | A fixed sample count in mission time |
| Cost measures in ms (`scanMS`, `tickMS`, `position_trace`, `bench_smoke_cost`) | — | Hold per call. Higher only under host contention | Work per call does not depend on the frame rate |

### The 24 against 24 assault (`bench_teamfight`, from `claude/teamfight_harness`)

These have the least support. Most are guesses.

| Measure | At 30 | Expected at 60 | Why |
| --- | --- | --- | --- |
| Can it hold 60? | 30.1 mean, frame time 42 ms at the 95th percentile | **Not flat.** Mean 50–60, lowest during the first contact. Frame time 20–30 ms at the 95th percentile and 40 ms or more at the 99th | *guess*. The slow frames at 30 come from work, and the same work at 60 leaves less room |
| Observer replay frame interval | About 1.25 s (113–127 frames in 150 s) | **About 1.10–1.15 s (130–140 frames)** | `sleep 0.125` takes 4 to 5 frames at 30 (0.133–0.167 s) and 8 to 9 at 60 (0.133–0.150 s). *code* `teamfight_observer.sqf:1033` |
| Sustained stops (8 samples running) | v1.25 0.29, master 0.39 | **Up on both builds by +0.01 to +0.03**. Master still higher in at least 8 of 10 pairs, with a difference of +0.07 to +0.12 | Eight samples last about 5 s at 30 and about 4.5 s at 60, so shorter stops count. The stall itself is set in mission time |
| Leader stall seconds (10 s or more, destination over 25 m) | 232 / 769 s | Master still higher in at least 8 of 10 pairs | Seconds of mission time. Nothing frame-based reaches the leader on MOVE without a task |
| Cover moves with 2 m of progress in 4 s, landings screened | 0.82 / 0.87 on master | Hold or rise slightly on master | Fewer route answers lost |
| Cover moves abandoned per mission | 11.4 on master | Hold or fall slightly on master | The same |
| Share in a recorded cover hold, early in the fight | 0.30 on master | Hold, or rise by 0.01–0.02 | The first reassessment is lost as "late" less often when the maintenance sweep is shorter (finding below). *guess* on the size |

### What would refute this reading

- Any suite test that fails in all three runs at one cap and passes in all three at the other. That would be either a timing assumption I missed or a frame-based mechanism I classed as safe.
- `bench_hop` `delay` changing by more than a frame, or `turn` and `inStride` changing at all. That would mean the pre-run or running turn depends on the frame rate above 25.
- The `travel_ambush` change going the other way from the archive's.
- The master-against-v1.25 gap in sustained stops halving or closing at 60. That would say the stall is partly paced by frames, which nothing in the code read suggests.

## Question and scope

The mod has been tested at two server frame rates. A dedicated server with no client is held at 30. With a Headless Client connected it runs uncapped, at about 950. A loaded persistent server with three Headless Clients logged a median of 70 over three days: 52 to 60 under heavy load, with a range of 22 to 170. This audit asks which mechanisms in the mod, and in the CBA functions it calls, change their meaning with the frame rate or with the clock they read. It also asks what a player or mission would see at which rates, and which test and benchmark measures move with the frame rate without the mod changing.

This is a reading of code only. No server was started. Where only a run can settle a question, the probe is written down below. Out of scope: client rendering, vehicles and anything outside `addons/main` and the CBA functions it calls.

Labels used throughout:
- **code**: read at the file and line given.
- **counted**: counted from existing output, with the path and the denominator.
- **archive**: counted by the study from another machine (its reports `benchmark_frame_rate.md` and `time_acceleration.md`, read as data; not in this repository).
- **inferred**: reasoned from the above.
- ***verify***: assumed and not confirmed.

## Sources and method

- Every file in `addons/main/lib/`, plus `fsm/danger.fsm`, `config.sqf`, `config.cpp` and `XEH_preInit.sqf`/`XEH_postInit.sqf`. The last three have no clocks; `config.cpp` hooks only `fsmDanger` and XEH. `serverTime`, `accTime` and `uiSleep` appear nowhere in `addons/`.
- **CBA 3.20.0.261124**, built from git `c17fa019995a469a60087249bbab6af9d162f539`. It was unpacked from `cba_common.pbo` in the test volume `bcombat_arma3_test` into this worktree's ignored `tmp/cba/` with `hemtt utils pbo unpack`. Paths below are relative to CBA's `addons/`. The relevant files are:
  - `common/init_perFrameHandler.sqf`
  - `common/fnc_addPerFrameHandler.sqf`
  - `common/fnc_waitAndExecute.sqf`
  - `common/fnc_waitUntilAndExecute.sqf`
- Project research:
  - [movement execution](movement_execution.md): the engine moves a soldier 5 to 10 times a second at any frame rate; `setDestination` failed above 30.
  - [event delivery](event_delivery.md#orders-on-a-stable-owner): `CommandChanged` arrives one local frame after the order.
  - [performance profile](performance_profile.md#which-interval-matches): `diag_deltaTime` can read 0 or twice the interval.
  - [suite reliability](suite_reliability.md)
- The archive's `benchmark_frame_rate.md` and `time_acceleration.md`, with the probes `clock.sqf`, `timers.sqf` and `retry.sqf`. These were read, not run.
- **Existing output**: `.claude/worktrees/agent-a4cff2e9ebb371e0b/.hemttout/test/history.jsonl` (ignored by Git), read with [perf_history.py](probes/frame_rate_audit/perf_history.py). It is the [suite reliability study](suite_reliability.md)'s history: 1,801 test rows, every no-client shard at 30.1. I used the `PERF` fields `fps`, `fpsmin`, `ratiomin`, `lag`, `sim` and `real`.
- The 24 against 24 observer, from `git show claude/teamfight_harness:tools/test_harness/bcombat_test.VR/bench/teamfight_observer.sqf`.
- Counts of clock-reading lines per file were made with `grep -cE` for `time` as a word, `diag_tickTime`, `diag_frameNo`, `diag_deltaTime`, `CBA_missionTime`, `serverTime`, `accTime`, `sleep`, `uiSleep`, `waitAndExecute`, `waitUntilAndExecute`, `addPerFrameHandler`, `execNextFrame` and `EachFrame`.

## How each clock behaves

From the CBA source (code) and the project's engine probes. "Long frame" means one server frame of 0.5 s at 1×.

| Clock or timer | Follows | 20 fps against 170 fps | SP pause | SP 2× or 4× | MP `setAccTime` | One long frame |
| --- | --- | --- | --- | --- | --- | --- |
| `time` | Mission time | Same rate | Stops | Faster, but at most about 0.1 s a frame (*archive* at 4×) | Faster (*archive*) | Gains only about 0.1 s (*inferred*, below) |
| `CBA_missionTime`, MP server and client (`init_perFrameHandler.sqf:116-163`) | The `diag_tickTime` delta, added only on frames where `time` changed | Same rate | — | — | Wall time, so it falls behind `time` | Gains 0.5 s |
| `CBA_missionTime`, SP (`:166-174`) | The `diag_tickTime` delta × `accTime`, added only on frames where `time` changed | Same rate | Stops | Follows `time` until the per-frame cap binds, then runs ahead | — | Gains 0.5 s |
| `diag_tickTime` | Wall time since the process started | Same | Runs | Wall | Wall | Gains 0.5 s |
| `diag_frameNo` | Frames | 8.5× as many at 170 | Runs if frames are drawn (*verify*) | Frames | Frames | Gains 1 |
| `diag_deltaTime` | The previous frame's exit interval; can read 0 or 2× under uneven load ([profile](performance_profile.md#which-interval-matches)) | 50 ms against 6 ms | — | Wall, not mission (*inferred* from the archive's turn timing) | Wall | Reads the frame before |
| `sleep x`, scheduled | Mission time. Wakes on the first frame past *x*, within the scheduler's share of each frame (about 3 ms, *verify*) | `sleep 0.1` takes 0.1 s; at 30 it takes 0.133 s | Stops | Mission | Mission | Wakes after the frame only if *x* has passed in `time` |
| CBA handler with a delay (`:35-41`) | `diag_tickTime`. The next ETA is the last ETA plus the delay | Same cadence, quantised to frames | Keeps firing; the mod reads the frozen `time` | Wall: 2× or 4× fewer calls per mission second | Wall (*archive*: 0.1 s every 0.199 mission seconds at 2×) | Catch-up burst of about 0.5 s ÷ delay calls on consecutive frames |
| CBA handler with zero delay (`:46-48`, `fnc_addPerFrameHandler`) | Every frame | 8.5× the calls per second at 170 | Every frame | Every frame | Every frame | One call |
| `CBA_fnc_waitAndExecute` (`fnc_waitAndExecute.sqf:31`, `:57-70`) | `CBA_missionTime` | Same, quantised to frames | Stops | As `CBA_missionTime` | Wall | Fires up to 0.4 s early by `time` |
| `CBA_fnc_waitUntilAndExecute` (`:84-96`, `fnc_waitUntilAndExecute.sqf:52,61`) | Condition every frame; timeout on `CBA_missionTime` | 8.5× the evaluations at 170 | Condition still evaluated if frames run (*verify*); the mod's conditions read the frozen `time` | As `CBA_missionTime` | Wall timeout | One evaluation |
| `CBA_fnc_execNextFrame` (`:74-80`) | The next frame | — | — | — | — | — |

**`time` and a long frame.** At 1× the engine appears to cap how much simulated time one frame may add. The suite study's history (counted, 1,801 rows) shows mission time falling behind wall time only in tests with long frames:
- `test_alertness`: 3.39 s simulated against 5.03 s real, `ratiomin` 0.28, sleep overshoot 0.13 s.
- `test_lof_safety`: 23.23 against 24.25, minimum frame rate 2.3.
- `test_formation_refresh`: 27.27 against 27.62, minimum frame rate 2.6.
- Four tests with minimum frame rates of 5.5 to 7.3 lost 0.01 to 0.06 s each.

Every other test over 5 s kept sim/real at 0.98 or above (the median was 1.00). That fits a cap near 0.1 s a frame, the value the archive saw at 4×. It does not fix the value: *verify* with probe 1.

## Ranked findings

### 1. Callbacks timed by CBA and judged on `time`

> **Reproduced, 23 December 2026**, on the server and on a Headless Client. [Counts](#the-cover-retry-and-the-landing-review). Fixed in [two cover decisions that a long frame can lose](../plans/clock_margins.md).

**Mechanism** (code).
- **The cover retry.** `bcombat_fnc_cover_retry_schedule` gives a soldier under the engine's ATTACK, whose first reactive cover leg failed, one more chance (`task.sqf:1922-1929`).
  - It stores the window `[time + 2.05, time + 4)` and schedules the check 2.1 s ahead on `CBA_missionTime`.
  - The check clears the token first. It then exits without a trace unless `time >= _earliest && time < _expiry` (`task.sqf:1931-1943`).
  - So the CBA clock may run ahead of `time` by at most 0.05 s, plus the overshoot to the next frame, during the 2.1 s wait.
- **The landing review.** `cover_hold_begin` schedules `position_landing` after 0.48 to 0.88 s on CBA. It records `episode next = time + d` with the same *d* (`owner.sqf:955-961`).
  - The callback calls `initiative_try` with the hold flag, not the struck flag.
  - There `_review` needs `time >= next` (`initiative.sqf:247-254`).
  - The margin is zero. An early callback does nothing, and the review waits for the next maintenance sweep, up to 3 s plus the sweep's length later.
  - The 0.48 to 0.88 s figure is the [successive cover](../plans/successive_cover.md) design: "a new landing gets one earlier callback at 0.48–0.88 s".
- **The others are harmless.** `cover_expire` (`task.sqf:1469`) and the throw override restore (`task.sqf:1645-1652`) take their delay from `time` and fire on CBA, so a long frame makes them end early by the same amount. `cover_attack_check` (`task.sqf:1289-1320`, first call at `owner.sqf:968`) re-reads `time` and reschedules itself, so it corrects itself.

**What a player or mission sees.**
- On a multiplayer server at 1×, `CBA_missionTime` adds each frame's full wall delta. `time` gains at most about 0.1 s in a frame (above).
- One frame longer than about 0.15 s inside the wait, or several of 0.12 s, drops the cover retry. A soldier then stays standing under the engine's ATTACK where the retry would have moved him.
- The same frame sends every pending landing review to the next sweep. After a cover move he stays put for up to three more seconds before considering the next position.
- Long frames are rare in the tests at 30 (8 of 1,696 test runs had a minimum frame rate under 10, counted). They are common in large persistent missions: saving, spawning and joins (*inferred*; no live server's frame-time tail has been measured).
- At the base frame rate itself the retry is unaffected. The archive saw it fire at 2.12 s at 1× and at 15 fps.
- For the landing review, any sub-frame disagreement between the two clocks may also be enough. The chance of that grows as frames get shorter, because the CBA callback's overshoot past *d* is less than one frame: under 6 ms at 170, against 33 ms at 30. Whether `time` and the CBA clock disagree within a frame at 1× is *verify*.
- Under MP `setAccTime` the retry arrives late and is dropped: at 4.2 s at 2× and 6.4 s at 4× (*archive*).

**Confidence.** High for the mechanism (code) and for MP acceleration (archive). Medium for long frames, since the step cap is inferred from output. Unknown for how often a live server has long frames, and for the jitter.

**Probe.** Probes 1 and 2.

### 2. Route-planner attempts are counted in frames and superseded after 0.15 s

> **Reproduced in part, 23 December 2026.** At 20 and 25 fps answers arrive after their request was replaced. At 30 and 60 in clean lanes none is lost. In dense ground the planner's life is too short from 20 to 60. [Counts](#route-answers). Not changed: to be decided with `claude/route_planner_agent`.

**Mechanism** (code).
- `bcombat_fnc_route_request` asks `calculatePath` through a planner agent (`route.sqf:124-152`).
- The agent is deleted once `time >= ask + 0.15` **and** `diag_frameNo >= ask + 5` (`route.sqf:150-151`).
- A request without an answer is reused for 0.15 s. After that the next call builds a new request (`route.sqf:128-130`).
- Under fire, the cover task polls `route_request` every frame for up to 0.4 s (`task.sqf:2376-2381`, `bcombat_route_answer_time` at `route.sqf:40`).
- An answer to a superseded request is written into the old record (`route.sqf:100-122`) and never read.
- So an attempt's useful life is the frames until `time` reaches 0.15 s, whichever agent still lives: about 3 frames at 20 fps, 5 at 30, 9 at 60 and 26 at 170.
- The 0.4 s wait allows about 8, 12, 24 and 68 frames over two or three attempts.
- The comment at `route.sqf:37` says answers come "within a few frames (0.13 s at most in VR probes at 30 to 144 frames a second)". At 30 that is four frames.

**What is seen.**
- The archive counted lost route answers at 9 of 120 at 30 and 4 or 5 of 120 at 62. Fewer frames per attempt lose more answers, so the answer time is counted in frames, not seconds (*inferred*).
- At 60 to 170 the steady walk under fire gets its route more often than in any test at 30. This is the likeliest reason the archive's `travel_ambush` slow walks fell from 42 to 37% (parent) and from 11.6 to 7.1% (merged) at 60.
- At 20 to 25 fps an attempt has three or four frames. Fewer routes arrive than at 30, and more soldiers fall back to the engine's doMove, which under fire often stops in the open ([movement execution](movement_execution.md)).
- The 5-frame floor protects only a caller that does not poll. This caller polls, so the 0.15 s re-ask decides.

**Confidence.** High for the mechanism. Medium for the frame dependence of answers (two archive counts).

**Probe.** Probe 3.

### 3. The maintenance sweep paces many decisions, and its length follows the frame rate

> Not run. It is pacing, and no fix is planned.

**Mechanism** (code).
- One scheduled loop runs `maintenance_tick` over all local soldiers, then sleeps `bcombat_features_clock` (3 s by default, 0.5 to 10, `config.sqf:86-95`; loop at `maintenance.sqf:331-347`).
- The sweep is scheduled code. Its length S follows the scheduler's share of each frame, about 3 ms (*verify*), and a forced yield whenever two position scans have already started this frame (`maintenance.sqf:187`, `position.sqf:137-141`).
- The sweep is what notices most expiries:
  - the hold release when the cap passes (`maintenance.sqf:244-268` → `task_rejoin`, "max hold reached", `task.sqf:1447`);
  - the fall-back for a missed landing review (finding 1);
  - initiative and strides (`maintenance.sqf:285-288`), scout expiry and unstuck;
  - `observe_focus` sight samples (`maintenance.sqf:211-213`).
- The first reassessment of a hold must come within `3 min features_clock` seconds of its cap, or it is spent as "late" (`task.sqf:1328-1330`). The sweep meets a given soldier once every 3 + S seconds, so P(late) is about S/(3 + S) (*inferred*).

**What is seen.**
- At 60 to 170 the sweep is short, and these decisions come close to every 3 s.
- In a crowded fight at 30, and more so at 20, the sweep stretches. Position scans alone need half a frame per scanning soldier, so 0.4 s for 24 scans at 30.
- The result is later hold releases and initiative, and more reassessments lost as "late".
- A Headless Client with many soldiers at a low frame rate is the worst case.
- The size of S in a 24 against 24 fight has never been measured. Earlier single-scene timing put sweeps at 3 to 35 ms ([perceived evidence](../plans/perceived_evidence.md)).

**Confidence.** High for the direction. Unknown for the size.

**Probe.** Probe 4.

### 4. Per-frame work scales with the frame rate on uncapped machines

> Not run.

**Mechanism** (code).
- **The direct hop.** It is on by default (`config.sqf:471-475`) and adds a zero-delay handler per hopping soldier (`hop.sqf:821`). That costs 0.057 ms a frame plus `setVectorDir` on frames with a correction (`hop.sqf:671-672`; [cost](movement_execution.md#cost)).
- **CBA conditions evaluated every frame:**
  - the planner agent's deletion (`route.sqf:150`);
  - the stride's AWARE borrow, for up to 1 s (`stride.sqf:77-85`);
  - adoption after a locality change, for up to 10 s (`stride.sqf:126-130`);
  - the opt-in lean restore, for up to 2.5 s (`lean.sqf:211`).
- **Scheduled waits with no sleep:**
  - the route wait, which calls `route_request` every frame for up to 0.4 s (`task.sqf:2376-2381`);
  - the leader's wait for followers, 0.25 s (`task.sqf:2155-2179`).
- **CBA's catch-up after a long frame.** The suppression and burst handlers (0.1 s) and the line-of-fire handler (0.2 s; `suppression.sqf:1066,1072,1158`) run up to five and two times on consecutive frames.
- Every item is bounded by how many soldiers are doing it at that moment, and none persists.

**What is seen.** No change of decisions, since all of these read `time`. The cost per second rises with the frame rate: 5.7 times at 170 against 30. The loaded server above runs with `-limitFPS=1000`, and its Headless Clients, which own most of its AI, presumably run uncapped too (*verify*).
- **The hop:** 0.057 ms × 170 frames is about 10 ms a second per hopping soldier. Twenty hopping at once at 170 would take about 20% of a core.
- **Self-limiting:** the frame rate falls until the cost fits.

**Confidence.** High for the mechanism. The cost per call was measured at one rate.

**Probe.** Probe 6 covers the hop. The rest needs no probe unless a profile shows it.

### 5. A long mission may slow every CBA timer at high frame rates (*verify*)

> Not run, still *verify*. SQF arithmetic is float32 (measured 23 December 2026), which is only the first premise.

**Mechanism.**
- SQF numbers are 32-bit floats (*verify*), so the `time` scripts read has a grid:
  - 3.9 ms after 2^15 s (9.1 h);
  - 7.8 ms after 18.2 h;
  - 15.6 ms after 36.4 h.
- When a frame is shorter than that grid, consecutive frames can read the same `time`.
- CBA adds a frame's tickTime delta to `CBA_missionTime` only when `time` changed. It still advances `lastTickTime` (`init_perFrameHandler.sqf:120-126`, code). The skipped frames' time is lost.
- `CBA_missionTime` would then run at about (frame time ÷ grid) of real speed. Every `waitAndExecute` delay and `waitUntilAndExecute` timeout would stretch by the inverse.
- Examples (*inferred*):
  - At 170 fps after 18 h: about 0.76 of real speed.
  - At 170 fps after 36 h: about 0.38. The 2.1 s cover retry would land after its 4 s window and be dropped.
  - On a client at 500 fps: about 0.51 after 9 h.
- The same-frame tests `time != _now` (`halt.sqf:136,139`) and `time == …` (`grenades.sqf:227`) would treat frames that differ as the same frame.

**What is seen, if true.** Nothing in a mission restarted every few hours. In a mission left running for a day on a fast machine, reactions scheduled through CBA would slow, and some would be dropped. CBA's own users would be affected too, not only bCombat.

**Confidence.** Low. Both premises are *verify*: that scripts see a float32 `time`, and that missions run that long on live servers.

**Probe.** Probe 5. Its first step is one line in any mission.

### 6. The turn before a direct hop slows below 25 fps, under uneven load and under acceleration

> Not run. `diag_deltaTime` did read 0 in the frame after a long one (measured 23 December 2026).

**Mechanism** (code). Before the run, each frame turns `300° × min(time since the last turn, diag_deltaTime, 0.05 s)`, at most 12° (`hop.sqf:660-662`; the start value is at `hop.sqf:766`).
- Once he is running, the turn is paced by his own steps. `stepTime` is the time between changes of `getUnitMovesInfo`, capped at 0.2 s, with a fallback after 0.25 s (`hop.sqf:854-861`). Arrival is judged on a step's progress (`hop.sqf:899-904`). Both are sound.
- The 12° cap binds below 25 fps: 240°/s at 20 and 180°/s at 15.
- Taking the minimum with `diag_deltaTime` loses turning whenever that field reads less than the real interval. It reads 0 at times under uneven load ([profile](performance_profile.md#which-interval-matches)).
- `diag_deltaTime` appears to follow wall time, so under acceleration the turn takes 2× or 4× as long in mission time.

**What is seen.**
- A soldier about to dash to cover turns on the spot more slowly at 15 to 20 fps. The archive measured the hop turn delay at 0.333 s at 30 and 0.553 s at 15.
- On a busy server with uneven frames the turn is a little slower than designed (*inferred*; size unknown).
- From 25 to 170 on even frames the turn is the same speed.

**Confidence.** High for the mechanism and for low frame rates (archive). Low for the size of the uneven-load effect.

**Probe.** Probe 6.

### 7. The delayed CBA handlers follow wall time

> Not run.

**Mechanism** (code). The suppression handler (0.1 s), the burst handler (0.1 s) and the opt-in line-of-fire handler (0.2 s) are paced by `diag_tickTime` (`init_perFrameHandler.sqf:35-41`). Their logic reads `time`:
- recovery is gated once a mission second by `next_recover` (`suppression.sqf:997-1062`);
- line-of-fire clearance needs 0.2 mission seconds clear (`suppression.sqf:1405`);
- bursts end on a `time` deadline.

**What is seen.**
- At 1× nothing, at any frame rate from 10 up.
- At SP 4× the handlers tick every 0.4 mission seconds:
  - recovery steps land on a 0.4 s grid, so recovery is about 10 to 20% slower;
  - the opt-in line-of-fire check samples every 0.8 mission seconds;
  - bursts end up to 0.4 s late.
- After a long frame, the handlers burst on consecutive frames (finding 4).

**Confidence.** High.

### 8. Scheduled polls wake on frame boundaries

> Not run.

**Mechanism** (code). The cover-travel loop and the fire, peek and throw loops sleep 0.1 s, 0.05 s or 0.3 s in mission time:
- cover travel: `task.sqf:2529-2716`;
- fire: `task.sqf:1746-1838`;
- peek: `task.sqf:3132-3252`;
- throw: `task.sqf:2956-2991`;
- hop wait: `task.sqf:2342-2343`.

Their decisions are in `time`:
- progress counts once he has moved 0.4 m;
- the snap check comes at 1.5 or 2.5 s and repeats every 0.5 s;
- the travel deadline.

**What is seen.** The checks come every 0.133 s at 30 and 0.1 s at 60 and above, and still 0.1 s at 20. Reactions inside a task (arrival, a blocked walk, peek abort) are about 0.03 s quicker on average at 60 than at 30. Below 10 fps, or with the scheduler saturated, they are later. None of this is large.

**Confidence.** High for the mechanism. The size is small by construction.

### 9. Windows counted in frames that are sound

> Not run.

These are the owner's window of three frames, the stride's AWARE borrow, the lean's next-frame handling and the hop's first stride.

**The owner's window.**
- `bcombat_owner_own_frames = 3` tells bCombat's own `CommandChanged` from a new order (`owner.sqf:250`, stamped at `:111`, read at `:328`, `:804`, `:587`, `:610`).
- The engine sends the second notification one local frame after the order, at 30 and at about 950 ([event delivery](event_delivery.md#orders-on-a-stable-owner)).
- The window is therefore right at any rate, though it is only 18 ms at 170.
- `owner_move_order` issues and notes in one frame (`directCall`, `owner.sqf:604-620`).

**The other three.**
- The stride borrows AWARE until `PathCalculated` or 1 s (`stride.sqf:70-85`). At high frame rates the borrow ends sooner in time, which is harmless.
- The opt-in lean handles `HitPart` on the next frame and `Penetrated` in the same frame (`lean.sqf:296,304`). This is sound if the engine sends both in the same frame (*verify*).
- The hop gives its first stride in the frame that disables MOVE (`hop.sqf:812-818`).

None needs a change.

**Confidence.** High for the owner window (measured). Medium for the rest.

### 10. Everything else is sound

> Not run.

These decisions are in mission time and do not depend on the frame rate:
- alert decay, in closed form (`fsm.sqf:79-99`);
- the danger FSM's timeouts (`danger.fsm`);
- caches and windows in `predicates`;
- hearing windows and cooldowns;
- contact, voluntary positioning and utility (with its 1 s reuse);
- cover reservations;
- grenade cooldowns and freshness;
- geometry's sight windows of 1 s and 10 s (`geometry.sqf:135,291,428`);
- the incoming-bullet window of 0.1 s, one event per bullet (`suppression.sqf:454-560`);
- the position episode cadence (`position.sqf:265`).

Whether the engine refreshes a target's sighting stamp at a rate that follows the frame rate is *verify*. That would move `sight_fix`'s 1 s window.

## Acceleration, pause and a long frame

**Single-player pause is safe.**
- `time` stops.
- `CBA_missionTime` adds nothing while `time` is unchanged, so `waitAndExecute` and the `waitUntilAndExecute` timeouts stop.
- Scheduled `sleep` stops.
- The delayed CBA handlers keep running on wall time, but every one reads the frozen `time` and does nothing.
- The hop's handler computes no elapsed time and so does not turn.
- After the pause no handler catches up, because their ETAs kept advancing.

**Single-player acceleration is mostly safe.**
- In single player `CBA_missionTime` multiplies the wall delta by `accTime` (`init_perFrameHandler.sqf:166-174`). It follows `time` as long as the engine does not cap a frame's simulated time.
- The archive saw the cap near 0.1 s a frame at 4×. So the cap binds at 4× below 40 fps and at 2× below 20 fps.
- Above those rates the cover retry, the landing review and every other CBA delay work as at 1×.
- Below them, `CBA_missionTime` runs ahead of `time`, and the retry and landing reviews fail as after a long frame (*inferred*; the archive measured only multiplayer `setAccTime`).
- At any acceleration:
  - the pre-run hop turn takes 2× or 4× as long in mission time (archive, at 2× in MP);
  - suppression recovery is 10 to 20% slower at 4×;
  - the opt-in line-of-fire check samples 4× less often per mission second;
  - the maintenance sweep gets a quarter of the scheduler time per mission second, so it lasts longer in mission time.
- Nothing is left stuck and nothing errors: a player sees slower turns and slightly slower recovery.

**Multiplayer `setAccTime`** is not safe for the cover retry (archive). Every CBA delay follows wall time, so a 2.1 s retry lands at 4.2 mission seconds at 2× and is dropped.

**A server whose frame time spikes to 0.5 s** (MP, 1×):
- `time` gains about 0.1 s. `CBA_missionTime` and `diag_tickTime` gain 0.5 s.
- `CBA_missionTime` then runs 0.4 s ahead of `time`, permanently. That is harmless in itself, since every delay is relative.
- Every `waitAndExecute` waiting at that moment fires up to 0.4 s early by `time`:
  - pending cover retries are dropped;
  - pending landing reviews go to the next sweep;
  - cover-hold extensions and throw overrides end 0.4 s early;
  - the attack-check chain corrects itself.
- The 0.1 s CBA handlers run on each of the next five frames and the 0.2 s handler on two. With `time` hardly moved, they do little work, but all of it lands in the frames just after the spike.
- The hop's handler turns at most 12° in that frame, and its step logic caps a step at 0.2 s. Neither overshoots.
- Frame-counted windows treat the spike as one frame, which is correct.

## Designs that do not depend on the frame rate

> **23 December 2026.** The cover retry and the landing review were [built](../plans/clock_margins.md) as a wait on `time` for both callbacks. The retry's upper limit of 4 s went with it. The route planner was [measured and left](#route-answers). The reassessment window was not touched.

**The cover retry.**
- Judge the window on the clock that schedules it. Make it a condition on `time`: `CBA_fnc_waitUntilAndExecute` with `time >= earliest` as the condition and the existing check as the statement, the check keeping its `time < expiry` test.
- The cost is one comparison per pending retry per frame for 2 s. There is at most one retry per soldier, and few at once.
- The retry then happens 2.05 mission seconds after the failure under long frames, the single-player cap and multiplayer acceleration alike.
- The smaller change is to reschedule for `earliest - time` when the check arrives early, instead of clearing the token and exiting. That covers long frames and the single-player cap, but not multiplayer acceleration, where the callback is late.
- A test would extend `test_attack_cover`'s retry case. Force one frame of 0.3 s inside the wait, with a long loop in `isNil`, and require the reconsideration. Not implemented and not run.

**The landing review.**
- Make the callback itself the permission. Pass the landing case into `initiative_try` so that `_review` holds for the episode whose callback this is, or check `isEqualRef` on the hold, which the callback already does.
- Alternatively, reschedule when `time < next`.
- Either removes the zero-margin comparison between clocks.
- Keep `next` for the maintenance path, which is on `time` already.

**The route planner.**
- Keep a request alive while its agent lives, and let a late answer fill the request the caller is now polling when it is for the same goal from within 1 m.
- Count the attempt in frames as well as time. For example, re-ask after `max(0.15 s, 6 frames)` and delete the agent after `max(0.15 s, 8 frames)`. That gives at least the answer time the comment cites (four frames at 30) at every rate.
- Alternatively, re-ask on time alone but carry every outstanding agent's answer into the newest request.

**The reassessment window.** Measure "late" from the sweep that should have seen the cap, for example from a time stamp the sweep takes as it starts, not from wall time since the cap. Lateness would then mean "a sweep was missed", whatever the sweep's length.

## Inventory

Classes:
1. Counts frames or accumulates per frame.
2. A coarse fixed-interval poll.
3. Races the engine within one frame or a few.
4. Mixes clocks.
5. Costs per frame.
6. Sound.

Class 6 is listed only where the contrast matters. File and line are at `d7e1241`.

| File and line | Governs | Clock or counter | Constant and origin | Class |
| --- | --- | --- | --- | --- |
| `task.sqf:1925-1928`, `1931-1943` | Reactive cover retry under engine ATTACK | `time` window, CBA `waitAndExecute` | 2.05–4 s window, 2.1 s delay; no origin recorded | 4 |
| `owner.sqf:955-961`, `initiative.sqf:247-254` | Landing review after a cover move | CBA delay *d*, `time >= time + d` | *d* = 0.48–0.88 s ([successive cover](../plans/successive_cover.md)) | 4 |
| `task.sqf:1469` | End of a hold extension | Delay from `time`, fired on CBA | Cap + 10 s (`task.sqf:23`) | 4, harmless |
| `task.sqf:1645-1652` | Throw override kept for a late `FiredMan` | Delay from `time`, fired on CBA | 2 s | 4, harmless |
| `task.sqf:1289-1320`, `owner.sqf:968` | Cover pause during engine ATTACK | CBA delays 0.5/0.2 s, `time` deadlines | 4 s of sampling, 3 s pause | 4, corrects itself |
| `lean.sqf:211` | Lean restore confirmation (opt-in) | Per-frame condition `time - t0 >= 0.5`, CBA timeout | 2.5 s (`bcombat_lean_restore_wait`) | 4/5, harmless |
| `stride.sqf:126-130` | Restore after a locality change | Per-frame condition until local or `time` + 10 s, then CBA 1 s | 10 s, 1 s | 4/5, harmless |
| CBA `init_perFrameHandler.sqf:120-126` | Advance of `CBA_missionTime` | Adds the wall delta only when `time` changed | — | 4 (finding 5) |
| `route.sqf:37-40`, `128-130`, `150-151` | Planner agent life and re-ask | `time` and `diag_frameNo` | 0.15 s and 5 frames; comment: answers within 0.13 s at 30–144 fps | 1/3 |
| `task.sqf:2376-2381` | Waiting for a route before a steady walk | `time`, polled every frame | 0.4 s (`route.sqf:40`) | 3/5 |
| `task.sqf:2155-2179` | Leader waits for followers' pending moves | `time`, polled every frame | 0.25 s | 5 |
| `hop.sqf:821`, `827-928` | Per-frame steering, arrival and checks of a hop | Zero-delay CBA handler | One per hopping soldier; 0.057 ms a frame ([cost](movement_execution.md#cost)) | 5 |
| `hop.sqf:660-662`, `766` | Turn before the run | Per frame, `min(elapsed, diag_deltaTime, 0.05)` | 300°/s, 0.05 s, 12°; comment: "never spend a long straight leg's elapsed time on a single turn" | 1 |
| `hop.sqf:671-672` | Undo an engine turn each frame | Frame | `setVectorDir`, not `setDir` ([movement execution](movement_execution.md#turning-on-the-run)) | 3, sound at 60 and 160 |
| `hop.sqf:924-925`, `866-869` | Throttled hop checks and route aim | `time` gates on a per-frame handler | 0.08 s, 0.1 s (`hop.sqf:18-47`) | 2: 0.1 s at 30, 0.083 at 60 |
| `hop.sqf:854-861`, `899-904` | Running turn, arrival | The soldier's own steps | Step ≤ 0.2 s, fallback 0.25 s; brake two thirds of a step early | 6 |
| `hop.sqf:812-818` | First stride in the frame that disables MOVE | Same frame | — | 3, sound |
| `maintenance.sqf:331-347` | The sweep: hold releases, initiative, strides, scouts, unstuck, sight samples | `sleep` + scheduled sweep | `bcombat_features_clock` 3 s (`config.sqf:86-95`) | 2 |
| `maintenance.sqf:187`, `position.sqf:137-141` | At most two position scans per frame | `diag_frameNo` | 2 | 1/5 |
| `task.sqf:1328-1330` | First reassessment must follow the cap within 3 s | `time`, paced by the sweep | `3 min features_clock`; window 10 s (`task.sqf:23`) | 2 |
| `maintenance.sqf:244-268`, `task.sqf:1447` | Release at max hold, noticed by the sweep | `time`, paced by the sweep | 3 s | 2 |
| `suppression.sqf:1066`, `997-1062` | Suppression handler and recovery | CBA delayed, wall; `time` gate | 0.1 s; recovery every 1 s (`next_recover`) | 2 at 1×; slower at SP 4× |
| `suppression.sqf:1072`, `1405` | Continuous line-of-fire watch (opt-in) | CBA delayed, wall; `time` hysteresis | 0.2 s, 0.2 s | 2 |
| `suppression.sqf:1158` | Suppressive-burst handler | CBA delayed, wall; `time` end | 0.1 s | 2 |
| `task.sqf:2529-2716` | Cover-travel loop | `sleep 0.1`, `time` | Progress 0.4 m, snap 1.5/2.5 s, retry every 0.5 s | 2 |
| `task.sqf:1746-1838` | Fire-task loop | `sleep 0.1`, `time` | — | 2 |
| `task.sqf:2342-2343` | Waiting on a running hop | `sleep 0.05` | — | 2 |
| `task.sqf:2956-2991` | Throw task | `sleep 0.05`, `time` | 5, 2 and 1 s | 2 |
| `task.sqf:3132-3252` | Peek task | `sleep 0.1`, `sleep 0.3`, `time` | 3 s look | 2 |
| `owner.sqf:250`, `111`, `328`, `804`, `587`, `610` | Own command notifications against new orders | `diag_frameNo` | 3 frames; delivery one frame later ([event delivery](event_delivery.md#orders-on-a-stable-owner)) | 1, sound |
| `owner.sqf:604-620` | Move order and its note in one frame | `directCall` | — | 3, sound |
| `stride.sqf:70-85` | AWARE borrowed until the engine plans | `PathCalculated` or `time` + 1 s, checked every frame | 1 s (`stride.sqf:16`) | 3/5, sound |
| `lean.sqf:296`, `304` | `HitPart` next frame, `Penetrated` same frame (opt-in) | `diag_frameNo` | — | 3 |
| `halt.sqf:136`, `139`; `grenades.sqf:227` | "Did this span frames", "same frame" | `time` identity | — | 1, sound unless finding 5 holds |
| `geometry.sqf:135` | Sight fix needs a sighting stamp under 1 s old | `time` against the engine's stamp | 1 s | 6 (*verify* the engine's stamp rate) |
| `debug.sqf:75`, `292`, `367`, `442` | Debug loops, Draw3D | `sleep`, frame (client, debug only) | — | 5, debug only |
| `danger.fsm` | Danger reaction timeouts | `time` | 0.1 s (`bcombat_danger_fsm_timeout`), 4–8 s stop | 6 (*verify* how often the engine runs the FSM) |

**Clock-reading lines by file** (counted with the pattern above, 470 in all). The rows in the table above cover roughly 70 to 80 of them (an estimate, not counted line by line). Every other line reads `time` for a stamp, a window or a cooldown and is class 6.

| File | Lines |
| --- | ---: |
| task | 155 |
| suppression | 49 |
| position | 26 |
| owner | 23 |
| debug | 21 |
| voluntary, predicates, geometry | 17 each |
| lean | 16 |
| hop | 13 |
| stride | 12 |
| initiative, fsm | 11 each |
| maintenance | 10 |
| utility, hearing, halt, event_handlers | 8 each |
| movement, grenades | 7 each |
| cover | 6 |
| route, grenade_evade, contact, `danger.fsm` | 5 each |
| unit, weapons, `config.sqf`, `config.cpp`, `XEH_preInit`, `XEH_postInit` | 0 |

## Tests and benchmarks

**Harness clocks** (code).
- `BCT_waitUntil` (`tests/helpers.sqf:45-59`) polls with `sleep` in mission time. Its deadline is wall time (`diag_tickTime`). A test therefore gets less mission time than its timeout when the server falls behind real time, and the same at any steady frame rate.
- The `PERF` sampler (`initServer.sqf:207-226`) samples every 0.5 s of mission time. Its `lag` is the sleep's overshoot, which is one frame in normal running.
- Its `fps` is frames over wall time (`initServer.sqf:273-285`).

**Assertions in frames.**
- `test_cover_route.sqf:73-74`, `test_cover_launch.sqf:145-146` and `test_hc_locality.sqf:654-655` wait more than three frames. This matches the owner window at any rate.
- `test_steady_travel.sqf:251-262` accepts the planner agent at up to 7 frames **or** 0.2 s, which holds at any rate.
- `test_hop_motion.sqf:38` limits the largest turn in one frame to 12°, which is the cap, so it holds at any rate.
- `test_c3_hop_guards.sqf` G8 limits the largest move in one frame to 1.15 m. A step's length does not depend on the frame rate, since the engine moves a soldier 5 to 10 times a second.

No assertion assumes 30.

**Measures in frames, which change meaning with the rate:**
- `bench_hop`: `turnFrames`, and `peak` (per frame).
- `bench_steady_travel`: `wall` (frames inside a wall).
- `openings.sqf`: `firstFrames` and `againFrames`.
- `bench_peek_return`: the frame stamps in `[PEEK-ISSUE]` lines.
- `cover_waypoint_helpers.sqf:63,91,233-239`: frame stamps.

Measures summed per frame in seconds (`still`, `gap`, `seen`) keep their meaning but are sampled more finely at 60.

**Observers that assume a frame time.**
- The 24 against 24 observer's `sleep 0.125` steps take 4 to 5 frames at 30, so its "0.5 s" sample is about 0.62 s and its one-second replay frame about 1.25 s. Its "sustained stop" of eight samples is about 5 s at 30, as its report says, and about 4.5 s at 60. Its replay timing is set by frames, not by the mod.
- `bench_steady_travel.sqf:10` already notes that `wall` counts frames.
- The archive's long-turn counts (14, 23 and 29 frames at 30, 50 and 60) show the size of the change for `bench_hop`.

What I expect at 60 is the prediction above, committed before any result.

## Probes to schedule

In order of value. Probes 1, 2 and 3 [were run on 23 December 2026](#what-was-run-on-23-december-2026), and step one of probe 5. The others were not. Builds are master or this branch's base `d7e1241` unless stated. Commands follow the [testing skill](../../.agents/skills/bcombat-testing/SKILL.md).

1. **How much simulated time one long frame adds at 1×.**
   - **Scene.** A dedicated server with a Headless Client connected (uncapped), and the same without one (30). Every 5 s, hold one frame for 0.2, 0.5 or 1.0 s of wall time with a busy unscheduled loop, `isNil { private _t = diag_tickTime; while { diag_tickTime - _t < 0.5 } do {}; }`.
   - **Record.** `time`, `CBA_missionTime` and `diag_tickTime` in the frames before and after. Five repeats of each length.
   - **Read.** The gain in `time` against the length gives the cap. The gain in `CBA_missionTime` should equal the length.
   - **Cost.** One short mission per configuration.
2. **The cover retry and landing review against a long frame.**
   - **Scene.** `test_attack_cover`'s retry lanes, and `bench_successive_cover`'s landing.
   - **Arms.** Force one frame of 0.3 s at 1.0 s after scheduling, against a control with none. Twenty trials an arm.
   - **Record.**
     - Whether the retry's reconsideration ran (`bcombat_cover_decision` set).
     - For each landing callback, `time - (episode next)` and whether `_review` held.
     - Landing callbacks on the Headless Client shard (about 950 fps) and at 30 without forcing, to settle the jitter question.
   - **Read.** A dropped retry and a missed review in the forced arm only confirms finding 1. Missed reviews at 950 without forcing would confirm the zero-margin risk.
3. **Route answers by frame.**
   - **Scene.** `test_steady_travel`'s planner lane repeated 120 times per arm.
   - **Arms.** `idleFPSLimit` 20, 30, 45 and 60 on a no-client server, plus the uncapped Headless Client shard.
   - **Record.**
     - Frames and seconds from the ask to `PathCalculated`.
     - Whether the answer reached the polled request.
     - The count of planner agents alive at once.
   - **Read.** The loss at each rate and whether answer time is constant in frames or in seconds.
4. **The length of a maintenance sweep in a large fight.**
   - **Scene.** `bench_teamfight` `broken_ground_24v24_w`, two missions at 30 and two at 60.
   - **Instrumentation.** Wrap `bcombat_fnc_maintenance_tick` to log its start and end in `diag_tickTime` and `time`, and the number of soldiers who scanned. Count `["resume", "late"]` returns of `cover_reassess`.
   - **Read.** The length S and the share of first reassessments lost as late at each rate. If S at 30 is a sizeable share of 3 s, the stall baseline at 30 understates responsiveness.
5. **Is the `time` that scripts read quantized?**
   - **Step one.** In any mission, run `diag_log str ((65536 + 0.005) - 65536)`. A result of 0 or 0.0078 shows that SQF arithmetic is float32. It does not show how the engine keeps `time`, which step two settles.
   - **Step two**, only if step one shows it. Hold a server and Headless Client pair uncapped (about 950 fps) on an empty mission for 5 h. Every 60 s, log the deltas of `time`, `CBA_missionTime` and `diag_tickTime`, and the share of frames in a 200-frame window where `time` did not change.
   - **Read.** The hypothesis predicts `CBA_missionTime` slowing to about 0.5 of `time` after 4.6 h.
   - Then find out how long missions run on live servers.
6. **The pre-run turn under uneven load.**
   - **Scene.** `bench_hop` `long_turn`, at 60 and uncapped.
   - **Arms.** With and without a periodic 5 to 15 ms unscheduled load on alternate frames. Six trials each.
   - **Record.** `delay`, `turnFrames`, and `diag_deltaTime` against the `time` step on each frame.
   - **Read.** A longer `delay` under load at the same frame rate confirms the bias of `min diag_deltaTime`.

## What could not be established

- ~~The engine's cap on simulated time per frame at 1×.~~ Measured: 100 ms.
- ~~Whether `time` and `CBA_missionTime` disagree within a frame at 1×.~~ Measured: by at most 0.8 ms. That is enough to put off 1 to 2 landing reviews in a hundred at 28 to 57 fps and 15 in a hundred at 837.
- **The scheduler's share of a frame**, about 3 ms (remembered, not read). Also how far it stretches a sweep in a large fight.
- **How often a live server has frames over 0.15 s**, and at what frame rate its Headless Clients run.
- **Whether SQF `time` is float32 as seen by scripts**, and how long missions run on live servers between restarts.
- **Whether the engine refreshes sighting stamps, and runs `fsmDanger`, at a rate that follows the frame rate.**
- **No single-player run.** The single-player statements come from CBA's source and the archive's multiplayer probes.
