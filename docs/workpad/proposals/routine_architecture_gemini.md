# From one routine to several, and the low top: Gemini's design

**Unreviewed proposal.** Written by Gemini (neon, xhigh) on 26 December 2026, reading `master` at `bcd22aca` without running anything. Nobody has checked it against the code or a run. Treat every statement as a claim to be tested, and its file and line numbers as of that commit. Filed for the builder who takes the work up. [Index](README.md)

**The question put to it:** What in the corner routine is particular to corners and what is general, an interface that makes the second routine cheap, and the low top as that second routine, with the posture of a man in low cover.

---

## Summary for the coordinator

**Recommendation.** Split `addons/main/lib/corner.sqf` in two strict stages. First, in a pure mechanical change with zero behaviour change, extract the ~1,050–1,100 lines of general per-hold routine machinery into a single runner (`addons/main/lib/routine.sqf`), keep `addons/main/lib/corner.sqf` (~500 lines) as its first registered plugin, and point all eleven external hooks in `owner.sqf`, `task.sqf`, `suppression.sqf`, `maintenance.sqf`, `initiative.sqf` and `unit.sqf` at `routine.sqf`. Second, build the low top (`addons/main/lib/low_top.sqf`, ~250–300 lines) as a stance-driven plugin that fights from the soldier's current spot whenever ray checks pass, uses a driven step only as a fallback, and does not depend on Driven Movement.

I disagree with the work plan on four points: (1) a routine plugin should not own the whole "one turn" loop—the shared runner must own fire windows, bursts, fire-hold, sight-retest timing, and per-frame permission checks; (2) mandatory anchor seating fits corners, not low tops; (3) stance-only routines should not be gated on `bcombat_allow_driven_movement`; and (4) ship the low-top routine before weakening `"stay"` ducking globally, so soldiers pop up to shoot and drop back down instead of staying exposed.

**Three things most likely to go wrong:**
1. **Regressing hard-won mission guards during the extraction.** `corner.sqf` encodes over thirty reviewed edge cases (`judge` before fire-hold, strong-stance shadowing under `setUnitPosWeak`, `"last"` return without fire-hold, surgical unreservation, and nine test files that monkey-patch corner functions).
2. **Prone geometry and vehicle-cover bugs in the low top.** Hard-coded kneeling heights in `corner_hidden` would unlock a prone soldier's weapon into his wall; prone standoff near walls is unmeasured; open car undercarriages expose prone men; live vehicles can drive off.
3. **Posture fighting or survival loss against `"stay"` and blind looks.** Without routing `bcombat_fnc_stance_set` through the runner and making `blind_look` yield where a low top applies, systems will fight over posture or erode the survival advantage of ducking under fire.

---

## 1. What in the corner routine is particular to corners and what is general

Of the 1,609 lines in `addons/main/lib/corner.sqf`, roughly **1,050–1,100 lines (~65–70%) are general routine infrastructure** and **~500 lines (~30–35%) are specific to corners**.

