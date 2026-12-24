# Standing point watches and the first rifle shot

[Research brief](../../../body_floor.md) · [Shared launcher](../README.md) · [Author cells](cells.tsv)

## Answer

**A point watch turns the standing body partway.** On the empty range Arma rotated toward the point at a median 72.5 [68.9–92.7] and 70.9 [70.8–73.0] °/s from 90°, and 68.2 [67.0–68.3] and 68.1 [67.5–72.8] °/s from 180° (30 then 60 fps, 16/16 per cell). Median remaining error was about 30°. Across the four live runs, **144/144** soldiers starting off-axis fired. **0/144** reached ±10° before the first shot. Most of the delay after entering ±35° preceded the first sampled personal sighting. Waiting for the body to point directly at the mark would miss every one of those shots.

Seconds below are median [minimum–maximum] valid/attempted. In each cell the first line is 30 fps, the second 60. “Body” means first entry within 35°. Sight is sampled personal knowledge. The live target appears at the instant of the order. Intervals are within each trial. The gap is to a physical floor, which these animations could not establish.

| Action | Floor (s) | Arma's soldier (s) | bCombat today (s) | Gap (s) | Can it be driven, and how | What went wrong |
| --- | --- | --- | --- | --- | --- | --- |
| Empty 90° watch → body | No rotation, 0/16 each way per cap | 0.8125 [0.499–0.961] 16/16<br>0.796 [0.708–0.948] 16/16 | 0.798 [0.531–0.965] 16/16<br>0.795 [0.625–0.996] 16/16 | Unknown | doWatch point | ±10° reached 0/16 each |
| Empty 180° watch → body | No 180° clip tested | 2.191 [2.059–2.257] 16/16<br>2.213 [1.914–2.383] 16/16 | 2.212 [1.929–2.363] 16/16<br>2.21 [1.896–2.362] 16/16 | Unknown | doWatch point | ±10° reached 0/16 each |
| Live 0° watch → shot | Unmeasured | 1.826 [1.79–1.955] 18/18<br>1.902 [1.807–2.01] 18/18 | 1.865 [1.788–1.985] 18/18<br>1.8985 [1.815–1.978] 18/18 | Unknown | YELLOW, native shot | Includes spotting |
| Live 90° watch → body | Unmeasured | 0.783 [0.368–0.863] 18/18<br>0.7595 [0.483–0.888] 18/18 | 0.798001 [0.599–0.895] 18/18<br>0.763999 [0.368999–0.949001] 18/18 | Unknown | doWatch point | ±10° reached 0/18 each |
| Live 90° body → sight | Unmeasured | 2.688 [2.019–2.698] 18/18<br>2.694 [2.685–2.713] 18/18 | 2.691 [1.926–2.714] 18/18<br>2.6985 [2.683–2.705] 18/18 | Unknown | Observe only | No prior sight |
| Live 90° sight → shot | Unmeasured | 0.2645 [0.199–0.827] 18/18<br>0.54 [0.195–0.873] 18/18 | 0.2825 [0.198–0.799] 18/18<br>0.482 [0.225–0.85] 18/18 | Unknown | Native fire | No hit check |
| Live 90° body → shot | Unmeasured | 2.9175 [2.283–3.518] 18/18<br>3.228 [2.887–3.581] 18/18 | 2.9685 [2.192–3.493] 18/18<br>3.175 [2.912–3.549] 18/18 | Unknown | Native fire | Includes spotting |
| Live 90° watch → shot | Unmeasured | 3.723 [3.022–4.378] 18/18<br>3.9575 [3.426–4.305] 18/18 | 3.72 [3.055–4.306] 18/18<br>4.0115 [3.421–4.303] 18/18 | Unknown | YELLOW, native shot | Includes spotting |
| Live 180° watch → body | Unmeasured | 2.1775 [1.757–2.32] 18/18<br>2.211 [1.882–2.332] 18/18 | 2.142 [1.887–2.349] 18/18<br>2.1555 [1.912–2.319] 18/18 | Unknown | doWatch point | ±10° reached 0/18 each |
| Live 180° body → sight | Unmeasured | 2.4855 [1.686–2.512] 18/18<br>2.49 [1.258–2.516] 18/18 | 2.487 [0.796–2.494] 18/18<br>2.504 [1.831–2.52] 18/18 | Unknown | Observe only | No prior sight |
| Live 180° sight → shot | Unmeasured | 0.281 [0.198–0.897] 18/18<br>0.4595 [0.241–0.839] 18/18 | 0.545 [0.198–0.959] 18/18<br>0.4575 [0.192–0.9] 18/18 | Unknown | Native fire | No hit check |
| Live 180° body → shot | Unmeasured | 2.7485 [1.95–3.226] 18/18<br>2.9385 [1.744–3.318] 18/18 | 2.8025 [1.329–3.446] 18/18<br>2.942 [2.712–3.371] 18/18 | Unknown | Native fire | Includes spotting |
| Live 180° watch → shot | Unmeasured | 4.933 [4.139–5.446] 18/18<br>5.0865 [3.886–5.537] 18/18 | 5.0075 [3.421–5.62] 18/18<br>5.065 [4.629–5.558] 18/18 | Unknown | YELLOW, native shot | Includes spotting |

The first rounds’ reported horizontal velocities lay within 5° of the range bearing in 7/18 and 10/18 from 90°, 6/18 and 13/18 from 180° on plain Arma. With bCombat the corresponding counts were 9/18, 11/18, 12/18 and 16/18. Already facing the mark, 18/18 in each cell. No shot was excluded for direction. Projectile trajectory and accuracy are unconfirmed.

## Direct animation control

