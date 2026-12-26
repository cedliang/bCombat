# What a place is worth when a routine can be used there: Gemini's design

**Unreviewed proposal.** Written by Gemini (neon, xhigh) on 26 December 2026, reading `master` at `0adbd219` without running anything. Nobody has checked it against the code or a run. Treat every statement as a claim to be tested, and its file and line numbers as of that commit. Filed for the builder who takes the work up. [Index](README.md)

**The question put to it:** What the comparison between staying and going weighs today, why five earlier tries at moving a soldier closed negative, a term for a usable routine at a place, the move it makes possible, and how to tell in a fight that the term did what it should.

---

## Summary for the coordinator

**Recommendation.** Price routine usability through one side-effect-free join query (`bcombat_fnc_corner_place_worth`, refactored out of `addons/main/lib/corner.sqf`) that evaluates a **safe staging spot** roughly `1.0–1.5 m` inside cover—never the `0.30–0.35 m` corner anchor whose aimed runs tripled hits taken—only for soldiers physically and legally able to execute the routine. Express that worth in **each comparison's own unit**:

1. **In cover selection** (`bcombat_fnc_cover_evaluate`, `addons/main/lib/cover.sqf`): up to **`+8` cover points** on `"fight"` and `"hold"` finalists (never `"evade"`), gated on `bcombat_fnc_corner_hope`, confirmed by a bounded probe, and **hard-zeroed** whenever another squad-known enemy sees the corner or staging spot. Pair it with multi-threat and unknown-arc exposure scoring (`~12` known / `~6–7` arc, using the shelter-refund pruning pattern so unmeasured finalists cannot win).
2. **In the blind-hold move** (`addons/main/lib/blind_hold.sqf`, `addons/main/lib/position.sqf`): price moving to a nearby routine-capable spot on the **blind-hold / `corner_choice` scale** (`~8–10` gross turn worth, discounted for arrival time, `-1.5 - 0.15/m` distance, and `-(1.20 + 0.015 * level)/m` multi-threat route exposure), **not** `bcombat_fnc_position_value`'s inflated 34-point scale. Fix two traps on `master` first: `bcombat_fnc_blind_offer` drops `stay` whenever any external offer is pushed, and `bcombat_fnc_corner_offer` checks remote spots against the old `holdAt` or skips bounds checks.
3. **First playable step behind `bcombat_dev_cover`:** Ship the cover-choice routine term alongside exposure scoring first, then a bounded blind-hold move for calm, halted or defensive AI-led soldiers (`3–12 m`, `<= 4 m` exposed, `10 s` dwell, `45 s / 3 m` reversal ban, `2`-leg cap, no `MOVE`-route detours, RED closing deferred).

**Three things most likely to go wrong:**
1. **Dying in holds or in transit** if corners win without flank-exposure pricing or if detours around walls are priced as unseen straight lines.
2. **Restless shuffling** if `stay` is dropped from `bcombat_fnc_blind_offer` or `position_value` (`~34`) competes raw against `corner_choice` (`~10`).
3. **Starving on Altis or lying on arrival** if pre-arrival checks omit `step_lane` to the anchor, or if the blind-hold move is judged on Altis before exterior house candidates and watching corners exist (84% of Altis holds are screened by distant houses).

---

## 1. What the comparison weighs today, term by term, and where each number comes from

On v1.30 `master`, "staying versus going elsewhere" is split across **two separate scales**—and a scale mismatch sits inside the voluntary comparison itself.

### A. Cover selection (`addons/main/lib/cover.sqf`, `addons/main/lib/utility.sqf`)

Used by reactive cover (`bcombat_fnc_evasive_cover` in `addons/main/lib/suppression.sqf`), standalone player-led Halt (`bcombat_fnc_halt_try` in `addons/main/lib/halt.sqf`), Contact Cover (`bcombat_fnc_contact_try` in `addons/main/lib/contact.sqf`), and to pick the one Halt destination that `bcombat_fnc_voluntary_shelter` then re-scores on scale B. Everything is in **cover points**:

| Term | Formula / values | Source in code | Origin of numbers |
| --- | --- | --- | --- |
| `base` | Soft `18`, hard low `45`, hard full `55` | `bcombat_fnc_cover_score` (`addons/main/lib/cover.sqf`) | Hand-calibrated utility anchors (`docs/decision_roadmap.md`). |
| `bonus` | `+20` `Stay`/`Continue`; `+8` outdoor sheltered approach (`1 m` back protected, incoming only); `+10` unanchored indoor roof | `bcombat_cover_stay_bonus` (`addons/main/lib/utility.sqf`), `bcombat_cover_approach_bonus`, `bcombat_fnc_building_position_eval` (`addons/main/lib/cover.sqf`) | Calibrated hysteresis and short-stop margin. |
| `travel` | `-1.0 * dist2D` | `bcombat_fnc_cover_score` (`addons/main/lib/cover.sqf`) | Base unit: 1 cover point = 1 m of open travel. |
| `exposure` | `-1.5 * max(0, dist2D - 14)` (incoming only) | `bcombat_fnc_cover_score` (`addons/main/lib/cover.sqf`) | Calibrated long-run deterrent (`-2.5/m` past `14 m`). |
| `direction` | `-2.0 * (1 - drive) * advanceDist + drive * (1.0 * min(progress, 10)` if `>0`, else `1.5 * progress)` | `bcombat_fnc_cover_score`, `bcombat_fnc_cover_drive` (`addons/main/lib/utility.sqf`) | Calibrated (`drive`: `1.0` ATTACK, `0.25` planned move, `0` still; multiplied by `1 - pressure`). |
| `vertical` | `-0.5 * abs(dz)` outdoor; `-4.0 * abs(dz)` building | `bcombat_fnc_cover_score` (`addons/main/lib/cover.sqf`) | Calibrated against stair climbing. |
| `slot` | `-0.25 * max(0, distToFormSlot - 8)` | `bcombat_fnc_cover_slot_cost` (`addons/main/lib/cover.sqf`) | Calibrated tie-breaker toward formation slot. |
| `path` | `+0.6 * shelteredMetres` (finalists, cap `4`, `len >= 3 m`, up to `6` FIRE rays at `1.2 m` height) | `bcombat_fnc_cover_path_term`, `bcombat_fnc_cover_evaluate` (`addons/main/lib/cover.sqf`) | Calibrated partial refund of `travel` (net `-0.4/m` sheltered). |
| `engage` | `+15` low/soft, `+5` full (`15 - 10` full discount); `"fight"`/`"hold"` only, finalists cap `4`, clear 2D friendly lane + `bcombat_fnc_cover_spot_engage_stance` (`Middle` or `Up`) | `bcombat_cover_fight_engage_bonus`, `bcombat_cover_fight_full_discount`, `bcombat_fnc_cover_evaluate` (`addons/main/lib/cover.sqf`) | Muzzle/eye heights `[0.17, 0.38]`, `[0.82, 1.05]`, `[1.30, 1.53]` measured in VR (`addons/main/lib/movement.sqf`); `+15`/`-10` calibrated so low firing cover (`60`) beats blind full (`55`) by `5 m`. |
| `press` | `drive' * (25 + 15 * bold + 10 * alert/100 + 10 * commit) - 80 * pressure` (`pressure`: `1` hit/request, else ramp over suppression `20..65`) | `bcombat_fnc_cover_press_terms` (`addons/main/lib/utility.sqf`) | Calibrated so full pressure (`-80`) always yields to any cover. |
| `smoke` | `goal - goal * delay/20 + open + q * (18 - open) - (q * 15 if line) - 8`, `q = exposure * motion * max(0, 7 - (delay - 1)) / 20` | `bcombat_fnc_cover_smoke_terms` (`addons/main/lib/utility.sqf`) | `7 s` of `20 s` grounded in stationary bloom/miss trials (comment in `addons/main/lib/utility.sqf`); `-8` switch cost calibrated. |

