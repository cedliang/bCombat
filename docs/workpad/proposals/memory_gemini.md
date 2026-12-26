# What a soldier remembers: Gemini's design

**Unreviewed proposal.** Written by Gemini (neon, xhigh) on 26 December 2026, reading `master` at `bcd22aca` without running anything. Nobody has checked it against the code or a run. Treat every statement as a claim to be tested, and its file and line numbers as of that commit. Filed for the builder who takes the work up. [Index](README.md)

**The question put to it:** How a soldier should use what he knows of enemies for two to three minutes instead of seconds: every window of freshness in the mod today, what his memory holds and from which sources, what each rule becomes, failure modes, cost, tests and stages.

---

## Summary for the coordinator

Build a small, machine-local per-soldier threat memory (`bcombat_memory`, capped at 8 identified contacts plus 4 anonymous acoustic/bearing sectors, retained up to 180 s for sights, 90 s for heard shots, and 60 s for incoming fire) behind `bcombat_dev_cover`, and **split freshness into two separate clocks**: a **120–180 s situational memory** (threat sectors, cover orientation, flank exposure, corner watch/information looks, halted-squad holds) and **short kinetic/route clocks** (1–12 s) that stay unchanged for live sight, blind suppression, frag/smoke throws, pursuit, and holds on active `MOVE` routes.

I disagree with the work plan (`docs/workpad/workplan.md`) on three points:
1. **"No new store" does not work.** Engine probes already in this repo prove `targetKnowledge` extrapolates 31–45 m off while reporting 0.015 error (`docs/research/engine_knowledge.md`), gives squadmates no sight time so a spotter's death wipes the squad's clock (`docs/research/holds_and_places.md`), conflates heard shots within ~50 m with sight times, and drops fire bearings after 10 s.
2. **Lengthening hold/action timers directly fails.** Screen 1 of `docs/plans/blind_hold_return.md` already proved that extending blind holds without new options only adds idle blind time; and in waypointless urban fights, reactive holds currently die at 10 s / 30 s (`addons/main/lib/task.sqf`), before a 3-minute memory can act.
3. **A 120 s old memory is a sector, not a point.** On Altis 84% of holds are screened by a second obstacle (`docs/research/holds_and_places.md`). Testing exact LOS to a 2-minute-old point will not make corners common; corners need angular-uncertainty gating plus eventual sector-watch and multi-threat cover choice.

**Three things most likely to go wrong:**
1. **Paralyzing advancing squads** if extended memory holds soldiers on active `MOVE` waypoints.
2. **Corner bobbing and ghost-fighting** empty, dead, or mission-deleted spots without negative-evidence decay (`missCount`) and hard eviction guards.
3. **Altis frame-rate regression** if 6–8 remembered enemies amplify raycasts in corner searches and 5 Hz viewer guards on a scene already near 93–95% of 60 fps.

---

## 1. Inventory

Every enemy-freshness and threat-retention window verified across `addons/main/lib/` (all files read except `debug.sqf`, `route.sqf`, `step.sqf`, `weapons.sqf`, `action.sqf`, and lines 251–479/601–929/1051–1199 of `cover.sqf`; `rg` over all of `addons/main/` confirmed no other `targetKnowledge`, `getHideFrom`, `targetsQuery`, `nearTargets`, or `targets [` calls exist outside the files listed).

