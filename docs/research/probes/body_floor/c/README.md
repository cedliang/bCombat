# Prone to a forward run

[Shared instructions](../README.md) · [Question](../../../body_floor.md) · [Probe](probe.sqf) · [All cells](cells.tsv)

**There is a driven rise to either run.** The engine supplies an intermediate animation, and today's hop already uses it. Selecting its first frame directly gets the crouched runner going somewhat earlier on this open lane. Upright, it moves the run state earlier but loses time to the first two metres. An upright sprint connector is a separate option with a long slide after the stop command.

## Owner measurements

All times below are seconds, median [minimum–maximum], 18/18 per measured cell. The gap subtracts the explicitly driven rise median from the current hop median. The upright native order lets Arma select its gait. Full results for both owners at both rates include the other direct method, every control, all half-metre crossings and brake-to-stop-state timings in [cells.tsv](cells.tsv).

| Action at requested 60 fps, server owner | Floor (s) | Arma's soldier (s) | bCombat today (s) | Gap (s) | Can it be driven, and how | What went wrong |
| --- | --- | --- | --- | --- | --- | --- |
| Crouched run state | 0.936 [0.821–0.982] | 1.375 [1.270–1.761] | 1.0175 [0.840–1.148] | +0.0815 | Kneeling rise then Mrun | Stance alone reports crouch immediately |
| Crouched 2 m | 1.738 [1.624–1.785] | 2.180 [2.076–2.551] | 1.8205 [1.641–1.936] | +0.0825 | Same | Returns to standing after release |
| Upright run state | 1.300 [1.229–1.415] | 1.785 [1.724–2.050] | 1.385 [1.224–1.565] | +0.085 | Standing rise then Mrun | Arma often chose Meva |
| Upright 2 m | 2.1045 [2.031–2.204] | 2.2125 [2.111–2.437] | 1.997 [1.818–2.163] | −0.1075 | Same | Explicit rise lost the early lead |
| Sprint run state | 1.300 [1.212–1.391] | No isolated sprint order | No sprint hop | Unknown | Sprint rise then Meva | Explicit second clip blocked run entry |
| Sprint 2 m | 1.9045 [1.817–1.995] | Same limitation | Same limitation | Unknown | Same | One stop carried him to 7.81 m |

**Ranking by 2 m.** For requested 30 server, 30 HC, 60 server and 60 HC, in order, crouching saved 0.0855, 0.195, 0.0825 and 0.1795 s against the hop. Upright lost 0.146, 0.1005, 0.1075 and 0.035 s. Simply asking for upright Mrun with `playMoveNow` took 2.0135 [1.834–2.124] s to 2 m on the 60 server, 18/18. This was faster than explicitly starting the rise, and slower than the current hop. The other caps and roles also favour queuing over explicitly starting the upright rise at 2 m.

For scale, the parent investigation's recount of `claude/close_contact`, “The still second of a run”, finds 441 first hops with a stationary prone sample within 0.35 s of the request in 4,481 runs. Applying the crouched median gaps to every one of those gives **0.008–0.019 s per cover run**. This is a scenario calculation. Their exact gait, readiness and ability to use this start in combat are unknown. The published 0.37 s per run includes all posture changes. Test an actual interrupted cover move before assigning it a saving. No positive saving for the upright rise and no sprint frequency to weight.

**Observation quality.** No setup exclusions in 864 starts. Every owner frame was sampled. Plain achieved 30.13, 30.11, 62.08 and 62.05 fps on the actor in the order above. Loaded achieved 30.11, 30.11, 61.99 and 62.10. With HC the corresponding server rates were 30.12 and 62.12 plain, 30.11 and 62.08 loaded. All eight focused missions passed, with the usual pre-mission Linux content notice and no harness script diagnostics. Fixed lane order and different wave sizes can shift response by a simulation step. Small differences need a fresh replay.

The direct arms exercise entries selected from the Part A configuration inventory at `b05f777`. The named prone rifle stop declares links to rises ending in kneeling and standing rifle stops. Each names the corresponding raised run as an interpolation target. The sprint entry names a second clip via ConnectTo. The subgraph does not rule out other links elsewhere. Observed frame-by-frame on these lanes, both ordinary rises ran straight into Mrun without a sampled stationary pause at the top. The soldier can already report CROUCH at the start of the rise with his eyes still at prone height.

**Controls and failures.** The duplicate explicit kneeling rise changed the 2 m median by at most 0.057 s across cap and owner. Starting the same queued crouched run already kneeling removed the rise and cut the 2 m median by at least 0.74 s. For the direct sprint path, all 72 entered the second clip on their own and reached Meva. Explicitly playing that second clip in the extra arm gave 0/18 Meva and 0/18 brakes in each cell. All 72 were still in it at six seconds. The body drifted past the displacement thresholds without running. The distance-triggered stop never fired and the probe left MOVE disabled on those subjects. Their later drift cannot establish that they obeyed the next order.

