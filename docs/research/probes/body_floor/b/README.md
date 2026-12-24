# B · Leaving an AI idle

**An idle start cost about 0.8 s in either gait.** The delay persisted when playing the run directly from idle. An enemy report already cleared the idle state on its own, even behind a wall. A single request for a raised stop shortened that transition in the screened scene. It did not keep the man upright. The crucial unknown is how much warning a soldier gets before he needs to run.

## Measured on the owner

Linux x64 2.22.154089 Stable. Representative dedicated 60 cap below. Every movement time is the median [minimum–maximum] in **24/24** trials. The floor starts ready, native and bCombat start idle. Gap is the difference between bCombat and the floor. It includes preparation and is an opportunity estimate, with no measured saving from intervention. The [full table](cells.tsv) also has each method from both states at 30 and 60 on both owners. There, `floor` identifies direct playback and its idle rows are controls.

| Action | Floor (s) | Arma's soldier (s) | bCombat today (s) | Gap (s) | Drive | Risk |
| --- | --- | --- | --- | --- | --- | --- |
| Upright run to 0.5 m | 0.388 [0.275–0.598] | 1.202 [1.016–1.306] | 1.176 [1.072–1.328] | 0.788 | Upright Mrun | Needs prior readiness |
| Upright run to 2 m | 0.790 [0.678–1.000] | 1.596 [1.420–1.709] | 1.578 [1.472–1.731] | 0.788 | Same | Includes the earlier crossing |
| Crouched run to 0.5 m | 0.976 [0.854–1.194] | 1.863 [1.725–2.001] | 1.787 [1.666–1.909] | 0.811 | Kneeling Mrun | Still has to crouch |
| Crouched run to 2 m | 1.3785 [1.242–1.596] | 2.2545 [2.134–2.391] | 2.185 [2.072–2.313] | 0.8065 | Same | Includes the earlier crossing |
| Spawn to first idle, AWARE open | No command | 0.857 [0.688–1.043] | 0.942 [0.692–1.176] | No floor | Native | Spawned at rest |
| Report to exit, AWARE open | No command | 0.907 [0.471–1.891] | 1.2765 [0.631–1.697] | No floor | Native | Can enter another transition |
| Report to exit, screened | No command | 1.148 [0.648–1.665] | 1.187 [0.728–1.745] | No floor | Native | Same |
| Report to exit, screened and prompted | No separate floor | 0.552 [0.422–0.762] | 0.5895 [0.452–0.745] | 0.5975 earlier than unprompted on loaded arm | One raised stop | No timed run after prompt |

The last four rows are **16/16 each**. The prompt is a probe command on both builds. The mod does not issue it here. For calibration, prepared bCombat starts crossed 0.5 m at 0.398 [0.238–0.575] upright and 0.983 [0.863–1.184] crouched, both 24/24. Plain direct playback from idle took 1.162 [1.082–1.290] upright and 1.807 [1.677–1.985] crouched, both 24/24. Direct playback and the hop agreed closely from the same pose. Changing the pose made the large difference. The [earlier estimate](../../../../checkpoint_roadmap_2026_12.md) fits a crouched start from idle here. The upright start was faster.

**Frequency and rank.** At the opening report, after roughly four seconds at rest, 192/192 AWARE men per build were idle. SAFE gave 0/64 per build, with the rifle lowered. That is 128 missing onset times across the SAFE controls because none entered idle before the report. All 512 observers qualified. Both screened rows and the open AWARE row had the same idle frequency before the stimulus. VIEW was clear for all open and blocked for all screened men at both checks. Knowledge stayed positive throughout. No AWARE man was seen in `aidl` between three and seven seconds after the report (0/192 per build). All ended kneeling or prone, 158/192 prone plain and 150/192 prone loaded. A stationary raised pose throughout that interval held for 29/64 plain and 32/64 loaded behind the screen without the prompt, 20/64 and 25/64 with it.

For an immediate crouched run at that AWARE opening on the loaded arm, the conditional estimate ranks first at 0.811 × 192/192, then upright at 0.788 × 192/192. With the observed idle share three seconds later both products fall to zero. These are alternatives. Do not add them, sum both distances or use this staged frequency for ordinary cover runs. For a field weight count the pre-order animation at actual cover requests. For achievable savings, give an otherwise identical run order at short delays after the report with and without the single prompt, then sample displacement and posture. Staying out of idle through a longer lapse in contact remains unconfirmed. Extend the screened observation through declining knowledge to test that.

**Execution.** No exclusions among 1,152 movement trials. All 384 hops reported arrival and all requested direct and hop gaits appeared first. In 81/96 native crouch requests from ready, the first moving gait was upright. Keep those native crossings as responses to the order only. From idle the same request started crouched in 96/96. All movers ended stationary with MOVE, TARGET and AUTOTARGET on and speed cap −1. All were back in `aidl` at the final sample without a nearby enemy. Direct brakes left 2.25–3.20 m to the nominal goal. Hops finished within 0.90 m.