| Window | Constant / literal (`file`) | Function(s) | Clock & source read | What it gates |
| --- | --- | --- | --- | --- |
| **1 s** | literal `1` (`addons/main/lib/geometry.sqf`) | `bcombat_fnc_sight_fix` | Personal `targetKnowledge` sight time (`select 2`), `U` flag, hostile side, `precise_fix` | Capturing `bcombat_position_sight` (`position_observe`) and `bcombat_last_sight` (`observe_focus`); `"working"` lane in `cover_opening` (`halt_choice`), `initiative_try`, `cover_attack_choice`, `cover_reassess`; live check in `blind_view_age` |
| **1 s** | literal `1` (`addons/main/lib/geometry.sqf`) | `bcombat_fnc_reveal` | Personal sight time (`select 2`), pre-flag (`!G && !U`), `error < 2`, `VIEW` | Confirming visible contact (`reveal 4`) on danger queue causes 0, 3, 8 |
| **1 s** | literal `1` (`addons/main/lib/grenades.sqf`) | `bcombat_fnc_smoke_fix` | Personal sight time (`select 2`), `U` flag, `error < 25`, `precise_fix`, range `> 50 m` | Defensive smoke proposal and launch/exposure recheck (`smoke_proposal`, `smoke_exposure`) |
| **1 s** | `bcombat_blind_sighted_seconds = 1`; literal `1` (`addons/main/lib/blind_hold.sqf`) | `bcombat_fnc_blind_sighted`, `bcombat_fnc_blind_situation` | Personal sight time (`select 2`) | Allowing a blind look on a report to issue `doTarget`/`doWatch` (`opening_view`); treating a holder as currently seeing (not blind) |
| **2 s** | `bcombat_lean_sight_age = 2` (`addons/main/lib/lean.sqf`) | `bcombat_fnc_cover_leans`, `bcombat_fnc_task_fire_update_peek` (`addons/main/lib/task.sqf`) | Personal sight age via `opening_age` (`error <= 2`) | Offering/entering experimental native lean (`bcombat_allow_lean`) while Arma still tracks the target |
| **3 s** | literal `3` (`addons/main/lib/predicates.sqf`) | `bcombat_fnc_formation_engaged` | Personal sight time (`select 2`) or `bcombat_fire_time` (else `VIEW` to anchor) | Preventing `can_refresh_formation` and `can_stride` (`addons/main/lib/stride.sqf`) from pulling an engaged shooter |
| **3 s** | `bcombat_blind_in_view = 3` (`addons/main/lib/blind_hold.sqf`) | `bcombat_fnc_blind_look` | Living squadmate's corroborated view age (`squad_view_age`) | Shortening post-incoming-fire wait from `_lull` to `bcombat_blind_pause` (2 s) for a blind look |
| **3 s** | `bcombat_cover_covering_window = 3` (`addons/main/lib/task.sqf`) | `bcombat_fnc_cover_is_covered` | Squadmate's `bcombat_fire_time` + `knowsAbout >= 1` within 100 m | Treating a squadmate's fire as covering an exposed rejoin when the leader moved off |
| **6 s** | `bcombat_blind_fire_seconds = 6` (`addons/main/lib/blind_hold.sqf`) | `bcombat_fnc_blind_sighted`, `bcombat_fnc_opening_view` (`addons/main/lib/task.sqf`) | Personal sight time (`select 2`) while already firing | Keeping a target active for 6 s after sight drops during a blind look |
| **10 s** | literal `10` (`addons/main/lib/geometry.sqf`) | `bcombat_fnc_precise_fix`, `bcombat_fnc_fresh_contact` | Merged sight/danger age (`knowledge_from_raw`) + `error <= max(2, 0.2*range)` | Alertness floor (`bcombat_alert_watch_minimum = 20` within 150 m, `addons/main/lib/fsm.sqf`), `contact_bounds` (`addons/main/lib/contact.sqf`), `cover_retry_check`, `cover_attack_choice`, `cover_reassess` (`addons/main/lib/task.sqf`) |
| **10 s** | `bcombat_cover_threat_lost_age = 10` (`addons/main/lib/task.sqf`) | `bcombat_fnc_cover_exit_reason`, `bcombat_fnc_squad_contact` (`addons/main/lib/blind_hold.sqf`) | Merged sight/danger age; with `bcombat_dev_cover`, living squadmate's sight/heard-shot age | Ending a non-halt cover hold as `"threat lost"` once quiet |
| **10 s** | `bcombat_fire_bearing_lifetime = 10` (`addons/main/lib/geometry.sqf`) | `bcombat_fnc_get_fire_bearing` | `time` of last passing projectile (`fire_bearing_record`) | Fallback threat direction in `cover_anchor` (`addons/main/lib/utility.sqf`) for an unplaced shooter (also cleared on `suppression_reset`) |
| **12 s** | `bcombat_target_memory_seconds = 12` (`addons/main/lib/geometry.sqf`) | `bcombat_fnc_suppress` (`addons/main/lib/suppression.sqf`), `bcombat_fnc_voluntary_burst_allowed` (`addons/main/lib/voluntary.sqf`), `bcombat_fnc_lof_resolve_endpoint`, `bcombat_fnc_task_fire_engage`, `bcombat_fnc_handle_grenade` (`addons/main/lib/grenades.sqf`) | Merged sight/danger age (`get_target_knowledge`) | Hidden suppressive bursts, voluntary bursts, LOF suppression endpoint, post-loss `doWatch` in `task_fire`, frag grenade throw (`error < 5`) |
| **12 s** | `bcombat_target_memory_seconds = 12` (`addons/main/lib/geometry.sqf`) | `bcombat_fnc_observe_focus`, `bcombat_fnc_chase_point` (`addons/main/lib/maintenance.sqf`) | Personal sight time stored in `bcombat_last_sight` | Retaining and executing one pursuit (`try_chase_target`, `voluntary.sqf`) |
| **15 s** | literal `15` (`addons/main/lib/suppression.sqf`) | `bcombat_fnc_suppression_recovery_factor` | `bcombat_suppression_threat` (`[_enemy, time]`, set by `bullet_incoming` and `fsm_trigger`) | Retained threat checked for hard-cover recovery multiplier (1.35× vs 0.75×) |
| **20 s** | literal `20` (`addons/main/lib/suppression.sqf`) | `bcombat_fnc_suppression_recovery_factor`, `bcombat_fnc_stance_set` | `bcombat_cover_meta` (`[..., _threatASL, time]`, within 2.5 m) | Fallback threat direction for recovery factor and low-cover prone guard |
| **20 s** | `bcombat_corner_retest = [20, 10, 50]` (`addons/main/lib/corner.sqf`) | `bcombat_fnc_corner_sight`, `bcombat_fnc_corner_face`, `bcombat_fnc_corner_due` | Personal `targetKnowledge select 2` + own displacement | Predicting Arma's next sight test beyond 50 m to time corner turns |
| **30 s** | `bcombat_initiative_memory_seconds = 30` (`addons/main/lib/initiative.sqf`) | `bcombat_fnc_initiative_target`, `bcombat_fnc_opening_age` (`cover.sqf`), `bcombat_fnc_opening_choice` (`utility.sqf`), `bcombat_fnc_position_evidence` (`geometry.sqf`), `addons/main/lib/position.sqf` (7 sites), `addons/main/lib/voluntary.sqf`, `addons/main/lib/maintenance.sqf` | Merged age (`initiative_target`), personal sight age (`opening_age`, `position_sight`) | Admitting voluntary initiative, rise/edge openings, `position_sight` lifetime, voluntary repositioning confidence/horizon, `continue` decay |
| **30 s** | `bcombat_initiative_memory_seconds = 30` (`addons/main/lib/initiative.sqf`) | `bcombat_fnc_blind_in_view_of_his`, `bcombat_fnc_squad_view_age`, `bcombat_fnc_blind_situation`, `bcombat_fnc_blind_offer` (`addons/main/lib/blind_hold.sqf`) | `targetsQuery` age and living squadmates' sight/view ages | Blind-hold enemy list, blind looks, `"stay"` score decay |
| **30 s** | `bcombat_initiative_memory_seconds = 30` (`addons/main/lib/initiative.sqf`) | `bcombat_fnc_corner_free`, `bcombat_fnc_corner_threats`, `bcombat_fnc_corner_asks`, `bcombat_fnc_corner_age`, `bcombat_fnc_corner_viewers`, `bcombat_fnc_corner_choice` (`addons/main/lib/corner.sqf`) | `targets [true,0,[],30]`, `targetsQuery`, merged age (`corner_threats`), squad view age (`corner_age`) | Corner target selection, corner occupancy check, flank-exposure check (`corner_opens`), fire-hush release (`corner_in_view`), turn score decay |
| **30 s** | `bcombat_halt_threat_fresh = 30` (`addons/main/lib/halt.sqf`) | `bcombat_fnc_halt_try` | Merged sight/danger age | Starting a Halt Cover move |
| **30 s** | `bcombat_alert_half_life = 30` (`addons/main/lib/fsm.sqf`) | `bcombat_fnc_alert_raw` | `bcombat_alert` timestamp | Exponential decay of alertness (used by `cover_press_terms` and `contact_cost`) |
| **45 s** | `bcombat_combat_order_quiet = 45` (+ `settle = 15`) (`addons/main/lib/combat_order.sqf`) | `bcombat_fnc_combat_order_wait` | `bcombat_combat_order_stir`, `suppression_time`, `last_hit`, `combatBehaviour _grp` | Handing back bCombat's `COMBAT` escalation on `MOVE` waypoints once Arma's alarm lapses |
| **60 s** | literal `60` (`addons/main/lib/geometry.sqf`) | `bcombat_fnc_anchor_from_knowledge` | Merged sight/danger age (bug: `-1 > 60` is false, so undated group reports pass for 360 s while dated personal sights fail at 61 s) | **Master ceiling** for `get_threat_anchor` and nearly every defensive/voluntary consumer |
| **60 s** | `bcombat_halt_threat_memory = 60` (`addons/main/lib/halt.sqf`) | `bcombat_fnc_cover_exit_reason` (`addons/main/lib/task.sqf`) | Merged sight/danger age | Ending a Halt Cover hold as `"threat lost"` |
| **60 s** | literal `60` (`addons/main/lib/blind_hold.sqf`) | `bcombat_fnc_blind_trace_write` | Living squadmates' sight age | Diagnostic `HOLD` trace only |

