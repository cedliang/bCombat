# Native lateral adjustment around cover

[Research queue](README.md) · Last updated 2026-12-18 · Tested ref `1f86e8e` on `codex/native_lateral_adjustment` (base `6123611`, executable baseline `4cae5aa`) · Fixtures in [probes/native_lateral_adjustment](probes/native_lateral_adjustment/README.md) · Implementation record: [native lean](../plans/native_lateral_adjustment.md)

## Answer

**The kneeling native adjustment works as a lean round the end of a wall, not as a way to move.** Entered with `playMoveNow` of its entry transition, it fires within about half a second and keeps two or three torso points behind the wall from a narrow band of positions. A native restore returns the soldier to the neutral kneel, always a fixed distance to the side. The [prototype](../plans/native_lateral_adjustment.md) uses it as one more pose in the existing opening comparison and restores it whenever the look ends. In a benchmark of settled holds just inside the end, 44 of 120 soldiers leaned and 43 hit the opponent with the torso screened, against none on the parent build. Every lean was restored, and every soldier obeyed the next order.

The opportunity is narrow:

- On this wall the band is about 0.2 m wide on the right and 0.1 m on the left. It sits roughly 0.3 m further back from the wall end than the neutral kneel's own window.
- Ordinary Halt stops land half a metre to a metre deeper. In the natural encounter the soldier never reached the band.
- The engine often fires blind into the wall the moment it appears. Every soldier in the band who did not lean had done so.
- The engine fires only at a contact it is still tracking. A soldier whose last sighting is about ten seconds old leans out and never fires.

Everything here was measured on one concrete wall (`Land_CncWall4_F`), one rifleman class (`B_Soldier_F` with an MX) and flat VR ground. The engine was Arma 3 2.22.154089 x64 (Linux dedicated server) with CBA 3.20.0.261124.

