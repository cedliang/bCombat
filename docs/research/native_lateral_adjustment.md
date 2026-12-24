# Native lateral adjustment around cover

[Research queue](README.md) · Reviewed 2026-12-20 · Tested refs on `codex/native_lateral_adjustment`: `1f86e8e` (first study), the corrected prototype `f8f392b` and the candidate `978a05c` (second study). Base `6123611`, executable baseline `4cae5aa` · Fixtures in [probes/native_lateral_adjustment](probes/native_lateral_adjustment/README.md) · Implementation record: [native lean](../plans/native_lateral_adjustment.md)

## Answer

**The kneeling native adjustment works as a lean round the end of a wall, not as a way to move.** Entered with `playMoveNow` of its entry transition, it fires within about half a second and keeps two or three torso points behind the wall from a narrow band of positions. A native restore returns the soldier to the neutral kneel, always a fixed distance to the side. The [prototype](../plans/native_lateral_adjustment.md) uses it as one more pose in the existing opening comparison and restores it whenever the look ends. In a benchmark of settled holds just inside the end, 44 of 120 soldiers leaned and 43 hit the opponent with the torso screened, against none on the parent build. Every lean was restored, and every soldier obeyed the next order.

The opportunity is narrow:

- On this wall the band is about 0.2 m wide on the right and 0.1 m on the left. It sits roughly 0.3 m further back from the wall end than the neutral kneel's own window.
- Ordinary Halt stops land half a metre to a metre deeper. In the natural encounter the soldier never reached the band.
- The engine often fires blind into the wall the moment it appears. Every soldier in the band who did not lean had done so.
- The engine fires only at a contact it is still tracking. A soldier whose last sighting is about ten seconds old leans out and never fires.

**Second study (2026-12-19): obstructed fire is a usable trigger; a changing bearing is not.**

- **Why blind fire defeated the lean.** When a wall cuts the view, the engine keeps the soldier's own sighting current for six to seven seconds, and the lean then hits within about a second. In that window the engine often fires 11 to 20 rounds into the wall. Those shots restart the initiative lull of 3–9 s, which outlasts the sighting, so the voluntary look arrives at a stale contact. Once the sighting is about 1.5 s old, a lean's first hit takes 11–17 s, so relaxing the 2 s gate would only admit useless leans.
- **The trigger.** The soldier can recognise the obstruction legitimately: his own round strikes his cover about a metre from the muzzle and does not pass through it. Running the existing comparison at once on that evidence turned 7 of 18 protected responders into 18 of 18 in the benchmark, first at 1.5 s instead of 2.8 s. Rounds that pass through a tin wall are left alone.
- **The artificial timing.** The blind fire comes from the fixture giving the wall and the permission to fire in the same frame, and from soldiers already firing when their view is cut. With the wall standing 2 s first, no soldier fired blind and the corrected prototype already leaned in 36 of 36 lean-lane holds.
- **Changing bearings.** While a contact walked behind the cover line and back, a lean would have seen him screened in about half the holds. That came to about 7 s per hold, usually a spell of about 4 s on the way out and another on the way back. At every such moment the soldier's own sighting was at least 3.1 s old (108 of 108 logged moments), and the mechanism never offered a lean. A lean deep enough in the shadow to stay screened comes only after the contact has been out of sight for several seconds. As in the first study, no natural approach reached the band.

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