*Coupled non-knowledge caps that bound how long memory can be used:* `bcombat_cover_hold_max_anchor = 30` s, `bcombat_cover_hold_max_prior = 15` s, `bcombat_cover_reassessment_window = 10` s (`addons/main/lib/task.sqf`); `bcombat_halt_hold_max = [300, 120]` s (`addons/main/lib/halt.sqf`); scout hold `20` s and investigate cooldown `15` s (`addons/main/lib/hearing.sqf`); `bcombat_order_memory = 10` s (`addons/main/lib/movement.sqf`, tracks orders, not enemies).

---

## 2. The picture

### Why Arma's store alone is insufficient

The work plan (`docs/workpad/workplan.md`) argues that because Arma retains group knowledge for 360 s, memory needs no new store. Four engine facts recorded in the repository refute that:
1. **Position drift without error growth** (`docs/research/engine_knowledge.md`): after a walking target turns behind a wall, `targetKnowledge select 6` and `getHideFrom` extrapolate 31–45 m in the wrong direction within 9 s while field 5 (`error`) stays at `0.015`.
2. **Squad reports carry no timestamp, and spotter death erases them** (`docs/research/holds_and_places.md`, `docs/plans/blind_hold_return.md`): Arma delivers the spotter's place to squadmates within 0.1 s with negative sight time (`select 2`). Reading living squadmates' `targetKnowledge` works only while the spotter lives; `targetsQuery` keeps a dead spotter's date and cannot distinguish living from dead.
3. **Heard shots masquerade as sightings** (`docs/research/holds_and_places.md`): within ~50 m, enemy fire sets `targetKnowledge select 2` with zero line of sight. Outside ~50 m, Arma's `targetKnowledge` records nothing for a heard shot, while bCombat's `bcombat_fnc_soundalert` (`addons/main/lib/hearing.sqf`) discards the location after alertness/scouts.
4. **Incoming-fire bearings die at 10 s** (`bcombat_fire_bearing_lifetime`, `addons/main/lib/geometry.sqf`) and are wiped on `suppression_reset` (`addons/main/lib/suppression.sqf`), and scripted `reveal` expires at ~110 s rather than 360 s (`docs/research/engine_knowledge.md`).

### Data model: `bcombat_memory`