**Stopping.** Every normal direct start and every hop reached a stop state, settled, and passed the fresh-order check. All 144 hops finished as arrived. The direct kneeling rise had 0.648 m forward travel after the brake, with no backward step over 0.032 m throughout. The direct upright rise had 0.849–1.636 m, the sprint 1.091–2.102 m. One sprint on the 60 server exceeded 7 m. These arms had stood up again at six seconds even after a kneeling stop. Native Middle held the crouch. Native Up used the sprint connector in 68 of 72 starts.

**Scope.** No evidence here about direct transition from a moving crawl or unfinished dive, occupied routes, observer-side appearance, or player equivalence. Replay the same starts during a native crawl and a diving transition for the first two cases. Repeat on top of a still-active earlier move for stale-route risk. Use a connected player to watch the same two bodies and time a player starting beside them to check presentation and speed. No human playtest, locality transfer, full suite or gameplay change.

## Replay

Load the testing skill and test guide as in the shared instructions. In a fresh worktree at this probe revision, run from its root

```sh
python3 docs/research/probes/body_floor/c/run.py
```

The [reader](run.py) launches eight queued missions sequentially. Logs and regenerated cells stay in `.hemttout/test/body-c/`. Use `--read` to recount, `--out .hemttout/test/body-c-replay` for a separate copy and `--resume` only to skip complete logs with this exact probe. The checked-in cells are the author's measurements. Each `BODY_FLOOR rise` array is keyed by method, gait and replica number. It gives the initial pose and goal, shared clock, local and movement checks, brake, verdict at six seconds and progress under a fresh order. The matching `state` arrays give elapsed seconds, animation, stance, northward displacement and eye height above the unit origin at each state change.

## Setup and clocks

Plain Arma 3 Linux x64 2.22.154089 Stable first, then the same engine with CBA 3.20.0.261124 and `58724f7` at shipped settings. No human observer, fire, enemies, damage or previous orders. No change of detail distance. A fresh VR mission per arm set, cap and role. One local NATO rifleman per group, facing north. The first lane starts at (2100,3000), with 20 m between lanes east and 100 m between waves north. Plain missions run three waves of 60, loaded missions two waves of 18. Each case has 18 different soldiers. They share a mission and frame clock. Use the starts as observations within those missions.

- Use `setUnitPos "Down"`, then `switchMove` into the matching rifle stop. Wait 0.6 s. A pilot found that the idle state could already have replaced the ready pose. In one unscheduled call release the stance order with `setUnitPos "AUTO"` and select the ready pose again for all arms. Confirm a stationary local rifleman, matching posture before and after, eye height change below 5 cm, facing within 1° of a goal 6 m north. The already crouched control uses Middle and a kneeling rifle stop.
- Start the shared mission clock immediately before command issue. Exclude prior selection and the loaded arm's dry `bcombat_fnc_hop_probe` check. Call `bcombat_fnc_hop_start` with the chosen gait on that plan. This measures an admitted hop in isolation. No cover decision or route request. In native lanes use `setUnitPos "Middle"` or `"Up"` followed by `doMove`. No barrier at the six-metre mark.
- Record at issue and every owner frame through six seconds. Run entry means first matching forward Mrun, also accepting upright Meva for native Up. Sprint lanes require upright Meva. Stance can change immediately while the eyes are still near the ground. Report the actual gait separately from net horizontal displacement of 0.5 and 2 m in any direction. Report each crossing independently, including one achieved before running. Never turn a miss into a time.
- Check forward progress, any backward step, maximum lateral drift, the brake and the first matching stop state. The distance after braking includes residual motion up to six seconds. At six seconds check speed below 0.1 m/s, northward change under 0.1 m since 5.5 s, MOVE, TARGET and AUTOTARGET enabled and no STOP. Order a further 12 m north by `doMove` and require another 0.5 m north within three seconds. No extra movement commands or repair before that order. This checks freedom to move again. There is no interrupted MOVE or ATTACK spline here.

## Start and release exercised on plain Arma

These calls are for the quiet, eligible test body. No playback rate change. From ready `amovppnemstpsraswrfldnon` with the clock already marked

```sqf
_u disableAI "MOVE";
_u setUnitPosWeak "Middle";
_u switchMove "amovppnemstpsraswrfldnon_amovpknlmstpsraswrfldnon";
_u playMove "amovpknlmrunsraswrfldf";
_u playMove "amovpknlmrunsraswrfldf";
// At the first sample at least 5 m north of origin
_u playMoveNow "amovpknlmstpsraswrfldnon";
// At the first sample at least 0.75 s after brake
_u enableAI "MOVE";
```

For upright substitute Up and `perc` for `pknl`. For the sprint use Up, the rise ending `_amovpercmsprslowwrfldf`, two queued `amovpercmevasraswrfldf` and the upright stop. Leave the intervening `_2` to Arma. The queue comparison instead uses `playMoveNow` on the intended run plus one `playMove` on that run, without the explicit rise. These plain arms hold only MOVE. The current [hop](../../../../../addons/main/lib/hop.sqf) additionally owns target features, speed, steering, queue maintenance and braking. Never switch directly from prone to a running body in these probes.