| Question | Short answer |
| --- | --- |
| Residual displacement | Every restore leaves the kneeling soldier 0.17 m right (right lean) or 0.22 m left (left lean). Standing it is 0.44 / 0.37 m. The exit command does not change it. Two cycles drift 0.30–0.35 m |
| The adjusted pose for observing and firing | Kneel right moves the eye 0.42 m right and 0.08 m down, and the torso 0.18–0.40 m. Kneel left moves the eye 0.51 m left and the torso 0.25–0.36 m. Fired within 0.4–0.6 s with the fast entry, 33–35 shots per 20 s, 84–85% of the window protected |
| Restoring without displacement | Not with any replicated command. Only `switchMove` returns to zero, and it is local effect and a teleport. Rejected |
| Deferring restoration | Safe while the soldier stays on his STOP and still sees. Any movement order walks him off leaned, so restoration cannot be deferred past an order. The prototype restores on any order, pressure, grenade, lost view or end of task |
| Native resolution | None. The engine never leaves the adjusted pose on its own. Not with time, turning, `doWatch`, `AWARE`, `setUnitPos` or travel. A soldier who walks while leaned stops leaned |
| Cost of the persistent gait | The adjusted walk and run move at about the neutral speed. The cost is the delay to start (about 5 s more after the action entry, about 2 s after the fast entry) and arriving still leaned, out of position and with the stance request ignored |
| Alternative mechanisms | `moveTo` ignores goals under about 1 m. `setUnitPos` has no lateral effect. The adjustment action and `playMoveNow` of the settled state hold fire for about 7 s. Teleports and animation speed are anti-goals |
| Procedural lean | No AI route found. Q/E has no action mapping or setter; `getLeaning` stays zero ([earlier study](cover_participation.md#which-player-controls-can-ai-actually-use)) |
| Perceived-only recognition | Feasible. The lean is projected from the soldier's own pose and fixed per-pose offsets, then tested against his own threat estimate with the existing eye, muzzle and hard-cover rays. The side and residual come from the same projection. No observer position is used |
| Walk then adjust | Fails at this scale. Goals under about 1 m count as reached, and longer walks land 0.6–0.9 m short. The bands are 0.1–0.2 m wide |
| Improving partially productive positions | A lean and immediate restore is a fixed 0.17 m step right, ready to fire about 1 s after the step begins. From a blind kneel 0.17 m inside the neutral window, five of six exit delays averaged 31.5–33.5 protected shots. Not implemented: the parent study rejected the two-pulse step, and it needs its own guard |
| Left/right asymmetry | Strong. The eye sits right of the body, so the right lean keeps more torso screened. The left band is half as wide and the neutral kneel never gets a protected look on the left. The left residual is larger |

## Question and scope

The [cover participation study](cover_participation.md#is-a-native-lateral-adjustment-viable) found the native adjustment moves the soldier and that he did not fire for six seconds after the action. The [blocked-view walk](../plans/cover_edge_response.md#experiment-and-conditions-for-proceeding) then excluded the adjustment-and-return pair as a repositioning tool.

This study asks whether the adjusted pose itself is useful: a soldier holding cover just inside the end of a wall leans out to fire and leans back. It answers the brief's twelve questions above.

Competing explanations for the earlier silence:

- the adjusted pose cannot fire;
- the AI does not engage from it;
- the action entry holds the unit.

They are told apart by entering the same state with different commands at a fixed position.

**Out of scope:**

- other walls, low walls and windows;
- other weapons, launchers and pistols;
- prone adjustments;
- player-led squads in play;
- survival with damage.

## Prior evidence

- [Cover participation](cover_participation.md#the-animation-moves-the-soldier): `AdjustR`/`AdjustL` displacement tables. Q/E unavailable to AI. A Move from an adjusted pose takes 7–10 s to gain 0.4 m. No outgoing events from adjusted holders in six seconds.
- [Blocked view near a wall end](../plans/cover_edge_response.md): the parent branch. Its natural approaches stop 0.9–1.4 m inside the wall end (`ab1-90252dd8b0ef`). Its edge walk lands at 2.67–2.70 m (protected) or 2.57–2.59 m (short).
- Code inspection at `6123611`:
  - [opening comparison](../../addons/main/lib/utility.sqf) `bcombat_fnc_opening_choice`;
  - `bcombat_fnc_cover_rises` in [cover.sqf](../../addons/main/lib/cover.sqf);
  - the fire task's peek (`bcombat_fnc_task_fire_update_peek`, `bcombat_fnc_task_fire_raise`) in [task.sqf](../../addons/main/lib/task.sqf).
- `CfgMovesMaleSdr`, extracted from the seeded server's `anims_f.pbo`:
  - The adjusted kneel `AadjPknlMstpSrasWrflDright` is reached from the neutral kneel through `AmovPknlMstpSrasWrflDnon_AadjPknlMstpSrasWrflDright`.
  - `RifleAdjustRKneelActions` maps the turn actions back to the same settled state, so turning keeps the lean.
  - Adjusted walk and run states exist (`AadjPknlMwlkSrasWrflDf_right`, …).

## Reproduction

All runs used the dedicated-server harness on dev.home.arpa with no headless client unless stated:

- engine 2.22.154089 x64 and CBA 3.20.0.261124;
- VR world;
- the build named for each run.

The probes are in [probes/native_lateral_adjustment](probes/native_lateral_adjustment/README.md), with run commands and readers.

The fixed-position probes:

- place one rifleman per lane 1.9 m behind the centre of a `Land_CncWall4_F` (bounding box ±2.68 m wide), at a chosen lateral offset `x`, facing north;
- place an opponent 75 m north, standing and passive;
- let the soldier acquire the opponent with no wall for 8 s, then show the wall;
- run the arm at 12 s and count 12–32 s.

`x` is the soldier's origin. His eye sits about 0.12 m right of it in the neutral kneel.

The observer, which never feeds the soldier, records:

- VIEW from the soldier's eye to the opponent's eye;
- which of pelvis, spine2 and spine3 the wall screens from the opponent's eye;
- every shot and every shot that reaches the opponent (a link).

"Protected" means a clear view with at least two torso points screened. Each fixed arm ran in two missions. The geometry repeated to the centimetre; shot counts varied.

## Results

### Mechanics (`lean_mech.sqf`, one mission, 39 lanes)

Offsets below are from the neutral kneel, in metres, positive to the soldier's right. They were measured at 2.3 s after entry and again at 15.9 s.

| Pose | Eye x | Eye z | Pelvis | Spine2 | Spine3 | Origin while leaned | Origin after restore |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Kneel right | +0.42 | −0.08 | +0.18 | +0.35 | +0.40 | +0.21 | +0.17 |
| Kneel left | −0.51 | 0.00 | −0.25 | −0.32 | −0.36 | −0.27 | −0.22 |
| Stand right | | | | | | +0.54 | +0.44 |
| Stand left | | | | | | −0.46 | −0.37 |

**Exit commands.** The following all restored the neutral kneel with the same +0.17 m:

- `playActionNow "PlayerCrouch"`;
- the opposite adjustment action;
- `playMoveNow` of the neutral kneel;
- `playMoveNow` of the exit transition;
- the queued variants.

`switchMove` of the exit transition returned to exactly zero. It has local effect and skips the animation, so it is diagnostic only.

From a standing or prone lean, the opposite adjustment action returns to neutral. A `Stop` does not ([earlier study](cover_participation.md#the-animation-moves-the-soldier), 0/16).

**Native resolution.** The settled lean was still held at 15.9 s with no command. It was also held after:

- `doWatch` to the front right and to the rear left (the soldier turned 30° and 90°, still leaned);
- `AWARE`;
- `setUnitPos "UP"`, `"DOWN"` and `setUnitPosWeak`.

A `doMove` 15 m forward or back:

- started 7.7–7.9 s after the lean began, whether issued at 0, 0.3, 0.8 or 2.5 s. The neutral control started 0.4 s after the order;
- travelled in the adjusted run and walk, at about the neutral speed (5.4 s for 14.4 m against 5.4 s);
- **stopped leaned** (`aadjpknlmstpsraswrfldright`) at the goal.

A sideways `moveTo` of 1.5 m produced no movement in either pose.

### Entering and firing (`fireGate`, `pmtR`, `pmtL`, `fireLong`, `fireNfat`)

At x = 2.35 m on the right, two missions per arm. "First" is the first shot after the command at 12 s.

| Arm | First shot (s) | Shots, protected | Links, protected | Protected share |
| --- | ---: | ---: | ---: | ---: |
| `AdjustR` action, held | 7.6, 7.7 | 24.5 / 24.5 | 17.5 / 17.5 | 0.98 |
| `playMoveNow` settled state | 7.6, 7.6 | 25.5 / 25.5 | 15.0 / 15.0 | 0.99 |
| Action, then `playMoveNow` settled | 7.8 | 12.0 / 12.0 | 8.0 / 8.0 | 0.98 |
| **`playMoveNow` entry transition** | **0.4, 0.5** | **34.5 / 34.5** | **20.0 / 20.0** | 0.85 |
| Same, second pair of missions | 0.6, 0.6 | 33.0 / 33.0 | 17.5 / 17.5 | 0.84 |
| Fast entry, `setUnitPos "UP"` 1 s later | 0.7, 0.5 | 35.0 / 35.0 | 19.0 / 19.0 | 0.78 |
| Fast entry, prone transition 2 s later | 0.6, 0.5 | 30.5 / 30.5 | 2.0 / 2.0 | 0.10 |
| Fast entry, `doMove` 1 s later | 0.6, 0.6 | 23.0 / 13.5 | 10.5 / 7.0 | 0.06 |
| Fast entry, restore 3 s later | 0.6, 0.6 | 6.0 / 6.0 | 4.0 / 4.0 | 0.14 |
| Two cycles of 2 s lean and 2 s kneel | 0.7, 0.6 | 30.5 / 27.0 | 12.5 / 11.0 | 0.79 |

With the action held, `doFire` and `fireAtTarget` issued every second did not bring the first shot before 7.5–7.8 s (`fireLong`, x = 2.3–2.5). In the neutral kneel `fireAtTarget` fired at 0.1–0.2 s where the soldier could see (`fireNfat`).

**The adjustment action and the settled state hold the AI for one idle cycle. The entry transition does not.** The animation is identical. The prototype uses the transition.

The prone arm kept firing into the wall: 30 shots and two links. Its residual was 0.17 m.

### Where the lean sees and stays screened

Right side, x is the origin before the lean. The cells are protected shares of the 20 s window, for the lean held throughout (`long`, `pmT`) and the neutral kneel (`stay`). The 2.2 m lean cell comes from a 5.5 s action lean (`fireR1`), which never saw.

| x (m) | 2.1 | 2.2 | 2.3 | 2.35 | 2.4 | 2.5 | 2.6 | 2.65 | 2.75 | 2.9 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Lean right | blind | blind | 0.98 | 0.84–0.85 | 0.85–0.99 | 0.01 (seen, 1 of 3 screened) | | | exposed (0.95) | |
| Neutral kneel | blind | blind | blind | | blind | blind | partial view, 11 shots | partial view, 11 shots | **1.00** | exposed (0.56) |

Left side:

| x (m) | −2.3 | −2.35 | −2.4 | −2.45 | −2.65 | −2.8 | −2.95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Lean left | 0.39 | **0.91** | 0.68 | exposed (0.49) | exposed | exposed | exposed |
| Neutral kneel | blind | blind | blind | blind | blind | exposed (1.00) | exposed (1.00) |

The right lean's band, about 2.25–2.45 m, lies 0.3 m deeper than the neutral band of about 2.62–2.75 m. The left lean's band is about 2.32–2.42 m. **No neutral left position was protected.** Mirroring the right-hand geometry does not work.

A right lean at 2.5 m sees with only one torso point screened. The parent's short edge walks land at 2.57–2.59 m, beyond the lean band and just short of the neutral one. The lean does not rescue such a landing; a few centimetres more in the neutral kneel would.

### Exit timing and the 0.17 m step (`fireP`, `firePL`)

The fast entry at x = 2.45 m, then `PlayerCrouch` after a delay:

- **0.05 s:** a no-op. The transition had not started and still played; the soldier stayed leaned.
- **0.15 s:** one of two no-ops.
- **0.25 s or more:** a complete restore, 0.17 m right of the start, landing at 2.62 m inside the neutral window. The first shot came 0.9–1.8 s after the entry. Five of the six delays from 0.25 to 1.0 s averaged 31.5–33.5 protected shots over their two missions; the 0.45 s arm averaged 6.

On the left at −2.45 m the same step lands at −2.67 m. That is blind in neutral, and no shots followed any exit at 0.35 s or later.

**No graded or partial lean exists.** The pose is either the transition or the full lean. The restore never stops part way.

### Walk then adjust (`walk_lean.sqf`, two missions)

bCombat was off. `doStop` plus `moveTo` aimed at a lean band or the neutral band.

- Goals 0.6–0.9 m away never moved the soldier.
- From 1.39 m the soldier landed at:
  - 1.85–2.06 m for a 2.70 m goal;
  - 1.48–1.65 m for a 2.37 m goal.
- On the left, from −1.41 m he landed at:
  - −2.15 to −2.37 m for a −2.97 m goal;
  - did not move for a −2.35 m goal.
- No lane in either mission produced a shot.

`moveTo` cannot place a soldier within a 0.1–0.2 m band.

### Tracking, blind fire and stop depth (benchmark pilots)

Pilot A/B runs of `bench_lean`: `ab1-2e07e7100323`, `ab1-9902a72a7f7a`, `ab1-5fde3f6f5038`, `ab1-30846c194f19` and `ab1-166833b15052`. Two of them carried temporary instrumentation that is not on the branch. They showed the following.

**Tracking.** Leans that began with the engine's own last-seen age near zero fired 10–17 shots. Leans begun when the engine's last-seen time had stayed frozen at the moment the wall appeared, about 10–12 s old, fired none. Yet `checkVisibility` from the leaned eye read 1, and `aimedAtTarget` stayed near zero. Within the fire task's contact delay the engine did not renew its sighting from the new eye. The prototype therefore leans only within 2 s of the soldier's own sighting.

**Blind fire.** In the settled scenario, half or more of the lanes on every build opened with the engine itself firing about 19 rounds into the wall in the first 9 s, with no link. When it happens the sighting goes stale before any lean becomes possible. The final comparison confirmed it. Lean-lane soldiers fired blind in 17/30 on `4cae5aa` and 22/30 on `6123611`. On the tested build all 76 soldiers who did not lean fired blind.

**Stop depth.** In the natural-approach scenario, Halt stopped soldiers 0.9–1.4 m inside the wall end, as on the parent. No lean was admitted.

**Second leans.** Before the screen gate, a second lean in the same hold started 0.17 m further out. The table gives the origin while leaned, after the entry's own 0.17–0.21 m of root motion, from the polls of five pilot runs.

| Lean | Origin while leaned (m) | Torso points screened, share of samples | |
| --- | ---: | ---: | ---: |
| First right | 2.4 | 3 in 100% | |
| First right | 2.5 | 2 in 93% | |
| First right | 2.6 | 2 in 95% | |
| First left | −2.7 | 2 in 76% | 3 in 24% |
| Second right | 2.7 | 1 in 95% | |
| Second right | 2.8 | 0 in 89% | |
| Second left | −2.9 | 0 in 100% | |

The neutral kneel after restores was screened at:

- all three points up to 2.58 m;
- three points in 39% and two in 61% at 2.65 m;
- one point in 88% at 2.75 m;
- none in 68% at −2.83 m.

The prototype requires two screened points both in the lean and in the kneel its restore leaves. It allows at most two leans per hold. With those gates, every leaned sample in the final comparison kept at least two points.

The final benchmark comparison is in the [implementation record](../plans/native_lateral_adjustment.md#results-and-handoff).

## Implications

**Findings**

- The adjusted kneel is a usable firing pose. The "no outgoing events" in earlier work came from the action entry holding the AI, not from the pose.
- The pose is a lean with a fixed sideways cost, not a step. No exit avoids the residual.
- The useful band sits deeper than the neutral window and is narrower on the left.
- The engine must still be tracking the contact for the lean to fire.

**Interpretation**

- **When the lean pays.** It is worth offering only in the "just inside the end" geometry. A soldier there sees nothing in the neutral kneel yet is close enough to lean out. That geometry arises after a settled hold, a hand-placed mission position or a walk that stopped short. Ordinary Halt rarely produces it.
- **Value in typical fights.** It will be rare until something places soldiers 0.25–0.45 m inside an end. In the benchmark's natural encounter it never fired.
- **Blind fire competes with it.** The engine's own blind fire into the wall stales the contact before any lean can help. Recognising that a soldier is shooting into his own cover is the most promising next trigger. It would need its own study.
- **The 0.17 m step.** As a deliberate step it would turn some blind kneels just inside the neutral window into protected ones within a second. It needs its own ownership argument: it is movement, it accumulates, and it repeats the pattern the parent excluded.

**Would change the conclusion**

- a wall or weapon whose bands differ widely;
- a way to keep the engine tracking across a lean;
- a placement mechanism with better than 0.2 m accuracy.
