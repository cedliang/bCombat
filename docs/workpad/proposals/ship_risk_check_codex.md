# What can go wrong when the routines ship: Codex's check of Gemini's reading

**Unreviewed proposal.** Written by Codex (Astra 6.3, xhigh) on 26 December 2026, reading `master` at `9736692e` without running anything. Nobody has checked it against the code or a run. Treat every statement as a claim to be tested, and its file and line numbers as of that commit. Filed for the builder who takes the work up. [Index](README.md)

**The question put to it:** Every statement in [Gemini's reading](ship_risk_gemini.md) about what the code does, decided by reading the code: true, narrower than stated, wrong, or needing a run. Then the faults judged real and worth repairing before the release, the claims to dismiss, and faults found on the way.

---

## Summary

I checked **161 claims** against the checkout, splitting compound claims and counting repeated claims only where the report makes a further assertion.

| Verdict | Count |
|---|---:|
| TRUE | 48 |
| NARROWER | 76 |
| WRONG | 11 |
| NEEDS A RUN | 26 |

**I would not make all six of Gemini’s proposed fixes release conditions.** The strongest findings concern ownership, mission commands and the fire-hold range filter. The hosted step-performance problem and weapon animation problems remain hypotheses.

**A. Repairs I would prioritise before release**

1. Bound a lost corner or step handler, as already planned on the other branch.
2. Preserve responsibility for restoring a lean through temporary player or remote control.
3. Avoid taking `AUTOTARGET` unnecessarily while a blind holder is still looking.
4. Remove the soldier’s weapon-range restriction from the check for enemies who can see him.
5. Reconsider a retained cover STOP after a failed or interrupted return from exposure.
6. Respect a mission’s forced-walk restriction in driven movement.
7. Correct the weapon-timer cache key.

The blind-hold mortality figure deserves attention. It does not establish that the blind rise killed those soldiers. The record also does not support Gemini’s interpretation that 87% of looks leave soldiers standing exposed for 12 seconds.

The maintainer’s successful single-player playtest is relevant evidence against the claimed universal hosted-step failure.

## Scope and notation

I read the two repository guides, the testing skill, the report and the relevant implementations, callers, cleanup paths, fixtures and research records. I changed no files and ran no build, test, Docker container or Arma mission.

The checkout is detached at `9736692ec0df`. The local `master` reference advanced to `c7e0c6ba` during this review, with only additional proposal documentation. There are no differences under `addons/main` or `docs/plans` between the report’s `bcd22aca`, the checkout and that `master`.

I did **not read** external ACE, ZEN, Antistasi, Liberation, RHS, CUP, SOG or NIArms source, weapon model configurations, the engine implementation or the original benchmark logs. Results below attributed to records are checks of those records and, where identified, their measurement code.

### Source references

For readability, the tables use file abbreviations. Function names omit their common `bcombat_fnc_` prefix. In `C`, `S`, `B`, `H` and `L` references, the corresponding `corner_`, `step_`, `blind_`, `hop_` or `lean_` prefix is also implicit unless the full function stem is given.

| Key | Repository-relative file |
|---|---|
| C | `addons/main/lib/corner.sqf` |
| S | `addons/main/lib/step.sqf` |
| B | `addons/main/lib/blind_hold.sqf` |
| H | `addons/main/lib/hop.sqf` |
| L | `addons/main/lib/lean.sqf` |
| T | `addons/main/lib/task.sqf` |
| O | `addons/main/lib/owner.sqf` |
| P | `addons/main/lib/predicates.sqf` |
| M | `addons/main/lib/movement.sqf` |
| U | `addons/main/lib/unit.sqf` |
| K | `addons/main/lib/maintenance.sqf` |
| V | `addons/main/lib/voluntary.sqf` |
| I | `addons/main/lib/initiative.sqf` |
| G | `addons/main/lib/geometry.sqf` |
| W | `addons/main/lib/weapons.sqf` |
| R | `addons/main/lib/route.sqf` |
| F | `addons/main/lib/cover.sqf` |
| D | `addons/main/lib/suppression.sqf` |
| E | `addons/main/lib/event_handlers.sqf` |
| X | `addons/main/lib/grenade_evade.sqf` |
| A | `addons/main/lib/action.sqf` |
| CFG | `addons/main/config.sqf` |

The following abbreviations identify evidence records.

| Key | Repository-relative record |
|---|---|
| CR | `docs/plans/corner_routine.md` |
| SC | `docs/research/step_and_corner.md` |
| BH | `docs/plans/blind_hold_return.md` |
| CE | `docs/plans/corner_known_enemies.md` |
| FG | `docs/plans/framework_guards.md` |
| NL | `docs/research/native_lateral_adjustment.md` |
| LA | `docs/plans/locality_audit.md` |
| CO | `docs/command_ownership.md` |
| WP | `docs/workpad/workplan.md` |

**Reach** describes the current checkout.

- **Body** requires `bcombat_dev_body` and Driven Movement.
- **Cover** requires `bcombat_dev_cover`.
- **Both** needs both development switches.
- **Base** is reachable with both development switches off, subject to ordinary settings.
- **Screen** requires an interface or a human observer.
- **MP** requires multiplayer or an ownership transfer.

An unqualified Body or Cover finding can affect AI local to a dedicated server, HC, hosted server or single-player machine. A screen is unnecessary unless indicated.

The principal gates are C `allowed` 35–45, V `initiative_try` 153–164, T `cover_exit_reason` 1297–1303 and CFG 438–445, 483–489, 972–988. The ordinary Native Lean setting is experimental and off by default. The corner's own lean does not depend on it.

---

# 1. Ranked scenarios

## Rank 1 — Hosted server and single player

Source claim in `docs/workpad/proposals/ship_risk_gemini.md:30`.

| # | Claim | Verdict | Evidence and what the player would see | Reach |
|---|---|---|---|---|
| 1.1 | `step_tick` has never run with `hasInterface` true. | WRONG | S `interval` 125–134, `tick` 356–484. WP 800, 881–882 records the maintainer playing both features in Altis towns. The supplied SP observation settles this. | Body, Screen |
| 1.2 | The interface default interval is 0.02 s. | TRUE | S `interval` 127–133. A cached observation less than 60 s old takes precedence. This is the initial estimate. | Body, Screen |
| 1.3 | Every positional jump replaces the interval with distance divided by speed. | NARROWER | S `tick` 373–386. Movement must exceed 0.0005 m and the interval changes only before the stop is requested. | Body |
| 1.4 | The correction tolerance becomes 2.9 cm at 60 FPS. | NARROWER | S 41–45, `tick` 468–473. At 0.91 m/s and an actual interval of 1/60 s it is 2.94 cm. The initial 0.02 s estimate gives 3.13 cm. Other strides give different results. | Body, especially Screen |
| 1.5 | The frame-class run-on begins at 0.2 s without a measured hosted value. | TRUE | S 61–63, `end` 276–284. The estimate adapts after qualifying arrivals. SC 60, 373 explicitly leaves interface timing unconfirmed. | Body, Screen |
| 1.6 | Any landing error of 6–15 cm causes a complete second walk. | NARROWER | S `plan` 166–198, `tick` 468–481. It permits one replan. The new plan can return `there`, `pose`, `solid`, `man`, another refusal, or start the correction. The 6 cm minimum still applies. | Body |
| 1.7 | Every jump runs a man check and three double-sided obstacle rays. | NARROWER | S `tick` 417–445, H `ray_blocked` 239–247. Only during the moving, pre-stop part. Solids require more than 0.3 m remaining. Searches short-circuit. Up to six surface casts. | Body |
| 1.8 | `setVectorDir` is issued on every moving frame. | WRONG | S `tick` 447–455, `turn` 288–297. Moving correction needs over 0.3 m remaining and heading error above 0.5°. A straight stride can issue none. | Body |
| 1.9 | Local interface AI advances every frame and visibly double-shuffles. | NEEDS A RUN | S `interval` 125–134, `tick` 375–386, 468–481. SC 60, 373 establishes only dedicated/HC timing. Record actual position changes and accepted corrections in SP and hosted play. | Body, Screen |
| 1.10 | Obstacle checks become 6–12 times as expensive and cause host FPS loss. | NEEDS A RUN | S `tick` 435–455. That multiplier assumes the unconfirmed movement cadence and comparable active time. Profile simultaneous steps with a matched control, counting actual casts and frame time. | Body, Screen |

**Assessment:** There is a frame-dependent correction threshold. A second walk is possible. Gemini has not demonstrated a hosted-server defect, much less one affecting every step.

The proposed standing-step test also exceeds production corner coverage. C `tick_wait` 1284–1305 requires the neutral kneel, and C `pose` 775–780 recognises the kneeling lean. The generic step tool supports standing strides, but the corner normally asks for kneeling ones.

## Rank 2 — Doors, slabs, porches and ruins

Source claim at line 31.

| # | Claim | Verdict | Evidence and what the player would see | Reach |
|---|---|---|---|---|
| 2.1 | Corner recognition and the step lane omit an overhead building check. | TRUE | C `find` 184–223, `offer` 343–359. S `lane` 139–160. A low floor can be admitted without checking for a roof. | Body |
| 2.2 | The only ground guard is the 0.35 m height threshold. | WRONG | S `lane` 141–159 also checks water, slope, midpoint deviation, men and solids. C `at_edge` 241–297 checks hard screening, room, firing lines and the outbound lane. | Body |
| 2.3 | Every ray uses terrain height. | NARROWER | C `find` 186–204 and `at_edge` 249–295 use terrain-based candidates. S `lane` 145–158 uses terrain endpoints. S `tick` 441–444 uses the actual current position and the mark. C `in_view` 507–512 uses the soldier's actual position. | Body |
| 2.4 | The corner passes `boxes = false`. | TRUE | C `at_edge` 291 and `step` 769–773. S `lane` 150–159 still checks geometry. Footprint checks are intentionally omitted beside the wall. | Body |
| 2.5 | A 10–35 cm slab puts the rays underneath the floor. | NARROWER | S 48, `lane` 145–159. On a flat slab the lowest kneeling ray is 0.30 m above terrain. It can fall below a floor higher than 0.30 m. A 0.10 m slab alone does not put it underneath. Higher rays remain above it. | Body |
| 2.6 | A doorway jamb or interior partition can qualify as a corner. | NARROWER | C `ray` 117–123, `find` 184–223, `at_edge` 227–298. Geometry can qualify irrespective of the object's architectural purpose. It must still provide the required room, protection and opening. | Body |
| 2.7 | Mid-stride solids are checked at 0.8 m only, with a final gap. | TRUE | S `tick` 417–445. Three lateral lines at that height, only on movement and with `_left > 0.3`. No further obstacle sweep in the stopping branch. | Body |
| 2.8 | Doors farther than 0.3 m away are proven to be caught. | NARROWER | CR 625, 671. `tools/test_harness/bcombat_test.VR/tests/test_step_limits.sqf:84–100,192–194` closes a test obstruction during the turn, and separately tests a vehicle and shoulder obstruction. No general door guarantee follows. | Body |
| 2.9 | There is no sweep of the lean's moving body. | TRUE | C `lean_free_now` 1433–1441 checks a forward fan and nearby people before entry. `tick_out` 1490–1496 detects a lean that failed to shift sufficiently. CR 671, 767 explicitly leaves the swept volume open. | Body |
| 2.10 | Soldiers actually clip furniture, rubble or doors, or step off porches. | NEEDS A RUN | S `lane` 139–160, `shut` 203–209, `tick` 435–445. Use representative Altis houses and ruins, log accepted lanes, then introduce moving obstacles at different heights and distances. Observe the body through the stop and lean. | Body, Screen for appearance |

There is also a factual error in the proposed repair's name. **`bcombat_fnc_hop_under_roof` does not exist.** H `path_clear` 293–317 implements an inline upward check. R `route_on_ground` 56–63 contains the reusable equivalent.

The earlier evidence is relevant. CR 623 records a concrete wall refused as solid in three of three attempts despite boxes being omitted. That directly undermines an inference that disabling boxes permits walking through ordinary walls.

## Rank 3 — Lost per-frame handlers

Source claim at line 32. This is the known issue identified in the question.

| # | Claim | Verdict | Evidence and what the player would see | Reach |
|---|---|---|---|---|
| 3.1 | A handler failure was observed in two of approximately 1,400 runs of these routines. | NARROWER | `docs/plans/hop_wait_deadline.md:9` records two missions involving the **hop** handlers. CR 677 explicitly says loss of the corner or step handler has not been observed. | Base for hops, Body for analogous risk |
| 3.2 | Master lacks an independent silent-handler check for corner and step. | TRUE | C `task_corner` 1003–1011, `tick` 1093–1118. S `tick` 356–372. Compare H `silent` 1158–1164 and T `task_move_to_cover` 2601–2616, whose caller independently notices failure. | Body |
| 3.3 | Losing the corner handler makes the task wait indefinitely. | NARROWER | C `acting` 651, `task_corner` 1003–1011. An active `seat/out/fire/back/fix` can wait indefinitely if the record and handle remain unchanged. Higher-priority tasks, release or locality loss provide other exits. | Body |
| 3.4 | The stuck task blocks return fire and rejoining. | NARROWER | C 47–48, O `owner_may_act` 351–375, T 1–8, K `maintenance_tick` 249–274. Priority 11 blocks ordinary registered return fire and ordinary maintenance rejoin. Higher-priority actions and native engine firing remain possible. | Body |
| 3.5 | The shared handler cannot restart for any soldier on the machine. | NARROWER | C `consider` 677–680, `end` 831–836. S `start` 230–232, `end` 264–269. A stale nonnegative handler ID prevents registration until the last record is removed and the ID reset. | Body |
| 3.6 | If the step handler dies in `seat` or `fix`, the corner waits on its empty result. | NARROWER | C `tick_seat` 1308–1317, `tick_fix` 1540–1544. Neither owns an independent step timeout. The corner judge still has its cap and interruptions. An outbound step also has a four-second rule at 1478. | Body |
| 3.7 | This leaves the man hushed for up to 300 seconds. | NARROWER | C `judge` 1051–1054, `guard` 709–719. T 21–22, 3234–3238 and `addons/main/lib/halt.sqf:35–39`. Ordinary caps are 15/30 s, halt caps 120/300 s. `fix` may run four seconds beyond the cap. Hush still depends on visibility. | Body |

If the **corner handler itself** dies, its every-frame timer writes stop. A stale `down` flag can continue to exclude some bCombat reactions, but it cannot keep writing the weapon timer. CR 677 makes this distinction explicitly.

## Rank 4 — Zeus, team switching and dragging

Source claim at line 33.

| # | Claim | Verdict | Evidence and what the player would see | Reach |
|---|---|---|---|---|
| 4.1 | Taking control ends an active corner and hands an existing lean to the public tracker. | TRUE | P `is_ai_unit` 165–175, S `locked` 86–99, C `judge` 1054–1077, `hand_lean` 802–810. The controlling player is not immediately given a replacement animation. | Body, player control |
| 4.2 | Maintenance subsequently examines orphaned leans. | TRUE | K `maintenance_tick` 193–226 and `maintenance_release_out_of_scope` 305–333 call L `guard` 252–260, including before normal AI eligibility. | Base, Body |
| 4.3 | Zeus control causes unconditional deletion of `bcombat_lean`. | NARROWER | L `exit` 176–206. `isPlayer` or non-null `remoteControlled` selects release before deferral. A BIS module-owner marker alone instead reaches `body_taken` and can defer a recognised lean. A pending restore also changes the path. | Body, or Base with Native Lean, player control |
| 4.4 | The soldier comes back permanently leaned after Zeus leaves. | NEEDS A RUN | The tracker-loss path is real. L `exit` 185–199 gives no restoring command there. Test actual Zeus and `selectPlayer` separately, recording control indicators, pose and tracker through release, followed by Move and prone. | Player control, Body or Base with Native Lean |
| 4.5 | Arma can walk an adjusted soldier away still leaned and ignore stance requests. | TRUE | NL 30–33, 151–159 and `docs/plans/native_lateral_adjustment.md:42` record this for native adjusted poses. They do not establish what a particular control module does on exit. | Base with Native Lean, Body |
| 4.6 | ZEN necessarily uses one particular combination of remote-control indicators. | NEEDS A RUN | P `is_ai_unit` 169–174, `body_taken` 187–191, L `exit` 185, 200. ZEN implementation not read. Log both indicators with actual ZEN and vanilla Zeus. | Screen, MP or local Zeus |
| 4.7 | A 0.5–0.9 m drag evades displacement rejection and corrupts the learned interval. | NARROWER | S `tick` 373–386, `end` 276–284. It can distort the current estimate if the observed displacement stays at or below 1 m before braking. Later jumps can replace it. Caching has further conditions. | Body |
| 4.8 | A vertical relocation can leave the holder within the old position and lean geometry. | TRUE | O `cover_at_hold` 905–909 checks 2D distance only. C `lean_free_now` 1433–1441 uses the old anchor for solids and actual position for men. S `tick` 375 likewise ignores vertical displacement. | Body |
| 4.9 | A soldier lifted onto a roof will actually lean or walk from the stale anchor. | NEEDS A RUN | C `tick_hold` 1369–1428 still asks permissions, pose and geometry. S `lane` 147 can refuse a new walk. Relocate an active holder vertically without changing his command and observe the next turn. | Body, Zeus or mission script |

**The important discrepancy** is between the code and CR 660, 693. Those records describe waiting during remote control. The implementation only does that for some representations of control. A non-null `remoteControlled` or `isPlayer` takes the earlier deletion branch.

## Rank 5 — Vehicles and boarding

Source claim at line 34.

| # | Claim | Verdict | Evidence and what the player would see | Reach |
|---|---|---|---|---|
| 5.1 | `_any = true` still applies weapon range to possible observers. | TRUE | C `threats` 368–386, `viewers` 473–485. `_any` changes target class and minimum distance. The maximum remains. | Body |
| 5.2 | A hostile vehicle at 500 m is excluded even if assigned or the soldier carries AT. | NARROWER | W `weapon_max_range` 13–71 uses the current weapon, optic requirements and skill. The vehicle is excluded when the perceived range exceeds that result. Assignment does not override it. Switching to a launcher ends eligibility through S 96. | Body |
| 5.3 | The vehicle sees the soldier and the timer prevents him responding with his launcher. | NEEDS A RUN | C `in_view` 498–514 predicts a line from perceived positions. CR 255–268 found the rifle timer did not prevent launcher selection at 80 m. Test a vehicle beyond the measured rifle threshold, with and without an assigned target and launcher. | Body |
| 5.4 | A step can continue after its covering vehicle leaves. | NARROWER | C `tick_seat` 1308–1331 and `tick_fix` 1540–1582 do not continuously retest the covering face. The visibility guard can already release fire. Other aborts still apply. | Body |
| 5.5 | He always finishes in 1–2 seconds, drops into `ask` and stays stopped. | WRONG | C `tick_out` 1466–1502 may continue into `fire` or return. `tick_hold` 1378–1395 needs a threat to discover missing cover. S `start` 224 permits longer. There is no such fixed sequence. | Body |
| 5.6 | A vehicle's geometry can miss the 0.8 m lines. | NARROWER | S `tick` 435–445. A vehicle is missed if its blocking geometry does not intersect those lines or arrives outside the check window. The claim about specific truck or quad models is unverified. | Body |
| 5.7 | `orderGetIn` cleanly aborts the corner in one frame. | NARROWER | S `locked` 95, P `is_command_busy` 499–508, C `judge` 1054–1077. Once a disallowed command is observable, the seated routine yields on its next tick. No evidence establishes when `orderGetIn` becomes that command. | Body |
| 5.8 | `moveInCargo` causes a one-frame clean abort. | NARROWER | P `is_active` 153–157, S `tick` 360–364 and `path_end` 322–325. Once parented, the active routine becomes ineligible. It deliberately avoids issuing a destination reset to a mounted soldier. | Body |
| 5.9 | A GET IN waypoint ends the corner in 0.2 s while the hold waits for rejoin. | NARROWER | M `can_move_to_cover` 508–515, C `judge` 1069–1077. The 0.2 s check is for seated states. The hold is evaluated separately and can release immediately, remain until its normal criteria, or be superseded by an actual command. | Body, underlying hold Base |

The range finding directly contradicts CR 224 and 669, which say observers count at any distance. Removing the 400 m limit from `targets` did not remove the later filter.

The crowd fixture is not a distant-vehicle test. `tools/test_harness/bcombat_test.VR/tests/test_corner_handover.sqf:34–45,157–171,225–227` uses ten nearby infantrymen.

## Rank 6 — Medical systems

Source claim at line 35.

| # | Claim | Verdict | Evidence and what the player would see | Reach |
|---|---|---|---|---|
| 6.1 | Engine incapacitation prevents continued corner stepping and immediate braking over the injured body. | TRUE | P `is_ai_unit` 165–175, S `locked` 86–99, `stop` 245–256, H `may_brake` 1402–1411. An incapacitated soldier receives no immediate stop animation through that path. | Body, shared brake Base |
| 6.2 | Attached or carried soldiers are comprehensively guarded. | NARROWER | S `locked` 97 and `stop` 250–253 handle attachment. H `may_brake` 1402–1411 has no attachment check. The deferred brake may deliberately finish the old stride while attached. CR 685–689 explains why. | Body, parts Base |
| 6.3 | There is no explicit `isForcedWalk` check for driven steps or hops. | TRUE | P `can_reposition` 194–213, `hop_wounded` 585–590, `hop_eligibility` 594–613. S `cap` 111–123, `locked` 86–99. No such check exists in the addon. | Base and Body |
| 6.4 | ACE fractures permit full-speed driven movement despite a forced walk. | NEEDS A RUN | The missing explicit guard is established. ACE fracture implementation not read. Test `forceWalk true` alone first, then actual ACE injury, logging mobility, damage, speed caps, stride and achieved speed. | Base and Body, ACE for the specific claim |
| 6.5 | `animationState` can be stale for 0.04–0.37 s. | NARROWER | FG 34 records that interval from its probes. The unobservable pending-order interval was 0.00–0.19 s. The two measurements describe different things. | Base and Body |
| 6.6 | An unlocked treatment begun in that entire interval is overwritten by `step_ask_stop`. | NEEDS A RUN | S `own_anim` 237, `ask_stop` 299–308, `tick` 387–389, 407–409, 429–434. An unseen pending treatment can lose to the stop. Sweep the timing of an unlocked treatment across the actual stop frame and inspect the resulting pose. | Body |
| 6.7 | An unlocked treatment during `hold` leaves the weapon pinned. | NARROWER | C `judge` 1054–1089 and `guard` 709–719 do not check the animation family. The timer can continue if the command, weapon, eligibility and visibility conditions still pass. A HEAL command, weapon change or control lock can end it. | Body |
| 6.8 | A late pose can still lose to the half-second deferred brake. | TRUE | H `let_go` 1421–1445, S `stop` 245–253. FG 67–82 measured losses from 0.35 through 0.5 s in the tested sequence. CR 687–689 records the trade-off and the step repair. | Base and Body |

The documented brake limitation should not be “fixed” by simply refusing to finish a stride while attached. CR 685–689 records why that earlier change was reverted.

## Rank 7 — Headless Client transfers

Source claim at line 36.

| # | Claim | Verdict | Evidence and what the player would see | Reach |
|---|---|---|---|---|
| 7.1 | Only a one-way mid-step transfer was tested, 10/10. | NARROWER | CR 459 records 10/10. `tools/test_harness/bcombat_test.VR/tests/test_hc_corner.sqf:28–33,86–110` already transfers to the HC and back. It checks flags and routine state, not residual physical travel. | Body, MP |
| 7.2 | Locality loss clears the corner, step, interval and Fired handler. | TRUE | U `on_unit_local` 166–195, C `end` 827–855, S `end` 259–274. The old machine stops directing the routine and removes its live records. | Body, MP |
| 7.3 | Locality loss saves `"Middle"` and the receiver restores it. | NARROWER | U `on_unit_local` 176–179, 239–246. The departing machine saves whatever stance tag it owns. On return it can withdraw that matching weak stance to AUTO. A fresh receiver does not inherit that local snapshot. | Base and Body, MP |
| 7.4 | The receiver waits 0–3 s, at most 10 s, for `lean_guard`. | NARROWER | U 231–254 contains no immediate guard. K `maintenance_tick` 223, `maintenance_start` 339–359, CFG 98–103. Three seconds is the default sleep and ten the slider maximum. Sweep and scheduling time are additional. CR 615 measured 2.2–2.6 s. | Body or Base with Native Lean, MP |
| 7.5 | A transferred lean fails the `_fresh` test on a different owner. | TRUE | L `exit` 181–189. The entry's `clientOwner` must match. An already recognisable transition still takes the crouch branch. | Body or Base with Native Lean, MP |
| 7.6 | An early HC guard can erase a lean before its entry animation arrives. | NEEDS A RUN | L `exit` 181–200 makes that ordering possible. Transfer at successive frames of entry, record pose and public variable arrival on the HC, and force maintenance before and after each. | MP |
| 7.7 | A remote step skips its destination reset and locality gain has no step-specific reset. | TRUE | S `end` 270–274, `path_end` 322–325, U `on_unit_local` 231–254. No step destination debt is kept. | Body, MP |
| 7.8 | The old `LEADER DIRECT` mark can return on a round trip. | NEEDS A RUN | Extend the existing round-trip fixture to sample the mark, actual displacement and planning mode after return, including a no-order control. CR 615 weakens the concern but does not settle this exact case. | Body, MP |
| 7.9 | Other command persistence proves the same risk for `setDestination`. | NARROWER | `AGENTS.md:107`, CO 287–289 and LA 25–31, 51–52 distinguish local `doWatch`, weak stance and speed from lost movement orders and inconsistent strong stance transfer. None establishes `setDestination` persistence. | Base, MP |
| 7.10 | Personal sight history resets on transfer. | TRUE | U `on_unit_local` 169–172, 233. G `reset_sight` 181–184 installs the reset sentinel. The new owner lacks the old personal observation cache. | Base, MP |
| 7.11 | The entire group's cover blacklist resets on transfer. | NARROWER | U 192 releases that soldier's reservations. F `blacklist_purge` 375–401 rejects nonlocal or departed owners. Reservations are machine-local. There is no unconditional clearing of the whole group's array. | Base, MP |

The legacy lean has transfer coverage as well. `tools/test_harness/bcombat_test.VR/tests/test_hc_locality.sqf:62–66` invokes `tools/test_harness/bcombat_test.VR/tests/lean_fixture.sqf:29–46` for the transferred lean. The remaining uncertainty is the timing of a corner lean's public handoff.

## Rank 8 — Mission AI locks and scripted fire

Source claim at line 37. The scripted-fire findings are separated further in section 2.

| # | Claim | Verdict | Evidence and what the player would see | Reach |
|---|---|---|---|---|
| 8.1 | The corner and step directly toggle no AI features. | TRUE | C `step` 769–773, `turn` 1444–1462, `hush_frame` 723–735. S `ask_stride` 336–349 and `ask_stop` 299–308. Neither file issues `disableAI` or `enableAI`. | Body |
| 8.2 | The judge checks all listed locks every frame. | NARROWER | C `judge` 1049–1090. The cap applies universally. Most permissions apply from `wait` through `fix`, with some checks bypassed on a last return. Bounds are checked every 0.2 s. P `feature_locked` 76–83 exempts owned locks. | Body |
| 8.3 | Disabling only `FSM` does not bar hit, suppression or halt cover, followed by corner actions. | TRUE | E `eh_hit` 122–137, `eh_suppressed` 165–188, D `evasive_cover` 127–143, `addons/main/lib/halt.sqf` `halt_block/try` 46–77. P 165–213 and C 1054–1083 do not require FSM. These paths remain eligible. | Base for cover, Body for corners |
| 8.4 | `WEAPONAIM` is not checked by the relevant permission paths. | TRUE | P `raise_in_cover_free` 531–554, S `locked` 86–99 and C `judge` 1054–1083. A WEAPONAIM-only lock does not itself refuse a turn or look. | Body and Cover |
| 8.5 | A WEAPONAIM lock guarantees three fruitless turns or twelve seconds upright. | WRONG | C `choice` 950–963, `tick_fix` 1556–1580 and T `task_fire` 1884–1978. Three qualifying dry turns are a stopping rule. They are never promised. The blind look also has early exits. | Body or Cover |
| 8.6 | WEAPONAIM-only missions experience the predicted useless exposure. | NEEDS A RUN | Test a known viable angle with WEAPONAIM alone disabled, comparing turns, aiming, shots and time exposed to identical unlocked soldiers. The cited records do not establish that engine outcome. | Body or Cover |
| 8.7 | A blind look disables `AUTOTARGET` for twelve seconds. | NARROWER | B `look_commit` 284–290, I `opening_commit` 182–188, T `task_fire` 1823–1829. The accepted STOP-based look normally takes that flag. Twelve seconds is its initial engagement time, not an invariant duration for the override. | Cover |
| 8.8 | A mission's second disable of an already borrowed `AUTOTARGET` can be undone by cleanup. | TRUE | U `save_ai_state` 9–22 and `restore_ai_state` 24–48. FG 32, 44–46, 124 records the single-flag limitation. A bare mission lock during the borrowed interval can be lost. | Base, widened by Cover |
| 8.9 | The release changes a fixed three-second clobber window to twelve seconds. | NARROWER | T `task_set` 283–295 starts ordinary engagement at two seconds. `task_fire_engage` 986–1011 has several pause clocks, including three seconds. B 43, 289 sets twelve for blind looks. T 467, 1139 can extend it. | Base and Cover |
| 8.10 | A hard corner abort can leave its cover STOP exposed. | NARROWER | C `judge` 1054–1077, `end` 827–855, T `task_rejoin` 1557–1622. The underlying hold can survive. It depends on the cause, the landing position and the independent hold-release rules. | Body |

Two important qualifications follow.

First, an FSM-only mission lock is not evidence that all other AI behaviour has been prohibited. The repository's rule is to respect the particular feature being emulated. No newly proposed blanket FSM veto is justified by this reading.

Second, the `AUTOTARGET` overwrite is an established engine limitation. The new concern is the additional period during which the blind observation can expose a mission to it.

## Rank 9 — Garrison scripts

Source claim at line 38.

| # | Claim | Verdict | Evidence and what the player would see | Reach |
|---|---|---|---|---|
| 9.1 | A PATH lock prevents the soldier taking a corner step. | TRUE | P `can_reposition` 194–213, S `locked` 86–99. A garrisoned unit with PATH disabled cannot start or continue that step. | Base and Body |
| 9.2 | Any mission `doStop` is recognised and blocks bCombat. | NARROWER | P 208–211 rejects an unowned STOP. O `cover_owns_stop` 895–901 reads the existing claim. O `owner_on_command_changed` 489–502 does not treat an unchanged STOP as replacement. An identical command over an existing claim is ambiguous. | Base and Body |
| 9.3 | Antistasi, ZEN and Eden garrisons all use the asserted locks. | NARROWER | `docs/research/framework_compatibility.md:128–132` supports specific Antistasi PATH/STOP cases and records other feature changes. External implementations not read. The code protects the observed locks, not every possible garrison implementation. | Base and Body |
| 9.4 | Placement at a low `buildingPos` with HOLD triggers interior corner movement. | NARROWER | M `can_move_to_cover` 492–515 allows qualifying positions within HOLD. O `cover_hold_begin` 1111–1158 still requires a bCombat hold. P 206 rejects the garrison marker. C `offer` 343–359 still needs a valid corner. | Body |
| 9.5 | A shrinking HOLD radius or changed weapon leaves the man beyond the corner. | NARROWER | C `judge` 1069–1090. Losing the anchor stops the routine where he is. Losing only `out` initiates a last return. A weapon change is a hard abort. The cover owner then decides whether STOP survives. | Body |

The proposed house experiment needs a real admitted cover hold. Simply placing a soldier on a building position with a HOLD waypoint does not create a corner routine.

## Rank 10 — Player-led squads, JIP and playable AI

Source claim at line 39.

| # | Claim | Verdict | Evidence and what the player would see | Reach |
|---|---|---|---|---|
| 10.1 | Player-led squads cannot perform the corner routine or blind look through normal admission. | TRUE | P `raise_in_cover_free` 531–536, C `judge` 1061, V `initiative_try` 153–161, B `squad_contact` 71–77. Player subordinates do not get these autonomous actions. | Body and Cover |
| 10.2 | A player-led soldier's first cover hold can nevertheless register a corner record. | TRUE | O `cover_hold_begin` 1125–1158 calls C `consider` 665–680 without a player-leader exclusion. CFG 420–425 enables reactive player-group cover by default. | Body |
| 10.3 | Every such soldier polls the full permission check at 5 Hz for 300 s. | NARROWER | C `tick_ask` 1128–1138 retries after 0.2 s on the first refusal, after 0.3 s while busy or displaced. The hold's cap and earlier release still apply. Player-group halt cover is separately off by default, CFG 456–461. | Body |
| 10.4 | Local human subordinates can contribute sightings, while remote members are omitted. | TRUE | B `squad_eyes` 53–56 requires alive, local, conscious, non-captive. It does not exclude players. `squad_view_age` 98–111 uses those members. | Cover, Both for expanded corners |
| 10.5 | This produces a material host-versus-JIP advantage. | NEEDS A RUN | Compare identical AI-led groups with the observing subordinate local and remote. Record personal sight stamps, squad age, accepted looks and corners. Locality filtering alone establishes no effect size. | Cover, MP |
| 10.6 | JIP into a playable soldier always triggers clean locality handoff except for lean. | NARROWER | U `on_unit_local` 161–254 cleans actual ownership changes. P `is_ai_unit` 165–175 also detects player control. Joining, selecting a unit and changing its simulation locality are distinct events. | Base and Body, MP |
| 10.7 | Every seated RED soldier pulses BLUE and back twice per second. | NARROWER | C `may_pulse` 1342–1354, `keep` 1358–1367, T `attack_pulse` 2113–2121. This is a maximum against an active engine attack under several permissions. SC 256 measured only 3–4 pulses per minute in its RED lanes. | Body |
| 10.8 | The combat-mode pulse creates radio chatter, network or JIP problems. | NEEDS A RUN | T `attack_pulse` 2113–2121 changes the unit mode synchronously. No such effect is established by the records. Compare hosted RED fights with the pulse enabled and disabled, observing a joining client. | Body, MP |

The registration waste is real, albeit much smaller than the report suggests. `ask` stops before the expensive corner geometry when `raise_in_cover_free` refuses the soldier.

## Rank 11 — The blind look against human players

Source claim at line 40.

| # | Claim | Verdict | Evidence and what the player would see | Reach |
|---|---|---|---|---|
| 11.1 | A blind holder rises and stands exposed for up to 12 seconds. | NARROWER | B 40–46, `look` 180–237, `look_commit` 284–290. F `rises` 197–233 can offer kneeling, standing or an eligible lean. Twelve seconds starts at commitment. Interruptions, loss of the opening and pressure can end it early. | Cover |
| 11.2 | A report permits the look, while an attack on the reported target needs the soldier's own recent sight. | TRUE | B `sighted` 330–340, T `opening_view` 450–469 and `task_fire` 1922–1941. CR 694, 699 explains the distinction, including the limitation that hearing can refresh the engine sight timestamp. | Cover |
| 11.3 | All measured looks were strictly farther than 89 m. | WRONG | CR 728 gives a nearest distance of **89 m**, median 197 m, with all report looks beyond 50 m. The selection code itself permits nearer contacts, B 223. | Cover |
| 11.4 | Only 13% fired in 48 fights. | NARROWER | CR 717–725 reports **48 mission pairs**, 83 report looks with the requirement and 94 without. The firing shares were 13% and 19%. This is not the share of all soldiers, holds or fights firing. | Cover, measured with Both |
| 11.5 | Fourteen of 83 stood exposed with a line but never acquired the target. | NARROWER | CR 730 establishes 14 looks with a clear line and no sight. T `opening_view` 452–464 requires the pose, which need not be standing. The record does not establish how long those fourteen remained exposed. | Cover |
| 11.6 | The complementary 87% therefore rose and waited exposed without firing for twelve seconds. | WRONG | A `action_look` 385–396 begins recording at task creation. `tools/voluntary_looks.py:59–84` separately counts chosen, reached and fired. CR 729 says 29 of 46 relevant endings lost the opening, mostly within one or two seconds. | Cover |
| 11.7 | Human opponents would see a shooting gallery. | NEEDS A RUN | Play the stated low-wall case against human opponents. Record actual pose, time with an open enemy line, first sight, rounds and hits. The SP report establishes no observed fault, without isolating this case. | Cover, Screen |
| 11.8 | A new assignment to an unseen enemy is ignored during the look. | NARROWER | B `looking` 125–130, P `may_look_at` 519–528, T `held_fire_intact` 397–412, M `order_intact` 318–327. A different unseen assignment alone need not end the look. A visible competing assignment or changed movement duty can. CR 750–754 explicitly records the maintainer's decision. | Cover |

The sight-retest premise is supported. `AGENTS.md:115` and `docs/research/sight_retest.md:11–23` establish the engine's intermittent retest beyond 50 m. A free geometric sightline does not establish a new personal sighting.

---

# 2. The fire hold

The relevant implementation is small enough to settle most of its mechanics directly. The engine and visual consequences require more care.

## When it operates and what it writes

| # | Claim | Verdict | Evidence and what the player would see | Reach |
|---|---|---|---|---|
| F1 | Every frame in `seat`, `hold`, `out`, `back` and `fix` writes the weapon timer. | NARROWER | C `hush` 694–704, `guard` 709–719, `tick` 1093–1103, `back` 1505–1516. `hide` must be active, the soldier must count as hidden, no existing suppressive burst may be running, and the script variable must permit the write. Last returns drop it. | Body |
| F2 | It holds fire exactly while no known enemy sees him. | NARROWER | C `in_view` 498–514, `viewers` 473–485, `guard` 709–718. It estimates lines to selected perceived positions every 0.2 s. The principal enemy can be excluded for two seconds during travel. Assigned non-enemies can open fire. | Body |
| F3 | It writes the fraction `min(1, 0.15 / minimum reloadTime)` to `currentMuzzle`. | TRUE | C `hush_frame` 721–735. Only positive configured times count, and an empty list gives 1. The cache supplies subsequent calls. | Body |
| F4 | A 0.096 s minimum reload time produces a share of 1. | TRUE | C 730–734. The quotient is 1.5625, then clamped. Every positive minimum at or below 0.15 s produces 1. | Body |
| F5 | Almost every automatic rifle and MG has that configuration. | NEEDS A RUN | C 727–731 reads runtime weapon configuration. `docs/research/probes/corner_routine/test_probe_hold_fire.sqf:10–12,53–58` samples a few weapons. Enumerate the intended vanilla and modded weapon sets and log the values. | Body |
| F6 | A written value of 1 means the exact peak of the bolt's recoil animation. | NEEDS A RUN | C 734 establishes the command argument only. CR 165–176 describes the shot timer. It does not establish a model's animation phase or bolt geometry. Inspect a representative weapon and its animation state. | Body, Screen |

## Visuals, modes and modded weapons

| # | Claim | Verdict | Evidence and what the player would see | Reach |
|---|---|---|---|---|
| F7 | Bolts, feed mechanisms or muzzle flashes can visibly hang or flicker, including remote clients. | NEEDS A RUN | CR 176, 636 and WP 589 leave bolt appearance open. Weapon models not read. Observe a host-local soldier and a remote observer with the timer alternately enabled and disabled, including magazine changes. | Body, Screen, MP for replication |
| F8 | The calculation uses the fastest configured mode and ignores the active mode. | TRUE | C `hush_frame` 724–734 selects the minimum positive time. It never reads `currentWeaponMode`. A mixed-mode muzzle receives one share. | Body |
| F9 | A 0.06/1.2 s mixed-mode weapon necessarily remains unusable for 1.2 s after release. | NEEDS A RUN | The arithmetic yields 1. The remaining time under an active slow mode is an engine question. CR 169–176 measured different delays on heavy rifles. Test both modes of the same muzzle with timed shot requests before and after release. | Body |
| F10 | The cache is keyed only by muzzle although the lookup also depends on the weapon. | TRUE | C `hush_frame` 724–733. The map lookup precedes reading `currentWeapon`. A previously cached result is reused without checking its originating weapon. | Body |
| F11 | Any two weapons sharing a muzzle name corrupt each other's behaviour for the mission. | NARROWER | C 722–734. The strings must be identical on the same machine, the calculated shares must differ and both must reach this path. Identical shares have no effect. The usual first cached value wins. | Body |
| F12 | `EGLM`, `GP25` or `"this"` are confirmed examples of harmful collisions. | NEEDS A RUN | C 724–731. `"this"` is also a config-mode token and does not establish what `currentMuzzle` returns. Weapon packs not read. Log actual weapon/muzzle pairs and independent shares, reversing first-use order. | Body |
| F13 | An external timer writer or monitor can conflict with the fire hold. | NARROWER | C 718, 734 performs an unconditional timer write while eligible, without inter-mod coordination. A conflicting writer on the same muzzle can compete. A reader's interpretation and frame ordering determine the consequence. | Body |
| F14 | ACE overheating, jamming or the named cycling mods actually suffer that conflict. | NEEDS A RUN | External code not read. Run the specific mod with its AI weapon feature active and compare jam, clearing, reload and first-shot behaviour around the fire hold. Neither FG nor CR establishes those interactions. | Body, relevant mod |

The cache defect is established. The mode-dependent shot delay is plausible but has not been quantified for a mixed-mode weapon. The proposed cap below 1 has no demonstrated safe value.

## Reload state, scripted fire and the leak

| # | Claim | Verdict | Evidence and what the player would see | Reach |
|---|---|---|---|---|
| F15 | The ordinary firing controller treats positive `weaponState` element 6 as reloading. | TRUE | T `task_fire_update_peek` 505–529. An empty weapon or magazine also qualifies. The active peek can be withdrawn. | Base |
| F16 | Element 6 was proven to stay zero for a whole magazine reload. | NARROWER | CR 635 records a zero reload phase during a 2.8 s dedicated-server reload. It does not identify the element in that sentence. The retained shot-timer probe reads element **5**. The original index-specific reload probe was not found. | Base |
| F17 | The decaying shot timer falsely trips the next fire task's magazine-reload check. | NEEDS A RUN | C `yield` 876–883 drops hush before T `task_fire` 1805–1829, 1873. Sample both weapon-state fields on the final hush frame and first fire-task frames, on hosted and dedicated owners. | Body |
| F18 | A hidden-target fire script has no dedicated exception in the fire-hold logic. | TRUE | C `in_view` 498–514, `guard` 709–719. Neither `doFire` nor `forceWeaponFire` is separately detected. The assignment exception concerns a living non-enemy or non-vehicle target. | Body |
| F19 | `forceWeaponFire` produced zero rounds against a wall-hidden enemy. | NARROWER | CR 620 records zero **before and after**. That supports the observed result in that setup. It does not identify the fire hold as the cause. | Body, comparison includes baseline |
| F20 | The record proves `doFire` produced zero rounds because of the fire hold. | WRONG | CR 620 reports the lack of a readable command trace and gives the explicit zero count for `forceWeaponFire`. It also reports 11–18 rounds for `doSuppressiveFire`, which ended the hold. The claimed `doFire` count is unsupported. | Body |
| F21 | The timer is responsible for suppressing otherwise successful mission fire commands. | NEEDS A RUN | Use identical scripted-fire cases with the same wall, target, weapon, command and aim, changing only hush. Include a clear-line control. `AGENTS.md:111` establishes persistence of `doFire` under combat modes, not its interaction with this timer. | Body |
| F22 | The timer leaks some shots. | TRUE | CR 176 records leakage in the extended probe. CR 208–218 records 0.03 hidden rounds per soldier with hush against 0.32 without in fights. It is a fallible firing restraint. | Body |
| F23 | The demonstrated leak rate is universally one round in thirty, with nine of 64 held soldiers leaking. | NARROWER | CR 176 reports those figures, but `docs/research/probes/corner_routine/test_probe_hold_leak.sqf:1–11,22,26,34–37` includes a no-hold control, several timer values and excludes the first 0.3 s. The retained fixture has only 48 timer-treated soldiers per 64 lanes. Original logs not read. | Body |

The “one in thirty” describes an aggregate against expected firing in that probe. It is not a per-shot escape probability, and it does not mean nine out of every 64 corner holders will leak.

The distant-observer claim in section 2 is covered by 5.1–5.3. It applies to infantry as well as vehicles. W `weapon_max_range` 13–71 is an engagement-range calculation, which is unsuitable as a test of an enemy's ability to see the holder.

---

# 3. Routine exits and ownership

There are two different questions throughout this section.

- **Who owns the command?** The cover activity owns the movement claim and its STOP. The corner task temporarily owns the action while seating or taking a turn.
- **Is the resulting place safe?** The soldier can remain under a legitimate movement claim in a position which no longer protects him.

C 9–25 and O 9–26 describe this division. The executable paths generally implement it.

## Exit-path inventory

| # | Claim | Verdict | Evidence and what the mission would see | Reach |
|---|---|---|---|---|
| E1 | Normal movement-claim release ends the corner without recursive rejoin. | TRUE | O `owner_release` 287–309 calls C `release` 868–872, which invokes `end` 827–855 with `_rejoin = false`. The corner is withdrawn while the underlying owner finishes its own release. | Body |
| E2 | Every new order causes that immediate clean release. | NARROWER | O `owner_on_command_changed` 460–505 excludes STOP, the attack family and the first three ownership frames. A `moveTo` can preserve STOP and is separately noticed by S `sent` 329–334. CR 655–656 documents the retained claim. | Base and Body |
| E3 | `step_stop` brakes only its own animation. | NARROWER | S `stop` 240–256 and `own_anim` 237 check the broad rifle `amov`/`aadj` family, not an exact match to the commanded stride. Claimed or taken bodies can receive the delayed exact-stride brake instead. | Body |
| E4 | Every stopped step restores `DoNotPlan`. | NARROWER | S `end` 270–274 and `path_end` 322–325 require a path actually set, local living unit, no player or vehicle parent, an accepted command and no detected external `moveTo`. A mission's new path is deliberately left alone. | Body |
| E5 | The corner invariably resets its crouch to AUTO unless suppression is active. | NARROWER | C `kneel` 738–751 and `unkneel` 755–763 require the routine's own stance flag and matching tag. An inherited crouch is left to its prior owner. Mission stance and locality also affect cleanup. | Body |
| E6 | Grenade evasion normally ends the hold and clears everything. | NARROWER | X `grenade_evade` 62–95 calls T `task_clear` 121–156 and `task_rejoin` 1557–1561, 1668–1681. It normally releases even with a stopped leader. Temporary inability to hand back can retain the claim. | Base and Body |
| E7 | Fire and throw preemption always put the routine in `away`, while other tasks end it. | NARROWER | T `task_set` 257–265, C `task_corner_cleanup` 1014–1020 and `yield` 876–883. Ordinary fire cannot displace an active priority-11 corner task. It can take a taskless hold. Existing `ask/watch` states need not become `away`. | Body |
| E8 | `away` can retain corner reservations. | TRUE | C `yield` 876–883, `give_way` 860–865, `reserve` 886–894 and `tick_away` 1584–1593. Neither suspension path explicitly unreserves. The old two places can remain claimed. | Body |
| E9 | Another soldier can never use those places until the original holder's hold ends. | NARROWER | C `free` 305–317, `unreserve` 897–907, `tick_ask` 1173, `tick_wait` 1279–1282. F `blacklist_purge` 375–401, `is_reserved` 452–459. The exclusion affects local group reservations within the distance threshold and can end earlier. | Body |
| E10 | Every hard abort immediately invokes `task_rejoin`. | NARROWER | C `end` 854–855 passes the stored handle. T `task_self_clear` 97–119 does nothing if the current task is absent or its handle differs. A taskless `hold`, `watch` or `wait` can leave ordinary maintenance to review the STOP. | Body |
| E11 | Weapon changes, leg wounds, COVER locks and forbidden anchors can leave an exposed STOP. | NARROWER | C `judge` 1054–1077, T `task_rejoin` 1557–1576, `cover_exit_reason` 1247–1315. These causes do not universally terminate a normal cover hold. A soldier already past the edge can remain there. A contact hold and a changed voluntary duty have additional release rules. | Body |
| E12 | Switching off the routine or mod leaves that exposed STOP. | NARROWER | C `tick` 1097–1099, `judge` 1059, T `task_rejoin` 1539–1575. Turning off Body or Driven Movement does not itself release ordinary cover. Turning off bCombat or removing scope is an explicit release reason, subject to whether a command can be issued. | Body, underlying cleanup Base |
| E13 | Temporary movement or control locks can retain STOP until the soldier is eligible again. | TRUE | T `task_rejoin` 1607–1622. This is intentional. The owner remains responsible for the stop while unable to issue a safe hand-back. | Base and Body |
| E14 | A fire or target lock immediately ends `ask` and `watch`. | WRONG | C `judge` 1051–1055 returns before those permission checks for non-seated states. `tick_ask` 1133–1138 and `tick_watch` 1219–1239 can continue waiting without taking a corner action. | Body |
| E15 | A soft abort while out initiates the final return with fire released. | TRUE | C `judge` 1078–1090, `back` 1505–1516. `last` prevents renewed hush and marks the return as the end of the routine. An existing `back/fix` continues without hush. | Body |
| E16 | A failed last `fix` leaves the soldier stopped wherever he failed. | NARROWER | C `tick_fix` 1540–1549, 1575–1581. The last turn ends even on failure, with no second attempt. The old hold may keep him there, or normal rejoin may release him. A failure on an ordinary turn instead goes to `away`. | Body |
| E17 | Natural exhaustion and distance exits are always clean. | NARROWER | C `tick_ask` 1132, `tick_watch` 1222, `tick_hold` 1372–1373, `tick_back` 1531–1535, `tick_fix` 1558–1581. Resources are returned, but `not back` after five seconds can leave a man outside. Dry turns count only qualifying failures. | Body |
| E18 | Death and deletion always purge the records, handlers, lean and reservations. | NARROWER | C `tick` 1095–1098, `end` 829–844, `hand_lean` 804–807, S `tick` 359–361. Live handlers remove their array entries. A deleted object's corner exit returns before reservation cleanup. A dead soldier gets no newly published lean. | Body |
| E19 | The blind-look cleanup itself logs, restores everything and calls rejoin. | NARROWER | T `task_fire_cleanup` 1160–1191 logs when a look record exists, ends LOF and clears the peek, then restores snapshots. D `peek_clear` 1583–1615 handles stance and lean. Rejoin belongs to T `task_self_clear` 97–119 or `task_clear` 121–156, and preemption may suppress it. | Cover, ordinary cleanup Base |
| E20 | `blindFrom` belongs to the hold and is cleared with it. | TRUE | B `situation` 167–175, O `owner_release` 303–309 and `cover_claim_move` 1071–1078. A replacement claim explicitly removes the previous blind clock. | Cover |

A concrete example of E11 is an ordinary holder who takes a **step** past a corner, retains his STOP, and changes to a pistol while still inside his original three-metre hold radius and before the minimum hold expires.

The following path is sufficient.

1. S `locked` 96 returns `"weapon"`.
2. C `judge` 1077 invokes `give_way`.
3. C `end` breaks the action without ordering a step back.
4. T `task_rejoin` can reach `cover_exit_reason`.
5. T 1277 permits the original hold to continue before its minimum time.

There is no requirement there to establish that the soldier's new position still protects him. This is a real exposure path. Its duration and frequency in combat remain unmeasured.

## The four alleged ownership breaks

The first two are already established above. The remaining distinctions matter when deciding what to repair.

| # | Claim | Verdict | Evidence and consequence | Reach |
|---|---|---|---|---|
| E21 | Splitting the corner task and frame handlers inherently leaves no clear owner. | NARROWER | C `task_corner` 1003–1011, `take/give` 1024–1036, O `owner_may_act` 351–375. Ownership is clear in normal operation. A lost driver leaves the registered action alive without progress. That is the known liveness failure. | Body |
| E22 | The weapon timer has no separate resource claim in `owner.sqf`. | TRUE | O 9–26 and `owner_may_act` 351–375. C `guard` 709–719 is its issuer. C `down` 659–662 exposes local state, used by I `initiative_busy` 194–215 and D `react_return_fire` 394–401. CO 184 documents it. | Body |
| E23 | No script can distinguish the corner hush from a normal shot cycle or jam. | WRONG | C `down` 659–662 and `state` 643–648 provide an explicit local query. A cooperating local script can inspect it. There is no promised public cross-machine weapon-state protocol, and a timer-only observer can still misinterpret it. | Body |

The orphaned-lean finding is conditional as described in 4.1–4.6. The reservation finding is real as described in E8–E9. Neither establishes a universal failure of the one-owner architecture.

---

# 6. Proposed pre-release fixes

These verdicts assess the factual premises and whether the suggested change would address them. They are not an implementation plan.

## The six requested fixes

| # | Proposed change or premise | Verdict | Evidence and assessment | Reach |
|---|---|---|---|---|
| 6.1 | Add independent lost-handler bounds to the step and corner. | TRUE | C `task_corner` 1003–1011, S `tick` 371–372, H `silent` 1158–1164. The identified gap exists on this checkout. WP 555 records the separate adoption work. | Body |
| 6.2a | Key timer shares by weapon and muzzle. | TRUE | C `hush_frame` 724–733. The lookup depends on both. Including both removes the demonstrated cache alias. | Body |
| 6.2b | Using the active mode or a cap below 1 fixes the weapon's timing and visuals. | NEEDS A RUN | C 730–734 and CR 165–176. Active-mode timing, first-shot latency and leakage must be measured together. A fraction below 1 may weaken suppression. | Body, Screen for visuals |
| 6.2c | Remove weapon range from observer selection to release fire for distant vehicles. | NARROWER | C `threats` 368–386. Removing that condition for `_any` addresses this specific exclusion. Placement, knowledge, precision, occlusion, candidate selection and the travel exception remain. It also changes C `opens` 488–491. | Body |
| 6.3 | A 12–15 cm correction floor and 10 Hz obstacle checks are necessary hosted fixes. | NEEDS A RUN | S `tick` 429–455, 468–481. No supplied result establishes those numbers. Throttling would also reduce opportunities to detect a late obstacle. Measure hosted corrections, collisions and cost together. | Body, Screen |
| 6.4 | Add the hop roof check to prevent unsafe ground-floor steps. | NARROWER | H `path_clear` 302–317, R `on_ground` 56–63. The building check exists inline or in the route helper. It rejects some legitimate doorway and covered positions as well, and cannot establish support on an unroofed porch or ruin. | Body |
| 6.5a | Deferring the lean while remote-controlled and calling the guard on locality gain fixes the orphan. | NARROWER | L `exit` 181–206, U `on_unit_local` 231–254. Deferral addresses the applicable deletion branch. An immediate receiver check alone can still encounter an unreplicated transition and take the empty-command branch. Player selection is separate. | Body or Base with Native Lean, player control or MP |
| 6.5b | Clear the cover hold on an exposed `out/fire` abort. | NARROWER | T `task_rejoin` 1557–1622, 1674–1687. Exposure needs reconsideration. Deleting the claim directly can leave an engine STOP with nobody responsible for lifting it. CR 656, 766 explicitly identifies that danger. | Body |
| 6.6a | Stop registering new player-led holds for the corner routine. | TRUE | O `cover_hold_begin` 1125–1158, C `consider` 665–680, `tick_ask` 1133–1138. This removes real ineligible polling. It is a performance tidy-up, with the consequence that a later change of leader would need consideration. | Body |
| 6.6b | Unreserve whenever `corner_yield` or grenade evasion occurs. | NARROWER | C `yield` 876–883, `give_way` 860–865, `unreserve` 897–907. Release is meaningful when a reserved place has been vacated. Ordinary grenade handling already releases the hold. A temporary interruption can leave the soldier physically occupying the place. | Body |

## Blind-hold evidence and the remaining release arguments

The report also relies on claims outside those six bullet points to justify holding back the release. These are consequential enough to check separately.

| # | Claim | Verdict | Evidence and assessment | Reach |
|---|---|---|---|---|
| 6.7 | The Cover feature extends threat freshness using the squad's knowledge. | TRUE | T `cover_exit_reason` 1285–1305 and B `squad_contact` 71–94. A quiet holder who lost personal freshness may keep the threat through a qualifying living local squadmate. The normal cap and other departure rules remain. | Cover |
| 6.8 | The blind-hold trial demonstrated zero gain on every scene. | NARROWER | BH 282–295. It failed to demonstrate the wanted improvement. The three point estimates were +0.4 ±2.0, −2.7 ±2.9 and +1.0 ±2.7 percentage points. None establishes a precise zero effect. | Cover, historical build |
| 6.9 | The pooled record reports +1.1 ±0.4 deaths per 48-man fight across 108 pairs. | TRUE | BH 324–340. The uncertainty is a standard error. Both sides used the feature. The statistic describes a deadlier fight overall, without identifying a losing side or cause. | Cover, historical build |
| 6.10 | Excluding pre-hold deaths establishes +0.8 ±0.4 deaths caused by the feature. | NARROWER | BH 329–340. `docs/research/probes/blind_hold/who_died.py:25–46` reports two different cuts, through three seconds after the first hold and after 20 seconds. The latter gives +0.8. Neither cut isolates the causal effect of a look. | Cover, historical build |
| 6.11 | The present combined build kills more soldiers because of the blind rise. | NEEDS A RUN | BH 331–341 reports +0.7 ±0.3 among soldiers who never held and 0.0 within ten seconds of their own looks. Compare the present combined build with only the report look changed, holding squad freshness and the corner routine constant. | Both |
| 6.12 | The blind-hold builder recommended against making that version normal behaviour. | TRUE | BH 341–345 explicitly makes that recommendation. It concerns the build and comparison recorded there. | Cover, historical decision |
| 6.13 | The measured corner gain proves that only `squad_view_age` should ship. | NARROWER | CE 46–54, 80–99. The other-seen-enemy subgroup gained 0.24 → 0.48 hits dealt, with a positive interval. Both switches were enabled throughout. The experiment did not separately remove squad freshness or blind rises. | Both |
| 6.14 | The workplan schedules adoption before the full real-ground and hosted framework checks. | TRUE | WP 555–561, 584, 634. It explicitly puts the hosted evening after the local release and before Workshop publication. The maintainer has already played Altis towns, WP 881–882. | Release planning |
| 6.15 | Adoption contradicts the maintainer's current decision because the earlier decision kept the rise as groundwork. | WRONG | WP 783 says to judge it together with the corner routine. WP 800, 881–882 records the subsequent playtest and adoption instruction. WP 557 explicitly raises the remaining choice about the report look. | Release planning |
| 6.16 | Driven Movement is the sole switch for all these behaviours, including the combat-mode pulse. | NARROWER | C 31–45 and 1342–1367 tie the corner to Driven Movement and give it script variables for routine, hush and pulse. T `cover_end_leg` 2129–2146 and `cover_travel` 2151–2179 also use `attack_pulse` independently. The blind look and ordinary Native Lean have separate gates. | Base, Body and Cover |

Two distinctions in the evidence are especially important.

### The blind-hold deaths

The report is correct that the pooled difference is uncomfortable. Its interpretation needs restraint.

| Population in the historical comparison | Difference in deaths per fight |
|---|---:|
| All 48 soldiers | +1.1 ±0.4 |
| Up to three seconds after the first hold | +0.4 ±0.2 |
| After 20 seconds | +0.8 ±0.4 |
| Soldiers who had never held cover | +0.7 ±0.3 |
| During a hold | +0.2 ±0.2 |
| Within ten seconds of the soldier's own look | 0.0 |

Source: BH 324–340. The rows overlap and must not be summed.

The statistical result concerns the **whole Cover feature of that build**. Its own-sight rule subsequently changed. BH 246, 262 and CR 697–734 document that change.

There is a reasonable case for retaining uncertainty about the current report look. There is no established causal result that warrants attributing the historical extra deaths to soldiers rising over walls.

### The benefit of additional corner enemies

CE 80–89 gives three different comparisons.

| Soldiers considered | Hits dealt without → with routine |
|---|---:|
| All trial tosses | 0.27 → 0.39 |
| Excluding heard-only reports | 0.28 → 0.40 |
| Another enemy the squad had in view | 0.24 → 0.48 |

The last comparison supports the additional-enemy corner behaviour. It does not establish that the squad-view helper alone reproduces the gain after removing every other Cover behaviour.

C `asks` 416–438, `age` 442–449, `about` 452–458 and `tick_watch` 1219–1239 show that the interaction includes enemy selection, remembered focus, permission to consider a different enemy and the common comparison for blind holders.

---

# A. Faults worth repairing before release

This is my ranking of actual code defects or mission-interference paths. It excludes conjectural visual problems and unmeasured tuning proposals.

| Priority | Fault | Smallest repair in words |
|---|---|---|
| 1 | **A lost frame handler can strand an active action.** C 1003–1011, S 371–372. | Carry through the known independent liveness bound in the adoption branch. Ensure it releases the affected action and permits subsequent shared handlers to start. |
| 2 | **Temporary control can discard responsibility for a lean.** L 185–206, C 802–810. | Preserve the tracker while the body is under temporary human control. Resolve it once AI control returns and the actual pose is known. Do not issue an animation during control. |
| 3 | **The blind observation can erase a mission's subsequent AUTOTARGET lock.** T 1826–1829, U 24–48. | Leave automatic targeting alone during observation where possible. Limit borrowing it to the part of the existing fire action that actually requires it. The engine cannot identify a second writer after the flag is already off. |
| 4 | **A known observer beyond the holder's weapon range is excluded.** C 373–383, 473–485. | Apply the engagement-range limit to corner targets only. Retain the knowledge and precision requirements for possible observers. Check the shared `corner_opens` caller as well. |
| 5 | **An interrupted or failed return can retain STOP on exposed ground.** C 1077, 1531–1535, 1575–1580, T 1557–1622. | Ask the existing movement owner to reconsider an exposed hold when the return is abandoned. Preserve its authority until a permitted hand-back occurs. |
| 6 | **Driven movement does not explicitly respect a forced walk.** P 585–613, S 86–99. | Refuse a driven gait that would violate the mission's walk restriction and reconsider eligibility if that restriction arrives during travel. Verify the actual engine restriction before judging which walking strides need exclusion. |
| 7 | **Weapon-dependent configuration is cached under a muzzle-only key.** C 724–733. | Include the weapon class in the cache identity. Establish the mode-dependent timing separately before changing the fraction calculation. |

I would also correct the abandoned reservation cases below while the relevant code is open. They are lower risk than the ownership and mission-lock faults.

The execution of the known handler repair on the separate branch was **not read**. Its existence is supplied in the question and recorded in WP 555. This review establishes the gap on the checkout only.

# B. Claims to dismiss or deprioritise

These should not consume release time on the strength of Gemini's report.

- **The step loop has never run with an interface.** Contradicted by the supplied single-player playtest.
- **Every hosted step shuffles twice.** The retry is conditional, can be refused and is bounded to one.
- **Every frame casts six rays and writes direction.** The state, displacement, remaining distance and heading gates contradict this.
- **There is a reusable `bcombat_fnc_hop_under_roof`.** No such function exists.
- **Turning boxes off means ordinary walls are unchecked.** The geometry checks remain, and the cited concrete-wall probe refused passage.
- **Two corner-handler losses were already observed.** Those observations concerned hops.
- **A lost corner handler continuously pins the shot timer.** A stopped handler cannot continue the writes.
- **Every Zeus takeover deletes the tracker.** The BIS-owner-only and `remoteControlled` paths differ.
- **The HC step test covers only one direction.** Its existing fixture already makes the return trip.
- **Every WEAPONAIM-disabled soldier takes three useless turns.** No such unconditional progression exists.
- **The report proves `doFire` and `forceWeaponFire` were suppressed by this timer.** It does not provide the needed causal comparison.
- **The timer is completely unowned or invisible to cooperating code.** There is an explicit issuer, local record and query.
- **A grenade routinely leaves a reserved corner behind.** Normal grenade handling releases the underlying movement claim.
- **Every player-led subordinate runs an expensive corner search.** The admission predicate refuses the expensive work.
- **Eighty-seven percent of report looks are twelve-second standing exposures.** This misreads the denominator and the termination evidence.
- **The 108-pair mortality result establishes that the blind rise caused the deaths.** It does not.
- **The earlier groundwork decision prohibits the subsequent adoption decision.** The workplan records the later decision explicitly.

I would leave hosted correction thresholds, obstacle throttling, a new fire-hold fraction cap and a blanket ban on roofed positions uncommitted until their specific failure is demonstrated.

# C. Additional faults found during the review

These are separate from the report's claimed failures.

### 1. Abandoned corners can retain reservations without entering `away`

**TRUE — Body.**

C `tick_hold` 1388–1394 changes to `ask` when the anchor ceases to cover the threat. It drops hush but does not call `corner_unreserve`. C `set` 682–688 only handles stance and scheduling.

C `tick_ask` 1144–1155 can keep finding no threat or no promising line without advancing the full search counter. The old reservation is removed on a successful replacement at 1173, or eventual end at 843.

A soldier can therefore abandon a corner and continue excluding squadmates from its old places for much of a long hold. Fixing only the two `away` transitions would miss this path.

**Smallest repair:** release the corner's extra reservations when abandoning its offer, while preserving the cover hold's own reservation.

### 2. Deleting a soldier can turn his reservation into an apparently anonymous reservation

**TRUE for the cleanup gap — Body, with a shared Base mechanism.**

C `end` 837–843 returns immediately when the unit is null, before `corner_unreserve`. F `cover_blacklist_purge` 389–395 accepts a null owner as valid, because genuinely anonymous group reservations are supported.

C `reserve` 886–894 gives the extra reservations a lifetime extending ten seconds beyond the hold cap.

Consequently, a deleted owner that reaches this path with its reservations still present can leave an exclusion until expiry. Whether a particular framework's deletion sequence first causes other cleanup needs a deletion run.

**Smallest repair:** retain sufficient reservation identity to distinguish an abandoned soldier-owned reservation from one deliberately created without a soldier owner.

### 3. The blind look's eight-metre movement limit is relative to the previous probe

**TRUE — Cover.**

B 43–44 defines the eight-metre drift allowance. T `opening_probe` 416–429 compares the newest perceived position with the stored position, then replaces that stored position with the newest one.

A series of individually acceptable movements can carry the reported location much farther than eight metres from the original choice. T `opening_view` 456–463 also compares against the updated point.

BH 246 describes a reported place moving more than eight metres as an ending condition. The implementation is a per-update limit. It does not enforce an eight-metre bound from the original report.

**Smallest repair:** retain the original reference position separately if the intended limit is total drift. If successive tracking is intentional, correct the record to say so.

### 4. A new look can be counted by an old look's event handlers

**TRUE for the instrumentation defect — Base with action recording, also Cover.**

A `action_look` 385–396 installs Fired and Hit handlers and stores the current look in a single unit variable. `action_look_count` 398–404 looks up that variable whenever an event arrives.

`action_look_end` 423–443 keeps the old handlers installed for another ten seconds to collect follow-up evidence. If the soldier starts another recorded look meanwhile, both sets of handlers read the new record.

One real shot can consequently increment the new look's round count more than once. The old look can also miss some of its intended follow-up observations.

This does **not** establish an error in the 13% share of looks with at least one shot. Duplicate handler calls need not change that binary result. It does weaken confidence in rounds-per-look and follow-up counts where observation windows overlap. The original logs were not read, so the magnitude is unknown.

**Smallest repair:** associate each event subscription with its own record for its entire measurement window.

### 5. A player takeover during a step can skip destination withdrawal even without locality loss

**TRUE for the missing cleanup path, NEEDS A RUN for residual movement — Body, player control.**

S `path_end` 322–325 explicitly excludes `isPlayer`. S `end` 270–274 then discards the running step record. U `on_unit_local` 231–254 has no pending step-destination restoration.

Gemini considered stale destinations after a machine round trip. The same question arises when a player takes and releases a stepping AI on the **same machine**, without a locality transfer.

CR 661 and 689 establish that abandoning a driven step can matter after captivity or attachment. They do not establish the player-selection outcome.

**Settling run:** take an AI with `selectPlayer` during an active stride, return him to AI without issuing movement, and measure displacement toward the old mark against an identical control.

---

**Release judgement:** The evidence supports repairing the concrete ownership and permission gaps. It supports a targeted hosted check for control handover, weapon-state interaction and real-ground clearance. It does not support treating Gemini's speculative timing constants, visual predictions or interpretation of the blind-look figures as established release failures.
