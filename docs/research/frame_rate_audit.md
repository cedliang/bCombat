# What in bCombat depends on the frame rate or on which clock it reads

[Research queue](README.md) · Last updated 2026-12-23 · Code read at `d7e1241` · CBA 3.20.0.261124 (git `c17fa01`) from the PBOs of the test volume · No server run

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