| Line range in `addons/main/lib/corner.sqf` | Functions / data | Classification | What is general vs. particular to corners |
| --- | --- | --- | --- |
| 35–48 | Script toggles, `bcombat_fnc_corner_allowed`, `bcombat_task_prio_corner` | **Mixed** | `hush`, `pulse`, and task priority (`bcombat_task_prio_hit_return_fire`) are general. `corner_aim` and the `bcombat_allow_driven_movement` gate belong to the corner plugin. |
| 50–75 | Spatial constants (`spots`, `standoffs`, `lean_*`, `heights`, `reach`, `room`, `catchment`, `place`, `run_from`) | **Corner** (except `place`, `reach`) | Standoff depths, lean eye/foot shifts, lateral offsets, and kneeling heights are corner-specific. `place = 2.9` reflects `bcombat_fnc_cover_at_hold`'s 3 m hold radius and is general. |
| 77–112 | Turn pacing, sweep limits, PFH globals, `worth`, `leans`, `hope_at` | **Mostly general** | Window (5 s), burst (4 rounds), patience (3.5 s), suppression bounds (`[0.5, 0.25]`), rest (`[1.5, 5]`), time left (3 s), home grace (4 s), sweep caps, and the single PFH/frame-token globals are general. `worth`, `leans`, and `hope_at` are corner data. |
| 117–124 | `bcombat_fnc_corner_ray` | **General** | Generic `lineIntersectsSurfaces` wrapper ignoring `CAManBase`. |
| 127–180 | `corner_covered`, `corner_line_open`, `corner_shut`, `corner_ahead` | **Corner** | Hard-codes kneeling heights `[0.35, 0.75, 1.1]`, `"Middle"` eye/muzzle, 0.15 m eye offset, lateral step passability, and the 60° lean-clearance fan. |
| 184–300 | `corner_find`, `corner_at_edge` | **Corner** | Lateral scan, binary edge search, standoff selection, hidden room, outer firing point, `step_lane` check, and lean reachability. |
| 304–319 | `bcombat_fnc_corner_free` | **General** (parameterised) | Checks an offer's places against group cover reservations, perceived nearby enemies (`targetKnowledge` error ≤ 2 m), and non-enemy `nearEntities`. Only `[anchor, out]` is corner-specific. |
| 322–333 | `bcombat_fnc_corner_hope` | **Corner** | Cheap lateral line-of-sight sieve at 0.1..2.9 m. Other routines supply their own cheap sieve. |
| 336–339 | `bcombat_fnc_corner_in_bounds` | **General** (parameterised) | Checks an offer's places against `bcombat_fnc_can_move_to_cover`. |
| 343–360 | `bcombat_fnc_corner_offer` | **Corner** | Off-terrain check, catchment cap, and selecting the nearest valid edge from `corner_find`. |
| 367–459 | `corner_threats`, `threat`, `enemies`, `dated`, `asks`, `age`, `about` | **General** | 100% general threat placement, weapon-range/10 m filtering, squad-view dating under `bcombat_dev_cover`, and remembering `"for"`. |
| 462–515 | `corner_hidden`, `viewers`, `opens`, `in_view` | **General** with **1 stance hook** | Rotating 8-viewer scan (men and vehicles at any range), `assignedTarget` non-enemy bypass, and 2 s way-out exemption are general. **Trap:** `corner_hidden` (462–469) hard-codes kneeling heights `[0.75, 1.1]` and `corner_in_view` (508) calls kneeling `corner_covered`. A routine must supply its hidden heights and `covered` predicate. |
| 523–564 | `bcombat_fnc_corner_aim` | **Corner** (currently off) | Redirects `task_move_to_cover` to a corner anchor; disabled by default (`bcombat_corner_aim = false`). |
| 572–639 | `retest`, `corner_body`, `sight`, `face`, `emerge`, `walk`, `due` | **General clock** + **routine displacement** | Tracking Arma's 50 m sight-retest rule (`seconds + 10 * metres >= 20`) from `aimPos` is general. Only `_way`, `_hidden`, and `_takes` (`emerge`, `lean_shift`, `walk`) depend on the routine's method. |
| 643–691 | `corner_state`, `acting`, `seated`, `down`, `consider`, `set` | **General** | Per-hold record creation, state queries, PFH start, and releasing routine stance when leaving seated states. |
| 694–735 | `corner_hush`, `guard`, `hush_frame` | **General** | Frame-level fire hold via `setWeaponReloadingTime` (0.15 s share cached per muzzle), 5 Hz viewer check, and active suppressive-burst exemption. |
| 738–763 | `corner_kneel`, `corner_unkneel` | **General** (generalise stance) | Weak stance ownership under `bcombat_stance`, strong mission-stance detection (immediate `"AUTO"` withdrawal if refused), and handoff to active suppression. Only `"Middle"` is hard-coded. |
| 766–810 | `corner_commands`, `step`, `pose`, `unlean`, `hand_lean` | **Corner** (except `commands`) | `["STOP"] + bcombat_engine_attack_commands` is general; `step_start`, `step_pose` with settled lean states, and lean exit/handover to `addons/main/lib/lean.sqf` are corner-specific. |
| 815–907 | `corner_break`, `end`, `give_way`, `release`, `yield`, `reserve`, `unreserve` | **General** (with plugin `break` & `places`) | Lifecycle end, PFH teardown, `"Fired"` EH removal, grenade pause into `"away"`, preemption rules (`task_fire`/`task_throw` → `"away"`, others end), locality release, and `isEqualRef` surgical unreservation. |
| 911–935 | `act_open`, `act_close`, `act_leg`, `note_barred` | **General** | `addons/main/lib/action.sqf` wrappers, parameterised by routine name. |
| 946–999 | `corner_choice`, `barred`, `turn_barred` | **General** + **plugin gates** | Utility comparison (`wait` vs methods), look permissions (`bcombat_fnc_raise_in_cover_free`, `bcombat_fnc_may_look_at`), suppression/ammo/LOF/time-left gates are general. `step_cap`/`step_locked` (for moving routines), `step_pose == "Middle"`, and outer `line_open` are plugin-specific. |
| 1003–1036 | `task_corner`, `task_corner_cleanup`, `take`, `give` | **General** | Registry task shell, preemption handler, and `task_self_clear` release. |
| 1040–1119 | `corners_tick`, `corner_judge`, `corner_tick` | **General** | Single PFH loop; per-frame permission check (`judge`) running before fire-hold; 5 Hz bounds check; `"last"` grace return on hold-fire/TARGET lock; hold cap + 4 s home grace; `step_sent` check. Needs plugin's allowed stances and whether movement locks apply. |
| 1121–1180 | `corner_none`, `corner_tick_ask` | **General** | 4-sweep/5 s schedule, 1-unit-per-frame throttle (`bcombat_corner_frame`), threat queue, 8° bearing pruning, calling plugin `hope` and `offer`. |
| 1184–1274 | `bid`, `watching`, `tick_watch`, `blind_offer`, `blind_commit`, `go`, `weigh` | **General** | Bidding without side effects, blind-hold integration (`bcombat_blind_offers`), `opens` check against other viewers, committing and reserving. |
| 1276–1331 | `corner_tick_wait`, `corner_tick_seat` | **General shell** + **plugin seat** | Waiting for hidden stance, installing `"Fired"` EH, taking task, logging `"seated"`. Stepping to anchor is corner's seat implementation. |
| 1334–1367 | `corner_pause`, `may_pulse`, `keep` | **General** | Boldness-scaled jittered rest and bounded RED `bcombat_fnc_attack_pulse` (≤ 2 Hz, guarded like `bcombat_fnc_can_interrupt_attack`). |
| 1369–1441 | `corner_tick_hold`, `corner_lean_free_now` | **General** + **1 corner hook** | Hold-state checks, 1 Hz `covered` recheck, secondary-enemy fallback on `"no line"`, calling `weigh` and `turn`. `lean_free_now` (1433–1441) is corner-specific. |
| 1444–1527 | `corner_turn`, `tick_out`, `back`, `duck` | **General shell** + **plugin out/back** | Turn task acquisition, fire-window/burst/patience/LOF/hit/suppression aborts, releasing fire-hold on arrival, sight-retest patience extension, incoming-fire `duck`. Lean/step launch and blocked-lean check are corner-specific. |
| 1529–1595 | `corner_tick_back`, `tick_fix`, `tick_away` | **Mixed** | Turn accounting, blind-retest check, `dry` backoff (ends at 3), `"last"` exit, `"away"` recovery are general. `tick_back`/`tick_fix` step-back to anchor and lean handover are corner-specific. |
| 1597–1609 | `bcombat_fnc_routine_register` | **General** + **plugin places** | Overlay registration in `addons/main/lib/debug.sqf`. |

### External call sites (11 sites across 6 files, plus 2 registries)

Every external caller currently names `corner` directly, yet every one of them is expressing a **general routine** relationship:

- `addons/main/lib/owner.sqf:1157` (`bcombat_fnc_cover_hold_begin` → `bcombat_fnc_corner_consider`) and `:295` (`bcombat_fnc_owner_release` → `bcombat_fnc_corner_release`)
- `addons/main/lib/unit.sqf:184` (`bcombat_fnc_on_unit_local` → `bcombat_fnc_corner_release`)
- `addons/main/lib/task.sqf:265` (`bcombat_fnc_task_set` → `bcombat_fnc_corner_yield`), `:341` (`bcombat_fnc_corner_aim`, corner-only and off), `:1406` (`bcombat_fnc_cover_attack_check` → `bcombat_fnc_corner_seated`)
- `addons/main/lib/suppression.sqf:302` (`bcombat_fnc_cover_dispatch` → `bcombat_fnc_corner_duck`), `:331` (`bcombat_fnc_cover_dispatch_reason` → `bcombat_fnc_corner_state == "back"`), `:400` (`bcombat_fnc_react_return_fire` → `!bcombat_fnc_corner_down`), `:1650` (`bcombat_fnc_stance_set` → `bcombat_fnc_corner_seated` hard-coding `"Middle"`!)
- `addons/main/lib/maintenance.sqf:179` (`bcombat_fnc_try_combat_actions` → `!bcombat_fnc_corner_seated`)
- `addons/main/lib/initiative.sqf:205` (`bcombat_fnc_initiative_busy` → `bcombat_fnc_corner_down`)
- `addons/main/lib/blind_hold.sqf:52` (`bcombat_blind_offers`) and `addons/main/lib/debug.sqf:263` (`bcombat_fnc_routine_register`).

Notice `addons/main/lib/suppression.sqf:1650`: hard-coding `_st = "Middle"` when seated breaks any routine whose hidden or firing stance is `"Down"` or `"Up"`. Replacing it with a query to the routine's currently wanted stance fixes all future routines at once.

---

## 2. An interface for routines

### Where the work plan's four-question model needs sharpening

The work plan (`docs/workpad/workplan.md`, "routines by the kind of place") states that a routine answers four questions—does it apply and where; what would it give; do one turn; stop now—and holds no way of moving of its own.

Experience in `addons/main/lib/corner.sqf` shows that **making each routine implement "do one turn" end-to-end would duplicate ~400 lines per routine**: the firing window, 4-round burst cap, sight-retest patience, 3 Hz LOF safety check, hit/suppression interrupts, frame-level fire-hold (`guard`/`hush`), RED `ATTACK` pulse, dry-turn backoff, and action-record logging are identical for every kind of cover.

