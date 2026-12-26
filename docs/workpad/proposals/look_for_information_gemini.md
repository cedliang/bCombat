# The look for information from a place with a routine: Gemini's design

**Unreviewed proposal.** Written by Gemini (neon, xhigh) on 26 December 2026, reading `master` at `bcd22aca` without running anything. Nobody has checked it against the code or a run. Treat every statement as a claim to be tested, and its file and line numbers as of that commit. Filed for the builder who takes the work up. [Index](README.md)

**The question put to it:** A look taken by a soldier's own initiative from a corner, with low suppression and no view: when it is offered, what it is worth and costs, how it is carried out, how it avoids becoming a bob on a timer, what the squad gains.

---

## Summary for the coordinator

Build the information look as a **mode of a routine's own turn** (starting in `addons/main/lib/corner.sqf`, behind a small routine offer/execute interface so the low-top routine plugs in later), **chosen inside the common comparison** (`addons/main/lib/voluntary.sqf` and `addons/main/lib/blind_hold.sqf`) alongside staying, recovering, firing turns, and leaving cover. Do not build it on `bcombat_fnc_task_fire` (which lacks anchor return and corner stepping, and where `doWatch` at a position degrades spotting at 150 m). Feed it from a small machine-local per-group memory table (`bcombat_squad_memory`) that dates confirmed squad sightings up to 150 s even if the spotter dies, separates views from heard shots, and records active or recent empty looks so squadmates do not duplicate them. Carry the look out by a lean when range is under 50 m or Arma's tracked sight-retest clock is near due, and by a step only when its extra displacement pulls the retest inside a brief 2–3.5 s window; if he spots an enemy, promote the turn seamlessly to a combat burst without issuing `doTarget` or `doWatch`.

**Three things most likely to go wrong:**

1. **Starvation in ordinary fights.** Ordinary cover holds end as `"threat lost"` at 10 s and cap at 30 s, and only 11% of Altis hold starts have an edge showing a known place (`docs/research/holds_and_places.md`). Without deferring `"threat lost"` once into the common comparison (and later adding exposure-aware cover choice and the low-top routine), the look will fire too rarely to change urban fights.
2. **Peeking blind beyond 50 m.** Arma's 20 s sight retest keeps resetting while a soldier sits hidden (`docs/research/sight_retest.md`). Emerging briefly at an untracked phase exposes him—and a step gives a watching enemy 7.5 s of retest credit—while he sees nothing.
3. **Timer-like bobbing or squad-wide synchronized peeking.** Because Arma never ages `targetKnowledge` error or marks an empty check, any design without squad-level empty-look decay and active-look exclusion will cycle on stale memories.

---

## 1. What exists: the look on a squad mate's sighting, its funnel, and what stops most looks

### As built

Two distinct mechanisms currently act for a blind cover holder behind dev switches:

- **The vertical look on a squad mate's sighting** (`addons/main/lib/blind_hold.sqf`, gated by `bcombat_dev_cover`). On each maintenance pass (`bcombat_fnc_maintenance_tick` -> `bcombat_fnc_try_combat_actions`, `addons/main/lib/maintenance.sqf`), a cover holder who is not seated at a corner enters `bcombat_fnc_initiative_try` (`addons/main/lib/voluntary.sqf`). `bcombat_fnc_blind_situation` identifies a blind holder (under `bcombat_fnc_cover_owns_stop` and `bcombat_fnc_cover_at_hold`, no shot in `bcombat_blind_pause` = 2 s, no own sight <= 1 s with open `checkVisibility`) and collects up to 8 known enemies from `targetsQuery` whose living local squadmates (`bcombat_fnc_squad_eyes`) hold a sight time under `bcombat_initiative_memory_seconds` (30 s). `bcombat_fnc_blind_look` filters those enemies for a living squadmate's *confirmed view* (`bcombat_fnc_squad_view_age`: open line now, or mod stamp `bcombat_position_sight`/`bcombat_last_sight`), lowers the perceived point by `bcombat_blind_kneel_drop` (0.45 m) to kneeling eye height, and asks `bcombat_fnc_cover_rises` (`addons/main/lib/cover.sqf`) for a higher stance (or native lean if `bcombat_allow_lean` is on and age <= 2 s, `addons/main/lib/lean.sqf`). `bcombat_fnc_blind_offer` compares `"look"` against `"stay"`, `"recover"`, `"resume"`, `"continue"`, and any module hook in `bcombat_blind_offers`. If `"look"` wins, `bcombat_fnc_blind_look_commit` calls `bcombat_fnc_opening_commit` (`addons/main/lib/initiative.sqf`), launching `bcombat_fnc_task_fire` (`addons/main/lib/task.sqf`) at initiative priority with `engageUntil = time + 12` (`bcombat_blind_look_seconds`). Inside `bcombat_fnc_task_fire`, `bcombat_fnc_task_fire_update_peek` validates `bcombat_fnc_opening_probe` (allowing up to 8 m drift) and raises him via `bcombat_fnc_task_fire_raise` (`setUnitPosWeak`), stamping `bcombat_fnc_cover_note_look` (`addons/main/lib/owner.sqf`). Once `bcombat_fnc_peek_reached` (`addons/main/lib/suppression.sqf`), `bcombat_fnc_opening_view` (`addons/main/lib/task.sqf`) requires an open line to the remembered place, visibility to the enemy within 8 m of it, and—since 26 December—`bcombat_fnc_blind_sighted` (own `targetKnowledge select 2` within 1 s) before `bcombat_fnc_task_fire_engage` issues `glanceAt`/`doWatch`/`doTarget` and extends the window by `bcombat_blind_fire_seconds` (6 s). Separately, `bcombat_fnc_squad_contact` in `bcombat_fnc_cover_exit_reason` (`addons/main/lib/task.sqf`) prevents `"threat lost"` at 10 s while a living squadmate has contact (including heard shots) under 10 s.
- **The corner routine against squad-known enemies** (`addons/main/lib/corner.sqf`, gated by `bcombat_dev_body` + `bcombat_allow_driven_movement`, and extended by `bcombat_dev_cover`). `bcombat_fnc_corner_consider` starts at `bcombat_fnc_cover_hold_begin` (`addons/main/lib/owner.sqf`). `bcombat_fnc_corner_asks` searches for a corner within `bcombat_corner_catchment` (2.2 m) first against his current enemy, then up to 8 known enemies with a squad view < 30 s (heard-only `"reported"` enemies are off via `bcombat_corner_ask_reported = false`). While unseated (`"watch"`), `bcombat_fnc_corner_blind_offer` registers `"corner"` in `bcombat_blind_offers` using `bcombat_fnc_corner_bid`. Once seated (`"hold"`), however, `bcombat_fnc_try_combat_actions` skips `bcombat_fnc_initiative_try`, and `bcombat_fnc_corner_tick_hold` runs its own private loop (`bcombat_fnc_corner_choice`), ending the routine after 3 dry turns (`"nobody found"`).