Keep Arma as the authoritative sensor and group-sharing channel, and add one **machine-local, per-soldier HashMap** `bcombat_memory` on `_unit`:
- `group`: `group _unit` (group change clears the map).
- `contacts`: array of up to **8** identified entries (distinct enemy objects known to the soldier's group).
- `cues`: array of up to **4** anonymous sector entries (unattributed heard gunshots and incoming-fire bearings).

Each entry holds:
- `who`: enemy `Object` (or `objNull` for anonymous cues; for anonymous cues, an internal `_vetoSrc` handle is kept strictly for `search_source_allowed` ignore/captive/hostility vetoes, never exposed as identity, matching `docs/plans/perceived_evidence.md`).
- `source`: `"own_sight"` | `"squad_sight"` | `"heard_shot"` | `"incoming_fire"` | `"engine_undated"`.
- `posASL`: **frozen** ASL point captured at corroboration/event time — never overwritten by uncorroborated `targetKnowledge` polls.
- `fromASL`: observer or projectile-pass ASL at observation (defines the perceived bearing).
- `observedAt`: mission `time` of the position observation (`targetKnowledge select 2` for sight; event `time` for sound/bearing).
- `activeAt`: mission `time` of last corroborating activity in that sector (e.g., a heard shot consistent with that entry). Keeps the threat alive without resetting spatial error.
- `baseError`: initial horizontal error in metres.
- `kind`: `"man"` | `"vehicle"` | `"unknown"` (from perceived object only when `who` is known to the group).
- `lookedAt`: mission `time` this soldier last had a clear look at `posASL` and found nobody.
- `missCount`: count of corroborated empty looks since `observedAt`.

### Four sources and how they write

1. **His own sight (`"own_sight"`):** Written only at existing corroborated `VIEW` checks (`task_fire_engage`, `task_fire` 1 Hz poll, `danger_handle_queue`, `cover_launch`, `initiative_try` — same anti-cache-warming rule as `bcombat_fnc_observe_focus` in `addons/main/lib/geometry.sqf`). Requires `bcombat_fnc_sight_fix` + `checkVisibility > bcombat_visibility_threshold`. Freezes `posASL`, sets `observedAt = _seen`, `activeAt = _seen`, `baseError = max(0.5, _raw select 5)`, resets `missCount = 0`. Supersedes the single-slot `bcombat_position_sight` (`geometry.sqf`) cleanly (while keeping `bcombat_last_sight` strictly for the one-shot pursuit contract).
2. **His squad's sight (`"squad_sight"`):** Strictly within `group _unit` (never across squads, per the maintainer's 25 December decision in `docs/plans/blind_hold_return.md`) and **only for enemies where `_unit`'s own `targetKnowledge` has `G || U` true** (so bCombat never outruns Arma's sharing). On maintenance sweep or hold entry, `_unit` reads living local non-captive conscious squadmates' (`bcombat_fnc_squad_eyes`) `"own_sight"` entries. If a mate's `observedAt` is strictly newer than `_unit`'s entry for `who`, `_unit` copies `posASL`, `observedAt`, `activeAt`, sets `source = "squad_sight"`, `baseError = max(2, mateError + 1.5)`, and resets `missCount = 0`. Because it is copied into `_unit`'s own memory, **the spotter's later death does not erase it**; and because mates only write `"own_sight"` after a corroborated `VIEW` ray, a mate's heard shot within 50 m never masquerades as a sighting.
3. **A heard shot (`"heard_shot"`):** Fed from `bcombat_fnc_soundalert` (`addons/main/lib/hearing.sqf`, gunshots only — **never grenades**, since a blast point is not the thrower's location, `docs/plans/perceived_evidence.md`), gated on `HEARING` feature enabled. **Charter requirement:** `soundalert` carries the shooter's exact ATL at emission; bCombat must NOT store exact coordinates. Project along the bearing with a once-drawn per-emitter angular spread (`(6 + 14 * (1 - skill)) * (0.5 + min(dist, 300) / 300)` deg) and range noise (±30%, capped at `[10, 300]`), setting `baseError = max(12, dist * tan(spread), 0.25 * dist)`.
   - If the soldier already has an identified entry whose current uncertainty disk `R(dt)` contains the noisy sound point, update only its `activeAt = time` (maintaining threat presence without shrinking spatial error — Maintainer Decision 3).
   - Otherwise cluster into an existing anonymous cue within 25 m / 15°, or add a new cue (evicting oldest cue if >4).
   - For Arma's native `< 50 m` heard-shot `select 2` (when `VIEW` fails), refresh `activeAt` on an existing identified entry or store as `"heard_shot"` with `baseError = max(15, raw error)` — never `"own_sight"`.
4. **Incoming fire (`"incoming_fire"`):** Promoted lazily from `bcombat_fire_bearing` (`addons/main/lib/geometry.sqf`, reversed projectile velocity + skill/distance yaw spread + short-biased range factor; recorded on 2.22 within 0.14° of true line of fire) when `bullet_incoming` opens a reaction window (0.1 s throttled) or before `suppression_reset`. Clustered by 15° bearing sector, `baseError = max(8, range * tan(spread))`. Permits defensive cover, flank exposure, and watch orientation — **never** fire, suppression, throws, or pursuit.
5. **Engine-only undated knowledge (`"engine_undated"`):** When Arma reports `G || U` true (e.g., mission `reveal` or after an HC transfer wiped local memory) with no entry in `bcombat_memory`, synthesize on read with `observedAt = -1` so legacy defensive behavior degrades gracefully rather than going blind.

### How uncertainty and confidence change with age

Let $\Delta t = \text{time} - \text{observedAt}$ (seconds since the place was actually observed). Compute on read (zero periodic decay writes):

1. **Spatial uncertainty radius $R(\Delta t)$ (metres):**
   - Infantry: $R(\Delta t) = \text{baseError} + \min(1.5 \cdot \Delta t,\; 15 + 0.35 \cdot (\Delta t - 10))$ — yields ~0.5 m at 0 s, 15.5 m at 10 s, 22.5 m at 30 s, 33 m at 60 s, 54 m at 120 s, 75 m at 180 s.
   - Vehicles: $2.5\times$ the infantry drift term (capped at 90 s).
2. **Angular half-width $\theta(\Delta t)$ (degrees)** at range $d = \max(\text{unit distance2D posASL}, 10)$:
   $$\theta(\Delta t) = \arctan(R(\Delta t) / d)$$
   At 150 m, a 120 s old sight is a $20^\circ$ corridor (still actionable for cover and a corner). At 20 m, a 90 s old sight is a $65^\circ$ cone (no longer safe to treat as a single wall face).
3. **Presence confidence $C(\Delta t) \in [0, 1]$:**
   $$C = (0.5^{\Delta t_{\text{eff}} / \tau_{1/2}}) \cdot (0.4^{\text{missCount}})$$
   where $\Delta t_{\text{eff}} = \min(\Delta t,\; \text{time} - \text{activeAt} + 15)$ (recent heard fire in the sector slows confidence loss without shrinking $R$), $\tau_{1/2} = 60\text{ s}$ for sights (`max 180 s`), $35\text{ s}$ for heard shots (`max 90 s`), $25\text{ s}$ for incoming fire (`max 60 s`).
   - **Negative evidence:** When the soldier (or a local squadmate) has an unobstructed `VIEW` line to `posASL` (and enough time/movement for Arma's sight retest to have run beyond 50 m, `docs/research/sight_retest.md`) and sees no one, or walks within 10 m of `posASL` unobstructed, increment `missCount` and set `lookedAt = time`. After 2–3 empty looks, $C$ falls below the look threshold (<0.15) so the soldier stops staring at an empty street.

### When an entry dies

- **Captive, friendly/alliance change, or `ignoreTarget` (`targetKnowledge select 7`):** Evict immediately on read/prune. Mission intent always wins (`AGENTS.md` Principle 1).
- **Deleted unit (`isNull _who`):** Evict immediately. A deleted unit is a mission despawn or Zeus cleanup (`docs/research/used_ground.md`); never keep ghosts for despawned units.
- **Native forgetting / `forgetTarget` (`!(G || U)` in `targetKnowledge`, outside the 2 s pre-flag sight window):** Evict immediately so mission `forgetTarget` and Arma's 360 s / 2.5 km forgetting (`docs/research/combat_alarm.md`) take effect cleanly.
- **Known dead (`!alive _who`):**
  - *Charter tension:* Checking `!alive _enemy` directly (as current `task.sqf:1291` and `corner.sqf:375` do at 10–30 s) becomes a 3-minute telepathic cheat at 180 s if an enemy dies behind a wall out of sight.
  - *Charter-clean rule:* Keep `alive _who` as a **hard kinetic veto** (never target, shoot, suppress, or throw at a corpse), but retire the **memory entry** only when (a) Arma's own perceived state reports him dead or drops him from living targets (see Section 9, Probe 1), (b) the soldier or a squadmate had clear `VIEW` of him/his spot since death, or (c) an empty look (`missCount`) clears the spot. If Probe 1 shows Arma updates perceived death within ~5 s regardless of sight (as `used_ground.md` suggests for side routing), reading Arma's perceived state handles it natively.
- **Age expiry:** `180 s` (`own_sight` / `squad_sight`), `90 s` (`heard_shot`), `60 s` (`incoming_fire`).
- **Observer lifecycle:** Observer death (`Killed` EH), locality loss (`bcombat_fnc_on_unit_local`), group change, or leaving scope (`bcombat_fnc_maintenance_release_out_of_scope`) wipes `bcombat_memory`.

---

## 3. Consumers

Every rule in Section 1 falls into one of two categories: **short kinetic/route gates (unchanged)** or **memory-aware situational consumers (behind `bcombat_dev_cover`)**.

| Consumer / rule | What it becomes (with `bcombat_dev_cover` on) | Why |
| --- | --- | --- |
| `sight_fix`, `reveal`, `smoke_fix`, `blind_sighted` (1 s); `cover_opening`, `_working` (`voluntary.sqf`), `_opening` (`cover_attack_choice`, `cover_reassess`) | **Stay 1 s** (personal corroborated sight only) | Asserts live sight now. Widening wastes smoke, issues `doTarget` on reports (rejected 26 Dec, `docs/plans/corner_routine.md`), or pauses `ATTACK` on stale ground |
| `bcombat_lean_sight_age` (2 s, `lean.sqf`) | **Stay 2 s** | Engine fact (`addons/main/lib/lean.sqf`): Arma stops firing from a lean once tracking freezes, and a lean moves only 0.25–0.30 m toward sight retest |
| `formation_engaged`, `cover_covering_window`, `blind_in_view` (3 s); `blind_fire_seconds` (6 s) | **Stay 3 s / 6 s** | Measure live shooting/attention, not spatial memory |
| `bcombat_target_memory_seconds` (12 s): `suppress`, `voluntary_burst_allowed`, `lof_resolve_endpoint`, `handle_grenade`, `task_fire_engage` `doWatch`, `chase_point` / `bcombat_last_sight` | **Stay 12 s.** Read frozen `posASL` from `bcombat_memory` instead of drifting `targetKnowledge` when available | Blind suppression, frags, and coordinate pursuit past 12 s waste ordnance and march into ambushes (`docs/plans/perceived_evidence.md`) |
| `precise_fix` / `fresh_contact` (10 s): `contact_bounds`, `cover_retry_check`, `cover_attack_choice`, `cover_reassess` | **Stay 10 s** | These break advancing formations or override `ATTACK`/hold caps; they need an active precise contact |
| `bcombat_fire_bearing_lifetime` (10 s, `geometry.sqf`) | **Stay 10 s** for immediate `cover_anchor`; also promotes a **60 s** `"incoming_fire"` sector into `bcombat_memory` | Keeps immediate cover sharp while remembering which flank fired 15–60 s ago |
| `bcombat_cover_threat_lost_age` (10 s, `task.sqf`) & `bcombat_halt_threat_memory` (60 s, `halt.sqf`) | **Split by duty.** Active `MOVE` waypoint / `_priorMove` / advancing leader: **stay 10 s** (and 15–30 s hold caps). Halted / waypointless / `HOLD`/`GUARD`/`SENTRY` squad (including reactive holds in a waypointless urban fight!): **widen to `bcombat_memory` (180 s sight / 90 s sound / 60 s fire)**, up to `bcombat_halt_hold_max` | Today a reactive hold in a waypointless town dies at 10 s / 30 s, kicking soldiers out of corners even with nowhere to go; meanwhile `MOVE` routes must never stall (`blind_hold_return.md` Screen 1) |
| `bcombat_halt_threat_fresh` (30 s, `halt.sqf`) | **Widen to `bcombat_memory` (180 s / 90 s / 60 s)** when $\theta(\Delta t) \le 45^\circ$ | Stops halted urban squads from standing in open streets 31 s after contact while Arma's combat alarm stays up for 360 s |
| `anchor_from_knowledge` (60 s, `geometry.sqf`) | **Keep 60 s for legacy wrapper;** add explicit `bcombat_fnc_memory_anchor` / `bcombat_fnc_memory_threats` up to 180 s, fixing the `-1 > 60` asymmetry | Avoids silently altering legacy callers with `bcombat_dev_cover` off |
| `suppression_recovery_factor` (15 s / 20 s) & `stance_set` low-cover prone guard (20 s, `suppression.sqf`) | Fall back to highest-confidence `bcombat_memory` sector ($\theta \le 45^\circ$, up to 120 s) when no `<15 s` threat exists | Soldier recovering behind a wall after a lull keeps cover-recovery bonus and crouch protection |
| `position.sqf` voluntary repositioning (30 s) | **Stay ~30–45 s** (`R <= 25 m`, `C >= 0.45`) for long exposed trips; reserve 180 s memory for low-exposure corner/cover valuation | Exposed 15–40 m walks toward a 2-minute-old spot lose men (`docs/plans/cover_to_cover.md` trial) |
| `opening_age` / `blind_look` (30 s, `cover.sqf`, `blind_hold.sqf`) | **Keep 30 s** for shipped opening. With `bcombat_dev_cover`, allow low-risk **information looks** up to 180 s when `C >= 0.15`, suppression `<= 15`, no squadmate looked that way within 15 s, and `missCount` backoff allows | Reacquires stale enemies from cover without bobbing |
| `corner.sqf`: `corner_asks`, `corner_threats`, `corner_about`, `corner_age`, `corner_choice`, `corner_tick_fix` | **Widen to `bcombat_memory` (180 s sight; 90 s sound / 60 s fire for watch/orientation once sector watch exists)**, gated on $\theta(\Delta t) \le 30^\circ$. Scale turn score by $C(\Delta t)$; past 30 s switch to slow information-look cadence (12–25 s rest); replace permanent `dry >= 3` routine kill with escalating backoff reset by any new sight or heard shot | **Primary payoff:** keeps a soldier seated and oriented at his urban corner across 2–3 minute lulls, ready to fire or reacquire |
| `corner.sqf`: `corner_viewers` / `corner_in_view` & `corner_opens` (30 s) | **Widen `corner_in_view` to `bcombat_memory` (180 s, `C >= 0.15`)** so fire-hush releases safely; **widen `corner_opens` to `C >= 0.30` (~90 s)** so flankers still veto bad corners without dead ghosts blocking every corner. **Keep `corner_free` short (30 s, `R <= 3 m`)** | Fire-hush errs safe; occupancy only matters for a man who might still physically stand 1.5 m away |
| `bcombat_alert_half_life` (30 s, `fsm.sqf`) & `bcombat_combat_order_quiet` (45 s, `combat_order.sqf`) | **Stay unchanged** | Raising alertness increases `Press` (less cover, `addons/main/lib/utility.sqf:157`); lengthening COMBAT hand-back breaks post-fight movement (`docs/research/combat_alarm.md`) |

---

## 4. What must not change for a mission or for a release already shipped

1. **Zero change with `bcombat_dev_cover = false`:** Every shipped window, function signature, and test (`test_perception`, `test_initiative`, `test_halt_cover`, `test_combat_order`, `test_chase_orders`, `test_smoke_*`, `test_opening`, `test_lean`, `test_corner*`, `test_blind_hold`) behaves identically to master. No new CBA settings; tune via script variables until adoption, honoring the release guard in `tools/release_guard.py`.
2. **Orders and waypoints stay authoritative:** Soldiers on active `MOVE` waypoints or explicit `doMove` orders keep short cover holds (10 s threat-lost, 15–30 s cap). `HOLD`/`GUARD`/`SENTRY` radii and `GET IN`/`UNLOAD`/`LOITER` exclusions stay hard gates (`bcombat_fnc_can_move_to_cover`, `addons/main/lib/movement.sqf`).
3. **All mission locks and overrides stay intact:** `disableAI` (`PATH`, `MOVE`, `ANIM`, `COVER`, `SUPPRESSION`, `FIREWEAPON`, `TARGET`, `AUTOTARGET`, `AUTOCOMBAT`, `HEARING`), hold-fire (`GREEN`/`BLUE`), mission `doStop`, `forceSpeed`, `setUnitPos`, `setCaptive`, `ignoreTarget`, `forgetTarget`, Zeus takeover, player-led squads, and `bcombat_allowed_*` / `bcombat_enable = false`.
4. **No cross-squad channel, no truth leaks, no unverified targeting:** Never share memory between groups; never store raw emitter coordinates from `soundalert`; never issue `doTarget`/`doWatch` on a squad report without personal sight (`docs/plans/corner_routine.md`).
5. **No network or JIP state:** `bcombat_memory` is strictly machine-local (no `setVariable [..., true]`), cleared on locality loss, death, and out-of-scope release.
6. **COMBAT hand-back unchanged:** Squads on `MOVE` waypoints whose enemies are dead, deleted, or >2.5 km away still return to prior behaviour once Arma's alarm lapses and 45 s quiet passes (`addons/main/lib/combat_order.sqf`).

---

## 5. Failure modes, each with the guard

| Failure mode | Guard |
| --- | --- |
| **Advancing squads stall for 2–3 minutes behind walls** | Duty split in `bcombat_fnc_cover_exit_reason`: active `MOVE` waypoint / `_priorMove` / advancing leader keeps 10 s threat-lost and 15–30 s hold caps; 180 s retention applies only to halted/waypointless/`HOLD`/`GUARD`/`SENTRY` holds and releases at once on any new order or leader motion (`group_halt_state` epoch). |
| **Corner bobbing at an empty street** | Negative evidence (`missCount` multiplies confidence by 0.4 per confirmed empty look and doubles rest interval up to 35 s), low-suppression gate (`<= 15`), and individual check of local squadmates' recent look/fire timestamps (`15 s`) before taking a stale information look. |
| **Ghost-fighting deleted, dead, captive, or ignored enemies** | Immediate eviction on `isNull _who`, `captive _who`, `!is_enemy`, `is_target_ignored`, and Arma dropping `G \|\| U` flags (`forgetTarget` / native expiry). Hard `alive _who` veto on all fire/target/throw commands; unseen deaths retired via perceived death state (Probe 1) or first empty look. |
| **Extrapolation poison or heard shots treated as sightings** | Freeze `posASL` only on corroborated `VIEW` + `sight_fix`; never overwrite from uncorroborated `targetKnowledge`; never trust field 5 (`error`) as an age bound; keep `"heard_shot"` and `"incoming_fire"` distinct from `"own_sight"`/`"squad_sight"`. |
| **Turning back on a close unseen enemy (stale close bearing)** | Angular uncertainty gate $\theta(\Delta t) = \arctan(R(\Delta t) / \max(d, 10))$: refuse corner turns when $\theta > 30^\circ$ and single-face cover orientation when $\theta > 45^\circ$. |
| **False empty looks beyond 50 m due to Arma's 20 s sight-retest cycle** (`docs/research/sight_retest.md`) | Do not increment `missCount` unless range `< 50 m` or a sight retest window actually elapsed while exposed (extending the `_blind` check already in `addons/main/lib/corner.sqf:1561`). |
| **Spotter death amnesia vs dead-spotter immortal clock** | Copy corroborated `"own_sight"` into each local living squadmate's `bcombat_memory` on sweep/contact so the date survives the spotter's death while aging monotonically and never refreshing from dead men (`targetsQuery` quirk in `docs/plans/blind_hold_return.md`). |
| **Gunfire spam evicts real visual contacts** | Separate caps (`8` identified contacts, `4` anonymous cues), source-priority eviction (`own_sight` > `squad_sight` > `incoming_fire` > `heard_shot`), and 25 m / 15° clustering on acoustic/bearing cues. |
| **HC transfer clock skew or group-change residue** | Strictly local state tagged with `group _unit`; wiped on locality loss/gain (`addons/main/lib/unit.sqf`), `Killed` (`addons/main/XEH_postInit.sqf`), and out-of-scope pass (`addons/main/lib/maintenance.sqf`); passively re-seeded from the new owner's `targetKnowledge`. |
| **Raycast explosion with 6–8 remembered enemies on Altis** | Zero raycasts during memory ingestion/pruning; retain existing per-frame consumer budgets (`bcombat_corner_frame == diag_frameNo`, `bcombat_corner_hope` 0.05 ms sieve, `bcombat_corner_others = 8` round-robin, `bcombat_position_scans <= 2`). |

---

## 6. Cost

All computation runs **exclusively on the machine where `_unit` is local** (server, HC, SP, or host). Zero new network traffic or public variables; `bcombat_gunshot` already relays gunshots globally.

| Operation | When it runs | Cost per call | Notes |
| --- | --- | --- | --- |
| **Own-sight capture** | At existing corroborated `VIEW` calls (`task_fire_engage`, `task_fire` 1 Hz poll, `danger_handle_queue`, `cover_launch`, `initiative_try`) | ~5 µs, **0 new raycasts** | Replaces `bcombat_position_sight` |
| **Squad-sight sync** | Maintenance tick (`3 s`, detail-gated AI-led COMBAT) and `cover_hold_begin` | ~15–40 µs per soldier, **0 raycasts** | Uses `targetsQuery` (1 µs, `docs/plans/blind_hold_return.md`) + HashMap reads of local `squad_eyes`' `"own_sight"` entries. Actually **cheaper** than current `bcombat_fnc_squad_view_age` (`addons/main/lib/blind_hold.sqf`), which runs `targetKnowledge` (7.5 µs) + `checkVisibility` per mate × enemy |
| **Heard-shot clustering** | `bcombat_fnc_soundalert` (already throttled `> 1 s` per emitter, detail-gated) | ~10–15 µs per local `HEARING` listener, **0 raycasts** | Pure 2D math against `<= 4` cue slots |
| **Incoming-fire promotion** | Inside `bullet_incoming` 0.1 s reaction window (never per bullet) or lazily on read | ~5 µs, **0 raycasts** | Keeps per-bullet `fire_bearing_record` hot path untouched |
| **Memory query & pruning** | On consumer demand (`halt_try`, `cover_exit_reason`, `corner_asks`, `corner_viewers`, `blind_situation`) | ~15–30 µs, **0 raycasts** | Computes $R(\Delta t)$, $\theta(\Delta t)$, $C(\Delta t)$ on `<= 12` entries |
| **Downstream consumer rays** | `corner_asks` (2–5 s, 1 soldier/frame), `corner_viewers` (5 Hz while seated, capped at 8) | `corner_hope` ~0.4 ms for 8 enemies; `corner_offer` 1–3.8 ms (1/frame); `corner_guard` ~0.7 ms/call (`docs/plans/corner_routine.md`) | Main risk: filling all 8 `corner_viewers` slots more often may lift 48-man guard load from ~6 ms/s to ~9–11 ms/s. Must benchmark on Altis at 60 fps (`docs/workpad/workplan.md` notes Altis runs at 93–95% of 60 fps) |

---

## 7. Tests in the VR harness and measures in fights

### VR harness tests

Register new tests in `tools/test_harness/bcombat_test.VR/initServer.sqf` and `shard_plan.json`, verify ground isolation with `tools/ground_map.py`, and prove 10/10 stability at both 30 fps and `--hc`:

- **`test_threat_memory.sqf`** (unit + behavioural):
  1. *Frozen sight vs drift:* Walking enemy turns 90° behind a pre-existing wall; memory holds the corroborated point (within 3 m), not Arma's 35+ m extrapolated `targetKnowledge` point; $R(\Delta t)$ grows and expires after 180 s.
  2. *Spotter death:* Spotter sees enemy, hides, and is killed; living squadmate retains the dated `squad_sight` past 30 s; a separate squad 30 m away gets nothing.
  3. *Heard shot vs sight:* Hidden enemy fires at 35 m and 120 m; recorded as `heard_shot` (noisy offset, never exact coords), never satisfies visual sight, never triggers blind suppression past 12 s, keeps a halted hold alive.
  4. *Incoming fire retention:* Passing rounds populate a 60 s sector after the 10 s tight bearing expires; never permits firing or pursuit.
  5. *Negative evidence & angular cutoff:* Confirmed empty look drops confidence and backs off; a 90 s old memory at 15 m fails the $30^\circ$ angular corner gate.
- **`test_threat_memory_lifecycle.sqf`** (invariants & mission compatibility):
  1. Immediate eviction on `setCaptive true`, alliance change, `ignoreTarget`, `forgetTarget`, `deleteVehicle`, and observed death; unseen death never targeted/fired at.
  2. `HEARING` lock blocks acoustic entries; active `MOVE` waypoint still releases cover at 10 s threat-lost; new `doMove` or `bcombat_enable = false` ends memory-held stops immediately.
  3. With `bcombat_dev_cover = false`, memory changes nothing on existing hold/corner/halt cases.
- **`test_hc_threat_memory.sqf`** (`--hc`): Transfer a squad with live memory to an HC and back; verify old owner drops state on locality loss, new owner has zero script errors and no clock inversion, and post-transfer knowledge degrades cleanly to `engine_undated`.

### Measures in fights

Run with `python3 tools/run_tests.py ab --base . --head . --head-setting bcombat_dev_cover=true` and `tools/panel.py` on `bench_close_fight` (`close_free`, `close_attack`), `bench_teamfight_altis` (`--world Altis`), and the standard panel (`bench_teamfight` broken ground + VR village, `bench_advance`, `bench_combat_order`):

- **Memory accuracy (observer-only truth check):** Median position error (m), angular error (deg), and share of remembered enemies still alive and within $R(\Delta t)$ / $25^\circ$ at ages 0–12, 12–30, 30–60, 60–120, 120–180 s.
- **Decision-to-body funnels** (`tools/action_records.py`, `tools/blind_holds.py`, `tools/voluntary_looks.py`):
  - Corner funnel split by threat age (`<= 30 s` vs `> 30 s`): holds → offered → seated → turns → out → enemy in line/sighted → first round, with times between steps.
  - Information-look funnel: offered → chosen → up/out → sighted → fired vs empty look (`missCount`), plus hits taken within 10 s.
  - Halted/waypointless hold duration and share of living seconds spent screened with a view vs screened blind vs open (`standing.py` pattern from `docs/plans/cover_to_cover.md`).
- **Hard non-regression floors (written before runs, against shelf control):**
  - Attackers' sustained stops and ground gained on `bench_teamfight` and `bench_advance` within shelf floors (no `MOVE` paralysis).
  - `bench_combat_order` hand-back time unchanged.
  - Hits taken within 10 s of a look or corner turn not higher beyond 2 SE without matching gain in sightings/hits dealt.
  - Altis 60 fps `fps`, `ratiomin`, and `maxms` within control spread.

---

## 8. Stages

1. **Stage 1 — One-hour measurement (zero behaviour change):**
   Write a small read-only observer script (or extend the level-2 trace in `addons/main/lib/blind_hold.sqf` / `docs/research/probes/holds_and_places/` readers) and run 4–6 fights each of `close_free` and `bench_teamfight_altis` (~15–20 min on the queue, ~40 min to write and read). Measure:
   - What share of enemies last seen 30–60, 60–120, and 120–180 s ago are still alive and within 25° (and within 25 m / 50 m) of their frozen last-seen place vs Arma's live `targetKnowledge` place.
   - How many holds, corner asks, and halt checks currently fail solely on `10 s` threat-lost, `30 s` initiative/corner, or `60 s` anchor age (split by route vs free/halted).
   - **Decision rule:** If <25% of remembered enemies at 120–180 s remain within 25° of their frozen spot, shorten the sight horizon to the empirical half-value (e.g., 60–90 s) before writing mod code.
2. **Stage 2 — Engine probes (~1 hour on queue):** Run Probes 1–6 (Section 9) to settle unseen-death visibility, `targetsQuery` on `reveal`/HC transfer, long extrapolation, and sight-retest phase after long hides.
3. **Stage 3 — Memory store & tests (dormant consumers):** Implement `addons/main/lib/memory.sqf` (compiled in `addons/main/XEH_preInit.sqf` after `geometry.sqf`/`unit.sqf`), passive ingestion, evictions, locality/death cleanup, and the three VR/HC tests. Verify Tier 1–3 green and zero cost/diff with `bcombat_dev_cover = false`.
4. **Stage 4 — Defensive & halted consumers (behind `bcombat_dev_cover`):** Wire Halt Cover admission/retention, waypointless reactive hold retention, recovery/stance fallback, and `corner_viewers` fire-hush release. Screen on `close_free`, Altis village, and standard panel to prove zero `MOVE` regression and healthy Altis frame times.
5. **Stage 5 — Corner memory, information looks, and handoff to cover exposure:** Wire `corner_asks` / `corner_about` / `corner_choice` (angular gate, `missCount`, slow stale cadence) and blind information looks. Judge by within-fight coin trial on `close_free`, `close_attack`, and Altis village (same protocol as `docs/plans/corner_known_enemies.md`), then whole-fight panel and maintainer playtest on Altis. Expose `bcombat_fnc_memory_threats` as the common enemy picture for multi-threat cover exposure and future sector-watch / cover-to-cover work.

---

## 9. Open engine questions and the probe for each

| Question (all unverified in current repo) | Why the design needs it | VR probe (bCombat off, dedicated server, 2.22) |
| --- | --- | --- |
| **1. Perceived death behind cover:** When a known enemy dies out of sight, do `targetKnowledge` (`side` index 4, `G`/`U` flags), `targets [true, 0]`, or `targetsQuery` change, and after how many seconds? (`docs/research/combat_alarm.md` noted `knowsAbout` stays 4 and alarm drops at 32 s; `docs/research/used_ground.md` saw side routing release within 5 s — neither logged all `targetKnowledge` / `targetsQuery` fields.) | Decides whether bCombat can evict dead enemies from pure perceived knowledge without peeking at `alive _enemy`. | 4 isolated fields, 4 km apart. Spotter sees enemy 5 s, wall closes, enemy killed (`setDamage 1`) at +10 s: (a) screened from all, (b) squadmate sees death, (c) screened + body deleted, (d) spotter sees body at +30 s. Poll all `targetKnowledge` fields, `targetsQuery`, and `targets [true,0]` every 0.5 s for 60 s. |
| **2. `targetsQuery` & `targetKnowledge` across scripted `reveal`, HC transfer, and `forgetTarget`:** What age (`select 5`) does `targetsQuery` report for scripted `reveal`? What survives `setGroupOwner` to an HC and back? Does `forgetTarget` drop `G`/`U` and `targetsQuery` for the whole group immediately? | Governs `engine_undated` fallback, post-HC recovery, and mission `forgetTarget` compliance. | Dedicated + 1 HC. Fields: (a) `reveal 4` behind wall; (b) natural sight → wall → `setGroupOwner` to HC at +15 s and back at +30 s; (c) natural sight → wall → `forgetTarget` on leader vs member. Log `targetKnowledge` and `targetsQuery` on both server and HC every 0.5 s. |
| **3. Long extrapolation ceiling:** Beyond 12 s (`docs/research/engine_knowledge.md` stopped at 12.02 s, 48.9 m error), when does `targetKnowledge select 6` stop extrapolating a target that walked behind a wall? | Bounds how unreliable an uncorroborated/post-HC `engine_undated` point is at 30–180 s. | Extend `docs/research/probes/knowledge/walk.sqf` to 180 s; enemy turns behind pre-existing wall and stops at +15 s vs walks for 60 s. Log `targetKnowledge select 6` delta and true error every 2 s. |
| **4. Sight retest after 35–60 s hidden beyond 50 m:** Does Arma's hidden 20 s test loop randomize the phase of an information look, and does a 0.7 m step reliably beat a 0.25 m lean? Does enemy movement *while hidden* 30 s earlier trigger an immediate test on emergence? (`docs/research/sight_retest.md` tested up to 14 s hidden only.) | Sets information-look dwell time, step vs lean preference, and `missCount` validity beyond 50 m. | 12 lanes at 100 m. Open sight → close screen for 35, 40, 45, 50, 55, 60 s (half with enemy walking 3 m behind cover at +15 s then stopping). Emerge via lean (0.25 m), single step (0.7 m), or 1.5 m step. Measure seconds from `checkVisibility > 0.5` to renewed `targetKnowledge select 2`. |
| **5. Heard-shot distance cutoff & 360 s renewal:** At what exact distance (and weapon/silencer type) does hidden enemy fire stop setting `targetKnowledge select 2` (`docs/research/holds_and_places.md` saw it at 30 m and not at 150 m)? Does a heard shot at 300 s renew Arma's 360 s group flag? | Calibrates native vs relay acoustic separation and confirms when Arma's flags stay alive from gunfire alone. | Screened fields; unsilenced 5.56, 7.62, and silenced fire at 20, 40, 60, 80, 120 m (zero `VIEW`). Second arm fires once at +300 s after a prior sighting and watches flags through 450 s. |
| **6. Out-of-sight `setCaptive` and side change:** When an unseen known enemy becomes captive or switches to a friendly side, how soon do `targetKnowledge`, `targetsQuery`, and `findNearestEnemy` reflect it? | Confirms whether any native query leaks captives/friendlies after `bcombat_memory` evicts them. | 2 screened fields; open sight → close screen → `setCaptive true` (field 1) or `joinSilent` friendly group (field 2) at +10 s. Poll every 0.5 s for 30 s. |