**What is missing on scale A:** `bcombat_fnc_cover_spot_engage_stance` tests only shooting *over* the spot itself, so every tall house corner or wall end scores **`0`** for `engage`. Furthermore, `bcombat_fnc_cover_collect` excludes enterable `House` objects from outdoor hard cover, and `bcombat_fnc_cover_eval_outdoor` keeps only one spot per object.

### B. Voluntary, blind-hold, and initiative comparison (`addons/main/lib/voluntary.sqf`, `addons/main/lib/position.sqf`, `addons/main/lib/blind_hold.sqf`, `addons/main/lib/corner.sqf`, `addons/main/lib/initiative.sqf`)

`bcombat_fnc_initiative_try` (and `bcombat_fnc_blind_try` when the soldier has no placed target of his own) pushes all rivals into **one** `_options` array and picks the highest score via `bcombat_fnc_utility_best` (`addons/main/lib/utility.sqf`, earlier entry wins ties):

| Option | Formula / values | Source in code | Origin of numbers |
| --- | --- | --- | --- |
| `continue` | `0` blind; `6 * (1 - seen/30)` if view without working fix; `13 + 4 * screen + (5 if fired < 3 s)` if working fix (`screen` `0..3` torso hits `<= 8 m`). Blind holders lose `-0.4 * blindSeconds`. `position_compare` adds a second `continue` at `18 - 2 * dt` if a recent view `< 5 s` matches. | `bcombat_fnc_initiative_try` (`addons/main/lib/voluntary.sqf`), `bcombat_fnc_blind_offer` (`addons/main/lib/blind_hold.sqf`), `bcombat_fnc_position_compare` (`addons/main/lib/position.sqf`) | `8 m` torso cut grounded in `docs/research/position_value.md`; weights calibrated in `docs/plans/voluntary_positioning_synthesis.md` and `docs/plans/blind_hold_return.md`. |
| `recover` | `level * (0.4 - 0.2 * bold)` (`0..40`); **zeroed to `0`** in `bcombat_fnc_blind_offer` once `bcombat_fnc_blind_may_leave` passes | `bcombat_fnc_initiative_try` (`addons/main/lib/voluntary.sqf`), `bcombat_fnc_blind_offer` (`addons/main/lib/blind_hold.sqf`) | Calibrated (`addons/main/lib/utility.sqf`). |
| `stay` (blind) | `8 * (1 - contact/30) - 0.4 * blindSeconds + (3 if look exists but resting)`; **omitted entirely** if `look` or any `bcombat_blind_offers` callback adds an option | `bcombat_fnc_blind_offer` (`addons/main/lib/blind_hold.sqf`) | Calibrated in `docs/plans/blind_hold_return.md` so a blind holder leaves after `~6 s` when his squad sees the enemy and he has no look. |
| `resume` | `4` on deferred `"threat lost"`; `4 + clamp(gap, 0, 7) + 0.3 * min(t, 12)` (`4.0..14.6`), with the `0.3` time term **zeroed** in `blind_offer` when any option is offered now | `bcombat_fnc_position_compare` (`addons/main/lib/position.sqf`), `bcombat_fnc_blind_offer` (`addons/main/lib/blind_hold.sqf`) | Calibrated (`docs/plans/voluntary_positioning_synthesis.md`, `docs/plans/blind_hold_return.md`). |
| `look` / rise / lean | `15 * (1 - age/30) [+ 6 * max(0, 1 - age/30)` on fresh landing`] - (3` Middle/lean or `5` Up`) - (4/3) * lost` (`lost` `0..3` torso points); `edge` walk `15 * (1 - age/30) - 9` | `bcombat_fnc_opening_choice` (`addons/main/lib/utility.sqf`), `bcombat_fnc_blind_look` (`addons/main/lib/blind_hold.sqf`) | `15` borrowed from `bcombat_cover_fight_engage_bonus`; `0.45 m` kneel drop and `12 s` look duration grounded in `docs/plans/blind_hold_return.md`. |
| `corner` (local `<= 2.2 m`) | `15 * share * (1 - 0.25 * age/30) - 3 - 0.2 * cells * (1 + wait/3) - 2 * dry + 0.55 * recover` vs `wait = 2 + recover`; if `wait > 5 s`, `share *= 0.6` and `wait = 0`. Fresh unsuppressed: **`~9.85–10.0`** (`~8.2` on report, `~6.5` at `30 s`). | `bcombat_fnc_corner_choice`, `bcombat_fnc_corner_blind_offer` (`addons/main/lib/corner.sqf`) | `share` (`0.93–0.99`), `cells` (`5/7/10`), and timing (`0.73–1.75 s`) measured in VR (`docs/research/step_and_corner.md` via `docs/plans/corner_routine.md`); sight-retest clock `[20, 10, 50]` measured in `docs/research/sight_retest.md` (not read directly, recorded in `AGENTS.md` §4). |
| `position` / `halt` / `contact` | `bcombat_fnc_position_value` over a `24 s` window: `eta = 1 + d/3.5 + delay`, `use = max(0, 1 - eta/24)`, `conf = max(0, 1 - (age + eta)/30)`. Sum of: `use * (34 Middle / 30 Up / 0 blind) * conf` + `use * (3 + 2 * screen)` − `use * (3 - screen) * (0.8 + level/25) * (pose != "")` − `1.5 - 0.06 * d` − `(1.20 + 0.015 * level) * exposed` − `4` if short-stop fails − `35` if reversal (`< 25 s, < 2.5 m`) + `0.3 * routeProgress` (`-6` for `position_end`; `-0.10 * contact_cost` for `contact`). | `bcombat_fnc_position_value`, `bcombat_fnc_position_moves`, `bcombat_fnc_position_end` (`addons/main/lib/position.sqf`), `bcombat_fnc_voluntary_shelter` (`addons/main/lib/voluntary.sqf`) | Calibrated in `docs/plans/voluntary_positioning_synthesis.md`. Speed (`3.5 m/s`) and building delay (`+2 s`) are rough guesses—later refuted by `docs/research/position_replay.md` (`2.2–3.9 s` even for `3–5 m` runs) and `bench_doorway` (`17–22 s` house entry, `docs/workpad/workplan.md`). |
| Other initiative | `fire` (`26` working, `16 - 2 * idx`), `suppress` (`7 + 4 * buddy + 2 * (1 - bold)`), `shift` (`9 + 3 * bold - 0.45 * d - (1.1 + 0.015 * level) * exposed - 4 * unscreened`), `advance` (`6 + 4 * bold`), `chase` (`10 + bold - 0.45 * age - 0.04 * min(d, 120)`), `handback` (`4`). | `bcombat_fnc_initiative_offer` (`addons/main/lib/initiative.sqf`), `bcombat_fnc_initiative_try` (`addons/main/lib/voluntary.sqf`) | Hand-calibrated. |