[direct.sqf](direct.sqf) checks the two turn states observed during a watch. Fresh plain soldiers face north with no enemy. From `amovpercmstpsraswrfldnon`, issue `_u switchMove _state` once with suffix `_turnl` or `_turnr`. Both states were visible immediately in 16/16 trials each per cap. The third field of getUnitMovesInfo was constant at 0.833333 s left and 0.588235 s right. Observed time to first exit was 0.1835 [0.034–0.300] and 0.192 [0.080–0.320] s left, 0.217 [0.0669999–0.333] and 0.232 [0.096–0.352] s right, all 16/16. The body turned 0° in every case, just as with the stationary state control. No steering command was added. At 2 s all were already back in the starting state. Reissue it with `_u switchMove BF_ready` and check again after 0.6 s. All remained ready.

The native control `_u doWatch ((_x get "pos") vectorAdd [80,0,1.5])` reached the 35° threshold in 0.863 [0.499–0.963] and 0.7965 [0.498–0.982] s, both 16/16. After 2 s clear with `_u doWatch objNull`. At the check 0.6 s later all had turned back partway to a heading of 30–31.25°, only 8/16 per cap back in the static state. Clearing a watch did not preserve heading.

Measured server rates were 30.12 and 61.98 fps in direct controls, 30.13 and 62.05 plain, 30.11 and 62.22 modded for the watch probe. Simulated time advanced at least 99.9% as fast as wall time. Other small jobs could run concurrently. Six harness passes, no script diagnostics, usual pre-mission Linux content notice. No fixture exclusions. Empty 90° controls without a watch never turned 3° (0/16 in each cell). Already aligned controls were inside both thresholds at issue (16/16 per empty cell). Missing crossings, including eye directions, are counted with blank times where none crossed. Full results including onset, sight from issue and gaze are in [cells.tsv](cells.tsv).

## Replay

Load the [testing skill](../../../../../.agents/skills/bcombat-testing/SKILL.md) and [test guide](../../../../../tools/AGENTS.md). At the worktree root run

```sh
python3 docs/research/probes/body_floor/g/run.py
```

Six fresh VR missions in series. [run.py](run.py) saves RPTs and a new cells.tsv under `.hemttout/test/body-g/`. Add `--read` to recount those logs. No production or harness edits. The shared launcher at `5157512` packs the probe into the mission. The gameplay and tools match `58724f7`.

## What ran

[probe.sqf](probe.sqf) starts fresh, one-man, server-local groups on a dedicated server. No client or player anywhere. Arma 2.22.154089 plain, then CBA and bCombat `58724f7` with shipped settings (enabled, detail distance 1,250 m). This exercises an explicit point watch with the mod loaded at reduced detail. A cover decision, hop and player-speed turn were never requested.

- The rifleman starts in COMBAT and YELLOW with posture set to UP and PATH disabled for stationary work. He stands with a raised rifle 1.25 s after setup. Check the initial state, heading, ammunition, prior knowledge, mod initialization, locality, posture and displacement. Set heading only during setup.
- The empty lanes compare watching a point 80 m north and 1.5 m high from three headings with an uncommanded 90° control. Observe for 3 s. The separate live lanes unhide a motionless, invulnerable, non-firing enemy at the range mark in the same unscheduled block as the command. Check he is unhidden, 80 m away and VIEW exceeds 0.5. No reveal, target order, fire order, aim correction or manual turn.
- Nine live lanes per wave, centres 3,010 m apart on a square grid. Six waves move the grid east in 860 m steps and north in 870 m steps, leaving at least 790 m between used live positions. Each wave has three of each angle. The soldiers in a wave share server frames and a mission. The mod arm uses the harness isolation observer for hearing, assigned targets, suppression and hits. It found no cross-lane events.
- Measure mission time from `_u doWatch _point`, sampling immediately and each frame. End each actor's readings at his first primary-weapon FiredMan event or a 7 s deadline. Prevent more fire after that event. Clear a watch with `_u doWatch objNull` only if unassigned. Delete actors and groups. This tests firing after a point watch was issued. Whether the engine kept that watch through acquisition is unconfirmed. No claim about releasing a combat assignment or locality transfer.
- Two horizontal heading tests on `getDir`. The original ±10° criterion missed off-axis shooters in a short plain pilot. We kept it and added ±35° before timed runs. The second threshold measures partial rotation. For rate, divide the **observed change** in absolute bearing error between first 3° progress and first entry within 35° by that interval. Never divide the requested angle by the time to partial rotation.
- Also record when eyeDirection first comes within 10°, and separately the first sampled `targetKnowledge` with personal knowledge and a last-seen time at or after issue. The log includes that engine stamp. Report the sampling time. The shot event records heading, posture and projectile velocity. Trigger timing says nothing about a hit. A 5° horizontal check on initial velocity is descriptive only.

## Limits and next checks

The [hop code](../../../../../addons/main/lib/hop.sqf) uses 300°/s before movement and 170°/s running. Those are steering inputs for travel. Neither measures a player's turn nor a stationary look. [Cover travel](../../../../../addons/main/lib/task.sqf) can pair a point watch with moveTo. That pair was outside these stationary lanes.

This case cannot yet be ranked by seconds saved per cover run. The close-contact report at `ccc4b50:docs/research/close_contact.md`, “The still second of a run”, attributes a third of 0.45 s per run to turning under doMove across 4,481 runs. It gives no count of stationary point watches by angle. Record those at watch issue on the same panel before weighting this case. To bound a player turn, log heading from a local standing player rotating normally through matched marks. To isolate fire readiness from acquisition, repeat with a previously observed target and retain separate knowledge timestamps. No human or network checks here.