| Second-study question | Short answer |
| --- | --- |
| Does the quiet interval against the 2 s sighting gate cause the missed leans? | Yes. Blind fire restarts the lull (`bcombat_fnc_initiative_lull`, 3–9 s at default settings). The sighting freezes six to seven seconds after the cut. In the benchmark every lean-lane soldier who fired blind had 7–8.5 s in which the mechanism itself would have offered a lean, but no decision point asked |
| Is the fixture's timing artificial? | Yes. Blind fire follows the permission to fire arriving with the wall (37 of 69 probe lanes) or a soldier already firing when the view is cut (26 of 27). With the wall standing 2 s first: none of 24 |
| Can the soldier tell that his own cover blocks his lane? | Yes. His round's first strike lands about a metre from the muzzle (every wall strike in the probes was within 4 m). Projectile `HitPart` reports it; `Penetrated` follows in the same frame when the round goes through |
| A missed shot versus an obstructed one | Only a first strike within 3 m of the muzzle, on an object that is not a man and that the round does not penetrate, counts. A miss lands far away |
| Suppressive fire, and fire through penetrable cover | Untouched. The reaction only runs the existing comparison, in which continuing is a choice, and stops no shot. Rounds through a tin wall (0–3 hits on the opponent per lane) bring no look |
| Changing bearings | Opportunities exist, but none is perceivable. Across 63 crossing holds per build, no projected opening had a confirmed recent personal sighting. No lean was offered or entered on either build |
| The engine's estimate of a hidden walker | Sometimes it follows him to within 0.1–0.4 m for several seconds while the sighting ages. Sometimes it freezes, 11–19 m off, once on the wrong side of the wall. Either way the engine does not fire promptly once the sighting is old |
| A second contact at a new angle | Not run. A contact first seen at another bearing either shows to the neutral kneel or has not been seen by the soldier himself. The lean requires his own sighting (`knownByUnit` and a last-seen time within 2 s). Whether a group report can supply one was not tested |

## Question and scope