Instead, split the middle layer into two pieces:
1. **The routine runner (`addons/main/lib/routine.sqf`)**: one per-hold state machine, one PFH (`bcombat_routine_pfh`), one registry task (`bcombat_fnc_task_routine` at `bcombat_task_prio_routine = bcombat_task_prio_hit_return_fire`), one fire-hold, one threat/sight-retest tracker, one `judge`, one `blind_hold` bridge, and one set of external hooks.
2. **Routine plugins (`addons/main/lib/corner.sqf`, `addons/main/lib/low_top.sqf`, …)**: small descriptor HashMaps registered via `bcombat_fnc_cover_routine_register`. A plugin answers geometry, method profiles, and *body transitions* (seat, emerge, return, break), leaving all tactical timing and safety policy to the runner.

Keep `bcombat_fnc_routine_register` in `addons/main/lib/debug.sqf` as the **overlay** registry (because `"look on a report"` in `addons/main/lib/blind_hold.sqf:549` is a `task_fire` opening, not a hold-runner plugin). The runner registers one overlay callback per registered cover-routine plugin, or one runner callback that reports `[_r get "kind", _step, _places]`.

### The shared record (`bcombat_routine`)

Stored machine-local on `_unit` (`_unit setVariable ["bcombat_routine", _r]`), created in `bcombat_fnc_routine_consider`, cleared on `bcombat_fnc_routine_end` and locality loss (`bcombat_fnc_on_unit_local`):