**Two concrete code defects on scale B that block our task:**
1. `bcombat_fnc_position_moves` hard-rejects every slot with `cover_spot_engage_stance == ""`, so a tall corner **cannot enter**; when zero static slots pass, `bcombat_fnc_position_end` sends the soldier `1.1 m` past the wall into bare open ground (`77%` exposure in `docs/plans/voluntary_positioning_synthesis.md`).
2. `bcombat_fnc_position_value` uses `_angle = 34` (up to **`+33.5`** for a fresh kneeling spot `6 m` away), whereas `opening_choice`, `blind_offer`, and `corner_choice` use `15` (**`+8` to `+12`**). Putting both raw into `_options` lets a `15 m` trip across open ground outscore a safe corner `1 m` away.

---

## 2. Why five earlier tries at moving a soldier to a better place closed negative, in one line each, and which of those reasons a routine removes

The five prototypes recorded in `docs/research/closed_contact_prototypes.md`:

1. **A bound along the route (`claude/advance_under_contact`)** — chosen only ~1 time per squad per fight (leaders stood in ~2 s pieces), and moving the leader left followers behind inside same-build noise.
2. **Cover ahead (`claude/cover_ahead`)** — forward cover rarely existed in 40 m scenes (6 of 136 non-forward moves), and at 20 m spacing it lost by a median 32 points to travel and the `-2/m` closer-to-threat penalty.
3. **Covering fire, both attempts (`claude/covering_fire`, `claude/covering_fire_volume`)** — attempt 1 found few eligible settled shooters and 170 m fire did not suppress the enemy; attempt 2 fired 0 times in 720 runs across 20 fights because 67 of 91 lines hit the shooter's own cover within 3 m (and put 1 round `0.73 m` from a squadmate).
4. **Long strides under Arma's alarm (`claude/alarm_strides`)** — only 19 of 152 leader stands qualified (nearly half had just fired), moving the leader did not pull followers (`+5–6 m` vs `+20–24 m`), and unbounded strides sent leaders `50 m+` ahead.
5. **Formation orders renewed under Arma's alarm (`claude/alarm_renewal`)** — only 9–12% of late-standing followers qualified, `doFollow` moved standing men no better than doing nothing (`0.49` vs `0.45`), and it braked 88% of walking men short.

Three newer negative trials bear directly on our move: **`bcombat_corner_aim`** (`docs/plans/corner_routine.md`) tripled hold hits (`0.058 -> 0.181`), two-thirds from other enemies while waiting `0.35 m` inside an edge; the **RED cover-to-cover trials** (`docs/workpad/workplan.md`, rows 20, 23, 29) doubled hits on partly-exposed trips (`0.13 -> 0.26`) and left wholly unseen arrivals hiding and firing `1.2` rounds; and the **exposure-seconds replay** (`docs/research/position_replay.md`) failed its stop rule because rifle fire suppresses enemies at `80 m` (`0.24x` hit rate) and hardly at `200 m`, while one horizon acted as an unstable switch.

**What a routine removes:**
- **Muted cover behind tall walls** (covering fire attempt 2's 67/91 blocked lines and RED trial 2's empty arrivals): stepping or leaning past his own edge turns tall hard cover into a firing position (`0.27 -> 0.39` hits dealt in `docs/workpad/workplan.md`, `0.24 -> 0.48` against squad-viewed enemies).
- **Scarcity of static firing slots** (`bcombat_fnc_position_moves`, blind-hold trace): a tall wall end or house corner no longer needs an over-the-top firing line to be worth going to.

**What a routine does NOT remove:**
- **Route stalls and leader-follower decoupling** (prototypes 1, 2, 4, 5): a routine does not move a `MOVE`-route squad across open ground.
- **Long-range suppression physics** (prototype 3, `docs/research/position_replay.md`): open crossings at `150–200 m` remain exposed regardless of routines.
- **Flank exposure while waiting or crossing** (`bcombat_corner_aim`, RED trial 1): solved only by staging deeper behind cover, pricing multi-threat/arc exposure, and bounding transit exposure.
- **Distant house screening on real maps** (`84%` of Altis village holds in `docs/research/holds_and_places.md`): a direct-line routine still finds no line where another building screens the enemy, until the watching corner (Stream H) plugs into the same join function.

---

## 3. The term: what "a routine can be used here" is worth, in the comparison's own unit, from what the soldier may know. How it is priced before he is there

### The join query between Stream H and Stream P

Add one side-effect-free query in `addons/main/lib/corner.sqf`: **`bcombat_fnc_corner_place_worth [_unit, _candASL, _threats, _area, _currentASL]`**, returning `[]` or `[worthData]` (`anchor`, `out`, `side`, `lean`, `reach`, `threat`, `age`, `mode`).