The [cover participation study](cover_participation.md#is-a-native-lateral-adjustment-viable) found the native adjustment moves the soldier and that he did not fire for six seconds after the action. The [blocked-view walk](../plans/cover_edge_response.md#experiment-and-conditions-for-proceeding) then excluded the adjustment-and-return pair as a repositioning tool.

This study asks whether the adjusted pose itself is useful: a soldier holding cover just inside the end of a wall leans out to fire and leans back. It answers the brief's twelve questions above.

Competing explanations for the earlier silence:

- the adjusted pose cannot fire;
- the AI does not engage from it;
- the action entry holds the unit.

They are told apart by entering the same state with different commands at a fixed position.

The coordinator's second brief (2026-12-19) asked whether the prototype is useful in practice, in two parts:

- **Obstructed firing.** Is the quiet interval after blind fire, against the 2 s sighting gate, what defeats the lean? Separate the fixture's timing, where the wall and the permission to fire arrive together. Can the soldier recognise from legitimate information that his own cover blocks his lane, without equating a miss with an obstruction or giving up suppressive fire and fire through penetrable cover?
- **Changing threat bearings.** Count opportunities while a visible contact moves behind an edge and back, with the wall present before acquisition, before changing triggers or placement. Keep the mechanism in research if there are few.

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

All runs used the dedicated-server harness on the second development host with no headless client unless stated:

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

The second study added:

- **`lean_blind.sqf`.** The fixed-position recipe at x = 2.35 m with bCombat's initiative and Halt cover off, so that the engine alone decides to fire. The arms vary when the permission to fire comes and when a forced fast-entry lean follows. Each round's first strike, `Penetrated` events, the personal last-seen age and the links are logged. It ran in three missions of the default arms (`blind1`, and `blind1b` after an observer fix) and three of `variants/blind2.sqf`.
- **`lean_order.sqf`.** The time from a personal Move to 3 m, for lean and control lanes. See the [implementation record](../plans/native_lateral_adjustment.md#movement-after-an-order).
- **Two `bench_lean` scenarios and an observer.** `lean_settled_lead` is the settled recipe with the wall standing 2 s before the permission to fire. In `lean_crossing`, the wall stands before acquisition and the opponent walks behind the cover line and back. At 2 Hz in a held neutral kneel, the observer asks whether a lean would see the opponent's actual position by the lean's own clearance and screening rules (`bcombat_fnc_lean_clear`, `bcombat_fnc_lean_screen`) while the kneel does not. This is an *opportunity*. It also records the soldier's own sighting age and whether `bcombat_fnc_cover_leans` would offer a lean against his estimate. The observer never feeds the soldier.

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

The prototype requires two screened points both in the lean and in the kneel its restore leaves. It allows at most two leans per hold. The first comparison recorded two or more points in every leaned sample.

### Screening in the second study

Predicted protection can fail. The independent recount of `ab1-41150778b1bf` (head-s1, right245) found nine samples with one point screened from 6.767 to 7.826 s, eight settled and one returning. The linked shot at 7.496 s was correctly excluded from protected responses. The wall-first control (`ab1-ddad5fac91d8`, base-s2, right245) had two low-screen samples too. The responder counts stand. Six assignments across the two main settled panels displaced 0.34 m over two right leans.

The final benchmark comparison is in the [implementation record](../plans/native_lateral_adjustment.md#results-and-handoff).

### Blind fire, the sighting and the lull (`lean_blind.sqf`, nine missions)

The wall appears at 8 s. The age is the soldier's own last-seen age (`targetKnowledge` select 2) at the lean command. Shot and link times are measured from the lean.

| Lean after the wall | Age at the lean | First shot | First link | Lanes with a link |
| --- | ---: | ---: | ---: | ---: |
| 0.5–6 s (`sL05`–`sL6`, `eL05`–`eL4`, `wL4`) | 0.03 s | 0.5–0.7 s | 0.9–1.9 s | all |
| 7 s (`sL7`) | 0.94 s | 0.5 s | 0.9 s | 6/6 |
| 8 s (`sL8`) | 1.6–1.9 s | 0.5–0.6 s | 16.7–17.4 s | 8/9 |
| 12 s (`sL12`, `wL12`, `eL12`) | 5.6–7.3 s | 10.5–12.4 s | 11–13 s | 17/24 |

**The sighting stays current, then freezes.** When the wall cuts the view, the personal last-seen time keeps reading current (age 0.03 s) for six to seven seconds. It then freezes. A lean in that window fires at once and hits within about a second. At an age of 1.6–1.9 s the lean still fires at once, but its rounds miss for about 17 s. At 5.6–7.3 s it holds fire for 10–12 s. Either way the first hit came 23–25 s after the wall. The 2 s gate therefore still admits a lean that will miss, from an age of 1.6 s; how much earlier the change comes was not narrowed down. Rounds fired blind before the lean did not change this: lanes with 7–8 blind rounds hit 0.5–1.1 s after their lean.

**When the engine fires blind.** Rounds into the wall, per lane, counted from the wall to the lean or over 20 s without one, in windows of at least 4 s:

| Permission to fire | Lanes with more than 3 rounds | Rounds |
| --- | ---: | ---: |
| In the frame the wall appears (`s`, the benchmark's timing) | 37 of 69 | 7–20 |
| 2 s after the wall (`w`) | 0 of 24 | 0 |
| 6 s before the wall: already firing (`e`) | 26 of 27 | 7–17 |
| Never (`q`) | 0 of 9 | 0 |
| In the frame a tin wall `Land_Wall_Tin_4` appears (`thin`) | 8 of 12, all through it | 18–20, 0–3 hits each |

Every round that struck the concrete wall did so within 4 m of the muzzle, about 1.2 m out. Rounds went through the tin wall. For each, the projectile raised `HitPart` and then `Penetrated` in the same frame (`diag_frameNo`).

**The causal chain in bCombat.** The engine's shots set `bcombat_fire_time`. That restarts the initiative lull, `bcombat_fnc_initiative_lull`: 6 × (1.5 − disposition) s, 3–9 s at default settings. Blind fire that ends 4–9 s after the wall therefore pushes the voluntary look past the moment the sighting freezes. The look then meets the 2 s sighting gate and is refused. In the benchmark's same-frame holds, every lean-lane soldier who fired blind on `f8f392b` had 7–8.5 s during which the mechanism itself would have offered a lean (`bcombat_fnc_cover_leans` against his own estimate), but no decision point asked. Relaxing the gate would not help: from about 1.5 s the lean's first hit takes 11–17 s.

The `blind1` observer passed the wrong trial id to the harness's isolation check, which failed as a result. The fix came before `blind1b` and `blind2`, which passed 3/3 each. The logged values do not depend on it, and `blind1b` reproduced `blind1`.

### A round stopped by his own cover (`test_lean`)

In the fixture's `struck` lane a held soldier in his lull fires one round. It stops in the wall in front of him. The look runs on the next frame, leans right, fires, and is restored 0.57–0.8 s after the look ends. In the `through` lane the same round passes through a tin wall. `Penetrated` is registered and no look is considered. Both passed in two runs of two repeats.

### Where the opportunities are (`bench_lean`)

`f8f392b` against `978a05c` (the round-stopped trigger). Scenario sets are below the table. Settled lanes: 18 lean-lane and 9 control holds per build.

| | `lean_settled` | `lean_settled_lead` | `lean_encounter` | `lean_crossing` |
| --- | --- | --- | --- | --- |
| Holds with an opportunity | 18/18 · 18/18 | 18/18 · 18/18 | 0/27 · 0/27 | 31/63 · 30/63, about 7 s each in all |
| … with his own sighting at most 2 s old then | 18/18 · 18/18 | 18/18 · 18/18 | — | 0 · 0 |
| … and the lean offered against his estimate | 18/18 · 16/18 | 18/18 · 18/18 | — | 0 · 0 |
| Leaned | 7/18 · **18/18** (16 by a stopped round) | 18/18 · 18/18 | 0 · 0 | 0 · 0 |
| Protected responders | 7/18 · **18/18** | 18/18 · 18/18 | 7/27 · 7/27 (edge walk) | 22/63 · 21/63 |
| First protected link | 2.8 s · **1.5 s** | 4.0 s · 3.8 s | 22.0 s · 22.3 s | 23.5 s · 24.5 s |
| Protected links per lean-lane hold | 4.9 · 10.4 | 9.3 · 9.4 | 1.6 · 0.8 | 3.8 · 3.6 |
| Rounds into the wall per lean-lane hold | 11.6 · 1.2 | 0.1 · 0.7 | 0 · 0 | 5.2 · 5.3 |
| Control holds that leaned | 0/9 · 0/9 | 0/9 · 0/9 | | |
| 3 m on the next Move | 27/27 · 27/27 | 27/27 · 27/27 | 27/27 · 27/27 | 62/63 · 62/63 |

The scenario sets were:

- `lean_settled`, `lean_encounter` and the first three crossing repeats: `ab1-41150778b1bf`, three repeats of all four scenarios;
- `lean_settled_lead`: `ab1-ddad5fac91d8`, three repeats of that scenario alone;
- the other crossing repeats: `ab1-bbadce5db57a` (three) and `ab1-d775009fc22b` (one, with per-opportunity rows).

The analyzer's report for the first run is kept with it. Every container finished with no fixture failure and no script error.

- **Same-frame holds.** The trigger did what it was for. It took the first stopped round, usually the first round fired: 1.2 rounds into the wall instead of 11.6. In the duel lanes the opponent fired 28 rounds per soldier instead of 10, because more soldiers showed themselves. Hits taken were the same, five on each build.
- **Wall-first holds.** The first, four-scenario run also had 13 of 36 in-range holds (13/54 including deep controls) that released at their first check, 4.6 s in. Another 3 kept the hold with no opportunity and no look. Neither build leaned in those holds. Their release matches holds that never acquired the opponent: the hold drops at its first check as "threat lost". The scenario ran second in each mission there. Run alone, it showed no such hold in 36. The table uses that run. The playtest scenes later showed the same at a reused site, where a soldier sometimes never knew of the opponent at all. Fresh sites removed it ([implementation record](../plans/native_lateral_adjustment.md#playtest)). [Follow-up checks](../plans/fighting_from_cover.md#release-and-integration) implicated smoke from earlier fights. The cause in each original lane remains unknown.
- **Natural encounter.** On both builds the edge walk produced every protected response, and the protected links per hold varied as in the first study.
- **Crossing.** Covered in the next section.

### Contacts crossing the cover line (`lean_crossing`)

The soldier holds the settled recipe at x = 1.1–2.35 m right and −1.5 or −2.35 m left, 1.9 m behind the wall (1.2 m in one lane). The wall stands before acquisition. The opponent starts 40 m out and 42 m to the soldier's side of the wall's centre, visible past the end. From 4 s he walks behind the cover line towards 6 m beyond the centre. From 46 s he walks back. bCombat leaves him alone (`bcombat_allowed_sides`), and his own FSM, cover and suppression reactions are locked, so he walks his path under fire. Two lanes face an opponent who returns fire.

- **Timeline.** The soldier fires at the walker past the end, loses him, and often fires a few rounds into the wall.
- **Opportunities.** A screened lean sees the walker in about half the holds, for 0.5–12.5 s in all and about 7 s on average. In two thirds of them that came in two spells of about 4 s, one on the way out and one on the way back. The window lies well behind the point where the neutral kneel lost him: a lean keeps two torso points screened only at bearings deep in the shadow.
- **The soldier's own evidence.** In the run with per-opportunity rows, 65 of 108 opportunity samples (18 holds) had a sighting age of 3.128–15.5 s. The remaining 43 ages were unavailable. The mechanism offered no lean at any check, on either build.
- **The engine's estimate.** At times it followed the hidden walker to within 0.1–0.4 m for several seconds while the sighting aged. At other times it froze, up to 19 m off, and once on the wrong side of the wall. Neither is ground truth the soldier may use. The probes show that the engine does not fire promptly at an old sighting even when the eye line is clear.
- **The round-stopped trigger.** It fired 48 times in 63 holds on `978a05c`. In the cases traced in a pilot, the soldier still saw the walker past the end or had lost him within about 3 s. It never found a lean, rise or walk to choose.
- **Costs that belong to the scenario.** At the end of the wall the soldier is fully exposed while he can see. The duel lanes took 8–16 hits in each three-repeat run (six holds), on both builds. In 2 of 126 holds (one per build) the soldier did not make 3 m within 7 s of the Move. No lean was involved in either.

## Implications

**Findings**

- The adjusted kneel is a usable firing pose. The "no outgoing events" in earlier work came from the action entry holding the AI, not from the pose.
- The pose is a lean with a fixed sideways cost, not a step. No exit avoids the residual.
- The useful band sits deeper than the neutral window and is narrower on the left.
- The engine fires from the lean only at a contact it is still tracking. When a wall cuts the view, it keeps the soldier's own sighting current for six to seven seconds. After that a lean's first hit takes 11–17 s.
- A round that stops in the soldier's own cover about a metre from the muzzle is legitimate, immediate evidence that his lane is blocked. A miss lands far away, and a round that passes through cover reports `Penetrated` in the same frame.
- A contact moving behind the cover line reaches the bearings where a lean stays screened only after the soldier's sighting has gone stale.

**Interpretation**

- **When the lean pays.** Only just inside the end of the cover, against a contact the soldier saw a moment ago. A soldier there sees nothing in the neutral kneel yet is close enough to lean out. That geometry arises after a settled hold, a hand-placed mission position or a walk that stopped short. Ordinary Halt rarely produces it, and a moving contact does not produce it either.
- **Obstructed fire is the right trigger for that case.** The stopped round comes while the sighting is still current, so the look no longer waits for the lull. In the same-frame holds it cut the rounds fired into the wall from 11.6 to 1.2 per hold and doubled the protected links. Elsewhere it costs little: in the crossing it ran 48 times, found no look to take, and changed nothing measurable.
- **The fixture overstated the problem.** With the wall standing first, no soldier fired blind and the corrected prototype already leaned in every hold. The trigger matters where the view is cut while the soldier is firing, as when he settles behind cover in mid-fight (26 of 27 such probe lanes fired blind). How often that happens in the band is a playtest question.
- **Value in typical fights.** Small on its own. The lean adds protected fire only where a soldier is already settled near an end and his contact stays put. In the natural encounter it never fired, and against a crossing contact it was never eligible. In those scenarios every protected response came from the edge walk or the neutral kneel.
- **Keep the 2 s gate and the lull.** Relaxing the gate would admit leans whose first hit takes 11–17 s. Shortening the lull would change every look to fix this one.
- **The 0.17 m step.** As a deliberate step it would turn some blind kneels just inside the neutral window into protected ones within a second. It needs its own ownership argument: it is movement, it accumulates, and it repeats the pattern the parent excluded.
- **The same evidence without the lean.** The round-stopped look runs only with the lean switched on. With the lean off, the same moment could still bring a rise or an edge walk sooner. That would be a separate change to the initiative, outside this study.

**Would change the conclusion**

- a wall or weapon whose bands differ widely;
- a way to keep the engine tracking across a lean, or to have it renew an old sighting from the leaned eye;
- a placement mechanism with better than 0.2 m accuracy;
- playtests in which soldiers often settle 0.25–0.45 m inside an end while firing;
- a contact who stops or takes cover at the lean's bearings while the soldier still tracks him.
