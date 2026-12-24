# H • Firing while an animation carries the rifleman

[Brief](../../../body_floor.md) · [Probe](probe.sqf) · [Recount](recount.py) · [Author cells](cells.tsv)

**A crouched soldier discharged his rifle during a driven tactical stride (`Mtac`) only when the probe pulled the trigger.** On the ordinary forward run (`Mrun`) that the current hop uses, even that trigger test gave no shot. Leaving both targeting features on in plain Arma did not produce a shot in either driven stride, even with an explicit fire order. This feasibility test offers no evidence of AI-controlled fire on those strides.

## Outcome

Times are mission seconds from cue to the first qualifying rifle event, median [minimum–maximum], valid times / attempted. The same counts hold at **each** cap unless separated as 30 / 60. A dash marks an inapplicable arm. No time exists with no event.

| Action | Floor (s) | Arma's soldier (s) | bCombat today (s) | Gap (s) | Can it be driven, and how | What went wrong |
| --- | --- | --- | --- | --- | --- | --- |
| Fire during crouched Mrun, autonomous | 0/16 | 0/16 | 0/16 | Unknown | Direct stride, native doMove, current hop | One native lane at 30 never showed the moving stride after cue |
| Fire during Mrun, doFire | 0/16 | — | 0/16 | Unknown | Order in motion | Contact shots waited for a stop state |
| Fire during Mrun, trigger | 0/16 | — | 0/16 | Unknown | Single trigger pulse | No bullet even with targeting on |
| Fire during Mtac, autonomous or doFire | 0/16 each | — | — | Unknown | Direct tactical stride | Neither produced fire in stride |
| Fire during Mtac, trigger | 0 [0–0], 16/16 | — | — | Unknown | Direct stride, one trigger pulse | No target, no aiming test |
| Fire during native Mwlk | — | 3.246 [3.028–4.087], 7/16 at 30<br>3.283 [3.114–3.374], 6/16 at 60 | — | Unknown | Native doMove | Walking near the endpoint |

The static trigger control and its duplicate gave 0 [0–0] s, 16/16 apiece in each mission. The shot callback saw the tactical stride moving north at about 2.27 m/s. All 32 such bullets exceeded 802 m/s, with at least 0.45 m progress on each side of every callback. The run was faster at about 2.93 m/s. The trigger was a single pulse so the negative result is specific to that timing. The native soldier received MOVE in all 32 cases and could fire before starting, or while slowing. A time to any shot would confound these states.

**Read in configuration.** In each mission, CfgMovesMaleSdr States returned `disableWeapons` and `disableWeaponsLong` of 1 and 1 for both upright and crouched raised forward Mrun, 0 and 0 for both Mtac variants and the crouched raised stop. This agrees with the trigger contrast. Only the crouched actions ran. The values alone cannot explain AI firing behaviour.

**Limits and next check.** No comparable gap or ranking by seconds saved per cover run. The contact fixture gives no frequency of safe shots during real cover travel, and the one successful trigger test has no target. To distinguish a firing decision from a mechanical limit at walking speed, repeat the known-target lane with a direct crouched `Mwlk` and compare its in-motion events with the native walk. The role of target handling itself remains unconfirmed. The smallest check holds gait and drive constant and varies just the two targeting locks. No hosted game, transfer, observer appearance or player comparison was tested.

**Contact and controls.** In all 192 driven contact trials a shot eventually came, always in the stop state. On the current hop the first autonomous shot was at 3.6355 [3.324–3.886] s at cap 30 and 3.5825 [3.407–3.917] s at cap 60, each 16/16. Staying still in the loaded mission gave 0.083 [0–0.199] s and 0.072 [0–0.178] s respectively, each 16/16. Only 64 of the 192 were loaded hops. Including the separate trigger range, all 96 hops entered the requested stride, had MOVE, TARGET and AUTOTARGET off at cue, reported arrival, had those three flags back on and had stopped moving north by the final sample. All 192 directly animated plain trials also left their stride with final north speed below 0.25 m/s. See [all timing cells](cells.tsv) for both cues and each build.

## Method

All observations came from Arma 3 2.22.154089 Stable Linux x64 dedicated servers, no player or client. The local shooter and passive target shared the server. One new VR mission per cap and build, plain Arma first. With CBA 3.20.0.261124 and bCombat `58724f7`, settings stayed at shipped defaults including 1,250 m detail distance. We called the existing hop executor explicitly. Nothing here measures how often the mod chooses to engage or move.

