# Can animation queues explain movement hesitation?

[Research queue](README.md) · 15 December 2026 · [Probe and reproduction commands](probes/animation_queue/README.md)

## Answer

**3. Little additional diagnostic value for our movement questions.** Four westbound subordinates stopped partway for 3.70–5.60 seconds. For at least the first two seconds of each stop, the server reported a standing animation, zero nominal step, no playback progress and two empty queues on every frame. No locomotion transition visibly waited or restarted through the halt.

The primary queue sometimes showed the next gait before `animationState` did. At recovery that lead was only 33–165 ms, and one recovery showed no pending gait at all. A path callback and a change of native state were already visible by then. Keep the overlay available for a suspected animation problem. I would leave it out of routine movement observers and stop this line of investigation here.

**Scope matters.** These were [subordinate pauses](cover_freeze.md#confirmation-on-the-playtested-build) predominantly in `WAIT`. The [earlier fixed-task trace](cover_freeze.md#a-trace-that-matches-the-complaint) stayed `BUSY`. Its cause remains open. The [formation experiments](cover_freeze.md#how-much-does-the-native-formation-state-machine-explain) also showed that removing a visible pause need not improve arrival.

## Calibration

[SPOTREP #00120](https://dev.arma3.com/post/spotrep-00120) lists [`getAnimationsQueue`](https://wiki.arma3.io/commands/getAnimationsQueue.html). I checked both queues and [`getUnitMovesInfo`](https://wiki.arma3.io/commands/getUnitMovesInfo.html) on three local soldiers in one unloaded VR mission. Each had 270 consecutive observations over nine seconds. Times here start at the commands.

| Control | Observed on the server |
| --- | --- |
| Stationary | No displacement. Both queues empty throughout. Move progress and elapsed time 0, duration `1e-10` s, factor 1, step [0,0,0]. Treat that duration as unusable for estimating speed. |
| One ordinary 14 m `doMove` | Both queues empty on issue. At 0.201 s the primary listed two intermediate states and a run. It shortened as each became current. The run became current at 1.197 s with both queues empty. First displacement at 1.396 s. Net travel 13.75 m. Secondary empty throughout. |
| Three consecutive `playMove` calls | The secondary grew immediately from one to three lower-case names in issue order. Kneel, prone and stand left it at 0.201, 1.800 and 3.373 s. The primary showed intermediate posture transitions. The three requested states became current at 1.597, 3.204 and 5.207 s. |

On the ordinary start, run progress was already 0.137, elapsed 0.20 s and blend 0.683 at zero speed. The horizontal step magnitude 5.744 m divided by 1.461 s implied 3.93 m/s. The next position update moved 0.516 m at a reported 2.69 m/s, with progress 0.274 and blend 1. A single frame showing locomotion without displacement is ordinary here. Readings often repeated across several 33–34 ms frames. Some primary entries lasted only one frame. Sample every frame for ordering and buffer until afterward. Even that can miss changes between reads.

## Group replay

One worker, fresh dedicated servers, local AI. [Arma 3 Stable 2.22.154089 Linux x64](engine_builds/README.md). The [confirmation replay](probes/cover_freeze/confirmation/replay.py) ran VR `detail suddenGroupOn` with CBA 3.20.0.261124, full detail, Confirm Visible Contacts and direct hops enabled. The 14 s window includes 11 s of uninterrupted stimulus. No added gameplay writes. The observer retained the original sampling and stimulus clocks.

| Input | Git revision |
| --- | --- |
| Research base and archived cover-freeze fixture | `80981489783ef70dcf991b51c2dc90b2c79fa459` |
| Animation overlay and reader | `37d285c251f6de0784bb0ba842b87b05482a38b4` |
| Historical harness, bootstrap and checkout | `5354485a49bb023f5f463afc5d61984abb235bfb` |
| Loaded gameplay, reporting 1.25 | `7ac415236db82c692bab7a3043800c60abc4d7a3` |

[The fixture](probes/cover_freeze/probe.sqf) gives even rotations negative X, west. Arm equals (site + 4 × (rotation − 1)) modulo nine. Arms 0–2 are solo, 3–5 lead, 6–8 follow a stationary leader. All chose a goal about 7.39 m away. The 14 m scene reference would overstate distance left.

| Valid / attempted | Subjects | Two-second pauses | Screened at chosen point by 10 s | Task timeouts |
| --- | ---: | --- | ---: | ---: |
| Calibration 1/1 | 3/3 | — | — | — |
| Original rotation 2, 1/1 | 9/9 | Arms 6, 8 | 7 | 2 |
| Observed rotation 2, 1/1 | 9/9 | Arms 6, 8 | 7 | 1 |
| Observed rotation 4, 1/1 | 9/9 | Arms 7, 8 | 7 | 1 |

The matched replay preserved the affected arms and first path counts, with one fewer timeout. Maximum intervals between original samples were 200, 133 and 133 ms respectively. Both observed missions added 421 consecutive frames per subject at 33–34 ms intervals. No gross disruption was apparent. One matched pair cannot exclude timing effects. Lanes share a clock and some sites repeat.

## What happened on the move

The original `moveStand` measure checks up to eight seconds from the moving record, ending on release. It requires two seconds upright, exposed and owned, no hop or shot increment, speed ≤0.5 m/s, displacement ≤0.4 m and heading within 20° of the initial heading. For those cases I followed the surrounding low-speed MOVE on the frame clock through the first speed above 0.5 m/s. This can include a turn and extend beyond the scoring window. All four had **zero horizontal drift** until that faster frame.

Seconds from contact, with the first subsequent displacement in metres. The callback column gives the last callback during the physical stop. All four had six points and ended at the chosen horizontal goal.

| Rotation / arm | Slow from | Metres left | Callback | Run pending | Run current | Motion / step | Owner outcome |
| --- | ---: | ---: | ---: | ---: | ---: | --- | --- |
| 2 / 6 | 4.122 | 4.19 | 9.344 | 9.377 | 9.510 | 9.709 / 0.537 | Timeout 10.475 |
| 2 / 8 | 2.756 | 4.16 | 8.114 | 8.147 | 8.180 | 8.279 / 0.073 | Holding 9.908 |
| 4 / 7 | 2.727 | 4.20 | 6.192 | Unseen | 6.326 | 6.425 / 0.073 | Holding 8.226 |
| 4 / 8 | 4.193 | 4.20 | 9.359 | 9.425 | 9.590 | 9.791 / 0.537 | Timeout 10.427 |

In 577 of 613 stationary frames the native state was `WAIT`. Each recovery passed through `PLANNING` and `BUSY`. In rotation 4, arm 8 also queued a right turn at 8.226 that became current at 8.393, about 1.4 s before displacement. At all four recoveries the run was already partway through its cycle when first current. Progress stayed at 0.068 or 0.137 until movement, as in the short delay in calibration.

### Two traces from rotation 2

| Event | Leader 4, continuous travel | Subordinate 8, mid-route stop |
| --- | --- | --- |
| Request → actual `doMove` | 0.265 → 0.331 | 0.165 → 0.232 |
| First callback after issue | 0.597, seven points | 0.298, three points |
| Primary target changes | Walk 0.631 → tactical pace 0.830 | Walk 0.331 → tactical pace 0.531 → run 0.730 |
| First current gait → movement | Tactical pace 0.863 → 1.095, 2.79 m/s at 325° | Run 0.763 → 0.863, 0.73 m/s at 276° |
| First positive knowledge | 1.260 | 1.293 |
| Passing the obstruction | At 4.488 running, 3.04 m/s, 3.77 m left | Standing from 2.556, stationary from 2.756 at 253°. Only one frame showed the pending run at 8.147. |
| Arrival | 8.081, owner logged arrival, no screened sample by 10 s | 9.908, owner began holding, screened then |

The primary exposed changes of target gait before either soldier took a step. Some targets never appeared as current. This happened on both routes. The server exposes no request identifier or reason for a change.

All 18 observed travel calls entered and returned within one frame each, matching the owner timestamp. All returned `doMove` with `MOVE` and `knowsAbout` 0. The first positive samples came at 1.260–1.595 s. Every sampled non-hop MOVE with a live cover goal showed `LEADER PLANNED` at that point. The first callback at or after dispatch had three points for all four pauses, six for the two other subordinates and seven for all twelve leaders and solos. In rotation 2, arm 6 had another callback **before** issue. As in the [earlier group comparison](cover_freeze.md#does-the-result-hold-for-a-subordinate), we cannot assign callbacks to orders. Timing alone establishes no cause for either the halt or recovery.

**Counterexamples.** Both queues were empty on 2,522 of 2,987 moving frames above 0.5 m/s on those native legs. Even `WAIT` accompanied 448 moving frames. The two uninterrupted subordinate starts later used a scripted final hop. All 114 frames with a nonempty secondary queue were during those hops. Queue inspection distinguished pending playback from active playback, but it gave no sustained signal separating these long waits beyond the existing observations. An empty queue cannot diagnose a failed path or rule out an internal request.

## Verification and handoff

[Reproduce or inspect a trace](probes/animation_queue/README.md). HEMTT 1.22.0 check and build passed using bundled command data when update access failed. Harness self-test and 56 historical reader tests passed. Four mission verdicts, engine headers, reconstructed overlay hashes and reader checks passed. No harness-reported script errors or warnings. The logs retain the known pre-mission Linux content warning, stock animation and offline startup messages.

The local `tmp/animation_queue_research/` directory holds `calibration.rpt`, `reference/`, `observe/`, `lanes.csv`, `calibration.txt`, JSONL traces, diagnostics, checksums and the pinned clone. This opt-in study omitted the full HC suite, benchmarks, human playtesting and other builds. Evidence of a sustained pending gait or advancing locomotion phase during a genuine stop would warrant another look.