### Recorded funnel

- **Vertical look on a report, 20-pair panel before the own-sight rule** (`docs/plans/blind_hold_return.md`, 24v24 fights on broken ground / VR village / Altis village): **3.3 / 1.4 / 1.5** chosen per fight -> **3.3 / 1.4 / 1.4** raised (median 0.0 s) -> **2.9 / 1.3 / 1.1** reached pose (0.5–0.6 s) -> **1.9 / 0.9 / 0.2** had line to enemy (0.6–0.9 s) -> **1.0 / 0.5 / 0.2** fired (ended at 2.9 / 2.3 / 1.2 s). In the third screen's 3,183 blind comparisons, 1,759 had no visible place from his spot, 643 were refused by pressure, only 60 had a look on offer, and 33 of 59 offered were chosen (mostly losing to `"recover"`).
- **Vertical look on a report, 48 pairs *with* the own-sight rule and both dev switches** (`docs/plans/corner_routine.md#a-look-on-a-squad-mates-report`; `tools/voluntary_looks.py` not read): **83 looks in 48 fights** (~1.7/fight; 100% beyond 50 m, median 197 m, nearest 89 m) -> **22%** ended in a target order (down from 39% without the own-sight rule) -> **13%** fired (down from 19%; 0.34 rounds/look vs 0.73; median 2.5 s from pose to first round vs 1.5 s). **14 of 83** had a clear line and never got an engine sighting; **29 of 46** ended without sighting within 1–2 s because the reported place could not be seen or shot at from where he stood.
- **Corner routine with squad-known enemies** (`docs/plans/corner_known_enemies.md`, 48 coin-toss fights): 11,871 sweeps -> 4,915 with a ray look -> 1,989 corners found (41/fight) -> 544 seats (in the coin arm; ~20–22/fight in full fights, `docs/plans/corner_routine.md`) -> 359 first turns -> 304 got out -> 143 fired (~47% of those who got out; 226 of 553 turns brought no round after 3.5+ s out).

### What stops most looks

1. **Cover height blocks vertical rises.** 82% of hold starts in the Altis village (and 56–61% on VR) hide a standing soldier (`docs/research/holds_and_places.md`), so a vertical rise offers nothing.
2. **Far-ground screening on real maps.** In the Altis village 56% of kneeling holds have a cover end within 2.5 m, yet 84% of covers are further screened by another house or wall, leaving only 11% with an edge showing the enemy's place (`docs/research/holds_and_places.md`).
3. **Suppression and recent-activity gates.** In the blind-hold trace (`docs/plans/blind_hold_return.md`), pressure refused 28% (broken ground) and 18% (VR village) of geometrically open rises; recent shots and incoming rounds refused another 30–39% before being relaxed to 2 s. For corners (`docs/plans/corner_routine.md`), seats were refused for "no turn worth it" (2,908), "not permitted" (1,001, largely another target before squad-known corners), fired lately (581), no longer covered (349), suppressed (336), and in view of another (264).
4. **The 10 s / 30 s memory cutoff and single-look rule.** `bcombat_fnc_cover_exit_reason` ends ordinary holds after 10 s without squad contact; `bcombat_fnc_blind_look` and `bcombat_fnc_corner_threats` discard all knowledge at 30 s; and `looks` in `bcombat_owner` forbids looking again until a squadmate gets a *newer* sighting—impossible once the whole squad goes blind.
5. **Arma's 20 s sight retest beyond 50 m.** Every look on a report occurred beyond 50 m (`docs/plans/corner_routine.md`), where a vertical rise (0.45 m -> 4.5 s credit) or lean (0.25–0.30 m -> 2.5–3 s credit) rarely forces an immediate test (`docs/research/sight_retest.md`).
6. **Hold exclusions.** Leaderless holds (`bcombat_fnc_cover_locked`) and `"squad stopped"` retained holds (`bcombat_fnc_raise_in_cover_free`, `addons/main/lib/predicates.sqf`) are currently barred.

---

## 2. When the look is offered, to whom, and what it is compared with

### To whom it is offered

Any local AI-led soldier in `COMBAT` and detail range, passing mission ownership (Heading 8), who:

1. **Holds cover under bCombat's `"move"` claim** (`bcombat_fnc_cover_owns_stop` and `bcombat_fnc_cover_at_hold`), **including** a hold retained as `"squad stopped"` (when quiet and otherwise permitted; `bcombat_fnc_raise_in_cover_free` currently excludes `"squad stopped"`, which blocks looks in the exact urban stalemate where the whole squad is in cover). Leaderless holds remain excluded until the separate leaderless-corner change opens them.
2. **Has a recognised routine place**—today a corner (`bcombat_corner` in `"watch"` or `"hold"`), and by design any future routine (low top, later window/opening) via a shared routine interface:
   - `offer(unit, point)` -> anchor, out-point, available methods (`lean`, `step`, later `rise`), exposure cells, emergence profile, and walk distance.
   - `bid_info(unit, candidate)` -> pure score breakdown with no commands, claims, or cooldowns.
   - `run_look(unit, candidate, method, duration)` -> executes through the routine's task (`bcombat_fnc_task_corner`, later generalised).
3. **Is currently blind** (no own sighting <= 1 s with open `checkVisibility`, no shot fired in the last 3 s, not currently firing or suppressing) **and has low suppression** (Heading 4).
4. **Holds at least one stale or unverified memory** (age 10 s to 150 s, or a squad sighting/heard-shot place with no living squadmate currently seeing that enemy within 10 s) that the routine can open onto.

### When it is offered — and a disagreement with the work plan

`docs/workpad/workplan.md` ("The next round, proposed 26 December") presents the information look over a 2–3 minute memory as the nearest win, ahead of exposure-aware cover choice and low-top routines. Two facts in the code limit that unless addressed directly:

- **Hold lifetimes are shorter than the memory.** Ordinary reactive holds expire at 10 s (`bcombat_cover_threat_lost_age`) and cap at 30 s (`bcombat_cover_hold_max_anchor`, or 15 s with a prior move; `addons/main/lib/task.sqf`). Only halt holds live 120–300 s (`bcombat_halt_hold_max`, `addons/main/lib/halt.sqf`, where `bcombat_halt_threat_memory` still cuts off at 60 s). In a moving urban fight, a soldier will almost never still be holding cover when a memory is 40–150 s old. Yet Screen 1 of `docs/plans/blind_hold_return.md` already proved that extending `"threat lost"` unconditionally makes soldiers sit blind longer for nothing.
- **Seated corner holders leave the common comparison.** `bcombat_fnc_try_combat_actions` (`addons/main/lib/maintenance.sqf`) skips `bcombat_fnc_initiative_try` whenever `bcombat_fnc_corner_seated` is true, leaving `bcombat_fnc_corner_tick_hold` (`addons/main/lib/corner.sqf`) to compare only `"step"`/`"lean"` against `"wait"` and then quit permanently at `dry >= 3`.

**Design:** Offer `"info look"` inside `bcombat_fnc_initiative_try` (`addons/main/lib/voluntary.sqf`) via `bcombat_blind_offers` at two moments:

1. **On every blind maintenance sweep** (every ~3 s) **and when woken by the routine**—for both `"watch"` (unseated near a corner) and `"hold"` (already seated at a corner whenever the corner has no fresh < 10 s squad view, or after a dry turn). Remove the `corner_seated` block on `initiative_try` for blind seated holders while keeping fast sub-second combat turns in `corner_tick_hold` when a fresh view exists.
2. **At `"threat lost"` in `bcombat_fnc_task_rejoin`** (`addons/main/lib/task.sqf`): extend the existing `_defer` hook (currently limited to waypointless positioning episodes) so that when a quiet hold would end as `"threat lost"`—and has **not** hit `_maxHold`, `"order resumed"`, `"squad moving"`, `"leader moved off"`, or `"anchor too far"`—a soldier with a recognised routine place and an eligible stale memory defers release for one synchronous `bcombat_fnc_initiative_try` call. If `"info look"` wins, he takes the look; if it loses or sees nobody, he releases cleanly on the next check. No hold ever outlives its hard cap.

### What it is compared with in the common comparison

Inside `bcombat_fnc_initiative_try` (`addons/main/lib/voluntary.sqf`) and `bcombat_fnc_blind_offer` (`addons/main/lib/blind_hold.sqf`), on the existing utility scale (`bcombat_cover_fight_engage_bonus = 15`, `addons/main/lib/cover.sqf`):

| Option | Existing source | Score range in stale-memory blind hold | Role against `info_look` |
| --- | --- | --- | --- |
| `continue` / `stay` | `voluntary.sqf`, `blind_hold.sqf` | `<= 0` once squad contact > 30 s or blind > ~15 s | Baseline for doing nothing |
| `recover` | `voluntary.sqf` | `level * (0.4 - 0.2 * bold)` (0 at calm; 6–9 at level 20–30) | Keeps suppressed soldiers down |
| `corner` (combat turn) | `corner.sqf` (`corner_blind_offer`) | ~6–11 when fresh squad view (< 30 s) | Always preferred over `info_look` when fresh sight exists |
| `look` (vertical rise) | `blind_hold.sqf` (`blind_look`) | ~0–12 when low cover and fresh squad view (< 30 s) | Competes directly on low cover |
| **`info_look`** | **New, via `bcombat_blind_offers`** | **Up to ~7–9 when calm, clear lane, retest due, unchecked; drops to `< 0` when stale/suppressed/checked** | **Wins when calm, halted/near leader, and memory is worth checking** |
| `resume` | `blind_hold.sqf` (`blind_may_leave`) | `4 + clamp(leaderGap, 0, 7)` (plus blind seconds if no look ready) | Pulls him back once leader moves off (`gap >= 5` -> `resume >= 9`) or after an empty look |
| `position` | `position.sqf` (`position_compare`) | Varies by cover quality and exposure | Competes directly when a better fighting spot is reachable |

**Calibration boundaries:**
- Calm (`level = 0`), leader halted (`gap = 0`, `resume = 4`), corner opens onto a 30 s visual memory, unchecked, lean free, retest due -> `info_look` (~7.5) beats `resume` (4) and `stay` (0).
- Same setup, leader 6 m ahead (`resume = 10`) -> `resume` wins (formation > initiative).
- Same setup, halted, `level = 25`, `bold = 0.5` (`recover = 7.5`) -> `recover` beats `info_look` (suppressed score ~3).
- Fresh < 10 s squad view -> combat `corner` turn (~10) beats `info_look` (~7.5).

---

## 3. What it is worth

Factor the expected information gain transparently on the common scale, using perceived knowledge only:

`Worth_info = V_max * P_there * P_geom * P_detect * F_novelty`