| Requested cap | Plain server | Plain with HC, server / owner | Loaded server | Loaded with HC, server / owner |
| --- | --- | --- | --- | --- |
| 30 | 30.15 | 30.12 / 30.19 | 30.12 | 30.10 / 30.12 |
| 60 | 62.07 | 61.97 / 62.06 | 61.94 | 62.10 / 61.97 |

Measured frames per real second. Each cell comes from one mission, so concurrent men share frame timing. All eight passed the focused launcher with no script diagnostics. Each had the usual pre-mission Linux content notice. A plain pilot determined the natural pose and an upright calibration checked the clock before the final matrix. Neither is pooled here.

## Replay

Follow the [shared instructions](../README.md) first. From the worktree root run

```sh
python3 docs/research/probes/body_floor/b/run.py
```

This runs eight fresh VR missions in sequence. The four plain missions precede the four with CBA 3.20.0.261124 and bCombat at `58724f7`. [run.py](run.py) checks engine, arm, owner and trial counts and regenerates the [timings](cells.tsv) and [counts](counts.tsv) under `.hemttout/test/body-b/`. Add `--read` to recount those logs. Each movement trial contributes to both crossings. Rows across endpoints are dependent. A blank time means no valid time. The saved numbers are the author's run.

## Method

[The probe](probe.sqf) sampled local living riflemen every frame on the owner. Each man had his own group. No player, human observer, locality change, damage or fire. Each mission had two separate scenes on new ground, over 3 km apart. No changes to CBA defaults. The detail distance was 1,250 m. The bCombat timing calls the actual hop directly in this distant simulation. It says nothing about how often a cover decision would select it near players.

**First report.** Sixteen columns 12 m apart from x 1800, with four rows 8 m apart south from y 3000. BLUE hold fire. The front rows were AWARE and SAFE. A concrete screen at y 2988 separated two further AWARE rows from the sightline. A stationary enemy appeared at (1890,3100) with his AI disabled. In the same unscheduled block the observer recorded each man's state, knowledge and VIEW. Each man then received `_u reveal [_enemy,4]`. Only the last row also received one `_u playMoveNow "AmovPercMstpSrasWrflDnon"`. All four rows shared this single event. It models initial contact by report. There is no hostile shot in this experiment.

The opening must be standing, in the assigned behaviour, with zero prior knowledge, the expected VIEW side of 0.5 and positive knowledge throughout the seven seconds following the report. We counted first `aidl` from creation before the report, first non-`aidl` after it for men idle at that instant, any `aidl` from 3 s through 7 s, and whether **every** sample then was a stationary raised rifle pose, upright, kneeling or prone. A transition breaks the latter test. The screen was checked at the start and end. This distinguishes knowledge with an initially blocked sightline from an open one without claiming continuous occlusion.

**Starts.** Columns 20 m apart from x 5200, rows 25 m apart from y 2800. Twenty-four men per request. Each started standing, either in natural `aidlpercmstpsraswrfldnon_ai` or placed in `AmovPercMstpSrasWrflDnon` using `switchMove` immediately before the test. This second condition measures a prepared body. It skips the cost of becoming ready and cannot establish a safe shortcut out of idle. No pose substitution during a timed run. All goals 6 m along current facing. Upright used a prior UP order, crouched started from AUTO. The native crouch request was `setUnitPos "MIDDLE"` then `doMove` together at issue.

The shared clock started at issue after the dry hop probe and before the actual command in one unscheduled block. The timing requires the exact source state, STAND, speed at most 0.1 m/s, continuous local ownership and life, hop accepted where applicable, and at least 90% progress towards the goal at each net crossing. The first gait is a separate check on delivery of the requested order. All timing ranges are sample extrema in mission seconds. A 0.5 m crossing can already be nearly a metre because body updates are coarse.

## Start and release

Direct playback used these commands on a stationary, unlocked man. Replace `Pknl` in both names with `Perc` for the upright arm.

```sqf
_u disableAI "MOVE";
_u playMoveNow "AmovPknlMrunSrasWrflDf";
_u playMove "AmovPknlMrunSrasWrflDf";
// At first 2 m sample, or bail out at 4 s
_u playMoveNow "AmovPknlMstpSrasWrflDnon";
// At the first sample at least 0.75 s after the stop request
_u enableAI "MOVE";
```

The plain direct run deliberately brakes early. Its end position cannot be compared to arrival at 6 m. On the loaded arm the probe used the existing owner through the entire length.

```sqf
private _plan = [_u,_goal] call bcombat_fnc_hop_probe;
private _mark = [_u] call BF_clock;
private _hop = [_u,_plan] call bcombat_fnc_hop_start;
```

No extra stop on this arm. [The owner](../../../../../addons/main/lib/hop.sqf) brakes and restores on its own. We read the returned result, final speed, MOVE, TARGET, AUTOTARGET and forced speed. A still body at the end does not prove there was no transient snap, no loss of a concurrent order, or a clean pose on another machine. The smallest follow-up is a second observer recording positions and animation state while one replacement order arrives during the brake.
