# Crawling, sprinting and stepping over

**The upright sprint was faster in stride and took more room to stop.** In the first 2 m it beat the shipped upright hop by about a tenth of a second, but the plain run control was close to the sprint. A crouched sprint slid 1.92 m after the brake. The fastest prone gait here was Meva. Both foot points appeared to clear a 0.80 m wall in the step-over, and missed at 0.95 m. The body position alone went through even a 1.20 m wall.

## Replay

Read the [shared instructions](../README.md) and [brief](../../../body_floor.md) first. From the worktree root run

```sh
python3 docs/research/probes/body_floor/f/run.py
```

Four fresh missions in order. Plain Arma 3 2.22.154089 Stable Linux x64 at caps 30 and 60, then the same engine with CBA 3.20.0.261124 and bCombat `58724f7` at shipped defaults. The command writes logs and two tables under `.hemttout/test/body-f/`. Add `--read` to recount only. Compare against these author [times](cells.tsv) and [motion and stamina readings](motion.tsv). The collector checks the startup arm, duplicate or missing trials, stance, state, locality, wall rays, release and hop result. Run the replay separately from the author logs.

The four author missions passed the focused harness checks with no script diagnostics. The Linux content notice and two animation configuration warnings appeared during startup. A discarded pilot failed to compile with `isFatigueEnabled`. The corrected pilot read `isStaminaEnabled`, `getFatigue` and `getStamina`. A wall pilot found the centre ray could miss the concrete panel of Land_CncWall1_F. The final probe uses the measured flat slab below. No pilot is pooled.

## Author measurements

All figures in this table use the **60 fps cap**, in seconds as median (min–max), 16/16 in each numbered cell unless shown. The 30 fps results and every measured endpoint are in [cells.tsv](cells.tsv). Movement rows measure the first 2 m. For a sprint the comparison is the existing **run** hop in the same stance. Gap is the difference of medians, hop less floor. A native order was tested upright and prone. It selected Meva in both cases. To check whether a native order also selects crouched Meva, repeat the upright order with MIDDLE held and record its state. The [shipped gait table](../../../../../addons/main/lib/hop.sqf) has neither an explicit prone gait nor a step-over.

| Action | Floor (s) | Arma's soldier (s) | bCombat today (s) | Gap (s) | Drive | Observed limitation |
| --- | --- | --- | --- | --- | --- | --- |
| Upright Meva | 0.8285 (0.708–0.984) | 0.9265 (0.788–1.033) | 0.9425 (0.837–1.032) | 0.114 | playMoveNow | 1.09 m slide |
| Crouched Meva | 1.009 (0.853–1.146) | Untested | 1.056 (0.870–1.304) | 0.047 | Same | 1.92 m slide |
| Upright Mrun control | 0.869 (0.772–0.935) | No gait order | 0.9425 (0.837–1.032) | 0.0735 | Same | Start ranges overlap |
| Crouched Mrun control | 1.122 (0.951–1.243) | No gait order | 1.056 (0.870–1.304) | −0.066 | Same | Hop median earlier |
| Prone Mrun | 3.593 (3.529–3.772) | No gait order | No gait | — | Same | Slowest crawl |
| Prone Mspr | 3.160 (2.999–3.272) | No gait order | No gait | — | Same | Slower than Meva |
| Prone Meva | 1.977 (1.760–2.178) | 2.161 (1.776–2.404) | No gait | — | Same | High stamina cost even over 3 m |
| Step, no wall, to rest | 2.005 (1.901–2.112) | 2.013 (1.869–2.079) | No action | — | Same or GetOver | Both worked |
| Step, 0.80 m, both foot points clear to rest | 2.007 (1.934–2.111) | 0/16 | No action | — | MOVE off and playMoveNow | Native played in place |
| Step, 0.95 and 1.20 m, same test | 0/16 each | 0/16 each | No action | — | Unsafe to infer clearance | Driven body crossed, foot points failed |

### Speed, braking and cost

Observed average northward speed from the first sample at or beyond 1 m to brake, including any transitions. Slide is further travel north after the brake sample. Brake time ends at the start of the final uninterrupted stop. The 60 fps cap, median (min–max) of 16/16 per row. Each single number was constant to the precision shown.

| Direct gait | m/s | Slide (m) | Brake to rest (s) | Peak stamina spent | Peak fatigue |
| --- | --- | --- | --- | --- | --- |
| Upright Mrun | 3.92 (3.92–3.96) | 0.85 | 0.597 (0.596–0.613) | 0.22 (0.21–0.23) | 0.007 |
| Upright Meva | 5.05 (4.99–5.06) | 1.09 | 0.598 (0.597–0.615) | 1.79 (1.64–1.86) | 0.057 (0.052–0.059) |
| Crouched Mrun | 2.93 (2.92–2.95) | 0.63 | 0.599 (0.599–0.615) | 0.28 (0.28–0.29) | 0.009 |
| Crouched Meva | 4.32 (4.27–4.53) | 1.92 | 1.000 (0.999–1.001) | 1.49 (1.48–1.68) | 0.047 (0.047–0.053) |
| Prone Mrun | 0.62 (0.62–0.63) | 0.19 (0.19–0.31) | 0.596 (0.595–0.790) | 0.52 (0.51–0.54) | 0.016 (0.016–0.017) |
| Prone Mspr | 0.76 | 0.23 | 0.596 (0.595–0.612) | 0.43 (0.42–0.44) | 0.014 (0.013–0.014) |
| Prone Meva | 1.33 (1.33–1.34) | 0.40 | 0.596 (0.595–0.611) | 2.58 (2.50–2.72) | 0.082 (0.079–0.087) |