- **Base value (`V_max = 11`):** About three quarters of `bcombat_cover_fight_engage_bonus` (15). Regaining sight is worth less than an immediate shot on a live target, but worth more than low-gap `resume` (4) because a sighting immediately updates the entire squad and can turn straight into a burst.
- **Chance the enemy is still near the remembered place (`P_there`):**
  - **Disagreement with the work plan on "no new store":** `docs/workpad/workplan.md` says Arma's 360 s knowledge means "the memory needs no new store, only a use of what he knows that weighs its age." `docs/research/holds_and_places.md` and `docs/plans/blind_hold_return.md` show why Arma's native store cannot supply that age alone: (1) `targetKnowledge` position and error (`0.02`) never age for 360 s even after the enemy walks 20 m; (2) squadmates receive no `lastSeen` from reports; (3) `targetsQuery` keeps a *dead* squadmate's timestamp, so when the spotter dies no living member holds a date; (4) heard shots within ~50 m overwrite `lastSeen` without sight; and (5) Arma has no record of a negative look. A small machine-local per-group memory record (`bcombat_squad_memory`, Heading 7) is therefore required, and `bcombat_fnc_anchor_from_knowledge` (`addons/main/lib/geometry.sqf`, currently refusing `_age > 60`) must accept dated squad memories up to the 150 s horizon.
  - **Source weight (`w_source`):** `1.0` for a confirmed visual sighting (own or squadmate's `checkVisibility > 0.5`, as `bcombat_fnc_position_observe` records), `0.55` for a heard-only contact that still passes precision (`error <= 2 max (0.2 * range)`). In `docs/plans/corner_known_enemies.md`, corners against heard-only `"reported"` contacts showed no proven gain (0.22 -> 0.32 hits dealt, 0.37 -> 0.42 taken), so heard-only memories stay heavily discounted and expire at 30 s.
  - **Age decay (`P_age`):** Smooth rational decay over `age` up to a hard 150 s cutoff: `P_age = 1 / (1 + age / T_half)`, with `T_half = 55 s` for visual memories (`0.79` at 15 s, `0.65` at 30 s, `0.48` at 60 s, `0.31` at 120 s, `0.27` at 150 s) and `25 s` for heard-only. If the squad recorded two confirmed sightings >= 10 s apart within 4 m (a stationary defender in a house or behind a wall), extend `T_half` to `90 s`.
  - **Precision factor:** `clamp(1 - error / (4 max (0.25 * range)), 0.3, 1.0)`.
  - **Empty-look Bayesian discount:** Multiply by `0.45 ^ emptyLooks`, where `emptyLooks` counts prior valid looks by this squad since the last sighting/heard update (Heading 6).
- **Whether the outer place shows the remembered area (`P_geom`):**
  - Hard gate: `bcombat_fnc_corner_line_open` (or routine equivalent) from `out` to the remembered point at kneeling height (remembered Z minus `bcombat_blind_kneel_drop` = 0.45 m, because `docs/plans/blind_hold_return.md` found that checking the 1.5 m clamp alone misses kneeling enemies 10–25% of the time).
  - Because a stale enemy may have shifted sideways, cast a 3-ray visibility fan from `out` using `terrainIntersectASL` + `lineIntersects` (benchmarked at 0.05 ms for 16 rays in `docs/plans/corner_known_enemies.md`, so ~0.01 ms here): center ray plus two flank rays offset perpendicular to the bearing by `clamp(2 + 0.08 * age, 2, 8)` m. Score `P_geom = 0.6 + 0.2 * clearFlanks` (`0.6`, `0.8`, or `1.0`). A wide street lane scores higher than a narrow keyhole onto a 90 s old pixel.
  - **Multiple remembered places in one glance:** If a second unchecked remembered enemy lies within 60° of the same bearing and its center ray is also clear from `out`, add `0.35 *` its `P_there * P_geom` (capped so total `P_there * P_geom <= 1.25`).
- **Chance Arma's sight test fires during the look (`P_detect`):**
  - If range `< 50 m`: `P_detect = 1.0` (immediate test, `docs/research/sight_retest.md`).
  - If range `>= 50 m`: compute `_due` = seconds out until the next sight test for the chosen method (`bcombat_fnc_corner_due`, `addons/main/lib/corner.sqf`).
    - If `_due <= 2.5 s` (within the brief hold window): `P_detect = 1.0` (or `0.85` if `testAt` is inferred from a report he never saw himself).
    - If `_due > 2.5 s`: Arma will only detect a moving or firing enemy (`docs/research/sight_retest.md`), so `P_detect = 0.30` (steeper than `bcombat_corner_blind_share = 0.6` in `corner.sqf`, because stale memories are usually quiet enemies).
- **Squad recency (`F_novelty`):**
  - `0` if a living squadmate currently has a fresh view (`squad_view_age < 10 s`—that is a combat turn, not an info look).
  - `0` if a living squadmate is currently out looking at this enemy or within 10 m / 15° of its remembered place (`looking` active in `bcombat_squad_memory`).
  - `0` during a 15 s refractory window after `lastEmptyAt` by any squadmate on the same unrenewed place, then ramping linearly to `1.0` over the next 15 s (with `0.45 ^ emptyLooks` still applied).

---

## 4. What it costs

Subtract explicit exposure, third-party viewer, seating, and suppression costs from `Worth_info`:

`Score(info_look) = Worth_info - C_method - C_viewers - C_walk - C_supp`

- **Method exposure (`C_method`):** Grounded in `docs/research/step_and_corner.md` and `bcombat_corner_worth` (`addons/main/lib/corner.sqf`): kneeling lean exposes **5 cells (R) / 7 cells (L)** for ~0.6 s out + ~0.8 s back; kneeling step exposes **10 cells** for ~1.4–1.6 s out + ~1.1 s back and drew twice the hits/min (26.2 vs 12.3 at 40 m).
  - Price by `C_method = 1.2 + 0.16 * cells * (t_exposed / 2.5)`, where `t_exposed` is estimated open-transit time (`0.4 s` lean, `1.1 s` step) plus planned hold duration (`1.5 s` under 50 m, else `clamp(_due + 1.0, 2.0, 3.5)`). At a 2.0 s hold, lean R costs ~2.0, lean L ~2.3, step ~3.2.
- **Who is known to have him in view (`C_viewers`):**
  - **At the anchor (hard veto):** Keep `bcombat_fnc_corner_opens` (`addons/main/lib/corner.sqf`) when unseated: if moving to the anchor exposes him to *any* other known enemy or vehicle (via `bcombat_fnc_corner_viewers`) who cannot see him where he sits, refuse (`"in view of another"`). `docs/plans/corner_routine.md#why-the-aimed-run-lost` showed hiding at an edge open to other enemies nearly tripled hits taken (0.58 -> 1.67 per 100 s). If `_r get "open"` is already true where he sits, refuse—he is not hidden.
  - **At the `out` position (priced and vetoed when hot):** In `docs/plans/corner_known_enemies.md`, coming out into view of a further enemy did not hurt *combat* turns because the soldier traded fire immediately. For an *information* look without a live target in hand, stepping into an active enemy's line of fire is much riskier. Ask `bcombat_fnc_corner_viewers` at `_offer get "out"` (excluding enemies inside his checked look sector):
    - Hard veto if an unplaced incoming fire bearing (`bcombat_fnc_get_fire_bearing`, `addons/main/lib/geometry.sqf`, 10 s lifetime) is uncovered at `out`.
    - Hard veto if an enemy who fired at him within 10 s has a line to `out`.
    - Add `+3.5` per other freshly known infantry viewer (squad contact < 15 s), `+6.0` per known armed/armoured vehicle with a line to `out`, and `+1.5 * P_age` per stale remembered viewer outside his forward look arc.
- **Seating walk (`C_walk`):** If currently in `"watch"` (not yet seated at the anchor), add `0.6 * walkDist` (up to `1.3` at `bcombat_corner_catchment = 2.2 m`), reflecting both transit time and the chance a walk along the wall resets Arma's hidden sight-retest clock.
- **Suppression (`C_supp`) and a scoring fix in `corner_blind_offer`:**
  - **Hard gates (tighter than combat turns):** Refuse an information look when `getSuppression _unit > 0.15` (combat turn uses `0.25`, `bcombat_corner_suppressed`), OR `bcombat_suppression_level > 20 + 20 * bold` (combat/blind look uses `30 + 30 * bold`), OR `time - bcombat_suppression_time < 3 + 2 * (1 - bold)` (quiet since close rounds), OR `time - bcombat_last_hit < 8`.
  - **Scoring bug to avoid:** `bcombat_fnc_corner_choice` (`addons/main/lib/corner.sqf`) adds `+ _recover * (1 - bcombat_corner_out_share)` to a turn so it compares fairly against `"wait"` (`2 + _recover`). When `bcombat_fnc_corner_blind_offer` puts that raw score into `voluntary.sqf`, `"corner"` carries `+0.55 * _recover` while `"resume"` carries `0`—meaning higher suppression unintentionally *helps* `"corner"` beat `"resume"`. For `info_look` (and when refactoring `corner_blind_offer`), **do not** add partial recovery credit; instead let `"recover"` carry full `_recover` in `voluntary.sqf`, and apply `-0.15 * level * (1 - 0.5 * bold)` directly to `info_look` so suppression reduces willingness against *both* `"recover"` and `"resume"`.

---

## 5. How it is carried out

### Execution path: routine task, not `task_fire`

Run the information look through `bcombat_fnc_task_corner` (`addons/main/lib/corner.sqf`, using `addons/main/lib/step.sqf`), adding a `"mode"` field (`"fire"` vs `"info"`) to the corner record. Do **not** route it through `bcombat_fnc_task_fire`:

1. `corner.sqf` and `step.sqf` already seat him at the anchor, turn him via `setVectorDir` at <= 300°/s (at rest) and <= 170°/s (in stride), lean via `playMoveNow` with blocked-lean detection (`< 0.1 m` feet shift), step to `out`, return to the exact anchor (eliminating the 0.17–0.22 m lean drift, `addons/main/lib/lean.sqf`), guard fire via `setWeaponReloadingTime` only while hidden, pulse `ATTACK` in RED, and check all locks/bounds every frame in `bcombat_fnc_corner_judge`.
2. **No `doWatch` at a position and no premature `doTarget`.** In `docs/research/probes/report_target/README.md`, `doWatch` at a believed position was the slowest method at 150 m and failed to spot in 7 of 72 lanes (including 4 of 6 walking targets at 150 m, 80°). Turning the body via `step.sqf`'s `setVectorDir` to `anchor getDir point` faces the soldier at the remembered place with zero watch residue across locality transfers (`docs/plans/locality_audit.md`, cited in `AGENTS.md`).
3. **Weapon free once out, seamless promotion on sight.** While hidden or in transit, `bcombat_fnc_corner_guard` holds his fire unless a known enemy/vehicle sees him. The moment he reaches `"out"` (settled lean or step arrival), `bcombat_fnc_corner_hush` turns off. If his own `targetKnowledge select 2` updates (`>= outAt`) for *any* hostile with open `checkVisibility`, or he fires a round, `"mode"` promotes from `"info"` to `"fire"`: he receives the normal combat window (`bcombat_corner_window = 5 s` / `bcombat_corner_burst = 4` rounds) and returns to the anchor afterwards.

### Lean vs step, and Arma's sight test beyond 50 m

Engine facts recorded in `docs/research/sight_retest.md` (Arma 2.22.154089, dedicated server, 60 fps): beyond 50 m, Arma retests sight when `(time - testAt) + 10 * (soldier_disp + enemy_disp) >= 20`, measured at feet XY and `aimPos` Z. Within 50 m it tests at once. An enemy who fires or walks 2 m is seen at once (1 m after 0.6 s). Nothing a script issues (`reveal`, `doTarget`, `doWatch`, toggling `CHECKVISIBLE`/`TARGET`) forces the test.

**Disagreement with the work plan's framing:** `docs/workpad/workplan.md` says *"A step out counts toward a new test and a lean hardly does. To be probed: whether a look by a step sees sooner than one by a lean."* That omits two critical effects already visible in `docs/research/sight_retest.md` and `addons/main/lib/corner.sqf`:

- **The hidden 20 s cycle keeps ticking behind cover.** Sitting behind a wall for 60 s does *not* make `time - testAt = 60`; Arma retested every 20.1–20.3 s at rest while he was hidden. Furthermore, walking 1–2 m along the wall to seat at the anchor can push the counter past 20 *behind cover*, resetting `testAt` to 0 just before emergence (which `bcombat_fnc_corner_due` already models via `bcombat_corner_emerge`).
- **A step helps in a specific phase window and cuts both ways.** A kneeling lean moves `aimPos` 0.25–0.30 m (2.5–3.0 s credit); a kneeling step moves 0.65–0.75 m (6.5–7.5 s credit, up to ~13.5 s where `out` lies further past the edge). Neither forces an immediate test if the hidden cycle just reset! And because the retest formula sums *both* soldiers' displacement, our soldier's 0.75 m step also gives a stationary watching enemy **7.5 s of retest credit** against *us* (vs 2.7 s for a lean), while showing twice as many body cells (10 vs 5).

**Method selection rule (computed inside `bid_info` for both `"lean"` and `"step"`, keeping the higher-scoring feasible one):**

1. **Maintain the retest clock per enemy** (not a single overwritten `testAt` as `bcombat_fnc_corner_face` currently does, which resets `testAt = time` on enemy switches when `_last <= time - 20`). Update `testAt`/`testFrom` from own `targetKnowledge select 2` and own displacement.
2. **Range `< 50 m`:** Prefer **lean** whenever `offer get "lean"` and `bcombat_fnc_corner_lean_free_now` pass (same immediate test, half the exposure, 0.75 s vs 1.5 s). Fall back to **step** when lean lacks the 1.2 m frontal clearance (`bcombat_corner_lean_free`) or previously failed to move feet.
3. **Range `>= 50 m`:**
   - If lean's `_due <= 2.0 s`: **lean** wins (test fires while out, minimal exposure).
   - If lean's `_due` is `> 2.0 s` while step's `_due <= 2.5 s` (and the step's hidden portion does not trip the test behind the wall): **step** wins because `P_detect` jumps from `0.30` to `1.0`, outweighing its ~1.0 point extra exposure cost.
   - If **both** lean and step have `_due > 4.0 s`: `P_detect = 0.30` drops `info_look` below `"stay"`/`"resume"`, so he does **not** peek blind; if seated and the hold has time, he waits until the tracked phase enters the window.
   - If `testAt` is unknown (enemy only ever heard or reported, never seen by this soldier): prefer **lean** over **step** when both are free (lower risk when the phase is unknown).

### Duration

Keep the look genuinely brief—never the 12 s of `bcombat_blind_look_seconds`:

- **Within 50 m:** `1.5 s` after reaching the out-pose (enough for Arma's immediate test and reaction).
- **Beyond 50 m:** `clamp(_due + 1.0, 2.0, 3.5)` s after reaching the out-pose (if `testAt` is unknown, `2.5 s`).
- **On own sighting:** promote to `"fire"` (up to `bcombat_corner_window = 5 s` / `bcombat_corner_burst = 4` rounds).

### What ends it early

- Every hard mission/order/lock/bounds check in `bcombat_fnc_corner_judge` (Heading 8).
- **Any hit** (`bcombat_last_hit >= outAt`) or **any close incoming round** (`bcombat_suppression_time >= outAt`, or `bcombat_fnc_corner_duck` from `addons/main/lib/suppression.sqf`) -> back to anchor immediately. (Unlike combat turns, an info look does not wait for `getSuppression > 0.5`.)
- `getSuppression _unit > 0.35` -> back immediately.
- Lean blocked (`distance2D outFrom < 0.1`), step failure / obstacle or man in lane (`addons/main/lib/step.sqf`), or friend in the line (`!is_lof_clear`, every 0.3 s).
- Hold cap reached (`time >= hold select 4`) -> back immediately (within `bcombat_corner_home_seconds = 4 s`).

---

## 6. How it avoids becoming a bob on a timer, without dice

Five structural rules stop bobbing deterministically—no `random` rolls anywhere in the decision or pacing:

1. **Belief exhaustion on valid empty looks.** When an information look finishes with no sighting and no round fired, check whether Arma's sight test was expected to run (`dist < 50`, OR `testAt >= outAt`, matching `corner.sqf:1553`). If valid, increment `emptyLooks` and set `lastEmptyAt = time` on that memory entry. Because `P_there` scales by `0.45 ^ emptyLooks` and `F_novelty = 0` for 15 s, **one** empty look drops `Worth_info` below `resume` (4) and **two** empty looks drop it below `2`—permanently silencing that stale memory until new evidence (fresh visual sighting, new heard shot, or incoming fire from that bearing) resets `emptyLooks = 0`.
2. **Bounded retry on blind interruptions.** If a look ended *before* a valid retest (e.g. unknown phase missed, or incoming fire forced him back), do not mark the enemy absent, but impose a deterministic refractory wait until `corner_due <= 1.5 s` (minimum 12 s) and cap blind retries at **1 per unrenewed memory** per soldier.
3. **Hot-corner avoidance without dice.** If an information look is cut short by incoming fire or a hit (`bcombat_suppression_time >= outAt`), stamp `hotUntil = time + 15` on that corner record (for that side/bearing). While hot, `info_look` is barred from that corner; if another corner or posture exists, it naturally wins next time instead of peeking the same hot edge.
4. **Per-hold ceiling.** Cap a single hold at **2 information looks without a sighting** (reset on any confirmed sighting), and never re-seat from `"watch"` for a second info look on the same unrenewed memory.
5. **Natural desynchronisation from state, not dice.** Soldiers differ persistently through `bcombat_fnc_initiative_disposition` (`bold` in `addons/main/lib/initiative.sqf`), arrival times, cover geometry, distance to anchor, and tracked sight-retest phase (`testAt`). No timer loop runs when nothing is worth checking: once `info_look` loses to `stay` or `resume`, the soldier either stays hidden or rejoins his squad.

---

## 7. What the squad gains from one man's look, and avoiding duplicate looks

### What the squad gains

Engine facts recorded in `docs/research/holds_and_places.md` (Arma 2.22.154089): when soldier A spots enemy E, Arma immediately hands E's exact position (0.1 m off truth) to every member of A's squad in the same 0.1 s sample (10 m or 150 m, with or without radios), raising `groupKnows` and `knowsAbout = 4` after 1.6 s (and `unitKnows` 0.1 s later if A fires, or 3.4 s later if silent). Another squad receives nothing.

By adding a lightweight machine-local per-group memory table (`bcombat_squad_memory` on `group _unit`, maintained on the group's owner machine and cleared in `bcombat_fnc_owner_unwatch_group`, `addons/main/lib/owner.sqf`), one man's look gives the squad four concrete gains:

1. **Fresh visual dating that survives a spotter's death.** When A spots E (or a surprise enemy E2 down the street), A writes `[pos, sightAt = time, emptyLooks = 0]` to `bcombat_squad_memory`. Unlike `targetsQuery`, this does not trust dead members' stale engine ages, and unlike raw `targetKnowledge`, it separates confirmed sight from heard shots.
2. **Unlocking squadmates' combat turns.** As soon as A spots E, every other squadmate whose corner or low wall bears on E's updated position now sees `squad_view_age < 10 s`, shifting them from blind waiting or stale info looks straight into live combat turns (`bcombat_fnc_corner_asks` / `bcombat_fnc_blind_look`).
3. **Shared negative confirmation ("alley clear").** If A's look was a valid retest and saw nobody, A increments `emptyLooks` and records `lastEmptyAt = time` and `lastEmptyPos = point` (cleared if E's perceived position moves > 6 m or a newer sighting/shot arrives). Every squadmate immediately avoids wasting exposure on the same empty spot.
4. **No duplicate simultaneous looks.** When A commits to an information look on E, A stamps `looking = [A, time + 6]` (cleared on return or abort). Because `bcombat_fnc_initiative_try` runs unscheduled (`addons/main/lib/voluntary.sqf`), soldier B evaluated in the same maintenance tick immediately sees `looking` active for E (or for any remembered point within 10 m or 15° of A's looked point) and gets `F_novelty = 0` for that sector—so B either stays down, checks a *different* remembered enemy E2 in another sector, or resumes duty. At the same physical corner, `bcombat_fnc_corner_reserve` (`addons/main/lib/corner.sqf`) already reserves both `anchor` and `out`.

### Charter check

Every decision remains an individual soldier's choice (`one soldier, one comparison`); there is no squad planner, no assigned sectors, and no synthetic waypoints. Sharing `bcombat_squad_memory` strictly within `group _unit` (never across squads) matches the maintainer's Decision 1 in `docs/plans/blind_hold_return.md` (*"within his own squad, and no further"*). If stricter physical realism is wanted for negative looks (since Arma itself only shares positive sightings across 150 m), gating `emptyLooks`/`looking` sharing on `unit distance2D looker <= 60` (voice/visual callout range) is a single-line constraint that keeps the design well inside what players can do.

---

## 8. Mission ownership: orders, locks, and modes that forbid it

Every gate below is enforced at offer, at commit, and every frame while running (`bcombat_fnc_corner_judge` in `addons/main/lib/corner.sqf`, `bcombat_fnc_step_tick` in `addons/main/lib/step.sqf`). No AI feature is switched off by the routine, so mission locks are never overwritten.

| Category | Condition that forbids or aborts the look | Grounded in |
| --- | --- | --- |
| **Scope & life** | `!bcombat_enable`, outside allowed lists (`in_scope`), `!alive`, `!local _unit`, `!local group _unit`, `isPlayer`, in vehicle, civilian, `!simulationEnabled`, beyond `bcombat_degradation_distance` | `predicates.sqf` (`is_ai_unit`, `is_in_detail_range`), `corner.sqf` (`corner_judge`) |
| **Body ownership** | `captive`, `fleeing`, `INCAPACITATED`, `remoteControlled`, `BIS_fnc_moduleRemoteControl_owner`, `!isNull attachedTo`, non-rifle weapon (`currentWeapon != primaryWeapon`), wounded legs (`hitLegs >= 0.5` or `!canMove`), mission animation (`!step_own_anim`) | `predicates.sqf` (`body_claimed`, `body_taken`, `hop_wounded`), `step.sqf` (`step_locked`, `step_tick`) |
| **Settings** | `!bcombat_allow_driven_movement`, `!bcombat_allow_cover`, `!bcombat_allow_initiative`, or dev switch off; follower when `bcombat_cover_mode == 0` under `ATTACK` | `corner.sqf` (`corner_allowed`, `corner_judge`, `corner_may_pulse`) |
| **Player leadership** | `is_player_led` (player-led subordinates never take autonomous peeking initiative) | `predicates.sqf` (`raise_in_cover_free`), `voluntary.sqf` (`initiative_try`) |
| **AI feature locks** | Any mission lock on `PATH`, `MOVE`, `ANIM`, `COVER`, `FIREWEAPON`, `TARGET`, `AUTOTARGET` (`feature_locked`, `fire_locked_by_mission`). `SUPPRESSION` or `AUTOCOMBAT` lock forbids pulsing an `ATTACK` | `predicates.sqf` (`can_reposition`, `feature_locked`, `fire_locked_by_mission`), `corner.sqf` (`corner_judge`, `corner_may_pulse`) |
| **Behaviour** | Anything other than `"COMBAT"` (`SAFE`, `AWARE`, `STEALTH`, `CARELESS`) | `corner.sqf` (`corner_judge`), `predicates.sqf` (`raise_in_cover_free`) |
| **Combat mode** | `"GREEN"` (hold fire) or `"BLUE"` (never fire) on group OR unit (`!may_open_fire`). Forbidding looks in `GREEN` prevents breaking mission stealth/ambushes by exposing the soldier | `predicates.sqf` (`may_open_fire`), `corner.sqf` (`corner_judge`) |
| **Orders & stops** | Foreign `doStop` (`!cover_owns_stop` or `!cover_at_hold`), `stopped _unit`, `bcombat_garrisoned`, busy commands (`HIDE`, `HEAL*`, `REPAIR`, `REFUEL`, `REARM`, `SUPPORT`, `GET IN`, `GET OUT`), any `currentCommand` outside `["STOP"] + bcombat_engine_attack_commands`, any mission `moveTo` (`step_sent`), `forceSpeed 0` or any mission speed cap `< stride speed` (`step_cap >= 0`) | `predicates.sqf` (`can_reposition`, `is_command_busy`), `step.sqf` (`step_locked`, `step_cap`, `step_sent`), `owner.sqf` (`owner_on_command_changed`) |
| **Stance** | Mission `setUnitPos` other than `"AUTO"` or `"MIDDLE"` (including strong mission `"MIDDLE"` detected by `corner_kneel`) | `corner.sqf` (`corner_kneel`, `corner_judge`), `step.sqf` (`step_stance_free`) |
| **Waypoints & leash** | `GET IN`, `UNLOAD`, `LOAD`, `LOITER`, `DISMISS`, etc.; `HOLD`/`SENTRY`/`GUARD` when either `anchor` or `out` lies outside the waypoint area (`can_move_to_cover`, rechecked every 0.2 s); never overrides `_maxHold`, `"anchor too far"` (> 80 m), `"squad moving"`, `"order resumed"` (`_priorMove`), or `"leader moved off"` | `movement.sqf` (`can_move_to_cover`), `corner.sqf` (`corner_in_bounds`, `corner_judge`), `task.sqf` (`task_rejoin`, `cover_exit_reason`) |
| **Targets & safety** | `ignoreTarget` (`is_target_ignored`), protected target (`lof_is_protected`; body in `geometry.sqf` not read), non-enemy `assignedTarget`, assigned/attack target already in own view (`blind_in_view_of_his`), `ammo <= 0` or `!canFire`, `bcombat_lof_blocked`, active suppressive burst (`bcombat_lof_suppress_until`), grenade evasion (`grenade_evading`; `grenade_evade.sqf` not read), active `bcombat_lean` restore, or `cover_locked` (until leaderless corners open) | `predicates.sqf` (`is_target_ignored`, `may_look_at`), `corner.sqf` (`corner_turn_barred`, `corner_in_view`) |

---

## 9. Funnel, tests, measures, stages, and open engine questions

### Funnel and instrumentation

Extend `bcombat_action_table` in `addons/main/lib/action.sqf` with one row (`["info look", "body", ["info look"], "up", 3]`, leaving `bcombat_action_record = 0` cost-free in shipped builds) and add `"info look"` transitions to `bcombat_fnc_owner_log` and the corner overlay callback (`bcombat_fnc_routine_register`):

- **Gate & offer counts (`WIN`):** `"not looked"` by reason (`suppressed`, `no memory`, `no routine`, `squad looking`, `cleared lately`, `retest far`, `in view of another`, `not permitted`); `"lost"` with winning rival (`resume`, `recover`, `stay`, `corner`, `position`) and margin; `"won"` with margin.
- **Execution (`OPEN` / `LEG` / `CLOSE`):** record memory age, source (`visual`/`heard`), predicted `_due`, distance, method (`lean`/`step`); legs `seat`, `lean`/`step`, `out`, `seen` (own sight renewed), `first round`, `back`, `home` (with anchor error); close as `"up"` or `"called off"` with explicit outcome (`seen`, `empty`, `blind timeout`, `incoming fire`, `hit`, `order`, `lock`, `cap`).
- **Effect (`EFF` + fight-log analysis):** hits dealt by looker, squadmate fire at the rediscovered enemy within 10 s, hits taken during look and in the 10 s after, and hold duration vs control.

### Tests

Add `test_info_look` (and extend `test_hc_corner`), with no roadmap codes in any identifier or log text:

1. **Wins over stay/resume:** Quiet halted holder at a corner with a 45 s visual memory -> chooses `"info look"`, comes out, renews own sight, promotes to fire, returns to anchor within 0.2 m.
2. **Loses when it should:** Same corner with (a) leader 8 m ahead -> `"resume"` wins; (b) `bcombat_suppression_level = 35` -> `"recover"` wins; (c) fresh 3 s squad view -> combat `"corner"` turn wins.
3. **No bobbing without dice:** Enemy removed after 45 s memory -> takes 1 valid empty look, updates `emptyLooks = 1`, stays down during refractory window, stops after at most 2 empty looks over 45 s.
4. **Squad sharing and exclusion:** Two squadmates at adjacent corners covering one 45 s enemy -> only one looks at a time; when looker confirms empty, mate does not repeat it; when looker spots enemy, mate engages on fresh view. A separate squad 20 m away receives neither memory nor empty-look state.
5. **Retest-aware method choice (> 50 m):** At 80 m, controlled `testAt` where lean `_due = 5 s` and step `_due = 1.5 s` -> picks `step`; where lean `_due = 1 s` -> picks `lean`; where both `_due = 15 s` -> waits rather than peeking blind.
6. **Early abort and ownership matrix:** Incoming round mid-look aborts back to anchor at once; verify every forbidden mode/lock/order in Heading 8 (`GREEN`/`BLUE`, `AWARE`/`STEALTH`, all `disableAI` locks, `forceSpeed 0` and `0.2`, mission stance, `HOLD` waypoint bounds, `ignoreTarget`, player-led, captive, grenade, mid-look `doMove`/`moveTo`).
7. **Locality (`test_hc_corner`):** Transfer unit and group mid-look to/from HC; clean abort, no stranded stance/lean/PFH, zero RPT errors.

### Measures and pass/fail criteria (fixed before running)

Run a **within-fight coin toss** at the moment `"info look"` wins the comparison (heads: execute; tails: exclude `"info look"` and re-run `initiative_try`), 48 mirrored 24v24 fights across `close_free`, `close_attack`, `broken_ground`, and an Altis village scene, plus a 20-pair whole-fight panel for harm:

- **Funnel health:** chosen > 20% of offers, reached `"out"` > 75% of started, valid retest > 65% beyond 50 m, clean return > 90%.
- **Pass:** own sighting rate in 30 s rises over control (95% CI > 0), looker + squad follow-on hits dealt do not drop (and trend up on urban/close scenes), **and** neither looker hits taken nor deaths rise with a 95% CI above 0; whole-fight panel stays within same-build floors.
- **Playtest (required):** Watch an Altis town fight on screen—verify brief, natural peeking, immediate ducking under fire, no synchronized squad peeking, and no bobbing at cleared streets.

### Staged build order (and disagreement with the work plan's sequence)

1. **Stage 0 — Probes and sizing (no mod code):** Run the 6 engine probes below, and count in existing VR + Altis fight logs how many blind holds reach 10–150 s stale memory with a corner/edge bearing on it.
2. **Stage 1 — Squad memory store and seated-corner unification:** Implement `bcombat_squad_memory` (up to 150 s, visual vs heard, survives spotter death, cleared on group locality loss), fix `bcombat_fnc_corner_blind_offer`'s recovery-term inflation, and let blind seated corners re-enter `bcombat_fnc_initiative_try`.
3. **Stage 2 — Corner information look behind `bcombat_dev_cover`:** Add `"info"` mode to `corner.sqf`, retest-aware lean/step choice, `looking`/`emptyLooks` sharing, single-pass `"threat lost"` deferral into the comparison, and `"squad stopped"` eligibility. Verify with tests, coin-toss fights, and playtest.
4. **Stage 3 — Raise urban frequency (where the work plan's order matters):** Because only 11% of Altis holds have an edge showing a known place (`docs/research/holds_and_places.md`), making information looks *frequent* in towns requires plugging the **low-top routine** into the same routine interface and landing **exposure-aware cover selection** (so soldiers actually choose corners safely) before judging whole-fight frequency.

### Open engine questions and probes

Every engine fact above comes from `docs/research/sight_retest.md`, `docs/research/holds_and_places.md`, `docs/research/step_and_corner.md`, and `docs/research/probes/report_target/README.md`. Six open questions remain unverified in the repository and need small plain-Arma 2.22 VR probes before Stage 2 tuning:

1. **Per-enemy vs per-observer retest clock, and long-idle (60–150 s) phase:** `docs/research/sight_retest.md` tested one enemy up to 20 s. *Probe:* Two enemies at 80 m behind separate screens; observer sees E1 at t=0, sees (or is reported) E2 at t=5, hides 15/45/90/140 s, then steps out to see both. Log `targetKnowledge select 2` for each to check whether clocks are independent and still periodic at 140 s.
2. **Lean vs step sighting speed beyond 50 m across random hidden phases:** `docs/research/step_and_corner.md` tested 40 m only. *Probe:* Corner lanes at 75 m and 150 m, still and walking enemies, 30 s and 90 s stale memory plus report-only, emerging at 0/4/8/12/16 s offsets into the 20 s cycle, comparing kneeling lean vs kneeling step (0.75 m) with `setVectorDir` facing only. Measure time to own `lastSeen` and first round.
3. **`glanceAt` at a position without `doWatch`:** `docs/research/probes/report_target/README.md` showed `doWatch` at a position hurt at 150 m; `glanceAt` alone was not tested. *Probe:* Third arm on Probe 2 adding `glanceAt` remembered position (no `doWatch`), measuring sighting time, failure rate, and locality-transfer residue.
4. **Enemy displaced while hidden:** `docs/research/sight_retest.md` tested an enemy walking in open sight, not an enemy who moved 10 m 30 s earlier while both were hidden. *Probe:* At 80 m, observer sees enemy and hides; at t=10 s enemy walks 10 m sideways and stops; at t=35 s (past one hidden 20 s cycle) observer leans/steps out seeing the new spot. Measure whether the enemy's earlier displacement was already consumed by the hidden retest.
5. **Symmetric enemy detection of lean vs step:** `sight_retest.md`'s summed-displacement rule implies a 0.75 m step also gives a watching enemy 7.5 s of retest credit against our looker (vs 2.7 s for a lean). *Probe:* Two-sided 80 m and 150 m corner lanes with a watching enemy; our soldier leans vs steps out for 2.5 s and returns. Measure enemy sighting rate and enemy rounds fired.
6. **Headless Client and 30 fps parity for `sight_retest`:** `docs/research/sight_retest.md` ran on a server at 60 fps without HC. *Probe:* Re-run 52 m and 90 m lean/step cells with an HC owning the squad (and at 30 fps) to confirm the `20 - 10 * dist` rule holds identically.