**Code trap to fix when factoring this out of `bcombat_fnc_corner_offer` (`addons/main/lib/corner.sqf`):** Today, calling `bcombat_fnc_corner_offer` with `_run = false` checks `anchor` and `out` within `2.9 m` of the soldier's *old* `holdAt` (rejecting any remote candidate), while calling it with `_run = true` skips `bcombat_fnc_corner_in_bounds` entirely! `bcombat_fnc_corner_place_worth` must instead check `anchor` and `out` within `bcombat_corner_catchment` (`2.2 m`) of `_candASL`, check `bcombat_fnc_corner_in_bounds` on both, check both inside `_area`, check `bcombat_fnc_corner_free`, and verify **`bcombat_fnc_step_lane`** from `_candASL` to `anchor` (confirming he can actually seat once he arrives).

### What the soldier may know (charter-compliant)

1. **Physical and legal eligibility first (zero rays):** Return `[]` immediately if the soldier cannot use the routine once there: `!call bcombat_fnc_corner_allowed`, `!bcombat_fnc_may_open_fire`, `bcombat_fnc_fire_locked_by_mission`, `bcombat_fnc_feature_locked ["TARGET", "AUTOTARGET"]`, `currentWeapon _unit != primaryWeapon _unit`, `ammo <= 0`, `bcombat_fnc_hop_wounded` (`hitLegs >= 0.5`), `isForcedWalk _unit`, `bcombat_fnc_body_claimed`, `bcombat_fnc_body_taken`, mission stance locked to `"Up"` or `"Down"`, or candidate off terrain (`abs(z - terrainZ) > 0.35`, matching `bcombat_fnc_corner_offer` and `bcombat_fnc_step_lane`). Until Stream H lifts `!is_player_led` in `bcombat_fnc_corner_judge`, player-led soldiers also return `[]` so they never pay for a routine they cannot run.
2. **Permitted threats only:** Accept the primary threat if placed by knowledge (never a fire bearing, `addons/main/lib/utility.sqf`), plus up to **3 freshest squad-viewed infantry enemies** from `bcombat_fnc_squad_eyes` and `bcombat_fnc_squad_view_age` (`addons/main/lib/blind_hold.sqf`) within `[10 m, weapon_max_range]`, age `< 30 s`, error `<= max(2, 0.2 * dist)`. Heard shots never count as a view (`docs/plans/blind_hold_return.md`). Use `_unit targets [true, 0]` (never a non-zero range, as it is **unverified** whether `targets [true, R]` filters by true or perceived distance). *(Charter note: `alive _enemy` in `bcombat_fnc_corner_threats` and `bcombat_fnc_perceived_contact` matches shipped convention; Q13 in `docs/workpad/workplan.md` defers unseen-death audits.)*
3. **Engine facts relied on (all recorded in the repository):**
   - Squadmates receive the spotter's `posASL` within `0.1 s` (`0.1 m` error), no sight time, nothing to other squads; flags drop at `360 s` without ageing `error`; `targetsQuery` retains dead squadmates' dates; non-owner `targetKnowledge` differs (`docs/research/holds_and_places.md`, `docs/plans/blind_hold_return.md`).
   - Moving enemies extrapolate after turning behind cover (`docs/research/engine_knowledge.md`, not read directly, recorded in `docs/workpad/workplan.md`), so `bcombat_fnc_position_evidence` stamps are preferred when present.
   - Beyond `50 m`, Arma retests sight only when `seconds + 10 * metres >= 20` (`AGENTS.md` §4, `docs/research/sight_retest.md`, not read directly).

### How it is priced before he is there (two-stage bounded cost)

`bcombat_fnc_corner_offer` costs `3.4 ms` mean (`10 ms` p95, `docs/plans/corner_routine.md`), so it must **never** run on raw candidates:

1. **Cheap sieve (`~0.06 ms`):** Run `bcombat_fnc_corner_hope [_unit, _candASL, _pointASL]` (`addons/main/lib/corner.sqf`; fails only 1 of 202 real corners while dropping most blind candidates). If the candidate carries a wall-end/corner tag (from Stream P's candidate work, building on `docs/workpad/proposals/cover_candidates_gemini.md`), test only the 3–4 offsets on its open side.
2. **Finalist confirmation (budget: max `2–3` finalists per solve, `1` voluntary search per machine per `diag_frameNo`):** Run `bcombat_fnc_corner_place_worth` (`_apart = 0.35`, `reach <= 2.2 m`) only on finalists that passed the sieve and lack a direct static firing stance.
3. **Flank veto at `anchor`:** Check `bcombat_fnc_corner_viewers` against squad-known threats at `anchor`. If a known threat who cannot see `_candASL` (or `_currentASL` for a blind-hold move) sees `anchor`, return `[]`—because `bcombat_fnc_corner_bid` will refuse to step there anyway (`"in view of another"`).
4. **Keep the destination at `_candASL`, never `anchor`:** Contradicting the older seating paragraph in `docs/workpad/workplan.md` ("his destination becomes its anchor"), `docs/plans/corner_routine.md` already proved that waiting `0.35 m` inside an edge triples hits taken (`0.058 -> 0.181`). The soldier moves to the deeper staging spot (`~1.0–1.5 m` inside) and `corner.sqf` steps him to `anchor` only for active turns.

### What it is worth in each comparison's own unit

#### 1. In cover selection (`bcombat_fnc_cover_evaluate`, cover points)

Only on `"fight"` and `"hold"` intents (never `"evade"`), and only when static `engage == 0`:

`R_cover = 8 * f_method * f_age * f_target * f_retest` (range `0` to **`+8.0`** cover points; **`0`** if flanked by any known squad threat):

- `f_method`: `1.0` if `lean` is clear (`0.75 s`, `5–7` cells), `0.85` if `step` only (`1.5–1.75 s`, `10` cells).
- `f_age`: `1 - 0.25 * (age / 30)` (matching `bcombat_corner_age_share` in `addons/main/lib/corner.sqf`).
- `f_target`: `1.0` for primary threat, `0.75` for a secondary squad-viewed enemy only.
- `f_retest`: `1.0` within `50 m`, `0.85` beyond `50 m` (Arma's sight-retest tax).

**Boundary check and reconciliation with exposure proposals:**
- Tall corner staging (`55 + 8 = 63`) beats a blind tall wall middle (`55`) by `+8` points (worth `~6–7 m` open run or `~12 m` sheltered run once arc is included) and sits `+3` above an unflanked low wall (`45 + 15 = 60`), reflecting that a tall corner hides him completely between bursts without forcing him to stand exposed over a low wall; if the low wall is `4 m` closer, the low wall wins.
- Update `bcombat_fnc_cover_move_bound` (`addons/main/lib/utility.sqf`) full-cover fight ceiling from `55 + 5 = 60` to `55 + 8 = 63` when `corner_allowed` is true; full `Stay` (`75`) still dominates at `drive = 0` (`75 >= 71`), so sheltered soldiers never bolt under fire.
- **Disagreeing with both exposure proposals:** `docs/workpad/proposals/exposure_term_codex.md` caps exposure at `-4` points (`-2.5` known / `-1.5` arc), which is too small to beat a `+8` routine term if a corner is flanked; `docs/workpad/proposals/exposure_term_gemini.md` caps at `-28` (`-18 / -10`), which risks long open sprints under fire. Build on Gemini's shelter-refund finalist pruning (so unmeasured finalists cannot beat penalized ones) and Codex's sector discount (avoiding double-charging a known threat in the arc), reconciled at **`-12` known / `-6` to `-7` arc**, plus the hard zero on `R_cover` when flanked: a single close flanker then swings the score by `~15` points, cleanly beating any corner bonus.

#### 2. In the blind-hold comparison (`bcombat_fnc_blind_offer`, `blind_hold` / `corner_choice` points)

Price moving to a candidate staging spot `p` in **`bcombat_fnc_corner_choice`'s exact unit** (where a local corner within `2.2 m` scores `~8.2–10.0`, `look` scores `<= 12`, `stay` scores `<= 8` decaying `-0.4/s`, and `resume` scores `4.0–14.6`):

`Score(move_to_corner, p) = use * V_turn(p) - 1.5 - 0.15 * d - (1.20 + 0.015 * level) * d_exp - deltaArc + advance_RED`

- `V_turn(p)`: best `step`/`lean` score from `bcombat_fnc_corner_choice` evaluated with **`_level = 0` (no recovery credit while walking!)**, `_dry = 0`, `_seen = squadViewAge + eta`, and conservative `_late` (`[0, 0]` within `50 m`; beyond `50 m`, `bcombat_corner_retest` could fire while he arrives behind cover and reset his clock—do not assume the walk buys a free retest).
- `eta = 1.5 + d / 3.0 + (3.0 if straight 0.85 m ray hits solid) + 0.5 * reach` (grounded in `docs/research/position_replay.md` arrival medians and `addons/main/lib/position.sqf` detour delay). `use = max(0, 1 - eta / min(24, holdTimeLeft))`.
- `deltaArc`: `0` to `2.0` points if `p`'s unknown-arc openness exceeds his current hold's.
- `advance_RED`: `0` in YELLOW (and in Step 1); later in RED, `+0.3 * clamp(distCloser, 0, 10)` (`<= +3.0`).

**Boundary checks (all at `squadViewAge = 4 s`, `V_turn = 9.5`, halted squad with no `resume`):**
- `6 m` sheltered (`d_exp = 0`, `eta = 3.5 s`, `use = 0.85`): `8.1 - 1.5 - 0.9 = 5.7`. At `1 s` blind, `stay` (`6.5`) wins (no instant twitch); at `6 s` blind, `stay` (`4.5`) loses and he moves.
- Same `6 m` with `3 m` exposed (`-3.6`): `2.1 < stay (4.5)` — he stays.
- Same `6 m` with a local corner `1.2 m` away (`9.5`): local corner wins (`9.5 > 5.7`).
- Same `6 m` at `level = 20`, `bold = 0.5`: `recover` (`6.0`) beats moving (`5.7`) — he recovers first.
- `14 m` sheltered (`eta = 6.2 s`, `use = 0.74`): `7.0 - 1.5 - 2.1 = 3.4` — loses at `6 s` blind (`4.5`), wins only after `10 s` blind (`2.9`) and `0 m` exposure.

**When Stream H adds the watching corner:** `bcombat_fnc_corner_place_worth` returns `"mode" = "watch"` with a lower gross value (matching `docs/workpad/proposals/watching_corner_gemini.md`'s watching score, `~6–7` in blind-hold units, `~4–5` cover points), with zero rewrite of Stream P's comparison.

---

## 4. The move: who may make it, how far, at what cost in exposure on the way, and what stops him going back and forth

### Who may make it

A soldier in an active cover hold without a view (`count _blind > 0` from `bcombat_fnc_blind_situation`, `addons/main/lib/blind_hold.sqf`) who passes every hard gate:

- **Permissions & ownership:** `bcombat_dev_cover`, `bcombat_allow_cover`, `bcombat_allow_initiative`, `call bcombat_fnc_corner_allowed`, `bcombat_fnc_is_ai_unit`, `local _unit`, `local group _unit`, `bcombat_fnc_is_in_detail_range`, `behaviour _unit == "COMBAT"`, `bcombat_fnc_can_reposition`, `bcombat_fnc_may_open_fire`, `!fire_locked_by_mission`, `!feature_locked ["COVER", "TARGET", "AUTOTARGET", "SUPPRESSION", "AUTOCOMBAT"]`, `!grenade_evading`, `!scout_active`, `!has_task`, `currentCommand _unit == "STOP"`, `bcombat_fnc_cover_owns_stop`, `bcombat_fnc_cover_at_hold`, `!cover_stop_pending`, `!cover_locked` (leaderless squads excluded: Arma drops `doMove`/`doStop`, `AGENTS.md` §4), `!is_player_led` (in Step 1; see Section 5), leader or `bcombat_cover_mode == 1`, `retained != "squad stopped"`.
- **Routine capability:** Rifleman with primary weapon and ammo, `!hop_wounded` (`hitLegs < 0.5`), `!isForcedWalk`, `!body_claimed`, `!body_taken`, stance free for `"Middle"`, `!bcombat_lof_blocked`, not in suppressive burst (`time >= bcombat_lof_suppress_until`).
- **Truly calm, blind, and without a local option:** `suppression <= 25`, `>= 2 s` since suppression, hit, and own fire; blind `>= 4 s` (gives local `corner_tick_ask` time to run first); not already `corner_seated` and no valid local corner in `"watch"`; no `look` (in-place rise) offered now; not a `"contact"` hold; `holdTimeLeft > eta + 3` (`bcombat_corner_time_left`).
- **Code note (`addons/main/lib/task.sqf`):** A waypointless leader who entered cover reactively (not via Halt) has `isNull _anchor && _priorMove isEqualTo []` so `_shouldHold` is false and he has no hold; leaders who halted via `halt.sqf` get `_anchor = _unit` and qualify.

### How far

- **Minimum travel:** `bcombat_halt_min_travel` (`3.0 m`). Closer than `2.2 m` belongs to `corner.sqf`; `2 m` native `doMove` orders drop short (`addons/main/lib/halt.sqf`).
- **Maximum travel & leash:**
  - **YELLOW / defensive waypoints:** up to **`12 m` in Step 1** (parameterised up to `15 m`), clipped to his formation-slot leash (`bcombat_blind_move_slot_radius = 15`, leader `10`, measurable up to `20 m` per maintainer decision 33), `<= 25 m` from `leader _unit`, and strictly inside `bcombat_fnc_can_move_to_cover` (so `HOLD`/`GUARD`/`SENTRY` radii hold). Both staging spot and corner `anchor`/`out` must lie inside the area.
  - **RED (future Step 2, waypointless or halted `SAD`/`DESTROY`):** up to `20 m`, clipped to `25 m` from a living squadmate with line of sight to the destination or `15 m` without (matching the maintainer's spacing rule in `docs/workpad/workplan.md` decision 12), `<= 50 m` from leader (`< 80 m` `task_rejoin` cutoff), and `>= 30 m` from any known enemy (`>= 15 m` in YELLOW).
- **Outdoor terrain only (`kind == 2`):** Indoor `buildingPos` slots take `17–22 s` (`bench_doorway`, `docs/workpad/workplan.md`) and `step_lane` refuses off-terrain floors (`> 0.35 m`, `addons/main/lib/step.sqf`).

### At what cost in exposure on the way

- **Multi-threat path sampling:** Run `bcombat_fnc_cover_path_term` (`addons/main/lib/cover.sqf`, every `4 m`, up to `6` samples at `1.2 m` height) against up to **4 clustered squad-known threats**; a metre counts as exposed if *any* cluster sees it.
- **Honest detour penalty:** Cast one `0.85 m` GEOM/FIRE ray from `_from` to `_candASL`. If blocked (must round an obstacle—which `docs/workpad/workplan.md` notes holds for 90–98% of next Altis covers), add `+3.0 s` to `eta` AND enforce a **`2.0 m` minimum exposure floor** so running around a wall is never priced as `0 m` exposed.
- **Hard exposure cap:** Refuse candidates with `d_exp > 4 m` in YELLOW (`> 2 m` if `level > 10`), and `> 6 m` in RED (`> 3 m` without active squad fire within `100 m` on the watching threat—per `docs/research/position_replay.md`, fire beyond `150 m` does not suppress).
- **Squad staggering (no planner):** Before offering an exposed move (`d_exp > 1 m`), count living local squadmates within `50 m` with `bcombat_fnc_cover_moving` true. If `>= 1` (squads `<= 5`) or `>= 2` (larger squads) is already moving, skip exposed moves this tick; unseen moves (`d_exp <= 1 m`) proceed.
- **Execution & preemption:** Dispatch through `bcombat_fnc_task_move_to_cover` (`addons/main/lib/task.sqf`) at `bcombat_task_prio_initiative` (`0`), keeping existing hop/route-hop/`doMove` delivery, `bcombat_fnc_position_travel_intact`, and `bcombat_fnc_position_diverted` (`addons/main/lib/predicates.sqf`, aborting `> 10 m` outdoor detours off-line by `> 5 m`). Incoming fire preempts at priority `100`.

### What stops him going back and forth

`bcombat_fnc_position_fresh` (`addons/main/lib/position.sqf`, one trip per personal sight stamp) breaks on squad sightings: a squadmate watching an enemy refreshes the clock continuously, while a blind holder has no own sight stamp. Replace it for blind-hold routine moves with **six explicit locks**:

1. **Keep `stay` in `bcombat_fnc_blind_offer`:** Fix `addons/main/lib/blind_hold.sqf` so only zero-transit local offers (`look`, local `corner`) omit `stay` and zero `resume`'s blind-time term—never a relocation move.
2. **Minimum dwell (`10 s`):** No blind-hold relocation within `10 s` of arriving at a hold.
3. **Hard reversal ban (`45 s`, `3.0 m`):** Refuse any destination within `3.0 m` of his current `holdAt` or any start/end recorded in `_episode get "history"` or `bcombat_position_trip` within `45 s` (tightening `bcombat_fnc_position_reversal`'s `25 s / 2.5 m`).
4. **Episode leg cap:** Hard cap of **`2`** routine moves per hold episode in YELLOW (`3` in RED), reset only by a new reactive hold or squad movement (unlike `bcombat_position_limit = 0` today).
5. **Fruitless-trip backoff:** `8 s` search cooldown per soldier, doubling (`16 -> 32 s`) if a routine move fails to arrive or yields `0` corner turns within `15 s` of arrival.
6. **Inherited episode origin & limits (`addons/main/lib/owner.sqf`):** Keep `bcombat_fnc_cover_claim_move`'s rule—a transfer keeps the original `area` centre (preventing slot drift in YELLOW) and original `limits` (`maxHold`, `anchorAt`), and reserves the destination in `bcombat_cover_blacklist`.

---

## 5. By combat mode and by what the squad is doing

Orders come first, then formation, then initiative (`AGENTS.md` §1). Every spatial and mode limit is a hard gate before scoring.

### By combat mode (`combatMode group _unit` and `unitCombatMode _unit`)

| Combat mode | Routine term in cover choice | Blind-hold move to a routine |
| --- | --- | --- |
| **`BLUE` / `GREEN`** (`!may_open_fire`) | **`0`** (disabled) | **Forbidden.** Stay hidden. |
| **`YELLOW`** (keep formation) | Active on `"fight"` / `"hold"` (never `"evade"`). | **Better place near slot only:** `advance_RED = 0`, travel `3–12 m` (measurable to `15 m`), within slot leash (`15 m`, measurable to `20 m`; leader `8–10 m`), `<= 25 m` from leader, `>= 15 m` from known enemies. |
| **`RED`** (engage at will) | Active on `"fight"` / `"hold"`. | **Deferred to Step 2** (same as YELLOW in Step 1). In Step 2: travel `<= 20 m`, buddy-LOS leash (`25 m` visible / `15 m` screened, `<= 50 m` from leader), `>= 30 m` from known enemies, modest `advance_RED` (`<= +3.0`) only when waypointless or halted on `SAD`/`DESTROY` and only to a routine-capable hard cover. Require `currentCommand == "STOP"` (do not compete with active `ATTACK` travel, which forces slow `moveTo` with `+8 s` lag, `addons/main/lib/task.sqf`). |

### By what the squad is doing (`bcombat_fnc_group_get_waypoint`, `bcombat_fnc_group_halt_state`, `addons/main/lib/movement.sqf`)

| Squad state | Routine term in cover choice | Blind-hold move to a routine |
| --- | --- | --- |
| **No active waypoint (`_done`), halted** | Active. | **Primary target:** YELLOW and (Step 2) RED rules above. |
| **`HOLD` / `GUARD` / `SENTRY` waypoint** | Active, clipped to waypoint area. | **YELLOW rules only** (even in RED—no closing outside area), clipped strictly so staging spot, `anchor`, and `out` all stay inside the waypoint radius (`bcombat_fnc_can_move_to_cover`). Note: `bcombat_fnc_cover_claim_move` (`addons/main/lib/owner.sqf`) currently creates `episode` only for `_done` or `"MOVE"`, so Step 1 must also create `episode` for `HOLD`/`GUARD`/`SENTRY` holds clipped to the waypoint area. |
| **`SAD` / `DESTROY` waypoint** | Active. | Only while **halted** (`group_halt_state` true), clipped to waypoint radius (or `bcombat_targeting_max_distance` when radius `0`, `bcombat_fnc_unit_can_inspect_pos`), releasing immediately on `"squad moving"`. |
| **Active `MOVE` waypoint** | Active on `"fight"` cover (zero extra moves). | **Forbidden.** On a live `MOVE` route, a blind holder uses a local corner (`<= 2.2 m`), rises in place, or `resume`s his squad; secondary relocation delays the route and blocks COMBAT hand-back (`addons/main/lib/combat_order.sqf`, not read, behaviour recorded in `addons/main/AGENTS.md`). |
| **Non-combat waypoints (`GET IN`, `UNLOAD`, `LOITER`, …)** | Disabled (`can_move_to_cover` false). | **Forbidden.** |
| **Player-led squad (`is_player_led`)** | Active once Stream H enables player-squad routines (maintainer decision 32), under `bcombat_allow_player_group_cover` and `player_order_free`. | **Excluded in Step 1.** Player subordinates get routines where they stand via Stream H; autonomous relocation waits for dedicated player-order testing (and would apply only under opted-in player Halt). |
| **Leaderless squad (`is_leaderless`)** | Disabled for voluntary moves (`cover_locked` holds reactive cover only). | **Forbidden** (`AGENTS.md` §4). |

---

## 6. How to tell in a fight that the term did what it should: the counts, and what a wrong weight looks like

Use the existing funnel in `addons/main/lib/action.sqf` (`WIN`, `OPEN`, `LEG`, `CLOSE`, `EFF`, `HOLD`, `HTRY`, and `corner hold`/`corner seat`/`corner turn`) plus observer v4 (`BTF_ACTEFF` and hit attribution by primary / squad-known / unknown shooter, as designed in `docs/workpad/proposals/exposure_term_codex.md` and `exposure_term_gemini.md`).

### Counts to report

**1. Cover-choice routine term (A/B with exposure and candidates equal on both arms, isolating `bcombat_cover_routine_worth`):**
- *Funnel:* Fight/Halt solves with `>= 1` finalist passing `corner_hope`; finalists probed; confirmed vs vetoed (`flanked`, `taken`, `step_lane`, `out of bounds`, `budget`); **choice flips** (winner changed by the routine term, split by replaced class: blind wall middle, indoor house, low wall, `Stay`).
- *Arrival & safety:* arrival rate, median seconds to `near2` and arrival, `CLOSE.hits` during runs, `protectedLanding` / `protectedAfter` (`+3 s`), `openTo / knowers` at `+3 s`, and hits in the first `8 s` of the hold split by shooter knowledge category.
- *Downstream conversion:* share of flipped holds reaching `corner hold` stages (`no corner` -> `not seated` -> `no turn` -> `turns`), rounds fired in turns, and hits dealt per hold.

**2. Blind-hold move to a routine (in-fight coin toss over 48 fights on Altis town, `close_free`, and `broken_ground`, measuring 30 s after the toss, plus a harm panel):**
- *Funnel (`WIN` / `HTRY`):* blind comparisons searched; refusals by reason (`local corner`, `local look`, `route`, `dwell/leg cap`, `exposed`, `flanked`, `reversal`, `no candidate`); `move_to_corner` wins vs `stay`/`recover`/`resume`.
- *Execution (`OPEN`/`CLOSE`):* hop vs route-hop vs `doMove` share, arrival rate, median arrival seconds, abandons by reason, hits taken during transit.
- *Effect (`EFF` + next hold's `corner hold` + 30 s window):* protected at arrival/`+3 s`; **conversion from arrival to corner seat -> turn -> `>= 1` round** and seconds from move choice to first round; hits dealt (self and squad), hits taken (transit, hold, and turns separately), deaths, blind seconds, and oscillation counts (returns within `3 m` in `45 s`, or `>= 2` legs with `0` rounds).

### What a wrong weight looks like

| Pattern in the counts | Diagnosis | Adjustment |
| --- | --- | --- |
| `< 5%` of Fight/Halt choices flip, or `move_to_corner` loses to `stay` in `> 85%` of clean sheltered chances after `8 s` blind | Routine worth **too low** (or candidates absent) | Check candidate pool first; if sheltered corners lose narrowly, raise `R_cover` (`8 -> 10`) or cut blind-move switch cost (`1.5 -> 1.0`). |
| `CLOSE.hits` during runs up `> 15%`, median `near2` slower `> 0.3 s`, or arrival share down `> 4 pp` without matching hits dealt | Routine worth **too high** vs travel/exposure | Lower `R_cover` (`8 -> 5–6`), raise exposed-travel charge (`1.20 -> 1.60/m`), or tighten hard exposure cap (`4 m -> 2 m`). |
| High arrival and `corner` seats, but hold hits (`0–8 s`) from *other* enemies rise (`openTo / knowers` up) | Exposure term **too weak** vs routine term, or staging too close to edge | Keep `R_cover` hard-zeroed on known flankers, raise `E_known`/`E_arc`, verify staging sits `>= 1.2 m` inside shadow. |
| High move arrivals, but `< 35%` convert to corner seats/turns (`"no corner"` / `"no line"` / `"taken"` on arrival) | Pre-arrival forecast **too optimistic** | Require `step_lane` to `anchor`, tighten `f_age`/detour penalty, cap distance shorter (`12 m -> 9 m`). |
| `covUseSh` drops on broken ground (low walls abandoned) or `aSustStp` rises / `aFwdM` falls on routes | Routine worth **too high** vs static `engage` (`+15`) or leaking onto `MOVE` routes | Cut `R_cover` to `5–6` (below low-wall `60`), verify `MOVE`-route gate blocks relocation. |
| `> 20%` of movers take `>= 2` fruitless legs or return within `3 m` in `60 s` | Hysteresis **too weak** | Raise switch cost (`1.5 -> 2.5`), dwell (`10 -> 15 s`), or cut YELLOW leg cap to `1`. |
| `ftP99` up `> 5 ms` or `simWall < 0.98` | Probe cost too high | Lower finalist probe cap to `2` and confirm 1-search-per-frame machine cap. |

---

## 7. The first playable step, behind `bcombat_dev_cover`, and what would close the idea

### Disagreements with `docs/workpad/workplan.md`

1. **A5's seating section ("when the cover is chosen, his destination becomes its anchor") is refuted and must not be revived.** `docs/plans/corner_routine.md` proved waiting `0.35 m` inside an edge triples hits. Cover choice and blind-hold moves must land at a safe staging spot (`~1.0–1.5 m` inside, within `2.2 m` catchment) and let `corner.sqf` step to the edge only for turns.
2. **Putting the blind-hold move in `position.sqf` without resolving its scale clash with `blind_hold.sqf` will misfire.** `position_value` (`~34`) and `blind_offer`/`corner_choice` (`~10`) are on different scales, and `bcombat_fnc_blind_offer` drops `stay` when any external option is pushed. Fix `blind_offer` and price the routine move on the `blind_hold` scale.
3. **Do not close the blind-hold move on Altis before watching corners (Stream H) and exterior house candidates (Stream P) exist.** With `master`'s candidates and direct-line corners alone, 84% of Altis holds are screened (`docs/research/holds_and_places.md`); testing relocation before those two land will mostly measure candidate scarcity.
4. **Unlike `docs/workpad/proposals/cover_to_cover_no_order_gemini.md`, do NOT absorb `halt.sqf`, retire `position.sqf`, or touch `contact.sqf` in this step.** Keep the first build small, reversible, and zero-change when `bcombat_dev_cover` is off.

### Smallest playable first step (behind `bcombat_dev_cover`)

Re-register the single dev feature **`bcombat_dev_cover`** in `addons/main/config.sqf` (default `false`; update `tools/test_harness/bcombat_test.VR/tests/test_settings_init.sqf`, not read, as noted in `docs/workpad/proposals/exposure_term_gemini.md`), with two script variables for A/B isolation: `bcombat_cover_routine_worth = true` and `bcombat_blind_move_routine = true`.

1. **Join query (`addons/main/lib/corner.sqf`):** Extract `bcombat_fnc_corner_place_worth` from `bcombat_fnc_corner_offer` with candidate-relative catchment, `corner_in_bounds`, `_area` check, `step_lane` to `anchor`, and `corner_viewers` flank check at `anchor`.
2. **Cover-choice term (`addons/main/lib/cover.sqf`, `addons/main/lib/utility.sqf`):** On top of Stream P's exposure scoring (and exterior house / wall-end candidates once merged), run `corner_hope` + bounded `corner_place_worth` (cap `2–3` finalists) for `"fight"`/`"hold"` blind finalists and add `R_cover` (up to `+8`, term `"routine"` in `terms`), updating `bcombat_fnc_cover_move_bound`.
3. **Blind-hold move (`addons/main/lib/blind_hold.sqf`, `addons/main/lib/position.sqf`, `addons/main/lib/owner.sqf`, `addons/main/lib/voluntary.sqf`):**
   - Fix `bcombat_fnc_blind_offer` so travel offers keep `stay` alive and do not zero `resume`'s blind-time urgency.
   - Allow `bcombat_fnc_cover_claim_move` to create `episode` on `HOLD`/`GUARD`/`SENTRY` holds (clipped to waypoint area).
   - Add `bcombat_fnc_blind_routine_move` (called after `blind_offer`, before `utility_best`, skipping `position_moves` when a routine move is offered so the `34`-point scale cannot hijack it): calm AI-led blind holders (`>= 4 s` blind, no local `corner` or `look`, waypointless halted or `HOLD`/`GUARD`/`SENTRY`, `currentCommand == "STOP"`), `3–12 m` travel (`15 m` slot leash, script-configurable to `20 m`), `<= 4 m` exposed against squad-known clusters (`2 m` detour floor), dwell `10 s`, reversal `45 s / 3 m`, leg cap `2`, `1` search per frame on machine, dispatched via `bcombat_fnc_task_move_to_cover` at priority `0`.
4. **Verification (one pass of the suite with HC per maintainer decision 39):** Add focused VR tests for switch-off identity, cover-choice flip (wins Fight/Halt, loses Evade, zeroed when flanked/wounded/hold-fire/out-of-bounds), blind-hold move (takes sheltered corner, refuses exposed street, yields to local corner/`MOVE` waypoint/orders/locks/HC transfer, stops oscillating), then run the coin toss and town A/B.

### What is deliberately left out

- RED cover-to-cover closing (`advance_RED`, `20 m` trips, buddy-LOS leash, interrupting `ATTACK`).
- Active `MOVE`-route relocation and short route rushes.
- Autonomous relocation for player-led squads and leaderless squads.
- Absorbing `halt.sqf`, `contact.sqf`, or rewriting static-slot `position_value` / `position_end`.
- Watching corners, 2–3 minute memory, and the low-top routine (Stream H, which will plug straight into `bcombat_fnc_corner_place_worth`).
- Indoor `buildingPos` targets and off-terrain floors.

### What would close the idea

- **Close the cover-choice routine term** if, with town candidates and exposure present: it flips `< 5%` of Fight/Halt choices or raises corner turns per hold by `< +3` pp; OR `< 40%` of flipped holds actually seat a corner on arrival; OR `CLOSE.hits` during runs rise `> 15%` / hold hits (`0–8 s`) rise with 95% CI above `0` without a larger rise in hits dealt.
- **Close the blind-hold move** if, in the 48-fight (or 96-fight) coin toss: hits taken or deaths in `30 s` rise with 95% CI above `0` without a larger rise in hits dealt (self + squad); OR arrived moves convert to a corner turn with `>= 1` round in `< 20%` of arrivals and deal no more hits; OR `> 20%` of movers oscillate (`>= 2` fruitless legs or return within `3 m`); OR `ftP99` rises `> 5 ms` / `simWall < 0.98`. Do **not** close the move solely for low offer counts on Altis until Stream H's watching corner feeds `bcombat_fnc_corner_place_worth`.