- **Identity & lifecycle**: `"unit"`, `"hold"`, `"state"` (`"ask"`, `"watch"`, `"wait"`, `"seat"`, `"hold"`, `"out"`, `"fire"`, `"back"`, `"fix"`, `"away"`, `"over"`), `"next"`, `"result"`, `"last"`, `"handle"`, `"fired"`, `"act"`.
- **Active & candidate offers**: `"kind"` (string, `""` until committed), `"spec"` (plugin descriptor HashMap), `"offer"` (active offer HashMap), `"offers"` (array of `[kind, offer, forEnemy]` collected in `"ask"`), `"asks"`, `"askAt"`, `"why"`, `"queue"`.
- **Perception & sight-retest**: `"enemy"`, `"for"`, `"against"`, `"current"`, `"testAt"`, `"testFrom"`.
- **Fire-hold & stance**: `"hide"`, `"down"`, `"open"`, `"guardAt"`, `"viewer"`, `"skip"`, `"stance"` (the weak stance string owned by the runner—`""`, `"Down"`, `"Middle"`, or `"Up"`—replacing corner's boolean `"stance"`).
- **Turn & orders**: `"seats"`, `"turns"`, `"dry"`, `"rounds"`, `"method"`, `"point"`, `"backAt"`, `"backWhy"`, `"turnAt"`, `"checkAt"`, `"pulseAt"`, `"boundAt"`, `"outAt"`, `"fireAt"`, `"lineAt"`, `"since"`, `"arrival"`, `"before"`, `"reserved"`, `"data"` (plugin-private HashMap for transient handles like `"step"`, `"lean"`, `"outFrom"`).

Every valid `"offer"` HashMap returned by a plugin must carry five standard keys:
- `"anchor"` (ASL position where he hides), `"places"` (array of ASL positions to reserve and bounds-check; `[anchor, out]` for corner, `[]` for a stationary low top), `"hiddenStance"` (`"Down"` or `"Middle"`), `"facing"` (degrees), `"reach"` (horizontal metres from current position to `"anchor"`), and `"why"` (`""` if valid).

### Runner functions (`addons/main/lib/routine.sqf`)

- **External hooks (replacing the 11 `corner_*` sites)**:
  - `bcombat_fnc_routine_consider` (from `cover_hold_begin`)
  - `bcombat_fnc_routine_release` (from `owner_release`, `on_unit_local`)
  - `bcombat_fnc_routine_yield` (from `task_set`)
  - `bcombat_fnc_routine_duck` (from `cover_dispatch`)
  - `bcombat_fnc_routine_state`, `bcombat_fnc_routine_acting`, `bcombat_fnc_routine_seated`, `bcombat_fnc_routine_down`, `bcombat_fnc_routine_stance` (returns the routine's currently wanted weak stance for `suppression.sqf:1650`, or `""` if not seated).
- **Plugin registry & shared utilities**:
  - `bcombat_fnc_cover_routine_register [_name, _spec]`
  - `bcombat_fnc_routine_ray`, `bcombat_fnc_routine_free`, `bcombat_fnc_routine_in_bounds`
  - `bcombat_fnc_routine_threats`, `bcombat_fnc_routine_asks`, `bcombat_fnc_routine_about`, `bcombat_fnc_routine_viewers`, `bcombat_fnc_routine_in_view`
  - `bcombat_fnc_routine_sight`, `bcombat_fnc_routine_face`, `bcombat_fnc_routine_due`
  - `bcombat_fnc_routine_hush`, `bcombat_fnc_routine_guard`, `bcombat_fnc_routine_hush_frame`
  - `bcombat_fnc_routine_stance_set [_r, _unit, _wanted]`, `bcombat_fnc_routine_stance_clear [_r, _unit]`
  - `bcombat_fnc_routine_choice`, `bcombat_fnc_routine_bid`, `bcombat_fnc_routine_go`
  - `bcombat_fnc_routine_judge`, `bcombat_fnc_routine_tick`, `bcombat_fnc_task_routine`.

### Plugin descriptor callbacks

Store function **names** (resolved via `missionNamespace getVariable`) or thin `{ _this call bcombat_fnc_... }` wrappers inside `_spec`, not bare copied blocks, so tests that override a `bcombat_fnc_*` variable remain effective.

| Key in `_spec` | Signature & return | Corner (`corner.sqf`) | Low top (`low_top.sqf`) |
| --- | --- | --- | --- |
| `"name"` | string | `"corner"` | `"low_top"` |
| `"allowed"` | `{} -> bool` | `bcombat_dev_body && bcombat_allow_driven_movement && bcombat_corner_routine` | `bcombat_dev_body && bcombat_low_top_routine` (no Driven Movement gate!) |
| `"needsMove"` | `[_offer] -> bool` | Always `true` | `(_offer get "reach") > 0.3` (usually `false`) |
| `"hope"` | `[_unit, _footASL, _pointASL] -> bool` | Lateral eye lines at 0.1..2.9 m | Standing eye sees `_pointASL` and low ray hits hard cover ≤ 3 m |
| `"offer"` | `[_unit, _placeASL, _pointASL, _run] -> [_offer, _why]` | `corner_offer` | `low_top_offer` |
| `"covered"` | `[_offer, _footASL, _pointASL, _unit] -> bool` | Kneeling `[0.35, 0.75, 1.1]` covered | Hidden-stance rays (`[0.20, 0.38]` or `[0.50, 0.85, 1.10]`) hard-occluded |
| `"hiddenHeights"` | `[_offer] -> [z1, z2]` | `[0.75, 1.10]` | `[0.20, 0.38]` for `"Down"`, `[0.75, 1.10]` for `"Middle"` |
| `"allowedStances"` | `[_offer] -> [upperStances]` | `["MIDDLE"]` | `[toUpper hiddenStance, toUpper fireStance]` |
| `"methods"` | `[_r, _unit, _offer, _pointASL, _seated] -> [[name, cells, share, emergeFrac, takesSec, wayVec3], ...]` | Lean/step R/L from `worth` & `emerge` | One method (`"rise_mid"` or `"rise_up"`) with vertical `wayVec3 = [0, 0, dz]` |
| `"turnBarred"` | `[_r, _unit, _offer, _threat, _seated] -> _why` | `step_pose == "Middle"`, outer `line_open` | Muzzle + eye clear at `fireStance`, mission stance permits `fireStance` |
| `"methodReady"` | `[_r, _unit, _offer, _method, _pointASL] -> bool` | `corner_lean_free_now` for `"lean"`, else `true` | `true` (or optional stand-room check) |
| `"seatStart"` / `"seatTick"` | Start seat → `"done"` / `"busy"` / `_why`; tick → `""` / `"arrived"` / `_why` | `corner_step` to anchor | `"done"` immediately if `reach <= 0.3`, else `step_start` |
| `"outStart"` / `"outTick"` | Begin turn; tick → `""` / `"out"` / abort reason | Lean `playMoveNow` or `step_start`; checks settled anim & `lean blocked` | `routine_stance_set` to `fireStance`; `"out"` once `stance_get == fireStance` |
| `"backStart"` / `"backTick"` | Begin return → wait s; tick → `""` / `"fix"` / `"home"` / fail reason | Stops step / unleaves lean; returns `"fix"` when ready to step back | `routine_stance_set` to `hiddenStance`; returns `"home"` once `stance_get == hiddenStance` |
| `"fixStart"` / `"fixTick"` | Optional (called only if `backTick` returns `"fix"`) | Step back to anchor, hand off lean | Omitted |
| `"onTurnEnd"` | `[_r, _unit, _offer, _why, _rounds, _blind] -> _pauseOverride` | Disables lean after dry lean or `"lean blocked"` | Default `0` (no override) |
| `"break"` | `[_r, _unit, _why]` | `step_stop`, `corner_hand_lean` | `step_stop` only if seated by step |
| `"overlayPlaces"` | `[_offer] -> [[posAGL, label], ...]` | `anchor` ("corner"), `out` ("out") | `lip` ("top") + optional `anchor` ("seat") |

With this interface, `addons/main/lib/low_top.sqf` is **~250–300 lines** and touches **zero** lines in `owner.sqf`, `task.sqf`, `suppression.sqf`, `maintenance.sqf`, `initiative.sqf`, or `unit.sqf`.

### What to extract now vs. only after the second routine exists

**Extract now (before writing `low_top.sqf`):**
- Everything listed in `routine.sqf` above: the record, single PFH, task shell, `judge`, `guard`/`hush`, `stance_set`/`stance_clear`, threat/sight-retest tracking, RED pulse, surgical reservations, action-record helpers, blind-hold offer bridge, and the eleven external call sites.
- Add a lost-PFH watchdog stamp in `task_routine` (flagging the open hazard noted in `docs/plans/corner_routine.md#after-a-third-outside-review`).

**Wait until after the second routine exists:**
- **Mid-hold switching between two active routines** (e.g. hit while popping over a wall → switch to the corner end on the next turn): wait until both routines have real fight data to show how often both apply and whether switching pays.
- **Generalising `bcombat_fnc_corner_aim`**: it is disabled by default (`bcombat_corner_aim = false`) because aiming runs at edges increased hits from flankers (`docs/plans/corner_routine.md#why-the-aimed-run-lost`). Leave it corner-only until cover-score exposure pricing exists.
- **A driven posture-transition tool**: `setUnitPosWeak` already works natively (`docs/plans/blind_hold_return.md` measured 0.5–0.6 s to pose in live fights). Do not add `playMoveNow` rise/drop animations until a lane probe shows a large gap against the animation floor.
- **Shared geometry caching across routines**: premature before profiling both routines together in 24 against 24.
- **Leaderless holds (`bcombat_fnc_cover_locked`)**: keep the existing `"no leader"` bar during extraction; lifting it is a separate behaviour change (`docs/plans/corner_routine.md#a-hold-without-a-leader`).

---

## 3. The second routine: the low top

### Engine facts relied on

- **Recorded in the repository:**
  - Stance muzzle and eye heights above floor (`addons/main/lib/movement.sqf:7–12`, measured on `B_Soldier_F`/MX): `"Down"` `[0.17, 0.38]`, `"Middle"` `[0.82, 1.05]`, `"Up"` `[1.30, 1.53]` (muzzle keeps a 0.1 m clearance margin).
  - Hard-cover `FIRE`-LOD raycasts ignore `CAManBase` and `\bush\` models and fall back to `terrainIntersectASL` (`addons/main/lib/geometry.sqf:279–303`).
  - Beyond 50 m Arma retests sight when `seconds + 10 * metres >= 20`, measured at `aimPos` over feet (`docs/research/sight_retest.md`): kneel ↔ stand moves `0.45 m` (4.5 s saved), prone ↔ kneel `0.71 m` (7.1 s), prone ↔ stand `1.17 m` (11.7 s). Return travel does not double-count.
  - Prone-to-kneel and prone-to-stand clip durations read `1.01 s` and `1.65 s` in config metadata as upper bounds (`docs/research/body_floor.md`); in live fights `setUnitPosWeak` reached a raised pose in 0.5–0.6 s median (`docs/plans/blind_hold_return.md`).
  - Posture changes cause the largest single drop in first-round hit probability because the first shot fires before aim settles (`docs/decision_roadmap.md` item 9, citing `docs/research/skill_hit_curve.md`, not read directly).
  - A car has undercarriage clearance that exposes a lying body (`docs/research/holds_and_places.md#kinds-of-place`).
  - `setWeaponReloadingTime` holds rifle fire at 0.15 s per frame with ~1/30 leak rate and ~0.2 s recovery, without touching `FIREWEAPON` (`docs/plans/corner_routine.md#the-missions-locks`).
  - Under `"stay"` behind low barriers, 59% of ordinary hold time is spent prone without a line (`docs/plans/leaderless_cover.md#can-the-silent-men-see`).
- **Unverified (must probe in VR lanes before locking constants):**
  - Exact median time from `setUnitPosWeak` to first round fired and back to wholly hidden for `Down → Middle → Down`, `Down → Up → Down`, and `Middle → Up → Middle` behind walls of 0.5–1.3 m.
  - 63-cell exposure counts while firing over each barrier band.
  - Minimum safe standoff distance from a solid wall when going prone facing it (so head/rifle do not clip or push the soldier sideways/back into exposure) and clearance required behind the soldier's feet (~1.2 m).
  - Whether close muzzle proximity (< 0.5 m from a wall) blocks fire or deflects rounds on a crouching/standing rifleman.

### Recognition by rays (never by object names)

A low top is recognised purely by **vertical transition from hard-occluded to clear** along the line from the soldier to the perceived threat `_pointASL`.

1. **Cheap sieve (`bcombat_fnc_low_top_hope`, ~0.05 ms):**
   - Test `terrainIntersectASL` and `lineIntersects` from standing eye (`_footASL + [0, 0, 1.53]`) to 1 m short of `_pointASL`. If blocked, bail immediately (eliminates ~82% of Altis village holds behind tall walls/houses, `docs/research/holds_and_places.md`).
   - Cast one short `FIRE` ray at `z = 0.85 m` for `3 m` toward `_pointASL` (plus `z = 0.35 m` if missed). If neither hits hard cover within 3 m, bail (open ground).

2. **Two height bands tested highest-hidden-stance first (`bcombat_fnc_low_top_probe`):**
   - **Band 1 — Medium top (~1.05–1.25 m: tall sandbags, jersey barrier, garden wall, car hood/trunk):** `hiddenStance = "Middle"`, `fireStance = "Up"`.
     - *Hidden*: Hard cover (`bcombat_fnc_hard_occlusion_hit`, FIRE LOD, rejecting bushes and men) hits within `reach = 3 m` at `z = [0.55, 0.85, 1.10]`. (Starting at `0.55 m` matches `bcombat_fnc_unit_in_cover`'s `0.60 m` low ray in `addons/main/lib/cover.sqf:117` and accepts a car body above wheel-well clearance without accepting an open fence.)
     - *Not already clear*: Kneeling muzzle (`0.82 m`) or eye (`1.05 m`) must be blocked—if he can already fire crouched, he does not need to stand.
     - *Firing stance clear*: Standing muzzle (`1.30 m`) clears `FIRE` LOD to 1 m short of `_pointASL` (capped at 250 m), and `checkVisibility` (`VIEW` LOD) from standing eye (`1.53 m`) to `_pointASL` exceeds `bcombat_visibility_threshold` (0.5). Using both `FIRE` and `VIEW` prevents rising to fire through a wall-top hedge he cannot see through or hiding behind a see-through wire fence bullets pass through.
   - **Band 2 — Low top (~0.45–0.95 m: low sandbags, kerb-plus-berm, low stone wall, fallen log):** `hiddenStance = "Down"`, `fireStance = "Middle"` (falling back to `"Up"` only if `"Middle"` muzzle `0.82 m` grazes a ~0.95–1.05 m top).
     - *Hidden*: Hard cover within 3 m at `z = [0.20, 0.38]`. **The `0.20 m` ray is what rejects cars**: a car's ~0.35 m undercarriage passes the ray, so a soldier NEVER lies prone under a car thinking he is hidden.
     - *Prone room*: Cast one `GEOM`/`FIRE` ray backward 1.2 m at `z = 0.25 m` (away from `_pointASL`) and check terrain grade/water so his legs have room to lie down, plus minimum wall standoff (probed; roughly ≥ 0.7 m from the hit face).
     - *Firing stance clear*: Lowest of `"Middle"`, `"Up"` whose muzzle (`0.82` / `1.30`) and eye (`1.05` / `1.53`) both clear `FIRE` and `VIEW`.
   - **Live-vehicle safety check (physical, not by class name):** If the `FIRE`-LOD hit object is `isKindOf "AllVehicles"` and `alive _hitObj` and `(crew _hitObj isNotEqualTo [] || { abs speed _hitObj > 0.5 })`, refuse (`"live vehicle"`). Stationary wrecks and empty parked cars pass automatically; manned or moving vehicles are never trusted as a fighting cover.
   - **Measure the lip height** (2–3 bisection rays between the highest blocked hidden ray and the lowest clear fire ray) to store `"lip"` (ASL point on the crest) for the overlay and to count screened torso points while firing (for exposure pricing).

### Where he should stand (disagreeing with mandatory anchor seating)

The work plan proposes drawing every soldier onto a routine's standard anchor ("the routine has no case for 'half a metre too deep'"). For corners that is essential because the lean band is 0.1–0.2 m wide. **For a low top, mandatory seating is the wrong default:**
- A low wall is uniform along its length and forgiving in depth (~0.7–1.8 m from the face).
- **Primary anchor = his current position (`getPosASL _unit`)**, whenever `low_top_probe` passes there. That gives zero seating delay (~1.5 s faster to first shot), zero non-firing stride exposure, zero dependency on `bcombat_allow_driven_movement`, and automatic support for non-terrain surfaces (balconies, rooftops, boulders, building window sills) where `step_lane` refuses (`addons/main/lib/step.sqf:133`).
- **Fallback seating (only if his current spot fails):** If he stopped too close (< 0.7 m, blocking prone or muzzle) or too far back (1.8–2.8 m, letting fire look over the lip into his hidden pose), and `bcombat_allow_driven_movement` is on, test 2 spots along the threat normal (e.g. `1.0 m` behind the face) and 2 spots ±0.6 m laterally. If one passes and `step_lane` is clear, offer it with `reach > 0` (`needsMove = true`).

### What it would give, one turn, and stop now

- **Worth (`low_top_methods`)**: Plugged straight into `bcombat_fnc_routine_choice`:
  - `Middle → Up`: fast (~0.6 s up, ~1.2 s first round — verify), `dz = 0.45 m`, ~6–8 cells exposed (verify; legs/pelvis screened), ~0.95 fire share.
  - `Down → Middle`: slower (~1.0 s up, ~1.7 s first round — verify), `dz = 0.71 m` (strong sight-retest gain beyond 50 m), ~5–7 cells exposed (verify), ~0.95 fire share.
  - `Down → Up`: slowest (~1.6 s up — verify), `dz = 1.17 m`, ~8–10 cells exposed (verify), lower utility so `"Middle"` always wins when it clears.
  - Because `routine_due` uses `wayVec3 = [0, 0, dz]`, a low top beyond 50 m automatically times its pop-up for Arma's sight retest, just like the corner routine.
- **One turn**:
  - `outStart`: `[_r, _unit, _fireStance] call bcombat_fnc_routine_stance_set`. Fire-hold stays active while rising so he shoots zero rounds into the wall mid-transition.
  - `outTick`: Once `([_unit] call bcombat_fnc_stance_get) == _fireStance`, return `"out"` (runner drops fire-hold and enters `"fire"`). Abort if not reached within 3.5 s (`"never out"`).
  - `"fire"`: Owned entirely by the runner—same 5 s window, 4-round burst (critical given the first-round posture-change miss penalty), 3.5 s+ patience, 3 Hz LOF check, and immediate abort on hit, `getSuppression > 0.5`, or `routine_duck`.
  - `backStart`: `[_r, _unit, _hiddenStance] call bcombat_fnc_routine_stance_set`, re-engage fire-hold (unless `"last"`).
  - `backTick`: Return `"home"` once `([_unit] call bcombat_fnc_stance_get) == _hiddenStance` (skips `"fix"` completely).
- **Stop now**:
  - Soft stop (hold fire, TARGET lock, hit, heavy suppression, `duck`): `backStart` drops him to `hiddenStance` (~0.5–0.9 s to wholly hidden, within the 1 s bound). On `"last"`, fire-hold releases immediately and the routine ends once down.
  - Hard stop (order, `moveTo`, mission stance, locks, captive, grenade, preemption, locality loss): `routine_end` immediately drops fire-hold, clears `bcombat_stance` via `routine_stance_clear` (never overwriting a mission's stance or fighting active suppression), and clears the task.

### Meeting the "highest posture that hides him wholly" rule (and the 59% prone problem)

In `addons/main/lib/utility.sqf:279–299`, incoming fire evaluates `"stay"` at `[1.45, 1.0, 0.30]` and sets `bcombat_evasive_cover` to `_duck = "Down"` behind a < 1 m wall for 3 s (`bcombat_evasive_duck_hold`). In `addons/main/lib/suppression.sqf:1649–1685`, `bcombat_fnc_stance_set` applies `"stay"`'s `_duck` *after* the routine override and *after* active `task_fire` peeks. In `docs/plans/leaderless_cover.md#can-the-silent-men-see`, this left 59% of ordinary holds prone without a line—yet lying down also correlated with far fewer deaths (19% vs 43% for unheld soldiers in 10 s).

The low top resolves this cleanly without sacrificing that protection:
1. **In `bcombat_fnc_stance_set` (`suppression.sqf:1650`)**, replacing `corner_seated -> "Middle"` with `routine_seated -> routine_stance` means the routine owns posture once seated. Between turns (`"hold"`), `routine_stance` returns `hiddenStance` (`"Down"` behind a 0.8 m wall)—agreeing completely with `"stay"`. During a turn (`"out"`/`"fire"`), `routine_stance` returns `fireStance` (`"Middle"`), so a loose passing round that triggers `"stay"` does not slam him down mid-burst unless he is hit, native `getSuppression > 0.5`, or `cover_dispatch` invokes `routine_duck`.
2. **Breaking the prone silence promptly**: In `corner.sqf:1195`, `corner_bid` refuses to go for 3 s after `bcombat_fire_time`. For a low top, if the soldier is *already* in `hiddenStance` with his current muzzle blocked (laid down by `"stay"`), he is no longer firing effectively—so drop the 3 s `bcombat_fire_time` gate when the current posture has no muzzle line (keeping the normal suppression and rest gates so he never bobs under heavy fire).
3. **Why I disagree with changing `"stay"` globally first**: The work plan's low-cover posture item proposes keeping a soldier with a fire task in the lowest posture that has a line until suppression is high. Doing that globally keeps him exposed between bursts instead of cycling up and down, and risks trading away survival before measuring what the low top achieves. Ship the low-top routine first; only consider a narrow `"stay"` change later for holds where no routine runs (player-led squads or leaderless holds).

---

## 4. Which kinds of place come after, and which should never be routines

### What should come after (in priority order)

1. **Reverse slope / terrain crest (step forward to fire, step back into defilade).**
   - Sharp berms within 3 m are already caught by `low_top` (via `terrainIntersectASL` inside `bcombat_fnc_hard_occlusion_hit`). A gentler ridge crest 3–8 m ahead is different: standing up at his spot still leaves the enemy behind the hill, so a turn requires a driven step forward 1–2.5 m until eye/muzzle clear, firing, and stepping back into defilade. Built from `step.sqf` + `routine.sqf`; high impact on open Altis hills where walls are rare. Needs slope-grade probing beyond `step_lane`'s current `0.3 * len` cap (`addons/main/lib/step.sqf:135`).
2. **End-of-cover watch / corner slicing (extending the corner routine).**
   - In `docs/research/holds_and_places.md`, **56%** of holds in an Altis village sit within 2.5 m of an end of their cover, while only **11%** see the enemy's believed place from that edge because another structure screens it. Once longer squad memory and information-seeking looks exist, stepping out to observe the lane past an end—and later slicing round a corner in short arc steps with `step.sqf`—uses the same corner geometry. Fits the charter as long as it stays one soldier acting on perceived/remembered cues within his leash.
3. **Window / embrasure (last, and split in two).**
   - **Sill fighting** (crouch below a ~1.0 m window sill, stand to shoot): because `low_top` needs no horizontal step and does not force `getTerrainHeightASL` when stationary, a soldier holding a `buildingPos` at a window gets sill fighting automatically once `low_top` allows non-terrain floors.
   - **Lateral window jamb / doorway stepping**: belongs last. `step_lane` rejects off-terrain floors (`addons/main/lib/step.sqf:133`), indoor pathing is fragile (`AGENTS.md`, house-height probe), and mission garrisons routinely lock `PATH` (`addons/main/lib/predicates.sqf:196`).
4. **Launcher from cover (weapon mode, not a place routine).**
   - The place is still a corner or low top; what changes is supporting `secondaryWeapon` (refused by `step.sqf:94`), backblast clearance, and a 6–7 s launch cycle (`docs/plans/corner_routine.md#with-a-launcher`). Defer until two place routines are proven, then add as a capability rather than a duplicate routine.

### What should never be routines

- **Open ground ("pop-up bobbing")**: With no hard cover hiding him when down, cycling prone/crouch wastes aim time and looks mechanical. Leave open fights to suppression and `task_fire`.
- **Soft cover only (bushes, tall grass, hedgerows, smoke)**: `bcombat_fnc_is_hard_occluded` already ignores bushes (`geometry.sqf:294`). Bullets pass through concealment, and a soldier inside a bush can already fire without stepping out of it.
- **Narrow posts, slim trees, or wall jogs under 0.6 m wide**: Already excluded by `bcombat_corner_room = 0.6` (`corner.sqf:67`); seating and peeking around a lamp post exposes him on both flanks and looks absurd.
- **Vaulting / stepping over a low wall**: Measured in `docs/research/body_floor.md` (clears 0.80 m, fails 0.95 m). Crossing an obstacle is a *movement tool* for travel, never a cyclic cover-fighting routine.
- **Live, occupied, or moving vehicles**: A driver can move or turn over the soldier; only static wrecks and empty parked vehicles should qualify by rays.
- **Multi-soldier coordinated routines** (stacking on doors, assigned high-low buddy pairs, bounding teams): Violates the charter (`AGENTS.md`: individual soldier decisions, no squad planner). Good squad geometry must emerge from individual place reservations (`bcombat_cover_blacklist`) and individual choices.
- **Static weapons, turrets, or mounted troops**: Outside the charter (soldiers on foot only).

---

## 5. How a soldier chooses between two routines that both apply

Overlap is real and common: at the **end of a ~1.15 m concrete barrier or stone garden wall**, or beside a **car hood near its bumper**, both `corner` (lean/step around the end) and `low_top` (rise from kneel to stand over the top) apply to the same threat. Worse, a third existing system—the one-shot rise in `addons/main/lib/blind_hold.sqf` (`bcombat_fnc_blind_look`) and `addons/main/lib/initiative.sqf` (`bcombat_fnc_initiative_opening`)—also competes at low walls.

Selection must follow Principle 7 (**compare eligible alternatives together on one scale**), never "first registered routine wins" (unlike `bcombat_fnc_routine_of` in `addons/main/lib/debug.sqf:269`, which only reads the already-active routine for the overlay).

### 1. Discovery in `"ask"` (cost-ordered, frame-budgeted)
- For each threat in the runner's prioritized `_queue`, run every allowed plugin's cheap `hope` sieve (~0.05 ms each).
- Probe every plugin whose `hope` passed, **cheapest `offer` first** (`low_top` ~10–15 rays / ~0.2–0.3 ms before `corner` ~200 rays / ~3.5 ms). Still probe *all* hoping plugins for that threat (spending at most one heavy probe per frame across the whole machine via `bcombat_routine_frame`) so a cheap low top does not hide a much safer kneeling right lean 0.4 m away.
- Store all valid offers found for the hold in `_r get "offers"` (`[[kind, offer, forEnemy], ...]`) and move to `"watch"`.

### 2. One utility comparison in `"watch"` (and `bcombat_blind_offers`)
- `bcombat_fnc_routine_bid` evaluates every offer in `"offers"` on the **same `bcombat_fnc_routine_choice` scale** (the refactored `bcombat_fnc_corner_choice`), using each method's measured `share`, `cells`, sight-retest `due`, and `recover * (1 - out_share)`, **plus one missing term**:
  - **Seating travel cost when not yet seated (`reach > 0.3 m`)**: `corner_bid` currently includes walk time in sight-retest `due` (`corner.sqf:629–632`) and hold time left (`:986`), but charges **zero** score penalty for walking 1.8 m sideways. At 40 m (`due = 0`), a corner lean 1.8 m away (`5 cells`) would always outscore rising right where he stands (`7 cells`), making soldiers shuffle unnecessarily before firing. Adding a grounded seating cost—e.g. `~1.0–1.5 points per metre` of `reach` (on the same scale as `initiative.sqf:277`'s `0.45 * dist` + exposure cost)—makes a soldier **rise in place** when the corner is far, and **step to the corner** when he is already beside the edge or when standing over the top exposes too much torso.
  - **Flanker veto (`routine_opens`)**: Moving to a corner anchor is vetoed if it opens him to another known enemy (`corner.sqf:1204`); a stationary `low_top` (`reach == 0`) opens him to nobody new, so it wins automatically whenever the corner is flanked.
- **Stable tie-break**: Highest score wins; ties prefer smaller `reach` (stay in place), then fewer exposed `cells`, then registration order.
- **Coexistence with `blind_look` and `initiative_opening`**:
  - Under `bcombat_dev_cover`, `bcombat_fnc_routine_blind_offer` pushes the single winning routine offer onto `_s get "options"` in `bcombat_fnc_blind_offer` (`addons/main/lib/blind_hold.sqf:209`).
  - Whenever a low-top offer is eligible for the same enemy, `bcombat_fnc_blind_look` should yield (or be outscored, since `low_top` preserves `(1 - out_share)` of recovery while `blind_look` stays up for 12 s). Letting `blind_look` and `initiative_opening` serve strictly as the **fallback when no routine offers** directly matches the work plan's fallback rule and prevents two systems from fighting over `setUnitPosWeak`.

### 3. Commitment and hysteresis
- Once a routine wins and `bcombat_fnc_routine_go` commits to it, the soldier stays with that `"kind"` across turns—no frame-by-frame flipping.
- If the committed routine invalidates (`covered` fails, `"no line"` for all about-threats, seating fails, or `dry >= 3`), it releases its reservations and stance, drops that offer, and returns to `"watch"` (if another valid offer remains in `"offers"`) or `"ask"`.
- Deterministic variation ("shot at while out over the top → try the corner end next turn") fits naturally onto `"offers"` later, once both routines are proven, by penalising the hit routine's offer for one turn instead of rolling dice.

---

## 6. Risks of the refactor and how to keep behaviour unchanged while doing it

### Main risks

1. **Silent regressions in reviewed mission-compatibility invariants.** `docs/plans/corner_routine.md` documents 32+ fixes from three outside reviews. The most fragile to preserve during extraction are:
   - *Execution order in `tick`*: `judge` must execute *before* `guard` (`corner.sqf:1100–1101`) so a lost permission never holds his weapon for an extra frame.
   - *Strong mission stance shadowing*: `corner_kneel` (`corner.sqf:738–751`) must immediately call `setUnitPosWeak "AUTO"` when Arma ignores the weak request under a strong mission stance, and `unkneel` must leave active suppression's crouch alone (`:760`). Generalising boolean `"stance"` to a stance string (`"Down"`/`"Middle"`/`"Up"`) must keep both checks exact.
   - *`"last"` return home without fire-hold*: Hold fire or a `TARGET` lock while out must set `"last"`, drop `hush` immediately, finish returning home, and end even if the lock lifts before he gets back (`corner.sqf:1087–1090`, `test_corner_handover` H5).
   - *Re-entrancy order in `end` and `task_set`*: `task_self_clear` must remain the *last* line of `routine_end` (`corner.sqf:854`) because it can invoke `task_rejoin` → `owner_release`; and in `task_set` (`task.sqf:262–265`), `task_clear` must stay before `routine_yield`.
   - *Surgical unreservation*: `unreserve` must delete only by `isEqualRef` on the exact position arrays the routine added (`corner.sqf:904`), never the hold's own reservation on the same spot.
2. **Test monkey-patching and internal-state coupling.** Grepping `tools/test_harness/` shows **nine test files** touch corner internals directly: `corner_fixture.sqf`, `test_corner.sqf`, `test_corner_find.sqf`, `test_corner_guard.sqf`, `test_corner_handover.sqf`, `test_corner_moment.sqf`, `test_corner_orders.sqf`, `test_corner_others.sqf`, `test_corner_permission.sqf`, `test_hc_corner.sqf`, and `test_overlay_routines.sqf`. They read `bcombat_corner`, `bcombat_corners`, `bcombat_corner_pfh`, and `bcombat_corner_frame`, and monkey-patch `bcombat_fnc_corner_offer`, `asks`, `go`, `blind_commit`, `enemies`, `weigh`, and `lean_free_now`.
   - **SQF trap**: If `corner.sqf` registers raw code values `{ ... }` into a descriptor HashMap at `XEH_preInit`, later monkey-patches to `bcombat_fnc_corner_*` in tests will be silently ignored! Callbacks in `_spec` must dispatch through function names or `{ _this call bcombat_fnc_... }` wrappers.
3. **Compile order in `addons/main/XEH_preInit.sqf`.** `routine.sqf` depends on `debug.sqf`, `owner.sqf`, `action.sqf`, `cover.sqf`, `utility.sqf`, `movement.sqf`, `lean.sqf`, `step.sqf`, `task.sqf`, `voluntary.sqf`, and `blind_hold.sqf`. It must be inserted right after `blind_hold.sqf` and before `corner.sqf`, `low_top.sqf`, and `maintenance.sqf`.
4. **Shared PFH cost and lost-PFH blast radius.** `corner_judge` costs 65–75 µs per seated soldier per frame and `corner_guard` 0.71 ms per 5 Hz check (`docs/plans/corner_routine.md`). Doubling the number of seated soldiers in a 48-man fight doubles PFH load unless `bounds` (5 Hz), `guard` (5 Hz), `covered` (1 Hz), and the global 1-soldier-per-frame raycast token (`bcombat_routine_frame`) stay strict. Also, sharing one PFH across all routines makes the open lost-PFH hazard (`docs/plans/corner_routine.md#after-a-third-outside-review`) affect every routine—so add a heartbeat timestamp checked by `task_routine` during the extraction.
5. **Action-record reader compatibility.** `addons/main/lib/action.sqf:49–50` lists `"corner seat"` and `"corner turn"`, and `tools/action_records.py` (not read in full) validates line kinds against the mod's table. Renaming corner's action triggers during refactoring would break funnel scripts.

### How to keep behaviour unchanged during the refactor

1. **Strict two-PR split** (per `AGENTS.md` workflow rule 3):
   - **PR 1 (Pure mechanical refactor):** Create `addons/main/lib/routine.sqf`, reduce `addons/main/lib/corner.sqf` to a plugin, update the 11 external call sites, and update tests only for renamed record/runner identifiers (`bcombat_corner` → `bcombat_routine`, `bcombat_corners` → `bcombat_routines_active`) while keeping every assertion, constant, weight, guard, owner-log string (`"corner"`), overlay name (`"corner"`), and action-record name (`"corner seat"`, `"corner turn"`) identical. Do **not** leave dead compatibility aliases in `addons/main/` (`addons/main/AGENTS.md`).
   - **PR 2 (Behavioural feature):** Add `addons/main/lib/low_top.sqf`, its `action.sqf` table rows, multi-routine bidding with seating cost, and new tests/benchmarks.
2. **Verification gates on PR 1 before starting PR 2:**
   - Tier 1 (`hemtt check`, `hemtt build --no-bin`), Tier 2 (`self-test`), Tier 3 (`--hc -j auto` with zero RPT warnings/errors, plus 10× repeats of all corner/step/overlay/HC tests).
   - Paired `ab` parity check on `bench_corner` and broken ground (both with dev switches off and with `bcombat_dev_body=true` on both sides) confirming matching offer/seat/turn/round counts and zero frame-time regression.

---

## 7. Tests and what the developer overlay should show

### Tests (all plain behavioural names; zero roadmap codes)

1. **Routine-engine contract (`test_routine_engine.sqf`):**
   - Registration, single PFH startup and teardown (`bcombat_routines_active isEqualTo []` and `bcombat_routine_pfh == -1` after release), and global 1-soldier-per-frame raycast throttling shared across plugins.
   - Multi-routine selection: at the end of a ~1.15 m barrier where both `corner` and `low_top` apply, verify (a) `low_top` wins when stationary and the corner is ~1.8 m away or flanked by a second enemy; (b) `corner` wins when already beside the edge and lower-exposure; (c) turning `bcombat_allow_driven_movement = false` excludes `corner` while `low_top` still runs; (d) invalidating the committed routine falls back cleanly to the remaining offer.
   - Lost-PFH watchdog: remove `bcombat_routine_pfh` mid-turn and verify `task_routine` cleanly ends the record and restores stance within its bound.
2. **Low-top recognition (`test_low_top_find.sqf`):**
   - Pure ray recognition across shapes: ~0.8 m sandbags (`Down → Middle`, `reach == 0`), ~1.15 m barrier (`Middle → Up`, `reach == 0`), tall wall (refused: no line over top), open ground / kerb < 0.4 m (refused: not covered), bush (refused: soft cover), wire fence (refused: not covered on `FIRE` LOD), empty parked car (refused for `Down` due to undercarriage clearance, accepted for `Middle → Up` over hood), live occupied/moving vehicle (refused: live vehicle), overhead roof blocking stand eye (refused), obstacle behind heels blocking prone room (refused), building balcony/window sill off terrain (accepted without step), and fallback 1-step seating when stopped too close or too far (accepted with Driven Movement on, refused when off).
3. **Low-top behaviour, guards, and `"stay"` interaction (`test_low_top.sqf`):**
   - Full pop-up cycle in both bands (`Down → Middle → Down` and `Middle → Up → Middle`): hits enemy, wall shots near zero while rising/hidden/dropping, hold cap respected, stance restored on release.
   - Cooperation with `"stay"` ducking: incoming fire lays the soldier prone behind a 0.8 m wall; once native suppression falls below 0.25 he rises, fires a burst, and drops back prone; a hit or `getSuppression > 0.5` drops him back immediately.
   - Prone fire-hold guard: while prone behind a 0.8 m wall, an enemy straight ahead (blocked at 0.38 m even though 1.1 m is open!) keeps fire held; an elevated or flanking enemy with a line to 0.38 m unlocks fire within 0.25 s.
   - Works with `bcombat_allow_driven_movement = false` and with wounded legs (`hitLegs = 0.7`) when `reach == 0`.
   - Mission locks and orders: strong `setUnitPos "DOWN"` (never rises), strong `setUnitPos "MIDDLE"` (never lies prone), `COVER`/`FIREWEAPON`/`TARGET`/`PATH` locks, `doMove`/`moveTo`, hold fire (`GREEN`), captive, grenade evasion, RED `ATTACK` pulse, preemption by `task_move_to_cover` and `task_throw`.
4. **Locality (`test_hc_routine.sqf`, extending `test_hc_corner.sqf`):**
   - Handover to HC and back during `low_top` `"hold"` (prone), `"out"` (rising), and `"fire"`, verifying zero stranded `bcombat_stance_restore`, zero fire-hold leak, and full cleanup on both machines.
5. **Benchmarks and watch mission:**
   - Add `bench_low_top.sqf` (mirroring `bench_corner.sqf`'s structure) with scenes for low sandbags (60 m and 120 m), medium barrier, empty parked car, RED mode, and a barrier-end where both routines apply; log `shots`, `wallShots`, `hits`, `taken`, `shown`, `hidden`, `tShot`, `tHit`, and `proneBlindShare`.
   - Run the 200 m ambush and 24 against 24 panel (including an Altis town scene) to verify that the low top reduces prone-blind time and recovers ambush kills without increasing deaths.
   - Extend `docs/research/probes/step_and_corner/StepAndCorner.VR` with low-wall, medium-barrier, car, and barrier-end scenes so the maintainer can judge rise/drop animation quality and prone leg placement on screen.

### What the developer overlay should show (`addons/main/lib/debug.sqf`)

`bcombat_fnc_debug_draw_routine` (`addons/main/lib/debug.sqf:513–526`) already draws `[name, step, places]` in violet over the unit and joins each place with a box and line. Four focused improvements make multi-routine playtesting readable without breaking the existing sample format:

1. **Method, stance pair, and fire-hold state inside `_step`** (zero network schema change):
   - Corner: `CORNER: hold (R, hush)`, `CORNER: out (lean R)`, `CORNER: fire (step L)`, `CORNER: hold (R, open)` (when a second enemy unlocked fire).
   - Low top: `LOW TOP: hold (Down->Mid, hush)`, `LOW TOP: out (Mid)`, `LOW TOP: fire (Up)`.
   - When waiting on Arma's 50 m sight clock, append `retest 4s` so a human watcher can tell an intentional sight-retest wait from a stall.
2. **Show the measured cover lip for Low Top, not a buried foot box.** Because a stationary low top sits on its own anchor (`distance <= 0.6 m`), `debug_draw_routine:523` would draw no line at all and hide the box in the grass. Have `low_top`'s `overlayPlaces` return the ray-measured crest `[lipAGL, format ["top %1m", height]]` (adjusting `debug_draw_routine` so it does not blindly shift non-ground markers upward by `+0.2 m`, or subtracting it), plus `[anchorAGL, "seat"]` only when seated by a step. That immediately shows which wall face or car hood the soldier is fighting over.
3. **Show rival competition when both apply.** While in `"watch"` (or when `bcombat_debug_show_text` is enabled), include the competing offer in `_step`, e.g. `LOW TOP: hold (beat corner)` or `CORNER: watch (14.2 vs low_top 12.1)`, so the maintainer can tune the seating cost and exposure trade-off by eye.
4. **Show refusal reasons in verbose mode (`bcombat_debug_show_text`).** Today `corner.sqf:1601` returns `[]` during `"ask"`, leaving failed holds silent on screen. In verbose overlay mode only, report `["no routine", _r get "why", []]` for a few seconds after a failed sweep (e.g. `NO ROUTINE: soft cover` or `NO ROUTINE: no line over top`) so rarity on real Altis towns is diagnosable live in-game.