Starting stamina was 31.44–31.68 with zero fatigue and stamina enabled. At one second after the brake the 60 fps upright and crouched Meva deficits were 0.73 (0.59–0.81) and 0.86 (0.85–1.05), respectively, versus zero for both runs. Prone Meva still owed 1.53 (1.44–1.67). All gaits were back at baseline at three seconds, 16/16 each at each cap. These are per-bout readings with different final distances. No fatigue, stamina, loadout or animation speed setting changed. Repeated sprints, aim and firing penalties remain unmeasured. A next check would issue a second identical sprint at the one-second mark and compare it with rested controls.

Every unobstructed run and crawl reached a stationary state in the starting stance, 16/16 each at both caps. No backwards displacement was recorded. This does not guarantee accurate arrival. At 60 the upright and crouched sprints stopped at 8.66 (8.02–8.97) and 9.29 (8.93–9.83) m, the 8 m hops at 7.80 (7.55–8.16) and 7.91 (7.75–8.16) m. The next stopping check would use earlier braking by measured slide plus the next simulation step and score misses at one common target.

### Step-over controls

At each cap, 16/16 per method finished beyond the nominal slab with no wall and both foot points clear. With a wall at **0.25, 0.50, 0.65, 0.80, 0.95 and 1.20 m**, 16/16 direct steps per height landed beyond. Both foot points passed above in 16/16 for each of the first four heights and 0/16 at each of the last two. A direct ordinary run also landed beyond 1.20 m in 16/16 with 0/16 clearing the foot test. Native `playActionNow "GetOver"` entered the same step state 16/16 at every height but travelled zero against every actual wall. No crossing time exists for those 0/16 outcomes.

The probe sinks Land_Wall_IndCnc_4_F with its centre 0.75 m north of the fixture origin. Vertical and opposing horizontal GEOM rays measured the top and faces at 0.623 and 0.883 m north. It samples the LeftFoot and RightFoot Memory points in world coordinates relative to the soldier's starting position. For each point it clips straight segments between samples to the slab depth, measures the minimum height there and checks the final foot and body positions beyond the far face. This approximates the two point paths. Feet can move over 0.3 m between samples, there is a centimetre-scale origin offset, and no other body or equipment surface is checked. Visual clearance and the boundary between 0.80 and 0.95 m are unconfirmed. Next check the same poses with a nearby player and side-on capture. Cross MOVE on/off with both command types to separate their contributions.

## Commands and measurement

[probe.sqf](probe.sqf) is the executable sequence. A fresh B_Soldier_F per lane, one-man groups 15 m apart starting at x 2000 and y 2000–2500, no enemy, no human observer or client. One second of setup. The fixture uses `setUnitPos` UP, MIDDLE or DOWN and `switchMove` only to set the corresponding raised rifle Mstp ready stance, faces north, verifies pose and takes the shared clock mark immediately before issuing the movement in the same unscheduled block.

* For both sprint cases, disable MOVE before the mark. Issue `_u playMoveNow _move`, then six `_u playMove _move` entries in reserve. Upright uses `amovpercmevasraswrfldf` and at the first sample at or beyond 6.90 m `_u playMoveNow "amovpercmstpsraswrfldnon"`. Crouched uses `amovpknlmevasraswrfldf` and at 7.00 m `_u playMoveNow "amovpknlmstpsraswrfldnon"`. Re-enable MOVE after 1.25 s. The ordinary runs brake at 7.15 and 7.37 m. Prone gaits brake at 3 m with the prone Mstp. Part A supplied state names. All reported travel was measured in game.
* Native travel used `forceSpeed 20` then `doMove` 50 m ahead, ending with `doStop` and `forceSpeed -1` at 6.90 m upright or 3 m prone. This tests an urgent AI move, including its chosen transitions. STOP remained as ordered. For bCombat the timed command is `bcombat_fnc_hop_start` with an accepted 8 m plan from `bcombat_fnc_hop_probe`. All returned arrived with MOVE enabled and speed released.
* The direct step plays `aovrpercmstpsraswrfldf` once with MOVE off and lets it finish, returning MOVE after 2.5 s. Native GetOver keeps MOVE on. The plain run-through control brakes at 0.5 m.
* EachFrame on the local server measures net horizontal crossings, northward displacement, velocity, state, stance, release and cost through 8 s upright or crouched, 10 s prone, 4 s for wall lanes. Stop requires a stationary Mstp, speed below 0.05 m/s and under 0.05 m final drift from that stop. All 832 trials were local, alive and in the matching state at least once. No fixture exclusions. Cells with zero valid times record missed endpoints. The actual probe rates were 30.15 and 62.03 fps plain, 30.08 and 62.16 loaded. Within a mission the lanes share frames and load. They are not independent missions.

## How often it matters

The close-contact study at `ccc4b50`, `docs/research/close_contact.md`, “The still second of a run”, counts 1,558 direct starts in 4,481 cover runs at 80 m. It does not break out eligible straight, ready starts by stance. Two separate illustrative calculations apply that entire 34.8% share to each case. They cannot be added.

1. Upright Meva versus upright hop to 2 m, median gaps 0.104 and 0.114 s at 30 and 60. Applied to every direct start, 0.036 and 0.040 s per cover run.
2. Crouched Meva versus crouched hop, 0.037 and 0.047 s. The same calculation gives 0.013 and 0.016 s per run.

These differences include separate missions and controllers. Plain Mrun to 2 m was 0.7785 (0.630–0.960) versus Meva 0.795 (0.696–0.894) at 30, 16/16 each. An early advantage attributable to gait alone remains unresolved. A paired follow-up should alternate the two gaits across identical lanes and count ready starts by stance in real cover runs. The study's 159 obstacle refusals include unknown heights and types. No defensible frequency or saving for a step-over or prone alternative follows. No gameplay change or human test was made. Independent replay remains with the coordinator.