- Each trial began with a fresh west rifleman, MX with 30 rounds, crouched, facing north, YELLOW, MOVE and FIREWEAPON locked. During 1.1 s of preparation, each contact lane had one visible invulnerable east rifleman with AI disabled, revealed at level 4 about 50 m ahead. On a separate range the trigger trials had **no enemy**. No script steered the aim. The only heading write set up the initial pose.
- In one unscheduled block, `switchMove` to `AmovPknlMstpSrasWrflDnon`, enable MOVE for travel, check readiness and mark immediately before issue. The native arm issued `doMove` 11 m north. Directly driven arms disabled MOVE again and issued `playMoveNow` followed by two `playMove` requests for the same state, either `AmovPknlMrunSrasWrflDf` or `AmovPknlMtacSrasWrflDf`. They left TARGET and AUTOTARGET enabled. Brake by `playMoveNow` of the raised stop at 10.37 m forward or 4.2 s, whichever came first. Observe to 5.25 s, enable MOVE and clean up. The stop and release under an existing mission order remain untested.
- The loaded arm passed the same 11 m point and `"crouch"` to [`bcombat_fnc_hop_probe` and `bcombat_fnc_hop_start`](../../../../../addons/main/lib/hop.sqf) without changing the gait table. The hop owns its own braking and cleanup. In the static controls MOVE stayed disabled.
- On the first local frame at least 0.85 mission seconds after issue, lift the FIREWEAPON lock. This is the **cue**. For autonomous fire give no other instruction. For ordered fire add `_u doFire _e` once. This tests discharge after an order in YELLOW, where free fire is also possible. For the separate trigger test issue `_u forceWeaponFire [currentMuzzle _u,"Single"]` once. No projectile was created by script. A trigger pull proves a mechanical possibility only. No hit, aim quality, fire safety or permission to fire follows from it.
- In each local `FiredMan` callback record time, state, stance, heading, ASL position, velocity, weapon, mode, ammo, projectile speed, feature flags, hop status and locality. Confirm a rifle bullet faster than 100 m/s and cross-check magazine consumption. For **in stride**, require that exact animation at the event, crouched, north velocity over 1 m/s, at least 0.5 m forward, and over 0.1 m further north on each side of the event, comparing with the first sampled frames at or after ±0.32 s. Driven shots also require the expected MOVE and targeting flags and a still active, unbraked drive. Retain shots from other states separately. `EachFrame` samples can repeat a distant soldier's last simulation step.
- For contact use up to nine simultaneous lanes on a 3 km square grid from (200,200). Shift this grid east and north by 0, 850 or 1,700 m between waves. Former enemies stay over 750 m away. Before contact, the trigger lanes face north in parallel 5 m apart, y 2530, x 2472–2627 and 5472–5627. Nobody returns fire. They share the range and the same frame. These are repetitions within missions. The ranges describe observations, with no estimate of independent sampling error.

## Run record

Two preliminary nine-lane plain missions at cap 30 calibrated the run and tactical-stride contrast. The tactical trigger fired during movement and the run trigger did not. Both pilots are excluded from the counts. All four measurement missions passed the focused harness checks. Across 480 attempts there were no fixture exclusions, no pre-cue shots, no magazine/event mismatches and no harness script diagnostics. The usual Linux content notice and looped-animation warnings appeared at startup. Measured frames per real second over the whole probe were 30.12 and 62.05 plain, 30.10 and 62.08 loaded.

## Replay

Follow the [shared instructions](../README.md) including the testing skill. From the worktree root run

```sh
python3 docs/research/probes/body_floor/h/run.py
```

Four queued fresh servers run sequentially. Logs and a new `cells.tsv` stay under `.hemttout/test/body-h/`. Use `--out DIR` to separate replays and `--read` to recount the four logs there. The opt-in probe checks its own fixture and endpoints. It makes no regression suite or transfer claim.

Each `BODY_FLOOR` lane gives id, method, setup, clock mark, cue, motion checks, final state, shot count and expected stride. The shot rows give id, seconds since cue, forward displacement, progress on either side and the callback data. IDs from 100 upward are on the trigger range. The reader prints arm-specific fixture exclusions, end states, shots by animation and motion checks. In the cells, valid means measured first-shot times for that endpoint. A missing shot counts against attempted and contributes no time. Missing times are blank. Zero means the shot event occurred in the cue frame.
