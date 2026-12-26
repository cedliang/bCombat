# The next round of work: Gemini's second opinion

**Unreviewed proposal.** Written by Gemini (neon, xhigh) on 26 December 2026, reading `master` at `bcd22aca` without running anything. Nobody has checked it against the code or a run. Treat every statement as a claim to be tested, and its file and line numbers as of that commit. Filed for the builder who takes the work up. [Index](README.md)

**Read by the coordinator on 26 December.** Confirmed by reading `master`: enterable houses are left out of outdoor cover and long walls' spots are inset 1.5 m from their ends (`bcombat_fnc_cover_collect`, `bcombat_fnc_cover_eval_outdoor`); "stay" under fire begins a hold only where a walk of the mod's own was under way, which is narrower than the text says; a follower retained as "squad stopped" and every soldier of a player's squad are barred from the routines (`bcombat_fnc_raise_in_cover_free`); the command list there names `STOP` and `ATTACK` only. Everything else is unchecked, the figures quoted from the records included.

**The question put to it:** An independent second opinion on the round proposed in the [work plan](../workplan.md#the-next-round-proposed-26-december) and on the direction behind it: whether the diagnosis of why the corner routine is rare is right, the maintainer's three ideas one by one, the order, one alternative shape for the round, the deferred items, what the aim needs that nobody has named, and five questions for the maintainer.

---

## Summary for the coordinator

The goal — squads in semi-dense towns fighting routinely from corners through individual choices — fits the charter, and the work plan is right to keep every routine inside an owned cover hold and to start with real-ground measurement (`A7`, `C5`). **However, the proposed diagnosis and build order miss the main structural reasons corners are rare on Altis and start with the riskiest decision (`B6`) instead of the highest-yield bottleneck (`cover` candidate generation + `B7` + in-place holding).**

**Recommendation.** After the release (gated on a real Zeus/ACE/modded-weapon playcheck first), run `A7`+`C5` widened to audit exterior house corners, standoff failures, and a stale-memory sight-retest probe. Next, ship **one unified candidate-and-worth pass** (`cover` exterior house corners + wall ends + `B7` exposure/routine scoring) together with **in-place cover holds** (pulling the cheap half of Idea 1 out of `B4`) and a **single perception-memory layer** (`B5`). Defer `B6` (information looks) until the staleness and sight-retest probes justify it, consolidate `B8` into `addons/main/lib/position.sqf` rather than building a parallel mover, and keep `B4` and `B3` deferred until urban fights show what remains missing.

**Three things most likely to go wrong:**
1. **Building `B7`/`B8` while `bcombat_fnc_cover_collect` still excludes every enterable house from outdoor cover** — soldiers in Altis towns literally cannot choose exterior house corners today, so better scoring will have few corners to score.
2. **Peeking blindly on 2–3 minute memories (`B6`) into Arma's 20 s sight-retest window (`docs/research/sight_retest.md`)** — beyond 50 m a brief step out can stay blind to a still ambusher while getting shot, or bob mechanically after contact ends.
3. **Scaling corners to whole squads without lane-of-fire deconfliction, `"squad stopped"` fixes, and frame budgeting** — seated squadmates will stack into each other's firing lanes, stall behind a holding leader, and push Altis servers past their 60 fps ceiling.

---

## 1. Is the diagnosis right?

The work plan (`docs/workpad/workplan.md`, "The next round, proposed 26 December") gets the headline numbers right: holds are short and few, `bcombat_corner_aim` is off because aiming at a corner cost men, only 11% of Altis village holds have an edge showing the enemy (`docs/research/holds_and_places.md`), and low walls lack a routine. **But the diagnosis misses four code-level causes of rarity and misweighs two others.**

### What the work plan misses

1. **The cover collector cannot propose exterior corners of enterable houses, and steers away from wall ends.**
   In `addons/main/lib/cover.sqf`, `bcombat_fnc_cover_collect` sends enterable houses (`buildingPos 0 != 0`) exclusively to `bcombat_fnc_building_position_eval` (interior slots only). Its outdoor hard-object pass queries `nearestTerrainObjects` for `["ROCK", "ROCKS", "WALL", "FENCE", "TREE", "SMALL TREE", "HIDE"]` (omitting houses and buildings) and filters `_p nearObjects ["Static", _r1]` with `!(_x isKindOf "House") || { ((_x buildingPos 0) select 0) == 0 }`. A soldier taking cover in Kavala or Sofia **can never choose the outside corner of an enterable house**. Worse, `bcombat_fnc_cover_eval_outdoor` enforces `_endMargin = 1.5` m on walls `>= 5` m (clamping candidates away from ends), samples blocky objects radially behind their centres (`[0, 30, -30]`), and collapses each of the 16 nearest objects to one winning slot before any routine check runs. Even with `B7` built, the corner routine will stay starved unless candidate generation changes.

2. **The corner recogniser itself rejects ~16–20% of real-map corners for a lean standoff a step does not need, plus every raised slab/porch and every `< 10` m fight.**
   In `addons/main/lib/corner.sqf`:
   - `bcombat_fnc_corner_at_edge` always pushes the anchor back to `bcombat_corner_standoffs` (`[1.3, 1.6, 1.9]` m) so a kneeling lean has `1.2` m clearance (`bcombat_corner_lean_free`), even though `docs/research/step_and_corner.md` confirmed stepping out works from `0.5` to `1.6` m from the wall. In `docs/research/probes/real_ground/README.md`, `"no edge at the standoff"` accounts for **16% (Sofia), 17% (Kalochori), and 20% (Kavala)** of chosen-cover corner failures — and sitting 1.3 m back instead of 0.7 m also narrows the hidden arc behind the edge, directly worsening the flanking-enemy problem recorded in `docs/plans/corner_routine.md` ("Why the aimed run lost").
   - `bcombat_fnc_corner_offer` and `bcombat_fnc_step_lane` (`addons/main/lib/step.sqf`) reject any spot more than `0.35` m off `getTerrainHeightASL` (`"off terrain"`), and `bcombat_fnc_corner_find` snaps every sample to terrain height. Porches, raised door steps, stone terraces, and balconies are all dropped (`11%` of direct runs in Sofia failed `"off terrain"` in `docs/research/probes/real_ground/README.md`).
   - `bcombat_fnc_corner_threats` drops enemies closer than `bcombat_corner_nearest = 10` m, excluding close urban corner fights.
   - A small bug in `addons/main/lib/predicates.sqf`: `bcombat_fnc_raise_in_cover_free` checks `currentCommand _unit in ["STOP", "ATTACK"]`, omitting `"ATTACKFIRE"` and `"ATTACK AND FIRE"` even though `bcombat_fnc_corner_commands` (`corner.sqf`) and `bcombat_fnc_in_engine_attack` (`predicates.sqf`) accept all three.

3. **Two common "already in cover" paths never create a hold, so `bcombat_fnc_corner_consider` never runs.**
   `bcombat_fnc_corner_consider` is called only from `bcombat_fnc_cover_hold_begin` (`addons/main/lib/owner.sqf`). Yet:
   - When `bcombat_fnc_evasive_cover` (`addons/main/lib/suppression.sqf`) chooses `"stay"` (the soldier is already behind cover under fire), it writes `bcombat_cover_meta` and `bcombat_evasive_cover` and **creates no hold**.
   - When `bcombat_fnc_halt_try` (`addons/main/lib/halt.sqf`) runs on a halted soldier already behind a wall or within `bcombat_halt_min_travel = 3` m of a corner, `bcombat_fnc_cover_collect`'s close-cover veto (`bcombat_fnc_unit_in_cover`) or the 3 m floor refuses the move — again **creating no hold**.

4. **The 84% second-house occlusion on Altis is a geometric ceiling, not just a missing trigger.**
   In `docs/research/holds_and_places.md`, **56%** of kneeling Altis village holders have a cover end within 2.5 m, but **84%** have *another house or enemy cover* screening the enemy's believed point — leaving only **11%** with a clear line from the edge to that point. Both `bcombat_fnc_corner_hope` and `bcombat_fnc_corner_at_edge` (`corner.sqf`) demand an unobstructed line all the way to the enemy's believed point. On VR maps, isolated walls make that true half the time; in real towns, it filters out four fifths of cover ends.

### What the work plan weighs wrongly

- **Overweights low-top cover (`A8`) for the urban problem.** Prone-behind-low-cover (`Q9`, `bcombat_fnc_cover_held` in `addons/main/lib/utility.sqf` + `bcombat_fnc_stance_set` in `addons/main/lib/suppression.sqf`) is a huge issue in open country and the 200 m ambush (38–41% of covers in walled fields and rocky slopes can be fired over, `docs/research/probes/real_ground/README.md`), but only **8–9%** of Altis village holds are behind a low top (`docs/research/holds_and_places.md`; 82–85% hide a man standing).
- **Underweights the funnel loss *after* a corner is found.** In the 96-fight coin trial (`docs/plans/corner_routine.md`), corners were found 2,886 times yet soldiers only set off 733 times (~25%). The single largest blocker was `"no turn worth it"` (2,908 counts), driven by `bcombat_fnc_corner_choice` + `bcombat_fnc_corner_due` (waiting on suppression or Arma's 20 s sight-retest penalty), plus `not permitted` (1,001) and `taken` (412 of 5,767 looks in `docs/plans/corner_known_enemies.md`).
- **Overlooks that `addons/main/lib/position.sqf` already implements a blind-hold mover that fights the corner routine.** `bcombat_fnc_position_moves` rejects tall corners (requiring an immediate firing stance at the spot), falls back to `bcombat_fnc_position_end` (walking `1.1` m *past* the edge into the open), and scores on a 0–43 scale (`bcombat_fnc_position_value`) inside the same `bcombat_fnc_initiative_try` (`addons/main/lib/voluntary.sqf`) where `bcombat_fnc_corner_choice` scores 8–10 points.
- **Does not mention player-led squads.** `bcombat_fnc_raise_in_cover_free` (`predicates.sqf`), `bcombat_fnc_corner_judge` (`corner.sqf`), and `bcombat_fnc_squad_contact` (`addons/main/lib/blind_hold.sqf`) all exclude `is_player_led`. If the maintainer plays as a squad leader, none of his own squad ever use the corner routine.

---

## 2. The maintainer's three ideas, one by one

### Idea 1: Soldiers near a corner without a hold make use of it

- **Strongest form inside the charter.** Agree with the work plan that a routine must run under an owned hold (invariant 4, `lib/owner.sqf`), never ownerless. Disagree with deferring all of Idea 1 to `B4`. The strongest, lowest-risk form is **in-place hold admission** (within step catchment, no cover-to-cover run needed): when a soldier is stationary in `COMBAT` (`velocity < 0.5`), free of tasks and movement orders (`bcombat_fnc_owner_may_act` at initiative priority for `"move"`, respecting `can_move_to_cover`, waypoint bounds, and formation leash), and perceives a hostile threat that a corner or low-top routine right beside him can engage, he claims a normal bounded cover hold *in place* (`bcombat_fnc_owner_move_order` `"STOP"` + `bcombat_fnc_cover_claim_move` + `bcombat_fnc_cover_hold_begin`). This immediately closes the `"stay"`-under-fire gap (`suppression.sqf`), the already-covered-at-halt gap (`halt.sqf`), and the post-hold soldier still standing beside his corner — strictly requiring a perceived/remembered threat (never hugging corners without contact) and yielding immediately to `CommandChanged` and formation movement.
- **Largest risk.** **Re-stalling squads on `MOVE` waypoints and blocking `COMBAT` hand-back.** Any `"move"` claim blocks both `bcombat_fnc_can_stride` (`addons/main/lib/stride.sqf`) and `bcombat_fnc_combat_order_wait` (`addons/main/lib/combat_order.sqf`). In `docs/research/closed_contact_prototypes.md`, moving leaders pause for ~2 s at a time; admitting in-place holds during brief transit pauses will pin moving squads to walls and prevent them from handing `COMBAT` back after contact ends.
- **Must measure before building.** On `bench_teamfight_altis` and `bench_close_fight` (`close_free`, `close_attack`), count stationary `COMBAT` soldier-seconds with no `"move"` claim within `2.5` m of a valid corner, split by origin: (a) chose `"stay"` under fire, (b) halted squad (`bcombat_fnc_group_halt_state` true), (c) just released from a hold, (d) brief pause on an active `MOVE` route. Measure what settle threshold (e.g., halted/no-waypoint only, or `>= 3` s stationary) captures urban fighters without catching transit pauses.

### Idea 2: Low-suppression information looks from a corner using a 2–3 minute memory

- **Strongest form inside the charter.** Split cleanly into two pieces:
  1. **Unified dated perception memory (`B5`)** wrapping Arma's 360 s squad knowledge (recorded in `docs/research/holds_and_places.md`, engine 2.22.154089), squad view stamps (`bcombat_fnc_squad_view_age` in `blind_hold.sqf`), and heard-fire bearings (`bcombat_fnc_get_fire_bearing` in `addons/main/lib/geometry.sqf`), returning `[source, age, point, uncertainty]` where uncertainty grows with age so a 120 s-old position can never be misread by firing/suppression code as a 2 m fix.
  2. **Sector-information peek (`B6`)** — gated on low suppression (`<= 15–20`), no living squadmate holding a fresh view of that threat/sector (using `squad_view_age`, already approved on 25 December), and a clear lane from the outer spot toward the remembered direction. When he looks and sees an enemy, Arma propagates the sighting to the whole squad within `0.1` s (recorded in `docs/research/holds_and_places.md`). When he sees nobody, his per-soldier dry-look backoff grows steeply so he does not bob on a timer. Beyond 50 m, prefer a **step** (or a larger displacement from deeper behind cover) over a lean to earn more credit on Arma's sight-retest clock (`docs/research/sight_retest.md`).
- **Largest risk.** **The sight-retest trap combined with stale-target ambush risk.** Two engine facts recorded in this repo collide here:
  - Beyond 50 m, Arma retests sight only when `seconds_since_last_test + 10 * metres_moved >= 20` (`docs/research/sight_retest.md`). A lean moves `0.25–0.30` m (2.5–3 s credit); a step from `0.35` m inside to `0.30` m outside moves `~0.65` m (6.5 s credit). If Arma kept running its 20 s test silently while the soldier hid for 60–180 s (so the script does not know the phase of Arma's clock — **unverified**), a "brief" 2 s step out beyond 50 m can look straight at a still ambusher, stay completely blind to him, and take fire from a watching enemy (who hit stepping soldiers 17–26 times/minute in `docs/research/step_and_corner.md`).
  - `targetKnowledge` keeps a frozen coordinate with error `0.02` for 360 s even after the enemy moves 20+ m (recorded in `docs/research/holds_and_places.md`). Stepping out repeatedly at 2-minute-old ghosts will look artificial in play and keep squads locked in `COMBAT` long after a skirmish is over.
- **Must measure before building.**
  1. **Engine probe (unverified today):** After a soldier hides behind cover for 30, 60, and 120 s from a still enemy at 80–120 m, how long does a `0.65` m step out vs a `1.5–2.0` m step from deeper behind cover take to produce a `targetKnowledge` sighting? Does stepping out from `~1.3` m inside to `0.4` m past the edge (`~1.7` m displacement = `17` s credit) reliably trigger near-instant spotting where a `0.65` m step from the seated anchor fails?
  2. **Staleness base rate in fights (`bench_teamfight_altis`, `bench_close_fight`):** At 15, 30, 60, 120, and 180 s after a squad's last sighting of an enemy, how often is *any* enemy actually in line of sight from a nearby corner's outer spot, and how often does a watching enemy already have a line to that spot?

### Idea 3: From a safe blind hold to a nearby place with a routine

- **Strongest form inside the charter.** **Do not build a new mover beside `addons/main/lib/position.sqf`.** Extend the existing blind-hold comparison (`bcombat_fnc_initiative_try` in `voluntary.sqf` + `bcombat_fnc_position_compare` / `bcombat_fnc_position_moves` in `position.sqf`) onto **one shared utility scale** comparing: (a) stay hidden, (b) fight from a routine here, (c) move to a nearby cover (including exterior house corners and wall ends) whose routine is **pre-verified** before departure (cheap `bcombat_fnc_corner_hope` sieve + full routine check on top finalists), priced for multi-threat + arc exposure at the destination (`B7`) and for exposure along the **actual** path, and (d) resume duty. Stay strictly inside `bcombat_fnc_leash_area` and mission waypoints, with YELLOW keeping close to the squad and RED allowed to close cover-to-cover.
- **Largest risk.** **Dying in routed crossfire for an unused destination.** This exact failure already happened in `claude/cover_to_cover_assumed_1` (`docs/workpad/workplan.md`): hits taken doubled (`0.13 -> 0.26`) with no gain in hits dealt, and even when straight-line exposure was forced to zero, runners were still in view `10%` of the way and took `0.23` vs `0.15` hits because `bcombat_fnc_cover_path_term` (`addons/main/lib/cover.sqf`) only checks a straight segment while real urban moves bend around corners (`route.sqf`, not read; `docs/research/probes/real_ground/README.md` shows straight direct hops reach only `2–10%` of next covers ahead on Altis, and `43–50%` lie under a roof).
- **Must measure before building.**
  1. **Real-town supply once exterior house corners are added:** In 3–4 Altis towns, for a blind holder, how often does a pre-verified routine exist within `3–15` m (and `15–25` m) that is screened from all squad-known threats?
  2. **Straight-line vs actual-route exposure:** On `bench_teamfight_altis` and `bench_close_fight`, how often does a path scored "hidden" by straight-line `bcombat_fnc_cover_path_term` expose the soldier to a known or unknown enemy when actually walked?
  3. **The deferred combined coin (`workplan.md` row 29):** Before building full `B8`, run one controlled coin sending blind holders *only* to pre-verified corners where the corner routine runs on arrival, measuring hits dealt, hits taken, and arrival rate.

---

## 3. The order

### What to do first

1. **Before or gating the release:** Run the hosted Zeus + ACE + modded-weapons check (and visual check of the weapon bolt under `setWeaponReloadingTime`), and fix the small `ATTACKFIRE`/`ATTACK AND FIRE` omission in `bcombat_fnc_raise_in_cover_free` (`predicates.sqf`).
2. **Wave 1 (research + tools + foundation — three parallel tracks):**
   - **Track 1 (`A7` + `C5`, widened):** Real-ground audit on 3–4 Altis towns covering: Altis wall/house classes, `"no edge at the standoff"` (testing a `0.7–0.9` m step-only standoff), `"off terrain"` porches/slabs, exterior house corner supply, `Q7` (0.4 m past-spot ground check), `B3` screened-spot spacing, AND the two Idea 2 probes (stale-enemy `sight_retest` and staleness base rate). Add an urban Altis scene and the routine funnel to the panel (`C5`).
   - **Track 2 (`B5` as a clean perception module, NO `B6` yet):** Unify `knowledge_from_raw`, `position_evidence`, `squad_view_age`, `corner_age`, and `fire_bearing` into one read-only dated-perception API in `addons/main/lib/geometry.sqf`, with explicit source and age-based uncertainty, before anything reads 2–3 minute memories.
   - **Track 3 (`B7` + exterior house corners + wall ends):** Read the two unread exposure-term proposals (`docs/workpad/proposals/exposure_term_codex.md` and `exposure_term_gemini.md`, **not read**) and design **one combined plan** covering candidate generation (`cover_collect` + `cover_eval_outdoor` proposing exterior house corners and wall ends) AND multi-threat + arc-exposure + routine-worth scoring (`B7`).
3. **Wave 2 (highest-yield urban frequency builds):**
   - Build the unified **`B7` + exterior house corners** pass (this is what safely unlocks corner arrival without the `bcombat_corner_aim` deaths).
   - Build **in-place cover holds** (pulling Idea 1's local half forward from `B4`) and fix `"squad stopped"` blocking `raise_in_cover_free` when the leader holds cover (`task.sqf`, `predicates.sqf`), plus bundle `A9` (leaderless corner, tiny).
   - Build **`C7` order-integrity repairs** (folding in `claude/handback_keeps_order` and the four interruption repairs in `docs/workpad/proposals/interrupted_run_repairs.md`, **not read**) before multiplying voluntary relocations.
4. **Wave 3 (contingent on Wave 1 measurements):**
   - **Only if Wave 1's probes show a real win:** build `B6` (information looks) on `B5`.
   - **Concurrently:** build `A8` + `Q9` (low-top posture & routine, unifying `stance_set` and `task_fire_update_peek`).
   - **Then:** build `B8` by upgrading `addons/main/lib/position.sqf` onto the same scale as `corner.sqf` / `blind_hold.sqf`, retiring `bcombat_fnc_position_end` and the legacy right-only `bcombat_fnc_initiative_edge`.

### What to cut or defer

- **Cut parallel decision layers.** Do not keep `blind_hold.sqf`, `position.sqf`, `halt.sqf`, `contact.sqf`, and a new `B8`/`B4` on separate scales.
- **Defer `B6` out of Wave 1.** Building `B6` before `A7` and before probing `sight_retest` on stale contacts is premature.
- **Defer `B4` and `B3` builds** until `B7` + in-place holds + `B8` are measured in Altis towns; see how much of the goal they already deliver.
- **Keep `C6` (steady suite) rolling as opportunistic maintenance**, except investigating the lost CBA PFH cause if it recurs.

### What the plan defers that should come forward

1. **Hosted Zeus + ACE + weapon-mod check** (deferred -> gate the release).
2. **`claude/handback_keeps_order`** (deferred -> fold into `C7` before `B8`/`B4`).
3. **In-place holds (Idea 1's local half)** (buried in `B4` -> Wave 2, right after `B7`).
4. **`B7` build** (plan-only in Wave 1 while `B6` builds -> build ahead of `B6`).
5. **Re-measuring the 200 m ambush on the release** (deferred -> run immediately to size `Q9`/`A8`).

### Where two items are really one

- **Candidate generation (`cover.sqf` exterior houses/ends) + `B7` (worth of a place) + `bcombat_corner_aim`** are one cover-selection decision (middle-of-wall vs corner-anchor scored together with multi-threat and arc exposure).
- **`B8` + `lib/position.sqf` + `B4`** are one voluntary-reposition comparison with different starting states and leashes.
- **`B5` + `geometry.sqf` / `blind_hold.sqf` / `corner.sqf` knowledge wrappers** are one perception API.
- **`A8` (low-top routine) + `Q9` (prone behind low cover) + `task_fire_update_peek` + `blind_look`** are one over-cover posture controller.
- **`C7` + `claude/handback_keeps_order`** are one order-preservation pass.

---

## 4. One alternative shape for the round

The work plan's shape is **Deeper Decisions First**: expand memory (`B5`), add information looks (`B6`), price places (`B7`), relocate blind holders (`B8`), and build free cover-to-cover (`B4`), keeping only corners and later low tops as places.

The strongest alternative is **Places & Urban Geometry First**: spend the entire round widening the physical places bCombat recognises and fights from reliably on real maps, while keeping today's 30 s + squad-view decision rules and postponing 2–3 minute memories (`B5`/`B6`) and cover-to-cover relocation (`B8`/`B4`).

### What "Places & Urban Geometry First" builds

1. **Urban cover affordances + safe landing (`cover.sqf` + `B7` exposure/routine term):** Add exterior walls/corners of enterable houses and wall ends to `bcombat_fnc_cover_collect` / `bcombat_fnc_cover_eval_outdoor`, priced against all squad-known threats plus arc exposure.
2. **Real-ground corner hardening (`A7` -> build):** Allow a step-only anchor at `0.7–0.9` m from the face when `1.3` m fails (recovering the 16–20% `"no edge at the standoff"` loss in `docs/research/probes/real_ground/README.md`), support raised porches/slabs/steps (lifting the rigid `0.35` m `getTerrainHeightASL` rejection using downward surface rays as `bcombat_fnc_cover_find_peek_pos` already does in `cover.sqf`), lower `bcombat_corner_nearest` for urban CQB, and enable in-place holds for `"stay"` and halted soldiers.
3. **Second and third real-map routines:**
   - **Low-top routine (`A8` + `Q9`):** Stops soldiers lying prone without a line behind `< 1` m cover and delivers clean kneel/stand-fire-duck turns across walls, sandbags, cars, and crests.
   - **Under-roof / doorway / window openings (`A6`):** `docs/research/probes/real_ground/README.md` shows **21–28%** of chosen urban covers lie under a roof and **7–19%** are building positions (`43–50%` of next covers ahead are under a roof). Today `bcombat_fnc_hop_path_clear` (`addons/main/lib/hop.sqf`), `bcombat_fnc_step_lane` (`step.sqf`), and `bcombat_fnc_corner_offer` (`corner.sqf`) refuse roofs and elevated floors. Making the step tool and routines work safely on verified building floors and doorways unlocks the interior half of every town fight.

### Why this alternative is strong — and when it is the better choice

Every verified win of the previous round came from the **body and execution** (the moving start, arrival fixes, and the corner routine's +44% hits dealt in `docs/plans/corner_known_enemies.md`), whereas decision-only additions over weak geometry (`B2`, `claude/cover_to_cover_assumed_1`, and the five prototypes in `docs/research/closed_contact_prototypes.md`) yielded neutral or negative results. Moreover, `docs/research/holds_and_places.md` already showed that **85–94%** of blind holders on Altis and VR *already* have a squadmate sighting under 10 s old — the failure wasn't forgetting after 30 s, it was that their cover gave them no usable routine.

- **Choose "Places & Urban Geometry First"** if the maintainer wants the fastest, lowest-risk visible improvement across **both** towns and open Altis terrain (including the 200 m ambush), and `A7` confirms that cover generation, standoff, off-terrain, low tops, and under-roof floors explain most of why routines feel rare.
- **Choose "Deeper Decisions First" (re-ordered with `B7` ahead of `B6`)** if playtesting shows the real pain in towns is **occluded squads sitting passively in back courtyards** (the 84% second-house occlusion in `holds_and_places.md`): no local routine can make a soldier fight from behind a wall that faces another wall 5 m away unless he decides to relocate (`B8`/`B4`) or probe a stale street (`B6`).

---

## 5. The deferred items

| Deferred item | Verdict | Why |
| --- | --- | --- |
| **Hosted Zeus + ACE + frameworks checklist** (plus bolt visual check) | **Take up NOW (gate release)** | The release dissolves both dev switches and ships per-frame `setWeaponReloadingTime`, `playMoveNow` steps, and `attack_pulse` to everyone without a single hosted/Zeus/ACE/weapon-mod test (`corner_routine.md`). Framework conflicts with driven movement have already produced live bugs (`test_framework_guards` F11, `test_step_limits` L6). |
| **`claude/handback_keeps_order`** | **Take up NOW (fold into `C7`)** | Lost 24 of 26 mission move orders given under `ATTACK` (`docs/decision_roadmap.md`). Increasing cover-hold frequency before fixing hold-release order loss multiplies the bug. |
| **200 m ambush re-measurement** | **Take up NOW (on release)** | Cheap benchmark run that immediately tells us whether `Q9`/low-top posture must move forward. |
| **`B4 in a few lines` (YELLOW vs RED policy)** | **Settle NOW (maintainer decision)** | Needed before designing `B7`'s slot penalty and `B8`'s search leash. |
| **`Q7` part 3 (`0.4` m past-spot ground check) & `B3` real-ground spacing** | **Count NOW inside `A7`** | Essentially free inside the `A7` dry run; both directly inform dense urban cover. |
| **Launcher routine (`Q8`), `B3` build, `B1` (`Answer Close Fire`), parked body runs (`Q7` parts 1–2), commit history cleanup, charter wording** | **Keep deferred** | Launcher delay is Arma's target selection (`corner_routine.md`), not the step; `B3` needs `B7`/`B8` first; `B1` is only reopened if the 80 m ambush still fails; commit cleanup belongs at Workshop release; charter wording follows `B5`/`B6`. |

---

## 6. What "most soldiers of a squad find their own corner" needs that nobody has named yet

1. **Exterior house corners as cover candidates (`cover.sqf`).** As shown in Section 1, `bcombat_fnc_cover_collect` excludes enterable `House` objects from outdoor cover, and `bcombat_fnc_cover_eval_outdoor` insets long walls by `1.5` m and keeps only one point per object. Until outdoor cover generation explicitly proposes exterior building corners and wall ends, a squad in Kavala cannot spread across house corners.

2. **Confronting the 84% second-house occlusion: "shot corner" vs "sector-watching corner".** In `docs/research/holds_and_places.md`, 56% of Altis village holds sit near a cover end, yet only 11% have direct LOS from that edge to the enemy's believed coordinate because another building intervenes. On a built-up street, **geometry makes it impossible for 6 of 8 squadmates to all have direct rays to the same spotted enemy.** Reaching "most of a squad" requires deciding whether a soldier can hold an **avenue/sector-watching corner** (an edge whose outer spot opens onto e.g. `>= 15–20` m of clear lane toward the threat's general bearing, even if the enemy himself is behind the next block) — without breaking perceived-knowledge rules or bobbing at empty alleys.

3. **Inter-soldier lane-of-fire and cross-squad deconfliction.** Today `bcombat_fnc_corner_reserve` (`corner.sqf`) only reserves `anchor` and `out` inside a `1.73` m radius (`bcombat_fnc_cover_is_reserved` in `cover.sqf`), only on `group _unit`, and only *after* `bcombat_fnc_corner_go` (not while running or in `"watch"`). When 6–8 soldiers hold corners along one street:
   - Two soldiers staggered 10 m apart on the same sidewalk have non-overlapping `1.73` m reservations, yet the front man steps out straight into the rear man's firing line — and `bcombat_allow_lof_safety` defaults **off** (`addons/main/config.sqf`).
   - Two friendly squads fighting in the same town do not see each other's `bcombat_cover_blacklist`, so soldiers from adjacent squads will claim the same corner and walk into each other's step lanes.
   - Two squadmates in `"watch"` or running to the same wall will race for the same corner (`412` of `5,767` looks were already `"taken"` in `docs/plans/corner_known_enemies.md` when only 1 in 5 holds used corners).

4. **The `"squad stopped"` deadlock and leader-coupling trap.** Look at `addons/main/lib/task.sqf` (`bcombat_fnc_cover_handback_target`, `bcombat_fnc_task_rejoin`) and `addons/main/lib/predicates.sqf` (`bcombat_fnc_raise_in_cover_free`):
   - When the squad leader holds a corner in `STOP`, any follower whose own hold hits `maxHold` (30 s) or `threat lost` cannot safely `doFollow` the stopped leader (doing so strands the follower in `STOP`, a recorded VR probe fact in `task.sqf`). So `task_rejoin` retains him as `"squad stopped"` — **and `bcombat_fnc_raise_in_cover_free` explicitly bars `"squad stopped"` soldiers from running the corner routine or blind looks!** Thus a leader fighting well from a corner accidentally shuts off his followers' corners.
   - Conversely, when the leader moves `5–10` m to take his own corner, `bcombat_fnc_cover_exit_reason` (`task.sqf`) triggers `"leader moved off"` and yanks his followers off theirs.
   - And `bcombat_halt_radius = [8, 6]` m (`halt.sqf`) around rigid geometric `formationPosition` slots (`movement.sqf`) often lands half a squad's slots in the middle of a street or behind the same single wall, preventing them from reaching distinct corners spaced `7–12` m apart (`docs/research/probes/real_ground/README.md`).

5. **Keeping a *working* corner alive past `maxHold` (`30` s).** In `addons/main/lib/task.sqf`, `bcombat_fnc_cover_reassess` grants its one +10 s extension only when the soldier has a live `sight_fix` (`< 1` s old) and `checkVisibility > 0.5` *from where he stands*. A soldier seated *hidden* behind a corner fails `checkVisibility` into his own wall, so `bcombat_fnc_cover_reassess` rejects him and `bcombat_fnc_corner_judge` (`corner.sqf`) hard-ends an active, winning corner firefight at 30 s.

6. **Per-frame CPU and raycast scaling when 25–35 soldiers hold corners simultaneously on Altis.** `docs/workpad/workplan.md` records that `bench_teamfight_altis` already runs at `93–95%` of 60 fps with few corners active. At 30 seated soldiers, `bcombat_fnc_corner_judge` (`65–75 µs/frame` each, `docs/plans/corner_routine.md`) alone takes `~2.1` ms every frame, `bcombat_fnc_corner_guard` (`0.71` ms at 5 Hz) adds `~106` ms/s, and the 1-look-per-frame `bcombat_corner_frame` throttle creates multi-second search queues while spiking frames by `3–11` ms (`docs/plans/corner_known_enemies.md`). Moving `corner_judge` off per-frame polling where safe (e.g., staggering non-animation checks, caching unchanged static geometry, and budgeting `B7`/`B8` finalist rays) is mandatory before scaling frequency 4×.

7. **Urban CQB geometry (`< 10` m, close standoff, porches/steps, and `dry >= 3`).** Dropping `bcombat_corner_nearest = 10` m, adding a `0.7–0.9` m step-only standoff, supporting surface-ray floors above terrain (`> 0.35` m), and not permanently abandoning a corner after 3 dry turns (`corner.sqf`, `bcombat_fnc_corner_tick_fix`) when suppression or Arma's retest prevented firing are all small execution fixes that multiply urban corner uptime.

---

## 7. Five questions the maintainer should answer before the round starts

1. **Shot-corners only, or sector-watching corners too?** In a real Altis town, 56% of holds are near a cover end, but 84% have another building screening the enemy's exact point (leaving 11% with direct LOS). Should soldiers only use a corner that can see a known enemy's place, or should they also hold and watch a corner opening down an alley/street toward where enemies are known or remembered to be?
2. **How far may a soldier leave his formation slot to claim his own corner when the squad is free, and how should YELLOW differ from RED?** Today's halt leash is 8 m (`bcombat_halt_radius`), which often traps half a squad on one wall or in a street. Settling the leash for `B4 in a few lines` (and whether a leader holding a corner lets followers keep fighting from theirs) is needed before designing `B7` and `B8`.
3. **Which shape for this round: "Places & Urban Geometry First" or "Deeper Decisions First"?** Specifically, should we first maximise routines across real terrain (exterior house corners, close-standoff steps, porches/floors, low tops/`Q9`) and keep decisions simple, or build 2–3 minute memory (`B5`), information looks (`B6`), and blind-hold relocation (`B8`) before adding more places?
4. **Should AI in a player-led squad fight from corners too?** Today `corner.sqf` and `blind_hold.sqf` exclude player-led squads completely (`is_player_led`). If you want your own halted/covered squadmates to use corners in towns, player-order permissions must be designed in now rather than retrofitted.
5. **Does a hosted Zeus + ACE + modded-weapon evening (including checking whether the bolt visibly hangs back under `setWeaponReloadingTime`) gate the upcoming release?** The release dissolves both dev switches and ships driven steps and the weapon-timer fire hold to all players; confirming whether that playcheck runs before tagging sets day-one priorities.
