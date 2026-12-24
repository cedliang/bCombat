# bCombat Checkpoint & Roadmap — December 2026

> **Archived after v1.25 · 13 December 2026.** Start new work from the [decision roadmap](decision_roadmap.md). This document preserves earlier proposals, engine probes, implementation notes and benchmark results. The queues and handoff instructions below are historical.
>
> **Review baseline** — v1.25, `master` at `527e4d9`, 13 December 2026. See §0.1 for release status and [§5](#5-one-possible-sequencing) for the review that informed the new roadmap. The original checkpoint used `becb053` plus T9 (`f6671f7`). The project targets Arma 3 2.22 and CBA 3.20.
>
> **History** — The original author drew on the code, game config, 2.22 server binary and changelogs independently of the gameplay modernisation roadmap. §9 records the later reconciliation.
>
> **How to read the history** — The 5 December audit covered 1.22. The 1.25 review updates the active priorities and selected implementation notes. §§1–2, the original proposals in §4 and the table in §9 retain earlier assumptions. Use function names to find current code.

**Legend** used on every item:

- **Impact**: ★ (nice) · ★★ (noticeable in play) · ★★★ (changes how fights feel)
- **Size**: S (≤ 1 day of agent work) · M (a few days) · L (a phase) · XL (multi-phase)
- **Confidence**: whether the idea is feasible as described. High = mechanics already proven in this codebase or the engine. Med = engine support confirmed, behaviour needs experiments. Low = depends on unverified engine behaviour.

---

## 0. TL;DR

**At 1.25**, a soldier under fire can weigh staying, continuing, pressing on and individual cover spots together. The opt-in Contact Cover pilot uses the same comparison. The soldier can be alert without being suppressed. Ownership, movement recovery and release already have working implementations.

**Which options still win by call order?** Smoke can replace a scored move. A halt move can take the soldier before initiative gets a say. The danger queue can select an event before checking whether it offers a usable contact. §5 proposes addressing these at their existing decision points. No scheduler rewrite is required.

<details>
<summary>Original diagnosis after 1.19, retained for context. Sections 1 and 2 also describe that checkpoint.</summary>

1. **Cover today is purely reactive and narrowly triggered.** Only close bullets can trigger it, and only when the shooter is more than 25 m away and, if the shooter is known, the soldier is moving slower than 3 m/s and a dice roll on accumulated suppression passes. Cover is then held for 3–6 s (12 s at most) before the soldier runs back to formation. Explosions, hits, sightings and halts never trigger cover. Smoke and cover are mutually exclusive purely because of call order. **Theme A** rebuilds cover around three *intents*: **Evade**, **Fight**, **Hold**.
2. **The engine already has a combat-cover system that bCombat ignores.** The game config contains a native `CfgFSMs >> Formation` FSM. In `COMBAT` it moves formation members cover-to-cover (`searchPath`, `coverReached`, `formationProvideCover`, `formationHideInCover`). Leaders apparently do not search for cover in it (`searchPath {0, 0}`). bCombat should coexist with it, read it, and optionally tune it (**A9**). For "what happens with no movement command", the answer is `formationPosition`-anchored cover (**A5**).
3. **Arma 3 2.18–2.22 added enough events to make bCombat event-driven.** These include `Suppressed` (bullets, and hand grenades from 2.22), `AmmoExplodedNear` (2.22), `UnitKilled` (2.18), `CommandChanged`, `KnowsAboutChanged`, `disableAI "HEARING"` (2.22) and `throwables`/`selectThrowable` (2.18). The `danger.fsm` override, the global hearing broadcast, the spawned per-unit loops and the 3 s maintenance sweep can all shrink or go (**Theme B**).
4. **Snappiness is mostly in our hands**, even though moves are delegated to the engine. The biggest wins are not pathing: they are removing self-inflicted stops (3–50 s fire pauses, a 2.5 s post-throw freeze, `doWatch objNull` blindness) and dispatch latency (spawned scripts, random sleeps, 0.1 s polling). Short-hop direct moves and `calculatePath`-validated cover are second-order (**Theme C**). There is **no navmesh API in Arma 3**; that is a Reforger feature.
5. **Morale needs two channels.** Seeing the enemy for the first time currently applies a 25 % *suppression* penalty, which lowers accuracy against the target just spotted. Contact should raise **alertness**, which changes posture and drives pre-emptive cover. Only incoming fire should **suppress**, which affects accuracy and pins the soldier (**D1**).
6. **Measure the qualitative.** Use an A/B "arena" in the existing Docker harness: bCombat on one side, vanilla on the other, with `bcombat_allowed_sides`. Track time-to-cover, exposure under fire, stalls and casualties, so every behaviour change has evidence behind it (**H1**).

</details>

### 0.1 Status through 1.25

The maintainer reported a successful playtest of `codex/unified_cover_decision` (`e6d2c1b`) on 13 December 2026. Version 1.25 includes the cover and alertness changes below. Contact Cover remains experimental and disabled by default.

The original audit used `d25a065` (1.22). Older file and line references belong to their respective builds. This table ends at 1.25.

| Item | Status | What is left, or where it lives |
| --- | --- | --- |
| A1 Cover intents | ✅ Released in 1.22 | — |
| A2 Evade triggers | ✅ Released in 1.24 (slot term; no playtest of its own); the crouch is covered by the posture window (`test_evade_posture`, merged with B1) | Landed in 1.20–1.22 through T9, the evasive-cover work, A1, A3 and A8: no speed or shooter-distance gate, no dice, the shooter instead of the nearest enemy, and hits trigger cover. Branch `roadmap_a2` (`39a7b2b`) was reassessed on 11 December 2026 (A2's notes). Its slot leash became a soft score term (branch `roadmap_a2_slot_term`, released in 1.24). The casualty trigger was dropped in favour of D1's alertness. The route rule was dropped in favour of scoring (A7, B4). The crouch when no cover is in reach waits for D1. Explosions went to B2/B5 and grenades to F2 |
| A3 Fire bearing | ✅ Released in 1.22 | — |
| A4 Pre-emptive Fight cover | ⚠️ Opt-in pilot released in 1.25 | Moving AI-led formation members in COMBAT only. Leave disabled. Current-pose protection is checked before route and engagement scoring and again on arrival. §8 Q1 remains open |
| A5 Halt posture | ✅ Released in 1.22 | `bcombat_fnc_leash_area` is the shared leash helper |
| A6 Smoke as a movement enabler | ⏳ Partial (1.20 and 1.23) | Cover is considered first. Two smoke paths remain outside B4. The long-run override uses distance over 14 m even when A7 measured shelter. No follow-on move is committed. See §5 |
| A7 Route exposure | ✅ Bounded shared scoring released in 1.25 | A `path` term in the cover score, priced on the solver's finalists from rays along the straight run: sheltered metres cost less, open ground scores as before. The solver prunes by attainable utility and reserves engagement checks for clear lanes. The near-the-enemy cost was dropped (clashed with A12). `test_cover_path`, `bench_route_exposure`. Open: `calculatePath` routes and reachability, smoke on exposed runs (A6) |
| A8 Threat-driven hold & covered rejoin | ✅ Released in 1.22 (hand-back `STOP` fixes in 1.23) | Fixed in 1.23: hand-back to a squadmate holding cover and `ATTACK` stacked over a cover `STOP` no longer strand soldiers in `STOP` (`command_ownership.md` §4.8) |
| A9 Native Formation FSM | ⏳ Open (experimental) | §8 Q4 |
| A10 Player-led squads | ✅ Halt cover released in 1.22 (default off). ✅ Auto-targeting released in 1.24 (`131beff`, from `combat_mode_consolidation`) | `131beff` adds opt-out `bcombat_allow_player_group_targeting` (default on; preserves live player `~2 Target` and `STOP` orders) so `RED` (*Engage at Will*) player squads auto-target cleanly instead of leaking from `bcombat_fnc_suppress`; renames halt cover to `bcombat_allow_player_group_halt_cover`. Order-aware Engage-at-Will movement refinements still wait on B6 |
| A11 Cover caching | ⏳ Partial in 1.25 | Bounded scoring, early exits and one-second per-soldier reuse with a protection check. Profile before sharing geometry or deferring a reaction |
| A12 Cover during engine `ATTACK` | ✅ Core released in 1.24. Detour-aware follow-up released in 1.25 | Part 1: cover moves run as `moveTo` under `ATTACK` and are no longer aborted by it; halt cover takes stalled attackers. Part 2: `lib/utility.sqf` scores stay / continue / press / cover for every soldier under fire, with the advance drive (`ATTACK`, planned move), pressure (suppression, hit), boldness and alertness as inputs. Follow-ups: cover-to-cover bounding. An observed replacement can retry during startup. Giving up still requires sustained displacement under a changed plan. A confirmed loss can prompt one new reactive decision |
| B1 `Suppressed` as the only bullet sensor | ✅ Released in 1.24 after a joint playtest with A12 part 2, F1 and F2 | Cause 9 is ignored in the danger queue; grenade `Suppressed` events go to F2. See B1's status |
| B2 Retire the `danger.fsm` override | ⏳ Open | The override is at `config.cpp:40`. §8 Q3 |
| B3a Action ownership | ✅ Steps 1–2 released in 1.21 | One manual check is left: that `CommandChanged` fires for a player-led group on the player's machine |
| B3b Scheduler | ⏳ Deferred until H5 shows a need | — |
| B4 Arbiter | ⏳ Cover comparison released in 1.25 | Reactive cover, requests and the A4 pilot share the comparison. Halt shares destination scoring. Smoke, return fire, initiative and other throws still have separate policies. See §5 |
| B5 Network-free hearing | ⏳ Open | D1's background-gunfire follow-up added the loudness helper (`bcombat_fnc_ammo_loudness`, `audibleFire` / 40), used only for its alertness gain. Hearing range, the relay and silenced weapons are unchanged |
| B6 `CommandChanged` order awareness | ⏳ Started in 1.21, extended in 1.25 | Releases superseded cover holds and cancels pending cover retries for units no longer in an engine attack. Player-led checks and deeper A10 work remain |
| B7 State object & compile pipeline | ⏳ Open | — |
| C1 Fire-pause rethink | ✅ Released in 1.23 | For a soldier on the move the pause follows the mission's speed mode: `LIMITED` unchanged, `FULL` none, `NORMAL` split by role (support weapons pause; riflemen only from cover, or one burst inside 50 m at most every 6 s). A soldier standing still pauses as before. `bench_advance`: paused time down 40–70 %, exposure and survival unchanged within noise. Vanilla `Stop_to_fire` left to B2 |
| C2 Dispatch latency trim | ⏳ Partly done (1.20, E6; Wave 1 sweep released in 1.23) | The peek walk keeps targeting on, and the sweep removed the `sleep (random 0.1)` before a cover move. Open: evade sprints still disable TARGET/AUTOTARGET and `doWatch objNull`, synchronous dispatch |
| C3 Direct hops | ⚠️ Opt-in experimental, released in 1.23 | Cover moves over clear open ground run as an animation-driven crouched dash that Layer-2 fire holds cannot stop (`lib/hop.sqf`, setting `bcombat_allow_direct_hop`, default off): a move of 1.5–12 m whole (two legs around a corner via native `Dfl`/`Dfr → Df` when the line is blocked), the first 4–8 m of a longer move under fire (the launch), and the last ≤ 8 m of a `doMove` that is held or under fire (the snap). Probe (dry run) and start are separate; every ending brakes, settles, and hands over synchronously. Self-hosted Zeus playtest passed; peek shifts, rejoin and sidestep do not hop yet |
| C4 Crawl vs dash | ⏳ Open | — |
| C5 Legacy movement hacks | ⏳ Partly done (1.21; `131beff` released in 1.24) | Dead `stop`/`stop_loop` removed, hand-back survives `unstuck_unit`, and `131beff` (from `combat_mode_consolidation`, released in 1.24) removes `fall_into_formation` and retires `bcombat_allow_fast_move` (always on). Open: progress-based stuck detection (`velocity == 0` is still the test, `maintenance.sqf:13`). `lookat` is removed (F1, released in 1.24) |
| D1 Suppression vs alertness | ✅ Core released in 1.24. Consolidated hearing gain released in 1.25 | Perception events (contact, casualty, scream, enemy close, heard gunfire, explosions 30–100 m, SAFE-ambush squadmates) raise alertness: the old stance window, no accuracy or spotting penalty. `bcombat_fnc_alertness` and `bcombat_fnc_alert_source` are the read API for A4/A12/B4. New `bench_contact`. The integrated follow-up counts each heard report once and keeps friendly and own cues directionless. Awaiting playtest |
| D2 `courage` for suppression resistance | ⏳ Open | Only the E6 boldness reads `courage` |
| D3 Night/fog double count | ✅ Released in 1.23 | `spotDistance` is no longer scaled for night or fog. The multiplier now reads `getLightingAt` and night vision in use, and only scales the CQB radar and reveal ranges. Mission skill changes become the new baseline. `bench_night` added |
| D4 `reveal` audit | ⏳ Open | Check the origin and age of knowledge before more options consume it. See U3 and §5 |
| D5 Native suppression | ⏳ Open | T9 composes the two models |
| D6 Dice → dispositions | ⏳ Partial | E6 initiative, A8 hold timing and B4 Press use the same disposition. Review preference rolls with their callers, starting with smoke and return fire |
| D7 Morale decay tuning | ✅ Watch minimum released in 1.25 | Temporary contact minimum approved. Gains and suppression recovery retained |
| E1 Peek rhythm | ⏳ Partly done (1.20, E6) | E6 shifts along cover in lulls. Open: burst → duck → shift under fire, and ducking to reload |
| E2 Friendly LOF prevention | ⏳ Open | T7 stays opt-in. §8 Q5 |
| E3 Covering fire | ⏳ Started (E6 in 1.20, A8 in 1.22) | A groupmate's fire raises the score of a lull burst (E6), and a covered rejoin waits for a squadmate's fire (A8). Nothing requests covering fire yet |
| E4 Player-led CQB & frags | ⏳ Open | Still gated by `!isPlayer (leader _unit)` (`maintenance.sqf:215`) |
| E5 Return-fire gate | ⏳ Open | Compare the two rolls in `bcombat_fnc_react_return_fire` with the separate hit and danger paths. Preserve trigger-specific urgency |
| E6 Initiative in lulls | ✅ Released in 1.20 | — |
| F1 Throwables refresh | ✅ Released in 1.24 after a joint playtest with A12 part 2, B1 and F2 | No weapon swap, release as the grenade leaves the hand, `lookat` deleted, `throwables` replaces the config scan. Frags in the controller tick (B3) and the landing maths are not part of it. See F1 |
| F2 Native grenade evasion | ✅ Released in 1.24 after a joint playtest with A12 part 2, B1 and F1 | An enemy hand grenade's `Suppressed` event lifts bCombat's pins and keeps bCombat off the soldier until it has gone off. No scripted escape: moving away is a cost term in A12 part 2's cover score. See F2's status |
| F3 More smoke uses | ⏳ Open | — |
| G1 Newer AI locks | ✅ Released in 1.23 | `HEARING` and `ignoreTarget` are respected. The 2.22 "leader commanding" lock was not found in the 2.22 binary's feature list, so nothing was built for it |
| G2 Opt-outs & events | ⏳ Open | Only `bcombat_garrisoned` and the `bcombat_allowed_*` lists exist |
| G3 Interop detection | ⏳ Open | — |
| G4 World config | ✅ Released in 1.23 | `bcombat_allow_fatigue` and its `enableFatigue false` are gone |
| H1 A/B arena | ⏳ In progress | 14 [registered benchmarks](../tools/test_harness/bcombat_test.VR/initServer.sqf), including one-sided vanilla comparisons in `bench_contact` and `bench_lull`. Real terrain, broader comparisons and presets remain open |
| H2 Decision log | ⏳ Partial in 1.21 and 1.25 | Ownership history and latest cover comparison exist. Link a decision to its outcome and explain excluded alternatives |
| H3 Settings & presets | ⏳ Partial | Split in 1.24. [Current settings test](../tools/test_harness/bcombat_test.VR/tests/test_settings_init.sqf) covers 86 settings (28 main, 58 advanced). Presets remain open. Reassess removing `bcombat_cover_mode` in light of the Contact Cover prerequisite |
| H4 Dead code & aliases | ⏳ Mostly done (Wave 1 sweep released in 1.23) | `stop`/`stop_loop`, the two aliases and `bcombat_cqb_radar_params` removed. `bcombat_fnc_lookat` is deleted (F1, released in 1.24); `bcombat_fnc_danger_signal_enemy` stays until B2 |
| H5 Hot-path budget | ⏳ Open | — |
| W1–W7 Wildcards | ⏳ Open; W3 started (1.20) | E6's lull burst keeps the last magazine (`initiative.sqf:189`); other bursts do not |
| U1 Route exposure before an advance | Probe proposed | Measure who initiates movement before expanding A7 |
| U2 Second viable contact, U3 Breaking contact | Proposed for review | See §5 for sequencing and the original ideas at the end of §4 |

---

## 1. Checkpoint: where `tactical_roadmap.md` landed

| Item | State | What it bought | Disposition in this roadmap |
| --- | --- | --- | --- |
| T1 Mission boundary | ✅ | PATH/MOVE/AUTOCOMBAT/COVER/SUPPRESSION respected, no speed/attack/skill overrides | Keep. Extend to 2.22 features in **G1** |
| T2 Scope streamlining | ✅ | Waypoint-guarded chase/investigate | Keep. Revisit `unstuck_unit` in **C5** |
| T3 Unified action lifecycle | ✅ | `suppression.fsm` retired, `task_fire` state map, cover handoff/rejoin | Foundation for **B3** |
| T4 Directional cover solver | ✅ | Leeward standoff, hard/soft, defilade | Foundation for **A1/A4/A5**. Scoring becomes intent-aware |
| T5 Building cover | ✅ | Occlusion-scored `buildingPos`, reservations | Keep. **A11** adds caching |
| T6 Cover-aware stance/peek | ✅ | Low-cover prone guard, active-fire peeking | Keep. **E1** adds a peek rhythm |
| T7 Friendly LOF | ⚠️ opt-in, mixed results | Continuous watcher plus `FIREWEAPON` inhibit plus sidestep | Rethink as **prevention, not inhibition** (**E2**). Keep default off meanwhile |
| T8 Perception | ✅ | `checkVisibility`, `targetKnowledge`, Cause-0 fix | Keep. **D4** audits `reveal` |
| T9 Suppression rework | ✅ released in 1.20 | `Suppressed` EH + Cause-9 dual source, proximity curve, cover-tier recovery, longer bursts | Basis for **B1** (single source) and **A2/A3** |
| T10 Smoke & frag arcs | ⏳ not started | — | Refreshed as **F1** with 2.18/2.22 throwable commands; smoke logic moves to **A6** |
| T11 Scheduler & hearing | ⏳ not started | — | Superseded by **B3b** (scheduler) and **B5** (network-free hearing) |
| T12 Config & scenarios | ⏳ not started | — | **H1** (arena), **H3** (settings/presets) |

### 1.1 Structural observations at this checkpoint

- **Decision logic is an ordered if-chain inside a bullet handler.** `bcombat_fnc_bullet_incoming` (`lib/suppression.sqf:328-403`) calls, in order, accumulate → ambush → danger → reveal → **smoke? → else cover? → else return fire?** → stance → watch-six. The first branch that succeeds wins. The chain has no shared view of the situation.
- **Six concurrency mechanisms run per soldier**: `danger.fsm`, the suppression PFH (0.1 s), the LOF PFH (0.2 s), spawned task scripts with `waitUntil` polling, spawned CQB loops, and a 3 s `while {true}` maintenance sweep over all local units.
- **About 60 distinct `bcombat_*` keys** are written with `setVariable`, spread over unit and group namespaces, with no schema.
- **Roughly 40 `random` call sites.** Many are per-event dice rolls (`random 100 > suppression`, `random 1 <= skill "general"`). They make the same soldier act inconsistently from one second to the next, which players read as indecision.
- **Dead code**: `bcombat_fnc_stop`/`bcombat_fnc_stop_loop` (`lib/movement.sqf:186-274`) have no callers since T3. *Removed in B3a step 1 (December 2026).*

---

## 2. Diagnosis: answers to the questions asked

### 2.1 What currently triggers an AI to take cover, and do those conditions make sense?

*As of 1.22 most of this table is out of date: the speed and shooter-distance gates, the dice and the nearest-enemy mix-up are gone. A2's row in §0.1 lists what changed and when; branch `roadmap_a2` has the full audit, and A2's notes say what became of it.*

Cover is attempted **only** from `bcombat_fnc_bullet_incoming` (close bullet, via `danger.fsm` Cause 9 and, on the T9 branch, the `Suppressed` EH). Inside `bcombat_fnc_react_cover` (`lib/suppression.sqf:105-191`):

| Gate | Code | Probable 2013 rationale | Verdict for 2026 |
| --- | --- | --- | --- |
| Only on close bullets | `bullet_incoming` is the sole caller | Bullets were the only reliable signal | ❌ Hits (`eh_hit`), explosions (Cause 4), grenades nearby, casualties and fresh contact should all be able to trigger it, at different intents (**A2**, **A4**) |
| `_dist > 25` (shooter distance) | L129, L134 | At CQB range, fight rather than flee | ⚠️ Partly sound: an open sprint at 15 m is suicide. But a 2 m step behind a corner or wall at 15 m is the best move. Replace with **travel-distance vs threat-distance** scoring rather than a hard gate |
| `_speed < 3` (soldier nearly stationary) | L141 | Don't disrupt formation moves | ❌ Backwards. A soldier jogging across open ground under fire is the one who most needs cover. This is the main reason "AI don't take cover enough". Moving soldiers should *evade within the formation leash* (**A2/A5**) |
| `level > 5 \|\| random 50 < level` | L138-139 | Only "really suppressed" units react | ⚠️ With default penalties and skill 0.5, one frontal near miss adds about 2 %, so the first few bullets usually do **not** trigger cover (about 4 % chance at level 2). T9's proximity curve only gets a single frontal pass over the gate when it practically grazes the soldier; flank and unknown-shooter bonuses help a little. An *urgent* evade should fire on the first close crack when exposed. Dice should go (**D6**) |
| `!isHidden` | L128, L136 | The engine's own "I'm concealed" flag | ✅ Keep it as a cheap pre-filter, next to `unit_in_cover` |
| `_exposed` (FIRE-geometry ray to shooter) | L135 | Don't move if already behind something | ✅ Keep. The unknown-shooter branch already skips it |
| "Unknown enemy" branch uses `findNearestEnemy` | L122-131 | — | ❌ **Bug-like**: it tests knowledge of the *nearest known enemy*, not of the *shooter*. With a known enemy close by and an unknown ambusher elsewhere, the soldier takes the "known" branch and its stricter gates. Use the shooter's `targetKnowledge` (**A2**) |
| Leader-only mode (`bcombat_cover_mode`) | L142 | Performance on 2013 hardware | ⚠️ Obsolete knob. Candidate for removal (**H3**) |
| 1 s re-check throttle, 10 s after success | L117, L188 | Performance | ⚠️ Fine as a budget, but after a *failed* search, retry on the next qualifying event and do not wait out the cooldown (**A11**) |

**After cover is reached** (`lib/task.sqf:1135-1139`, `task_rejoin` `:695-788`): the soldier holds for **3–6 s**, extended up to **12 s** while suppression > 25, then calls `doFollow` back to the formation. Under sustained fire this produces a loop: take cover → rejoin after a few seconds → shot again. While running back to the formation the soldier is usually faster than 3 m/s, so the `speed < 3` gate blocks a new cover attempt until he stops again. Hold duration should follow **threat state**, not timers (**A8**). *Since A8 (branch `roadmap_a8`) it does: the hold ends on the threat, capped at 30 s (15 s on an ordered move); see A8.*

### 2.2 Why does an AI choose between throwing smoke and taking cover?

It does not really choose. In `bullet_incoming` (`:376-381`), `react_smoke` runs first. If it queues a throw, `react_cover` is skipped for that bullet. Both tasks have priority 100, so neither preempts the other. The smoke gate (`:83-92`) has the morale roll **inverted**: `random 100 > suppression_level` means *more* pinned soldiers are *less* likely to pop smoke. It also requires the shooter to be stationary and 75–250 m away with a level, unobstructed lob arc to the *enemy*, which T10 already flagged. After throwing, the soldier freezes for 2.5 s (`task.sqf:1209`) and then **stays where it is**. The smoke lands 15–20 m toward the enemy and no move follows it.

Smoke only makes sense as **a means to move** (or to cover a casualty or a buddy's move). The decision should read:

- **Cover reachable via a covered route** → just go. No smoke.
- **Cover reachable only by crossing open ground under a known threat** → smoke between self and threat, then dash once it blooms (**A6**).
- **No cover reachable** → smoke plus fall back, or go prone or crawl if pinned. Do not stand in the open.

### 2.3 Should there be evasive cover, and pre-emptive cover?

Yes. "Cover" currently means a single thing: *hide from the gun that is shooting me*. There are three distinct intents. Each has its own trigger, urgency, leash and scoring:

| Intent | Trigger | Urgency / gait | Leash | Prefers | Exit |
| --- | --- | --- | --- | --- | --- |
| **Evade** (reactive) | Close crack or hit, grenade near, explosion near | Immediate, sprint, may skip pathing for short hops | Formation slot ± ~20 m, waypoint area, never past player/mission orders | **Full** hard cover, nearest, covered route | When the threat state decays (no incoming fire for N s and suppression below a threshold), then **covered rejoin** |
| **Fight** (pre-emptive) | Fresh contact with a known, in-range threat while not under fire, in COMBAT | Deliberate, crouch-run or walk | Formation slot ± ~10 m when halted, path corridor ± ~6 m when moving | **Low** cover or "fighting position": protected crouched or prone, line of sight at peek height | Contact stale, leader moves beyond leash, or new orders |
| **Hold** (positional) | Group halted (leader stationary or waypoint complete or `HOLD`) in AWARE/COMBAT | Walk | `formationPosition` ± ~8 m, waypoint completion radius | Fighting positions facing the threat bearing or the sector (`formationDirection`) | Leader moves, `CommandChanged`, new waypoint |

Arma's native AI already does a version of **Fight** while moving in COMBAT through the native Formation FSM (§2.4). bCombat should therefore fill the gaps: **halted** groups, **leaders** and **open-ground evasion**, plus **better choice of spot**. It should not reimplement bounding.

### 2.4 What happens when there is no movement command, and how does it relate to formation?

Facts found in the game data (`characters_f.pbo` → `CfgFSMs >> Formation`, assigned via `CAManBase.fsmFormation = "Formation"`):

```
Start ─(behaviourCombat)→ Combat ─(formationIsLeader)→ Leader → searchPath{0,0}  (leader: apparently no cover search)
                                 └─(else)→ Search_path__Covering → searchPath{10,5}
          coverReached → Provide_cover__Out (formationProvideCover) → randomDelay
          → Hide_or_Out_ (random, thresholds {1,0.2,1.2}) → Next_target__Out | Hide_in_cover__Hidden (formationHideInCover)
          formationCanLeaveCover → Clean_up;  reloadNeeded → Drop_to_ground (setUnitPosToDown) → reload
          not COMBAT → Excluded
```

- Native cover-hugging happens **only in COMBAT**, **only for formation members**, and apparently **not for the leader**.
- When the group **halts** (leader `unitReady`, waypoint done, waypointless Zeus group), subordinates settle on their formation slots, which are often in the open. The native FSM may or may not find cover near the slot. bCombat does nothing here.
- bCombat's `doMove`/`doStop` during cover tasks takes the unit out of formation, which presumably suspends the native FSM until `doFollow` (*verify*).

**Proposed rule set (leash hierarchy), detailed in A5:**

1. **Explicit orders** (player `STOP`/`Move`, mission `doStop`, garrison, `PATH`/`MOVE` disabled) → posture only (stance, peek, facing). Never reposition.
2. **Group moving in formation** → native FSM owns bounding. bCombat only does **Evade**, leashed to the unit's *formation slot*, not its current position, with a quick covered rejoin.
3. **Group halted, or waypointless, or on a `HOLD`/`GUARD`/`SENTRY` waypoint** → **Hold**: each soldier takes the best fighting position near `formationPosition _unit` (or within the waypoint radius), faces the threat bearing or its sector, and is released when the leader moves.
4. **Leader**: same as members, with a tighter leash. The leader must stay where the formation expects it, so it uses slot = own position and radius ~6 m.

### 2.5 Movement responsiveness: what is actually in our hands

Sources of "sluggishness" found in the code, ordered by likely impact:

*Truth pass (1.22): every source in this table is still in the code. The line references below were updated to 1.22. What changed since the checkpoint: E6's peek walk keeps targeting on (evade sprints still do not), and the cover hand-back no longer loses a leader's order to `unstuck_unit` (C5).*

| Source | Where | Effect |
| --- | --- | --- |
| Fire pauses via `forceSpeed 0` | `task.sqf:604-650` | Riflemen stop for ≥ 3 s (hard end 5–10 s), MGs for 10–20 s (hard end 20–50 s), whenever they engage anything within 250 m ahead. Squads stall in contact |
| `doWatch objNull` + TARGET/AUTOTARGET disabled during cover moves | `task.sqf:1299-1300` | Soldier runs blind, then has to re-acquire and re-turn on arrival |
| Throw: scripted `setDir` loop + fixed 2.5 s freeze | `movement.sqf:88-130`, `task.sqf:1443, 1466` | ~3–4 s frozen per grenade |
| Dispatch latency | `task_set` → `spawn`; `sleep random 0.1` (`task.sqf:1237`); `waitUntil {sleep 0.1}` | 0.1–0.5 s under scheduler load before the first `doMove` |
| Engine path planning | `doMove` | Unavoidable for long moves (2.20 made AI simulation partly asynchronous and multithreaded, which helps). Avoidable for ≤ 8 m hops (**C3**) |
| Prone ↔ stand transitions | Stance logic | T3 fixed the worst case. Crawling to very close cover would avoid the stand-up entirely (**C4**) |
| `unstuck_unit` false positives | `maintenance.sqf:8-77` | `velocity == 0` on a 3 s sample → `doMove`/`doFollow` reissued to leaders who were legitimately stopped (engaging, waiting for formation). Causes re-plans and twitching |

**Engine tools available (2.22):** `setDestination` planning modes `"LEADER DIRECT"`, `"DoNotPlan"`, `"DoNotPlanFormation"`, `"LEADER PLANNED"`, `"FORMATION PLANNED"` (all present in the binary); `moveTo`; `calculatePath` + `PathCalculated`; `CommandChanged`; `forceSpeed`; `setUnitPos`. **No navmesh API exists in Arma 3.** None of the 2.18/2.20/2.22 changelogs adds one. The 2.18 pathing item is a fix ("AI would calculate paths even if PATH is disabled"). 2.20 made AI simulation, visibility and target scanning multithreaded, which helps engine-side reaction time but not scripts.

---

## 3. Charter addenda

The four pillars of `tactical_roadmap.md` §1 stay. Add:

1. **Engine first.** If the engine has a mechanism (event, native FSM, command, config parameter), use it, read it, or tune it before scripting a parallel one. Scripts fill gaps.
2. **Cover has intents.** Evade, Fight and Hold differ in trigger, urgency, leash and the kind of spot they want.
3. **Orders > formation > initiative.** One leash hierarchy (§2.4) governs every repositioning feature.
4. **Decide once, act decisively.** Replace per-event dice with persistent per-unit dispositions and hysteresis. A soldier who chose to hold should not re-roll every second.
5. **Measure the qualitative.** Each behaviour item ships with at least one scenario metric (H1). Playtest notes reference metrics, not impressions alone.

---

## 4. The menu

### Theme A — Cover, reimagined

#### A1. Cover intents in the solver (Evade / Fight / Hold) — ★★★ · M · High
- **Problem**: `bcombat_fnc_cover_score` (`cover.sqf:44-71`) has one objective: hard + full + close + not advancing. It cannot express "I want to shoot from here".
- **Proposal**: pass an `_intent` into `find_cover_pos` and `cover_score`.
  - **Evade**: weight full-height hard cover and short travel. Covered route is a bonus (A7).
  - **Fight**: weight low cover where a **peek-height `checkVisibility`** to the threat succeeds (reuse T6 `muzzle_probe_clear` + peek eye heights). Penalise full-height walls with no line of sight. Prefer the side of the object that keeps the soldier's weapon side exposed (minor).
  - **Hold**: like Fight, plus a sector-facing bonus and a penalty for distance from `formationPosition`.
  - Add a **friendly-in-lane penalty** for Fight/Hold (feeds E2).
- **Notes**: keep one solver with several weight tables. The solver already returns `class`/`height` metadata, so the intent mostly reweights existing candidates. It needs very few new raycasts: one VIEW check per finalist only.

**Status: ✅ Done on branch `roadmap_a1` (December 2026), playtested with A3, A5 and A10's halt cover on `roadmap_a5` and released in 1.22.** Plan, implementation notes and results below.

**A1: implementation plan (December 2026).**

- **Who asks the solver today.** The only caller of `bcombat_fnc_find_cover_pos` in the mod is `bcombat_fnc_evasive_cover` (`lib/suppression.sqf`), for incoming fire (`bullet_react`) and hits (`eh_hit`). `bcombat_fnc_react_cover`, the explicit request, has no caller in the mod; tests and missions may call it. So every cover move today is a reaction, and every one is scored for Evade.
- **Why now.** Evade prefers full-height cover (base 55 against 45 for low), so a soldier under fire picks a tall wall it cannot fire over. Since A8, a hold lasts until the threat is lost, so that soldier now sits behind the wall for longer without firing: the "takes cover and goes idle" pattern the maintainer named as the bad case (static fights are fine, idle ones are not).
- **Scope.** `find_cover_pos` takes an intent, `"evade"` or `"fight"`. Evade is today's solver, unchanged, so every existing call and test keeps its behaviour. *Deviation*: **Hold** is left to A5, its only caller, because a weight table nothing calls would be dead code. The weapon-side preference (marked minor) is not done.
- **Fight scoring** (*deviation* from "one weight table per intent", after review: see below). The search itself is the Evade search, so its pick, its gates (bushes only below 18, defilade only below 30) and its candidates are exactly master's. Fight then re-ranks the candidates: each evaluator's best (each house, each outdoor object, the defilade spot) plus each house's best "low" slot (a window). Re-ranked, full-height hard cover earns no premium (−10, so it scores as low cover), and a spot the soldier can fire from, with nobody in its line of fire, earns +15. Only such a spot can displace the Evade pick. So a low wall with a line of sight beats a tall blind wall at up to 15 m more travel (6 m beyond 14 m under fire), and with no spot that can engage, Fight keeps the best protected spot.
  - **Engage check** (`bcombat_fnc_cover_spot_engage_stance`, extracted from the initiative peek walk in a mechanical commit first): from the candidate, a crouching or else standing soldier (respecting a mission stance order) needs a clear FIRE/terrain ray from its muzzle to the threat anchor, and its eye must see the anchor (`checkVisibility` above `bcombat_visibility_threshold`). The peek walk keeps its 2.5 m muzzle probe; Fight checks the whole line, so a crest or rock beyond 2.5 m that stops the muzzle but not the eye does not count as a firing spot. At most 4 checks, best first; the loop stops at the first spot that engages, since nothing ranked lower can beat it.
  - **Lane** (`bcombat_fnc_cover_lane_blockers`, `bcombat_fnc_cover_lane_blocked`): every living non-enemy soldier within the search radius + 50 m (any group, civilians too), and the reserved destination of every groupmate now moving to cover, rules a spot out when it stands more than 1 m out along the first 50 m of the line of fire, within 1.5 m of it and within 2 m of the spot's height (so a squadmate on the street does not rule out a first-floor window above it). One `nearEntities` per Fight solve; the lane test is plain geometry and runs before the rays.
- **Intent of a reactive move** (`bcombat_fnc_cover_reactive_intent`). Fight only when all of these hold:
  - the move answers incoming fire, not a hit;
  - the pass was measured more than 3 m away (A2's "first crack" bound); a pass of unknown distance counts as close;
  - suppression is at most 25 (A8's line for badly suppressed);
  - the threat can be placed (`get_threat_anchor`, within evasive cover's own tolerance);
  - the soldier may fire (`may_open_fire` and the `FIREWEAPON` feature). bCombat's own line-of-fire lock (T7) does not count, since a new spot with a clear lane answers it; a mission lock under it still does.

  Otherwise Evade. Deterministic, no dice. The gait does not change: both are reactions. An explicit request (`react_cover`) stays Evade.
- **Guards.** No new command sites and no new commands. The eligibility checks, leash and waypoint area, reservations, blacklist and travel caps are unchanged; the intent only re-ranks candidates the solver already finds. Perceived knowledge only: the engage check aims at the threat anchor, never at the enemy. The smoke answer for a long exposed run is skipped when the chosen spot passed the engage check, because the smoke would blind the line of fire it was chosen for. That includes an Evade pick that Fight checked and found to be a firing spot. A spot that did not pass the check, or was not checked (only the best 4 are), keeps the smoke answer as before.
- **Decision log.** The "requested" entry names the intent and the engage stance next to the cover class and height, e.g. `9 m hard low fight Up`.
- **Tests.** A new `test_cover_intents`, the existing cover tests unchanged, and a new `bench_cover_intents` (below).

- **Implemented** (December 2026), as planned above, plus:
  - **Engine fact, confirmed by a temporary VR probe** (scripted rounds via `createVehicle` + `setShotParents` + `setVelocity` 800 m/s past a pacified soldier at known lateral offsets, logged with a raw `Suppressed` EH and a spy on the danger queue). For `B_65x39_Caseless` the `Suppressed` EH fired at measured distances 1.7, 2.4, 3.3, 5.2, 6.0, 6.6 and 7.6 m and not at 9 or 12 m. For `B_9x21_Ball` it fired at 1.7 and 3.3 m, not at 5 m. That matches `dangerRadiusBulletClose` (8 and 4 in `weapons_f`), not `suppressionRadiusBulletClose` (6 and 2). Cause 9 fired once, for a 1 m pass, and never for wider ones. So the measured pass covers the whole loose band, a pistol pass at 3–4 m can count as loose, and a window that stays unmeasured after the T9 grace is rare (timing, non-bullet ammo, a `SUPPRESSION`-locked soldier whose Cause 9 came first, or a lower-penalty second shooter). Keeping "unknown counts as close" is the conservative answer, chosen on purpose.
  - **Known limits.** Each outdoor object contributes only its best Evade spot as a candidate, so a firing spot further along the same wall is not seen. The lane check sees where people stand now and where groupmates moving to cover are going, not where other groups are heading. Posture after arrival is unchanged: the soldier settles as before (a crouch behind low cover), and T6 peeks raise it to fire. Behind 0.88 m sandbags a crouching muzzle (0.82 m) is blocked, so it fires standing. The decision log names a stance only for a spot that was checked, so an Evade pick outside the best 4 shows "fight" with no stance. A mission `FIREWEAPON` lock set *after* T7's own lock looks like T7's lock, so that soldier still fights. The full-line FIRE ray reads at most 4 surfaces and skips men and bushes, so a line through 4 or more of them could miss a hard object beyond. The VIEW check usually catches it.
  - **Tests.** New `test_cover_intents`, 10/10 at `--repeat 10`:
    - I1–I3: Evade (and the default) picks the tall wall. Fight picks the low wall, records `engage = "Up"`, and the spot is hard cover at 0.6 m.
    - I4: prone and crouch orders, under which the soldier cannot fire over the low wall, keep the tall wall.
    - I4b: from 3 m east the blind low wall is nearer, and Fight still keeps the tall wall. The first implementation failed this (see the review).
    - I5: who blocks a lane: a prone groupmate (which does not stop the shot itself), a friendly of another group and a civilian block it. A mate off the line, a mate behind the spot and a reservation whose owner is not moving to cover do not.
    - I6: every case of the intent rule, including bCombat's own line-of-fire lock against a mission lock.
    - I7: a live loose pass ends at the low wall. The log reads "fight Up", the soldier is protected at 0.6 m, and the test's own FIRE and VIEW rays from a standing soldier there reach the enemy.
    - I8: a live close crack ends at the tall wall, logged "evade".
  - **Review.** An independent review (December 2026) found:
    - **High:** the first implementation scored the whole search with Fight weights. With no spot that could engage, Fight then took the *nearest* hard spot, not the best protected one. Fixed by the re-ranking design above.
    - **Fixed:** house window slots were never candidates; the engage probe stopped at 2.5 m; the decision log did not name the stance; smoke could blind a firing spot; T7's own lock forced Evade; the lane check saw only groupmates' current positions; the loop did redundant rays; ties went to the later candidate.
    - **Checked and kept:** "unknown proximity counts as close" (the probe above).
    - **Second round:** nothing blocking. Fixed: wording on the "none" trials, the live exposure and smoke; the test's log check reads by time, and its fake line-of-fire snapshots are atomic. Documented: the edges under "Known limits".
    - **Branch review** (A1 and A3 together): the lane test ignored height, so a person on the street ruled out a first-floor window (fixed, with I5 cases). The FIREWEAPON rule moved to `predicates.sqf` (`bcombat_fnc_fire_locked_by_mission`). Left: other groups' cover destinations (a known limit) and the per-round cost of A3's bearing record (cheap; profile before changing).
    - **Declined:** a shared constant for the suppression line 25. It is already a literal at five sites, so changing it is a separate mechanical refactor.
  - **A/B, `bench_cover_intents`** (built for A1). A lone armed soldier 6 m from both a 3.6 m concrete wall and a 0.9 m sandbag row, square to an enemy 120 m north. Scripted passes at 6 m (loose) or 1 m (close), and a live duel at 100 m. `master` vs `roadmap_a1`, 3 repeats, 12 trials a side:

    | Scenario | Metric | master | A1 |
    | --- | --- | --- | --- |
    | choice_loose_pass | first pick | full×12 | low×12 |
    | choice_loose_pass | end cover | full×12 | low×8, none×4 |
    | choice_loose_pass | engageFrac | 0.25 | 0.92 |
    | choice_loose_pass | shots | 0.9 | 10.0 |
    | choice_loose_pass | idle s / longest idle s | 14.1 / 11.9 | 3.9 / 2.8 |
    | choice_loose_pass | exposedFrac (1.0 m) / protectedFrac (0.6 m) | 0.25 / 0.75 | 0.76 / 0.72 |
    | choice_close_pass | first pick / end cover | full×12 / full×12 | full×12 / full×12 |
    | live_choice_100m | first pick | full×12 | full×9, low×3 |
    | live_choice_100m | engageFrac / idle s / shots | 0.23 / 20.0 / 9.8 | 0.57 / 17.1 / 7.9 |
    | live_choice_100m | exposedFrac | 0.22 | 0.48 |

    How to read it:
    - Under loose fire, the soldier now fights from cover instead of idling behind a wall it cannot see past. Protection at 0.6 m is unchanged.
    - The exposure metric samples at 1.0 m, so a soldier firing over sandbags counts as exposed by construction.
    - The four "none" trials are not bCombat moves. The decision log shows "arrived, nothing to return to" and "released". Then the engine plans a move for the lone soldier, which leads its own group, toward the enemy it can now see (`expectedDestination` "LEADER PLANNED").
      - This holds for any group leader without an ordered move, not only a one-man group. A leader is never `in_formation`, so A8 has nothing to hold it to and releases it at once. A squad member would be held.
      - After A1 such a leader more often has a line of sight. Holding idle leaders belongs to A5 (halt posture). *A5 holds a halted leader that takes cover from the open; one that reached cover by this kind of move is still released on arrival (A5's notes).*
      - Why a YELLOW leader plans toward a visible enemy, and whether the mission's `enableAttack false` stops it, is *verify*. bCombat must not touch that setting either way.
      - A bench scenario with the subject as a squad member, where the A8 hold applies, would measure the common case. It is not built yet.
    - In the live duel, most rounds pass within 3 m or push suppression past 25, so 9 of 12 first picks stay Evade.
    - The live engage and idle changes are within the A/A noise the bench's author measured (exposedFrac ±0.21, idle ±4.5 s, shots ±2.2). The exposure rise (+0.26) is not: it is the expected cost of the 3 fight picks, soldiers firing over a low wall.
  - **A/B, `bench_evasive_cover`** (final tree, 3 repeats): every scripted scenario makes the same choices; the cover reached, protection and stance flags are identical. Times and distances moved differ by at most 0.1 s and 0.3 m. Ordered moves still reach the order. `live_duel_40m` varies run to run in both directions. On the first implementation it gave shots 6.6 → 19.4 and exposedFrac 0.17 → 0.37; on the final tree it gave shots 11.4 → 14.3, exposedFrac 0.24 → 0.28 and endExposed 0.25 → 0.58. Its stone wall offers no firing spot (a probe showed both intents pick the same spot), so the cover pick is master's. An A/A of `master` against itself spread just as widely (shots 15.3–17.7, exposedFrac 0.25–0.37).
  - **Full suite** with `--hc -j auto` on the final tree: 26/26, no RPT script errors, `test_hc_locality` passed. An earlier full run of the same code failed `test_t9_suppression` V08 once: the fire task released 0.26 s after its deadline. That is the long-standing V08 flake ("the known flake" in older entries), a fault of the test, not of the mod. A per-frame trace under 12 concurrent copies showed the old fire task releasing 0.4 s after the burst was retired, well before the deadline, and a new fire task on the newly assigned enemy starting 33 ms later; the test, polling every 50 ms for no fire task at all, missed the gap. Under the same load master failed it 3 times in 12 and this branch once in 12. Fixed in the test (`d2b8866`): it now waits until the fire task no longer targets the old enemy. 24/24 at 12 concurrent copies.
- **Needs a playtest**:
  - whether soldiers under loose fire now pick sensible fighting positions and use them (peek and fire, not stand and trade);
  - whether 15 extra metres is too far to go for a line of sight;
  - how often a soldier leading its own group walks off a firing spot toward a visible enemy, as in the bench;
  - how it plays in towns, where window slots now compete.

#### A2. Evade trigger rework — ★★★ · S–M · High
- Remove the `_speed < 3` gate. Moving units evade within the **formation-slot leash** (A5 helper) instead.
- Replace `_dist > 25` with scoring: reject candidates whose travel distance exceeds ~40 % of the threat distance, and allow ≤ 3 m "step behind" moves at any range.
- **First-crack response**: when *exposed* and the pass is ≤ ~3 m (T9 gives the distance), evade immediately, with no `level > 5`/dice gate. Higher suppression extends hold and lowers peek willingness rather than gating the reaction.
- New triggers routed to Evade: `Hit` (wounded soldiers currently only return fire, `event_handlers.sqf:101-122`), explosion near (B2), enemy grenade near (F2: pins lifted, released in 1.24; moving away is A12 part 2's grenade cost term), squadmate killed within ~15 m (`UnitKilled`, 2.18).
- Fix the `findNearestEnemy` vs shooter mix-up (§2.1).

**Status: ✅ Released in 1.24 (merged from branch `roadmap_a2_slot_term` on 11 December 2026), with no playtest of its own. The crouch is covered by D1's posture window (12 December 2026).** Most of A2 landed before work on it started, through T9, the evasive-cover work, A1, A3 and A8 (§0.1). The rest was built on branch `roadmap_a2` (`39a7b2b`, 6 December 2026, never playtested), with plan, A/B and notes in that branch's copy of this section. The maintainer reassessed it against `master` and D1 on 11 December 2026. What came of each part:

- **Slot leash → soft slot term, released in 1.24.** The branch's leash bounded a formation member's evade to 20 m around its slot. The maintainer's objection: if a far spot still wins on score, it probably should win. The cover radius (40 m objects, 25 m buildings) already bounds the search, and travel scoring already makes long runs rare. So the leash became a score term instead, see Implemented below.
- **Route rule: ❌ dropped.** The rule refused a spot farther than `max(3 m, 0.4 × threat distance)` if the straight line to it came within 80 % of the soldier's distance from the threat. Here is why it went:
  - `cover_score` already charges −2 per metre a spot closes on the threat, plus −1 per metre of travel and −1.5 more per metre past 14 m under fire. The rule mostly duplicated that as a hard refusal.
  - What it added was catching runs that pass close to the enemy but end no nearer. That is route exposure, which belongs in **A7** as a score term.
  - Its A/B showed no gain, only no harm, and the first version (a plain reach cap) left a soldier standing exposed instead of running 8 m sideways to a wall.
  - The maintainer's direction: decisions like this should come from the score. Weighing cover of different quality against taking no action at all is for the utility work (**B4**, A12's slice).
- **Casualty trigger: ❌ dropped.** On `roadmap_a2`, a class `Killed` handler made squadmates within 15 m evade from the killer. It was a cover trigger, not suppression. Casualty-as-suppression is master's danger Cause 5 (`bcombat_penalty_casualty`), which **D1** moves to alertness. Why it was dropped:
  - **Revive mods.** Source read on 11 December 2026:
    - *Antistasi Community Edition without ACE* (`fn_handleDamageAAF`). A fatal rebel hit on an enemy AI is a real kill 50 % of the time (75 % for the head). `Killed` then fires at once and names the shooter. Otherwise the soldier is downed (`setUnconscious`). Antistasi runs its own reaction (`A3A_fnc_AIreactOnKill`: cover when not in COMBAT, support calls, `allowFleeing`). The soldier bleeds out 300 s later through a sourceless `setDamage 1` (`fn_unconsciousAAF`), so a late reaction naming the original shooter is not expected (*verify* the killer that `Killed` reports then).
    - *ACE*. AI unconsciousness is on and AI fatal injuries kill at once by default. A soldier who dies later from unconsciousness (cardiac arrest, 300 s by default) passes `ace_medical_lastDamageSource`/`lastInstigator` to `setDead`, so `Killed` names the original shooter minutes later. Under ACE the late reaction is real.
    - In both, a soldier who is only downed triggers neither `Killed` nor, presumably, Cause 5 (*verify*).
  - **Small gain.** A squadmate within about 8 m of the casualty usually gets near misses of his own (`Suppressed` fires up to ~7.6 m for 6.5 mm) and evades anyway. The trigger mainly helps at 8–15 m and against one-shot kills.
  - **Replacement:** a witnessed casualty (killed *or downed*) becomes an alertness event with a bearing (**D1**), and **A4**'s pre-emptive cover decides whether to move. If a direct trigger is still wanted, fire it when the squadmate is wounded, not when he dies (its `Hit`, or ACE's wound event). That covers downs and cannot fire late. `roadmap_a2`'s `bench_evasive_cover` scenario `casualty_20m` (a squadmate killed 4 m away, shooter 20 m) is the measure: 6.7 s to protection on `master` at the time.
- **Crouch when no cover is in reach: ✅ covered by the posture window, no new code (12 December 2026).** When no spot is found under fire, the soldier records a "duck" posture (crouch, or prone above suppression 25), held like a "stay". It touches `stance_set` and the posture window, which D1 reworks, so it waited for D1. With D1 on `master`, the existing suppression posture window already does it: `roadmap_a2`'s E6 scene, ported as `test_evade_posture` (branch `b1_suppressed_only`), shows a soldier standing in open ground under a close pass, with nothing in reach, making no cover move and crouching within 3 s, while a soldier under a mission `setUnitPos "UP"` stays up. E1's half (an 8 m run toward the enemy refused for a duck) belonged to the dropped route rule.

**Implemented: the slot term** (branch `roadmap_a2_slot_term`, released in 1.24).
- `bcombat_fnc_cover_slot_cost` (`lib/cover.sqf`). Under fire, a candidate costs `bcombat_cover_slot_weight` (0.25) per metre it lies beyond `bcombat_cover_slot_free` (8 m, the halt radius) from the soldier's formation slot. It is a plain term of `bcombat_fnc_cover_score` itself (its `_formSlot` argument), so every candidate is scored once by the same function: each `buildingPos` slot and window, each lee point of an outdoor object, each bush and each defilade sample. The evaluators' own picks, the bush and defilade gates and the fight re-ranking therefore all see one score. `find_cover_pos` takes the slot as `_incoming`'s third element and passes it to the three evaluators. *Revised after review:* the first version subtracted the cost from each evaluator's best after the fact, which ranked objects but not the candidates within one. A big house could then hand in its far-side slot. A cap that kept a spot scoring above 0 from dropping below it was removed too. `find_cover_pos`'s "above 0" acceptance doubles as the take-cover-or-not threshold, and that decision is left to the score (and later to B4). The case is rare, because a spot far enough out to pay a real slot cost has usually spent its score on travel already.
- `bcombat_fnc_cover_slot_anchor` (`lib/movement.sqf`) gives the slot. It applies to the same soldiers the leash covered: AI-led members following their formation (no command, or `in_formation`). A leader, a member on an order of its own and a player's soldiers have none, and neither does a slot of `[]` or the origin. A mission's HOLD/GUARD/SENTRY area and player orders still bound the spot through `leash_area` and `can_move_to_cover`. Only `evasive_cover`'s reactive search passes a slot. Halt cover keeps its own hard 8 m leash, and explicit requests and the initiative layer pass none.
- Scale: hard cover starts at 45 (55 at full height) and loses 1 per metre of travel. Of two similar walls, one 24 m from the slot costs 4 points more than one within 8 m. A full-height wall 30 m from the slot loses 5.5, about half its edge over low cover.
- **Tests:** `test_cover_slot`.
  - S0: the cost, and `cover_score` charging it.
  - S1: a following member has its formation position as its slot, a leader has none.
  - S2: a member 16 m east of its slot, with walls east and west and the east lee about a metre nearer. Without the cost the east wall wins; with it, the west wall wins, both in `find_cover_pos` and through a real close pass into `evasive_cover`.
  - S3: a member on an ordered move has no slot.
- **A/B** (`master` against the branch, 11 December 2026). An A/A of `master` was run to gauge noise. Three A/B runs: the first two used the first version (cost applied after the fact), the third used the in-score version with the cap. The cap only touches spots scoring near 0, so the uncapped final version was not A/B'd again.
  - `bench_advance` (4 scenarios, 6–12 trials a side): **no outcome moved beyond its A/A spread.** That spread is ±15 m on `wAdvance` and ±40 m on `wLeadAdv`. The new `wSlotGap` metric (a member's mean distance from its slot) moved by at most 1.1 m either way, against an A/A of up to ±1.2 m.
  - `bench_cover_hold` `squad_leader_moves` (the leader walks off while members hold cover), the one consistent signal:
    - `rejoined` +0.25, +0.04 and +0.29 across the three runs (A/A +0.04);
    - `endDistLeader` −3.6, −1.8 and −2.1 m (A/A −1.5 m).
    - Members that took cover toward the squad get back to it more often. The other two scenarios were unchanged.
  - `bench_halt_cover` (first run): unchanged, as expected, since halt cover passes no slot.
  - Reading: no regression and a small gain in squad cohesion. These scenes have sparse cover, so two similar spots on opposite sides of a member rarely come up. `test_cover_slot` S2 shows the mechanism directly.
- **Full suite** with `--hc -j auto`: 39 passed, no RPT script errors, `test_hc_locality` passed.
- **Needs a playtest:** whether squad members under fire visibly stay with their squad, and whether 0.25 per metre is enough to matter in towns, where many spots compete.

#### A3. Incoming-fire bearing for unknown shooters — ★★★ · S · Med (*verify*)
- **Problem**: `get_threat_anchor` needs `targetKnowledge`. Against an unseen ambusher, cover falls back to "any hard shelter", with no idea which side of the wall is safe.
- **Proposal**: the `Suppressed` EH passes the projectile (`_ammoObject`, already received by T9's handler). Reverse its `velocity` to get the **direction of incoming fire**. A soldier hears the crack and the thump, so this is not a cheat. Store it as a short-lived *bearing anchor* (e.g. 10 s), with angular noise scaled by `1 - skill` and distance, and project a pseudo-threat point ~150 m along that bearing for the occlusion tests. Use it only when no knowledge-based anchor exists.
- **Verify**: that the projectile object is still valid with a meaningful velocity at EH time, including for ricochets.
- **Impact**: ambushes start to look right. Soldiers dive to the *correct* side of the wall before they ever see the shooter.

**Status: ✅ Done on branch `claude/a3-fire-bearing-ca2ae8` (rebased onto `roadmap_a1`, A1 included), playtested on `roadmap_a5` and released in 1.22.** Probe, plan, implementation notes and results below.

**A3: engine probe (December 2026).** A temporary VR test (`test_a3_probe`, not committed) on the 2.22 dedicated server with HC1, logging every `Suppressed` event in full:

- **Parameters.** The EH passes seven: `[unit, distance, shooter, instigator, projectile, ammo class, ammo config]`. `distance` is the pass distance (0.5–2.7 m in the probe).
- **The projectile is usable.** It is alive and local when the EH fires, for real rounds (`forceWeaponFire`, 80 m and 250 m) and for spawned ones (`createVehicle` + `setShotParents`), on the server and on HC1: the HC simulates its own local copy of a server shooter's round. Its velocity is the round's current one (720–830 m/s). Reversed, its azimuth matched the line of fire within 0.01° on the server and 0.14° on the HC (measured from the shooter's position at the shot). From the soldier's own position the direction differs by the pass offset: at most 1.1° at 80 m.
- **Ricochets.** A deflected round is the same projectile (its `Deflected` EH fires; 772 → 502 m/s), and `Suppressed` then reports the velocity after the deflection, so the bearing points back to the ricochet point. Of five rounds at 3–15° to a concrete wall only the 3° graze ricocheted, and its bearing was 4.3° off the line to the shooter. Accepted without filtering: a soldier hears the ricochet from there too.
- **Hits.** A round that hit the soldier gave no `Suppressed` event (one sample). So the `Hit` reaction has a bearing only from earlier passes. *Verify* with more samples.
- **Friendly rounds.** A friendly round 1.5 m past the soldier gave no `Suppressed` event (`test_fire_bearing` F3 logs the count on every run; 0 so far). *Verify* whether the engine filters by side or by something else.
- **What a soldier knows about an unseen shooter**, which decides how often A3 applies:
  - The engine never reveals the shooter of a near miss: `targetKnowledge` stays unknown and only `lastEndangered` moves.
  - bCombat's own reveal on incoming fire (`bcombat_fnc_reveal`, called by `bullet_incoming`) does. The engine turns a `reveal` value into a step in the perceived position's error: below 1 an error of 100–150 m (the position 60–130 m off, so no anchor), 1–2 an error of 5 m (1–5 m off, an anchor), 4 an error of 0.05 m. bCombat reveals 4 / max(1, d/100) / max(1, angle/45) / √(group size), a quarter of that for a shooter out of view, and nothing for a silenced weapon.
  - So after the first pass a soldier already has a knowledge anchor on an unsilenced shooter in view within about 100 m. A3 matters for silenced shooters (no knowledge at all), shooters out of view, behind the soldier or farther away, and larger groups. Measured: a silenced hidden shooter at 40–200 m stays unknown; an unsilenced one 200 m behind the soldier gives an error of 100 m (no anchor), 80 m behind an error of 5 m (anchor).

**A3: implementation plan.**

- **Trigger: recording the bearing.** Every measured pass refreshes the soldier's fire bearing. `bcombat_fnc_eh_suppressed` hands the projectile to `bcombat_fnc_bullet_incoming` (a new optional fifth parameter), which records it after its own guards (AI unit, detail range, enemy shooter) and before the window reacts (`bcombat_fnc_fire_bearing_record`, `lib/geometry.sqf`). A Cause 9 has no projectile and records nothing. Hot path: one `velocity`, a normalisation, a `findIf` over at most 8 remembered shooters and a `deleteAt`/`pushBack` to keep them in order, one `vectorDistance` (the soldier's distance to the shooter is the one `bullet_incoming` already computes), one or two `setVariable`; no raycast, no config lookup.
- **What is stored** (`bcombat_fire_bearing`, one array per soldier): the time, where the round passed, the reversed direction of flight, the shooter, the soldier's errors, and the perceived range. The errors are an angular offset and a range factor, drawn once per shooter, so a soldier misplaces a given shooter consistently instead of jittering round to round (decide once). The draws live in a separate list (`bcombat_fire_bearing_draws`, the 8 shooters heard most recently), so a round from another shooter replaces the record but the first shooter's next round brings back its own errors. *Changed in review*: the plan kept only the last shooter's draw, so fire alternating between two shooters redrew the error on every switch. The offset is uniform within a spread of (2° + 10° · (1 − skill)) · (0.5 + min(d, 300 m) / 300 m), where skill is bCombat's skill snapshot and d the distance to the shooter: a distant shot is harder to place. That gives 1°–18°: 1.3° at skill 1 and 50 m, about 8° at skill 0.5 and 200 m.
- **The anchor.** `bcombat_fnc_get_fire_bearing [unit, enemy]` returns `get_threat_anchor`'s shape, `[true, pointASL, error]`, while the bearing is under 10 s old and came from `enemy`'s fire (any fire for `objNull`). The point lies along the bearing from where the round passed, at the *perceived range*: the distance from there to the shooter's body (`aimPos`, both in ASL) times a factor drawn once per shooter between 0.7 and 1, clamped to 2–300 m, and at least 1.5 m above the terrain (a round fired from below would put it underground). The delay between crack and thump gives a soldier a rough range as well as a direction, so the range is a perceived cue too. The factor never exceeds 1, so the point falls short of the shooter rather than past it: `close_cover_probe` counts a terrain hit anywhere on the ray, and a house's far wall for a soldier inside it, so a point past the shooter would count the ground or wall behind the shooter as cover. The error is reported the way `targetKnowledge`'s is, as metres across the bearing at the point: range · tan(spread). The range error is left out of it, because cover tests care about the cross-bearing one. *Changed in review*: the plan put the point at a fixed 150 m, with d only scaling the spread. Against a nearer shooter that made a crest behind it count as cover, so a soldier in the open could "stay" in the open, and candidates off to the side were tested at the wrong angle. A first fix drew the factor within 1 ± 0.3 and clamped the range to at least 20 m, which still put the point past a close shooter (the second review round's finding; `test_fire_bearing` F4h fails with it).
- **Decision: who uses it.** Only `bcombat_fnc_evasive_cover`, and only for incoming-fire reactions (bullet windows and the `Hit` EH, `_incoming` true), when it has no usable knowledge anchor: `get_threat_anchor` has none, or its precision gate drops the one it has (error > max(2 m, 0.2 × distance), such as a 5 m error at 20 m). The bearing passes the same gate, so it counts only while its error is at most a fifth of the point's horizontal distance: a spread of about 11.3° at any range (the gate measures in 2D, so plunging fire gets a slightly tighter one). A poor shot at long range (skill below about 0.45 at 300 m) still gets no anchor. With the bearing, the reaction is today's reaction with an anchor: the close-cover "stay" probes, the "continue" probe, the full search radius, and `find_cover_pos` through its existing `_search` argument (no change in `cover.sqf`). The `bcombat_cover_meta` it leaves records the bearing point, so suppression recovery (`suppression_recovery_factor`) and the low-cover prone guard (`stance_set`) see the threat direction too, through their existing fallback to the meta.
- **Who does not use it:**
  - explicit cover requests (`react_cover`, `_incoming` false): incoming fire is the cue, and `find_cover_pos` derives their anchor from knowledge itself;
  - `get_threat_anchor` and its other callers: the fire task's peek, initiative, the evasive roll, recovery's and the stance guard's direct anchors. They act on an enemy the soldier perceives, or aim at it;
  - A8's `cover_rejoin_exposed` keeps answering "exposed" for a threat the soldier cannot place. A bearing is a direction and a rough range, not a place to test the way back from: a wrong "hidden" sends the soldier into the open, a wrong "exposed" costs at most the 4 s wait;
  - A8's `cover_exit_reason` keeps asking for perceived knowledge of an enemy. Under an unseen shooter's fire the quiet window (4–6 s) already keeps the soldier in cover; the bearing would only stretch that to 10 s.
- **Guards.** No new command site: the record is data. Every guard of `evasive_cover` (AI unit, `COVER` feature, mission locks, player orders, `can_move_to_cover`, owner admission) runs before the anchor matters. The bearing and the draws live on the soldier's owner and are cleared with the other transient incoming-fire state in `suppression_reset` (locality loss, unit setup, end of suppression).
- **Tests.** A new `test_fire_bearing`: the record through the engine (a spawned round from a hidden, silenced shooter: bearing within the spread, error as modelled, no knowledge anchor); the offset kept per shooter, replaced by another shooter, and expiry; a precise knowledge anchor wins, a coarse one falls back to the bearing, too coarse a bearing is dropped; the outcome: a soldier at the end of a wall, fired on by an unseen shooter from the north and, mirrored, from the south, ends on the side away from it; A8's answers unchanged; friendly rounds record nothing. `test_hc_locality`: a server shooter's round past an HC-local soldier records a bearing on the HC, and locality loss clears it. Benchmark: a new `bench_fire_bearing` (hidden, silenced shooter; spawned rounds go through the engine, so both builds get the same `Suppressed` events) compared with `master` by `ab`.

- **Implemented** (December 2026), as planned except where marked *changed in review* above, plus:
  - `bcombat_fnc_fire_bearing_record` and `bcombat_fnc_get_fire_bearing` (`lib/geometry.sqf`), with plain globals beside them, not CBA settings: `bcombat_fire_bearing_lifetime` (10 s), `bcombat_fire_bearing_range_noise` (0.3), `bcombat_fire_bearing_range` ([2, 300] m) and `bcombat_fire_bearing_draws_max` (8).
  - `bullet_incoming` takes the projectile as an optional fifth parameter and records after its guards; `eh_suppressed` passes it. The fallback is one block in `evasive_cover`, right after the knowledge anchor's precision gate. `suppression_reset` clears both variables. A comment in `task.sqf` says why `cover_rejoin_exposed` ignores the bearing.
  - No change in `cover.sqf`, no new command site, no new setting, so `readme.md` is unchanged. `addons/main/AGENTS.md` invariant 5 names the bearing as the one non-knowledge source of a threat position, for cover tests only.
  - The `Hit` path benefits too, since it calls `evasive_cover` with `_requireBearing`: a soldier hit by a shooter it cannot place, after a round from it went past, now takes cover; on `master` it did not move.
- **With A1** (the branch is rebased onto `roadmap_a1`). A1's `bcombat_fnc_cover_reactive_intent` takes `evasive_cover`'s `_hasAnchor`, which is also true for a fire bearing, and its "fight" intent (a pass over 3 m, suppression at most 25, a soldier free to fire) would then pick a firing spot with a clear line to the bearing point: near the real position of an enemy the soldier has not perceived, which the charter forbids. So the A3 block sets `_fromBearing`, and the intent gets `_hasAnchor && { !_fromBearing }`: a bearing always evades, as A1's changelog promises for an enemy the soldier cannot place (`test_fire_bearing` F4i). The rebase itself only conflicted on `initServer.sqf`'s `_bench` array.
- **Tests.** New `test_fire_bearing`, 10/10 at `--repeat 10`:
  - F1–F2, the record through the engine (spawned rounds from hidden, silenced shooters): the bearing within the spread of the true direction, the spread and error as modelled, the perceived range within its noise and never past the shooter, the shooter matched; the next round keeps the errors, another shooter's round replaces the record, the first shooter's next round brings its own errors back, an old bearing expires.
  - F3: a friendly round (through the engine, and on a direct call with a live round), a Cause 9 and a null projectile record nothing; an enemy's live round, as the control, does.
  - F4a–i, which anchor `evasive_cover` takes: the bearing without knowledge; precise knowledge over a wrong bearing; the bearing over knowledge too coarse for the gate; no anchor from a bearing too coarse for it; `react_cover` ignores it; a soldier sheltered from it "stays" and its cover meta keeps the point; the `Hit` path moves against it; in a house, the wall behind a shooter 3.6 m off is no cover (fails with the first fix's 20 m floor); a loose 4 m pass that would give A1's "fight" intent with a placed enemy gives "evade" with a bearing (fails without the guard).
  - F5, the outcome: a soldier just past the end of a wall, fired on once by an unseen shooter 100 m north and, mirrored, south, moves and ends on the far side, shielded from it.
  - F6, A8 unchanged: with a fresh bearing `cover_rejoin_exposed` still says "exposed" and `cover_exit_reason` "threat lost"; the control, with the shooter revealed, says "hidden".
  - Not vacuous: with `bcombat_fire_bearing_lifetime` at −1 (no bearing ever fresh), F1, F2, F4a, F4c, F4f and F4g fail (the RPT line cuts the list off there), and in an earlier run of the same check the F5 soldiers never moved. With the first fix's range (factor up to 1.3, at least 20 m), F4h fails: the soldier "stays" in the open room.
  - `test_hc_locality`: a server shooter's round past an HC-local soldier records a bearing on the HC within the spread, and locality loss clears the bearing and the draws.
  - Full suite with `--hc -j auto --timeout 400`: 27/27 after the rebase onto `roadmap_a1` (with `test_cover_intents`), no RPT script errors, `test_hc_locality` passed; 26/26 the same way on `master` before the rebase, on the final build and on the builds before each review round. `test_fire_bearing` 10/10 at `--repeat 10` both before and after the rebase. The default 120 s timeout cut off the longest shard (8 tests, 227 s) in one run on a host loaded by another session's runs.
- **Benchmark.** New `bench_fire_bearing`: a soldier 1.5 m past the east end of an 8 m stone wall, in line with it, so it is exposed from north and south alike; a hidden, silenced shooter; spawned rounds that pass 1.2 m from its chest through the engine, so both builds get the same `Suppressed` events. Skill 0.5 (the control 0.1). `ab --base master --head . --repeat 3` on the reviewed build, 12 trials per cell:

  | Unseen shooter | cover move | first shielded | exposed share | ends exposed | ends on the far side | moved |
  | --- | --- | --- | --- | --- | --- | --- |
  | 100 m north, 1 round | 0 → 1.00 | never → 2.3 s | 1.00 → 0.19 | 1.00 → 0.00 | 0.00 → 1.00 | 0.0 → 3.9 m |
  | 100 m south, 1 round | 0 → 1.00 | never → 1.3 s | 1.00 → 0.11 | 1.00 → 0.00 | (1.00) → 1.00 | 0.1 → 3.3 m |
  | 100 m north, 7 rounds 1.5 s apart | 0 → 1.00 | never → 2.3 s | 1.00 → 0.15 | 1.00 → 0.00 | 0.00 → 1.00 | 0.6 → 4.0 m |
  | 250 m north, 1 round | 0 → 1.00 | never → 2.7 s | 1.00 → 0.22 | 1.00 → 0.00 | 0.00 → 1.00 | 0.1 → 3.6 m |
  | 250 m north, skill 0.1 (control) | 0 → 0 | never → never | 1.00 → 1.00 | 1.00 → 1.00 | 0.00 → 0.00 | 0.1 → 0.0 m |

  On `master` no soldier took cover from the unseen shooter: with no anchor the search keeps to shelter within 5 m, with nothing to test it against, and found none at the wall's end; it crouched (or went prone under sustained fire) in the open. With A3 every soldier went round the end of the wall to the far side and stayed shielded. The low-skill control's spread (14.7° at 250 m) is over the gate, so both builds match, as designed. The south scenario's "far side" on `master` is an artefact: the soldier stands on the wall's line and the metric takes the sign of a few centimetres of drift. Four earlier runs, on the builds before each review round, gave the same picture: the same cover, protection, exposure-at-the-end and far-side rates, exposed share within 0.03, first shielded after 1.3–2.7 s, moved 2.8–4.0 m. `bench_evasive_cover` (known shooters; `--repeat 3`, two runs on the build before the review, one on the round-2 build and one on the final build): every scripted scenario keeps its cover, protection and stance outcomes, with timing deltas within 0.3 s; `reachedOrder` read 0.92 against 1.00 in two of the four runs, in a different ordered-move scenario each time, and 1.00 in both on the final build (the A/A spread for it is ±0.17, see B3a step 1); `live_duel_40m` swung both ways (below).

  *On top of A1* (after the rebase; `ab --base roadmap_a1 --head . --repeat 3`): `bench_fire_bearing` gives the same picture as against `master` (every unseen-shooter scenario 0 → 1.00 cover, protected and far side, first shielded after 1.3–2.6 s; the control unchanged). `bench_cover_intents`' scripted scenarios deliver passes without a projectile, so A3 cannot act there: first picks and end covers are identical, and the end-stance flags of `choice_close_pass` swung by 0.42 on identical paths, which is that bench's own noise. Its live scenario and `bench_evasive_cover` stay within their noise, and the scripted `bench_evasive_cover` outcomes are identical.

- **Review** (one reviewer agent, four rounds; the last only confirmed the round-3 fix). Round 1: the fixed 150 m point (above); the draws re-rolled whenever the shooter changed (above); the A1 clash (above); F3's friendly round had no positive control (it turned out the engine gives a friendly round no `Suppressed` event at all, so F3 also uses direct calls); the benchmark relied on the spawned unit's default skill; F4c's fixture checked a fixed 4 m instead of the real gate. Round 2: the first range fix still put the point past a close shooter (fixed: the factor is at most 1 and the floor 2 m, and F4h tests a house); the draws were first-in, first-out over 4 shooters (now least recently heard, over 8); the docs contradicted themselves. Round 3: the range compared an ASL point with an object through `distance`, which reads the array as AGL (*verify*; the arrival check in `task_move_to_cover` relies on that reading), so on high ground it would have grown by the terrain height and put the point far past the shooter again; flat VR cannot show it, so it is fixed by construction (`vectorDistance` to `aimPos`, both ASL) and F1/F2 compute their expected range the same way. No sticking points after round 3. Kept: the distance to the shooter scales the spread and sets the range. The reviewer judged it a perceived cue, not a leak: it stands for the crack-thump delay, only cover tests read the point, and `bullet_incoming` already uses the same distance for the penalty, smoke and return-fire range.
- **Seen along the way, not addressed** (leads):
  - A round that strikes cover right beside the soldier gave it knowledge of a hidden, silenced shooter in both builds (a first benchmark scenario, with the soldier on the shooter's side of the wall, was dropped for it). Not isolated: perhaps bCombat's danger-cause reveal, which only quarters the value for a silenced weapon (`fsm.sqf`, causes 0/3/8/10), perhaps the engine. *Verify*.
  - A3 does not turn the soldier's head: a `glanceAt` or `doWatch` toward the bearing after arrival would make the reaction readable, if the owner admits it.
  - `bench_evasive_cover`'s `live_duel_40m` swung both ways between runs (`master` → A3, subject rounds 28.3 → 16.3, 11.4 → 24.7, 16.8 → 20.7 and, on the final build, 11.7 → 12.5; idle time 11.1 → 14.1 s, 15.3 → 12.6 s, 13.4 → 12.7 s and 14.5 → 15.3 s): the duel's noise. A3 can reach it only when the subject's knowledge of the visible shooter is too coarse for the gate.
- **Needs a playtest**: whether soldiers now look too clever against ambushes, or rightly startled; the spread (1°–18°) and the 10 s lifetime; silenced shooters, which are A3's main case but have little thump, so a suppressor should probably widen the range noise and the spread (`weapon_is_silenced` is cached and cheap); subsonic rounds, which have no crack; ricochets in towns; rolling ground, which VR cannot show; and buildings, where at a few metres the soldier's angular error can turn the ray onto a door frame or wall that the true line clears, and so count it as cover.

#### A4. Pre-emptive "Fight" cover (contact posture) — ★★★ · M–L · Med

**Opt-in pilot released in 1.25.** See [implementation plan §5](cover_decision_implementation_plan.md). `bcombat_allow_contact_cover` defaults off. Maintenance checks after halt and before initiative. Only an AI-led subordinate in a moving formation in COMBAT can enter. Use the current perceived contact, age under 10 s, error ≤max(2 m, 20% of range), at least 15 m away and within weapon range. No group cache, AWARE patrols, leaders or player-led groups in this pilot.

The shared comparison admits only hard cover 3–10 m away inside the moving slot and mission bounds. The spot must protect the soldier in the current posture (1.45 m standing, 1 m crouched, 0.35 m prone) and offer a usable firing stance. Check protection again on arrival. The pilot issues no stance order.

For the standing pilot, exclude spots already classified low by the 1.35 m probe. This conservative rule may discard irregular openings. A full tag alone cannot guarantee protection at 1.45 m. Check the actual height once per remaining eligible finalist before scoring. Crouching and prone soldiers can still use low spots. The extra probe count depends on the shortlist, capped by collection at 16 outdoor spots, two slots per house for four houses, and one terrain spot. Only eligible candidates compete for the four route and four engagement checks. `test_contact_cover_guards` puts four exposed spots ahead of a protected fifth in all three poses. The cost to switch falls from 25 to 15 as effective alertness rises. The five-second cooldown is independent of reactions.

Incoming fire or an explicit request can replace a voluntary walk, continue it at cover priority or turn the owned stop into a hold here. A halt can inherit a voluntary hold in place. See [command ownership](command_ownership.md), `test_contact_cover`, `test_contact_cover_hold` and `test_contact_cover_guards`.

**Review comparison.** Four repeats against `c45716f` (`8afe13b1`) reduced holds at the original low wall from 10/12 to 0/12. Independent chest protection was rare on both sides (2/12 and 1/12). With a raised barrier and an initial crouch, protection fell from 12/12 to 8/12 and mean exposure rose from 6.55 to 9.85 s. All claims released, but only 9/12 rejoined within the observation window on the revised build. This validates the refusal to assume a crouch and leaves the benefit of voluntary movement unresolved. Keep disabled.

**Original pilot before the posture check.** In `bench_prefire` (local `.hemttout/test/ab/532890a1/report.md`, four repeats against `cc1ace2`, compare head off/on), 10/12 wall trials reached a hold, all rejoined, and no move started in the open. Yet only 1/12 gained independently measured chest-height protection, versus 0/12 off. In 15 seconds mean exposure changed from 14.90 to 14.42 s, idle time from 10.24 to 12.14 s and progress from 7.97 to 4.20 m. A low protecting stance is possible at this fence but a hold alone does not prove protection. The unarmed contact isolates the pre-fire interval. Verify a moving formation in towns and at taller cover before revisiting the default.

**Original proposal**

- **Trigger**: a fresh contact (personal or group `targetKnowledge`, age < ~10 s, error within anchor tolerance), within weapon range, while the soldier is *not* under fire and the group is in COMBAT (or AWARE with a hostile within ~150 m).
- **Behaviour**: if the soldier is not already in cover against that bearing (`unit_in_cover`), find a **Fight** position within the leash (A5 helper), move deliberately (no sprint, keep TARGET/AUTOTARGET on), face the threat, and use T6 peeking when firing.
- **Enabling piece, the "group threat picture"**: a cheap per-group cache, refreshed about every 2 s from the leader's `targets`/`targetKnowledge`, holding weighted threat bearings. Every member reads it instead of calling `findNearestEnemy` and `targetKnowledge` again. This uses group knowledge only and stays non-omniscient.
- **Coexistence**: skip units with explicit orders. *Correction (December 2026)*: the original proposal suggested checking `formationTask` (A9) to skip units already in a native Formation FSM cover state, but Altis Zeus probes confirmed `formationTask` reads `"NOTHING"` even while frozen in `Provide_cover__Out` (§7) — do not rely on it.
- **Budget**: rate-limit to one solve per unit per ~5 s, with hysteresis. Do not move unless the new spot scores clearly better than the current one, e.g. +15.
- **Recalibration notes (December 2026)**:
  - *Value*: getting soldiers into cover on contact *before* heavy close fire starts reduces how often they are caught in the open where Arma's Layer 1/2 movement holds bite (C3).
  - *Risk & verification bar*: C1's probe showed advancing squads already spend ~60 % of their time stopped in native COMBAT bounding. Pulling moving soldiers out of formation before shots are fired risks stalling advances, so treat A4 as an explicit go/no-go after D1 is playtested and gate it on `bench_advance` + `bench_lull` A/B alongside static cover benches.

#### A5. Halt posture: `formationPosition`-anchored cover (the "no movement command" answer) — ★★★ · M · Med
- **Detect "halted"**: leader `unitReady` or leader speed below ~0.3 m/s for ≥ 3 s, or waypoint complete or waypointless, or the current waypoint is `HOLD`/`GUARD`/`SENTRY`. Also for player-led squads, as opt-in A10.
- **Behaviour**: each member solves Hold cover around **`formationPosition _unit`** (radius ~8 m, or the waypoint completion radius). It faces the threat bearing, or else `formationDirection` ± a slot-based sector offset, for cheap 360° security. It holds with the existing `bcombat_cover_handoff` machinery.
- **Release**: the leader starts moving (speed or `expectedDestination` change), a `CommandChanged` EH fires on the member (B6), or contact turns the posture into Evade/Fight.
- **Idle leaders** (found in A1's bench, December 2026): a group leader with no ordered move is never `in_formation`, so A8 releases it on arrival ("nothing to return to") and the engine may then walk it toward a visible enemy. A5's halt posture should hold the leader too, with its own position as the slot (see §2.4 rule 4).
- **Why `formationPosition`**: anchoring to the slot, not the soldier's current position, keeps the formation shape recognisable and makes the rejoin a ~1–8 m move instead of a re-plan.
- **Shared helper**: `bcombat_fnc_leash_area(unit, intent)` returns the allowed area for any reposition, derived from the §2.4 hierarchy. A2, A4, A5 and C3 all call it. It replaces the ad-hoc `_area` construction in `react_cover` (`:166-172`).

**Status: ✅ Done on branch `roadmap_a5` (December 2026), playtested by the maintainer and released in 1.22.** Plan, implementation notes and results below.

**A5: implementation plan (December 2026).**

- **Engine facts, confirmed by a temporary VR probe** (three-man squads in COMBAT, an unarmed enemy revealed at 150 m, sampled every 0.1 s):
  - A leader walking to a MOVE or HOLD waypoint reads `unitReady false`, command `MOVE`, plan `LEADER PLANNED`, through every stop-and-go pause (speed 0.1 m/s for up to 5 s). On arrival, waypointless, or past its last waypoint it reads `unitReady true` with no command. So `unitReady` says "has nowhere to go", where a speed sample would also call each pause a halt.
  - A leader given `doStop` reads `unitReady false`, command `STOP`; after `doFollow` itself, `unitReady true` again.
  - Halted members in COMBAT (waypointless or on a HOLD waypoint, YELLOW or GREEN) have no command and plan `FORMATION PLANNED`, so `bcombat_fnc_in_formation` is true, and `formationPosition` gives the slot: they stand 0–10 m from it. With the group RED the leader orders ATTACK within 12 s, and leader and members read command `ATTACK` (`formationPosition` then returns the soldier's own position, as under STOP in A8's probe).
  - A leader on a MOVE waypoint with a visible enemy inside 250 m stood still for 30 s: bCombat's own fire pause (C1) kept it at `forceSpeed 0`. That stall is C1's, not a halt.
- **Halted** (`bcombat_fnc_group_halt_state`, `lib/movement.sqf`): the group's leader is local, alive, on foot and not a player, stands still (below 0.5 m/s) and has nowhere to go: `unitReady`, or in any STOP (a mission `doStop` halts the squad too; the leader itself then cannot move, `can_reposition`), or bCombat holds or moves it (its own cover move or hold is not the squad moving off). This must hold for 3 s (`bcombat_halt_settle`), so a leader between two waypoints does not count. The group keeps `[since, epoch, waypoint]` (`bcombat_halt`, machine-local): whenever the leader stops being still or the current waypoint changes (index, count or position), the epoch goes up. Deviation from the proposal's "speed below 0.3 m/s for 3 s": the probe shows that is true in every pause of a walk. RED groups whose leader orders an engine ATTACK are not halted: the engine's attack owns them.
- **Who and when** (`bcombat_fnc_halt_try`, new `lib/halt.sqf`, on the maintenance tick right before initiative, COMBAT only as before): an AI soldier, not player-led (that is A10), with no task and no claim on its movement, standing still, not under fire in the last 2 s nor suppressed above 25 (evasive cover owns that), `can_move_to_cover`, `bcombat_cover_mode` "All units" for a member. A member must follow its formation: no order of its own (no ATTACK, doMove or STOP). The leader qualifies as the leader. It needs the nearest enemy it perceives (the tick's `findNearestEnemy`), seen or endangering it in the last 30 s, that it can place (`get_threat_anchor`), 15 m to its weapon's range away. One search per soldier per 12 s (`bcombat_halt_retry`), whatever its result.
- **Where** (`bcombat_fnc_leash_area [unit, "hold"]`): within 8 m of the member's slot (`formationPosition`), or 6 m of the leader's own position (§2.4 rule 4). The solver is A1's, with the new intent **"hold"**: the evade search, then the fight re-ranking (a spot it can fire from, with a clear lane, displaces the most protected one), so the A1 constants and the lane test apply. A soldier on hold fire or under a mission FIREWEAPON lock asks for "evade" instead, as a spot to fire from means nothing to it. The solver returns nothing when the soldier is already in cover against the threat. A HOLD/GUARD/SENTRY waypoint area still bounds the spot (`can_move_to_cover` on the spot found).
- **Move and hold**: `task_move_to_cover` at `bcombat_task_prio_initiative`, so every reaction preempts it (a Hold is not a reaction), with trigger "halt" and the group's epoch. The move itself is the evade move (same gait, TARGET/AUTOTARGET off during the run, `doWatch` the perceived threat on arrival). Arrival starts A8's hold: a member's anchor is its formation leader; the leader's anchor is itself, so it holds too and its hand-back is `doFollow` itself, which resumes its waypoint (A5's idle-leader note). Longer cap than A8's 30 s, since the squad is halted anyway.
- **Release** (`cover_exit_reason`, for a hold whose request carried a halt epoch; the hard releases come first, as for every hold):
  - **"squad moving"**: the group's epoch changed (the leader moved off, got an order, or the waypoint changed), at once, but not while suppression is above 25. The leader's own hold ends this way on a new waypoint.
  - **"combat over"**: the soldier's behaviour left COMBAT, after the minimum hold.
  - **"threat lost"**, as A8 but with 60 s of memory (`bcombat_halt_threat_memory`) instead of 10 s: behind full cover the soldier stops seeing the enemy, and with 10 s it would walk back to its open slot, see the enemy again and repeat.
  - A8's "leader moved off" and "covered" still apply; "order resumed" cannot (a held soldier always has an anchor).
  - A cover move from incoming fire during a halt hold replaces it with an ordinary A8 hold (its own trigger, no epoch, A8's cap), inheriting the anchor.
- **Not done**: facing a formation sector with no known threat (the proposal's "cheap 360° security"): it needs a `doWatch` per member with nothing to react to, and no evidence yet that halted members face one way; player-led squads (done later on the same branch as A10's first half, opt-in); coexistence probes of the native Formation FSM's cover states (A9). A soldier already in cover per the solver stays put, wherever the native FSM put it.
- **Guards**: no new command sites (the move, stop, hold and hand-back are `task_move_to_cover`'s and `task_rejoin`'s). Mission locks (`PATH`, `MOVE`, `COVER`, STOP, `forceSpeed 0`, garrison), waypoint areas, player orders and `CommandChanged` releases all apply through the existing predicates and hold machinery. Perceived knowledge only. Setting `bcombat_allow_halt_cover` (default on).

**A5: implementation notes (December 2026).** Two commits: `bcombat_fnc_leash_area` extracted from evasive cover with no change in behaviour (d8ce87e), then the halt posture. What was built differs from the plan here:

- **Threat**: only the nearest perceived enemy (`findNearestEnemy`, which the tick already has), not the engine's attack target first. Its knowledge may be up to **30 s** old (`bcombat_halt_threat_fresh`), not A8's 10 s: in `test_halt_cover` a member standing on its slot, often looking elsewhere, let its knowledge of a still enemy in plain view age past 10 s. The hold's 60 s memory stays above that, so a hold never ends as soon as it starts.
- **Members with no command count as following the formation** (`currentCommand == ""` or `in_formation`): idle members often read plan `DoNotPlan`, which `in_formation` rejects. With `DoNotPlan`, `formationPosition` returns the soldier's own position, so the leash is centred where the engine left it standing.
- **Travel bounds**: a member farther than its radius (8 m) from its slot is left alone (the engine's formation may be placing it; in the test fixture members in COMBAT stood 15–20 m off their slots). A halt move is 3–10 m (`bcombat_halt_min_travel`, `bcombat_halt_max_travel`): moves of about 2 m ended "move order dropped" short of the wall (*verify* the engine's completion threshold), and 15–22 m moves timed out. The search reaches 5 m past the travel cap, because objects are found by their centre and a long wall's lee can be inside the leash while its middle is not.
- **Hold cap**: 300 s for a member and 120 s for the leader (`bcombat_halt_hold_max`), not one 120 s cap. A member that reached the cap would only walk out to its slot and take the same cover again 12 s later. The leader keeps its squad halted while it holds, so its shorter cap backs up any halt end the halt state cannot see (*verify*: whether a waypoint's timeout runs while its leader holds under STOP).
- **Long walls** (`cover_eval_outdoor`, all callers): leeward spots on an elongated object 5 m or longer are now kept 1.5 m in from its ends (0.55 m before). A soldier walking in from beyond the end stops up to a metre short of its spot, which left it at the edge of the lee or in the open; in `test_halt_cover` the leader's move ended "move order dropped" in 2 of 10 runs. This is a change for every cover move, not only A5's (the A8 arrival-tolerance lead).
  - **Still open (found 12 December 2026, `faster_tests_benchmarks`).** The 1.5 m inset is not enough when the soldier sets off at a walk. Traces of the halted leader (`test_halt_cover_leader`): getting up from prone (`amovppne…_amovpknl…`, with `stance` already reading `CROUCH`), it walked to the spot (`amovpercmwlk…`, 1.4 m/s), and the engine completed its `doMove` 1.5–1.8 m short, at the wall's open end. `task_move_to_cover` then saw the command go from `MOVE` to none short of arrival (`_isArrived`: within 1.0 m, or 2.2 m with the 0.6 m ray covered), so it ended "move order dropped" and the leader stayed in the open. From a settled crouch the same leader went at a run (`amovpercmtac…`, 3 m/s), bCombat stopped it 1.0–1.3 m out, already in the lee, and it held (40 of 40 runs). Master's unsplit `test_halt_cover` showed the same failure in 1 of 10 runs; the split leader file showed it in 3–6 of 10 whenever it ran after `test_halt_cover`, because the leader had gone prone by then. *Verify* the engine's completion distance per gait. Candidate fixes for a behaviour change of its own: re-issue the move once when it completes short but within ~2.5 m and out of cover, or deepen the inset by the gait's overrun. The test fixture now starts the leader in a settled crouch, so the regression suite no longer exercises the walking approach; a benchmark or a dedicated case should, once the fix is chosen.
- **A leader with PATH disabled and a waypoint it has not reached never counts as halted** (it stays `unitReady false`); found while writing the waypoint-area test case.
- **Idle leaders, partly**: a halted leader standing in the open takes cover and holds there as its own anchor. A leader that reached cover by an evasive or fight move is still released on arrival ("nothing to return to"), as A1's bench found, and may then be walked toward a visible enemy by the engine. Holding it too would change every halted leader's evasive cover (and `bench_evasive_cover`, whose subjects lead their own groups), so it is left for a decision after the playtest.

- **Against `gameplay_modernisation_roadmap.md`** (*Preemptive cover at a halt*), which covers the same topic: they agree on the slot as the follower's anchor, the current post as an idle leader's, staying put when already sheltered, ending a follower's hold when the leader steps off, the mission's locks and waypoint bounds, and starting with AI-led groups. Two differences for the maintainer: it asks that successive choices never walk a leader's post across the map, and A5 re-centres the leader's 6 m leash wherever it stands (it moves again only when it is no longer in cover against the threat, 6–10 m at a time); and for player squads it asks for elective movement closer to the slot than for AI squads and time to regroup first, where A10's halt cover uses the same 8 m leash and relies on the 10 s settle.

**A5: results (December 2026).**

- `test_halt_cover` (new): halted detection and its epoch (leader walking off, new waypoint, HOLD waypoint reached); the guards (setting, cover mode, fire a second ago, PATH lock, unknown enemy, an enemy at 10 m, a member's own doMove, a HOLD area too small for the spot); a member takes cover behind a wall near its slot and holds past A8's cap with the leader as anchor and the halt epoch recorded; the hold stands while the squad is halted; "combat over"; "squad moving" with `doFollow` when the leader moves off; the leader takes cover within 6 m and holds as its own anchor, keeping the squad halted, until a new waypoint ("squad moving", then it walks on); the solver's "hold" intent picks the low wall it can fire from where "evade" picks the tall one, inside the leash; a halt hold keeps an 11 s old threat that an ordinary hold drops. 10/10 with `--repeat 10 -j 10`.
- Full suite `--hc -j auto` on the final tree: 28/28, zero RPT script errors, `test_hc_locality` passed. `self-test` passes.
- `bench_halt_cover` (new): a four-man LINE halted 4 m in front of two 8 m walls, a passive enemy in view 100 m north, nobody firing. `ab --base roadmap_a1 --head . --repeat 2` (8 trials per scenario and build; `--base master` gave the same picture over 12 trials):

  | Scenario | Metric | base | head |
  | --- | --- | --- | --- |
  | halt_hold_60s | exposedHold (members exposed, from 10 s) | 1.00 | 0.00 |
  | halt_hold_60s | exposedEnd (of 3) | 3.00 | 0.00 |
  | halt_hold_60s | coverMoves | 0.00 | 3.00 |
  | halt_hold_60s | startDist (m) | 0.00 | 6.16 |
  | halt_then_move | exposedHold | 1.00 | 0.00 |
  | halt_then_move | tFollow (s, all members off) | 6.34 (7/8) | 2.83 |
  | halt_then_move | endDistLeader (m, 20 s after the order) | 24.73 | 10.84 |

  Without A5 the members stand on their slots in the open for the whole minute: the native Formation FSM did not take them to cover here. With it each takes one move of about 6 m and holds behind a wall, and when the leader walks off the "squad moving" release and its `doFollow` get them going sooner and keep them closer than the engine's own COMBAT follow.
- The other cover benches against `roadmap_a1` (`--repeat 2`, plus an attribution run with halt cover off, and one logging every halt move: none happened in `bench_evasive_cover` or `bench_cover_intents`, so their differences come from the long-wall spots or noise). `bench_evasive_cover`'s scripted scenarios are unchanged except `moved` (0.4–0.5 m shorter, as the soldier now stops in cover short of a spot further in from the end). `bench_cover_hold`'s `tRejoin` grew 1–5 s (the walk back round the wall end is longer). `live_duel_40m` varies too much to call: `exposedFrac` was 0.17, 0.33 and 0.23 for `roadmap_a1` over three runs and 0.39, 0.19 and 0.46 for this branch. `choice_loose_pass` ended "none" in 0–3 of 8 trials for either build.
- Needs a playtest: whether halted squads look purposeful rather than restless (moves of 3–10 m, one search per soldier per 12 s), the leader stepping into cover when its squad halts, and how soon soldiers rejoin when the squad moves on. Filter the RPT for `L70` with debug level 70: halt moves log trigger "halt"; their holds end "squad moving", "combat over" or "threat lost".

#### A6. Smoke as a movement enabler — ★★ · S–M · High

**Partial through 1.25.** [Suppression](../addons/main/lib/suppression.sqf) can call `react_smoke` from `cover_dispatch` after selecting a move over 14 m without an engagement stance, or from `bullet_react` on an empty outcome. That empty result can also mean a skipped search. Neither path prices A7's measured exposure. The 1.23 roll and night fixes are complete. F1 improved release timing. A local screen and a follow-on move are unimplemented. See §5 before building either.

**Original proposal, partly superseded.**

- Move the smoke decision *after* the cover search (§2.2 decision table). Throw smoke when the chosen route has an exposed segment (A7) longer than ~8 m against a known bearing, or when no cover was found and the soldier is pinned in the open.
- Make it a **sequence**: throw → (≤ 1.5 s, or the `Explode`/bloom heuristic) → dash. It is a substate of the controller (B3), not two competing tasks.
- Fix the inverted morale roll. Pinned soldiers should be *more* likely to smoke.
- Replace `sunOrMoon != 0` with a light check (`getLighting`/`getLightingAt`, both present in 2.22) or drop the gate entirely, since smoke still blocks night-vision sight lines.

*Wave 1 sweep (merged to `master`, December 2026):* the roll is now `bcombat_fnc_smoke_chance`, 25 % plus 0.75 × suppression level (25 % calm, 100 % at level 100). Before, it was 100 % minus the level. The `sunOrMoon` gate is dropped, not replaced: smoke blocks night-vision sight lines too. A calm soldier now smokes far less often, so on a long exposed run it runs for the cover it found more often (`evasive_cover`'s "smoke" answer). `test_night` checks the order of the chances and that the night gate is gone. `bench_lull` now counts smoke grenades per soldier (`wSmoke`, `eSmoke`). Against `master` (16 trials per scenario per build), smoke use barely moved: 0.72 → 0.66, 0.75 → 0.72, 0.56 → 0.56 and 0.72 → 0.62 per soldier. Soldiers in a sustained exchange are suppressed by the time they reach for smoke, so the roll seldom decides. The other `bench_lull` metrics moved both ways by amounts typical of that live bench.
The proposed local screen placement was outside F1. The current throw still takes an enemy object and distance. See `bcombat_fnc_handle_smoke_grenade` and `bcombat_fnc_task_throw`.

#### A7. Route exposure & reachability — ★★ · M · Med

**Released in 1.25.** B4 supersedes the earlier 63 shortcut and separate Fight comparison described below. Every finalist keeps its cheap score. The best eligible cheap run gets first call on route samples. Up to four routes and four engagement checks are priced independently, including eligible held positions in the latter. The first measured route is re-ranked at its actual price. Cheap lane rejections spend no stance probes. Stop when the remaining upper bounds fall strictly below the best eligible score. Short or unmeasured routes get zero credit. A clear engagement stance adds 15 for low cover or 5 for full hard cover. Without one the protection score remains. No pathfinding or reachability claim.

**Route check.** The six-repeat comparison from `51210bc` to the scoring build (`6a2ba603`) kept mean exposed movement at 1.62 → 1.64 s on `screened_pass` and 4.65 → 4.81 s on `open_pass`. Against master the final build measured 4.72 → 1.80 s with the screen (`37ddeb98`, one set). The integrated input already had shelter sampling. See B4 for scoring and A12 for actual detours.

**Original proposal before route sampling.**

- **Problem**: a candidate on the leeward side of a 20 m wall may require running round the end in the open. Today only straight-line travel distance is scored.
- **Proposal (cheap first)**: sample 3–4 points along the straight segment and FIRE-ray each one toward the threat. Count "exposed metres" and penalise them in the score; they also feed A6.
- **Proposal (better, async)**: for the top 1–2 finalists, `calculatePath ["man", "AWARE", from, to]` → `PathCalculated` gives the real route. Reject it if the path is longer than ~1.8× the straight line, and score exposure along it. Commit to a provisional nearest-cover move immediately (Evade must not wait), then upgrade if the async result disagrees.
- **Notes**: `calculatePath` spawns an agent and is known to fire its EH twice and to return only the first segment for long paths. That is fine at ≤ 40 m. Guard with `isNil` for unscheduled attachment.
- **Hooks left by A12 part 2 (December 2026)**: today a run is priced only by straight-line travel, the extra cost past 14 m, the cost of ending closer to the threat, and an outdoor spot's +8 for a sheltered last metre; nothing samples the path. Two pieces make A7 a small addition:
  - `bcombat_fnc_cover_score` is a sum of named terms (`base`, `bonus`, `travel`, `exposure`, `direction`, `vertical`, `slot`); a hashmap passed as its last argument receives them, and `find_cover_pos` stores the winner's under its meta's `terms`, which the decision log and dev overlay show. A7 adds a `path` term.
  - `find_cover_pos` collects every evaluator's best in `_finalists` before the fight re-ranking. Checks too costly for every candidate run there on the top few only: the 3–4 FIRE rays per segment (about 16 × 4 rays per decision if run on every candidate), and later `calculatePath`. Today only fight/hold re-rank the finalists; A7 would make evade re-rank them too.
  - Why it is next: A12 part 2 widens an advancing soldier's search from 14 m toward the full 40 m, so longer runs are more common.
- **Crawl vs dash** lives in C4.
- **Note (December 2026, A2):** A2's branch tried a hard straight-line rule instead: refuse a long run that passes close to the threat. It was dropped (A2's notes). `cover_score`'s advance term (−2 per metre closer) already covers where a run ends. What it misses is the run that passes the enemy and ends no nearer. That is the cheap proposal above, as a score term. The maintainer's direction is to keep such choices in the score, and to compare cover of different quality against taking no action through the utility work (B4).

**Status at 1.25.** Straight-line sampling shipped. Reachability and actual path scoring remain open. See `test_cover_path`, `bench_route_exposure` and `bench_detour`.

**A7: plan (December 2026).** Audit against `master` (15b4984): the hooks above are as described, nothing sampled the path, and the evasive-cover smoke gate is still distance (> 14 m). Plan posted to the maintainer; two choices made on the recommended side while waiting: the straight line now and `calculatePath` only if a playtest shows runs round wall ends, and the smoke gate left to A6.

- **Trigger and scope.** Every `find_cover_pos` call with a threat anchor (incoming-fire reactions, requests, halt posture). No new commands, guards or state: the term changes which spot wins and the score the cover decision weighs against stay, continue and press.
- **The measure** (`bcombat_fnc_cover_path_term`). The straight run from the soldier to the spot, sampled every ~4 m (at most 6 samples) at 1.2 m above the floor (the soldier runs to cover standing, so a low wall does not shelter the run). Each sample is a `bcombat_fnc_is_hard_occluded` test toward the perceived threat (FIRE LOD plus terrain, bushes and men ignored) and stands for its share of the run. Runs under 3 m are not priced; the outdoor evaluator's sheltered-approach bonus covers the last metre.
- **The term.** *Deviation from the proposal*, which penalised exposed metres. Built first that way (1.5 points per open metre), it turned every run across open ground 2.5 times dearer than travel alone. That moved choices that have nothing to do with routes: in `test_cover_intents` (I4b) a 6 m run to low cover beat a 10 m run to a tall wall, and `test_cover_slot` (S2) and `test_phase2_cover_stance` changed their picks, all in open VR. It would also have undercut A12 part 2's advance calibration. So the term is relative to the travel term, which already prices every metre as if run in the open: a metre sheltered from the threat gives back `bcombat_cover_path_shelter` = 0.6 points (it costs 0.4 instead of 1). A run across open ground scores as before; a run behind a wall or a parked vehicle scores better.
- **Dropped: a cost for open metres near the threat.** A second part charged open metres nearer the threat than the soldier stood (up to 1.5 extra per metre), to catch the run that swings past the enemy. It ignored the advance drive, so it charged an attacker's forward run again after A12 part 2 had stopped charging it (the direction term's closer cost scales with 1 − drive), and in `bench_attack` attackers chose to press on more often (3.8 → 5.0 and 2.2 → 5.2 decisions per soldier, 3 repeats). A version measured against the nearer end of the run and scaled by 1 − drive was built but not benched: nothing measured showed the cost helping, so it was dropped on the agent's advice (12 December 2026). Where a run ends stays the direction term's. Bring it back, gated by drive, only if a playtest shows soldiers running past an enemy to reach cover.
- **Where it runs.** On `find_cover_pos`'s finalists only (each evaluator's best). Best bound first, where the bound is the score plus the give-back for a fully sheltered run; the search stops once no finalist left could beat the best priced so far, and prices at most `bcombat_cover_path_finalists` = 4 runs. Fight and hold price their finalists the same way before the engage check. The winner's meta carries `path` ([term, exposed metres]), its `terms` gain `path`, and its `score` includes it.
- **One utility.** The priced score is what the cover decision (`lib/utility.sqf`) weighs against staying, continuing and pressing on, so a sheltered run also makes taking cover more attractive than no move. The maintainer's direction (12 December 2026): every option on the table in one utility, no term hidden from it. *An interim build left the give-back out of that decision*, after early A/B runs of `live_duel_40m` showed fewer shots and more idle with it in; the 6-repeat runs below put those differences within noise.
- **Ceiling.** With an advance drive, a sheltered forward run can now net a few points above `bcombat_cover_score_ceiling` (at most the forward cap × 0.6 = 6). The ceiling stays at 63, so held cover is kept without a search. *Tried and reverted*: raising it to 69 made a crouched soldier behind cover (his stay scores as low cover, 65) search on every pass; a throttled search returns before the stay's ducking posture is applied, so he stopped ducking. In `bench_cover_intents`' `choice_loose_pass` he fired twice as much but was exposed 100 % of the time (81 % on `master`). Raising the ceiling needs that early return to keep the held cover first.

**Implemented** (branch `route_exposure`):
- `lib/cover.sqf`: `bcombat_fnc_cover_path_term` and its constants; the pricing stage and the priced fight re-ranking in `bcombat_fnc_find_cover_pos`.
- `test_cover_path` (R1–R5): a sheltered run earns the give-back, an open run earns nothing whether it runs across or straight at the threat, short runs are not priced, the solver switches from the nearer open-route wall to the sheltered-route wall (and back with the give-back at 0), also under the fight intent, the winner's score is the sum of its terms, and the cost of one fully exposed six-sample run is logged (0.15–0.16 ms in empty VR on the test server).
- `bench_route_exposure`: a soldier in the open, a scripted shooter 30 m north, wall A south-west (about 11 m, open run) and wall B east (about 14 m), with a parked tank sheltering the run to B in the "screened" scenarios; "open_pass" drops the tank as a control.

**Results** (A/B against `master`, final build, 6 repeats; A/A is `master` against itself on the same scenarios at 6 repeats):

| Scenario | Metric | master | branch | A/A Δ |
| --- | --- | --- | --- | --- |
| screened_pass | ended at B (sheltered run) | 0.00 | 0.86 | |
| screened_pass | seconds exposed while moving | 4.69 | 1.61 | |
| screened_pass | first protected (s) | 7.56 | 5.26 | |
| screened_sustained | ended at B | 0.00 | 0.89 | |
| screened_sustained | seconds exposed while moving | 4.80 | 1.52 | |
| open_pass (control) | ended at A | 1.00 | 1.00 | |
| open_pass (control) | seconds exposed while moving | 4.62 | 4.64 | |
| live_duel_40m | rounds fired by the soldier | 20.04 | 17.62 | +1.08 |
| live_duel_40m | idle s | 10.44 | 11.84 | +0.25 |
| choice_loose_pass | rounds fired by the soldier | 10.58 | 13.33 | −0.12 |
| choice_loose_pass | idle s | 5.05 | 4.18 | +0.69 |
| live_choice_100m | idle s | 18.85 | 15.78 | −3.75 |
| attack_red | press-on decisions per soldier | 5.65 | 4.42 | +0.28 |
| attack_red | cover decisions per soldier | 0.54 | 0.67 | +0.07 |
| attack_red | metres advanced | 18.70 | 28.12 | +6.98 |
| attack_red_damage | press-on decisions per soldier | 5.22 | 3.60 | −0.45 |
| attack_red_damage | soldiers alive (west / east) | 5.42 / 3.50 | 5.42 / 3.75 | −0.08 / +0.08 |

The branch trials that did not end at B stopped about 10 m out, behind the tank, which looks like the known short-arrival defect (A5's notes). A few ended at B but exposed (`endExposed` 0.17 and 0.28): B's spot is 1.5 m in from its end, and a soldier who stops short of it is past the wall's corner from the shooter. Attackers press on a little less and take cover a little more, the utility's answer to cover reached under shelter; advance distance and losses are within noise. Live duel and loose-pass differences sit inside the spread these live scenes show between runs (`master` alone ranged from 9.5 to 23.8 rounds in `live_duel_40m` over the session). `bench_advance` (final build, 6 repeats): metres advanced per soldier −0.05, −4.3, +8.1 and −1.2 in its four scenarios (A/A −3.6, +5.4, −0.6, −7.6), idle, exposure and losses unchanged. Only `advance_full` moved past its A/A spread, toward more advance; it did so in two builds, so it may be real (a sheltered forward run is cheaper).

Full suite (`--hc -j auto`) on the final build: 49 of 49 with no script errors. One earlier run failed `test_t9_suppression` V06 (return fire with cover disabled, so the cover solver is not involved); it passed 10 of 10 alone.

**Open, for the next agent:**
- `calculatePath` routes and reachability (the "better, async" proposal). The straight line misjudges a run that must go round an obstacle: a spot behind a wall the soldier stands in front of is priced as if he ran through the wall. Build it only if a playtest shows soldiers running round wall ends.
- Smoke on exposed runs (A6): the measure is in the winner's meta (`path`, exposed metres) for A6 to replace the 14 m distance gate.
- Cost on real maps: the rays were timed in empty VR. H5 should time `find_cover_pos` in a town.

#### A8. Cover hold & exit: threat-driven, covered rejoin — ★★★ · M · High
- Replace the 3–6 s / 12 s timers with **exit conditions**: no incoming fire for ~4–6 s **and** suppression below a threshold **and** (threat lost, **or** a squadmate is actively engaging the threat, **or** the leash is being violated as the leader moves away).
- **Covered rejoin**: if the rejoin route crosses exposure against a live threat, wait briefly (≤ 4 s) for a "buddy covering" signal: a groupmate in `task_fire` or `suppress` on that threat. Optionally *request* covering fire (E3). This gives emergent fire-and-movement from individual decisions only.
- **Rejoin target**: `formationPosition` (direct short move, C3) instead of `doFollow` re-planning from scratch, when the slot is within ~10 m.

**Status: ✅ Done, playtested by the maintainer and merged to master (December 2026).** Plan, implementation notes and results below.

**A8: implementation plan (December 2026).**

- **Trigger.** Unchanged: a cover move that arrives and has something to return to (an anchor or a prior move) starts a hold on the owner record (B3a). A8 changes only when the hold ends. The decision stays in `bcombat_fnc_task_rejoin`, evaluated on the maintenance tick (`bcombat_features_clock`, 3 s by default), so every exit is still one unscheduled decision against the `CommandChanged` release.
- **What the hold records.** On arrival `cover_hold_begin` also stores the soldier's quiet window, the threat the move fled (or the nearest perceived enemy), and the anchor's distance at arrival. The hold array grows from `[anchor, destination, priorMove, holdUntil, maxHold]` to `[…, quiet, threat, anchorDist0, coverWaitUntil]`; callers that pass only the first five get defaults.
- **The decision.** The hard releases keep their order and meaning: move ended, out of scope, STOP replaced, max hold, player-led, nothing to return to, anchor too far (the cohesion leash, `bcombat_tightened_formation_max_distance min 25`), not eligible, cannot reposition, order replaced. The timer release ("expired": 3–6 s, extended to 12 s while suppression > 25) is replaced by a threat-driven one (`bcombat_fnc_cover_exit_reason`). Nothing lets the soldier go before its minimum hold (`holdUntil` = arrival + quiet window) or while its suppression is above 25, as before. The quiet window is the time without incoming fire the soldier wants, `time − bcombat_suppression_time ≥ quiet`, with quiet = 4 + 2 · (1 − boldness) s (E6's disposition: 4 s for the boldest, 6 s for the most cautious). Then one reason to go, which names the release in the decision log:
    - **"threat lost"**, after the quiet window: neither the recorded threat nor the nearest enemy the soldier perceives (`findNearestEnemy`, for an enemy that showed up during the hold) is alive, hostile (a captive is not) and fresh: seen by the soldier, or endangering it, within the last 10 s (`targetKnowledge`);
    - **"order resumed"**, after the quiet window: the soldier has no anchor but a prior move (a leader on an ordered move, or a member given its own `doMove`). Its order is its leash (orders before initiative), so it goes on once the fire has paused, whatever it still sees. *Added during implementation*: without it a leader on a mission `doMove` that saw a silent enemy waited out its cap, which works against B3a's resumed order (C5).
    - **"leader moved off"**: the anchor is at least 5 m farther away than at arrival after the quiet window, or 10 m while fire still comes in, so a squad that advances under fire does not leave the soldier to the 25 m leash. *Deviation from the first draft*, which also asked for the anchor to move faster than 1 m/s: a leader advancing in COMBAT stops and goes, so a speed sample at the tick missed it, and the soldier's slot has moved either way. *Changed in review*: the first build asked for the quiet window here too, so under steady fire only the leash brought the soldier back.
    - **"covered"**: the leader moved off, and a groupmate within 100 m fired in the last 3 s and knows about the threat (`knowsAbout ≥ 1`), so the soldier goes at once, without the covered-rejoin wait. `bcombat_fire_time` is set on the shooter's machine, which is the group's machine in practice. *Deviation from the first draft*, where a squadmate engaging the threat was a reason on its own: with the leader in place the soldier's slot is the open ground it fled, so covering fire only traded its cover for exposure while the threat was still known (found in review).
- **Max hold.** 30 s for a soldier with an anchor, 15 s for one returning to a prior move (a leader's STOP halts the whole squad). Under fire that does not stop, the soldier now stays until the cap, the leash or a leader 10 m off, instead of running back after 12 s.
- **Covered rejoin.** Only for "leader moved off", the one reason that leaves while the threat is still known: if the straight line to the anchor is in view of the perceived threat position (`get_threat_anchor`; midpoint or end visible at standing eye height), or the soldier cannot place the threat at all, the hold waits up to 4 s for a groupmate's covering fire (logged once as retained, "waiting for cover"), then goes. Covering fire during the wait ends it as "covered"; any other answer of the decision clears the wait. With the default clock the wait lasts one or two ticks. Requesting covering fire is E3, not done here.
- **Commands and hand-back.** Unchanged: the same `doFollow anchor` / `doMove prior move` after the release, issued after the claim is released.
- **Rejoin target.** Decided by a probe before it is built (does `doMove formationPosition` reach the slot faster than `doFollow`, and does the soldier return to formation by itself afterwards?). **Not built; the hand-back stays `doFollow`.** The probe (December 2026, temporary VR test, 3 trials per arm, no enemy present):
  - `formationPosition` does not track the slot while the soldier is in `STOP`: it returns the soldier's own position (0.00 m in all 27 samples), even while the leader walked 6 m and more. Straight after a `doFollow` it returns the real slot. So `doMove (formationPosition _unit)` from a hold is a move to where the soldier stands: it completes in about 1 s and the soldier then falls back into formation by itself, a `doFollow` with a delay.
  - A subordinate whose `doMove` completes goes back to formation on its own (`""`, `FORMATION PLANNED`).
  - A `doMove` to the true slot (the offset from before the `STOP`, rotated by `formationDirection`) reached it about 2 s sooner than `doFollow` with the leader standing still (3.7–4.8 s against 4.8–6.6 s, one `doFollow` never within 2 m in COMBAT), because the formation move waits 2–3 s before it starts. With the leader walking the point is stale and neither was clearly better.
  - Deciding: the gain is 2 s, only with a stationary leader, and needs a computed slot; *verify* with an enemy present before building it (C3).
- **Guards.** No new command sites. Mission locks, player orders, `CommandChanged` release and scope release are untouched and keep precedence, since they are hard releases checked first.
- **Tests.** VR tests for each release reason (threat lost, covered, leader moved off, order resumed), for staying while fire continues, for the max hold, and for the covered-rejoin wait; the existing tests that expected "expired" now expect "threat lost". Benchmark: a new `bench_cover_hold` (a two-man squad at a wall; sustained fire for 20 s, a single pass, and a leader who moves off) compared with `master` by `ab`.
- **Implemented** (December 2026), as planned except where marked *deviation* or *added* above, plus:
  - `bcombat_fnc_cover_exit_reason`, `bcombat_fnc_cover_is_covered`, `bcombat_fnc_cover_rejoin_exposed` and `bcombat_fnc_cover_quiet_window` (`lib/task.sqf`); `cover_hold_begin` records the new fields and `cover_hold_wait` the covered rejoin's deadline (`lib/owner.sqf`). The constants (`bcombat_cover_hold_max_anchor`, `…_max_prior`, `bcombat_cover_threat_lost_age`, `bcombat_cover_covering_range`/`_window`, `bcombat_cover_wait_for_cover`) are plain globals at the top of `task.sqf`, not CBA settings.
  - A captive counts as no threat, and an enemy that turned up during the hold counts as one (`findNearestEnemy`), so "threat lost" means the soldier perceives no fresh hostile at all.
  - `cover_hold_begin` runs unscheduled, refuses a soldier whose `"move"` claim is already gone (a new order or a scope release between the arrival and the call), and returns whether it recorded the hold; the arrival logs "holding" only then.
  - No new command sites: the release still happens only in `task_rejoin`, with the same hand-backs.
- **Review** (a second agent read the branch before the docs were final). Fixed: the leader-moved-off reason waited for a quiet window (above); covering fire ended a hold with the leader in place (above); `cover_hold_begin` could re-create a hold that a new order had just released; the covered rejoin's deadline survived a hold that went back to waiting for quiet, so a later wait could end at once; a threat the soldier could not place counted as a hidden way back; the decision tests H1–H3 would have passed with the gate under test removed; the live test could reach the cap first on a loaded host. Kept: the decision asks `alive` of the threat, which is ground truth, but only ever makes "threat lost" come up to 10 s sooner than the soldier's own knowledge would (commented in `exit_reason`).
- **Tests.** New `test_cover_hold` (H1–H12): fire inside the quiet window, suppression and the minimum hold each keep a hold that would otherwise resume its order; a fresh threat, a fresh other enemy, and covering fire with the leader in place keep the hold; no enemy ("threat lost"), the cap under fire, a leader who moved off with and without an exposed way back (the wait, covering fire ending it as "covered", 5 s old fire not counting), the exposure check against a tall wall, an ordered move ("order resumed", not while fire lasts), and a live hold through 15 s of close passes that ends as "threat lost" once the enemy is gone. 10/10 at `--repeat 10`. Updated: `test_task_invariants` Lead2a/2b/2e/2f, `test_ownership` O4/O5/O8 (releases are "threat lost" with no enemy; O8 shortens the cap because its enemy stays in view, and accepts "leader moved off" or "covered" when the leader advances). Full suite with `--hc -j auto`: 25/25, no RPT errors, `test_hc_locality` passed.
- **Benchmark.** New `bench_cover_hold` (two-man squad in LINE, the subordinate's slot in the open in front of an 8 m wall, scripted passes; a helper agent built it and ran an A/A on `master`). `ab --base master --head . --repeat 3` on the reviewed build, 12 trials per cell:

  | Scenario | Metric | master | A8 |
  | --- | --- | --- | --- |
  | sustained fire, 20 s | released under fire | 1.00 | **0.00** |
  | | cover moves | 1.33 | **1.00** |
  | | exposed during fire | 0.35 | 0.29 |
  | | exposed after the fire | 0.77 | 0.40 |
  | | release after the last pass | −2.8 s ("max hold reached" ×8, "expired" ×4) | +6.6 s ("threat lost" ×12) |
  | | back at the slot after the last pass | 2.6 s | 15.3 s (10/12) |
  | single pass | release after the pass | 12.4 s | 12.5 s |
  | leader moves off at 6 s | release after the pass | 12.3 s | 12.9 s |
  | | within 10 m of the leader at 30 s | 0.42 | 0.58 |

  On `master` every soldier left cover while the fire went on (3–5 s before it stopped, over this run and the one before the review) and a third to a half took cover a second time; under A8 none did. After a single pass the timing barely changes. The leader-moves scenario releases as "threat lost" in every trial, because the threat ages out (10 s) before the leader is far enough off; "leader moved off" and "covered" are covered by `test_cover_hold` H9 only. Its "within 10 m at 30 s" is noise: 0.58 / 0.42 in the run before the review, 0.42 / 0.58 here, 0.50 / 0.50 in an A/A on `master`. `bench_evasive_cover` (`--repeat 3`, before and after the review): every scripted scenario identical within the A/A spread, and both ordered-move scenarios still reach the order (1.00). `live_duel_40m` moved 2.8 → 4.0 m and ended exposed 0.25 → 0.42 after the review (within its usual noise before it); its lone subject has nothing to return to, so it never holds and A8 cannot reach it.
  - *Caveat*: scripted passes do not refresh the engine's `lastEndangered`, so in the bench the threat ages from the last sighting. Real fire refreshes it, so after a real firefight "threat lost" comes up to 10 s after the last shot instead.
- **Seen along the way, not addressed** (leads):
  - A holding soldier can stop at the edge of the cover's shadow: the arrival test accepts 2.2 m from the target when bCombat's 0.6 m ray is covered, which can leave the body exposed to a standing-height check (the bench helper found this at a wall's end and moved its fixture).
  - A subordinate's 8 m cover move with a known enemy in view often ran past the 10 s travel budget in `test_cover_hold`'s first live fixture ("timed out"), as in the earlier `test_combat_stress` reading under B3a step 1. The test now uses a 3 m move.
- **Needs a playtest**: whether 4–6 s of quiet plus "threat lost" after 10 s feels steady or sluggish in a real firefight, whether 10 m is the right gap to follow an advancing leader under fire, and how often a soldier waits for, or gets, covering fire with an AI squad.

#### A9. Native Formation FSM: coexist, observe, optionally tune — ★★ · M · Low–Med (*experimental*)
- **Coexist/observe**: probe `formationTask _unit` (command present in 2.22, return values *verify*) to detect native cover states, and leave units the native FSM is already handling alone. Document the interaction in code.
- **Tune (optional addon)**: `CfgFSMs >> Formation` is a native class-based FSM in config. A separate optional PBO (`bcombat_formation`) could:
  - give leaders a small cover search (`Leader`/`Search_path__No` uses `searchPath {0, 0}`),
  - widen member search (`searchPath {10, 5}` → e.g. `{15, 8}`; parameter semantics *verify by experiment*),
  - bias `Hide_or_Out_` (`thresholds {1, 0.2, 1.2}`) toward hiding.
- **Constraints**: config is static, so it cannot be toggled by CBA settings. Ship it as an opt-in PBO. A scripted replacement FSM is **not** an option: native condition/action functions such as `coverReached` and `formationProvideCover` are not callable from scripted FSMs.
- **Why bother**: this is the cheapest possible way to get "hug cover more in combat", and it is fully engine-native and network-free.

#### A10. Player-led squads: halt cover & order-aware initiative — ★★ · S–M · High
- Opt-in setting (e.g. `bcombat_player_squad_halt_cover`): when the player halts in COMBAT/AWARE without issuing `STOP`, subordinates take A5 Hold positions around their slots and snap back on the player's next move. This is very visible in singleplayer, where "my squad stands in the open around me" is a top complaint.
- Revisit the deferred **Engage-at-Will** item with CommandChanged-based order detection (B6), which makes respecting the player's order safer.

**Status: ✅ Halt cover (the first bullet) done on branch `roadmap_a5`, folded into A5 (December 2026), default off, playtested and released in 1.22. ✅ Auto-targeting released in 1.24 (`131beff`, from `combat_mode_consolidation`); deeper order-aware Engage-at-Will movement refinements wait on B6.**

**A10 player-led auto-targeting (`combat_mode_consolidation`, December 2026):**
- Previously, `task_fire_engage` blocked `doTarget` for player-led squads (`!(isPlayer (leader _unit))`), while `bcombat_fnc_suppress` omitted that check—causing autonomous `RED` (*Engage at Will*) target assignment to happen only accidentally during suppression.
- Added unified `bcombat_fnc_can_auto_target` (`lib/predicates.sqf`) gated by `bcombat_allow_player_group_targeting` (default **on**, opt-out) and used by both `task_fire_engage` (using per-unit `unitCombatMode _unit == "RED"` for the `RED` range) and `bcombat_fnc_suppress`.
- Guards: never overwrites an alive `assignedTarget` (preserving explicit player `~2 Target` orders) and requires `can_reposition` (respecting player `STOP` / locks). In `YELLOW`, soldiers keep formation; in `RED` (*Engage at Will*), auto-targeting lets them break formation and `ATTACK` autonomously without manual `~2` micromanagement. Renamed `bcombat_player_squad_halt_cover` → `bcombat_allow_player_group_halt_cover`. Covered by `test_settings_init` and `test_mission_compat` §8.

**A10 halt cover: implementation notes (December 2026).** One commit on top of A5; it reuses A5's whole machinery (the search, the "hold" leash around the slot, the move, the hold and its releases) and changes only who may take it and when the squad counts as halted.

- **Setting** `bcombat_player_squad_halt_cover` ("Halt Cover for Player Squads", default **off**). It also needs `bcombat_allow_halt_cover` and `bcombat_allow_player_group_cover` (player-led cover's own switch, which `can_move_to_cover` checks). With it off a player's group never counts as halted, so A5's AI-led behaviour is unchanged.
- **Halted** (`bcombat_fnc_group_halt_state`, a player branch): the player is alive, local and on foot, and it is "still" from the moment it stands (below 0.5 m/s) until it has walked **3 m** from where it stood (`bcombat_halt_player_break`); the squad counts as halted after **10 s** of that (`bcombat_halt_player_settle`), not the AI leader's 3 s. A player stands still for many reasons (aiming, the map, talking) and shifts about while it waits, so the AI leader's rule (`unitReady`, 3 s, broken at 0.5 m/s) would scatter the squad into cover and back. The record keeps where the player stood. Getting into a vehicle, a waypoint change, or turning the setting off breaks the halt as well.
- **Who**: AI members only; the player is never moved (`is_ai_unit`, plus an explicit leader check, since tests stand an AI in for the player). The player's orders lead: a member with an order of its own keeps it (A5's rule: no command or following the formation), and `can_move_to_cover`'s player-led rules apply (not stopped, no Move to a post, no busy order). A new order ends a hold through the `CommandChanged` release, as for every hold.
- **Release**: A5's, anchored to the player: "squad moving" once the player has walked 3 m off or the setting is turned off, "combat over", "threat lost" (60 s), the member's 300 s cap, and A8's "leader moved off" and the player-led hard releases. The hand-back is `doFollow` the player.
- **Deviations from the item**: COMBAT only, not COMBAT/AWARE: the halt posture runs in the maintenance tick's COMBAT branch, and a soldier in AWARE rarely has a placed threat to take cover from. No crouch or prone condition on the player: the settle time and the 3 m break already separate a halt from a pause, and a stance rule would surprise players who stand.
- **Known limit, from the existing player-led rule**: a member that a `doFollow` ("return to formation") left next to its slot can read plan `DoNotPlan` with no destination, which `can_move_to_cover` takes for a post the player sent it to; it is left alone until it next walks. Found in `test_halt_player_squad`; *verify* how often a real player's "return to formation" does this.

**A10 halt cover: results (December 2026).**

- `test_halt_player_squad` (new), with an AI standing in for the player through `bcombat_fnc_is_player_led`, as `test_phase2_cover_stance` does: with the setting off a player's squad is never halted; with it on, not halted 5 s after the player stood and halted after 10 s; the player is never moved; the setting off, player-led cover off, or the player's STOP keep a member in place; a member takes cover near its slot and holds anchored to the player; the player shifting 2 m keeps the halt and the hold; walking 5 m off ends it ("squad moving", `doFollow` the player); after the player stands again the member takes cover again, and turning the setting off ends that hold. 10/10 with `--repeat 10 -j 10`.
- No benchmark: the harness has no real player, and with the setting off (the default) nothing changes.
- Needs a playtest in singleplayer and hosted MP, leading a squad with the setting on: whether 10 s and 3 m feel right (soldiers should not peel off while you aim or read the map, nor stay put once you walk on), how they behave around your orders (STOP, Move, return to formation, Engage at will), and whether the halt still triggers after you press "return to formation" (the `DoNotPlan` limit above).

#### A11. Cover search budget, caching & "duck now, solve next frame" — ★★ · M · High
**Partial through 1.25.** B4 bounds expensive checks, skips collection for a certain held winner and reuses verified Stay or Continue decisions for up to a second. `test_cover_decide` and the sheltered burst fixtures in `bench_evasive_cover` cover this work. The snapshot still precedes reuse. Measure H5 first. If repeated discovery dominates, consider sharing static geometry only. Orders, posture, threat evidence, live blockers, reservations and scores belong to the deciding soldier.

**Original proposals.**

- **Perceived reaction**: on an Evade trigger, apply the instant posture (crouch or prone if exposed, already partly done) in the same frame, then run the solver in the next frame or the controller tick (B3). This avoids frame spikes in the `Suppressed` EH during heavy firefights.
- **Caching**: cache the evaluated candidates per group and per spatial cell (e.g. 10 m cells) and threat-bearing bucket (45°) for ~5–10 s. Squadmates in the same cell reuse geometry work, and reservations (T5) keep them on distinct spots.
- **Extra candidate source**: the engine's `findCover` (present in 2.22) uses the engine's own precomputed cover data. Feed its result in as one more candidate, validated by bCombat's occlusion checks. It is cheap to try and the result is measurable.
- `insideBuilding` (present in 2.22) is a cheaper "am I indoors" signal than the bounding-box test in `unit_in_cover` (`cover.sqf:27-35`).

#### A12. Cover during engine `ATTACK` (attack-vector weighting & utility trade-off) — ★★★ · M–L · Med

**Branch implementation.** Observe an active attack after the cover point has matched and the issue is at least 2 s old. A sustained return to a distinct prior attack point within 2.5 m requires 1 s and 5 m lost from closest approach. For a changed or unknown prior objective, require a valid plan over 5 m from the spot for 2 s and 5 m of additional displacement during that divergence, including at least 2.5 m of progress toward the latest reported goal. Compare both positions against that same goal even if it moved. Both require 1 s without recovery, measured in cumulative 0.4 m steps. A missing current plan or a bend alone cannot qualify. An intermediate point ahead of the soldier can still look like a new objective. Watch long building approaches in play.

The same sample defers reissue while the soldier moves away. A persistent mismatch over 5 m can prompt a stationary retry after 1 s of observation following the 2 s issue grace. A classifier recommendation to wait always vetoes a stall retry. Replaying the changed-objective rule on saved traces from `e59731d0`, `824d9e0b`, `7ae26e93`, `cc9ca52d` and `37ddeb98` flagged none of 143 successful legs, including 53 with a 5 m bend. This checks sampled destinations and distances only. It cannot reproduce how the engine would respond to different commands.

The first review build (`29bc979d`) exposed a new wall case. The plan pointed to a corner the soldier had already passed. Distance from cover rose from 8.6 to 13.7 m and the earlier fallback called this a takeover. The final direction check rejects that trace in `test_attack_cover`. The 2.5 m minimum is a conservative half of the displacement threshold and may miss lateral replans.

**First review detour check.** Six repeats against master (`5e42d1a2`) produced 5/6 wall arrivals and 4/6 building arrivals under attack on the branch, versus 4/6 and 3/6 on master. All 12 branch legs crossed the 5 m threshold. The three failures were timeouts. No detour was classified as a takeover. In heavy attack the mean lost moves per soldier were 0.21 → 0.20 and progress was 14.42 → 15.25 m. Same-build variation in `aeb592e5` was larger. These are checks for obvious harm, not evidence of improved pace.

**Second review.** `859f10b` separates the two retry paths in `bcombat_fnc_cover_reissue_due`. The deterministic test covers both timers and the observation veto. Live repetitions still timed out 3/10 times. In the four-repeat comparison `88f741de` against `7344164`, the three missed detours on the branch were timeouts. See the [second review handoff](cover_decision_implementation_plan.md) for counts and pilot results.

For a confirmed drag only, release the reservation and let a hit or incoming leg schedule one local check after cleanup. A new reaction, order, task, invalid owner or stale fix cancels it. The check waits 2.1 s and expires at 4 s, consumes its own token and calls the shared adapter with fresh inputs. It discards the stopped point as a possible heading. No artificial second hit, smoke or retry chain. The shared perceived-contact helper from §3 was brought forward for this check. `test_attack_cover` covers the classifier with synthetic sequences, cleanup with a forced result and a real delayed callback with controlled knowledge and command reads. `test_hc_locality` checks token disposal. Verify player Engage and town fights manually.

**Movement checks.** Four repeats from `8898173` to `e159bbf` (`7ae26e93`) increased normal attack wall arrivals from 0/4 to 3/4, two after a 5 m detour. House arrivals went from 0/4 to 1/4, with no completed 5 m house detour in that arm. The observation arm below demonstrates the risk. Same-ref `824d9e0b` had 0 → 1 wall and 1 → 0 house arrivals. Heavy-attack lost time rose from 3.20 to 3.60 s and drag time from 0.01 to 1.02 s, against same-ref 3.33 → 4.22 and 0.16 → 0.80 s. The classifier can wait longer. Reliable building entry remains unproven.

Repeated live preemption exposed a separate startup problem. An accepted stationary `moveTo` reissued before the engine started moving could keep running after cleanup. `cc1ace2` allows 9.5 s before repeating an accepted leg with no initial progress. The 9.5 s startup delay now applies only to a stationary stall after a match, while the soldier has made less than 1.5 m of progress and is less than 1.5 m farther from the spot than at the start. The classifier can recommend a replacement retry independently of that delay. The 2 s replacement guard, subsequent stall checks and hard deadline remain. `test_attack_cover` passed 10/10 (729ca643), including preemption during observed movement. Four repeats against `fcb0182` (`cc9ca52d`) gave 1 → 3 wall and 1 → 0 house arrivals. Heavy-attack `wLostSec` went 2.25 → 3.16, `wDragSec` 1.07 → 1.00. Recheck late starts in towns.

**Released in 1.25** — Distinguish a detour from lost movement, then reconsider once. See [implementation plan §2](cover_decision_implementation_plan.md) for guards, ownership, fixtures and verification.

**Verified in VR, 12 December.** `bench_detour` pairs a flat control, an offset wall and a cargo house with an actual `buildingPos`, with and without an underlying attack. Only the observation arm suppresses the early give-up. The integrated input `51210bc` against itself (`.hemttout/test/ab/e59731d0/report.md`, two repeats on each side) gave these attack results.

| Route | Started with give-up disabled | Reached after crossing +5 m | Started with normal give-up | Normal arrivals |
| --- | ---: | ---: | ---: | ---: |
| Open | 4 | 0 | 4 | 1 |
| Wall | 4 | 3 | 4 | 1 |
| House | 4 | 3 | 3 | 1 |

`BCB_LEG` showed the spot remained the plan during the bend, including a wall run that went from 6.3 m to 17.4 m away and arrived at 14.6 s. The ordinary wall control also ran beyond its shorter deadline. Open attack completions varied substantially too, so the table is descriptive only. Placing geometry alone does not guarantee arrival or even a live attack. In `b43f70e6` (same input, five repeats per side of `attack_red_heavy`) 19 of 33 traced moveTo legs showed a change after a match, four back within 2.5 m of the last observed attack point. That sample supports checking for a distinct previous objective. It cannot establish that every changed destination is a takeover. Trace fields include the prior point, position, selected spot, expected destination and mode, elapsed time, motion, completion flags, reissues, ending and the next observed decision if any. A new incoming event can also explain a new decision.

- **Problem (confirmed in code):** Soldiers running engine `ATTACK` (common in `RED` squads, e.g. Antistasi garrisons flipping `WHITE` → `RED` under fire) rush into open ground and take cover far less reliably than formation soldiers:
  1. `bcombat_fnc_owner_move_intact` (`lib/owner.sqf:277-285`) and `task_move_to_cover` (`lib/task.sqf:1563`) treat `ATTACK`/`ATTACKFIRE`/`ATTACK AND FIRE` with `expectedDestination > 2 m` from the cover spot as an external `"order replaced"`, aborting the `doMove` cover run immediately while leaving the 10 s `bcombat_move_to_cover_checktime` cooldown (`lib/suppression.sqf:321`) intact. Direct hops already had to exempt `ATTACK*` (`lib/hop.sqf:817`), but standard `doMove` cover moves still abort on it.
  2. `bcombat_fnc_halt_try` (`lib/halt.sqf:65-71`) and `bcombat_fnc_initiative_can_step` (`lib/initiative.sqf:94`) skip `ATTACK` units.
  3. `bcombat_fnc_evasive_cover` (`lib/suppression.sqf:284`) caps moving runners (`velocity >= 1.5 m/s`) to a `14 m` search radius instead of `40 m` / `25 m`.
  4. Cover selection is still a two-stage cascade (pass fixed gates → move unconditionally to the best spot found) rather than weighing competing options against continuing the attack.
- **Proposal (two parts):**
  1. **Mechanical `ATTACK` coexistence (prerequisite):** Stop treating engine `ATTACK*` as an external `"order replaced"` in `task_move_to_cover` / `owner_move_intact` and clear the 10 s cooldown if an `ATTACK` move still aborts. *Verify* via VR probe whether `doMove` holds against Arma's `ATTACK` planner while `TARGET`/`AUTOTARGET` are temporarily disabled (as evade moves already do), or whether re-issuing `doMove` / routing short legs through direct hops (C3) is needed so an `ATTACK` soldier reaches cover cleanly before resuming its assault.
  2. **Attack-vector weighting & stay-vs-cover utility trade-off (after D1; B4's first concrete slice):** Score candidate options side-by-side — *continue advancing / fight from here*, *step to Fight cover along/ahead of the attack vector*, *break off to nearest hard Evade cover* (even lateral or rear), or *smoke* — using deterministic utility curves + hysteresis + per-unit temperament (D6/`courage`) rather than per-bullet dice rolls:
     - **Direction weighting:** Read the soldier's attack heading (`expectedDestination` or `assignedTarget` / `getHideFrom`). Give a bonus to cover spots **forward along the attack axis** and penalise backtracking.
     - **Alertness vs Suppression (D1):** With low suppression and high alertness, good forward Fight cover wins (organic bounding fire-and-movement), while weak/rear-only cover loses to *continue advancing / shoot*. Under heavy suppression, the Evade curve rises above *continue advancing*, so the soldier breaks off to whatever hard cover saves its life regardless of direction.
     - **Grenade cost (from F2, December 2026, maintainer's direction):** an enemy hand grenade near the soldier is a fourth trigger and a threat input next to the shooter's bearing. Price both threats as expected harm in the same score, never as a rule: the grenade cost of a spot (staying put included) is high inside ~3 m, small by 6–8 m and zero with a wall between; the fire cost is exposure to the shooter's bearing times the time exposed there and on the way. Only spots reachable before the fuse runs out (~5–8 m at a sprint) count. *Verify* whether prone reduces frag damage; if it does, dropping flat is an option for a grenade in the open with nothing in reach. F2's pin release stays underneath.
- **Native engine hooks:** `currentCommand`, `expectedDestination`, `assignedTarget`, `getHideFrom`, `disableAI "TARGET"/"AUTOTARGET"` (existing), `courage` (D2), optional C3 direct hops.
- **Feasibility & risks:** Making `ATTACK` soldiers take cover too eagerly can stall `RED` assaults; keeping *continue advancing* as an explicit scored option with hysteresis + attack-vector bias prevents backtracking while still protecting suppressed units. *Verify* `doMove` vs `ATTACK` stability in VR before building scoring on top of it.
- **Dependencies:** **D1** (Suppression vs Alertness — required so first-contact alertness does not read as suppression and pull attackers backward before fire lands); coordinates directly with **B4** (utility arbiter) and **D6** (temperament).
- **How to verify:** VR probe confirming an `ATTACK` soldier under fire completes a cover move without `order replaced` abort; A/B on `bench_advance`, `bench_lull` (`teams_150m_red`), and a new `ATTACK`-under-fire scenario measuring `exposedFrac`, forward progress toward target, and survival.
- **Part 1 status: ✅ released in 1.24 (merged 11 December 2026) after a playtest together with D1 ("playtests really well", Cedric).** Tests: `test_attack_cover` K1–K5 (10/10 concurrent copies in most runs; K1 times out in about 1 copy in 10, where the `ATTACK` drags the soldier 20–36 m away while `expectedDestination` still points at the cover spot and re-issuing the `moveTo` does not help: the open tug-of-war, see below), full `--hc` suite green (39/39). Benchmark: new `bench_attack` (`attack_red`, `attack_red_damage`).
  - **Probe findings** (`command_ownership.md` §4.10): under an engine `ATTACK`, *no* `do*`/`command*` move order moves a subordinate (`doMove`, `doStop`+`doMove`, `commandMove`, `doFollow`+`doMove`, `setDestination`, `setUnitCombatMode`), even with `TARGET`/`AUTOTARGET` off; `currentCommand` stays `ATTACK`. Only `moveTo` and a direct hop do. `moveTo` starts 0.7–9 s late, completes 0.7–3.7 m short, and the `ATTACK`'s own planning sometimes replaces it. The roadmap's "does `doMove` hold against `ATTACK`" question is therefore answered *no*: re-issuing `doMove` is useless, not just undesirable.
  - **Implemented**:
    - `bcombat_fnc_cover_travel` (`task.sqf`): every cover travel leg (first leg, after a hop, the hop's hand-off) goes out as `moveTo` (plus `doWatch` toward the spot) when the soldier reads `ATTACK*`, else `doMove` as before. An `ATTACK` that arrives during a `doMove` switches the move to `moveTo`. A `moveTo` the `ATTACK` replaced (read from `expectedDestination`, not in its first 2 s, when it still shows the attack point), or one that made no headway for 3 s, is given again at most 8 times, 1.5 s apart (cover first, per Cedric: "attack is lower priority than move"; 4 was not enough, the `ATTACK` dragged a test soldier 27 m away). A move with a `moveTo` leg (first leg, switch, or after a hop) gets 8 s more travel time, once.
    - **Player squads included** (Cedric, review of December 2026): an `ATTACK` there is often the player's Engage order, and cover still overrides it; the Engage resumes after the move like any `ATTACK`. Covered by K4.
    - A `moveTo` that reports `moveToFailed`, or completes short with no re-issue left (or with the `ATTACK` gone), ends the move as "moveTo fell short". A spot a `moveTo` failed to reach (short or timed out) stays blacklisted for 15 s, held by the group so the soldier's hand-back does not clear it (K5).
    - `owner_move_intact` takes `_attackKeeps` (cover move only): an `ATTACK` no longer counts as "order replaced". Other tasks (sidestep, peek) keep the old rule.
    - Arrival under `moveTo`: within 2.8 m when the `moveTo` completed (or the soldier stands after closing at least 1 m), or within 4 m when completed and already in cover.
    - The `ATTACK` is never cleared. The arrival `doStop` is buried under it (§4.9) and the hold's `doFollow` hand-back clears it, so the attack resumes by itself. Cleanup stops a `moveTo` that has not completed with `doStop` (only under the `ATTACK` or no command, so a player's new Move is never cancelled; never twice when arrival already stopped him) and drops the `doWatch`.
    - A move that times out, is not reached or falls short under an `ATTACK` may retry after 2 s instead of evasive cover's 10 s.
    - Halt cover (A5): a subordinate standing in an engine `ATTACK` is eligible (player squads too) (its leash centres on where it stands, not its formation slot), and a leader standing still in an `ATTACK` counts as a halted squad after the usual settle time. Initiative shift/hand-back still skip `ATTACK` soldiers (unchanged by decision). The 14 m runner cap is left to part 2.
  - **A/B vs master** (`bench_attack`, 4 repeats × 2 trials): "order replaced" aborts 0.42 → 0.00 per soldier (`attack_red`) and 0.38 → 0.00 (`attack_red_damage`); cover arrivals per soldier 0.19 → 0.33 (`attack_red`) and 0.31 → 0.29 (damage). Exposure, advance and survival moved within run-to-run noise (an earlier 3-repeat run showed exposure 0.36 → 0.28; this one 0.25 → 0.30). `bench_lull` west shots were lower in both runs (−12 to −14 per soldier in three of four scenario readings) with exposure −0.02 to −0.06; idle unchanged. `bench_advance` and `bench_halt_cover` unchanged within noise. So part 1 removes the abort-and-cooldown thrash and gets more attackers to their cover, but does not by itself make attacking squads measurably safer: which spot they pick, and whether to go at all, is part 2.
  - **Playtest (11 December 2026)**: played well with D1. The overlay now labels a cover move carried by `moveTo` "cover moveTo"; a soldier walking with no cover marker is between cover moves or on the `ATTACK`'s own move.
  - **Open follow-up**: the `ATTACK` sometimes wins the tug-of-war (above); making cover win it more firmly is a candidate if playtests show attackers giving up on cover. *Taken up in December 2026: see "The `ATTACK` tug-of-war: give up early" under part 2.*
  - **Still worth watching in playtests**: RED squads (Antistasi-style garrisons, Zeus waypointless RED) — do attackers now visibly break to cover, how long does the `moveTo` start feel, does the `ATTACK` pull them out of cover during a hold, and does the stalled-leader halt make RED squads too static.
  - **Unverified**: whether a `moveTo` given inside a hop's synchronous hand-off (MOVE/PATH still off for a frame) survives; hops are opt-in and the test does not cover it.
- **Part 2 status: ✅ released in 1.24 (merged 12 December 2026) after a joint playtest with B1, F1 and F2 (branch `a12_attack_utility`).** Decisions settled with Cedric before coding: **one decision for every soldier, not an attacker path** ("I do like the idea of attack state being one of many inputs into one utility function"; no new hard `if`s inside the decision), plain constants rather than CBA settings until a playtest, smoke left out, the tug-of-war measured first.
  - **Implemented** (`lib/utility.sqf`, `bcombat_fnc_evasive_cover`, `bcombat_fnc_cover_score`):
    - Commit 1, no behaviour change: `evasive_cover`'s early-exit chain became scored options in `cover_score`'s units, best wins. **stay** (protection where he stands) and **continue** (protection at the point he is walking to) score as a candidate with no travel plus `bcombat_cover_stay_bonus` (20), which puts them above anything a search could find (`bcombat_cover_score_ceiling` 63: full hard 55 + sheltered approach 8), so the search is skipped as before. **press** carries on. **cover** is `find_cover_pos`'s best. `cover_score` became a sum of named terms and takes a search context `[_formSlot, _drive, _headASL]` in place of the bare slot. Full `--hc` suite 41/41.
    - Commit 2, the behaviour: **advance drive** (1 under an engine `ATTACK`, toward its attack point from `expectedDestination`, else the perceived threat; 0.25 on another planned move, toward its destination; 0 standing). **Pressure**: suppression ramped from 20 to 65 (where peeks drop), a hit or a request = 1. The drive left is drive × (1 − pressure). It (1) tilts `cover_score`'s direction term: the old −2 per metre closer to the threat is scaled by (1 − drive), and along the heading a spot earns drive × 1 per metre gained (capped at 10 m) and costs drive × 1.5 per metre lost; (2) sets **press** = drive × (25 + 15 × boldness + 10 × alertness/100) − 80 × pressure, never above 0 at drive 0, so a standing soldier still takes any cover found (the old rule), and at full pressure any cover wins (breaking off through the score, no `if`); (3) widens a runner's search cap from 14 m toward the configured radius. **Hysteresis**: a choice to press (when it beat cover he could have taken) holds a bonus of drive × 10 fading over 5 s. `evasive_cover` then returns `"press"`, not `""`, so the caller throws no smoke for the run he declined and still returns fire (`bullet_react`, the `Hit` handler); `""` still means no cover was found. A hit is its own input because the hit handler decides before it raises suppression.
    - Gates left hard, as tangentiality rules: mission locks, player orders, explicit moves, a cover move under way, the leader/cover-mode setting. How the winner is carried out is unchanged (`moveTo` under `ATTACK`, else `doMove`).
    - Visibility: each decision is stored in `bcombat_cover_decision` (scores, the cover candidate's terms, drive and pressure), logged at debug level 30, and shown in the dev overlay as `decide press 6s [press 38 cover 31] d0.9 p0.1`.
  - **Tests**: new `test_cover_decide` (U1 direction term, U2 pressure, U3 press curve and hysteresis; D1 a standing soldier under light fire still takes the cover behind him; D2 a bold attacker under light fire presses on rather than backtrack to it; D3 the same attacker under heavy fire breaks off to it; D4 an attacker takes cover ahead on his line, earning a direction bonus). `test_cover_slot` updated for the context argument. Full `--hc` suite: 41/42 on commit 2, the failure being K3 of `test_attack_cover`, the known tug-of-war flake (below).
  - **A/B vs `master`** (pooled over three runs, 20 trials per scenario per build for `bench_attack`, 12 for the others; the first two runs partly overlapped another thread's containers): `attack_red_damage` survivors **4.75 → 5.50** (±0.32), exposure −0.05, exposed-and-still attackers −0.03, west shots +2, east shots −3.8; `attack_red` advance +6 m (±4), exposure −0.03, time under `ATTACK` −0.16 (the clean third run: no change); idle +0.09 (±0.05) pooled but 0.00 in the clean third run. Per soldier per 90 s, about 5 press decisions and 0.5–0.8 cover decisions. `bench_lull` and `bench_advance`: no change outside noise (`vanilla_180m_damage` west exposure +0.09 ±0.06 and its longest lull −7.6 s; `advance_limited` west shots −4.4 ±1.9 with exposure −0.08). `bench_attack` gained `wCovLost`, `wDecPress`, `wDecCover`, `wNoCmd` and `wIdleHold`.
  - **The `ATTACK` tug-of-war (part 1's open follow-up), measured, not fixed**: `wCovLost` (cover moves ending "moveTo fell short", "timed out" or "not reached") is 0.09–0.17 per soldier on both builds, against 0.35–0.44 arrivals: about one cover move in four is lost, and part 2 does not change that. `test_attack_cover` K1/K2 (direct cover moves, a path part 2 does not touch) failed in 3 of 30 concurrent copies on `master` and 9 of 30 on the branch in back-to-back runs (one under another thread's load), then 4 of 30 on each when the two builds alternated on an idle machine (test failures of any K check, 10 copies a round, 3 rounds); the failing traces are the known pattern, the soldier standing in `ATTACK` while the `moveTo` never takes hold. Left for its own item: the likely fix is to give up a spot early once the drag grows, and let the decision re-run.
  - **The `ATTACK` tug-of-war: give up early (branch `attack_tug_of_war`, ⏳ pushed for playtest 12 December 2026).** Discussed with Cedric before any code. His framing: cover moves under an `ATTACK` were not tried at all not long ago, the drag is an engine limit, so a best-effort workaround is enough, 0% lost is not the goal, options should be benchmarked, and side effects avoided.
    - **Measured on `master` first**, with a harness-only tracer (`BCB_traceMoves` in `bench/helpers.sqf`, one `[BCB_MOVE]` log line per cover move: start and end time, outcome, distance to the spot every 0.25 s, the spot's bearing against the attack point, suppression at the start). `bench_attack` A/A, 10 repeats: 185 resolved `moveTo` cover moves under an `ATTACK`, 68 lost (37%, all "timed out"; the "one in four" above counted all cover moves per soldier). Every lost move looks the same: within seconds the `ATTACK` takes the soldier 20–40 m from the spot, he stands about half the remaining time, and only 6 of 47 came back near it; re-issuing the `moveTo` does not stop it. A lost move lasted 18 s (median) against 7.5 s for an arrival, with TARGET/AUTOTARGET off throughout. The loss rate barely depends on the spot (29% for spots ahead along the attack, 36–44% elsewhere; 26% under 5 m, about 40% beyond), so a score term for drag risk had little to work with. `doMove` cover moves (no `ATTACK`) also time out 20–24%, mostly within 4 m of the spot: the walk-gait arrival defect logged under A5, a separate issue. The `test_attack_cover` flake on `master` was K2 (a preempted `moveTo` running on, 2 of 10), not K1's drag.
    - **Options benchmarked** (each `bench_attack`, 10 repeats per build, against `master`):
      - *Give up once dragged 5 m back from the closest point* (chosen): two runs pooled, time per soldier in lost moves −0.9 s (`attack_red`, ±0.5) and −0.4 s (`attack_red_damage`, ±0.6), about −25% of lost-move time; cover arrivals also about −25% (the late arrivals, 15 s moves that came back from a 20 m drag); exposure −0.03/−0.04 (±0.02/0.03); survivors, shots and advance unchanged. After a give-up the soldier mostly carries on with the attack, targeting back on: the decision scores press above cover while he is driven and not under full pressure.
      - *Give up at 8 m*: the same trade, no better.
      - *Win harder*: unit combat mode `YELLOW`, or `AWARE` with AUTOCOMBAT held off, only while a cover `moveTo` runs under an `ATTACK` (restored after): the lost share moved 0.33 → 0.30 and 0.32 → 0.27, within noise. The `ATTACK` drags the soldier in both. Dropped (local prototype branches, not pushed).
      - *A drag-risk score term*: not built (see the loss rates by spot above).
      - *Heavy fire* (new scenario `attack_red_heavy`, 12 repeats): give-up cut `moveTo` cover arrivals from 11 to 6 of about 40 such moves (all arrivals 0.17 → 0.15 per soldier), and after a give-up 11 of 14 soldiers made no new cover move within 20 s; yet survivors 3.1 → 3.9 (±0.6), exposure 0.53 → 0.45 (±0.05), slightly more of the enemy killed. Even there suppression reached 65 (full pressure) in only 8% of samples, so press outscored cover about 10 to 0.5 per soldier on both builds. That is the press score's tuning (see "Watch in playtest" above), not the give-up. Cedric accepted the give-up as is (December 2026).
    - **Implemented** (`task.sqf`, `bcombat_fnc_task_move_to_cover`): the travel loop tracks the closest the soldier has come to the spot; a `moveTo` leg under an `ATTACK` ends once he stands `bcombat_cover_attack_drag` (5) m further away than that. The move is abandoned as "dragged off by the attack": the cleanup `doStop` (buried under the `ATTACK`) ends the `moveTo`, and the cover decision may run again after 1 s, as for the other `moveTo` losses. Unlike them, the spot is **not** blacklisted (Cedric: the drag is likely chance, not the spot's fault; the traces agree, the loss rate barely depends on the spot), so from where he now stands the same spot may win again. Checked with `bench_attack` (10 repeats, all three scenarios): in 0 of 14 cases where another move followed a drag give-up within 5 s did the soldier go back to the same spot, so the blacklist was doing nothing for drags; lost-move time and arrivals matched the blacklisting version within noise (`attack_red_heavy` survivors 4.10 → 3.25 ±0.65 this time, 3.1 → 3.9 ±0.6 in the earlier run: noise in both directions). A plain constant, no CBA setting.
    - **Bench**: `bench_attack` gained `wLostShare` (lost / lost + arrived, from the tracer), `wLostSec` (seconds per soldier in lost moves), `wDragSec` (seconds a lost move still held him after the 5 m drag showed; 0 by construction with the give-up), `wSupHigh` (share of samples at suppression ≥ 65), and the `attack_red_heavy` scenario (six enemies with three automatic riflemen at 120 m). `wCovLost` counts the new reason.
    - **Tests**: `test_attack_cover` K6 (a dragged `moveTo` is given up at once as "dragged off by the attack", its spot is not blacklisted, the retry opens, the move is over). K6 stands in for the drag with a threshold every position meets: a `setPos` mid-`moveTo` is undone the next frame, so a staged drag was unreliable. K1 now accepts a drag give-up as a handled outcome (it was the tug-of-war flake). `test_attack_cover --repeat 10`: 8/10 on `master` and 8/10 on the branch, every failure K2 (a preempted `moveTo` running on) or K3 (a halt-cover `moveTo` that never starts), both older than this change; K6 passed 10/10, and again 10/10 after the blacklist change (that run 9/10, the failure K3). Full `--hc -j auto` suite: 47/48, zero script errors, `test_hc_locality` passing; the failure was `test_c3_hop_guards` G9, a known hop flake.
    - **Optional, much later** (Cedric, December 2026: not to be scheduled soon): grow the give-up distance with pressure, for example from 5 m with no suppression to about 15 m at full, so a suppressed soldier holds on to his spot longer. A soft term in the spirit of the scored decision, but the traces show dragged moves rarely come back, so expect a small gain; benchmark it on `attack_red_heavy` with the tracer before keeping it.
    - **Watch in playtest**: attackers no longer stand 20–40 m from a cover spot with their weapon idle; do they now give up on cover too readily (a 5 m drag that would have come back)? Under heavy fire, do attackers keep pressing where they should break off (the press score, separate)?
  - **Follow-up: cover-to-cover bounding** (Cedric asked for it to be kept, December 2026). With the forward bonus, an attacker already in cover could score a spot further along his line above staying put: organic fire-and-movement. Part 2 deliberately keeps staying in cover dominant (`bcombat_cover_stay_bonus` above the score ceiling), so it never happens yet. To build it: lower the stay bonus for a driven soldier (or let the drive raise the ceiling), score the search from cover too, and gate on a playtest of RED squads for restlessness. The defilade samples (`bcombat_fnc_cover_find_defilade`) only ever look away from the threat or sideways, never forward; a driven soldier should sample forward as well.
  - **Follow-up: an enemy grenade as a fourth trigger** (from F2, December 2026; the full direction is in A12 part 2's "Grenade cost" note). How it fits this decision: the grenade's `Suppressed` event calls `evasive_cover` like incoming fire; a `grenade` term joins `cover_score`'s named terms (expected harm by distance from the grenade: high inside ~3 m, small by 6–8 m, zero with a wall between), applied to **stay** too, so staying put is priced, not exempt; the search reach is what the soldier can cover before the fuse (~5–8 m); a grenade raises pressure, so the drive gives way and direction stops mattering. One change it needs here: stay and continue skip the search only when they reach `bcombat_cover_score_ceiling`; a grenade cost on stay drops it below that, so the search runs, which is the intent.
  - **Watch in playtest**: RED attackers pressing on under light fire instead of turning back to cover behind them; breaking off once fire gets heavy or they are hit; taking cover forward along the attack. Alertness sits near 0 after the opening of a fight (see D1's background-gunfire follow-up), so the press score's alertness term is mostly dormant: an attacker's press is about 25 + 15 × boldness. With that follow-up (branch `background_gunfire_alertness`) mean alertness in `bench_attack` rises to about 16–19, so the term adds about 1.6–1.9 × drive. Allow for that in any press tuning, and keep suppression's acute penalty larger than any alertness gain (D1's settled meaning of alertness). Formation movers (drive 0.25) press at up to about 12 (plus a fading hold of up to 2.5), so under light fire they now pass up cover scoring below that, mostly bushes and other soft cover (base 18 less travel); hard cover still wins for them. Watch that squads on the move do not skip bushes they used to take. The overlay's `decide` label shows each choice and its scores.

---

### Theme B — Event-driven core & engine-native sensors

#### B1. `Suppressed` EH as the single bullet sensor — ★★ · S · High
- T9 registers `Suppressed` and keeps Cause 9 as a fallback, with coalescing logic for both callback orders. Once T9 is playtested, **drop the Cause-9 path** and delete the coalescing, so one sensor carries one meaning.
- 2.22 adds **hand-grenade suppression with EH triggering** (`suppressionRadiusGrenadeClose` default 5, `dangerRadiusGrenadeClose` default 3). T9 filters grenades out. Route grenade `Suppressed` events to F2 instead of discarding them.
- Note: the `Suppressed` firing range is per-ammo config (`suppressionRadiusBulletClose`), so mod ammo behaves consistently with the engine.

**Status: ✅ Released in 1.24 (merged 12 December 2026) from branch `b1_suppressed_only` via `f2_grenade_evasion`, after a joint playtest with A12 part 2, F1 and F2. A/B against `master` was clean.**

*Audit before coding.* T9's probe (A3's notes) found Cause 9 firing only for a 1 m scripted pass. In live fights it is different. A temporary probe on `master` wrapped `bullet_incoming` in two damage-off firefights (12 and 40 riflemen, 50 s each, about 30 FPS on the dedicated server), once with Cause 9 dispatched and once with it stripped from the danger queue:
- Cause 9 fired almost once per `Suppressed` event (2234 against 2424, and 7466 against 7965). No Cause 9 arrived without a `Suppressed` event for the same soldier within 0.5 s.
- About two thirds of the pairs arrived within the 0.1 s window and were merged. The rest arrived 0.1–0.45 s apart, either way round, often 11–13 frames apart (the danger FSM's batching), and opened a second window.
- Second windows of that kind carried 13–15 % of the suppression points gained (141 of 962, 375 of 3231, 424 of 3246). Points gained with Cause 9 stripped: 952 against 962, and 2892/2900 against 3231/3246. Mean suppression in those saturated fights stayed about 80 either way.

So the double counting was real but modest, and it grew with the size of the fight.

*Implemented:*
- `lib/fsm.sqf`: Cause 9 is skipped in the danger queue and never reaches `bullet_incoming`.
- `lib/suppression.sqf`: `bcombat_fnc_bullet_incoming` ignores a call without a measured pass distance. Gone: the 0.25 s proximity grace (`bcombat_bullet_proximity_grace`), the flush of a pending window (`777df29`), the replace-the-unknown upgrade, and the window id and "reacted" flag. The 0.1 s window stays: the first pass opens it and reacts at once (`bcombat_fnc_bullet_react` now takes the window's values as arguments), and a closer pass inside it only raises the penalty, recomputing cover, bearing and height when it comes from another shooter.
- The `_dangerPos` argument is kept so the benchmarks' direct calls run on both builds.
- *Deviation*: routing grenade `Suppressed` events is F2's change, on its own branch.

*Tests:* `test_native_cause9` became `test_bullet_sensor` (a live near miss reaches `bullet_incoming` with a measured distance; Cause 9, a pass out of detail range and a call without a distance change nothing; a measured pass bypasses `bcombat_danger_max_distance`). T9 V01 and V03 were rewritten for one sensor (two passes in one window react once and the farther one adds nothing; the reaction reads the measured level; a stream of passes 0.12 s apart opens a window per pass). `test_danger_queue` checks that Cause 9 never calls `bullet_incoming`. Direct calls in other tests pass a distance of 4 m where they passed none (Cause 9's old factor of 1.0 is a 4 m pass). Full `--hc -j auto` suite: 41/43 on the first run, zero RPT errors, `test_hc_locality` passing. The two failures were a fixture wait in the new `test_evade_posture` (fixed, 10/10 under `--repeat 10`) and `test_fire_bearing` F5 under load (6/6 under `--repeat 6` on the branch).

*A/B against `master`:* `bench_evasive_cover` (scripted passes, 12 trials per scenario per build): every scripted scenario matched within 0.2 s and 0.3 m. `live_duel_40m` swung as usual. `bench_lull` (12 trials per scenario per build): every metric moved both ways across scenarios, within its known noise. `bench_contact` (27 trials per scenario per build, pooled over two runs), mean suppression over the exchange: `open_200m` west 13.6 → 15.6 (standard error 2.1), east 35.1 → 30.3 (2.7); `vanilla_200m` west 18.7 → 18.0 (2.8); `duel_120m` west 2.1 → 5.3 (2.8), east 51.2 → 44.6 (9.7). Hits and survivors moved within noise. As expected, suppression stays about the same. The side under the heaviest fire leans a few points lower, in line with the probe.

*Still to watch in a playtest:* how quickly soldiers react to the first close pass, now that an unmeasured Cause 9 no longer opens the window a frame early.

#### B2. Retire the `danger.fsm` override (ship it as an optional PBO) — ★★★ · L · Med

**Reassess before planning.** The table below predates D1 and B1. Cause 9 is already ignored. [The current queue](../addons/main/lib/fsm.sqf) separates alertness, suppression and action selection. Discovering a body and the instant of death convey different knowledge. A replacement must preserve the evidence available to each observer, the configurable scream response and the near versus distant explosion split. Test equivalent delivery and native behaviour before deciding packaging.

**Original proposal.**
- **Why**: overriding `CAManBase.fsmDanger` is bCombat's largest compatibility liability. It conflicts with LAMBS and any mission or mod with its own danger FSM, and it is the last FSM in the mod. Its causes now have event-driven equivalents:

  | Danger cause | Used for | Event-driven replacement |
  | --- | --- | --- |
  | 9 BulletClose | suppression + reactions | `Suppressed` EH (B1) |
  | 2 Hit | wounded penalty (duplicate of `Hit` EH) | `Hit` EH (already registered) |
  | 4 Explosion | penalty | `AmmoExplodedNear` entity EH (2.22, *verify params/radius*) or `Explosion` EH |
  | 5 DeadBodyGroup | casualty penalty | `UnitKilled` group EH (2.18) → nearby squadmates |
  | 0 EnemyDetected | first-contact + open-fire evaluation | `KnowsAboutChanged` group EH (*verify*: reportedly fires for non-target objects too, so filter with `targets`), or a 1 s `targets [true, r]` diff in the controller tick |
  | 3 EnemyNear / 8 CanFire | open-fire evaluation | controller tick: `getAttackTarget`/`assignedTarget`/`targets` scan (B3), merged with the CQB radar |
  | 10 | close-enemy penalty + reveal | same controller scan, or drop if H1 shows no effect |
  | 7 Scream | penalty 0 by default | drop |

- **Shape**: split the packaging. Core PBO = no `fsmDanger` override, fully event-driven. `bcombat_dangerfsm` PBO = today's thin FSM for users who prefer it. Run both paths side by side under H1 before switching the default.
- **Watch out**: with the override gone, vanilla `danger.fsm` runs again, including its own `Stop_to_fire` (4–8 s `forceSpeed 0` on Cause 8). Decide in C1 whether that is acceptable, or whether the core should clear such pauses.
- `EnemyDetected` (group) is reported as never firing and does not appear in the 2.22 binary. **Do not use it.**

#### B3. One per-unit tactical controller — split into B3a (ownership) and B3b (scheduler)

> **Revised December 2026, after E6.** As first written, B3 bundled three changes:
> - an ownership and lifecycle model: who holds a soldier, in which phase, and how control returns to the engine
> - a scheduler: the CBA state machine replacing spawned scripts and the maintenance sweep
> - B7's state object
>
> Only the first is urgent. The urgent part is **B3a** below, and it builds on the existing spawned scripts. The scheduler is **B3b**, the original text kept further down; it waits for evidence of a performance or latency problem. B3a's owner record is the first slice of B7's state object.

##### B3a. Action ownership: one owner per soldier, claims instead of script handles — ★★★ · M–L · Med–High

**Status: ✅ Steps 1–2 done and released in 1.21. One manual check is left: that `CommandChanged` fires for a player-led group on the player's machine (commit 4).** Step 1 (*B3a step 1: implementation plan*, below) is done on branch `b3a_step1` (commits 1–4). Step 2 (*B3a step 2: implementation plan*, below) is done on branch `b3a_step2`, cut from `b3a_step1` (commits 1–2 and the review fixes). Branch `handback_survives_unstuck`, cut from `b3a_step2`, adds C5's narrow hand-back fix and the outside review's fixes (step 2's *Outside review* note), so it holds all of this work and is the one to merge. It was playtested against `master` and merged (fast-forward) for release 1.21 (December 2026). The player-led `CommandChanged` check under commit 4 is still open. Supporting inventory: [`command_ownership.md`](command_ownership.md).

**Problem.**
- **bCombat decides whether a soldier is free from a running script.** `has_task` and `task_check_priority` (`task.sqf:10-20`, `63-83`) check `scriptDone` on the task's handle. Engine state that outlives the script has to live in side records that other modules must recognise (`command_ownership.md` §3).
- **The cover hold is the main case.** `task_move_to_cover` ends, but bCombat keeps the soldier's `STOP` through `bcombat_cover_handoff` (`task.sqf:1130`, `1197-1200`) until `task_rejoin` releases it (`task.sqf:754-847`). The release comes from the end of the next task or from the maintenance tick. The handoff record is read at 18 sites in 9 files, for example:
  - `can_reposition` treats a handoff `STOP` as bCombat's own
  - maintenance skips unstuck and chase
  - initiative may act from this one kind of `STOP`
  - hearing scouts, team moves, T7 sidesteps and evasive rolls all skip the soldier
- **Commands are issued outside the registry.** Unstuck, chase/team moves, formation tightening, hearing scouts, the CQB and reveal watches, standalone suppression and the initiative handback each gate on `!has_task` plus their own exceptions (`command_ownership.md` §2.2). Invariant 4 in `addons/main/AGENTS.md` claimed otherwise until this revision.
- **E6 already paid this cost.** Making initiative "the lowest priority" took changes in:
  - suppression (smoke, standalone suppression, watch-six)
  - maintenance (grenades)
  - the CQB gates
  - hearing

  One attempt was reverted because it cut the duel subject's rounds from 13.6 to 8.6 (E6, *Review fixes*).
- **Every major Wave 2 item adds another claimant on movement**: A4 pre-emptive Fight cover, A5 halt and slot cover, A8 hold and exit, A10 player halt cover. Built on the current model, each would have to learn the handoff exceptions as E6 did.
- **Confirmed defects in the cover hold** (VR probe, 3 concurrent copies with the same outcome in each, `command_ownership.md` §4):
  - A mission `doStop` issued during a hold is overridden when the hold expires, 6.1–6.4 s later. Both stops look like `currentCommand "STOP"`, and the rejoin `doFollow`s the anchor.
  - `bcombat_enable = false` during a hold kept the `STOP` for as long as bCombat stayed disabled (15 s in the probe). **✅ Fixed** (maintainer decision: release at once). Leaving bCombat's scope, whether through the master toggle or the mission's allowed lists, now releases the hold within one maintenance cycle. Covered by `test_task_invariants` Lead2c/2d (`command_ownership.md` §4.2).
  - A mission `doMove` during a hold is obeyed and never pulled back. This control case must keep passing.

**Proposal.** The specialists keep deciding; the owner only arbitrates:
- the cover solver judges cover
- suppression judges threat
- initiative judges lulls
- T7 judges lanes of fire

1. **A per-unit claim record**: one HashMap under one variable. For each engine resource bCombat holds, it records:
   - the resource: movement order, forced speed, AI features, fire, stance
   - the activity holding it, and why
   - since when
   - the value bCombat set, so that a change by anyone else is detectable
   - how to release it

   "Is bCombat holding this soldier" becomes "does the record hold any claim", and the handoff record, `bcombat_fire_stopped` and the stance tags fold into it.
   - Target and watch are fire-and-forget today (`command_ownership.md` §2.3, §4.4). Deciding whether they become claims is part of the planning pass.
2. **Activities with phases.** For cover, the phases are *moving → holding → releasing*. Each phase declares:
   - the claims it needs
   - what counts as progress or completion
   - what may interrupt it
   - what it must release on exit

   The existing task bodies stay as the implementation, and spawned scripts stay.
3. **One request entry point**, replacing `task_set` and `task_check_priority`. A caller states what it wants, which claims it needs and how urgent it is. The owner answers three questions, in order:
   1. **May bCombat act at all?** It checks the existing guards and locality, and whether a mission or player order has superseded bCombat's own.
   2. **Does the current claim still hold, and is it making progress?**
   3. **Is this request worth interrupting the current phase?** Priority plus the phase's interrupt rules.

   It needs inputs about conflicts, not about tactics.
4. **Superseded-order detection belongs to the owner**, not to each module.
   - First version: remember the command and destination bCombat issued, and compare them where today's code already polls.
   - B6's `CommandChanged` EH can replace the polling later. *Resolved (VR probe, December 2026)*: it is a group EH, and a `STOP` issued to a unit already in `STOP` fires it as `"NO CMD"` then `"STOP"`. See the step 1 plan below.
5. **The decision-log slice of H2**: a per-unit ring buffer of transitions, `[time, activity, phase, trigger, outcome, reason]`. It goes in the dev overlay and is logged at a debug level. It is the debugging tool for the new owner, so it ships with it.

**Scope.**
- **Step 1**: cover move → hold → release, end to end. `task_rejoin`, the maintenance handoff call and every reader of `bcombat_cover_handoff` move to owner queries.
- **Step 2**: route the side issuers through the owner: unstuck, chase/team move, formation tightening, hearing scouts, CQB watch, standalone suppression and the handback. Then fire and throw become activities in the same model.
- **Out of scope**:
  - the scheduler (B3b)
  - utility scoring (B4)
  - B7's general state object beyond the claim record
  - changing when a hold starts or ends (A8)

**Behaviour.**
- The migration is mechanical: today's cover choices, hold timers and exit conditions stay as they are.
- The confirmed defects are behaviour changes, so they are fixed in their own PRs, never mixed into the migration. The `bcombat_enable` defect is fixed already (above). The mission-`doStop` defect was fixed by step 1's commit 4.
- **Decided**: leaving bCombat's scope releases holds immediately. The other ineligible states still keep the hold (unconscious, captive, Zeus remote control, a temporary `PATH` lock), because the unit comes back from them.

**Guards and locality.**
- The existing predicates are unchanged. Locality loss releases claims without issuing commands on the departing machine, as `on_unit_local` does today (`unit.sqf:117-158`).
- AI-feature and speed snapshots still survive a locality round trip through `save_ai_state`/`restore_ai_state`.

**Engine hooks.** Nothing new is required for step 1. Later:
- `CommandChanged` (B6), for order supersession.
- `formationPosition` (A5/A8), as the rejoin target.

**Verification.**
- **Equivalence** (the migration must not change behaviour):
  - the full regression suite at `--hc -j 1 --repeat 10`
  - the scripted `bench_evasive_cover` scenarios, which matched exactly in an A/A run (H1), must match `master` exactly

  Live benchmarks are too noisy to prove equivalence (A/A exposure 0.97 against 0.58). They can only show "no regression beyond noise".
- **New tests**, in `test_task_invariants` or a new `test_ownership`:
  - a mission `doStop` during a hold survives (fails today)
  - a mission `doMove` during a hold is followed and never revived
  - `bcombat_enable = false`, or removal from the allowed lists, during a hold releases it (✅ exists: `test_task_invariants` Lead2c/2d)
  - HC locality transfer during the moving and the holding phase, with `test_hc_locality`'s pass rule
  - preemption by a fire task during the move, followed by the hold being resumed or released
  - the decision log records each transition with its reason
- **Inventory check**: after step 2, `command_ownership.md` §2.2 should be empty apart from the vanilla FSM fallback and non-claim rows (reveal knowledge, group escalation, skills).

**Size, impact, confidence.**
- **Size**: M–L. Step 1 is about M and step 2 about M.
- **Impact**: ★★★ for the project. Play itself changes only through the two defect fixes.
- **Confidence**: Med–High. Every piece exists already, and the risk is in the locality and preemption edges, which the HC tests and the `--repeat` stability bar are built to catch.

**Dependencies.** Unlocks A8, A4, A5 and A10, and B4 (whose arbiter needs the current commitment as an input) and B6.
- Done already: the command inventory, and the `--repeat` stability bar in `run_tests.py` for verification.
- Wanted alongside: the H2 decision-log slice (folded in above).

##### B3a step 1: implementation plan (December 2026)

Planning pass on `master` @ `a9754ef`; line references are to that commit. Branch `b3a_step1`.

**Commits, in order.** Mechanical and behavioural changes stay in separate commits.
1. **Delete the dead stop helpers** (part of H4, mechanical). **✅ Done.**
   - Remove `bcombat_fnc_stop`, `bcombat_fnc_stop_loop`, `bcombat_stop_seq`, the `bcombat_stop_handle`/`_token`/`_t1`/`_t2`/`_dt` variables, and the handle branch of `is_stopped` (`movement.sqf:5`, `29-38`, `163-284`).
   - `stop_clear` stays: the fire task's pause uses it to restore `bcombat_stop_ai_state` and for the overwatch exit.
   - Tests:
     - drop `test_tasks` §9 and `test_task_invariants` Lead6a
     - port Lead6b/6c (overwatch exit on `bcombat_enable = false` and on a dead leader) to the fire pause that `test_tasks` already forces around line 400, since that pause is now the only overwatch stop
     - drop `test_hc_locality`'s `bcombat_stop_handle` assertion
   - *Implemented*:
     - The case of switching bCombat off is now `test_tasks` 12c+. It uses a real fire pause, and also checks that the pause restores a mission speed cap, as §9 did.
     - *Deviation*: Lead6 keeps the dead-leader case in `test_task_invariants`, with the pause state set up as the fire task sets it. A real pause would mean killing the `test_tasks` T3 leader in the middle of that fixture.
     - Debug level 20 (stop/overwatch) had no other user and was dropped from the level list.
2. **The owner record, and cover migrated onto it** (mechanical). New `lib/owner.sqf`. Details below. **✅ Done.**
   - *Implemented*:
     - `lib/owner.sqf` (compiled after `unit.sqf`) holds the record and its API as planned. The record is created on first write and dropped (`bcombat_owner` set to nil) once it holds no claim and no cover field, so an idle soldier carries none.
     - Every call site in the table below moved to the API, including two that the table missed: the sidestep and peek tasks also called `task_cover_order_intact`, and now call `owner_move_intact`.
     - The move task's cleanup and arrival record their `doStop` with `owner_note_issued`, and the `doMove` records its `MOVE`. Nothing reads these yet.
     - No production code reads `bcombat_owner` outside `owner.sqf`; invariant 4 in `addons/main/AGENTS.md` now says so.
     - Tests: about 45 rewrites across eight test files, with unchanged assertions. `BCT_fakeCoverHold` in `helpers.sqf`. `test_combat_stress` also asserts that no survivor keeps a record after the fight.
     - `test_hc_locality` checks that the departing machine drops the record, and transfers a soldier during a cover move and during a hold. Neither strands the soldier: the movement order does not cross `setGroupOwner`, so HC1 receives no `STOP` to release (`command_ownership.md` §4.6).
     - Verified: the full suite 10/10 at `--hc --repeat 10` (230/230, no RPT errors). `ab -k bench_evasive --repeat 3` against `master`, next to an A/A run of `master` against itself: the cover, protection, stance and fire-task outcomes are identical, and every timing delta is within the A/A spread (for example `reachedOrder` ±0.17 in both, `live_duel_40m` shots ±7 between two `master` runs).
3. **The decision log** (additive, debug only). **✅ Done.**
   - *Implemented*:
     - `bcombat_fnc_owner_log` appends `[time, activity, phase, trigger, outcome, reason]`, keeps the newest ten (`bcombat_owner_log_size`) and prints each entry at the new debug level 70. The dev overlay appends the newest entry for 20 s (`| cover released 3s: expired, doFollow anchor`), and its `STOP` attribution reads the log instead of `bcombat_debug_cover_stop`, which is gone.
     - Transitions are logged where they happen: *requested* in `task_set`; *moving*, *abandoned*, *holding* and *arrived* in `task_move_to_cover`; *abandoned* for a preempted move in its cleanup; *released* and *retained* in `task_rejoin`. Every claim release logs, except the abort after another order took over, which logs *abandoned* and drops the claim at once.
     - Triggers: `evasive_cover` passes `"incoming fire"` or `"request"` through the task arguments, the `Hit` handler passes `"hit"`, and `task_set` called without one logs `"direct"`.
     - Reasons come from the decision itself. `task_rejoin`'s hold check is now a `switch` that names the first failing condition (same conditions, same order, so the same outcome); retained holds name the ineligibility through `bcombat_fnc_describe_ineligibility` (`predicates.sqf`), abandoned moves through it and `bcombat_fnc_describe_cover_block` (`movement.sqf`). `task_clear` takes an optional reason that it hands to the cleanup, and `task_set` passes "preempted by <task>".
     - *Deviations*:
       - The log lives in its own variable, `bcombat_owner_log`, not in `bcombat_owner`, so that the record is still dropped once it holds nothing. `owner_clear` drops both on locality loss.
       - One phase was added: *arrived*, for a soldier that reaches cover with no anchor or prior move and so does not hold (an idle leader, for example). Without it, that case logged nothing between *moving* and *released*.
       - A retained hold is logged once per reason within a hold rather than once per hold, so a later, different blocker still shows. A new hold logs its reasons afresh.
       - The *requested → moving → holding → released ("expired")* test is a new section, Lead2e, rather than Lead7, whose task is cleared before it can hold.
     - Tests: `test_task_invariants` Lead2a (retained "PATH lock" once per hold, released "expired"), Lead2b (retained "unconscious"), Lead2c/2d (the hold's whole life, released "out of scope" with `doFollow anchor`), Lead2e (expiry, triggers, the ring buffer of ten) and Lead9 (a `react_cover` request abandoned on a "COVER lock"); `test_perception` (trigger "incoming fire"); `test_tasks` (the overlay shows the newest entry); `test_hc_locality` (locality loss drops the log).
     - First readings, from a probe that printed every log after two runs of `test_combat_stress` (not committed): three of the WEST soldiers' 10–12 m cover moves ended *timed out* at the 10 s travel budget, and one EAST move ended *order replaced* 0.1 s after its `doMove`. Not investigated here; they are leads for A8 and the playtest.
     - Verified: the full suite at `--hc --repeat 10` passed 228 of 230 with no RPT errors.
       - One failure was `test_t9_suppression` (V08, the known flake).
       - The other was Lead2b once: the revived soldier kept the hold ("speed lock") past the test's 2 s wait. This is pre-existing. The fallback danger FSM can stop the unconscious soldier again after the fire task's cleanup restores its speed (`command_ownership.md` §4.5, seen 3 times in 200 probe runs).
       - *Fixed after commit 4*: the fallback's Cause 8 stop now skips unconscious soldiers (`bcombat_fnc_danger_fallback_may_stop`, tested in `test_danger_queue` §10). Lead2b then passed 20 of 20 copies.
     - Benchmark: `ab -k bench_evasive --repeat 3` against `master`.
       - The eight scripted scenarios have identical categorical outcomes. Their timing deltas are the size seen between runs of the same code: the largest is `ordered_move_into_shelter_pass` tProtected +0.22 s, against −0.22 s in commit 2's run and +0.14 s between two `master` runs.
       - `live_duel_40m` moved: end stance CROUCH×10, PRONE×1, STAND×1 against CROUCH×12, and 5 more subject shots. Its `master` side was itself the outlier, with 8.25 subject shots against 14.8–21.9 in four earlier `master` samples, and an earlier `master` run also ended one trial PRONE. The commit issues no new commands.
4. **A mission stop during a hold survives** (behaviour change; fixes `command_ownership.md` §4.1). **✅ Done.**
   - *Implemented*:
     - When `owner_note_issued` records a `STOP`, the soldier's group gets one `CommandChanged` handler on this machine (`bcombat_fnc_owner_watch_group`, kept in the machine-local group variable `bcombat_owner_watch`). A machine that loses a member's locality while the group is no longer local removes the handler (`bcombat_fnc_owner_unwatch_group`, from `on_unit_local`), so a group that comes back is watched afresh.
     - On every event, `bcombat_fnc_owner_on_command_changed` checks each local, living member whose `"move"` claim last recorded bCombat's `STOP`. If that member's `currentCommand` is no longer `"STOP"`, and more than `bcombat_owner_own_frames` (3) frames have passed since bCombat's command, someone else gave an order. The handler releases the claim and the cover reservation, issues nothing, and logs *released* with outcome `none` and reason "new order".
     - So a mission `doStop` or a leader-radio `commandStop` during a hold now stands: the soldier stays at the cover spot, and `can_reposition` is false. A mission `doMove` is still followed, and the hold now ends at the order rather than at the next rejoin.
     - `task_rejoin` now runs unscheduled (a `directCall` guard). It chooses its hand-back while the claim stands, then logs, releases, and only then issues the `doFollow` or `doMove`.
     - `owner_release` keeps the trigger of a cover request that is still on its way (`movingTo` set), so a hold released by a new order does not take the next move's trigger with it.
     - The arrival's `doStop` and its note run atomically (`isNil`), so no order given between them is taken for bCombat's `STOP` (found in the branch review).
   - *Deviations*:
     - The handler releases the hold itself instead of flagging it for the next `task_rejoin`. A flag would leave `can_reposition` taking the new `STOP` for bCombat's own until then. The handler issues no commands, so B6's warning about commands issued from this event does not apply.
     - The handler also ends at once a hold whose command changed to anything else (a mission `doMove`, an engine order). Polling used to release those at the next maintenance tick, logged "STOP replaced by …". That case stays in `task_rejoin` as the fallback, for example for a soldier whose group is not watched.
     - The plan's engine fact that the event fires one frame after the command was wrong: the first event can fire inside the command (engine facts below).
   - *Known limits*:
     - An order given within 3 frames of bCombat's own `STOP` is taken for bCombat's. A `STOP` given then is overridden at expiry, as before; any other command is still released by the polling.
     - A soldier who changes groups during a hold is not watched in the new group until bCombat's next `STOP` there.
     - The release reason is always "new order": a soldier in `STOP` reports `"NO CMD"` first, before the new command is known.
     - A new cover move from a hold can still override a mission order that lands between the task's checks and its `doMove`, as any cover move could before.
   - Tests: the new `test_ownership` takes real holds:
     - O1 (mission `doStop`) and O2 (leader-radio `commandStop`): the hold ends at the order (0.00 s and 0.03 s later in three runs), the `STOP` outlives the hold's expiry and the next maintenance cycle, the soldier stays at the cover spot, `can_reposition` is false and the reservation is freed.
     - O3: the mission `doMove` is followed to its destination.
     - O4: bCombat's own new cover move from a hold is not taken for a new order. The soldier holds again, and that hold ends by expiry with `doFollow anchor`.
     - O5: two subordinates of one group hold; a mission `doStop` to one leaves the other's hold to end by expiry.
     - `test_hc_locality` has HC1 build a hold on its own soldier, stop it again, and report the release, the log entry and the standing `STOP`. Its cover-holding transfer also checks that the server stops watching the group it gave away.
     - O1 and O2 fail on the previous commit (`8ae468c`, 0/2 runs).
   - Verified: the full suite at `--hc --repeat 10` passed 238 of 240 with no RPT errors. Both failures were `test_t9_suppression` V08, the known flake; `test_ownership` and `test_hc_locality` passed 10/10.
   - Benchmark: `ab -k bench_evasive --repeat 3`, then `--repeat 6`, against `master`.
     - The scripted scenarios keep identical categorical outcomes. `ordered_move_into_shelter_pass` reachedOrder read −0.25 at 3 repeats and +0.17 at 6, inside its spread on `master` (0.67–1.00).
     - `live_duel_40m` subject shots read 8.3 and 10.0 against 19.0 and 17.4 on `master`, and 12.0 against 10.4 in a third, instrumented run. `master` alone has ranged from 8.25 to 21.9.
     - The instrumented run logged every hold release: none came from the new handler, since no benchmark issues orders during a hold.
   - *Engine events during a hold (probe, not committed, two copies)*: killing the leader, `selectLeader`, `setFormation`, `setCombatMode "RED"`, a new waypoint, `setBehaviour "AWARE"` and a leader `doMove` never changed the holding soldier's `STOP` or fired an event for it. Every hold ended by expiry with `doFollow anchor`, and none was taken for a new order. After the leader was killed the hold was *retained* for the whole 12 s window, as before.

Each commit updates the docs it touches: invariant 4 in `addons/main/AGENTS.md`, `command_ownership.md` and this item.

**The record (commit 2).** One HashMap per soldier, in `bcombat_owner`.
- It is machine-local, like the variables it replaces, and is dropped without commands on locality loss (`unit.sqf:137-139` today).
- `"claims"` maps a resource to `[activity, since, value, frame]`.
  - Step 1 has one resource, `"move"`, the movement order.
  - `value` is the command bCombat last issued under the claim (`["MOVE", pos]` or `["STOP", pos]`), and `frame` is its `diag_frameNo`.
  - Commit 4's new-order handler reads `value` and `frame`.
- `"cover"` holds the cover activity's state, field for field from today's three variables:

  | Field | Replaces |
  | --- | --- |
  | `movingTo` | `bcombat_cover_pos` |
  | `issuedMove` | `bcombat_cover_move` |
  | `hold` | `bcombat_cover_handoff` |

  The new fields are written at the same statements as the old variables, so scheduler interleaving is unchanged. `hold` is `[anchor, destination, priorMove, holdUntil, maxHold]`.
- **The phase is derived, not stored**, so its windows match today's exactly:
  - *moving* while `movingTo` is set, from `task_set` to the task's cleanup
  - *holding* while the move claim has hold times and the soldier is not moving
  - *releasing* while the claim has no hold times: the move ended without a hold, and the next `task_rejoin` releases it
- **A new cover move from a hold** sets `movingTo` while the old hold is still recorded, and inherits its anchor and prior move (`task.sqf:1111`), as today. If it aborts before its `doMove`, the old hold resumes.
- **The move claim starts at the `doMove`, not at `task_set`**, where the handoff is written today (`task.sqf:1134`). Starting it earlier would make `can_reposition` accept a mission `STOP` issued in the first 0.1 s of the task as bCombat's own.

**Call sites (commit 2).**

| Today | After step 1 |
| --- | --- |
| `!isNil { _u getVariable "bcombat_cover_handoff" }`: `predicates.sqf:140`, `maintenance.sqf:209, 217, 239`, `hearing.sqf:129`, `movement.sqf:152, 186, 366`, `geometry.sqf:533`, `suppression.sqf:696` | `[_u, "move"] call bcombat_fnc_owner_holds` (true while any activity holds the claim; in step 1 only cover can) |
| `bcombat_cover_pos` reads: `task.sqf:278`, `suppression.sqf:660, 774, 947, 1509, 1556`, `geometry.sqf:534`, `debug.sqf:119` | `bcombat_fnc_cover_moving`, or `bcombat_fnc_cover_target` where the position is needed |
| hold writes: `task.sqf:1134` (claim), `1164` (abort), `1202-1204` (hold times), `762`/`849` (rejoin) | `bcombat_fnc_cover_claim_move`, `bcombat_fnc_cover_hold_begin`, `bcombat_fnc_owner_release [_u, "move"]` |
| `bcombat_cover_pos`/`_move` writes: `task.sqf:246`, `868-869`, `1139` | `bcombat_fnc_cover_begin`, `bcombat_fnc_cover_issue_move`, `bcombat_fnc_cover_end_move` |
| `bcombat_fnc_task_cover_order_intact` (`task.sqf:853-861`) | `bcombat_fnc_owner_move_intact`: the same logic, now the owner's superseded-order check |
| locality loss (`unit.sqf:137-139`) | `bcombat_fnc_owner_clear` |
| dev overlay (`debug.sqf:119-120`) | reads the phase through the API. The labels stay as they are, because `test_tasks` asserts them |

- `task_rejoin` keeps its name and logic. It is the cover activity's release, and tests call it; it now reads through the API.
- `bcombat_cover_meta` stays as it is. It records *where* cover is, the in-place cover check also writes it (`suppression.sqf:213`), and it holds no engine state.

**Left for step 2**, with reasons:
- **The request entry point** that replaces `task_set`/`task_check_priority`. With one activity in the record it would arbitrate nothing. It arrives with the side systems it has to arbitrate, and until then `task_set` still spawns the cover task.
- **Target and watch as claims**: decide together with standalone suppression and the CQB watch (`command_ownership.md` §4.4).
- **Folding in `bcombat_fire_stopped` and the stance tags**: when fire and throw become activities.
- **Renaming `task_rejoin`.**

**The decision log (commit 3, the H2 slice).**
- `bcombat_owner` gets `"log"`: the last 10 transitions as `[time, activity, phase, trigger, outcome, reason]`.
- It is always recorded, since transitions are rare (a few per cover move), printed at a new debug level 70 (ownership), and its last entry shows in the dev overlay. It replaces `bcombat_debug_cover_stop`.
- Transitions:
  - *requested*, with the trigger (incoming fire or an explicit request, passed in by `evasive_cover`)
  - *moving*
  - *abandoned*, with the wait condition that ended the move
  - *holding*, with the hold length
  - *released*, with the hold condition that failed and the command issued: `doFollow` anchor, `doMove` prior move, `doFollow` leader, or none
  - *retained*, once per hold, with the ineligibility (unconscious, `PATH` lock, dead leader…)

**A mission stop during a hold (commit 4, behaviour).**

*Engine facts* (VR probe `test_probe_cmdchanged`, not committed; two concurrent copies with identical event sequences):
- `CommandChanged` is a **group** EH on 2.22, with params `[group, newCommand]`. Adding it to a unit fails with "Unknown enum value". It does not say which member changed.
- It fires one frame after the command, not inside the command call. Command names seen: `"STOP"`, `"MOVE"`, `"JOIN"` (formation, `doFollow`) and `"NO CMD"`.
  - *Correction (commit 4)*: the first event can fire inside the command call. In O4's first run, `task_rejoin`'s own `doFollow`, issued from unscheduled code, ran the handler before the `doFollow` returned.
- A `STOP` issued to a soldier already in `STOP`, by `doStop` or by the leader radio's `commandStop`, fires `"NO CMD"` and then `"STOP"` in consecutive frames. In the `"NO CMD"` frame the soldier's `currentCommand` is `""`. A repeated `doMove` does the same with `"MOVE"`.
- bCombat's own commands fire it too (the arrival `doStop`, the rejoin `doFollow`).
- A leader-radio `commandStop` during a hold is overridden as well, 3.2 s later in both copies. The mission `doStop` case was overridden 4.5 and 7.6 s later.
- *Found in commit 4 (probe, two copies)*: a `doStop` issued on the server to a soldier local to HC1 does nothing. The command stays as it was, and no event fires on HC1. A mission has to command a soldier on the machine where it is local.

*Design*:
- When a soldier starts a hold, its group gets one `CommandChanged` handler on this machine. It is installed once per group and exits early when no member holds.
- On an event, the handler flags a hold as *superseded* when all three are true:
  - the member is local and holds a cover `STOP`
  - its `currentCommand` is no longer `"STOP"`
  - bCombat did not issue the claim's command in the last 3 frames
- The handler only sets the flag. B6 warns that issuing commands from this EH once crashed the engine.
- The next `task_rejoin` releases a superseded hold without any command, and logs who took over.
- Polling already releases, without a command, a hold whose command changed to anything other than `STOP` (`task.sqf:815-820`). So the flag changes only the case of a repeated `STOP`.
- *Verify* in this commit:
  - that the handler fires on an HC for that HC's groups (a `--hc` test). *Confirmed*: `test_hc_locality`.
  - that it fires for player-led groups on the player's machine (manual playtest). *Still open.*
- *As built*, the handler releases the hold itself rather than flagging it. See commit 4's deviations above.

**Tests.**
- **Commit 2**:
  - Tests that read or fabricate the handoff move to the API with unchanged assertions:
    - `test_tasks` (501–603)
    - `test_task_invariants` (Lead1, Lead2a–d, Lead7)
    - `test_phase2_cover_stance` (407–409, 750–805)
    - `test_t9_suppression` (713, 726)
    - `test_perception` (137)
    - `test_combat_stress` (139–182)
    - `initiative_helpers` (47)
    - `test_evasive_cover` (71)
  - A helper, `BCT_fakeCoverHold`, builds a hold through the API.
  - `test_hc_locality` asserts that the record is gone on the departing machine.
  - `test_hc_locality` gains a locality transfer during the moving phase and one during the holding phase, recording what the new owner sees. If a soldier is stranded in `STOP`, that is a defect for its own commit. *Result*: none is (`command_ownership.md` §4.6).
- **Commit 3**: `test_task_invariants` asserts log entries:
  - requested → moving → holding → released ("expired") in Lead7 (*done in a new Lead2e*)
  - released ("out of scope") in Lead2c/2d
  - retained (`PATH` lock) in Lead2a
- **Commit 4**, new cases (*done*: `test_ownership` O1–O4 and a `test_hc_locality` section):
  - a mission `doStop` during a hold survives past the hold's expiry (fails today)
  - a leader-radio `commandStop` during a hold survives
  - the `doMove` control case (`command_ownership.md` §4.3) still passes
  - bCombat's own new cover move from a hold is not mistaken for a supersession
  - an HC case for the handler's locality

**Verification.**
- **Commits 1–3**:
  - the full suite at `--hc -j auto --repeat 10`, with zero RPT errors
  - `ab --base master --head . -k bench_evasive`, where the scripted scenarios must be identical to `master`. *Correction (commit 2)*: they are not deterministic (hold lengths and engine timing vary), so the bar is an A/A run at the same `--repeat`: categorical outcomes identical, timing deltas within the A/A spread
  - a grep showing no production read of the three old variables outside `owner.sqf`
- **Commit 4**:
  - the new tests at `--repeat 10`
  - the full suite
  - `ab`, expecting no difference, because no benchmark issues mission stops. *Result*: as expected (commit 4 above).

**Risks.**
- **A wrong window in the mapping** would change behaviour without failing loudly. The guards are the field-for-field mapping, the call-site table above, and the exact parity of the scripted benchmarks.
- **Commit 4 depends on a group EH** whose behaviour on HCs and player machines is not yet confirmed. *Update*: HCs are confirmed by `test_hc_locality`; player machines still need the playtest.

**Size.**
- Commit 1: S.
- Commit 2: M. One new file of about 150 lines, about 30 call sites, about 10 test files.
- Commit 3: S.
- Commit 4: S–M.

##### B3a step 2: implementation plan (December 2026)

Planning pass on `b3a_step1` @ `c75aa1b`; line references are to that commit. Branch `b3a_step2`, cut from `b3a_step1`.

**Goal.** After step 1 the owner knows what bCombat holds on a soldier, but each side system still decides for itself whether bCombat is busy with the soldier. Each checks its own mix of `!has_task`, `!is_stopped`, a hold check made by the site or its caller, `bcombat_investigate_until` and `bcombat_lof_suppress_until` (`command_ownership.md` §2.2). Step 2 puts that question to the owner. A new claimant (A4, A5, A8, A10) then registers once with the owner, and every side system respects it without being edited.

**Commits** (both mechanical):
1. **The owner's admission rule.** `bcombat_fnc_owner_may_act [_unit, _priority, _resource]` (`owner.sqf`) answers one question: is bCombat already acting on this soldier in a way that `_priority` may not interrupt?
   - The rule is the registry's: a running task at the same or a higher priority is in the way. One task runs per soldier and holds everything it touches, so the resource does not matter to it.
   - With `_resource`, an activity that holds the resource beyond any task is in the way too:
     - `"move"`: the cover hold (the `"move"` claim) and a hearing scout (`bcombat_investigate_until`)
     - `"fire"`: a running suppressive burst (`bcombat_lof_suppress_until`)
     - `"watch"`, `"stance"`: nothing beyond a task (see the decisions below)
   - It issues nothing and ends nothing. The mission and engine guards (`is_ai_unit`, `can_reposition`, `is_command_busy`) stay with the callers. A caller that issues its own commands still ends a lower task first (`task_yield_initiative`).
   - It replaces `task_check_priority` in `task_set`, `throw_is_ready` and `evasive_cover`, so tasks and side systems share one rule. `task_set` still spawns the task.
   - Two side priorities sit next to the task priorities. `bcombat_owner_prio_background` equals the initiative priority, so it yields to every task. `bcombat_owner_prio_reaction` is one above, so it yields only to reactive tasks, as `has_reactive_task` does.
   - Call sites:

     | Site | Today | After (priority, resource) |
     | --- | --- | --- |
     | `unstuck_unit`, `try_chase_target` | `!is_stopped`, `!has_task`, not investigating; the maintenance tick skips both during a hold | background, `"move"`; the tick's hold check goes |
     | `move_team` followers | `!has_task`, `!is_stopped`, no hold, not investigating | background, `"move"` |
     | `fall_into_formation` | `!is_stopped`, `!has_task`, not investigating; its caller skips holds | background, `"move"` |
     | `fast_move` | `!has_task`, `!is_stopped` | background, `"stance"` |
     | `investigate` (scouts) | `!has_task`, no hold, `!is_stopped`, not investigating | background, `"move"` |
     | CQB scan and watch (`cqb.sqf:24`, `87`) | `!has_reactive_task`; `!has_task` | reaction and background, `"watch"` |
     | `reveal` watch (`geometry.sqf:232`) | `!has_task` | background, `"watch"` |
     | standalone suppression (`react_return_fire`) | `!has_reactive_task`, no burst running | reaction, `"fire"` |
     | `initiative_can_shift`, `initiative_can_handback` | `!_holdingCover`, passed in from the tick | initiative and background, `"move"`. The handback restarts the engine's attack, which moves the soldier |

   - Equivalence:
     - `is_stopped` implies `has_task`.
     - Priorities are whole numbers, so "a task at priority 1 or more" is `has_reactive_task`.
     - Each hold check a caller made is now made inside, in the same tick.
   - *Implemented* as planned. **✅ Done.**
     - The CQB loop's fire dispatch keeps its `!has_reactive_task` pre-check: it starts a task, and `task_set` applies the rule itself.
     - `task_set` logs a refused request at debug level 6, as `task_check_priority` did. `throw_is_ready` keeps the `is_ai_unit` guard that `task_check_priority` carried; `task_set` and `evasive_cover` check it already.
     - `initiative_can_shift` and `initiative_can_handback` lost their `_holdingCover` parameter. `initiative_try` keeps it, for the one `STOP` it may act from.
     - Tests: `test_tasks` §1 and `test_smoke_init` use `owner_may_act`. `test_ownership` O6 checks seven holder cases (idle, an initiative, a reactive and a cover task, the cover hold, a scout, a burst) against `"move"`, `"fire"` and `"watch"` at both side priorities, plus a task request. `test_initiative` builds a real hold for the shift and handback cases.
     - Verified: the full suite at `--hc -j auto` passed apart from `test_t9_suppression` V08, the known flake. V08 alone at `--repeat 10` passed 8 of 10, its rate on the previous commit (2 failures in 10 suite copies). No RPT errors; `test_hc_locality` passed.
2. **The hearing scout on the record.** `bcombat_investigate_until` becomes the record's `"scout"` entry: `until` (20 s, as today) and the trigger.
   - The scout claims no command. Its `doMove` is the engine's to finish, and a subordinate returns to formation by itself after it (§2.2). So the scout holds the soldier's movement by time only, and releases nothing.
   - Decision log: *moving* (`doMove`, with the distance) and *released* ("expired"). The maintenance tick drops an ended scout, and the record is dropped once every entry is empty.
   - Readers: `owner_may_act` (`"move"`) and `initiative_try`, through `bcombat_fnc_scout_active`. Locality loss drops the scout with the record.
   - *Implemented* as planned. **✅ Done.**
     - `owner.sqf` gained `scout_begin` (called by `investigate` where it set `bcombat_investigate_until`), `scout_active` and `scout_expire`. `scout_active` reads the time itself, so the hold ends at 20 s whether or not the entry has been dropped yet.
     - The maintenance tick calls `scout_expire` for each soldier it handles (`is_ai_unit`). A soldier it skips keeps an ended entry, which holds nothing, until the tick handles it again or locality loss drops the record.
     - `owner_compact` drops the record once every entry is empty, so a new entry needs no change there.
     - Tests: `test_ownership` O7 runs a real `investigate` and checks the two scouts, the 20 s hold (`"move"` held, `"watch"` free), the *moving* entry with its distance, and the tick's drop with the *released* entry. O6's scout case uses `scout_begin` and `scout_expire`. `test_waypointless_movement` and `test_mission_compat` read the scout through `scout_active`. `test_combat_stress`'s idle-record sweep allows a scout's entry and nothing else.
     - Verified: the full suite at `--hc -j auto` passed. At `--hc -j 1 --repeat 10` all 10 copies passed, every test 10 of 10 (`test_t9_suppression` included). No RPT errors; `test_hc_locality` passed.
   - *Review fixes* (branch review after commit 2):
     - `scout_expire` and `scout_begin` run atomically (`canSuspend` → `CBA_fnc_directCall`). The maintenance tick is scheduled: a scout begun between its "has the hold ended" check and the drop was dropped with the ended one, and the soldier lost its hold.
     - `scout_begin` first drops an ended scout that the tick has not reached, logging its *released* entry. The investigate cooldown (15 s) is shorter than the hold (20 s), so the log could show two *moving* entries in a row.
     - The developer overlay reads the cover's newest log entry (`owner_log_last` takes an optional activity), so a scout's entry no longer hides why a cover `STOP` is kept.
     - The new functions take typed `params`. `command_ownership.md` §5 now lists the §2.2 rows that stay outside the owner by design (the inventory check below).
     - Tests: `test_ownership` O6 sends a soldier to scout again over an ended scout, and reads a cover entry behind the scout's with `owner_log_last`.

**Decisions on the rest of step 2's scope.**
- **Target and watch stay fire-and-forget, not claims.**
  - The engine rewrites both all the time (auto-targeting, formation watch sectors), so a recorded value cannot tell a supersession from the engine's own update.
  - Releasing them when an activity ends would add `doWatch objNull` or `doTarget objNull` commands, which change play (`command_ownership.md` §4.4).
  - Their writers outside a task ask the owner, as `"watch"`.
- **The suppressive burst stays with its machinery** (`bcombat_suppress_burst`, `bcombat_lof_suppress_until`, the burst and LOF PFHs). Its state is shared with the fire task and retired by one primitive, `lof_retire_suppress`. The owner reads it as holding `"fire"`.
- **Fire and throw are activities through the registry.** A running task holds every resource at its priority (`owner_may_act`).
  - Their engine state ends with the task (the cleanups, `stop_clear`), except the burst above and the LOF inhibit. The inhibit is a safety veto that never starts an action, with its own release paths (the LOF PFH, `lof_watch_stop`, the maintenance self-heal). So neither needs a claim on the record.
  - `bcombat_fire_stopped` is read only while its task runs (`is_stopped`), and stays where it is.
  - Phased fire and throw activities are left to B4, whose arbiter needs them.
- **The stance tags stay** (`bcombat_stance`, `bcombat_peek_stance`, `bcombat_evasive_cover`). They already work as ownership tags, and the stance resolver runs in the per-frame suppression path. Folding them in is left for a later step.
- **Suppression's reflexes keep their own gates.** The evasive rolls and the prone drop run alongside any task, and already defer to the cover activity through the owner's queries (`owner_holds`, `cover_moving`).
- **`task_rejoin` keeps its name.** It still describes what it does (the hand-back to formation), and about 30 test call sites use it.

**Tests.**
- Commit 1:
  - `test_tasks` §1 asserts the priority rule through `owner_may_act`.
  - A new `test_ownership` section, O6, checks each holder against each resource at both side priorities: a task at each priority, the cover hold, a scout and a burst. Nothing holds `"watch"`.
  - `test_initiative` builds a real hold for the shift and handback cases instead of passing the flag.
- Commit 2:
  - O7 in `test_ownership` sends a real scout (`investigate`) and checks the hold, the log entries, and the drop after expiry.
  - `test_waypointless_movement` and `test_mission_compat` read the scout through the API.
  - `test_combat_stress`'s idle-record sweep allows a scout's entry.

**Verification.**
- Each commit: the full suite at `--hc -j auto`, with zero RPT errors and `test_hc_locality` passing.
- After commit 2: the full suite at `--hc --repeat 10`, and `ab --base master --head . -k bench_evasive --repeat 3`. Categorical outcomes must be identical and timings within the A/A spread.
- *Done*, on `e24691d` (the review fixes included):
  - The full suite at `--hc -j auto` passed with no RPT errors, and `test_hc_locality` passed. Commit 2's `--repeat 10` run is recorded above. `test_ownership` passed 10 of 10 again after the review fixes.
  - The A/B ran against `b3a_step1`, not `master`. `master` lacks step 1, which had its own A/B against `master` (above). There were four runs (18 repeats per build, 72 trials per scenario) and an A/A run of `b3a_step1` (3 repeats).
  - The other seven scripted scenarios have identical categorical outcomes, with timing deltas within ±0.1 s (the A/A run's largest was 0.13 s). The ordered move's other categorical outcomes match too. The live duel's deltas are within its run-to-run spread: 1.0 fewer subject shots, against 2.6 fewer in the A/A run. Its end stance was CROUCH×72, against CROUCH×68, STAND×3 and PRONE×1.
  - `ordered_move_into_shelter_pass` reachedOrder read lower on step 2 in five of six runs, two probe runs included: 0.75 against 0.84 over 120 trials per build (per-repeat permutation p = 0.13). That is inside its spread on `master` (0.67–1.00, step 1 above). A temporary probe in the bench (not committed) traced every trial on both builds:
    - Both builds ran the same sequence at every release: 87 of the 96 traced trials, 44 on `b3a_step1` and 43 on step 2 (in the rest the hold outlasted the 12 s window). The soldier moved to cover, held, and was released with `doMove prior move`. At the same `time`, `unstuck_unit` then found it at rest (velocity 0, `currentCommand` already `MOVE`, the plan still `DoNotPlan`) and ordered it to follow itself (`JOIN`). The soldier never resumed the order, on either build.
    - So reachedOrder only tells where the soldier stopped at the cover spot. In the probe run that logged it, that was 1.20 m from the goal on `b3a_step1` and 1.21 m on step 2 (24 trials each), against the metric's 1.5 m threshold. `moved` matches as well: 4.055 m against 4.063 m over 120 trials.
    - Step 2 changes no decision on this path. It does add scheduled work to the maintenance tick, which can shift frame timing: unstuck and chase now run their owner check during a hold, and `scout_expire` runs every tick.
  - The cancelled hand-back is pre-existing (`master` runs the tick in the same order). Fixing it changes behaviour, so it is not part of this mechanical step. It is recorded under C5, and fixed narrowly on branch `handback_survives_unstuck`.

**Outside review (December 2026, on `handback_survives_unstuck`).** A second agent reviewed steps 1–2 and the C5 fix (R1–R8). Acted on:
- R4: the developer overlay's label read only the cover's log, so a scout never showed. It now shows the newest entry of any activity and still uses the cover's own entry to explain a `STOP` (`debug.sqf`). O7 checks the label.
- R2: `task_move_to_cover_cleanup` issued its `doStop` and the owner note in two steps, unlike the arrival. They are now one `isNil` section, so an order given between them cannot be taken for bCombat's `STOP`. Mechanical: no test can hit the gap.
- R1, *does firing from a hold end it as a "new order"?* Probed (temporary VR test, not committed), then pinned by `test_ownership` O8. `doFire`, `doTarget`, a bCombat fire task (admitted from the hold) and standalone `suppress`, in YELLOW and RED on a formation member, and `doTarget` in RED on a leader holding on its way to an ordered move: `currentCommand` stays bCombat's `STOP`, no `CommandChanged` fires, the soldier fires from cover (10–30 rounds) and the hold ends by expiry with the right hand-back. The exception is ATTACK in RED. The engine's own group attack can replace the `STOP` before expiry (leader and member switch in the same frame), and on a leader so can a `doFire`, which bCombat's fire task issues (3 of 10 O8 copies). The handler then ends the hold as "new order" and issues nothing, so the soldier is in `ATTACK`, not in a `STOP` bCombat no longer owns. Kept as is: it is the engine's order, and re-asserting the `STOP` would fight it.
  - *Should the leader resume its ordered move?* The user asked for it; a version that re-issued `doMove prior move` on ATTACK was tried and reverted. A probe without any cover move showed that the engine itself drops a RED leader's `doMove` for `ATTACK` once it knows an enemy (reveal alone, `doTarget` or `doFire`; a `doMove` re-issued 0.5 s later did not take). With the resume, the leader went back to `ATTACK` and stayed about 25 m from its goal in 9 of 10 copies. So bCombat matches vanilla here; see `command_ownership.md` §4.7.
- Not acted on, by the user's choice: R3 and R5.2 (both older than this branch).

**Inventory check.** After step 2, §2.2's rows split in two:
- the ones that ask the owner: every side system above
- the ones that stay outside by design: the vanilla FSM fallback, knowledge (`reveal`), group escalation, skills, unit setup, the LOF inhibit (a veto), and the suppression reflexes and stance writers (above)

**Size.** Commit 1: S–M, about 12 sites and 6 test files. Commit 2: S.

##### B3b. Scheduler: CBA state machine / time-sliced PFH — ★★ · L · Med (was the original B3)

**Status: ⏳ Deferred until it has evidence.** `gameplay_modernisation_roadmap.md` (*Spread background work across frames*) sets the bar: a common scheduler earns its complexity only if it improves slow frames or response latency under load. First spread the existing work, then measure with H5. If B3b goes ahead, B3a's activities become its states; it does not need its own ownership model.

The original proposal, kept for reference:
- **Replaces**: spawned task scripts with `waitUntil` loops (`task.sqf`), spawned CQB loops (`cqb.sqf`), the 3 s `while {true}` sweep (`maintenance.sqf:231-244`) and, eventually, the suppression and LOF PFHs.
- **Shape**: CBA's state machine (`cba_statemachine` ships with CBA, already a dependency, and is present in the test harness) ticks a list of local, in-detail-range AI, a few units per frame. States: `Idle`, `Engage`, `Evade`, `Fight`, `Hold`, `Throw`, `SmokeDash`, `Rejoin`. Transitions come from the arbiter (B4) and from events (B1/B2/B6) that set flags consumed on the next tick.
- **Wins**: no scheduler latency (C2); one owner per unit (T3's goal, finished); deterministic order; trivially time-sliced (T11's goal); one place to save, restore and debug state.
- **Migration**: wrap existing task bodies as states one at a time. `task_fire` first, since it is the largest; then cover; then throw.
- **Fold in the CQB radar**: its `nearEntities` + `knowsAbout` filter (`cqb.sqf:114-144`) becomes a `targets [true, r]` / `targetsQuery` read inside the tick, with no spawned loop.

#### B4. Situation snapshot + utility arbiter — ★★★ · L · Med

**Cover comparison released in 1.25.** See [implementation plan §1](cover_decision_implementation_plan.md). The wider arbiter remains open. [§5](#5-one-possible-sequencing) updates the original proposal below.

**Implemented on the branch, 12 December.** The adapter reads one situation, proposes postures without writing them, and passes Stay, Continue, Press and eligible destinations through the same comparison. The planner still owns explicit orders. An anchored search uses a bound derived from the score terms (up to 74 Fight or 69 Evade at full drive). Full Stay at 75 skips collection. Without destination finalists, skip lane and stance checks only if no rival can overtake the current best score or win an earlier tie. The debug record marks these unmeasured bonuses as `unneeded` and awards zero engagement credit. A low Stay at 65 can still lose to a sheltered move. A compatible non-hit reaction can reuse Stay or Continue for up to one second after a single protection probe. Stay refreshes the duck window only. A hit reopens the ordinary throttle after any result and respects a future movement cooldown. An explicit request can stay only at a height the soldier already occupies. Only an admitted move reserves a spot. L30 debug adds the winner, runner-up, unrounded terms, budget use, source and actual dispatch to the five legacy fields. Smoke, initiative, halt admission and other tasks retain their own policies.

**Second review.** In the new six-second `sheltered_fight_burst` fixture against `7344164` (`88f741de`), four repeats kept six Fight rankings per trial and full protection in both arms. Engagement checks fell from six to zero. Mean adapter time was 1.15 ms in both arms.

**Review comparison.** The six-second `sheltered_burst` fixture repeatedly calls the cover adapter with a protected subject. Four repeats against `c45716f` (`8afe13b1`, 16 trials per build) reduced mean collections from 6 to 0 and rankings from 46 to 6.56, with protection throughout. Mean adapter cost fell from 1.20 to 0.89 ms. The A/A check (`aeb592e5`) gave 0.78 ms on both arms. Use the operation counts for reproducibility. Master uses a different path and remained faster (0.07 vs 0.38 ms in the single `29bc979d` run).

Extraction `cb10066` matched the input in four focused VR tests. On the two-wall fixture both measured 0.90 ms per solve, two route and two stance probes. The scripted score pairs stayed (−18,44), (40,30), (−80,44), (33,53). The new tests include the low Stay 65 versus sheltered move 69, low cover 35 + 15 beating Press 38 and blind cover 41, and the best cheap route surviving the four-check cap. See A7 for route checks.

**Scoring checks.** `test_cover_decide`, `test_cover_intents`, `test_cover_path` and `test_evasive_cover` passed 10/10 each (081cd44a). The six-repeat comparison `6a2ba603` from `51210bc` to the working build of `a268fbd` included halt, advance and evasion. Loose-pass final low posture stayed at 0.88 and protected fraction at 0.79. Mean time to protection went from 3.31 to 3.37 s. The same-ref run `213d1df4` moved final low posture from 0.83 to 0.92. Normal advance was 54.31 → 52.22 m. Under heavy attack `wLostSec` rose from 1.18 to 4.12 s while advance rose from 12.46 to 14.46 m. Even a separate same-ref heavy run (`b43f70e6`) moved lost time from 1.46 to 3.38 s. Watch lost time and idle posture in play. The [handoff](cover_decision_implementation_plan.md) lists report locations and final master checks.

**Original proposal and development history.**

- Build a per-unit **snapshot** once per decision: threat anchors (knowledge or A3 bearing), exposure tier (T9 `classify_cover`), suppression, alertness (D1), ammo and reload state, orders and leash (A5), cover availability (cached, A11), buddy status.
- Score the candidate actions (Engage-from-here, Evade, SmokeDash, Fight-reposition, Hold, Throw frag, Rejoin) with readable utility curves, plus **hysteresis** (stay with the current action unless another beats it by a margin).
- This replaces the ordered chain in `bullet_incoming` and makes "why smoke vs cover?" a single explicit, logged decision (H2).
- Keep it small: about 7 actions × a handful of curves. Avoid an ECS or a generic AI framework.
- **First concrete driver (December 2026):** **A12** (cover during engine `ATTACK`: comparing *continue advancing / fight from here* against forward Fight cover along the attack axis and lateral/rear Evade cover, driven by D1's suppression/alertness split + D6 temperament + hysteresis). Rather than building B4 abstractly up front, build its utility model around A12 + A4 once D1 lands.
- **Started (December 2026, A12 part 2):** `lib/utility.sqf` holds the first slice: one scored cover decision in `bcombat_fnc_cover_score`'s units for every soldier under fire, with the soldier's state as inputs rather than separate code paths (Cedric: "a flatter but smarter decision"). See A12 part 2 for the curves. What B4 still has to fold in: halt cover (A5), initiative (E6), smoke (A6) and throws.

#### B5. Network-free hearing & explosions — ★★ · M · Med (*verify*)
- **Today**: each shot from a local shooter → `CBA_fnc_globalEvent` → every machine, including pure-player clients that own no AI, runs `nearEntities` (`event_handlers.sqf:85-96`, `hearing.sqf:10-16`).
- **Proposal**: the `Fired`/`FiredMan` EH also triggers on machines where the shooter is **remote**. ACE's `ace_firedPlayerNonLocal` events rely on exactly this. So each AI-owning machine (server, HCs) can process every shot locally against **its own** local AI, with **zero network traffic**, and clients without local AI skip the work. For explosions, use the receiver-local `AmmoExplodedNear` (2.22) on AI units instead of the projectile `Explode` EH + global relay + `Deleted` fallback.
- **Verify**: projectile and EH delivery for distant remote shooters on HCs (network bubble). If they are not delivered beyond some range, keep a targeted relay (T11 idea) only for that gap.
- Also: loudness from `CfgAmmo` `audibleFire` × muzzle coefficients instead of `bulletspeed > 360` (T11). Respect `disableAI "HEARING"` (G1). Consider `FiredNear` (≤ ~69 m, engine-native) for the close-range bucket.

#### B6. `CommandChanged`-driven order awareness — ★★ · S–M · Med
- `CommandChanged` fires when a unit's command changes. Use it to detect player orders, mission `doStop`, engine re-plans and "the leader moved on" **at the moment they happen**, instead of polling `task_cover_order_intact` in loops (`task.sqf:853-861`) and in the maintenance rejoin.
  - *Correction (VR probe, December 2026)*: it is a **group** EH with params `[group, newCommand]`, not a unit EH, and it does not name the unit. B3a step 1's plan lists the full probe results.
  - *First use (B3a step 1, commit 4)*: a new order from anyone else ends bCombat's cover hold at once (`lib/owner.sqf`). The handler issues no commands.
  - *Also in 1.25* the handler cancels a pending reactive reconsideration once the soldier leaves the engine attack. See `bcombat_fnc_cover_retry_schedule` and `bcombat_fnc_owner_on_command_changed`.
  - *Verify*: whether it also fires when only `expectedDestination` changes.
- Defer any command *issued* from inside the EH to the next frame. 2.22 fixed a crash caused by issuing AI commands from this EH, which shows it is fragile.

#### B7. State object, compile pipeline, function finality — ★ (DX) · M · High
- **State**: one per-unit `HashMap` (or `createHashMapObject`, present in 2.22) stored under a single variable. It holds controller state, snapshot cache, cover reservation and timers, which collapses most of the ~60 `bcombat_*` keys. Locality cleanup (`unit.sqf:117-166`) becomes one `setVariable [..., nil]`.
- **Compile**: HEMTT already emits `.sqfc`, but `call compile preprocessFileLineNumbers` ignores it. Use `compileScript` (present; *verify* it picks up `.sqfc`) to load bytecode, and consider CBA-style `PREP` or `compileFinal` so `bcombat_fnc_*` cannot be overwritten by mission scripts (integrity and security).
- **Profiling**: `diag_codePerformance` harness for hot paths (H5).

---

### Theme C — Movement responsiveness

#### C1. Fire-pause rethink ("stop to shoot only when it pays") — ★★★ · M · High
**Status: ✅ Released in 1.23.** §8 Q2 answered: build the recommendation (role split, pause only from cover, scale by the mission's speed mode) and playtest it. Plan and results below.

- **Today**: almost any engagement within 250 m ahead triggers `forceSpeed 0` (`task.sqf:604-650` at 1.22). A squad advancing into contact stops repeatedly.
- **Proposal**:
  - **Group moving to a waypoint and unit not the overwatch MG** → no pause for targets beyond ~50 m. Shoot on the move: the engine handles tactical-pace firing. Short pause (≤ 1.5 s, one burst) only if the target is close and visible.
  - **Unit exposed and Fight cover within ~6 m along or near its path** → step there first, *then* pause (ties to A4/E1).
  - **Overwatch/MG role** → keep long pauses, now bounded by leader distance (existing) and by the "buddy covering" signal from A8.
  - **Halted group** → no `forceSpeed` needed. The soldier is in Hold posture already.
- Decide together with B2 how vanilla `Stop_to_fire` is handled.

**C1: implementation plan (December 2026).**

- **Audit (checked at 1.22, before planning).** The pause is `bcombat_fnc_task_fire_engage` (`task.sqf:604-654`): any *visible* direct engagement stops the soldier with `forceSpeed 0` if it can reposition and almost any condition holds (slower than 3 m/s, assigned target, closer than 25 m, hidden, target within 75° of its facing, or within 250 m while near its formation leader). Riflemen 3 s (hard end 5–10 s), MGs 10–20 s (hard end 20–50 s), plus the optional MG overwatch. **But the roadmap's premise is partly wrong**: the commonest source of fire tasks, the danger queue's open-fire (`fsm.sqf:272-307`), skips a soldier whose `currentCommand` is `"MOVE"` unless the target is closer than 50 m (`is_command_busy [_unit, true]`), and every member of a squad on a MOVE waypoint reads `"MOVE"` (probe below). So a squad advancing into a contact that does not fire back is never paused by bCombat. The pause reaches a squad on the move through the reactions to incoming fire, which do not check for MOVE: return fire (`react_return_fire`, mode 2), return fire on a hit (`eh_hit`), squadmates' watch-six (`react_watch_six`), the CQB radar, and danger engagements inside 50 m.
- **Probe (VR, December 2026, temporary `test_probe_c1`).** A six-man AI squad on a MOVE waypoint 400 m north, COMBAT/YELLOW, with an armed, hold-fire, invulnerable enemy 180 m ahead, sampled every second for 40 s:
  - Every member read `currentCommand "MOVE"`; members `FORMATION PLANNED` with the slot 0–40 m away, the leader `LEADER PLANNED` with the waypoint's distance. A member waiting for the formation read `FORMATION PLANNED` with its slot 0–2 m away.
  - bCombat started no fire task in any run, yet the squad fired 145–223 rounds: the engine engaged on its own.
  - The squad stood still in 62–79 % of samples and advanced 24–45 m in 40 s, about the same with bCombat off (24–26 m, 79–81 % still) as on (30–33 m, 70–75 %). Without any enemy it still stood 54 % of the time (61.6 m): the native Formation FSM's COMBAT bounding. So in this scene the stall is the engine's, not bCombat's.
  - With bCombat off, members switched to `currentCommand "ATTACK"` with `expectedDestination` 0 m away and stood.
- **What C1 changes**, for a soldier **on the move** only (moving at 1 m/s or more, or with an engine-planned destination, `LEADER PLANNED`/`LEADER DIRECT`/`FORMATION PLANNED`, more than 5 m away; new `bcombat_fnc_is_on_the_move`, `lib/movement.sqf`). A soldier standing still keeps today's pause: it loses no ground, and the pause keeps it from wandering off mid-burst. The kind of pause is decided when the pause would start (`bcombat_fnc_fire_pause_kind`, `lib/task.sqf`) and read from the group's speed mode, which bCombat only reads:
  - `LIMITED`: today's pause (a deliberate advance).
  - `FULL`: no pause; the soldier fires on the move (a hurried advance).
  - `NORMAL` (the default): a support weapon (an MG, or every soldier when *Overwatch Eligible Units* is "All units") keeps today's pause and overwatch. A rifleman pauses fully only if it is in cover against the target (`unit_in_cover`), pauses for one burst (`bcombat_fire_pause_short`, 1.5 s; hard end 2.5 s) if the target is closer than `bcombat_fire_pause_close` (50 m) and it has not burst in the last `bcombat_fire_pause_short_gap` (6 s), and otherwise keeps moving and fires on the move.
- **Not in C1, and why.**
  - *Stepping to a fighting position first.* The only move bCombat has is `task_move_to_cover`, which turns targeting off for the run (C2): a step there in the middle of an engagement would blind the soldier. Left to A4 (Fight cover) and C2. In COMBAT the native Formation FSM already moves formation members cover to cover, and the pause no longer freezes them in the open.
  - *The halted group.* Its soldiers are not on the move, so they keep today's pause.
- **Guards.** Unchanged: the pause still needs `can_reposition` and `may_open_fire`, saves and restores the speed through `bcombat_stop_ai_state`, and ends on every existing exit path. Only the decision changes; no new command site.
- **Tests.** New `test_fire_pause`: the on-the-move predicate, and for a soldier on the move against a visible enemy: no pause in the open beyond 50 m (and it keeps walking), a short pause inside 50 m that ends by itself, a full pause behind cover, a full pause for an MG, LIMITED → full, FULL → none even close, a soldier standing still → full; the speed cap restored each time.
- **Benchmark.** New `bench_advance`: a six-man squad on a MOVE waypoint advancing on an enemy fire team that fires back from behind low walls 200 m away, past scattered cover, at NORMAL, LIMITED and FULL, invulnerable, plus a NORMAL run with damage. Metrics: advance, still and paused fractions, rounds, exposure, exposed-and-still, idle, and survivors in the damage run.

**C1: implemented (December 2026).** As planned, with one addition and one item left out:

- **Added: a gap after a burst.** Inside 50 m the danger queue starts a new fire task on a soldier on the move as soon as the last one ends, and each new task chose "short" again, so bursts chained into a near-standing halt. After a burst the soldier now fires on the move for `bcombat_fire_pause_short_gap` (6 s) before it may burst again (unit variable `bcombat_fire_short_time`, local, not carried across a locality change: a transferred soldier may burst at once).
- **Left out: vanilla `Stop_to_fire`.** bCombat's `fsmDanger` override still replaces vanilla `danger.fsm`, so it does not run. It is B2's to decide when the override goes.
- **Tests.** `test_fire_pause` passed 10 copies in parallel (10/10), and the full `--hc -j auto` suite passed (30/30, zero script errors, `test_hc_locality` passed). The test checks what bCombat does: the pause kind, `forceSpeed 0`, the release, the gap and the restored speed. It only logs how far the soldier walked. In 1 run of 10 the engagement itself held a walking soldier for a few seconds (turning to the target, switching to COMBAT), so the walk is the benchmark's to measure. Across the ten runs the C1a soldier walked 1.9–12.7 m in the 4 s after the engagement started.
- **A/B against master** (`bench_advance`; 4 repeats × 2 trials, then the LIMITED control and the damage run again at 6 repeats × 2 trials, marked ²). Means, base → head:

  | Scenario | wPaused | wStill | wExposed | wExpStill | wAdvance (m) | wShots | eShots | Survivors W / E |
  | --- | --- | --- | --- | --- | --- | --- | --- | --- |
  | advance_normal | 0.07 → 0.04 | 0.60 → 0.58 | 0.31 → 0.33 | 0.20 → 0.19 | 56.5 → 54.3 | 17.2 → 15.4 | 9.8 → 10.1 | — |
  | advance_full | 0.07 → 0.02 | 0.57 → 0.53 | 0.36 → 0.26 | 0.24 → 0.15 | 68.3 → 68.5 | 19.8 → 11.3 | 21.1 → 12.5 | — |
  | advance_limited² (code path unchanged) | 0.09 → 0.07 | 0.61 → 0.62 | 0.33 → 0.30 | 0.21 → 0.19 | 53.3 → 50.9 | 13.9 → 16.9 | 9.1 → 9.0 | — |
  | advance_normal_damage² | 0.06 → 0.02 | 0.59 → 0.57 | 0.33 → 0.33 | 0.21 → 0.19 | 64.0 → 68.3 | 16.9 → 16.2 | 10.8 → 10.7 | 5.00 → 5.25 / 2.75 → 2.75 |

  - **Noise.** LIMITED runs the same code on both builds, yet its first run differed by +0.12 in exposure and −9 m in advance. The damage run's first pass showed +0.15 exposure and −16 m. At 12 trials it came out level. Differences below those sizes are noise.
  - **What changed.** Paused time fell by 40–70 % at NORMAL and to almost none at FULL. Exposure, exposed-and-still and survival did not get worse. At FULL the squad stood exposed less (0.24 → 0.15) and both sides fired fewer rounds. The squad fires on the move instead of stopping to trade fire, and west idle time rose slightly (0.29 → 0.35, inside noise). A mission that picks FULL is asking for that trade.
  - **What did not change.** West soldiers stand still in about 60 % of samples on both builds. As C1's probe found, nearly all of that is the native Formation FSM's COMBAT bounding, not bCombat. The advance distance is the engine's, and C1 does not move it.
- **Needs a playtest:** how a NORMAL squad advancing into contact feels with riflemen firing on the move, the close-range burst rhythm, whether MG overwatch still reads as covering fire, and player-led squads (a rifleman under a player no longer stops in the open beyond 50 m).

#### C2. Dispatch latency trim — ★★ · S · High

**Status: ⏳ Partly done (E6; the random sleep went in the Wave 1 sweep, released in 1.23).** The new peek walk (`task_peek`) keeps TARGET/AUTOTARGET on. Evade moves still disable them, because a `doTarget` right on arrival pulled a soldier back out of cover in a probe. A stalled engine attack is instead handed back later by E6's handback. Synchronous dispatch is still open. The Wave 1 sweep removed the `sleep (random 0.1)` and the duplicate eligibility check after it.

- Issue the first engine command (`doMove`, stance) **synchronously** in the unscheduled handler. Only the monitoring moves to a script or state. Remove `sleep (random 0.1)` (`task.sqf:1237` at 1.22). Poll at most per controller tick and stop sleeping in `waitUntil`.
- Stop disabling TARGET/AUTOTARGET and `doWatch objNull` during *Fight/Hold* moves. Keep it only for urgent Evade sprints, and even then `doWatch` the threat bearing so the soldier arrives already facing it.

#### C3. Short direct moves without pathfinding — ★★ · M · Low–Med (*experimental*)

**Status: ⚠️ Opt-in experimental, cover moves only, released in 1.23 (self-hosted Zeus playtest passed).** Setting `bcombat_allow_direct_hop` ("Experimental: Direct Cover Hops", Movement, default off). A prototype by another agent proved the mechanism (commits `7992fce`, `24b1f50`); the hardening, rubberbanding, and diagonal-corner passes below rebuilt it as a helper and closed its edge cases.

**Implemented** (`lib/hop.sqf`, wired into `task_move_to_cover`):
- *Dry run and start are separate.* `bcombat_fnc_hop_probe [unit, destAGL, gait, maxDist, corner]` changes nothing and returns a plan whose `why` is `""` or the reason it refuses. `bcombat_fnc_hop_start [unit, plan, arrive, ownMoveDest, onEnd]` probes a plan again (before entering unscheduled execution, so corner searches never hitch a frame) if it is older than 0.5 s or the soldier moved 0.3 m (0.65 m when age ≤ 0.25 s, avoiding redundant re-probes on moving snaps), and returns a record whose `result` the caller polls (`""` while running). `bcombat_fnc_hop_stop` ends a running hop. The optional `arrive` (`[code, args]`, run as `([unit] + args) call code` with each check on the last leg once the run has begun) is the caller's arrival test: true ends the hop as "arrived" wherever it is. The optional `ownMoveDest` lets a snapped cover `doMove` finish planning without tripping the new-order guard. The optional `onEnd` (`[code, args]`) runs synchronously inside `hop_end` right *before* `MOVE`/`PATH` are restored, letting the cover task issue arrival `doStop` or launch/fallback `doMove` atomically with no gap. The cover task is the only caller.
- *What the probe refuses* (each is a `why`, and the cover move's `doMove` log line names it as "no hop (…)"): setting off; remote, ineligible, in a vehicle or already hopping; `can_reposition` false; mission `ANIM` lock; damage or legs ≥ 0.5; mission stance `DOWN` (`UP` picks the upright gait, otherwise crouched); a mission speed cap below the gait's speed; any weapon but the rifle or pistol in hand; an animation state not `amov…`/`aidl…`; a skeleton without the run or stop state (`isClass` on the soldier's `moves` class, cached); distance outside 1.5–12 m (8 m before the extensions below); more than 1.2 m of climb; water; either end more than 0.35 m off the terrain (floors, piers, rocks); a `Building` roof over either end; a terrain step over 0.45 m per metre; a man on or within 0.8 m of the spot or in a 1.2 m wide lane to it; an object's Geometry box within 0.4 m (checked first; see *Object footprints* below) or a terrain-following 5-lane capsule (`[0, ±0.15, ±0.3]` m, split into 4 m ground-hugging sub-segments on legs > 4 m) at 0.3/0.8/1.3 m (and 1.7 m upright) hitting `GEOM` either way; downward rays at each metre (plus alternating ±0.25 m lateral edges every 2 m) finding something above 0.35 m; `cover_pos_clear` on the spot.
- *Running*: `disableAI MOVE, PATH, TARGET, AUTOTARGET` and `forceSpeed 20` (so the vanilla `Stop_to_fire` fallback cannot pin him and standalone callers never fight engine target turns) through `bcombat_hop_ai_state`; `setUnitPosWeak` the gait's stance; a CBA per-frame handler steers body heading to `(destDir - moveOff)` with `setDir` (420°/s while stationary, smoothed to 170°/s once running, 2°/8° dead band, never inside 1.0 m of a corner or 1.2 m of the spot once animating), starts the run once dead-on aligned (≤ 2° while stationary so `setDir` never overlaps the launch stride; ≤ 35° when already moving at ≥ 1.2 m/s, using `playMove` instead of `playMoveNow` when already in `moveL` to keep stride phase intact, and pre-queuing 1 extra cycle ahead on legs > 3.5 m so the queue never empties at the 1.6 s `AnimDone` boundary), and an `AnimDone` handler chains the cycle only when the current leg's run animation completes (never on prone/stand-up transitions, and braking instead of chaining another stride when already within `slide + 0.45` m of the final spot). `owner_may_act "move"`, `suppression_step` (forced prone/rolls), `suppression_refresh_stance`, `suppression_end`, and `peek_clear` all defer to `hop_active`. Every 0.08 s it checks eligibility, a wound (`!canMove`, damage or legs ≥ 0.5), a weapon change, a new order (a busy command; a `STOP`; `FORMATION PLANNED` after a `STOP`; a new or moved `MOVE`, ignoring `DoNotPlan` and destinations within 2 m of `ownMoveDest`; engine `ATTACK*` is *not* treated as an external order), a deadline, a run that has not entered an `mrun` state within 3.5 s, a directional stall (< 0.35 m closer to the current leg target `progDist` in 1.2 s), an overshoot, and the path ahead along actual travel heading `(getDir + moveOff)` up to `slide + 1.0` m (clamped to `_dist` / `_dist - 0.15` on last leg: water or a step; a man in a 1.2 m lane; the probe's cached Geometry boxes with 0.25 m body half-width; `GEOM` rays at 0.35/1.0 m and ±0.25 m).
- *Ending*: the caller's arrival test, when given, ends the hop first on the last leg (the cover move's is below). Otherwise arrival brakes one stop-slide plus half a frame of travel short of the spot (crouched 0.6 m, upright 0.85 m, plus `speed * (diag_deltaTime min 0.12) * 0.5`), or as soon as the soldier passes it within 1.2 m. Every ending plays the stop animation only if the run animation actually started (`animAt >= 0`) and `hop_may_brake` holds. On normal running endings (`runAt >= 0`, excluding emergency/preemption exits), `hop_end` enters a short braking-settle phase (`0.35–0.75 s`, exiting once velocity < 0.25 m/s) keeping `MOVE`/`PATH` off so Arma's path-follower cannot teleport the soldier back onto a stale pre-hop `MOVE` or `ATTACK` spline, then runs the caller's synchronous `_onEnd` handoff right *before* restoring `MOVE`, `PATH`, `TARGET`, `AUTOTARGET` and speed. On preemption, `task_move_to_cover_cleanup` issues `doStop` on an active cover `doMove` *before* `hop_stop` restores `MOVE`/`PATH`.
- *In the cover move*: a soldier already in cover near the spot by the task's arrival test does not hop (the `doMove` path arrives at once, as before hops). Against a placed enemy (`get_threat_anchor` within the cover-bearing precision threshold), the hop's arrival test ends it on the last leg within 2.2 m of the spot once `close_cover_probe` is blocked at his running height (1.0 m crouched, 1.45 m upright): the protection the next close pass checks before `evasive_cover` lets him stay. With no placed enemy (an uncertain fire bearing or no threat point) or behind low cover where running-height occlusion never holds, the hop runs onto the spot rather than braking early on a noisy bearing's edge or short of a low barrier. A hop that arrives (or stops short but in cover by the task's own arrival test) hands off synchronously inside `_hopOnEnd` (`doStop` for squad holds / prior-order holds, keeping ownership even if engine `ATTACK` stacks over the `STOP`). A new order (`result == "order"`) abandons the cover move as "order replaced" without `doStop`ping the new order. Any other ending hands over synchronously inside `_hopOnEnd` to `doMove` from where the soldier stands ("N m after hop (reason)"), staying crouched (`"Middle"`, recorded in `moveStance`) when ≤ 12 m remain and not prone (eliminating the ~1.4 s stand-up freeze in the open after a launch) and standing upright when > 12 m remain or starting from prone. After each hop wait, `_isCurrentTask` guards against Arma's asynchronous `terminate` from `task_clear` issuing an orphan `doMove`. Owner record fields `inHop`/`moveStance` keep `stance_set` from flipping a crouched hop or short post-launch run to `"Up"`; on arrival under active suppression, `task_move_to_cover_cleanup` keeps `"Middle"` instead of resetting to `"AUTO"`. On quiet arrival or preemption, cleanup releases `hopStance`/`moveStance` like the doMove's `"Up"`.
- *Locality*: `on_unit_local` ends a hop immediately without a brake on locality loss and keeps the snapshot on the departing machine, restoring it on return, as for the other machine-local overrides.

**Extensions** (Gemini's three, December 2026; `test_c3_hop_extensions`):
- *Longer hops and corners*: `bcombat_hop_max_dist` 8 → 12 m. When the straight line is blocked (`obstacle`, `low obstacle`), `bcombat_fnc_hop_corner` tries corner points beside it (at 0.3/0.5/0.7 of the line, including exact 45°-bend arc points plus 1–4 m offsets on either side), shortest path first, within 1.35× the straight length and a 75° turn (so sharp L-shaped doglegs stay on `doMove`). For bends ≥ 28° (when the skeleton has `Dfl`/`Dfr`), leg 0 runs diagonally (`Dfr`/`Dfl` at ±45°, same speed as `Df`) and transitions at 0.65 m before the vertex via native `InterpolateTo` into `Df` on leg 1, eliminating per-frame `setDir` calls completely on 37°–53° bends and cutting turn duration >3× on steeper bends (falls back to `Df` with 1.1 m switch at 170°/s on bends < 28° or skeletons without `Dfl`/`Dfr`). A point needs both legs clear by the full leg check and the corner cut chord. Nearby object footprints are collected once for the whole search envelope (`bcombat_fnc_hop_boxes_collect`, O(1) `hashValue` dedupe) and passed to the straight check, cheap filter, all full leg/cut checks, and live look-ahead; at most 5 candidates get the full check after the cheap one (footprints and one ray). The cover move logs ", corner".
- *The launch*: a cover move triggered by incoming fire that cannot hop whole for a geometry or distance reason (`too far`, `obstacle`, `low obstacle`, `indoor`, `destination`, `destination occupied`, `water`, `slope`, `height`) first hops 8, 6 or 4 m along the line to the cover (`bcombat_fnc_hop_launch_probe`, longest first, straight only, at least 4 m left for the `doMove`). The rest of the line, except its last 2.5 m where the cover stands, must look open to an ordinary move (`bcombat_fnc_hop_line_open`: object footprints, two bidirectional rays, and a terrain step check), so a launch never runs toward a wall the `doMove` must go back around. The launch brakes, settles, and hands over synchronously to `doMove` ("N m after launch (arrived)"), staying crouched when ≤ 12 m remain; the hand-over takes about 1.1–1.2 s (`test_c3_hop_extensions` E3), *playtest*.
- *The snap*: inside the cover `doMove`'s wait, after 1.5 s of start-up (2.5 s after a launch, preventing an immediate double-brake) and within 8 m of the spot, a soldier who has made under 0.4 m in a second or has been under fire in the last 2 s (`bcombat_suppression_time`) is probed for a hop to the spot at most twice a second and four times a move. A fast-moving runner (≥ 2.2 m/s, making progress) only takes a straight snap whose first leg lies within 35° of his current heading (avoiding dead stops mid-sprint); a slowed or stalled soldier may round a corner to get unstuck. A hop that passes runs with the cover arrival test, `ownMoveDest = _pos`, and synchronous `_hopOnEnd`; on anything but arrival `cover_issue_move` and `doMove` are issued again. Once per move. A new order during the snap abandons the move as "order replaced".
- *Object footprints*: every leg, the corner cut, `hop_line_open`, and live look-ahead are tested against nearby placed objects (`nearestObjects`) and classless map-baked terrain structures (`nearestTerrainObjects` over `bcombat_hop_terrain_box_types`, including `"SHIPWRECK"`, `"POWERSOLAR"`, `"POWERWAVE"`, `"POWERWIND"`, excluding trees/bushes so canopies do not over-reject) within `_len / 2 + 8 m` (`+ 12 m` for corner envelopes; `bcombat_fnc_hop_boxes_collect` + `bcombat_fnc_hop_boxes_clear` with O(1) `hashValue` dedupe, 0.4 m probe half-width / 0.25 m live look-ahead half-width), using world-space `modelToWorldWorld` vertical bounds against the segment's terrain height range and checking boxes before casting rays. Found while testing the corner: across a `Land_CncWall4_F`'s long faces GEOM, FIRE and VIEW rays at 0.8 m all pass through except over a 0.5 m strip, while its ends stop them, and a corner hop ran through the wall's end with every lane clear (VR probe). A box over-approximates (a building's whole box), which only refuses more hops.

**Deviations from the proposal**: only the cover move hops (peek shifts, rejoin to a slot and the T7 sidestep do not); no `leash_area` call, since the cover move's own guards (`can_move_to_cover`, polled every 0.05 s during the hop) apply; the upright gait runs only under a mission `UP` stance (the sprint overshoots, see below). The parked alternatives at the end of this item (temporary `CARELESS`, the rolling stall abort) were dropped at the maintainer's call (December 2026).

**Engine facts found while hardening** (headless VR probes, December 2026; the probe tests were temporary):
- *Hand-back*: after `enableAI MOVE/PATH` mid-run with no command, the soldier keeps crouch-running indefinitely (2.93 m/s) (P1). A `doMove` right after drops his speed to 0 within 0.4 s while the run animation and `getUnitState "BUSY"` go on for over 1.8 s: he runs on the spot (P2). Braking first (`playMoveNow` the stop) then `doMove`: about 1.1–1.3 s of `BUSY` at 0 m/s, then normal movement (P2b). Braking with no command: he stops and ends standing (P1b).
- *Stale-spline pathfinder teleport (rubberbanding audit, December 2026)*: calling `enableAI MOVE/PATH` immediately after `playMoveNow stop` while the soldier still has non-zero stride velocity over an unreplaced `MOVE`/`LEADER PLANNED` or `ATTACK` path causes Arma 3's path-follower to teleport the unit **1.8–6.5 m** in a single tick back onto the pre-hop spline (`setPosASL` and `moveTo` do not prevent it, and `doStop` does not clear an active `ATTACK`). Holding `MOVE`/`PATH` off through a `0.35–0.75 s` braking settle until `velocity < 0.25` m/s, then running the caller's synchronous `doStop`/`doMove` right before `restore_ai_state`, eliminates the teleport completely across `MOVE`, `ATTACK` and formation hand-backs (verified 5/5 in telemetry audit `7e71fa55` and 10/10 in `G8`/`G9`/`E5`/`E6` `cc084184`).
- *`createHashMap` keys*: Arma 3 rejects `Object` keys (`Error Generic error in expression`); `hashValue _o` yields a String key that works for both placed and classless terrain objects.
- *Gaits*: crouch-run `AmovPknlMrunSrasWrflDf` 2.93 m/s, its stop slides about 0.65 m; upright run `AmovPercMrunSrasWrflDf` 3.93 m/s, its stop about 0.85 m. On a headless dedicated server without nearby players, AI position updates in ~0.2 s simulation ticks (~0.59 m per tick crouch-run, ~1.01 m upright sprint); checking distance in `AnimDone` avoids chaining an extra stride right at the finish line. A 7 m hop with no arrival test braked 0.13–0.89 m short and came to rest 0.25–0.51 m from the spot (`test_c3_hop_guards` G5); one ended by an arrival test slides on 0.6–1.2 m. In the cover test the hop ends 2.1 m short and comes to rest about 1.5 m from the spot.
- *Start latency*: from an AI idle animation (`aidl…`) every start method took 1.76–2.26 s to the first 0.5 m (direct `playMoveNow` fastest), stretching past 3 s under heavy server load; from a standing stop about 0.6 s (P9). AI soldiers also turn back to the formation direction while idle, so the heading must be set just before the run.
- *Fail-closed animation*: `playMoveNow` with a state the skeleton lacks does nothing; the soldier never moves (P4).
- *Clipping*: the run goes straight through a 0.31 m wooden pole (`Land_PowerPoleWooden_L_F`, which the prototype's lanes at 0 and ±0.42 m all missed at 0.21 m off the line) (P5), and straight through a standing squadmate (P10).
- *Men and rays*: a standing man's `GEOM` LOD is a solid block about 0.5–0.6 m wide from 0.5 to 1.5 m, hit from every facing and at once after `setPosASL`; `VIEW` hits nothing and `FIRE` is patchy. A prone man lies under rays at 0.5 m: the look-ahead missed a squadmate who had gone prone on the line in 4 of 10 runs, so men are now checked from their positions (`bcombat_fnc_hop_man_in_lane`).
- *Locality*: `disableAI MOVE/PATH` and `forceSpeed` set on the server do not follow the soldier to a Headless Client (HC1 finds both features on and no speed cap mid-hop, `test_hc_locality`).
- *Inconclusive*: `setUnitPosWeak "Up"` mid crouch-run did not change the gait within 1.2 s (P8); the hop keeps its stance coupled anyway.

**Tests**: `test_c3_hop_extensions` (E1 a clear 11 m move is one hop and releases quiet stance on arrival; E2 a wall across an 8 m line is rounded on a corner hop that keeps at least 0.60 m from the wall's box, with no `doMove`; E3 a 24 m move under fire launches 8 m, the `doMove` moves him on ~1.1 s later and reaches the cover, and a freely running `doMove` is never snapped; E4 no launch toward a stone or `Land_CncWall4_F` concrete wall across the rest of the line; E5 a 20 m `doMove` under fire is snapped 6–7.5 m out and arrives within 0.6 m with `maxStep <= 1.15 m`; E6 a 15 m `COMBAT` move under fire launches 8 m and finishes the short `<= 12 m` `doMove` crouched without standing up or teleporting, `maxStep = 0.59 m`), `test_c3_direct_hop` (C3-1 a 6 m hop under sustained real fire stops in cover near the spot, holds crouch without dropping prone, with no second move, and gives every override back; C3-2 an 8 m wall across the line, too long to round, refuses the hop and the move runs as a doMove that names it; C3-3 a squadmate stepping into the path ends the hop short of him and doMove takes over; C3-4 a run that does not begin in time hands over to doMove; C3-5 a new order ends the hop and the move, and the soldier follows the order; C3-6 preemption brakes and restores without orphan `doMove`), `test_c3_hop_guards` (G1 the probe changes nothing; G2 every refusal above including tall `Land_i_House_Small_01_V1_F` footprint and gait choice; G3 a stale plan is probed again; G4 bCombat off, unconscious, captive, death and a leg wound mid-hop each end it and give everything back; G5 with no arrival test a hop stops within 0.8 m of the spot, and a caller's test ends it short of it; G6 `ownMoveDest` lets a snapped `doMove` finish planning while still catching a different order; G7 suppressed crouched hop arrival holds `"Middle"` and never drops prone; G8 standalone angled hop over active `doMove` settles without teleporting, `maxStep <= 1.15 m`; G9 cover hop under engine `ATTACK` in `COMBAT`/`RED` neither aborts as `"order"` nor teleports on arrival, `maxStep = 0.59 m`; G10 stall check requires closing `progDist` rather than sideways drift), and a mid-hop transfer in `test_hc_locality`. All three C3 files **10/10** under `--repeat 10` (`cc084184`, 0 script errors), and full 38-test HC suite **38/38 PASS** (`3b4a436f`, 0 script errors, `test_hc_locality passed=True`).

**A/B** (`run_tests.py ab --base master --head .` with the setting turned on in the head build, `--repeat 6`, December 2026, run `8928ca94`; A/A noise at this size from an earlier master-vs-master run: `wExposed` ±0.07, `wIdle` ±0.04, `wMaxIdleS` ±5, `wAdvance` ±6, `wAlive` ±0.25):
- *Scripted stimuli* (`bench_evasive_cover` pass/hit scenarios; their passes fire no rounds, so nothing holds a `doMove`): protection 0.1–0.2 s later (`tProtected` 1.55 → 1.73 in `exposed_20m_pass`), `exposedFrac` within ±0.02, and about 1 m more `moved`: the hop runs to the spot, where `doMove` stops as soon as the soldier is in cover within 2.2 m. The new `volley_20m`/`volley_20m_far` scenarios (real rounds 0.6 m past the subject, 10/s for 6 s) did not reproduce the freeze on master either (`tProtected` 1.55 vs 1.70; far: 23/24 protected at 2.38 s vs 24/24 at 2.69 s), so they measure the same start-latency cost.
- *Live fights*: `live_duel_40m` `exposedFrac` 0.27 → 0.14, protected 23/24 → 24/24, `tProtected` 2.78 → 2.36; `live_choice_100m` `exposedFrac` 0.51 → 0.35, protected 19/24 → 24/24, `protectedFrac` 0.56 → 0.74, ending out of cover 5/24 → 0/24, but `engageFrac` 0.54 → 0.41. `maxIdleS` rose in both (+3.2 s, +5.1 s).
- *Dynamic benches*: `bench_lull` `teams_200m_yellow` `eExposed` 0.74 → 0.58 (beyond noise), `eIdle` +0.06; `teams_150m_red` all within noise; `vanilla_180m_damage` (bCombat west against vanilla east) `wExposed` −0.07, `wAlive` 2.67 → 3.33, but `wIdle` +0.08 and `wMaxIdleS` +11.9 s. `bench_advance`: `wExposed` +0.05/+0.05/−0.07/±0, `wIdle` within noise, `wAdvance` −3/−9/+5/+2 (mixed, `LIMITED` beyond noise). `bench_cover_hold` within noise; `bench_cover_intents` scripted scenarios within noise.
- *Reading*: soldiers reach cover more often and are exposed less in real fights, at a small start-latency cost when nothing holds a `doMove`. The rise in idle time with knowledge in four live scenarios was the open question, likely because the hop ran all the way to the spot, deeper behind full cover than `doMove`'s 2.2 m arrival.

**A/B after the arrival change** (the hop ends at the arrival test above; same command and size, run `ae2a19ca`; "before" is `8928ca94`):
- *Scripted stimuli*: `moved` now matches master (±0.2 m, before +1.0 to +1.2 m), so the hop stops where `doMove` does. The start-latency cost is unchanged (`tProtected` +0.05 to +0.35 s). `proneFrac` rises in both runs (+0.08 to +0.35 in the pass and volley scenarios, 0 on master; every soldier still ends crouched): a transient prone after the hop, *verify* where it comes from.
- *Live fights*: `live_duel_40m` keeps its gain (`exposedFrac` 0.31 → 0.19, protected 22/24 → 24/24) with less idle cost (`idleS` +4.4 s, before +6.2; `maxIdleS` +1.4 s, before +3.2). `live_choice_100m`: `idleS` +0.9 s (before +5.5), `maxIdleS` +0.7 s (before +5.1), `engageFrac` +0.07 (before −0.13), but the exposure gain is gone (`exposedFrac` +0.05, before −0.16). Master itself moved from 0.51 to 0.34 between the two runs, so this scenario is too noisy at this size to rank either version.
- *Dynamic benches*: `vanilla_180m_damage` `wIdle` +0.03 (before +0.08), `wMaxIdleS` +6.1 s (before +11.9; noise ±5), `wAlive` +0.25 (before +0.67), `wExposed` −0.01. `teams_200m_yellow` keeps `eExposed` −0.14 and adds `wExposed` −0.09, `eIdle` still +0.06. `teams_150m_red` within noise. `bench_advance`: `advance_limited` `wAdvance` −10 (−9 before: the one shift beyond noise both runs share), `advance_full` −9 (+5 before), the others within noise. `bench_cover_hold` and `bench_cover_intents`' scripted scenarios within noise (`squad_leader_moves` `exposedAfter` +0.10).
- *Reading*: ending the hop where the soldier is first hidden at his running height removed most of the idle cost and kept the clearest exposure gains (`live_duel_40m`, `teams_200m_yellow`). Still open: the slower advance under `LIMITED`, the transient prone, and a larger run of `live_choice_100m`.

**A/B with the extensions** (longer and corner hops, the launch, the snap, object footprints; same command and size, run `12ef313f`; "before" is `ae2a19ca`):
- *Live fights*: `live_duel_40m` `exposedFrac` −0.09 (before −0.12), protected 23/24 → 24/24, ending exposed 0.33 → 0.17, `idleS` +3.6 s (before +4.4), `maxIdleS` +0.2 s (before +1.4), shots taken by the subject 19.9 → 9.0. `live_choice_100m` `exposedFrac` −0.09 (before +0.05), `protectedFrac` +0.07, `engageFrac` −0.07 (before +0.07), idle within noise.
- *Scripted stimuli*: unchanged (`tProtected`, `moved`, the transient prone). `choice_loose_pass` `idleS` +3.0 s and `maxIdleS` +2.5 s (before +0.9/+0.5) with master's own value moving 3.8 → 6.0 s between the runs.
- *Dynamic benches*: `teams_150m_red` `wExposed` −0.09 but `wIdle` +0.07 and `wMaxIdleS` +3.4 s (before within noise). `teams_200m_yellow` `eExposed` −0.05 (before −0.14). `vanilla_180m_damage` `wMaxIdleS` +2.8 s (before +6.1), the rest within noise. `bench_advance`: `advance_limited` `wAdvance` −9.9 for the third run in a row (with hops on at all, not from the extensions), `advance_full` −4.6, `advance_normal_damage` +5.8, exposure and idle within noise. `bench_cover_hold` within noise.
- *Run health*: one script error, in `halt.sqf` (A5's halt posture, not a hop): `formationPosition` returned `[]` for a squad member during a bench scenario's teardown and `leash_area` passed it on. Fixed: `leash_area "hold"` returns no area then and `halt_try` stops.
- *Reading*: the extensions keep the live exposure gains and do not bring back the idle cost, except a little in `teams_150m_red`. The benches have no long cover moves under real fire, which the launch is for, so it is measured by `test_c3_hop_extensions` only (*playtest*). Still open: the slower advance under `LIMITED`, and the transient prone.

**A/B after the hardening & review pass** (transient-prone fix, 1.5 s snap grace period, terrain-object + 12 m box footprints, scheduled re-probe, bearing/low-cover arrival fix; all 8 benchmarks × 6 repeats vs `master`, run `54d10ead`, plus targeted 6-repeat verification of the bearing/low-cover arrival fix in run `5fc1d925`; zero script errors across all containers):
- *Transient prone resolved* (`54d10ead`): `proneFrac` dropped to `0.00` across `exposed_20m_pass`, `exposed_20m_hit`, `runner_20m_pass`, `exposed_40m_pass`, `volley_20m`, and `volley_20m_far` (was +0.07 to +0.32; `volley_20m_far` `endStance` now `CROUCH×24` vs `CROUCH×20, PRONE×4`), and `live_duel_40m` `proneFrac` matched master (`0.02` vs `0.02`).
- *Advance under `LIMITED` recovered* (`54d10ead`): gating snaps on `time - _issuedAt >= 1.5` removed the launch → immediate 0.1 s snap double-brake. `advance_limited` `wAdvance` moved from −9.93 to −1.95 (within ±6 noise) with `wExposed` −0.06; `advance_normal` −0.50, `advance_full` +0.07, `advance_normal_damage` +0.18 (`wAlive` +0.25, `eAlive` −0.42).
- *Live fights & dynamic benches* (`54d10ead`): `live_duel_40m` protected 21/24 → 24/24, `tProtected` 3.20 → 2.46 (−0.74 s), `exposedFrac` 0.39 → 0.19 (−0.20), `endExposed` 0.58 → 0.25 (−0.33); `teams_200m_yellow` `wExposed` −0.07 / `eExposed` −0.08; `teams_150m_red` `eExposed` −0.12 / `wExposed` −0.04; `vanilla_180m_damage` `wAlive` +0.33, `eAlive` −0.17, `wExposed` −0.04 (`wMaxIdleS` +9.85 s, noisy). `bench_cover_hold` `squad_sustained_20s`: with the 1.5 s snap grace period, the snap no longer burns its 4 tries in front of the wall and now fires as the soldier rounds the end, cutting `tHold` 6.19 → 5.03 (−1.16 s) and `exposedDuringFire` 0.28 → 0.23. `bench_halt_cover` and `bench_night` within noise.
- *Fire bearing & low cover* (`54d10ead` → `5fc1d925`): `54d10ead` surfaced an early-arrival bug in `bench_fire_bearing` (`unseen_end_south_pass` 21/24 protected, `moved` −0.77 m) and `choice_loose_pass` (`endLow` −0.08) because `_hopArrival` checked `_d <= 1.0` without cover and fired on noisy bearing-only threats. Limiting `_hopArrival` to placed enemies (`get_threat_anchor` within cover precision) on the last leg and dropping `_d <= 1.0` brought `bench_fire_bearing` to 96/96 (100 %) protected (`unseen_end_north_pass` `tProtected` −0.34 s, `unseen_end_north_sustained` −0.35 s, `unseen_end_north_250m_pass` −0.15 s, `unseen_end_south_pass` 24/24 protected), `choice_loose_pass` to `endLow` 0.83 → 0.92 (+0.08) / `endCanEngage` 0.92 → 1.00 / `tProtected` −0.43 s, and `live_choice_100m` to 24/24 protected (`tProtected` 10.18 → 7.41, `protectedFrac` +0.19, `engageFrac` +0.10, `shotsSubject` +1.88, 0 `none` endings vs 3 on master).

**A/B after the rubberbanding, teleport & cross-module polish pass** (braking settle + synchronous `_onEnd` handoff, smooth 300°/s running turns & 95°/0.65 m corners, terrain-following 4 m capsule sub-segments & 0.4 m boxes, O(1) `hashValue` dedupe, `getDir` live look-ahead with `slide + 1.0 m`, directional `progDist` stall, `AnimDone` finish-line guard, `ATTACK` non-abort, `<= 12 m` crouched post-launch `doMove`, fast-sprint snap heading guard, and `hop_active` guards in `owner.sqf`/`suppression.sqf`; 6 combat/cover/movement benchmarks × 4 repeats vs `master`, run `7a5c3fdf`, zero script errors across all 12 containers):
- *Scripted stimuli & orders*: `proneFrac = 0.00` across all 6 pass/hit/volley scenarios (`CROUCH×16` each); `ordered_move_into_shelter_pass` `reachedOrder` recovered to **1.00 vs 1.00** (`tProtected` 4.03 → 4.01); `ordered_move_past_shelter_pass` `reachedOrder` 1.00 → 0.81 (`moved` 10.15 → 9.91, reflecting the ~0.35 s brake settle near the 12 s bench cutoff); `bench_fire_bearing` 64/64 (100 %) protected (`unseen_end_north_pass` `tProtected` −0.56 s, `sustained` −0.43 s, `250m_pass` −0.31 s).
- *Live fights & intents*: `live_duel_40m` protected 15/16 → 16/16, `tProtected` 3.08 → 2.55 (−0.53 s), `exposedFrac` 0.33 → 0.15 (−0.18), `endExposed` 0.50 → 0.25, `maxIdleS` +0.03 s; `live_choice_100m` `tProtected` 8.19 → 5.42 (−2.77 s), `exposedFrac` 0.47 → 0.29 (−0.18), `protectedFrac` +0.12, `endCanEngage` 0.25 → 0.56 (+0.31), `maxIdleS` −0.36 s; `choice_loose_pass` `tProtected` −0.19 s, `idleS` −2.59 s, `maxIdleS` −2.52 s, `shotsSubject` +4.06 (`endLow` 13/16 vs 15/16); `bench_cover_hold` `squad_sustained_20s` `tHold` 6.25 → 5.71 (−0.54 s), `exposedDuringFire` −0.04, `endStop = 0.00`.
- *Dynamic benches*: `teams_200m_yellow` `wExposed` −0.07, `eExposed` −0.07, `wIdle` −0.02, `wShots` +7.03; `teams_150m_red` `wExposed` −0.07, `eExposed` −0.07; `vanilla_180m_damage` `wExposed` −0.06, `wAlive` 2.50 → 3.12 (+0.62); `bench_advance` `advance_limited` `wAdvance` −1.49 (within noise), `advance_full` +3.77, `advance_normal_damage` `wAlive` 4.50 → 5.38 (+0.88) / `wExposed` −0.03 / `wShots` +2.15 / `eShots` −4.04 (`wAdvance` −7.71 in `advance_normal` and −11.31 in `advance_normal_damage` at 4 repeats).

**Open / verify**: feel in play on real maps (Altis/Malden compounds, uneven slopes, map-baked stone walls, launch→`doMove` hand-over feel), `setDir` steering and the stop on remote clients and in hosted MP (playtest); launchers, binoculars and unarmed soldiers fall back to `doMove` (no animation chosen); the idle start latency (~1.8–2.3 s) is the main cost when nothing holds a `doMove`; a mission lock set during the few seconds of a hop is lifted by the hop's restore, as for any save/restore pair.

**Original proposal and investigation** (kept for the reasoning; the hazards and verification bar below are what the implementation answers):
- *Original proposal*: for hops ≤ ~8 m (last metres to cover, peek shifts, rejoin to a nearby slot, T7 sidestep), validate a clearance capsule with a few `GEOM`/`FIRE` rays at knee and chest height plus a floor-support check (already exists for sidestep). Then use `setDestination [pos, "LEADER DIRECT", true]` or `moveTo` instead of `doMove`. Fall back to `doMove` automatically on failure (`moveToFailed`, or no progress in 1 s).

**Investigation update (December 2026 — suppression-freeze / Layer-2 movement hold).** A second, higher-impact reason to build C3 came out of investigating standing freezes under sustained close-range fire (VR probes + live Altis Zeus testing). Both the original responsiveness goal and this freeze-bypass goal now belong to C3, and the original `setDestination` / `moveTo` mechanism has been ruled out for moves under fire.

- **Problem (two engine layers, plus bCombat amplification).** Under continuous close-range fire, a soldier ordered to cover via `doMove` (`task_move_to_cover`, `task.sqf:1365-1388`) can be held stationary by two distinct engine layers:
  - *Layer 1 (`CfgFSMs >> Formation`, `COMBAT` only)*: splits `doMove` into short hops and enters `Provide_cover__Out` → `Hide_in_cover__Hidden`, holding the unit for ~4–9 s. Confirmed in VR (`n = 16` per arm, 9 s near-miss stream): routing `Provide_cover__Out` → `Clean_up` dropped `≥ 2 s` freezes from 41/64 (64 %) to 0/64 (0 %) across lone leaders, squad leaders and pure vanilla; temporary `AWARE` + `disableAI "AUTOCOMBAT"` likewise cut VR freezes to 0/48.
  - *Layer 2 (C++ planner / operative movement, both `COMBAT` and `AWARE`)*: sits below every FSM. Under sustained close-range fire, Arma's C++ planner can hold the unit in `getUnitState` `"PLANNING"` / `"DELAY"` (*repeat search, usually when failed*) / `"BUSY"` until fire eases or ~5–10 s pass. Confirmed in live Altis Zeus even in `AWARE` with `AUTOCOMBAT` off, and reproduced in VR (`bcombat_enable = false`: the soldier pivots, ducks and returns fire while refusing to walk to `D`, then moves to `D` immediately once shooters are removed).
  - *bCombat amplification*: `task_move_to_cover` disables `TARGET`/`AUTOTARGET`, calls `doWatch objNull`, and waits up to 10 s (`task.sqf:1365-1388`), while `suppression_step` skips the 3 s stance throttle while `cover_moving` is true and writes `setUnitPosWeak "Up"` every 0.1 s (`suppression.sqf:713-718`). Together these turn Layer 1/2 holds into a bolt-upright, catatonic freeze until the 10 s timeout releases the task.
- **Ruled out for Layer 2 (confirmed in Altis Zeus and headless VR probes, December 2026):**
  - `setDestination [pos, "LEADER DIRECT", true]` — leaves a lone leader stuck in `getUnitState "WAIT"` even with no shooters, and breaks subsequent `moveTo` calls until a `doMove` resets the unit.
  - `moveTo`, `disableAI "COVER"`, `disableAI "FSM"`, `setSuppression 0` / `disableAI "SUPPRESSION"`, `forceSpeed -1`, and `CfgBrains` suppression weights — none forces movement through sustained close fire.
  - Custom `CfgFSMs >> Formation` or `danger.fsm` — removes Layer 1 only; sits above Layer 2.
  - Lateral `doMove` retry — clears `"DELAY"` ticks (`28.5 → 1.0`), but in `COMBAT` under continuous fire still yields 0/8 arrivals.
- **Working mechanism for C3 (verified in VR, `n = 8` per mode, 2×AR shooters at 15 m, 8 s aimed stream with `HandleDamage { 0 }`):**
  - Animation-driven locomotion: `disableAI "MOVE"` + `disableAI "PATH"`, orient with `setDir`, drive with `playMoveNow "AmovPknlMrunSrasWrflDf"` (rifle crouch-run) or `"AmovPknlMrunSrasWpstDf"` (pistol crouch-run), chained via an `AnimDone` EH plus a fallback re-issue only when `animationState` drops back to `mstp` idle (re-calling `playMoveNow` every 0.1 s resets the cycle and stalls at ~3 m). End with `playMoveNow "AmovPknlMstpSrasWrflDnon"` (or `...WpstDnon`) and restore `MOVE`/`PATH`.
  - *Measured results on clear straight-line hops*:
    - Crouch-run 6 m / 10 m: **8/8 arrivals** in 3.35 s / 4.67 s, `0.3–0.4 m` end precision, stays in `COMBAT` with weapon raised (`weaponLowered = false`), cuts hits taken from 10–12 (`doMove`) to 2–3.
    - From `PRONE` → 6 m crouch-run: **8/8** in 3.12 s, `0.4 m` precision, **0 hits**. Pistol 6 m: **8/8** in 2.34 s, `0.1 m` precision, **0 hits**.
    - Upright sprint (`AmovPercMevaSrasWrflDf`, 6 m): faster (2.29 s, 8/8), but overshoots by ~1 m during deceleration (`endD = 2.2 m`).
    - Active `"DELAY"` recovery: switching a soldier stuck in `"DELAY"` to crouch-run reached cover **8/8** in 4.2 s (`low = 0`).
- **Mandatory hazards, guards & *verify* items for a future implementer** (all addressed on the branch, see Implemented):
  - **Wall-clipping hazard (confirmed deal-breaker without strict clearance checks):** with `MOVE`/`PATH` disabled, `playMoveNow "AmovPknlMrunSrasWrflDf"` **walked straight through a solid 4 m concrete wall (`Land_CncWall4_F`)** placed across the path (8/8, 3.22 s). C3 must **never** run animation locomotion unless a strict clearance capsule passes first: multi-height `GEOM` + `FIRE` rays (ankle/knee/chest across shoulder width, not a single centreline ray) plus continuous floor-support and step/slope-height checks (rejecting walls, fences, rocks, tree trunks, drop-offs, stairs, doorways, water and steep slopes). Keep distance capped (≤ ~6–8 m; outdoor clear hops first) and fall back to `doMove` whenever any check fails.
  - **Weapon, stance & state coverage (*verify*):** VR verified rifle (`Wrfl`), pistol (`Wpst`) and prone-to-crouch-run. Launchers (`Wlnr`), unarmed (`Non`), binoculars (`Wbin`), wounded/limping animations, indoor/stair geometry and steep slopes are *unverified* — fall back to `doMove` for any unsupported weapon/state.
  - **Ownership, locks & cleanup:** save and restore `"MOVE"` and `"PATH"` through `bcombat_fnc_save_ai_state` / `bcombat_fnc_restore_ai_state` (never re-enabling a mission `MOVE`/`PATH` lock; respect `can_reposition` and `bcombat_owner`). Remove the `AnimDone` EH and issue the stop animation on **every** exit path: arrival, hard time cap, preemption, death, locality transfer (`on_unit_local`) and `bcombat_enable = false`.
  - **Visual & MP verification (*verify* in playtest):** steering smoothness (`setDir` vs `setFormDir`, remote-client MP/HC interpolation), deceleration overshoot, and live feel on real terrain.
- **Verification bar when built:**
  - Dedicated VR tests: clear 6 m hop reaches cover under sustained fire; **obstacle-wall test proving C3 falls back to `doMove` and never clips through a wall**; mission `MOVE`/`PATH` lock honoured; clean exit on preemption, death, `bcombat_enable = false` and HC locality transfer (`test_hc_locality`).
  - `run_tests.py ab --base master --head .` on `bench_evasive_cover`, `bench_cover_intents` and `bench_cover_hold`, checking `exposedFrac`, `tProtected`, arrivals and hits, plus dynamic firefight sanity checks (`bench_lull`, `bench_advance`).
- **Related alternatives noted during the same investigation (separate from C3):**
  - *Temporary `CARELESS` during `task_move_to_cover`* (parked for a separate visual prototype): achieved 8/8 arrivals even around a blocking concrete wall (5.96 s, zero clipping) and out of active `"DELAY"` (8/8), and `setCombatBehaviour "COMBAT"` + `enableAI "AUTOCOMBAT"` cleanly yields to later group `setBehaviour "SAFE"`. Trade-off: rifle is lowered/slung for the whole dash (2.6–6.6 s; `action ["WeaponInHand"]` breaks movement 0/8), adding ~1.4 s pre-move and ~1.46 s post-arrival fire delay.
  - *Rolling stall abort + quiet-window retry* (C5/C4; **tested on branch `cover_stall_recovery` @ `0f28b76` and dropped, December 2026**): in synthetic close-range freeze benches it looked strongly positive, **but** live playtest and dynamic multi-unit A/B (`bench_lull`, `bench_advance`) showed a regression (`vanilla_180m_damage` exposure `0.51 → 0.63`, survivors `2.83 → 2.33`). Telemetry across 332 reactive cover moves showed that a single loose ambient pass (`supLvl = 2–10`) during Arma's normal 2–3 s squad `COMBAT` path startup tripped the stall abort on ~15 % of moves, and more than half (`15/27`) of aborted moves never reached cover afterward. Dropped rather than adding a narrow heavy-pin-only special case.

#### C4. Stance–move coupling: crawl vs dash — ★★ · S–M · Med
- If suppression is high and Evade cover is ≤ ~5 m away, **stay prone and crawl** (`setUnitPos "DOWN"` + move) rather than standing up to sprint. Crawling is realistic and shrinks the exposure window, which also tests C3's direct moves.
- If cover is > ~5 m away and the soldier is prone, pre-stand as now (T3). Then sprint.
- Wounded (`damage > 0.5`) → prefer crawl and shorter leashes.

#### C5. Retire legacy movement hacks — ★★ · S · High

**Status: ⏳ Partly done.** The cover hand-back no longer loses a leader's order to `unstuck_unit` (branch `handback_survives_unstuck`, below). Progress-based stuck detection and the other items are open.

- `bcombat_fnc_unstuck_unit` (`maintenance.sqf:8-79`): replace with **progress-based stuck detection**. Flag a unit only after it has had `MOVE` and `!unitReady` for ≥ N s while its position has not changed, then re-issue its **own** destination once. Today `velocity == 0` on a sample re-routes leaders who were legitimately stopped.
  - *Seen in B3a step 2's A/B (December 2026)*: it also drops a formation leader's order after cover. The maintenance tick runs `task_rejoin` and then `unstuck_unit` in the same frame. After the hand-back's `doMove prior move` the soldier is still at rest and its plan still reads `DoNotPlan`, so unstuck issues `doFollow` to the soldier itself and the order is gone. In `bench_evasive_cover`'s `ordered_move_into_shelter_pass` this happened at every release, on `b3a_step1` and on step 2, so that scenario's reachedOrder only measures where the soldier stopped. It is pre-existing: `master` runs the tick in the same order.
  - It matters most for a leader whose move came from a `doMove`, such as a mission script's. What `doFollow` to itself does to a leader under waypoints is unchecked (*verify*).
  - *Fixed narrowly (branch `handback_survives_unstuck`, cut from `b3a_step2`; behaviour change)*: the maintenance tick skips `unstuck_unit` for a soldier in the tick whose `task_rejoin` released its hold. From the next tick (3 s later) the soldier is walking, or has arrived, and unstuck runs as before. The rest of C5 (progress-based detection) is still open.
    - Chase still runs in that tick. A first version skipped it too; chase does not misread the stale plan, and the live duel never holds cover (every cover move there ends with "nothing to return to"), so the skip could not have helped there.
    - Tests: `test_task_invariants` Lead2f, a soldier leading its own group, ordered 30 m away, takes cover and must walk on after the release. It fails before the fix (the soldier stayed 25.7 m from the goal with no command) and passed 10 of 10 concurrent copies after it. Under that load the walk twice ended 2–4 m short of the goal with no command left (cause not traced), so the test asks for 6 m.
    - Benchmark: a new `bench_evasive_cover` scenario, `ordered_move_past_shelter_pass`, puts the goal 6 m beyond the wall. Against `b3a_step2` (`ab --repeat 6`, three runs with the final code and two with the first version): its reachedOrder went from 0.00 to 0.96–1.00 in every run, and `moved` from about 4 m to 9.9 m. `ordered_move_into_shelter_pass` reachedOrder rose to 1.00 in four of five runs (0.92 against 0.92 in the other). The other scripted scenarios kept identical categorical outcomes in all five.
    - Both ordered scenarios now end with more soldiers prone (6–10 of 24, against 0–3), because the soldier now rests at its goal for the last seconds of the window. A probe showed `unitPos` `"Down"` while bCombat's own stance tag still read `"Middle"`: the prone is not a bCombat stance command (bCombat only uses `setUnitPosWeak`). The engine's resting stance in COMBAT is the likely source (*verify*).
    - The live duel moved in both directions between runs (subject shots −7.7, +2.3, −11.2, +3.0 and −5.1 against `b3a_step2`, whose own mean ranged from 11.7 to 23.1). A probe of the subjects' decision logs found no hold in 48 trials on either build, so the changed branch never runs there and this is its usual noise.
- ~~`bcombat_fnc_fall_into_formation` / `bcombat_allow_tightened_formation` (default off)~~: **✅ Removed** on `combat_mode_consolidation` (`131beff`, along with `bcombat_tightened_formation_max_distance`; `task_rejoin` now uses a fixed `25 m` cohesion cap).
- ~~`bcombat_allow_fast_move` toggle~~: **✅ Retired** on `combat_mode_consolidation` (`131beff`); `bcombat_fnc_fast_move` now runs unconditionally to release expired bCombat prone stance on advancing units.
- Dead `bcombat_fnc_stop`/`stop_loop` (and the `bcombat_stop_handle` branch of `is_stopped`): delete (H4). **✅ Done** in B3a step 1.
- `bcombat_fnc_lookat` stepping `setDir` every 0.03 s: delete (F1). **✅ Deleted** (F1, released in 1.24).

---

### Theme D — Perception, morale & suppression model

#### D1. Two channels: Suppression vs Alertness — ★★★ · M · Med

**Released in 1.25** — Consolidate hearing gains and separate perceived evidence. See [implementation plan §3](cover_decision_implementation_plan.md) for guards, ownership, fixtures and verification.

**Branch update, 13 December.** The listener applies the stronger of background gain and eligible leader notice, then the excess over this second's strongest report. The pre-reveal detection guard still controls leader behaviour and posture. Grenade relays retain separate handling. Friendly and own gunfire contribute readiness without borrowing a known enemy's position, superseding the original anchor rule below. The two settings can be disabled independently. `test_alertness` covers gains of 8 and 10, both zero settings, an equal and a stronger report, anchor provenance and grenade separation. Settings, danger queue, bidirectional MP hearing and HC locality passed alongside it (07c1f560).

**Hearing check.** The three-repeat comparison from `82f4c1d` to the working build of `bad5c34` (`23e8e8ce`) includes the same 1 Hz observers on both sides. Averaging live samples across sides in `open_200m`, leaders went from 36.64 to 33.38 alertness and members from 27.20 to 26.13. Under heavy attack the figures were 49.29 → 45.53 and 41.99 → 42.82 respectively. West Press decisions went 7.89 → 7.95 and cover decisions 0.64 → 0.61. Live subjects and sample counts vary. The arithmetic fixture establishes the one-report rule.

- **Suppression** (fire-induced: near misses, hits, explosions close by) → accuracy and spotting penalties, posture (duck), Evade urgency, peek reluctance.
- **Alertness** (contact, casualties, gunfire heard, explosions far away) → posture (crouch), pre-emptive Fight/Hold cover, facing. **No accuracy penalty.**
- **Migrate**: `bcombat_penalty_enemy_contact` (25), `casualty` (25), `scream`, and hearing's level-1 nudges move into alertness. Keep `wounded`, `bullet`, `flanking` and `explosion` (close) in suppression.
- **Why**: the first glimpse of an enemy currently makes soldiers *worse* at shooting it, while the reaction that makes sense (get low, get to cover, face it) never happens.
- *Reconciled with `gameplay_modernisation_roadmap.md` (truth pass, December 2026)*: its *surprise, sustained pressure and recovery* idea is the same split. A short orienting pause follows surprise or a witnessed casualty, and only sustained exposure drives the longer posture and accuracy changes. A soldier in cover who has reloaded and whose contact has gone quiet should be free to move again. It adds one idea D1 lacks: the mutual-support loop (`bcombat_fnc_react_watch_six`, `suppression.sqf:404`) can recruit every eligible local squadmate in range. Try one witness responding while the rest finish their orders, and count followers pulled off a move.

**Status: ✅ Released in 1.24 (merged 11 December 2026), from branch `d1_alertness_suppression_split`. Playtested by the maintainer together with A12 on `playtest/d1-a12` and approved: "the changes playtest really well".** Decisions settled with the maintainer before coding: a pure channel split with no new consumers (pre-emptive cover, facing and the orienting pause stay with A4), alertness stored as a record decayed on read, no skill scaling, the shared stance window kept, clean `bcombat_alert_*` names with no shim (pre-2.0 policy), and a new bench. The one-witness `react_watch_six` idea is parked: it changes suppression, not alertness.

*Audit before coding.* The danger queue wrote two things into one tracker: the level (aim, spotting, and about 15 gates such as the `<= 25` fight intent and halt cover, and the `random 100 > level` rolls) and the timeout window that `stance_set` turns into crouch or prone. So alertness's posture already existed as the window; the bug was that perception events also raised the level. The contact penalty was scaled by `1 − skill` (12.5 at the default skill of 0.5).

*Implemented:*
- `lib/fsm.sqf`: `bcombat_fnc_alert_raise`, `bcombat_fnc_alertness` (0–100, half-life `bcombat_alert_half_life` = 30 s, decayed on read, no per-frame cost), `bcombat_fnc_alert_source` (`[source, anchorASL, errorM]`, perceived only: the event enemy's threat anchor, a distant explosion's position, or `[]`). Stored locally in `bcombat_alert`, cleared on locality change. Diminishing returns like suppression. Not gated by the `SUPPRESSION` lock, because it issues no command; later consumers bring their own guards.
- Danger queue: each cause has a channel. Alertness: contact (0), enemy close (3, 10), casualty (5), scream (7), and explosions (4) beyond `bcombat_alert_explosion_near` (30 m) up to 100 m. Suppression: hit (2) and explosions within 30 m. Alertness events open the same stance window as before (`fsm_trigger` with no penalty), so posture is unchanged. Group escalation to COMBAT keeps working for contact and casualties exactly as before: it ran through their skill-scaled suppression penalty, so it still needs `(suppression + alertness events) × (1 − skill) > 5`, and skilled soldiers (skill ≥ 0.8) still do not escalate on a contact or casualty alone. A distant explosion still does not escalate.
- Hearing: a leader who hears enemy gunfire gets `bcombat_alert_noise` alertness and the crouch window, not a level-1 suppression nudge. Its anchor is the threat anchor the reveal left him, never the shooter's position.
- SAFE ambush: only the soldier fired upon takes `bcombat_penalty_safe_mode`; his squadmates get `bcombat_alert_ambush` and the same window.
- Settings: new **Alertness** category with `bcombat_alert_contact` (25), `_enemy_close` (0), `_casualty` (25), `_scream` (0), `_noise` (10), `_ambush` (50). Removed `bcombat_penalty_enemy_contact`, `_enemy_close`, `_casualty`, `_scream`.
- Dev overlay shows `alert N` next to the suppression level.

*Finding: first contact seldom counts as first in squad fights.* T8's rule applies the contact event only to a soldier who knows no other live enemy. In `bench_contact`'s 4v4 meetings, debug level 3 logged every contact as `first=false`: the whole enemy team becomes known together. So before D1 the 25 % contact shock mostly hit lone soldiers and the first spotter of a lone enemy. In squad fights the larger part of D1 is casualties (12.5 suppression per dead squadmate before) and heard gunfire. A4, which takes alertness as its trigger, should read `bcombat_fnc_alertness` rather than count on a contact event.

*Tests:* `test_alertness` (new: contact, casualty, hit, near and far explosion, decay, stacking, a zero setting, the skill gate on group escalation; 10/10 under `--repeat 10`, 8/8 after the escalation case was added), `test_danger_queue` (casualty dedup now in alertness), `test_mission_compat` (SAFE ambush), `test_mp_hearing` (Server ↔ HC1 gunfire alerts, not suppresses; 5/5), `test_settings_init` (new defaults, removed names). Full `--hc -j auto` suite: 37/39 on the first run; the two failures (`test_halt_cover`, `test_c3_hop_extensions`) were load flakes, `test_halt_cover` 10/10 on both this branch and `master` when re-run, zero RPT errors. After the review fix that restored the escalation skill gate: 39/39, zero RPT errors, `test_hc_locality` passing.

*Benchmark:* new `bench_contact`: two fire teams of four riflemen meeting in the open at 200 m in AWARE with damage on, the same with a vanilla east, and a 1v1 duel at 120 m, the case where the old contact shock did fire. Metrics include suppression at the moment a side first fires (`SupFirst`), time to first shot and hit, hits in the first 15 s, accuracy and survivors.

*A/B against `master`:*
- `bench_contact` duel (30 trials per build, pooled over all runs including a re-run on the committed branch): west's suppression when it opened fire 13.2 → 0.5 (standard error 1.0). First shot 12.8 → 12.5 s and first hit 15.1 → 13.9 s are within noise (standard error about 3 s). An earlier 18-trial read of "first shot 5 s sooner" did not hold up in the re-run, so D1 does not make the duellist shoot sooner; it makes him start the exchange unsuppressed, with full aim and spotting.
- `bench_contact` team scenarios (78 trials per build, pooled): hits, first shot, first hit and survivors within noise. Mean suppression over the first 20 s of the exchange is a few points lower on the D1 side, from the casualty change.
- `bench_lull` (20 trials per scenario per build, two runs, plus a 6-trial A/A): every metric within A/A noise.
- `bench_advance` (32 trials per scenario per build, pooled over three runs): the squad's advance is within noise everywhere: `FULL` +0.3 m, `LIMITED` +0.9 m, `NORMAL` −3.6 m (standard error 3.4), `NORMAL` with damage −3.5 m (5.2). Exposure, idle time and survivors unchanged. The −9.4 m `NORMAL` result from the first runs was noise: the committed-branch re-run gave +13.8 m on the same scenario. One weaker signal stays: the **leader's** own advance at `NORMAL` −9.9 m (6.8) and `NORMAL` with damage −18.9 m (7.2). An A/A run moved the leader metric by −20 m on `FULL`, so it is noisy, but both `NORMAL` scenarios lean the same way. *Watch in playtest*: whether a squad leader on a `NORMAL` advance under fire hangs back more than before. A4 and A12 gate on this bench anyway.

**What alertness means (settled with Cedric, 12 December 2026):** threat awareness and readiness. It rises only from danger signals and never falls from being shot at, and it makes a soldier readier: quicker to react and more willing to press. Willingness to press must still fall under fire, but that has to emerge from suppression's acute penalty outweighing any alertness gain, not from a rule. The A12 part 2 press score already has that shape: alertness adds at most 10 × drive, while pressure (suppression 20–65, or a hit) subtracts up to 80 and also scales the drive down. Keep that ordering when either term is tuned. A calm-to-panicked scale would be a different design and was not chosen.

**Background gunfire follow-up, released in 1.25.** The original playtest found low sustained alertness after the opening seconds. First contact rarely counted in squad fights. The original gunfire notice reached only a lightly suppressed leader who could not place the shooter. Other events were too infrequent to offset decay. The change introduced a separate background gain scaled by distance and loudness. The notes below record the initial implementation. The merged rules for leaders are at the start of D1.

**Consumers in 1.25.** Alertness raises Press in proportion to remaining drive and reduces the switching cost of voluntary Contact Cover. A fresh, precise contact admits the pilot. Alertness alone cannot start a walk. B5 still owns the transport question.

*Implemented (12 December 2026, branch `background_gunfire_alertness`).* Scope chosen: the narrow option, which keeps today's relay and hearing range and takes only B5's loudness idea. B5 keeps the receiver-local relay, the hearing range from `audibleFire` (with silenced shots heard close in rather than never) and its HC delivery check. Offered to Cedric as a choice; the narrow option was the recommendation and went ahead while he decided.
- `lib/hearing.sqf`: `bcombat_fnc_soundalert` now gives every local AI soldier within the shot's hearing range, with `HEARING` enabled, a gain of `bcombat_alert_gunfire` (new setting, 8, bCombat Advanced > Alertness) × loudness × (1 − distance / range)². The leader-only part (reveal, AWARE, escalation, the `bcombat_alert_noise` raise with its crouch window, investigation) is unchanged and still enemy-only.
- **Friendly and own shots** (Cedric, after the first push): the shooter's own side, the shooter himself included, gains at `bcombat_alert_gunfire_friendly` = 0.5 of that. Why: a soldier firing on an enemy that does not fire back used to lose his alertness at the half-life, since nothing he did refreshed it, and a squadmate opening fire is a danger signal too. It says a fight is on but not where the danger is, so its anchor is the nearest enemy the listener knows of (`findNearestEnemy` via the threat anchor), never the friendly shooter. A soldier who knows an enemy is near but does not fire still decays; that case went to D7.
- Loudness is the round's `CfgAmmo` `audibleFire` over `BulletBase`'s 40, cached per class and capped at 3 (`bcombat_fnc_ammo_loudness`): 5.56 mm 0.875, 6.5 mm 1, 7.62 mm 1.125, 9 mm 0.75, .408 and 12.7 × 99 mm 3. Read from the derapified `weapons_f.pbo` of the seeded 2.22 server. The shooter's machine computes it and adds it to the `bcombat_gunshot` event; grenade relays carry none, so a grenade blast gives no background gain (distant blasts still alert through the danger queue).
- Open points settled: **cost**, a 1 s coalescing window per listener (`bcombat_alert_gunfire_window`): a shot within the window applies only the excess of its gain over the window's largest, so a soldier pays for about one raise a second however many shooters he hears. **Contact**: no separate reduction; alertness's diminishing returns already give a soldier at 60 less per shot than one at 0. **Half-life**: unchanged at 30 s; that is D7. No crouch window: the gain only moves the level. The source is "gunfire" with the listener's own threat anchor for the shooter (perceived only).
- Worked-out equilibrium (gain against the 30 s half-life, not measured): a 5.56 mm shot a second from 150 m holds a listener near 55, one every 3 s near 30. A soldier's own shot gives 4 (5.56 mm 3.5), so firing a burst a second holds him near 60, one every 3 s near 35. The benches' fight means are lower (below), since fire is not continuous. The press score's alertness term adds up to 10 × drive, so the acute suppression penalty (up to 80) still dominates.
- *Cost* (VR probe, dedicated server, 12 listeners in one group): a fresh gain costs 0.047 ms per listener (0.024 of it the raise, 0.013 the threat anchor), a coalesced one 0.007 ms. One relayed shot over 12 listeners: 0.30 ms without the gain, 0.83 ms when every listener takes a fresh gain, 0.36 ms when coalesced. Shots were already relayed at most once a second per shooter. Counting friendly shots roughly doubles the listeners a relay raises (both sides now, not only the enemy's), but the window still caps each soldier at about one fresh raise a second.
- *Tests*: `test_alertness` case 7 (G1–G5: gain and source, no suppression or crouch window, same-window coalescing and the louder shot's excess, a new window with diminishing returns, distance falloff, no gain without loudness, from a friendly shot, with `HEARING` disabled or the setting at 0), `test_mp_hearing` (a squadmate of the Server-owned listener is alerted, not suppressed, by HC1-owned gunfire), `test_settings_init` (85 settings, default 8). Full `--hc -j auto` suite 48/48, zero RPT errors, `test_hc_locality` passing.
- *A/B* (`bench_contact`, `bench_attack`, `bench_advance`, two runs of three repeats pooled, plus a three-repeat A/A): mean alertness through a fight rises clearly: `bench_attack` 2.8 → 16.0 (no damage) and 5.9 → 18.7 (damage), `bench_contact` `open_200m` 9.2 → 23.7 (west) and 13.3 → 27.9 (east), `vanilla_200m` west 6.1 → 21.9, all at least 4 standard errors. Everything else is within the A/A's noise, which itself flagged 8 metrics at 2 standard errors, among them `advance_limited` advance +18 m and exposure −0.09. The largest A/B moves: `advance_normal` advance −12 m (standard error 5.8) while `advance_normal_damage` gave +7 m and `advance_limited` +4 m; `attack_red` cover decisions 0.88 → 0.49 per soldier (0.16), which fits press beating cover more often at higher alertness, but `attack_red_damage` moved less (0.71 → 0.53, 0.19) and its press decisions fell. Idle, exposure, shots and survivors unchanged.
- *A/B after friendly and own shots* (`2a19773` against `master`, two runs of three repeats pooled): fight-mean alertness `bench_attack` 3.1 → 28.8 and 4.5 → 29.9, `bench_contact` `open_200m` 8.2 → 33.3 (west) and 14.1 → 33.8 (east), `vanilla_200m` west 8.3 → 35.4, `duel_120m` 17.2 → 26.8 and 13.4 → 29.0; all at least 3.9 standard errors. No other metric reached 2 standard errors. Under `ATTACK` cover decisions again lean lower (0.65 → 0.49, 0.61 → 0.39 per soldier, about 1 standard error each), and shots per soldier lean lower in `attack_red_damage` (17.9 → 14.3) and `advance_full` (17.1 → 14.5), both 1.9 standard errors, which the A/A run's spread covers. *Watch in playtest*: squads stay switched on through a fight and settle after it (overlay `alert N`), attackers under light fire take slightly less cover, and nothing reads as reckless.

#### D2. Map suppression resistance to the `courage` subskill — ★★ · S · High
- Suppression penalties scale by `1 - skill` (the scalar) today (`bcombat_fnc_calc_bullet_penalty`'s return in `suppression.sqf`, and the batch penalty at the end of `bcombat_fnc_process_danger_queue` in `fsm.sqf`). Since D1, alertness is *not* skill-scaled (only its group escalation to COMBAT keeps the `1 - skill` gate), so D2 must also decide whether `courage` should scale alertness. `courage` is the engine's morale subskill. Mission makers can set it in Eden, and it already drives fleeing. Use `courage` for penalty resistance and recovery speed, and keep `general` for decision quality. This is mission-tangential and needs no new settings.

#### D3. Remove double-counted night/fog spotting penalty — ★★ · S · High
- `bcombat_fnc_visibility_multiplier` (`geometry.sqf:173-181`) halves `spotDistance` at night (0.8 with NVG) and reduces it with fog. The engine already models light. 2.20 notes "AI no longer calculates light influence on targets during daytime", which implies it does at night. The engine also models fog. bCombat therefore penalises twice.
- **Proposal**: remove it from `suppression_apply_skills`, or replace it with a small correction based on `getLightingAt` if H1 shows it is needed. Its other uses (CQB radar range, reveal range) should become light-aware rather than using `sunOrMoon` as a binary.
- *Truth pass (1.22)*: the multiplier is now `geometry.sqf:265-273` and is applied in `suppression_apply_skills` (`suppression.sqf:930`). It still treats an equipped HMD as a night advantage (0.8 instead of 0.5) whether or not it is in use.
- *Reconciled with `gameplay_modernisation_roadmap.md`*: its *vision and skill ownership* point adds a mission-tangentiality problem. `suppression_apply_skills` rewrites `aimingAccuracy` and `spotDistance` from a baseline snapshot taken when the unit became local (`unit.sqf:81-85`), so an Eden or Zeus skill change made during the mission is overwritten on the next tick. This is read from the code, not tested in play. Fix it with D3 (and D2, which also touches skills): refresh the baseline when the mission changes a skill, or adjust by deltas.

**Status: ✅ Released in 1.23.**
- `suppression_apply_skills` no longer scales `spotDistance` by the multiplier. An unsuppressed soldier has the mission's spot distance by night and by day.
- `bcombat_fnc_visibility_multiplier` now scales only bCombat's own ranges: the CQB radar's search radius and reveal's direct-sighting range. It is 0.5 at ambient brightness 0.1 and below, and 1 at 100 and above, linear in the log of brightness between those. It is about 0.73 under a full moon and at least 0.8 with night vision switched on. The fog term is unchanged. A VR probe gave the readings: `getLightingAt` returns `[ambientColour, ambientBrightness, dynamicColour, dynamicBrightness]`. Ambient brightness is 5120 at noon, 2.55 under a full moon and 0.10 on a moonless night. `sunOrMoon` reads 0 under a full moon, and `currentVisionMode` reads 1 for an AI with goggles at night. It can still read 1 after the goggles are removed, so the factor also requires `hmd`.
- Skill ownership: `suppression_apply_skills` remembers the values it wrote (`bcombat_skill_applied`). If aiming accuracy or spot distance differs at the next tick, the mission changed it, and that value becomes the baseline and is republished in `bcombat_skill_orig`. Locality setup forgets the last write, because another machine wrote since. A probe confirmed that `skill` reads back exactly what `setSkill` wrote. Only those two subskills are tracked; bCombat writes no others.
- Tests: `test_night` (multiplier by light and night vision, spot distance at night, smoke gate) and `test_mission_compat` (rebase).
- `bench_night`: an observer in AWARE and an enemy jogging in from 260 m, by day, on a moonless night with and without NVG, and under a full moon without NVG.
- A/B against `master` (`bench_night`, 12 trials per scenario per build, December 2026):

  | Scenario | detectDist base → head (m) | tDetect base → head (s) |
  | --- | --- | --- |
  | walkin_day (control: same code path by day) | 214 → 222 | 12.8 → 10.6 |
  | walkin_moonless_nvg | 122 → 131 | 37.2 → 34.8 |
  | walkin_moonless_no_nvg | 11 → 12 | 66.8 → 66.5 |
  | walkin_fullmoon_no_nvg | 30 → 32 | 61.9 → 61.4 |

  The night deltas are no larger than the daytime control's, where nothing changed, so removing the double count made no measurable difference to when a soldier spots an enemy walking in. The engine's own darkness model sets the range. Doubling the skill did not move it here. Fights the bench does not cover (a target that stops, crawls or sits in cover) may still differ. A playtest should look at night contact ranges. The fix is kept because it removes a second model of something the engine owns, and because it brings the skill-ownership fix with it.

#### D4. `reveal` audit (cheat surface) — ★★ · S · Med
- **Audit correction at 1.25.** The incoming-fire caller and normal gunshot relay skip silenced shots. [`bcombat_fnc_reveal`](../addons/main/lib/geometry.sqf) itself can still apply a reduced boost for a silenced or unseen source. Check the hearing and danger callers as well as the direct CQB reveal. Measure the change in knowledge, downstream decisions and time to lose contact with Enhanced Threat Reveal on and off. A successful visibility check, a group report and a personal sighting are different evidence.
- A3's bearing anchor can replace much of the "know where it came from" need without touching engine knowledge.

#### D5. Native suppression: one source of truth (research spike) — ★★ · M · Low–Med
- The engine has its own suppression (`getSuppression`/`setSuppression`, `AIBrainSuppressionComponent`, per-ammo `suppressionRadius*`). T9 *composes* the two. Spike: drive bCombat's level from `getSuppression` plus events, or push bCombat's level into `setSuppression` so native effects (sway, AI reactions) agree with bCombat's stance and cover decisions. Pick one model and document the mapping.

#### D6. Dice → dispositions — ★★ · M · Med

**Partial through 1.25.** `bcombat_fnc_initiative_disposition` seeds one published boldness value per soldier (`0.45 · courage + 0.25 · general + 0.30 · random`). E6, A8 and B4 already use it.

- Reuse the existing disposition where repeat rolls choose between actions. Keep variation in execution timing separate. Watch for counting courage twice if D2 changes resistance.
- Add hysteresis to every binary decision (peek, hold, smoke). Variety comes from *who the soldier is*, not from coin flips on every bullet.

---

#### D7. Morale decay tuning: alertness and suppression — ★★ · M · Med

**Released in 1.25** — A recent, precise nearby contact temporarily keeps effective alertness at 20 or higher. Event gains and suppression recovery are unchanged. See [implementation plan §4](cover_decision_implementation_plan.md) for guards, ownership, fixtures and verification.

**Decision and branch implementation, 13 December.** Cedric approved a temporary minimum of 20 for a live non-ignored enemy with perceived range ≤150 m, age in [0,10) seconds and error ≤max(2 m, 20% of range). Use the engine's timestamped knowledge of the nearest enemy on a low read, avoiding a duplicate cache and a scan of contacts. With multiple enemies this can miss a valid second fix. A zero First Contact Alertness setting disables the minimum. Overlay and decision use the effective value. The event accumulator always uses raw decay. No change to gains, posture, suppression, recovery timing or accuracy.

`python3 tools/morale_replay.py` compares fixed inputs and one variable at a time. Pass container logs to replay the same binned event streams. Live replay assumes neutral damage and half skill with measured cover. Its fixed 34-point alternative is a sensitivity check, not the engine winner. `BCB_SAMPLE` includes the actual last decision and rounded margin. Positive penalties reset fractional carry. The normal reaction handler moves the recovery deadline even for zero-penalty posture events, so that clock cannot identify the last positive gain.

| Scenario | Current | Alternative | Decision |
| --- | --- | --- | --- |
| Watched contact, start 25 at 60 s | 6.25 | 5 s hold 7.02, floor 20 | Keep 30 s decay and use the temporary minimum. It vanishes with the fix |
| Single 80 suppression, half skill | 80 s to zero | Delayed onset 82 s | Retain onset. The delay would also affect isolated hits |
| Same, full skill | 66 s | 0.75× proportional 75 s, 1.25× 58 s | Retain recovery. Rate changes alter skill dependence and have less effect near the floor |

`test_alertness`, `test_t9_suppression`, `test_danger_queue` and `test_cover_decide` passed 10/10 each (07eecae7). Retain hold-fire contact and loss of knowledge as playtest regressions.

**Live comparison.** The hearing run provided 996 per-unit log streams for replay across eight variants. The three-repeat comparison from `b242d55` to the working build of `fcb0182` (`a21da5bf`) covered contact, lull, attack and advance. In `teams_150m_red`, west idle fraction changed 0.29 → 0.33 and exposure 0.72 → 0.66. Heavy-attack alertness went 41.65 → 44.92, Press decisions 7.50 → 6.30 and cover decisions 0.67 → 0.31. Normal advance fell from 69.37 to 55.12 m, full-speed advance rose from 61.40 to 66.23 m. These mixed outcomes warrant watching normal progress in play. No further weight or rate change inferred.

**Original design brief before the decision above.**

- **Origin**: Cedric, 12 December 2026, during the A12/F1/F2 playtest ("a cooldown before alertness begins to decay, and that cooldown is refreshed by certain events … explore decay rates. Same for suppression").
- **Today (code)**:
  - **Alertness** (D1, `lib/fsm.sqf`) decays from the moment it is raised, with a fixed 30 s half-life (`bcombat_alert_half_life`). It is decayed on read, with no hold. The playtest showed it near 0 for most of a firefight; D1's background-gunfire follow-up (branch `background_gunfire_alertness`) now feeds it from every shot heard (enemy in full, friendly and the soldier's own at half), about one raise a second at most, so fights hold it around 15–30 in the benches.
  - **Suppression** (`bcombat_fnc_suppression_recover`, `lib/suppression.sqf`) recovers on a 1 Hz tick from about 1 s after the last event. The rate is proportional to the headroom (`bcombat_penalty_recovery` × (100 − level)/100 × skill × health), floored at 1 point/s, and scaled by cover context (`bcombat_fnc_suppression_recovery_factor`). About 100 → 0 in 100 s at defaults. The stance window's timeouts decay separately.
- **Scope: design first.** The item starts with brainstorming and design work that explores the solution space for how both values build up and decay, before anything is built. The design is settled with Cedric, then implemented and tuned by measurement rather than by guesswork.
- **Example ideas** (Cedric's starting points, not a spec; the design work should look past them):
  - a hold before decay starts, refreshed by chosen events (for alertness: gunfire heard, contact, a casualty; for suppression: a near miss, a hit);
  - different curves: exponential (today's alertness), linear, or proportional with a floor (today's suppression), each with its own rate;
  - per-unit variation through the D6 dispositions instead of dice.
- **A concrete case to design for** (Cedric, 12 December 2026): a soldier who knows a live enemy is near should not drift back to calm just because nothing is being fired. Today a lone soldier watching an enemy he may not fire on (GREEN/BLUE, a held target), or an enemy who has gone quiet, loses his contact alertness at the 30 s half-life. Firing keeps him alert since the background-gunfire follow-up (his own shots count at half), but watching does not. A floor or hold tied to the soldier's own perceived knowledge (`targetKnowledge`: a live enemy seen recently, within some range) is the obvious candidate; it is a decay rule, so it belongs here rather than in the gunfire gain.
- **Constraint (D1's settled meaning)**: suppression's acute penalty must keep outweighing any alertness gain. Alertness only rises from danger signals and never falls from being shot at.
- **Dependencies**: after D1's background-gunfire follow-up, which changes what feeds alertness. Should precede final press tuning (A12 part 2, B4) and A4, whose trigger is alertness. D2 (`courage` for suppression resistance) touches the same recovery code.
- **How to verify**: per-soldier traces of both values through `bench_lull` and `bench_attack` fights (the overlay shows `sup N alert N`), A/B on idle, shots, exposure and survivors, and a playtest read of whether squads stay switched-on through a fight and settle after it.

### Theme E — Firing behaviour

#### E1. Fire from cover: peek rhythm & shoot-and-scoot — ★★ · M · Med

**Status: ⏳ Partly done (E6).** T6 now rises two steps when crouching would not clear the cover, using measured stance heights. E6's shift walks up to 6 m along the cover to a spot that sees the enemy, in lulls only. The burst → duck → shift rhythm under fire and reload-driven ducking are still open.

- In Fight/Hold, alternate burst → duck (on reload, or after a 2–4 s exposure budget) → optionally shift 1–2 m along the same cover (C3 hop, wall slots already generated by T4) → re-peek. This avoids peeking from the same pixel indefinitely.
- Use `weaponState` reload phase (exists) and `MagazineReloading` (2.18 EH) for event-driven ducking.

#### E2. Friendly LOF: prevent rather than inhibit (T7 rethink) — ★★ · M · Med
- **Observation**: T7's continuous watcher (0.2 s PFH, `FIREWEAPON` inhibit ownership, post-task holds, sidestep substate) is large, and play results were mixed.
- **Proposal**:
  1. **Prevention by positioning**: A1's friendly-in-lane penalty, so Fight/Hold spots do not put squadmates between shooter and threat. *Done for Fight in A1* (a friendly, civilian or groupmate's reserved destination in the lane rules a spot out), and for Hold since A5, which re-ranks the same way.
  2. **Dispatch-time check only**: one ray when *bCombat* issues `doFire`/`suppressFor`. No continuous inhibit; the engine's autonomous fire remains the engine's business.
  3. Keep sidestep as a C3 direct hop, triggered only at dispatch.
- Then delete the watcher, or keep it as a deep-experimental flag if H1 shows a measurable friendly-fire reduction.

#### E3. Covering & suppressive fire that serves movement — ★★ · S–M · Med

**Status: ⏳ Started (E6).** In a lull, a groupmate's fire in the last 5 s raises a soldier's score for a burst at the perceived position. Bursts that fire into the soldier's own cover are skipped. Nothing requests covering fire for a moving squadmate yet.

- When a squadmate starts an Evade or SmokeDash under a known threat, notify unsuppressed groupmates who have LOS/LOF. One of them lays a burst on the threat or its perceived position. This is "watch six" turned proactive.
- Suppress the perceived position or the **cover object** the enemy was last seen behind, not the enemy entity (MG sustained fire benefits most).

#### E4. Player-led subordinates: CQB radar & frags (opt-in) — ★ · S · High
- `try_combat_actions` and the CQB radar are gated by `!isPlayer (leader _unit)` (`maintenance.sqf:212-226`). Player squads therefore never get bCombat's CQB radar or grenades. Offer both behind the player-group setting, respecting the player's combat mode and hold-fire (existing `may_open_fire`).

#### E5. Return-fire gate review — ★ · S · High
- **1.25 audit.** [`bcombat_fnc_react_return_fire`](../addons/main/lib/suppression.sqf) rolls against both general skill and suppression. These gate one scripted reaction. Hits, danger events, initiative and native fire have other paths. Compare the actual actions and interruptions before changing the rolls.
- *Reconciled with `gameplay_modernisation_roadmap.md`*: also revisit the silencer veto on scripted return fire (`!_isSilenced`, `suppression.sqf:339`) for an observer who already sees the shooter clearly.

#### E6. Initiative in lulls — ★★★ · M · Med

**Status: ✅ Done on branch `evasive_cover_changes` and released in 1.20** (changelog: *Initiative in lulls*). Tests: `test_initiative` and `test_initiative_guards`. Benchmarks: `bench_lull`, and the idle metrics in `bench_evasive_cover`'s `live_duel_40m`.

**Problem.** bCombat only reacts: to a close bullet, a hit, a sighting, a sound. Between those cues, a soldier who knows where the enemy is waits for the engine, and after a bCombat cover sprint the engine often has nothing running. The sprint disables TARGET/AUTOTARGET, the soldier arrives with `currentCommand ""`, and nothing revives the engine's ATTACK. Three things then block every way out in the 40 m wall duel:
- Peeking by stance cannot see over a 2.6 m wall.
- `suppressFor` fires nothing into the shooter's own wall.
- 40 m is inside the 50 m minimum of the suppressive-fire band.

On the branch before this item, the `live_duel_40m` subject fired 2.6 rounds in 30 s and spent 22.3 s of it idle with knowledge of the enemy. Waypointless chase is rare by design (T2), so it does not fill these lulls.

In team fights the commonest lull is different. A temporary gate probe classified every idle-with-knowledge sample in the `bench_lull` 4v4 fixture (200 m YELLOW and 150 m RED, two runs) by the first initiative gate that held it back. 21–40 % were soldiers with an engine `currentCommand "ATTACK"` who stood still and did not fire, 12–37 % had taken incoming fire within the lull, 2–28 % were too suppressed, 4–17 % had knowledge older than 30 s, and only 2–6 % were eligible. The first version treated ATTACK as "the engine is handling it" and so skipped the largest group.

**Approach.** Short, proactive actions that are ordinary tasks, not a planner. Each maintenance tick, `bcombat_fnc_initiative_try` (`lib/initiative.sqf`, called from the COMBAT block in `maintenance.sqf`) looks at a soldier who has had nothing to react to for a lull and takes **one** action. A soldier whose engine ATTACK has stalled (standing, silent for the whole lull) may fire or lay a burst, but never shift or hand back, because the engine still decides where it goes. That action runs at the new lowest task priority `bcombat_task_prio_initiative = 0`, so any reactive trigger preempts it: reactions gate on `bcombat_fnc_has_reactive_task` (a task above initiative priority) instead of `has_task`. Standalone suppressive return fire, the one reaction that issues its own commands outside a task, first ends the initiative task with `bcombat_fnc_task_yield_initiative`, and skips altogether when the initiative task is already firing at the same shooter. Side systems that only nudge an idle soldier (the CQB `doWatch`, hearing scouts) still wait for any task, so they never cut an initiative action short. What the action causes (drawing fire, spotting the enemy) feeds the existing reactions, so the layer needs no interrupt logic of its own. In order:
1. **Fire.** The soldier checks its current stance and each higher one. If the muzzle clears its own cover at that height and the eye sees the enemy, or sees the perceived position while a burst is allowed, it starts a `task_fire` (mode 1). T6 then rises to the needed stance, the engine engages, or `bcombat_fnc_suppress` lays the burst. A mission stance order limits the check to the current stance.
2. **Suppress or shift**, whichever scores higher:
   - **Suppress**: a burst at the perceived position. Score `1.5 + 1 (a groupmate fired in the last 5 s) + 0.5 · (1 − boldness)`. It needs all of:
     - suppressive fire enabled and the primary weapon selected
     - more than 10 rounds and a spare magazine (W3)
     - range inside the suppressive band
     - knowledge younger than `bcombat_target_memory_seconds`
     - no assigned target other than this one (`bcombat_fnc_suppress` refuses any other)
     - no volunteered burst from the group in the last 4 s
     - an open burst line: the first hard surface on the muzzle line is within 6 m of the anchor (the enemy's cover) or at least 70 % of the way there, never the soldier's own wall
   - **Shift**: a short walk along the soldier's cover to a spot that sees the perceived position. Score `1.5 + boldness`. `bcombat_fnc_cover_find_peek_pos` (`cover.sqf`) checks spots 1.5, 3, 4.5 and 6 m to either side, perpendicular to the bearing. A spot qualifies if it has a floor (terrain within 0.6 m of the soldier's feet, or an object surface within 0.3 m, so the top of a sandbag row or crate does not count), is clear, free and unreserved, and the straight walk to it is not hard-occluded at 0.6 m. At crouch or standing height the muzzle must clear a 2.5 m probe and the eye must see the anchor. `bcombat_fnc_task_peek` (`task.sqf`) reserves the spot for the group and walks there with TARGET/AUTOTARGET left **on** (the C2 idea). The walk ends on arrival, as soon as the enemy shows, or after 6 s, and the task then stops any part of it still under way (a leader `doFollow`s itself, anyone else completes a move to where it stands), so no bCombat move outlives the task. A visible enemy gets a fire task at priority 0; otherwise the soldier watches the anchor for up to 3 s inside the task, and the cleanup releases the watch and the reservation. Only soldiers that may reposition, have cover enabled (`bcombat_allow_cover` and the `COVER` AI feature), are not in a bCombat cover hold or an engine ATTACK, are `unitReady`, are not on HOLD/GUARD/SENTRY, and are the leader or out of formation can shift (`bcombat_fnc_initiative_can_shift`). Formation members leave movement to the leader.
3. **Handback**, the last resort. Only after an attempt that drew no contact, and only for a RED group's leader that is not already in an engine ATTACK, with `attackEnabled`, TARGET/AUTOTARGET on, permission to reposition and no HOLD/GUARD/SENTRY waypoint (`bcombat_fnc_initiative_can_handback`): `doTarget` gives the target back to the engine. It is issued outside a task. *Correction (December 2026)*: this item first recorded it as the only such command. It is not: `command_ownership.md` §2.2 lists the others, and invariant 4 in `addons/main/AGENTS.md` now names them.

**Timing and dispositions (D6).**
- Each soldier gets a boldness value once: `0.45 · courage + 0.25 · general + 0.30 · random`. It is published, so it survives a locality change.
- The lull is `bcombat_initiative_lull × (1.5 − boldness)`, with a default setting of 6 s. Activity means the soldier's own shot, incoming fire or the end of any task.
- An attempt that drew no contact (no shot and no incoming fire since) doubles, then triples, the wait before the next attempt. This hysteresis replaces per-tick dice.
- Suppression above `30 + 30 · boldness` vetoes initiative.

**Guards.** Each guard follows the charter's mission tangentiality:
- `is_ai_unit`; player-led groups are excluded as for `try_combat_actions` (E4).
- COMBAT behaviour, no task, not `is_stopped` (mission `doStop`), not `is_command_busy` (player orders), and `currentCommand` either `""`, bCombat's own STOP while holding cover, or a stalled engine `ATTACK` (fire and burst only).
- Standing still, not investigating, inside detail range.
- `may_open_fire` (hold-fire BLUE/GREEN, unit combat mode), `FIREWEAPON`, `TARGET` and `AUTOTARGET`, no T7 LOF inhibit, ammunition. bCombat itself only disables TARGET/AUTOTARGET inside a task or a stop, both of which exclude initiative, so a disabled flag here is the mission's.
- Moves additionally need `can_reposition` (PATH/MOVE, `forceSpeed 0`, garrison) and keep a mission stance order.

**Engine facts confirmed, and how.**
- *Stance heights* (VR probe, `B_Soldier_F` with an MX): `FiredMan` projectiles spawn at 0.27 / 0.92 / 1.40 m (prone / crouch / stand), and `eyePos` is 0.38 / 1.05 / 1.53 m. T6's old table (muzzle 0.22 / 0.80 / 1.50 m, eye 1.05 / 1.55 m) understated the crouched muzzle, so a soldier behind a `Land_CncBarrier_F` (FIRE-geometry top between 0.80 and 0.85 m) was judged unable to fire crouched. The shared table `bcombat_stance_heights` (`movement.sqf`) stores the measured values minus a 0.1 m margin for the muzzle (0.17 / 0.82 / 1.30 m).
- *A cover sprint leaves no engine attack*: in the duel probe the evaded soldier reported `currentCommand ""` and fired almost nothing for the rest of the window. `suppressFor` at its own 2.6 m wall fired no rounds.
- *`currentCommand "ATTACK"` appears only in RED* (VR probe, a two-man group and a lone soldier, 4 s each): in RED both leader and member reported ATTACK within 0.5 s of a reveal, with or without `doTarget`, `commandTarget` or `commandFire`, and stood still for most of the window. In YELLOW `currentCommand` stayed `""` in every variant, even though `getAttackTarget` and `assignedTarget` were set. The `bench_lull` ATTACK samples in the YELLOW scenario therefore come from something the probe did not reproduce (*verify*: most likely group-level engage orders after the first exchange).
- *`doTarget` reassigns the target* (`assignedTarget` set, `test_initiative` handback case) and, in RED, yields `currentCommand "ATTACK"` (probe above).

**Implemented** (deviations from the original plan in italics):
- `lib/initiative.sqf` (new): disposition, lull, burst-line test, target choice (`getAttackTarget` if it is a living enemy, else the nearest known enemy; knowledge younger than 30 s) and the action picker above.
- *Stalled engine attacks*: added after the gate probe above. A soldier in an engine ATTACK may take the fire or burst action; shift and handback still need `currentCommand ""`.
- `task.sqf`: `bcombat_task_prio_initiative = 0`; `bcombat_task_end_time` stamped on every task end; the `task_peek` task with a cleanup that restores only a walking stance bCombat set itself.
- T6 (`task_fire_update_peek`) uses the shared stance table and can rise **two** steps (prone → stand) when crouching would not clear the cover. It rises only as far as it needs to fire.
- `suppression.sqf`: incoming fire may interrupt a peek walk with an evasive cover move (a peek walk is not treated as an explicit move).
- `unit.sqf`: locality loss clears `bcombat_task_end_time`, `bcombat_initiative`, `bcombat_peek_move` and `bcombat_peek_watch` but keeps `bcombat_disposition`.
- *Review fixes* (after the first commits): reactive gates use `has_reactive_task` (`suppression.sqf` smoke, suppressive return fire and watch-six; `maintenance.sqf` grenades and smoke; the `cqb.sqf` engagement gates). Only standalone suppressive return fire calls `task_yield_initiative`, and it stands aside when the initiative task already fires at that shooter. The CQB `doWatch`, hearing scouts and the movement side systems (unstuck, chase, fast move, formation tightening, team moves) still wait for any task, because they would issue competing commands. *A first version also made the CQB watch and hearing scouts yield; it cut the duel subject's rounds from 13.6 to 8.6 in an A/B run, so it was reverted.* The peek walk is stopped, watched and reserved inside its task as described above; TARGET/AUTOTARGET and COVER locks were added; the burst respects the assigned target; the T6 low-cover prone guard reads the prone muzzle from the shared table instead of a hard-coded 0.22 m.
- Settings (Combat category): `bcombat_allow_initiative` (default on) and `bcombat_initiative_lull` (2–30 s, default 6). *No separate cooldown setting: the back-off derives from the lull.*
- *C2 is folded in only partly*: evade moves still disable TARGET (an immediate `doTarget` on arrival pulled the soldier 30 m back out of cover in a probe). Re-targeting became the handback. Peek walks keep targeting on. `sleep (random 0.1)` was not touched.
- *E3 only passively*: a groupmate's recent fire raises the burst score; nothing requests covering fire.
- Not done: A8 exit conditions, B4 utility integration, player-led squads (E4).

**Tests.** `test_initiative` covers:
- fire from prone behind a barrier (priority 0, refreshed to 10 by return fire, clean end, back-off blocks a retry)
- the shift round a tall wall (targeting stays on, the soldier sees the enemy after moving more than 1 m)
- fourteen lock cases on the shift fixture that must do nothing: PATH, COVER, `bcombat_allow_cover` off, TARGET, FIREWEAPON, BLUE, GREEN, mission `doStop`, mission `forceSpeed`, recent fire, recent incoming fire, suppression, `bcombat_enable` off, and a HOLD waypoint (where only firing in place is allowed); TARGET and AUTOTARGET locks on the fire fixture, with an unlocked control
- `has_reactive_task` is false for an initiative task and true once return fire refreshes it; `task_yield_initiative` ends an initiative task and leaves a reactive one alone
- the peek spot is reserved during the walk and released after it; preemption ends the walk (no move to the peek spot is left); a walk that times out stops with its task, and the watch and reservation are released
- a burst is allowed only at the assigned target, or when there is none (`initiative_burst_allowed_at`); a peek spot is never the top of a low prop (chosen by measured height; logged)
- the setting off
- exit paths: preemption by return fire, locality loss and regain, death
- handback in RED, and none in YELLOW
- a stalled engine ATTACK in RED: fire from prone behind a barrier is allowed, a peek walk behind the tall wall is not (the second fixture does not always reach ATTACK behind the wall; the test logs an INFO line when it is not exercised). The rule itself is asserted directly: `initiative_can_shift` and `initiative_can_handback` are false with an engine attack on fixtures where they are otherwise true

`test_phase2_cover_stance` re-checks T6 with the new heights.

**A/B results.** `bench_lull` now also counts initiative attempts per soldier by outcome (`IniFire`, `IniSupp`, `IniShift`, `IniHand`, `IniNone`) and the share of exposure spent in an initiative task (`IniExposed`). Both read `bcombat_initiative`, so they are 0 on builds without this item.

*Initiative alone*: branch before E6 (`bc4b742`) against the final working tree, `run_tests.py ab --base bc4b742 --head . -k bench_lull,bench_evasive --repeat 3`. That is 12 duel trials and 6 trials per team scenario per build. "w" is west, "e" is east. In `vanilla_180m_damage` only west runs bCombat.

| Scenario | Metric | before E6 | E6 |
| --- | --- | --- | --- |
| `live_duel_40m` | rounds fired by the subject | 2.08 | 15.17 |
| | seconds idle with knowledge (of 30) | 23.5 | 10.8 |
| | longest idle stretch (s) | 20.2 | 9.0 |
| | exposed fraction | 0.09 | 0.25 |
| | exposed at the end | 0.00 | 0.17 |
| `teams_200m_yellow` | longest idle stretch w / e (s) | 13.1 / 15.3 | 12.9 / 11.3 |
| | first west shot (s) | 8.9 | 6.7 |
| | west attempts per soldier: fire / burst / shift / none | – | 0.33 / 0.12 / 0.21 / 0.38 |
| `teams_150m_red` | longest idle stretch w / e (s) | 14.8 / 17.9 | 11.6 / 12.3 |
| | first west shot (s) | 6.1 | 3.7 |
| | west attempts per soldier: fire / burst / shift / none | – | 0.21 / 0.21 / 0.33 / 0.38 |
| `vanilla_180m_damage` | west longest idle stretch (s) | 34.3 | 21.8 |
| | west exposed fraction | 0.40 | 0.43 |
| | west alive at the end (of 4) | 3.00 | 2.50 |

Reading the numbers:
- **The 40 m duel is fixed**: the subject fires about seven times as much and idles for half as long. The price is exposure: it ends visible in 17 % of trials, because a peek shift leaves the soldier at the firing spot. Only incoming fire (evasive cover) takes it back; there is no duck-back step yet (E1).
- **Team fights barely change.** The idle fraction stays at 0.34–0.54 in every team scenario. Initiative acts about once per soldier per 90 s, and initiative tasks account for at most 3 % of exposure. The longest lull shortens by 3–12 s in five of six bCombat-side comparisons, and the first shot comes 2 s earlier. The gate probe explains why so little changes: most idle time there is incoming fire within the lull, suppression or stale knowledge. Whether a soldier under fire should return it is the reactive layer's decision (E5's dice gate), not this layer's.
- **No measurable effect on losses against vanilla.** The first three A/B runs all showed west losing about 0.5 more soldiers with E6. The fourth (against `master`, below) went the other way. Pooled over all four runs, which mix `master` and `bc4b742` baselines and the builds with and without the stalled-ATTACK rule, west kept 2.95 ± 1.09 soldiers without E6 and 2.57 ± 1.16 with it (22 and 21 trials, Welch t ≈ −1.1). One no-contact trial is excluded: neither side fired in 120 s. West's exposure did not change. It is still worth watching in playtests.

*Against `master`* (the evasive-cover branch plus E6), final working tree, `run_tests.py ab --base master --head . -k bench_lull,bench_evasive --repeat 3`:

| Scenario | Metric | `master` | branch + E6 |
| --- | --- | --- | --- |
| `live_duel_40m` | rounds fired by the subject | 29.0 | 12.3 |
| | exposed fraction | 0.63 | 0.14 |
| | time to protection (s) | 9.8 (8 of 12) | 3.0 |
| | seconds idle with knowledge (of 30) | 6.1 | 13.2 |
| `teams_200m_yellow` | idle fraction w / e | 0.43 / 0.47 | 0.31 / 0.34 |
| | longest idle stretch w / e (s) | 22.2 / 18.8 | 11.1 / 11.5 |
| | first shot w / e (s) | 13.5 / 13.1 | 6.9 / 8.5 |
| `teams_150m_red` | idle fraction w / e | 0.38 / 0.40 | 0.31 / 0.34 |
| | longest idle stretch w / e (s) | 18.2 / 15.0 | 11.5 / 12.7 |
| `vanilla_180m_damage` | west alive at the end (of 4) | 2.67 | 3.00 (one no-contact trial included) |

Against `master` the duel subject fires less, because `master` never takes cover. It stands in the open and trades fire, exposed 63 % of the time. The branch's evasive cover plus E6 keep it mostly hidden while it still fires 12 rounds. The scripted `bench_evasive_cover` scenarios are unchanged from the evasive-cover work. For example, the exposed fraction in the sustained low-barrier case is 1.00 on `master` and 0.02 on the branch.

**Needs a human playtest:** feel in SP and hosted MP, whether squads now look busy rather than twitchy, MG and AT soldiers, night, buildings (the peek search ignores floors above the soldier), and Zeus-placed groups.

---

### Theme F — Throwables

#### F1. T10 refreshed with 2.18/2.22 commands — ★★ · M · High
- Use `throwables`, `selectThrowable` and `isThrowable` (2.18) instead of the config scan in `find_throwable_muzzle` and `selectWeapon ["Throw", muzzle, mode]`.
- Use the `WeaponChanged` EH, which also fires for Throw muzzle changes from 2.22, and the `AnimStateChanged`/`getAnimationsQueue` (2.22) signals instead of polling `weaponState` and a fixed 2.5 s freeze.
- Face the target with a single `setDir` (or `doWatch` + short wait) instead of the 0.03 s `setDir` loop.
- Keep T10's screen-targeted smoke (landing 12–18 m toward the threat, wind-biased), the multi-segment frag arc check and porch-height relaxation.
- Frags today are evaluated only in the 3 s maintenance sweep for AI-led groups in COMBAT. Moving them into the controller tick (B3) makes them reactive.

**Status: ✅ Released in 1.24 (merged 12 December 2026) from branch `f1_throw_freeze`, after a joint playtest with A12 part 2, B1 and F2.** Plan approved by the maintainer on 11 December 2026.

*Audit before work:* the item still described the code. `task_throw` held a mobile thrower (`forceSpeed 0`, `TARGET`/`AUTOTARGET`/`FSM` off) through a swap to the Throw weapon, a 0.25 s sleep, the `lookat` loop, a wait of up to 5 s for the muzzle to load, a fixed 2.5 s after `forceWeaponFire`, and a swap back. The T10 "screen point" smoke maths is the velocity scaling in `bcombat_fnc_eh_fired`; there is no separate landing-point code.

*Engine facts (VR probe on the 2.22 server, 11 December 2026; the probe was a throwaway test and is not kept):*
- `throwables unit` returns `[[magazine, muzzle, [ids], count], …]`. The muzzle is per magazine: `"SmokeShellRedMuzzle"`, not the base `"SmokeShellMuzzle"`. Chemlights also show an entry with an empty muzzle.
- `currentThrowable unit` has the same shape for one entry. `unit selectThrowable magazine` returns `true` and changes it at once. `isThrowable "HandGrenade"` is `true`, a rifle magazine `false`.
- `unit forceWeaponFire [muzzle, muzzle]` on the muzzle `throwables` reports throws **with the rifle still in hand**: `currentWeapon` stays the rifle, `FiredMan` reports `weapon = "Throw"` and that muzzle. With the base `"SmokeShellMuzzle"` nothing is thrown (the engine flips to Throw and back in one frame).
- A magazine that was not the current throwable loads into its muzzle for about 3 s after `selectThrowable` (`weaponState` element 6 counts up), and `forceWeaponFire` silently does nothing meanwhile. The current one is ready at once.
- Standing, `FiredMan` comes about 0.5 s after `forceWeaponFire`. The throw is an upper-body gesture: no `AnimStateChanged`. Prone, it is a full-body animation (`awopppnemstpsgthwrfldnon_fast_start`/`_end`); `FiredMan` comes about 1.2 s after the command and the animation runs on about 0.6 s more.
- A walking soldier with no `forceSpeed` throws on the move without stopping.
- `doWatch` turns a standing soldier at roughly 60° a second and stops about 20° short of a target 90° off (the upper body covers the rest).

*Implemented:*
- `task_throw`: finds `[magazine, muzzle]` through `bcombat_fnc_find_throwable`, picks the magazine with `selectThrowable` only when it is not already current, `doWatch`es the target, and waits until the muzzle is loaded and the soldier faces within 25° of the target or 0.6 s have passed. Then one `setDir` and `forceWeaponFire` on that muzzle. It releases as soon as `FiredMan` clears `bcombat_throw_override`, or 2 s after the command if no grenade comes. A prone throw also waits up to 1 s for its full-body animation to end. The windup hold (`forceSpeed 0` and the AI features, for mobile throwers only) is unchanged. The 5 s cap on the windup stays.
- *Batch review fixes (11 December 2026):* the readiness check also requires the muzzle's loaded magazine to be the one chosen (it matters only for modded muzzles that load several magazines). And once `forceWeaponFire` is issued, the override carries the time it was issued, and `task_throw_cleanup` keeps it for `FiredMan` until 2 s after that, so a throw cut by another clear (F2's grenade evasion) would still get its distance and cooldown if the grenade came. In `test_throwables`, though, a `task_clear` right after `forceWeaponFire` or 0.2 s into the gesture made the engine drop the throw every time (8 of 8 runs): no grenade, no cooldown, and the kept override expired. So the case the reviewer described does not arise in practice, and the fix is only a safeguard.
- `task_throw_cleanup` no longer restores a saved weapon. It selects the primary only if the soldier somehow holds the Throw weapon. `bcombat_task_saved_weapon` and `bcombat_rotating` are gone.
- `bcombat_fnc_lookat` is deleted (H4). Nothing else called it.
- `weapons.sqf`: `bcombat_fnc_find_throwable` (`[unit, type, preferMuzzle]` → `[magazine, muzzle]` or `[]`) reads `throwables`. `bcombat_fnc_throwable_class` caches the existing frag/smoke rules per magazine (chemlights, IR strobes and non-lethal items are still excluded). `bcombat_fnc_find_throwable_muzzle` keeps its signature as a wrapper, so the callers in `grenades.sqf`, `maintenance.sqf` and `suppression.sqf` are unchanged. The task's argument list is unchanged.

*Deviations from the proposal:* `WeaponChanged` and `AnimStateChanged`/`getAnimationsQueue` are not used. With no weapon swap there is no weapon change to wait for, and the standing throw raises no animation event. The readiness signal is still `weaponState`, polled every 0.05 s for at most 5 s, because it is the only signal that a freshly selected magazine has loaded. The release signal is the existing `FiredMan` handler. The probe's first version waited up to 1.5 s for the engine's turn. That made the throw 0.7 s slower than `master` on the move (A/B below), so the wait is 0.6 s and the single `setDir` finishes a wide turn, much as `lookat`'s 12° every 0.03 s did. Frags in the controller tick (B3) and the landing-point maths are not part of this.

*Tests:* `test_throwables` now checks, for a frag and a smoke throw from a 180° start, that the soldier faces the target within 30° when the grenade leaves and never holds the Throw weapon. A mobile thrower is held during the windup and released within 1.3 s of the throw (measured 0.03 to 0.10 s over 10 runs; `master` holds 2.5 s), with speed, `FSM` and targeting back. A throw whose magazine is removed mid-windup releases the soldier without firing. `test_tasks`, `test_task_invariants` and `test_combat_stress` drop their checks on the two removed variables. `test_throwables` and `test_task_invariants` passed 10/10 under `--repeat 10`. Full suite with `--hc`: 39/41 with zero script errors and `test_hc_locality` passing; the two failures (`test_c3_hop_guards` G9, `test_attack_cover` K2) are ATTACK-timing cases this branch does not touch, and both passed 2/2 on a rerun.

*New benchmark `bench_throw`* (scripted: one soldier, the throw task called directly at an inert friendly dummy, 4 trials per scenario). `--repeat 3` against `master` (12 trials per cell):

| Scenario | Metric | `master` | branch |
| --- | --- | --- | --- |
| frag_static_side (PATH-locked, target 90° off) | tThrow / tRelease | 3.28 / 2.09 s | 3.30 / 0.11 s |
| frag_mobile_side (walking, target 66° off) | tThrow / tRelease / tStill | 1.25 / 2.12 / 3.89 s | 1.35 / 0.11 / 2.00 s |
| smoke_mobile_back (walking, target behind) | tThrow / tRelease / tStill | 1.51 / 2.10 / 5.47 s | 1.35 / 0.11 / 3.07 s |

Landing error moved by about 1 m either way (frag about 10 m, smoke about 16 m from the target in both builds), which is within the noise of 12 trials. Two things this bench shows that F1 did not set out to fix: the PATH-locked thrower takes about 3.3 s to throw in both builds (unexplained; *verify*), and frags land about 10 m from a 22 m target in both builds (the velocity override in `bcombat_fnc_eh_fired`, which F1 leaves alone).

**Needs a human playtest:** whether the snap at the end of a wide turn looks bad next to the old stepped turn, prone and crouched throws, smoke on the move in SP and hosted MP, and grenades thrown by Headless Client AI.

#### F2. Coexist with 2.22 native grenade evasion — ★★ · S · High
- 2.22: "AI units will now shout a warning if an enemy hand grenade is detected nearby before taking defensive actions." bCombat must not **pin** soldiers next to a live grenade: no `forceSpeed 0` fire pause, cover hold or throw freeze.
- On a grenade `Suppressed` event (B1), clear bCombat pins immediately and let the engine evade. Optionally add an Evade move (A2) that runs away from the grenade's position.

**Status: ✅ Released in 1.24 (merged 12 December 2026) from branch `f2_grenade_evasion` (stacked on `b1_suppressed_only`), after a joint playtest with A12 part 2, B1 and F1.** Decisions settled with the maintainer: enemy grenades only; no bCombat suppression for the grenade itself (its blast adds it as an explosion); soldiers whose `SUPPRESSION` is disabled by the mission are not special-cased; no scripted escape move (below).

*Probe (VR, 2.22, temporary test).* A grenade spawned with almost no velocity fires no `Suppressed` event. A lobbed or really thrown enemy grenade does: on landing, 0.3–0.9 m from the soldier and about 1 s before the blast, together with danger Cause 10 in the same frame. **No soldier moved away from a grenade in any case**, with bCombat's danger FSM or with the vanilla one, standing, prone, stopped (`doStop`, `forceSpeed 0`), with the FSM disabled, as a leader or a member. Only a member already following its leader moved. The 2.22 notes (SPOTREP #00120) promise a shouted warning "before taking defensive actions" and grenade suppression with the event; the probe found the warning-and-suppression part but no evasion move. *Verify* in a playtest whether real fights show any.

*Implemented* (`lib/grenade_evade.sqf`):
- `bcombat_fnc_eh_suppressed` routes a hand grenade (`isKindOf "GrenadeHand"`, cached) from an enemy to `bcombat_fnc_grenade_evade`. Bullets are unchanged.
- `grenade_evade` stops a hop, clears the running task through `task_clear` (its cleanup lifts the fire pause's `forceSpeed 0`, the throw's freeze, a cover move or a peek; `stop_clear` ends a fire pause; `task_rejoin` hands back a cover hold with the new release reason "grenade", checked first) and lifts a crouch or prone that bCombat set. A stance the mission set stays. One decision-log line "grenade / evading" per grenade.
- Until every enemy grenade reported near the soldier is gone, plus 0.5 s (at most 8 s from the last report), `bcombat_fnc_grenade_evading` is true: `owner_may_act` refuses every bCombat action and `stance_set` sets no stance. The record is dropped when the soldier changes locality.
- The escape move was dropped by decision (December 2026, maintainer): weighing a grenade against incoming fire should be one choice, not a rule. A grenade becomes a cost term in A12 part 2's cover score instead (see A12).

*Tests:* `test_grenade_evade` (through the real `Suppressed` handler with live grenades): G1 a friendly grenade changes nothing; G2 a cover hold is released at once with reason "grenade", the soldier is not left in `STOP`, nothing new starts while the grenade is live, the same grenade reported twice logs once, bCombat takes the soldier back after the blast; G3 a smoke throw's freeze (`forceSpeed 0`, FSM off) is lifted and bCombat's prone gives way; G4 a mission's prone order stays; G5 with the whole squad stopped the hold still ends, handed to the stopped leader; G6 a cover move under way ends and the soldier is not left in `STOP`; G7 a second grenade does not shorten the wait for the first. Full `--hc -j auto` suite: 42/43, zero RPT errors, `test_hc_locality` passing. The failure was `test_attack_cover` K3, A12's known flake under concurrent copies: under `--repeat 10` it failed 2 of 10 on `master` and 3 of 10 on this branch (K1, K2, K3 in turn), and no grenade is involved.

*Review fixes (batch review, December 2026):* a hold whose whole squad was stopped used to be kept ("squad stopped"); on a grenade it is now handed to the leader (or the soldier itself). Under a stopped leader the engine goes on reporting `STOP` for the member whatever it follows (VR: `doFollow` on the leader and on itself both left it), so that `STOP` is the leader's halt, not bCombat's. A second grenade used to replace the first one's record; the record now lists them all. The reported doStop/doFollow clash in one frame did not reproduce for a `doMove` cover move (G6 passes without a fix, so none was added). The throw-override clash with F1 (a grenade cutting a throw between `forceWeaponFire` and `FiredMan`) is F1's code and belongs on `f1_throw_freeze`.

*Known limits:* Grenades from modded throwables that do not inherit `GrenadeHand` are not recognised.

#### F3. More smoke use-cases (opt-in) — ★ · S · Med
- Casualty screen: on `UnitKilled`/wounded squadmate in the open, a nearby unsuppressed soldier smokes between the casualty and the threat. No medical or drag logic.
- Break-contact screen: when a leader's group is pinned with no cover (many members Evade-failed), the leader smokes the threat bearing. This is still an individual decision with an emergent group effect.

---

### Theme G — Mission tangentiality & interop

#### G1. Respect the newer AI feature locks — ★★ · S · High
- `disableAI "HEARING"` (2.22) → skip bCombat hearing, investigation and sound-based alertness for that unit.
- 2.22 also added a `disableAI` feature that "blocks all AI leader commanding" (*verify the exact feature name on BIKI*). bCombat must then not issue `doMove`/`doFollow` on that leader's behalf (`move_team`, `investigate`).
- `ignoreTarget` (2.18, group-level): never force fire (`doFire`/`suppressFor`/frag) at a target the group has been told to ignore. Read via `targetKnowledge`'s ignored flag.
- `disableAI "FIREWEAPON"` already used by T7. If a mission set it, keep it (T7 already preserves it).

**Status: ✅ Released in 1.23.**
- `HEARING`: `bcombat_fnc_soundalert` skips a listener whose hearing is disabled. That covers gunshot and grenade alerts, and with them the reveal, the AWARE switch, the danger escalation and the scouts. The engine feature list in the 2.22 server binary ends `… RADIOPROTOCOL, FIREWEAPON, HEARING`.
- Leader commanding: no such feature name is in that list (grep of `arma3server_x64`). Nothing was built; the item stays *verify*.
- `ignoreTarget`: a VR probe showed that `targetKnowledge` gains an 8th element, the ignored flag. The engine also drops the group's knowledge (`knowsAbout` 0, gone from `targets` and `nearTargets`), so bCombat's knowledge-based paths already skip the target. Bullets are not knowledge-based, so `bcombat_fnc_is_target_ignored` now guards `task_set` (fire and throw tasks), `bcombat_fnc_suppress`, `bcombat_fnc_reveal`, `task_fire`'s switch to the assigned target, and its engage loop. There is no unary getter (`ignoreTarget group` fails to compile).
- Test: `test_ai_locks`.

#### G2. Per-unit/group opt-outs, profiles and published events — ★★ · S–M · High
- Document a small API: `_unit/_grp setVariable ["bcombat_disable", true]`, `["bcombat_noCover", true]`, `["bcombat_noThrow", true]`, `["bcombat_profile", "cautious"]` (D6), alongside the existing `bcombat_garrisoned` and `bcombat_allowed_*`.
- Publish local CBA events (`bcombat_coverTaken`, `bcombat_suppressed`, `bcombat_contact`) so missions and other mods can hook in without patching.

#### G3. Interop detection & yield policies — ★ · S · Med
- At PostInit, detect LAMBS (`lambs_danger`), VCOM and ACE (medical unconscious states already handled via `lifeState`), and log a compatibility summary. When a known conflicting `fsmDanger` provider is present, recommend or auto-select the event-driven core (B2).

#### G4. Stop mutating world/unit config that isn't ours — ★ · S · High
- `bcombat_allow_fatigue` → `enableFatigue false` (`unit.sqf:77-79`) uses a deprecated command (stamina replaced fatigue) and is out of scope, like the inventory and skill mutations already removed. Remove it.

**Status: ✅ Released in 1.23.** The setting and the call are removed. `test_settings_init` asserts that the variable is nil. Default installs see no change; servers that had the checkbox off get stamina back on AI.

---

### Theme H — Quality, tooling & configuration

#### H1. Behaviour metrics & A/B "arena" — ★★★ (for the project) · M · High

**In progress at 1.25.** The harness has 14 benchmarks and squad metrics. `vanilla_200m` and `vanilla_180m_damage` use the allowed-sides switch. They keep the mod loaded. *(Note of 24 December 2026: up to v1.29 the side left out was still stopped to fire by the danger fallback, and in these scenes the west beats the east with no mod at all, so west against east is not bCombat against Arma. See `docs/research/true_arma_arms.md`.)* A separately loaded vanilla build and real terrain are distinct comparisons.

**Implemented** (branch `ab_arena`):
- `python3 tools/run_tests.py ab --base <ref> --head <ref|.>` builds each side (a git ref in a temporary worktree, or `.` for the working tree), runs the opt-in benchmark scenarios against both in parallel containers, and writes a markdown table plus raw CSV rows to `.hemttout/test/ab/<run_id>/`.
- Benchmarks live in `tools/test_harness/bcombat_test.VR/bench/` and are listed in the separate `_bench` array in `initServer.sqf`, so the default suite never runs them. They emit `[BCOMBAT_BENCH] key=value` rows and assert only fixture sanity.
- First benchmark, `bench_evasive_cover`: exposed, running, sheltered and low-barrier soldiers under one close pass, a hit, sustained passes and an ordered move into shelter, plus a live 40 m duel. Metrics: time to first protection (build-independent FIRE-LOD ray), exposed and prone fractions, cover and fire tasks, distance moved, ordered-move arrival, rounds fired.
- An A/A run (master against master plus the bench files) matched exactly on every scripted scenario. The live duel did not: exposed fraction was 0.97 on one side and 0.58 on the other with identical code, so live scenarios need several `--repeat` runs and an A/A baseline before a difference means anything.

**Harness throughput** (branch `faster_tests_benchmarks`, December 2026). No mod change.

- **Scheduling.** Ordinary runs default to `-j auto`, sized from CPU affinity, cgroup v2 quotas and available RAM (1.35 GiB per process, a Headless Client counted separately, 20% reserve). `tools/harness_scheduler.py` admits servers under startup and live-process limits shared by every same-user invocation; queue time is outside the shard timeout. `timings.json` keeps the median of the last five passes and the measured server boot, and shard packing accounts for later boot waves.
- **Benchmarks.** A/B pairs balance scenarios across all repeats (`plan.json` maps each pair to the original repeat numbers), `--scenario` filters benchmark/scenario IDs, and git refs build once into `.hemttout/test/builds/`, keyed by commit and HEMTT binary and exported with `git archive` instead of temporary worktrees.
- **Warm iteration.** `run --pool -k <tests>` reuses a checkout-local server: it restarts the mission and loads working-tree SQF through fresh paths with a per-script revision marker, and a missing marker fails the run. Mission, header, config or FSM changes replace the worker. `pool start|status|stop` manage it. Verified on a scratch copy: an edited `lib/*.sqf` line appeared on the next run without a reboot, and a syntax error failed the run and stopped the worker (the message names the missing marker; the compile error itself is in the server log).
- **Test splits.** `test_halt_cover` (now with `_leader` and `_guards`), `test_lof_safety` (with `_crossing`) and `test_ownership_fight` (with `_leader`) share `halt_*.sqf`, `lof_*.sqf` and `ownership_fight_helpers.sqf`. Every assertion was kept (49, 168 + one new fixture check, 6). `test_hc_locality` overlaps its two HC1 cover observations. `bench_cover_hold` re-attaches subjects a native ATTACK detached before timing starts.
- **Flakes fixed in the split fixtures.** The halted leader's case starts from a settled crouch (see A5's *Long walls* note for the defect behind it); R3 gives the leader's `doMove` again until the engine takes it (under load it was dropped at once: `JOIN`, then no command, `DoNotPlan`); `halt_wall.sqf` refreshes the member's knowledge of the enemy before its "in the open" check and names the placed-enemy error if it fails (1 failure in about 75 runs after the 40 s detection cases, cause not confirmed); M1 waits for the member to stand still, as M2 does (in the full suite, right after `test_ownership_fight`, `_try`'s setPos left it walking at 2.2 m/s and `halt_try` rightly refused a moving soldier).
- **Results** (12-thread host). Full `--hc -j auto`: 86–94 s on 18 shards against 136 s for master's runner at `-j 10`, and 116–125 s for this branch at `-j 10`. The four halt files 10/10 in three batches of `--repeat 10` after the fixes; `test_lof_safety`, `_crossing`, `test_ownership_fight`, `_leader` 10/10; `test_hc_locality` 6/6 with `--hc`. A warm `--pool` run of a short test takes about 1 s after the first. Host CPU during an 18-shard run: about 100% while the first 12 servers boot (15 s), about 70% while the last 6 boot and the first tests start, then about 12%; at `-j 10`, 85–94% during boot, then about 5%.
- **Flaky tests the new packing exposed, not fixed here** (neither file nor the mod changed on this branch). `test_attack_cover` (moveTo under an engine ATTACK; K1 arrives short, K2 runs on past a preemption, K3 times out) failed 1 of 10 alone, and 6 of 20 straight after `test_suppression_fsm`, which the new timings put in the same shard; a bisect of `test_suppression_fsm` found no leaked global (its `bcombat_enable` toggle and function wrappers are restored). `test_c3_direct_hop` hop-3 and `test_fire_bearing` F5 each failed once in eleven full runs of this branch, and master's own `-j 10` run failed `test_c3_hop_guards` G9 once. A full run can therefore be red for reasons outside a change; rerun a failed test with `-k <test> --repeat 10` before treating it as a regression.

**Harness batching** (branch `evasive_cover_changes`):

- Spare worker pairs split each A/B repeat by scenario duration. Each side receives the same scenario assignment, and the runner checks for exactly one metric row per declared trial.
- The live duel uses a 3 km grid. The 300 m VR probe observed cross-trial hearing, targeting and suppression in both runs. The 3 km reruns observed zero cross-trial events. Both live benchmarks check for those events and hits during normal runs.
- `test_initiative_guards` gives the 14 lock and quiet-spell cases their own shard assignment. The decision and cleanup cases remain in `test_initiative`.
- The `test_lof_safety` probe logged a native sidestep stall about 42 cm to the side, with the squadmate still blocking fire at timeout. The live fixture puts the blocker 2.8 m ahead within the existing 3 m gate, gives the wall probe a separate position, and clears the pending HOLD move before starting the live case.
- Verification on six workers took 80 s for all 23 regression tests, including HC locality, and 160 s for one full master-versus-working-tree benchmark repeat. Both builds emitted all 42 trial rows, and the live isolation checks recorded zero events between trials. The 300 m control failed the isolation check.
- The T9 cooldown assertion in `test_suppression_fsm` also failed in the old shard order. A trace showed the subject died before the cooldown deadline, and the engine identified its own hand grenade in a second reproduction. The suppression fixture now holds fire and clears the vehicle assignment and vehicle when the mount case ends.

**Not done yet:** bCombat against vanilla on one real-terrain mission (hills/walls/foliage), H5 script-time budgets inside existing benchmarks, settings preset A against B, and squad-level metrics (stalls, friendly fire, casualties, kill ratio).
- **Methodology note (December 2026, from `cover_stall_recovery`)**: synthetic single-unit benchmarks are great for mechanistic accuracy, **but** behaviour changes should also run a dynamic firefight A/B sanity check (`bench_lull` / `bench_advance`, mindful of run-to-run variance) as a proxy for live feel before merging — `cover_stall_recovery` won heavily in a lone-unit freeze bench while regressing in 4v4 dynamic fights.
- **Scenarios** (extend `tools/test_harness/bcombat_test.VR` and add one or two real-terrain missions): open-field ambush, wall-and-bush duel, halted squad in contact, building assault, night contact, grenade into cover, player-led halt.
- **Metrics per run**:
  - time-to-cover after first crack
  - exposed-seconds under fire
  - cover-hold oscillations
  - shots fired per contact
  - % of fire pauses that ended with a hit
  - stalled-squad seconds (speed < 0.3 with a MOVE order)
  - friendly-fire incidents
  - stuck units
  - casualties and kill ratio
  - script time per frame (H5)
- **A/B**: `bcombat_allowed_sides` already lets one side run bCombat and the other run vanilla, or settings preset A vs B. Run N seeds in parallel containers (`-j`), output a CSV and a small markdown report. This turns "feels better" into "won 64 % vs 41 %, time-to-cover 1.1 s vs 3.8 s".

#### H2. Decision log & "why" overlay — ★★ (DX) · S–M · High
**Partial through 1.25.** Level 70 logs ownership transitions. Level 30 logs the cover winner, runner-up, terms, search status, probe counts, evidence source and dispatch when the comparison runs. The overlay reads the latest cover decision. A history tying alternatives to execution and release, plus candidate visualisation, remains open.
- Per-unit ring buffer of the last ~10 decisions, e.g. `[time, action, top-3 utilities, trigger, leash]`, shown in the existing `bcombat_diagnostic_overlays` overlay. It answers "why did he throw smoke instead of moving?" during playtests.
- Cover visualiser: draw candidate points coloured by score and intent, plus reservations, in dev mode.

#### H3. Settings consolidation & presets (T12) — ★★ · S–M · High
**Status: ⏳ Partly done: `131beff` (from `combat_mode_consolidation`) and the menu split, released in 1.24.**
- **Released in 1.24 via `combat_mode_consolidation` (`131beff`):** separated targeting (`bcombat_allow_targeting` + new opt-out `bcombat_allow_player_group_targeting`) from hidden-target pursuit (`bcombat_allow_pursuit`); reorganised all 82 settings into 8 CBA subcategories with tooltips explaining actual Arma combat-mode (`YELLOW`/`RED`/`ATTACK`) implications; removed `bcombat_allow_tightened_formation` (+ distance) and `bcombat_allow_fast_move`; renamed legacy/inconsistent variables (`bcombat_allow_player_group_halt_cover`, `bcombat_allow_prone_rolls`, `bcombat_prone_roll_chance`, `bcombat_hearing_coef`, `bcombat_hearing_grenade_distance`, `bcombat_allow_overwatch` / `bcombat_overwatch_*`, `bcombat_allow_cqb_radar`, `bcombat_allow_pursuit` / `bcombat_allow_waypointless_pursuit` / `bcombat_waypointless_pursuit_radius`). Pre-2.0 breaking-rename policy recorded in `AGENTS.md`.
- **Menu split (branch `settings_advanced_category`, released in 1.24; asked for by Cedric before the release):** the `bCombat` Addon Options menu had grown too long, so the settings now sit in two CBA categories. `bCombat` keeps the 27 feature switches a mission maker turns on or off from mission to mission: every `bcombat_allow_*` checkbox, `bcombat_enable`, the two eligibility lists (`bcombat_cover_mode`, `bcombat_overwatch_mode`) and `bcombat_grenades_no_los_only`. `bCombat Advanced` holds the 57 values that work on default: distances, burst lengths, cooldowns, timings, the prone-roll chance, the performance knobs of Core & Performance, every Suppression penalty (with `bcombat_allow_lowerground_penalty`, a tuning switch), every Alertness amount and all of Diagnostics (including `bcombat_startup_hint`). Both categories reuse the same subcategory names, so a feature's tuning sits under the heading of its switch. Variable names are unchanged, so saved and `cba_settings.sqf` values still apply. *Tests:* `test_settings_init` now asserts that every `bcombat_*` setting is registered once, that it has a subcategory, that the `bCombat` category holds exactly the 27 switches and that the other 57 are in `bCombat Advanced` (read from `cba_settings_default`, whose entries carry the category at index 4 and the subcategory at index 9, as CBA's `fnc_init.sqf` shows). Full `--hc -j auto` suite: 43/44, zero RPT errors, `test_hc_locality` passing; the failure was `test_attack_cover` K1, the known `ATTACK` tug-of-war flake (5/6 under `--repeat 6`; a menu category cannot change behaviour). *Needs a look in game:* the two menus in Addon Options, in SP and on a server.
- **Still open:** remove `bcombat_cover_mode` (leader-only) and possibly `bcombat_danger_fsm_timeout` once B2 lands; add a **preset** selector (`Vanilla+`, `Tactical` (default), `Cautious`, `Aggressive`) that sets groups of values while still allowing individual overrides.

#### H4. Dead code & legacy alias sweep — ★ · S · High
- ~~`bcombat_fnc_stop`/`stop_loop`~~ (✅ removed in B3a step 1), `bcombat_is_on_foot`, `bcombat_weapon_max_range` aliases, `bcombat_fnc_lookat`, `bcombat_fnc_danger_signal_enemy` (only meaningful while the FSM exists), `bcombat_cqb_radar_params` tuple.

**Status: ⏳ Mostly done (Wave 1 sweep released in 1.23).** The two aliases and the CQB tuple are removed; `bcombat_fnc_targets`' defaults already held the same values. `bcombat_fnc_lookat` is deleted (F1, released in 1.24). `bcombat_fnc_danger_signal_enemy` goes with B2.

#### H5. Hot-path performance budget — ★ · S · High
- Measure per-event cost of `bullet_incoming` (visibility, classify, cover solve) with `diag_codePerformance` in a 60-AI firefight. Set budgets, e.g. ≤ 0.3 ms per bullet event and ≤ 1 ms per frame total for bCombat on a dedicated server, and track them in H1 reports.
- Note: according to the (summarised, *verify*) 2.22 changelog, `lineIntersectsSurfaces` multithreading was removed after crashes, so raycasts stay main-thread. Budget them.

### Theme W — Wildcards (small, individual-level ideas worth a spike)

- **W1. Remembered danger spots** — ★★ · S–M · Med. Each group keeps a short-lived memory (a few minutes) of places where members took fire, were hit or were killed. Cover and route scoring (A1/A7) penalise those spots. It is not omniscient, because the group experienced it. It stops the "third soldier runs into the same kill zone" pattern.
- **W2. Staggered reloads** — ★ · S · Med. A soldier with a part-empty magazine reloads in cover while a buddy is firing (the A8 "buddy covering" signal). Nobody reloads at the same moment as their neighbour if it can be avoided. This is emergent fire discipline from individual rules.
- **W3. Ammo awareness** — ★ · S · High. Low-ammo soldiers stop volunteering suppressive fire and watch-six bursts (`suppression.sqf:242-260`, `:264-326`), and save the rest for direct fire.
- **W4. Respect armour** — ★★ · M · Med. A known enemy armoured vehicle within ~300 m (danger cause 10 / `targets` with vehicle type) biases Evade/Fight toward **full-height** hard cover and buildings, and away from soft cover and bushes. It stays individual infantry behaviour, with no AT tactics.
- **W5. Last-known-position frag** — ★ · S · Med. When a close target ducks behind hard cover (visible → hidden within 2 s, error < 5 m), prefer a frag on the last known position over suppressing the wall. This mostly re-weights the existing frag gate.
- **W6. Indoor rules** — ★★ · S · Med. When `insideBuilding` is true: no prone (clipping), no smoke, shorter fire pauses, frags only through confirmed openings (F1 arc), and Hold positions favour doorways that face the threat bearing.
- **W7. "Crack-thump" distance hint** — ★ · S · Low. Beyond direction (A3), estimate *distance band* from the shooter's weapon class and whether the shot was supersonic. This decides whether a 30 m dash to better cover is reasonable. Speculative; spike only if A3 lands well.

### Exploratory items — original proposals, still to be sized

These ideas came from the maintainer and the reconciliation in §9. §5 proposes when to investigate them. Size and promote each only after checking the premise against the current build.

- **U1. Route exposure before an advance** (December 2026, from a design discussion).
  - **Problem.** Some advances on a target the soldier cannot see cross open ground in view of the target or of other enemies the soldier knows about, and that is where AI soldiers die. bCombat starts some of these advances itself, with no look at the route:
    - the chase, a team `doMove` to the hidden assigned target's `getHideFrom` position (`bcombat_fnc_try_chase_target`, `lib/maintenance.sqf`), gated only by a dice roll against suppression, which goes against charter principle 5;
    - the initiative handback, a `doTarget` that restarts a RED leader's engine attack (`lib/initiative.sqf`);
    - possibly hearing scouts, which walk to a heard position.
  - **Idea.** Measure the route before advancing. Sample the straight line every ~4 m. At each point, check whether any enemy the soldier knows about could see a standing man there (`checkVisibility` from each perceived position, never a true one). The measure is the **longest exposed stretch**, in seconds at running speed, weighted by how many enemies see it, how close they are and whether a groupmate is suppressing them (A8's covering-fire check). This follows the infantry rule of 3–5 second rushes, and is cheaper than a full cover search at every point. Rather than a yes/no gate, the soldier advances only to the last hidden point before a long exposed stretch. If the first stretch is already too long, it fires or suppresses from where it is (E6), waits for covering fire (A8) or uses smoke (A6). Repeated over ticks, this gives cover-to-cover movement from individual decisions, not a squad planner.
  - **Fair knowledge.** Map and terrain knowledge is fair; threat positions come only from perception (`getHideFrom`, `targetKnowledge`, `get_threat_anchor`).
  - **Scope.** Only bCombat's own advances. The engine's RED attack and player-ordered attacks are out of scope: bCombat cannot veto the engine's attack without fighting it (`doStop` against `ATTACK`), and player orders win.
  - **Facts known so far.**
    - `currentCommand "ATTACK"` comes from target assignment. AI-led RED groups got it within 0.5 s of a reveal, and YELLOW never did (E6 probe, December 2026).
    - Soldiers in `ATTACK` stood still for most of that probe window. So `ATTACK` is not the same as advancing: the engine seems to move a soldier only when it cannot engage from where it stands (*verify*).
    - Player-led groups probably get `ATTACK` only when the player orders an engagement (*verify*: the harness has no player, so this needs an editor check).
  - **Measure first.** These decide whether U1 is worth doing:
    1. How far and how often an AI-led RED group's engine attack moves soldiers when the target is hidden, against in view. Log `currentCommand`, `expectedDestination` and distance moved over ~30 s in a VR probe.
    2. How often bCombat's chase and handback actually fire in a fight (`bench_lull`, `test_combat_stress`).
    3. Whether the engine restarts an advance bCombat held back, which would make the check pointless.

    If the engine does most of the advancing and bCombat's triggers are rare, U1 is small.
  - **Dependencies and fit.** It shares its route measure with A7 (cover moves) and A6 (smoke as a way to move), so build that measure once, most naturally with A7, and reuse it. Keep the cost off the per-bullet path: about 75 raycasts for 100 m against 3 enemies is fine on the maintenance tick if cached per soldier for a few seconds (A11).
  - **Static fights are fine; idle ones are not** (maintainer, December 2026). Trading shots across a valley is reasonable, as long as each soldier keeps acting: in cover, peeking, firing, and deciding to stay put. The bad outcomes are a soldier that takes cover and then goes idle without peeking, and one that stays in the open trading shots. So a benchmark for U1 should report idle time (as `bench_lull` and `bench_evasive_cover` do with `idleS`/`maxIdleS`), shots fired and exposure, alongside losses, with an A/A run to judge noise. Time to contact is context, not a target.
  - **Risks.** A straight line misjudges routes that bend around buildings (`calculatePath` returns only the first segment of long paths and fires its handler twice).

- **U2. Act on the second viable contact** (from `gameplay_modernisation_roadmap.md`, *Other changes worth trying*; added in the truth pass, December 2026).
  - **1.25 audit.** `danger_handle_queue` still tests only the highest-priority event after `process_danger_queue` accumulates effects. CQB already selects among several candidates, but still calls `glanceAt` inside the loop. The speed limit lives in the defaults of `bcombat_fnc_targets`.
  - **Original problem** (1.22). The danger queue (`bcombat_fnc_process_danger_queue`, `lib/fsm.sqf:99`) picks one winning event before it checks whether the soldier can fire on it. A discovered squadmate's body can outrank a close enemy, and an occluded first enemy can use up the chance to engage a visible second one. The CQB scan skips anyone moving at 5 m/s or faster (`lib/cqb.sqf:137`, the `_maxspeed` of `bcombat_cqb_radar_params`) and can turn the soldier toward several candidates in one pass.
  - **Idea.** Keep every event's morale effect, but choose the action from a short list of actionable contacts: read the engine's `targets` list, keep a valid assignment, and pay for visibility checks on a few candidates only.
  - **Test scene.** A runner crossing a doorway, a blocked first target and a player-designated target, in one scene.
  - **Fit.** A bounded source of options for B4 and E5. Keep an explicit assignment authoritative.

- **U3. Let the player break contact** (from `gameplay_modernisation_roadmap.md`, *Other changes worth trying*; added in the truth pass, December 2026).
  - **Problem** (checked in the code at 1.22). The threat anchor accepts knowledge up to 60 s old, and knowledge of unknown age (`-1`), if the precision checks pass (`bcombat_fnc_get_threat_anchor`, `lib/geometry.sqf:62-86`). Maintenance can reissue pursuit of an invisible assigned target on every tick (`bcombat_fnc_try_chase_target`, `lib/maintenance.sqf:86`). A hearing investigation holds off other actions for 20 s (`lib/hearing.sqf:141`), but its expiry does not recall the scout. G1 subsequently added `ignoreTarget` checks. See `bcombat_fnc_is_target_ignored` and `test_ai_locks`. The general anchor still admits unknown age, while `perceived_contact` rejects it and `precise_fix` also requires age under 10 s.
  - **Idea.** Tell a personal sighting, recent incoming fire, a group report and an anonymous sound apart. End a search at a fixed remembered place, on stalled progress, on expiry or on new orders. Keep the waypoint boundary and release free followers.
  - **Overlaps.** G1 (honour `ignoreTarget`, including when a mission sets it mid-fight), U1 (the chase is one of the advances U1 would check), D4 (perceived knowledge), B5 (hearing draws attention to a place).
  - **Test scene.** The player's squad breaks line of sight around a corner and reappears somewhere else.

---

## 5. One possible sequencing

**Proposed order after 1.25, 13 December 2026.** Preserve the playtested baseline. Expand the shared decision where two eligible actions actually compete. The earlier waves are archived below.

### The design to preserve

- **One utility comparison per decision.** Keep immediate events and slower maintenance checks. Use each trigger to gather the relevant options from one snapshot. Compare feasible plans against leaving the current action alone. A soldier may stay in cover and engage. Scoring those as mutually exclusive would lose a good option.
- **Separate permission, preference and execution.** Locality, mission locks, explicit orders, allowed evidence and safety determine eligibility. Score the expected change in protection, exposure, engagement opportunity and progress over a comparable interval, including time and commitment costs. Use suppression, alertness and disposition to adjust those trade-offs. Do not count a benefit twice. [Ownership](command_ownership.md) controls interruption, cleanup and hand-back. Task priorities are unsuitable as utility weights.
- **Keep the work bounded.** Start with [the existing comparison](../addons/main/lib/utility.sqf). A cheap bound may skip measurements only while it covers every eligible rival. Preserve the valid fallback, stable ties and the one-second recheck. Revisit those shortcuts whenever adding an option. Distinguish unknown exposure from measured open ground. Only a committed winner may issue a command, reserve a spot or consume an action cooldown.
- **Measure every change (H1, H2, H5).** Record the trigger, evidence, excluded options, winner and runner-up, actual action and release reason. Link the existing level 30 and 70 records. Measure expensive checks and time in busy frames. Compare exposure, progress, idle time with knowledge, order completion and interruptions. A soldier staying active from good cover is a success. Use same-build repeats to judge noise.

**One preference still acts as a gate inside cover.** With a known threat and a loose pass, moving from suppression 25 to 26 can switch [reactive intent](../addons/main/lib/cover.sqf) from Fight to Evade. An otherwise identical low spot can lose all 15 engagement points. This also affects the smoke override. Test both sides of that boundary. If decisions jump without a useful change in behaviour, trial a declining engagement weight in a separate comparison. Keep fire permissions and the limits of perceived knowledge hard.

### Recommended order

1. **B4 + A6 + D6, smoke versus a cover move.** The [dispatcher](../addons/main/lib/suppression.sqf) can replace a winning move after scoring. The fallback can also try smoke when the cover result is empty. Start by observing both paths with H2. Distinguish no feasible spot, skipped search, failed admission and a deliberate Press. Check the evidence used for the smoke decision against D4, including the current reads of enemy position and motion. A bearing adequate for cover supplies no precise target.

   Compare the existing smoke response, moving now and maintaining the current action in the same units. Use A7's measured exposed metres where available, account for delay and lost visibility, and replace the skill and suppression preference rolls with stable inputs. Keep smoke independently configurable, including with cover disabled. If admission fails, revalidate the fallback against current orders or yield. Do not award the benefit of a future move that the task never performs.

   **Deciding experiment.** Add a paired scenario with equal travel distance and different shelter. Include no cover, unmeasured route, already protected, unavailable smoke and an order arriving during the decision. Check that shelter reduces unnecessary diversions. Measure actual exposure and time to protection on both routes so that simply disabling smoke cannot count as a win. `bench_throw` tests execution and `bench_lull` counts uses. Neither establishes a benefit. Only consider a committed follow-on move if the measurements justify it.

2. **D4 + U3, what the soldier still knows.** Trace personal sight, group reports, recent danger, heard positions and scripted knowledge boosts through [geometry](../addons/main/lib/geometry.sqf), hearing and pursuit. Reuse existing age and precision helpers. Set evidence requirements by use. A cue may justify caution after it stops justifying pursuit. Test loss of sight, changed orders, ignored targets and reappearance elsewhere. Verify that expiry releases only movement bCombat still owns. Measure how often chase, scout and engine movement occur here for U1.

3. **U2 + E5 + D6, a viable response to contact.** Keep event effects independent of action selection. Try a small set of eligible contacts when the top danger event offers no action. Compare scripted responses with continuing what the engine is doing. Audit the separate hit and near-miss decisions before unifying their preferences. Preserve explicit assignments, hold-fire and line checks. Test a blocked first contact, a visible second one, and an assigned target. Track unnecessary switches as well as response delay.

4. **B4 + A5 + E6, voluntary actions.** [Maintenance](../addons/main/lib/maintenance.sqf) tries combat actions, halt, contact and initiative in sequence. Measure how often choices overlap. Start with a stationary soldier who could move to halt cover or act from here. Halt already shares destination scoring. Initiative tries direct fire first, then compares a burst and a shift on a different scale. Calibrate those trade-offs before combining totals. Preserve the halt leash and release rules. Keep the current action available and charge for changing it. Leave independent orders and urgent reactions outside this slow pass.

5. **A4 + C4 + E1, posture and destination together.** Trial a short move with an achievable arrival posture. Compare with staying, ducking here or continuing. Measure protection at actual body height, ability to engage, idle time, progress and rejoin on low and tall cover. Include a mission-fixed posture. [Pilot results](cover_decision_implementation_plan.md) are mixed. Keep Contact Cover off by default. Defer fixed crawl distances and timed peek cycles until the trial shows a need.

### Move independently or wait for evidence

- **B6, C5 and G2** can proceed independently. Prioritise a reproduced lost player order or mission conflict over new behaviours. Test player-led order changes in the editor. The group event alone does not identify the affected soldier. Keep progress recovery for bCombat-owned movement separate from reissuing a mission order.
- **A7, A12 and U1** need distinct evidence. A7 estimates straight-line shelter against one threat. A12 observes actual movement. U1 proposes predicting longer advances. Attribute movement first. Retain wall and building detours, attack timeouts and the intermittent north-wall exposure case as regressions. Avoid a pathfinding expansion until route errors explain a material share of failures.
- **D2 and D5** can wait. Keep D7 settled. Changing resistance or recovery while expanding utility would move the baseline. Courage already contributes to boldness. **E3 and W3** fit later as inputs to individual choices. Let coordination emerge from individual decisions.
- **H5** should guide broader caching (A11), scheduling (B3b) and state changes (B7). **B2 and B5** need event coverage and multiplayer delivery evidence respectively. Profile cost separately. Keep formation observation (A9) distinct from a global config change. Keep C3 and T7 experimental.

<details>
<summary>Superseded December wave plan and sequencing history through 1.24</summary>

The waves are ordered by "unlocks the most behaviour for the least risk". H1 should start in Wave 1 so later waves are judged on evidence.

```mermaid
flowchart LR
    subgraph Wave1["Wave 1 — Quick wins & groundwork"]
        A2["A2 Evade triggers ✅ master (crouch after D1)"]
        A6["A6 Smoke after cover (partly: 1.20 + sweep)"]
        G1["G1 New AI locks ✅ master"]
        D3["D3 Night double-count ✅ master"]
        C2["C2 Latency trim (partly)"]
        C5["C5/H4/G4 Legacy sweep (G4 ✅, H4 mostly, C5 partly)"]
        H1["H1 Arena metrics (in progress)"]
    end
    subgraph Own["Ownership — before Wave 2"]
        B3a["B3a Action ownership ✅ 1.21"]
        H2["H2 Decision log (slice) ✅ 1.21"]
    end
    subgraph Wave2["Wave 2 — Cover intents (gameplay heart)"]
        A1["A1 Intent scoring ✅ 1.22"]
        A3["A3 Fire bearing ✅ 1.22"]
        A5["A5 Halt/slot cover (+ A10 player halt cover) ✅ 1.22"]
        A8["A8 Threat-driven hold & covered rejoin ✅ 1.22"]
        C1["C1 Fire-pause rethink ✅ master"]
        A4["A4 Pre-emptive Fight cover"]
        D1["D1 Suppression vs Alertness ✅ 1.24"]
        A12["A12 Cover in ATTACK (+ B4 utility slice)"]
        A11["A11 Cover caching"]
    end
    subgraph Wave3a["Wave 3a — Engine unlockers & profiling (on demand)"]
        B1["B1 Suppressed-only + F2 Grenade coexistence"]
        B6["B6 CommandChanged (rest)"]
        B5["B5 Network-free hearing"]
        H5["H5 Hot-path budget"]
    end
    subgraph Wave3b["Deferred architecture (evidence-gated)"]
        B3b["B3b Scheduler (if H5 shows need)"]
        B4["B4 Arbiter (if action conflicts hurt)"]
        B2["B2 danger.fsm optional (§8 Q3)"]
        B7["B7 State/compile (if H5/DX warrants)"]
    end
    subgraph Wave4["Wave 4 — Depth & polish (not blocked on Wave 3b)"]
        F1["F1 Throwables (2.5 s freeze fix)"]
        A7["A7 Route exposure"]
        C3["C3 Direct hops (experimental)"]
        C4["C4 Crawl vs dash"]
        E["E1–E6 Firing (E6 ✅ 1.20)"]
        A9["A9 Formation FSM tuning"]
        A10["A10 Engage-at-Will (needs B6)"]
        D["D2/D4/D5/D6"]
        G["G2/G3 API & interop"]
        H3["H3 Presets"]
        F3["F3 Smoke uses"]
        WC["W1–W7 Wildcards"]
    end
    Wave1 --> Own --> Wave2
    Wave2 --> Wave3a
    Wave2 --> Wave4
    Wave3a --> Wave3b
```

**Revised ordering (December 2026, after E6):** build **B3a** (action ownership) with the H2 decision-log slice *before* Wave 2, and leave B3b (the scheduler) to evidence from H5. E6 showed that the porting cost compounds: making one low-priority behaviour interruptible took changes in suppression, maintenance, CQB and hearing, and every Wave 2 cover item adds another claimant on movement. B3a keeps today's cover behaviour, so the intent model in Wave 2 is still designed through playtests; it is built on the owner instead of being ported to it afterwards. Start Wave 2 with A8, which changes the hold that B3a's first migration takes over. See B3a and `command_ownership.md`.

**Recalibration (6 December 2026, post-Wave 1 sweep & freeze investigation):** Wave 3 is split so big architectural rewrites (**B3b, B4, B2, B7**) no longer sit conceptually in front of remaining gameplay work (**F1, E1, A7, C3, C4**). Pull **H5 (hot-path profiling)** into Wave 3a, since **A11, B3b** and **B7** all gate on its evidence, and pair **B1** with **F2** on the shared `Suppressed` EH boundary.

**Progress on `master` (6 December 2026, post-1.22).** The ownership step (B3a + H2 slice, 1.21), E6 from Wave 4 (1.20), the core of Wave 2 (A1, A3, A5 + A10 halt cover, A8 in 1.22; C1 + the A8 `STOP` hand-back fix on `master`), and the Wave 1 sweep (A6 roll/night gate, C2 random sleep, D3 + skill baseline, G1, G4, H4 on `master`) are landed, along with the Cause-9 bullet-window starvation fix (`777df29`). In Wave 1, the rest of A6/C2/C5/H1 remain open (B1 and F2 are grouped into Wave 3a). A2's remainder was placed on 11 December 2026: the slot term is released in 1.24 and the crouch is covered by D1's posture window (12 December 2026, `test_evade_posture`). In Wave 2, A4 and A11 remain open (D1 merged 11 December 2026). The diagram marks what is done. *Update (11 December 2026)*: `131beff` (`combat_mode_consolidation`: A10 auto-targeting, C5 and H3 slices) is on `master`, and D1 is on `master`, playtested with A12 (both released in 1.24).

**Next, in order (recalibrated, 6 December 2026):**
1. **C1, fire-pause rethink.** *Merged to `master` (December 2026).* The audit corrected the premise: bCombat's pause reached a squad on the move mostly through return fire and engagements inside 50 m, and most of an advancing squad's standing time is the native Formation FSM's bounding (C1's notes).
2. **Wave 1 sweep (A6 roll/night gate, C2 random sleep, D3 + skill baseline, G1, G4, H4).** *Merged to `master` (December 2026).*
3. **D1 (Suppression vs Alertness), then A12 + A4 (using a focused B4 utility slice) after D1 playtest.** *D1 released in 1.24 (merged 11 December 2026) after a playtest with A12; see D1's status.* D1 removes the 25 % accuracy penalty on first sighting and separates *alertness* (contact) from *suppression* (incoming fire). That clean split unlocks both **A12** (its mechanical half, fixing `ATTACK` vs `owner_move_intact`, was done ahead of D1 and merged to `master` with it on 11 December 2026, released in 1.24; what waits on D1 is adding attack-vector cover weighting, and comparing *continue advancing* vs *forward Fight cover* vs *Evade cover* via a small B4 utility curve + hysteresis) and **A4** (pre-emptive Fight cover on contact). Both must pass `bench_advance` + `bench_lull` (`teams_150m_red`) + playtest so they protect advancing/attacking squads without stalling them.
4. **B1 + F2, and F1 (throw freeze fix).** *All three released in 1.24 (merged 12 December 2026) with A12 part 2, after a joint playtest.* B1 retires the dual Cause-9/`Suppressed` bullet window (the race class behind `777df29`) and unlocks native 2.22 grenade evasion (F2). F1 removes the 2.5 s post-throw freeze and 0.03 s `setDir` loop. F2's escape move became A12 part 2's grenade cost term.
5. **A2's branch (`roadmap_a2`).** *Placed (11 December 2026).* The slot leash was ported as a soft score term, released in 1.24. The casualty trigger and the route rule were dropped (to D1/A4 and A7/B4). The crouch is covered by D1's posture window (`test_evade_posture`, 12 December 2026). See A2's notes.
6. **C3 (experimental, playtest-gated) & Wave 3a/3b.** C3 moves forward only if prototype playtesting proves the clearance/visual trade-off worth taking (rolling stall-abort was tested and dropped as a dynamic-firefight regression). Run **H5** before considering **A11, B3b, B4, B7** or **B2**.

*Superseded:* **Alternative ordering:** if the controller (B3/B4) is wanted *before* the cover rework to avoid writing Wave 2 twice, swap Waves 2 and 3. The cost is a long stretch with no visible gameplay change. I'd lean toward building A1/A2/A5/A8 on the current task system first, then porting them into B3 as its first states. The intent model is the part that needs playtesting, and the architecture is easier to design once the states are known.

</details>

---

## 6. Considered and rejected, or parked

| Idea | Why not (now) |
| --- | --- |
| `setAnimSpeedCoef` for "snappier" soldiers | Cheats physics and animation timing; violates charter 1.3 |
| `combatPace` (2.22) for AI tactical pace | Works only for the local **player** unit |
| Navmesh-based movement | Arma 3 has no navmesh API (none in 2.18–2.22 changelogs); `calculatePath` is the only path exposure |
| Scripted replacement for the native Formation FSM | Native functions (`coverReached`, `formationProvideCover`…) are not callable from scripted FSMs; config tuning (A9) is the viable lever |
| Squad choreography (assigned bounding pairs, flanking waypoints, room clearing orders) | Anti-goal (charter 1.4); pursue the emergent versions (A8 covered rejoin, E3 covering fire) |
| `EnemyDetected` group EH | Reportedly never fires; not present in the 2.22 binary |
| Custom medical, dragging, surrender, forced fleeing | Anti-goals |
| Changing group `setFormation`/`setSpeedMode`/`enableAttack` | Mission-owned (T1) |
| `ignoreTarget` as a bCombat targeting tool | Only respect it (G1); a known crash exists with targets in vehicles |

---

## 7. Engine capability reference (as used above)

"Verified" means one of the following:

- **bin**: the identifier is present in the 2.22 dedicated server binary or game config in the test harness volume.
- **log**: listed in an official SPOTREP changelog (2.18 = #00115, 2.20 = #00118, 2.22 = #00120).
- **code**: already used successfully in this repo.

The BI wiki refused automated fetches during this research. Exact parameters marked *verify* need a BIKI read before implementation.

| Capability | Status | Proposed use |
| --- | --- | --- |
| `Suppressed` entity EH; grenade suppression + `suppressionRadiusGrenadeClose`/`dangerRadiusGrenadeClose` | code (T9), log 2.22 | B1, A3, F2 |
| `AmmoExplodedNear` entity EH | bin, log 2.22 (*verify params*) | B2, B5 |
| `UnitKilled` group EH | log 2.18 | A2, B2, F3 |
| `CommandChanged` **group** EH, `[group, newCommand]` (`"STOP"`, `"MOVE"`, `"JOIN"`, `"NO CMD"`). A command to a soldier who has one fires `"NO CMD"`, which can fire inside the command call, then the new command a frame later | bin, VR probe (December 2026, B3a step 1 plan), `test_ownership` | B3a (in use), B6, A5 |
| `KnowsAboutChanged`, `CombatModeChanged`, `FormationChanged`, `LeaderChanged`, `WaypointComplete`, `SpeedModeChanged`, `EnableAttackChanged` group EHs | bin (*verify params*) | B2 (contact); A5 detects a halt from `unitReady` instead (see A5) |
| `FiredNear`, `Fired`/`FiredMan` (non-local delivery) | bin, code | B5 |
| `MagazineReloading`, `WeaponChanged` (+Throw muzzles 2.22) EHs | log 2.18/2.22 | E1, F1 |
| `PathCalculated` + `calculatePath` | bin | A7 |
| `doMove` sets `currentCommand` to `"MOVE"` at once, while `expectedDestination` can still show the previous plan (`DoNotPlan` after a `doStop`) until the engine plans the move | VR probe in `bench_evasive_cover` (December 2026, B3a step 2 A/B) | C5 |
| `setDestination` modes `LEADER DIRECT` / `DoNotPlan` / `DoNotPlanFormation` / `FORMATION PLANNED`; `moveTo`/`moveToCompleted`/`moveToFailed` | bin; Altis Zeus & VR probes (December 2026): `LEADER DIRECT` jams lone leaders in `getUnitState "WAIT"` and breaks subsequent `moveTo` until a `doMove` resets it; neither `LEADER DIRECT` nor `moveTo` bypasses Layer-2 fire holds | A8 (ruled out for C3 under fire) |
| `formationPosition`, `formationDirection`, `formationTask`, `formationLeader` | bin; Altis Zeus (December 2026): `formationTask` reads `"NOTHING"` even while frozen in `Provide_cover__Out` / `DELAY` | A5, A9 (`formationTask` cannot detect cover-move freezes) |
| `getUnitState` (`"WAIT"`, `"BUSY"`, `"PLANNING"`, `"REPLAN"`, `"DELAY"`), `setCombatBehaviour`, `playMoveNow` + `AnimDone` | VR & Altis Zeus probes (December 2026): `"DELAY"` = repeat search after failed plan; `setCombatBehaviour "COMBAT"` + `enableAI "AUTOCOMBAT"` does not pin units against later group `setBehaviour "SAFE"` (`""` is a no-op, `"ERROR"` throws); `playMoveNow` crouch-run with `MOVE`/`PATH` off bypasses Layer 2 but clips straight through solid walls, thin poles and standing men without raycasts | C3, C5 |
| Animation-driven run hand-back (`enableAI MOVE/PATH` mid-run), stop slides, start latency, unknown states | VR probes (December 2026, C3 hardening): with no command the soldier keeps running; a `doMove` right after runs him on the spot (`BUSY`, 0 m/s) for > 1.8 s, so brake first (`playMoveNow` the stop; then about 1.3 s of `BUSY` before a `doMove` moves him). Crouch-run 2.93 m/s, stop slide ~0.65 m; upright run 3.93 m/s, ~0.85 m. From an AI idle animation the run takes 1.8–2.3 s to begin, ~0.6 s from a standing stop. A state the skeleton lacks does nothing | C3 |
| `lineIntersectsSurfaces` against men | VR probe (December 2026): a standing man's `GEOM` is a block ~0.5–0.6 m wide from 0.5 to 1.5 m, hit from every facing and at once after `setPosASL`; `VIEW` misses; `FIRE` is patchy; a prone man lies under a 0.5 m ray | C3 (men checked from their positions instead) |
| `disableAI MOVE/PATH`, `forceSpeed` across a locality change | `test_hc_locality` (December 2026): set on the server mid-hop, neither follows the soldier to HC1 | C3, invariant 3 |
| Native `CfgFSMs >> Formation` (states listed in §2.4) | bin (game config) | A9 |
| `findCover`, `isHidden`, `insideBuilding`, `getHideFrom` | bin, code | A11 |
| `getLighting`, `getLightingAt` | bin | A6, D3 |
| `getSuppression` / `setSuppression` | bin, code (T9) | D5 |
| `targets`, `targetsQuery`, `targetKnowledge`, `getAttackTarget` (sooner from 2.18) | bin, code, log 2.18 | A4, B2, B3 |
| `disableAI "HEARING"`; leader-commanding block; `"FIREWEAPON"` | log 2.22 / 2.18, bin | G1 |
| `ignoreTarget` | log 2.18 | G1 |
| `throwables`, `selectThrowable`, `isThrowable`, `getAnimationsQueue`, `getUnitMovesInfo` | log 2.18/2.22, bin | F1 |
| `createHashMapObject`, `compileScript`, `compileFinal`, `diag_codePerformance` | bin | B7, H5 |
| CBA state machine (`cba_statemachine`) | CBA 3.20 in harness | B3 |
| 2.20 multithreaded AI simulation/visibility/target scanning; 2.22 faster sensor visibility | log | Context: engine-side reactions are cheaper; script raycasts are not (2.22 reportedly removed `lineIntersectsSurfaces` multithreading) |
| `combatPace` | log 2.22 | Rejected (player-only) |

---

## 8. Open questions for the maintainer

1. **Contact Cover default (A4)** remains open. The pilot shipped disabled in 1.25. The positive branch playtest gives no separate on/off comparison. Revisit after the §5 posture experiment. A5 halt cover remains on for AI-led groups and opt-in for player squads (`bcombat_allow_player_group_halt_cover`).
2. **Fire pauses (C1)**: is a more "assault-forward" feel desired for advancing squads, or is the current stop-and-shoot rhythm part of bCombat's identity? *Answered (December 2026)*: both, chosen by the mission's speed mode. `LIMITED` keeps the stop-and-shoot rhythm, `FULL` fires on the move, and `NORMAL` splits by role: support weapons keep pausing, riflemen pause only from cover or for one close burst (C1, merged to `master`).
3. **B2 packaging**: is shipping two PBOs (core + optional `danger.fsm`) acceptable for distribution (Workshop and servers)?
4. **A9**: is an optional config-tuning PBO for the native Formation FSM in scope, given that it affects all AI globally while loaded?
5. **T7**: delete the watcher after E2 lands, or keep it as deep-experimental?

---

## 9. Reconciliation with `gameplay_modernisation_roadmap.md` (truth pass, December 2026)

`gameplay_modernisation_roadmap.md` was written separately, from `master` @ `a7605d5` (2 December 2026), and never reconciled until this pass. It is now historical: every proposal in it maps to an item here, or became one (U2, U3), or was folded into an item as a note (D1, D3, E5). Both archives retain their reasoning and test scenes. See the [decision roadmap](decision_roadmap.md) for current work.

| Modernisation roadmap section | Checkpoint item | State at 1.22 |
| --- | --- | --- |
| *Where the old roadmap stands* | §1 | Superseded by §1 and §0.1. Its T9 row ("revise before merge") is resolved: T9 shipped in 1.20 |
| *What triggered cover at the December checkpoint?* | §2.1 | Describes the code before 1.20 (`a7605d5`), as §2.1 does. Its `isHidden` finding (false behind a concrete wall in a VR probe) went against §2.1's "keep `!isHidden` as a pre-filter". The question is moot now: no cover path reads `isHidden` (only the fire pause and return fire do) |
| *Evasive cover under fire* (first implementation, low barriers) | A2, A1, A3 | Done in 1.20–1.22. A2's remainder was placed in December 2026: the slot term was ported, the casualty trigger and route rule were dropped, and the crouch waits for D1 |
| *Lulls after the move* | E6 | Done in 1.20 |
| *Use the soldier's perceived bearing and its uncertainty* | A3 | Done in 1.22 |
| *Preemptive cover at a halt* | A5, A10, A4 | Halt cover done in 1.22 (A5, and A10's player halt cover, opt-in). Settling beside cover on fresh contact while not halted is A4, open. **Conflict, flagged**: it suggests waking the check on group detection; §6 rejects `EnemyDetected`, which reportedly never fires |
| *Read `formationPosition`, `formationLeader`, `currentCommand`, `expectedDestination`, `formationTask`* | A5, A9 | A5 reads the first four. `formationTask` is still unread (A9, A4's coexistence check) |
| *Choose between a wall, smoke and staying engaged* | A6, F1 | Wall first is done (1.20). The local screen position, a move after the throw, and a prompt release after a failed throw are open (A6, F1) |
| *Make movement start sooner and fail gracefully* | C2, C5, H1 | Partly: C5's hand-back fix (1.21). Open: progress-based stuck detection (C5) and timing each interval from cue to arrival, which belongs in H1's metrics |
| *`getUnitState`, `PathCalculated`, native `findCover`* | A7, C5, §7 | Open. It reads native `findCover` as documented to return `objNull`, and §7 lists it as present in the binary. bCombat does not call it, so nothing depends on which is right (*verify* before using it) |
| *Travel posture* (standing for a 2 m shuffle) | C4 | Open |
| *Let a soldier act on the second viable contact* | U2 (new) | Untriaged |
| *Let the player break contact* | U3 (new), G1 | Untriaged; G1 owns `ignoreTarget` |
| *Make hearing draw attention to a place* | B5, G1 | Open (`HEARING` is G1) |
| *Review vision and skill ownership* | D3, E5 | Open. The skill-ownership and silencer-veto points were added to D3 and E5 |
| *Give surprise, sustained pressure and recovery distinct effects* | D1 | Open. The one-witness mutual-support idea was added to D1 |
| *Revisit frag commitment and ammunition use* | F1, F2, W3, W5 | Open; W3 started in E6 |
| *Spend geometry work where it changes the answer* | A11, H5 | Open |
| *Spread background work across frames* | B3b | Deferred; B3b already takes its bar |
| *Keep T7 an experiment with an exit decision* | E2, §8 Q5 | Open; T7 stays opt-in |
| *Prune a setting when its behaviour has an owner* | H3, C5 | Open |
| *Could Arma take back the danger FSM?* | B2 | Open |
| *Branch review of `new_horizons_t9`* | T9, B1 | T9 shipped in 1.20. Point 1 (burst cancellation with T7 off) is fixed per the 1.20 changelog. Points 2 (callback order around the open-rifleman threshold) and 3 (recovery length) were not re-checked in this pass |
| *Playtests that decide the defaults*, debug display | H1, H2 | Partly: six benchmarks and the decision log. Its five test scenes are good candidates for H1's scenario list |
