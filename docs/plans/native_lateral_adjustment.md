# Native lean round the end of cover

Follow-up to [P5a](../decision_roadmap.md#p5a) and [a blocked view near the end of a wall](cover_edge_response.md) · [Released in v1.28](fighting_from_cover.md#release-and-integration) as an experiment, off by default · 2026-12-19 · Base `6123611` (`codex/cover_edge_response`), executable baseline `4cae5aa` · Work `codex/native_lateral_adjustment`: first study `1f86e8e`, corrected prototype `f8f392b`, candidate `978a05c` · Research: [native lateral adjustment](../research/native_lateral_adjustment.md)

## Decision and scope

**The situation.** A kneeling soldier holding cover just inside the end of a full-height wall can see nothing. A rise does not help with a full-height wall, and a walk cannot place him within the 0.1–0.2 m that matters. The game's own kneeling lean (`AdjustR`/`AdjustL`) would let him see and fire round the end while most of his body stays behind it.

**The question.** Can bCombat offer that lean as one more pose in the existing opening comparison, carry it out through the fire task's peek, and always undo it, without:

- a second controller;
- a teleport;
- animation acceleration;
- omniscient knowledge?

**What stays unchanged:**

- the cover search, approach, hold and release;
- the ordinary rise;
- the parent's edge walk;
- every order, lock and permission rule.

The switch is off by default (`bcombat_allow_lean`, "Experimental: Native Lean"). With it off, the added code exits early and the shared functions behave as before.

**The second study.** The coordinator's second brief (2026-12-19) asked for the prototype to be corrected, then tested for practical use:

- The corrections are `f8f392b`, kept as a clean comparison point.
- Obstructed firing became one new trigger in `978a05c`: a round stopped by the soldier's own cover.
- Changing bearings were measured and left alone. They gave no opportunity the soldier could perceive.

**Decisions for the maintainer:**

- whether a fixed 0.17–0.22 m sideways residual per lean is acceptable in play;
- whether a narrow, rarely reached opportunity is worth an experimental switch at all;
- whether the round-stopped look should stay tied to the lean's switch.

## Evidence before implementation

**Confirmed in the first study** ([research](../research/native_lateral_adjustment.md)):

- The AI fires from the adjusted kneel within 0.4–0.6 s when the lean is entered with `playMoveNow` of the entry transition. Entered by the action, or by `playMoveNow` of the settled state, it does not fire or start a move for about 7.2 s. That explains the earlier silence.
- A lean is held indefinitely. Turning, `AWARE` and `setUnitPos` do not end it. A move order walks him off leaned and he stops leaned. **Whoever enters a lean must end it.**
- Every native restore leaves +0.17 m (right) or −0.22 m (left). No replicated command avoids it.
- `PlayerCrouch` sent before the entry transition starts is a no-op.
- On the test wall the right lean protects from 2.25–2.45 m and the left from 2.32–2.42 m. The neutral kneel protects from 2.62–2.75 m on the right only.
- The engine fires only at a contact it still tracks.

**Confirmed in the second study** ([research](../research/native_lateral_adjustment.md#blind-fire-the-sighting-and-the-lull-lean_blindsqf-nine-missions)):

- A `disableAI "ANIM"` lock does not stop the lean's `playMoveNow`. In the coordinator's review of `520d39b`, all nine locked soldiers entered the transition and ended 0.177 m from the hold, so bCombat must check the lock itself.
- When a wall cuts the view, the soldier's own sighting stays current for six to seven seconds, then freezes. A lean in that window hits within about a second. Once the sighting is about 1.5 s old, a lean's first hit takes 11–17 s.
- In that window the engine often fires 11–20 rounds into the wall, all striking within 4 m of the muzzle. It does so when the permission to fire arrives with the wall (37 of 69 probe lanes) or the soldier is already firing (26 of 27). It did not when the wall stood 2 s first (0 of 24). Those shots restart the initiative lull of 3–9 s.
- A round's first strike raises projectile `HitPart`. A round that passes through raises `Penetrated` in the same frame.
- Of 108 projected openings for a crossing contact, 65 had a sighting age of 3.128–15.5 s and 43 had no usable age. None had a confirmed fresh sighting.

**Hypotheses of the first study.** Both held:

- A soldier can decide from his own threat estimate and a projection of the lean. Every leaned sample in the benchmark kept at least two torso points screened.
- Gating on the sighting age avoids leans that never fire. All 44 leaners fired.

**Verify:**

- other walls, weapons and classes;
- multiplayer clients seeing the same pose;
- damage.

## Proposed change

**Triggers.** Three decision points can choose a lean. The lean is only another entry in the comparison they already make.

1. **Voluntary look.** Initiative in Lulls calls `bcombat_fnc_initiative_opening`. It compares continuing, recovering and each feasible rise with `bcombat_fnc_opening_choice`, and now also each feasible lean.
2. **The fire task's own peek.** `bcombat_fnc_task_fire_update_peek` is reached from return fire and other reactive fire. When no rise would see the estimate, it runs the same comparison for a held kneeling soldier.
3. **A round stopped by his own cover** (`978a05c`). A held soldier in the neutral kneel fires, and the round's first strike lands within 3 m of the muzzle on something that is not a man and does not let it through. On the next frame the voluntary look's comparison runs at once instead of after the lull. Only the look over or round the cover is considered, and continuing remains a choice.

**Perceived evidence.** `bcombat_fnc_cover_leans` adds the lean entries. It reads:

- the soldier's personal last-seen age (`bcombat_fnc_opening_age`);
- his own threat estimate (the opening point);
- his own hitpoints and eye;
- fixed per-pose offsets measured once in VR.

For each side it projects the leaned eye and muzzle. It then checks the existing eye and muzzle rays to the estimate and the existing hard-cover test on three torso points, both for the lean and for the kneel the restore will leave. No observer value or true enemy position is read.

The round-stopped trigger adds only the soldier's own round: where it left the muzzle, where it first struck and whether it went through.

**Eligible alternatives.** These are the existing ones: continue, recover, each rise and now each lean. A lean pays like a crouching rise: 3 points of cost plus 4/3 for each torso point given up. `opening_choice` already uses that cost. Ties keep the existing order (continue, recover, rises, then leans), so continuing or an ordinary rise wins a tie. The parent's edge walk, when offered, costs 9 and comes last.

**Hard gates.** These are permissions, not preferences:

- the switch is on;
- the soldier holds bCombat's own STOP (`currentCommand` STOP). An order or an engine ATTACK in its place ends the lean;
- the mission permits animation (`checkAIFeature "ANIM"`), checked at the decision, at the command and while leaned;
- a settled neutral rifle kneel (`amovpknlmstpsraswrfldnon`), on foot;
- the stance request is Middle;
- no earlier lean is still being restored;
- the personal sighting is no more than 2 s old (`bcombat_lean_sight_age`);
- the lean keeps at least two torso points screened (`bcombat_lean_min_screen`), and so does the kneel it leaves;
- fewer than two leans on this hold (`bcombat_lean_per_hold`).

`bcombat_fnc_lean_permitted` holds the first three. The reactive path also needs an owned STOP hold (`_held`) and `may_raise_in_cover`, which holds the existing order, lock, ATTACK and assignment checks. The round-stopped watch also needs:

- a round from the primary weapon;
- a hold that owns the soldier's movement;
- no task of his own;
- at most one decision per maintenance clock.

The after-restore screen and the cap could become utility terms. They are hard gates here because the residual is a consequence the utility does not otherwise see, and repeated leans walk the soldier out.

| Situation | Expected result | Reason |
| --- | --- | --- |
| Held kneel 2.35 m right of centre, fresh sighting, no rise clears | Lean right, first shot in about 0.5 s, torso screened | Lean wins: gain minus cost beats continue and recover |
| Same at 2.72 m (neutral eye clears) | No lean | The neutral kneel already sees; continuing wins |
| Same at 1.39 m, deeper | No lean | The projected eye does not clear |
| Same at 2.55 m | No lean | The lean or the kneel after it bares the torso |
| Sighting 3 s old or more | No lean | The engine would not fire |
| A held soldier in his lull fires, and the round stops in the wall | The look at once: lean, fire | Round-stopped trigger |
| The same round passes through a tin wall | No look | Fire through penetrable cover is left alone |
| Lean, then a personal Move or an engine ATTACK in place of the STOP | The look and its fire pause end at once; restored, moves | Permission lost |
| Animation lock before the decision or before the command | No lean; the other looks are compared as usual | Hard gate |
| Lean, then an animation lock | No command while the lock lasts; restored once it lifts | The mission owns the animation |
| Lean, then heavy suppression | Restored | Suppression drop |
| Lean, then grenade evasion | Restored | Evasion hands him to the engine |
| Lean, then a mission stance order | Restored, so the order applies | `setUnitPos` is ignored while leaned |
| Lean, then a cover move at priority 100 | Restored, moves | Peek cleared on preemption |
| Lean, then reactive return fire on the same contact | Kept while it sees | Same hold and permissions, and the lean still opens |
| Killed or incapacitated while leaned, or a mission animation replaces the lean | The record is released with no command | bCombat no longer owns the body or the pose |
| Lean, peek record lost, task gone, switch off or locality changed | Restored by maintenance | `lean_guard` |
| Two leans already on this hold | No further lean | Residual cap |

**Ownership.** One decision owner and one execution owner.

| Role | Owner |
| --- | --- |
| Choice | `bcombat_fnc_opening_choice`, from the voluntary look, the fire task's peek or the round-stopped look |
| Evidence of a stopped round | `bcombat_fnc_lean_watch_shot`, from `FiredMan` on local AI with the switch on, adds projectile `HitPart` and `Penetrated` handlers to an eligible holder's round. `bcombat_fnc_lean_struck` calls `bcombat_fnc_initiative_try` with its struck flag on the next frame. It issues no command. The look runs through the fire task as before |
| Execution | The fire task's peek: `bcombat_fnc_task_fire_raise` → `bcombat_fnc_lean_enter` (`playMoveNow` of the entry transition). `bcombat_peek_stance` holds the pose name. The stance request stays Middle |
| Hold and residual | The cover hold's `leans` field, cleared with the hold |
| Restore | `bcombat_fnc_lean_exit`, from `bcombat_fnc_peek_clear` (every peek end), the suppression drop, grenade evasion and the guard. One command per exit: `PlayerCrouch` from a kneeling lean, `playMoveNow` of the neutral kneel if the transition has not yet started, the opposite action from a standing or prone lean. The record stays until the animation is out of the adjusted states (`lean_confirm`, from 0.5 s on). After 2.5 s comes one more command, then the record is released (`lean_unconfirmed`). Over a dead, incapacitated, player or remote-controlled soldier, or a pose that is no longer the lean, no command is issued and the record is released. Under an animation lock the restore waits for the guard |
| Keep rule | `bcombat_fnc_task_fire_update_peek` keeps a lean only while `lean_permitted` holds, `may_raise_in_cover` allows it and the lean still sees the estimate. When an order or an ATTACK replaces the STOP, the fire task ends at once |
| Safety net | `bcombat_fnc_lean_guard` from the maintenance tick and the out-of-scope release. It restores any lean whose peek, permission, fire task or scope is gone. That includes the new owner after a locality change (`bcombat_lean` is public) and switching the lean off |

The [command ownership row](../command_ownership.md#21-inside-the-task-registry) records the issuer and cleanup.

**Rejected alternatives**

| Alternative | Why |
| --- | --- |
| `AdjustR`/`AdjustL` actions | About 7 s with no fire, movement or stance change |
| `switchMove` | Local effect and a teleport |
| Walk then lean | `moveTo` ignores goals under about 1 m |
| Q/E | No AI route |
| Graded exit | No partial pose exists |
| The 0.17 m step as a positioning move | It is movement with accumulating drift, and the parent excluded the two-pulse step. Left for a separate study |
| Standing lean | Larger residual, and the opening comparison does not hold standing soldiers in a lean |
| Left neutral window | None exists |
| Relaxing the 2 s sight-age gate | From about 1.5 s a lean's first hit takes 11–17 s |
| Shortening the lull for every look | It would change every look. The evidence concerns only rounds stopped by cover, and the round-stopped look waives the lull on that evidence alone |
| Treating any miss as an obstruction | A miss lands far away. Only a strike near the muzzle that does not penetrate is evidence |
| A periodic look or peek check | A second controller, excluded by the brief |

## Implementation and verification

| Step | Functions or files | Check and expected outcome |
| --- | --- | --- |
| Characterise | [Probes](../research/probes/native_lateral_adjustment/README.md) | Mechanics, fire, exits, walk-then-lean. See the research |
| Mechanical preparation (`905a200`) | `bcombat_fnc_peek_reached` in [suppression.sqf](../../addons/main/lib/suppression.sqf), used three times in [task.sqf](../../addons/main/lib/task.sqf) | Same results: the peek counts as reached when the stance equals the peek. `hemtt check` |
| Lean (`9f123c7`) | New [lean.sqf](../../addons/main/lib/lean.sqf). Lean branches in `cover_rises`, `initiative_opening`, `opening_probe`, `held_fire_intact`, `task_fire_raise`, `task_fire_update_peek`, `peek_reached`, `peek_clear`, `stance_set`, `suppression_step`, `grenade_evade`, maintenance and the owner record. Setting in [config.sqf](../../addons/main/config.sqf) | [test_lean](../../tools/test_harness/bcombat_test.VR/tests/test_lean.sqf) |
| Benchmark (`deae7bc`, `1f86e8e`) | [bench_lean.sqf](../../tools/test_harness/bcombat_test.VR/bench/bench_lean.sqf), `test_settings_init` | A/B below |
| Gates (`c93c8a0`) | Sight age, both screen gates, the reactive path, the trigger in the owner log | `test_lean` exposed and reactive lanes, A/B |
| Corrections (`f8f392b`) | `lean_permitted`, `lean_exit`, `lean_confirm`, `lean_restored`, `lean_unconfirmed` and `lean_guard` in lean.sqf. The keep rule and the order exit in task.sqf. No new look while a lean is restored, in initiative.sqf | `test_lean`, 25 lanes |
| Probes (`e248fd2`) | [`lean_order.sqf`](../research/probes/native_lateral_adjustment/lean_order.sqf), [`lean_blind.sqf`](../research/probes/native_lateral_adjustment/lean_blind.sqf) and their readers | [Movement after an order](#movement-after-an-order), the [research](../research/native_lateral_adjustment.md#blind-fire-the-sighting-and-the-lull-lean_blindsqf-nine-missions) |
| Opportunity benchmark (`101875c`) | `lean_settled_lead`, `lean_crossing` and the opportunity observer in `bench_lean.sqf`. Readers `funnel.py` and `opp.py` | A/B below |
| Round-stopped look (`978a05c`) | `lean_watch_shot`, `lean_shot_hit`, `lean_shot_through` and `lean_struck` in lean.sqf. `eh_fired` in [event_handlers.sqf](../../addons/main/lib/event_handlers.sqf). The struck flag of `initiative_try` and the trigger of `initiative_opening`. The trigger read in `task_fire_raise`. Setting text | `test_lean` `struck` and `through` lanes, A/B |

**Regression.** The [fixture](../../tools/test_harness/bcombat_test.VR/tests/lean_fixture.sqf) places 25 synthetic holds at a `Land_CncWall4_F`, 1.9 m behind it, after a personal sighting in the open. Throughout, no lean record may clear while its soldier is still in an adjusted pose, and no lane that must not lean may show one.

| Lane | Requires |
| --- | --- |
| `right`, `left` | Chosen, entered by the fast transition, fired, residual between 0.05 and 0.3 m |
| `view`, `deep`, `exposed` | No lean |
| `order`, `orderFire` | A personal Move during a lean, chosen by a look or by his own return fire: the fire pause ends at once, restored and moving |
| `early` | A personal Move while the entry transition still plays: restored and moving |
| `pressure`, `grenade`, `stance` | Heavy suppression, grenade evasion or a mission stance order: restored |
| `takeover` | Reactive return fire on the same contact: kept, still seeing. Switching the lean off then restores it |
| `preempt` | A cover move takes over: restored and moved more than 3 m within 12 s |
| `orphan` | The peek record is lost: restored by the guard |
| `reactive` | The soldier's own return fire chooses the lean, logged with trigger "fire" |
| `animLock`, `animLate`, `animReactive` | An animation lock before the decision, between the decision and its command, or before return fire: no lean, and the other choices are still compared |
| `animMid` | The lock while leaned: no command while it lasts, restored once it lifts |
| `death`, `down` | Killed or incapacitated while leaned: released with no command |
| `mission` | A mission animation replaces the lean: released, never restored over |
| `attack` | An engine ATTACK in place of the STOP: no lean is held, and one entered under the STOP ends |
| `struck` | In his lull, his own round stops in the wall in front of him: the look comes at once, leans and fires, logged with trigger "struck" |
| `through` | The same round passes through a tin wall: `Penetrated` registered, no look considered |

On the `right` lane it also asserts no lean:

- with the switch off;
- with an Up stance request;
- at a stale sighting;
- at the cap.

The HC run (inside `test_hc_locality`) moves a leaning soldier's group to the headless client. The guard there must restore him.

**Benchmark.** [`bench_lean`](../../tools/test_harness/bcombat_test.VR/bench/bench_lean.sqf) has four scenarios, nine lanes each, on separate walls.

`lean_settled` uses synthetic settled holds on the edge-fixture recipe at y = −1.9:

- right: 2.25, 2.35, 2.45 and 2.0 m;
- left: −2.35 and −2.0 m;
- three duel lanes with a returning opponent: right 2.35, left −2.35 and right 2.0.

The wall and the permission to fire arrive in the same frame. `lean_settled_lead` is the same with the wall standing 2 s before the permission to fire.

`lean_encounter` uses natural Halt approaches from y = −6.38:

- x = 2.15, 3.5, −2.15, 0, 2.5 and −2.5;
- three duel lanes.

In these three, the opponent is removed at 27 s and a personal Move follows at 28 s.

`lean_crossing` holds the settled recipe with the wall standing before acquisition. The opponent walks from beside the end to behind the cover line at 4 s and back at 46 s. bCombat leaves him alone, and his own FSM, cover and suppression reactions are locked. He is removed at 82 s, and the Move follows at 83 s.

The observer:

- links shots;
- samples the torso screen and view against the opponent's actual eyes;
- records leans, restores, residual and obedience to the Move;
- at 2 Hz in a held neutral kneel, records an *opportunity*: a lean that would see the opponent's actual position by the lean's own clearance and screening rules while the kneel does not. With it go the soldier's own sighting age and whether `cover_leans` would offer the lean against his estimate. The observer never feeds the soldier.

[`funnel.py`](../research/probes/native_lateral_adjustment/analysis/funnel.py) reads the A/B rows into the stages below. [`opp.py`](../research/probes/native_lateral_adjustment/analysis/opp.py) reads the per-opportunity rows.

**What would lead to abandoning it:**

- leans that never fire;
- protected time that falls on lean lanes;
- a lean left in place after an order;
- any change with the switch off;
- a round-stopped look that delays an order or takes fire away from a soldier who was hitting through his cover.

## Results and handoff

The following recommendations record the contributor’s assessment before the maintainer accepted the full build. The stopped-round trigger ships under the same switch as the lean.

### First study (`1f86e8e`)

**Implemented as designed.** After the first pilots, three changes were made to the original design:

- the 2 s sight-age gate, because leans at a contact the engine no longer tracked never fired;
- the after-restore screen gate, because second leans bared the torso;
- the reactive path. The danger FSM's return fire replaced the voluntary look, and the old peek rule then undid the lean.

**Benchmark comparison.** Arma 3 2.22.154089 x64 and CBA 3.20.0.261124. Each side's PBO was built by the runner from the named commit. The `bench_lean` scenarios come from checkout `1f86e8e`. There were five repeats per side, one mission per worker (`-j 10`), and no exclusions. The analyzer confirmed all 68 metrics comparable in each run. Every container finished with no fixture failure and no script error.

| Run | Base → head |
| --- | --- |
| `ab1-fdf924243ffe` | executable baseline `4cae5aa` → `1f86e8e` |
| `ab1-950f35b21af7` | parent `6123611` → `1f86e8e` |
| `ab1-fc8b1e7d774b` | A/A `1f86e8e` → `1f86e8e` |
| `ab1-c3365e325312` | switch off (default): `6123611` → `1f86e8e` on `bench_edge_response` and `bench_opening`, two repeats |

The tested build appears four times: the head of the first two runs and both sides of the A/A. Its counts are listed in that order, then the total.

**Settled holds.** 45 assignments per side: 30 on lean lanes and 15 controls.

| Outcome | `4cae5aa` | `6123611` | `1f86e8e` |
| --- | ---: | ---: | --- |
| Lean-lane soldiers who leaned | 0/30 | 0/30 | 14, 7, 10, 13 · **44/120** |
| Of those, fired from the lean | — | — | 44/44 |
| Protected responders (a linked shot with two or more torso points screened, on the owned STOP) | 0/30 | 0/30 | 14, 7, 9, 13 · **43/120** |
| Protected links | 0 | 0 | 147, 82, 79, 153 · 461 |
| … with all three torso points screened | 0 | 0 | 58, 27, 20, 72 · 177 |
| … with a fresh personal sight at the shot | 0 | 0 | 120, 70, 79, 126 · 395 |
| Leans / restores | 0 / 0 | 0 / 0 | 53 / 53 |
| Control lanes (2.0 m) that leaned | 0/15 | 0/15 | 0/60 |
| Samples with two or more torso points screened | 100% | 100% | 100% in all four |
| Samples with all three screened | 100% | 100% | 92.9%, 95.8%, 94.1%, 93.0% |
| Samples with no torso point screened | 0 | 0 | 0 |
| 3 m towards the next Move | 45/45 | 45/45 | 180/180 |
| Still leaned at or after the Move | 0 | 0 | 0 |

More on the settled holds:

- **First protected link.** It came 2.84–3.11 s after the wall appeared, a per-lane mean.
- **Residual after the last restore.** Exactly +0.17 m after one right lean, +0.34 m after two and −0.22 m after one left lean.
- **Second leans.** Only the 2.25 m lane leaned twice: 9 of 9 leaners there. The second leans, from 2.42 m, kept two points.
- **Screening while leaned.** Over the polls of the first two runs, every leaned sample in that first study kept at least two torso points screened. The [follow-up](../research/native_lateral_adjustment.md#screening-in-the-second-study) found exceptions. That held at every leaned origin, 2.4–2.6 m right and −2.6 to −2.7 m left. The first lean from 2.25 m kept all three in every sample.
- **Time to obey the Move.** Leaners reached 3 m in 3.73–3.97 s, a mean per sample. Others took 3.60–3.79 s.

**Cost under return fire.** On the base builds the duel opponent never fired: the soldier was never visible. On the tested build, 11 of 40 duel lean-lane soldiers leaned. The opponent then fired 241 rounds and registered 8 hits on them. Damage was off.

**Missed leans are blind fire.** On the tested build, every one of the 76 lean-lane soldiers who did not lean fired into the wall instead, with no link. On the bases, 13/30 and 8/30 lean-lane soldiers never fired at all. Every other lean-lane soldier fired blind there too. The lean seemed to reach the soldiers who otherwise sat silent, not those who fired blind. Changes in the lean rate between samples of one build (7–14 of 30) were larger than any difference between runs. The second study traced the cause and added the round-stopped trigger (below).

**Natural encounter.** No lean in any of the 180 assignments of the tested build. Protected responders were 9, 13, 9 and 10 of 45, against 10 on the parent and 0 on `4cae5aa`. All of them come from the inherited edge walk: 14, 17, 10 and 12 walks against 13. All 270 encounter assignments on all builds made 3 m on the Move.

**Switch off.** No lean entry appeared in any log.

- **Responders.** The edge encounter had 4 vs 3 protected responders of 18 and all 18 obeyed. Opening scenarios showed 38 vs 54 (hold) and 45 vs 46 (recovery) protected links.
- **Links per actor.** Mean links per actor in the edge encounter were 3.67 and 3.44 on the parent and 2.89 and 1.89 on the head. The parent's own same-build control `ab1-842c3c27498b` ranged 1.67–3.44 per repeat.
- **One missed order.** One edge-change assignment on the head missed its 3 m. It was the edited-route lane, with no edge walk and no claim. The [parent record](cover_edge_response.md#paired-result) documents misses on the same lane on both of its builds.

With the switch off, `cover_leans`, the reactive lean branch and the maintenance guard all exit before doing anything. Read these differences as run-to-run variation.

### Corrections (`f8f392b`)

The coordinator's review of `520d39b` raised four defects, with its own evidence for the animation lock and the order timing. The order and restore timings in the table were measured again here on `520d39b` with [`lean_order.sqf`](../research/probes/native_lateral_adjustment/lean_order.sqf). The fixture's new lanes cover each correction.

| Defect at `520d39b` | Correction | Lanes |
| --- | --- | --- |
| `playMoveNow` was issued under a mission animation lock | The lock is checked at the decision, at the command and while leaned. A restore under the lock waits with no command, and the guard restores once it lifts | `animLock`, `animLate`, `animReactive`, `animMid` |
| A lean could be admitted under a stationary engine ATTACK, only to be cut by the fire task and the guard | A lean needs bCombat's own STOP. Under an ATTACK none is offered, and one entered under the STOP ends when an ATTACK replaces it. Movement authority and the ATTACK are untouched | `attack` |
| A personal Move ended the lean, but the fire pause held for another 2.8–3.0 s | An order or an ATTACK in place of the STOP ends the look and its fire pause at once | `order`, `orderFire`, `early` |
| The record cleared at the command (0.13–0.36 s) while the soldier stayed leaned for about 0.6 s more | One command per exit. The record stays until the animation is out of the adjusted states, with one retry after 2.5 s. No new posture or lean meanwhile | Every restoring lane, and the check throughout |

Two further rules came with them. Over a dead, incapacitated, player-controlled or remote-controlled soldier, or a pose a mission or the engine replaced, the record is released with no command (`death`, `down`, `mission`). Switching the lean off restores a held one (`takeover`).

### Movement after an order

[`lean_order.sqf`](../research/probes/native_lateral_adjustment/lean_order.sqf) gives a personal Move 3 s after the look or return fire begins and times the way out. The order runs are `tmp/logs/order_520d39b`, `order_fix1` and `order_targeting`. All are medians in seconds from the Move, at 2.35 m for lean lanes and 2.72 m for `view` lanes. The `f8f392b` column gives `order_fix1`, then `order_targeting` where it has the lane.

| Lane | What it measures | `520d39b` | `f8f392b` |
| --- | --- | ---: | ---: |
| `blind` (1.39 m, nothing seen) | The engine's own start: 3 m | 3.66 | 3.59 · 3.65 |
| `vol`, look chose the lean | Fire pause released | 2.83 | 0.12 · 0.07 |
| | Restored | 0.73 | 0.71 · 0.73 |
| | 3 m | 5.81 | 4.90 · 4.85 |
| `react`, return fire chose the lean | Fire pause released | 3.02 | 0.13 · 0.07 |
| | Restored | 0.98 | 0.72 · 0.60 |
| | 3 m | 6.12 | 3.97 · 4.72 |
| `volForget`, the contact forgotten at the Move (measurement only) | 3 m | — | 3.72 |
| `volUnwatch`, `doWatch` and `doTarget` cleared at the Move (measurement only) | 3 m | — | 4.59 |
| `volClear`, the task cleared at the Move | 3 m | 3.66 | 4.83 |
| `view`, neutral kneel firing, no task | 3 m | 3.21 | 3.27 |
| `viewClear`, the same with the task cleared | 3 m | 4.19 | 7.88 |
| `viewReact`, return fire from the neutral kneel, no lean | Fire task ended | 4.45 | 4.91 |
| | 3 m | 7.81 | 9.11 (1 of 3 never) |

- **The fire pause.** It now ends within about 0.1 s of the Move instead of about 3 s.
- **The restore.** It takes 0.6–0.7 s and overlaps the start of the move. With the engine's contact forgotten at the Move, a leaner reached 3 m in 3.72 s, against 3.59–3.66 s for a soldier with nothing to see. The restore itself therefore costs almost nothing.
- **What remains.** The other 1.1–1.3 s in `vol` and `react` is the engine's own handling of a contact the soldier still sees. It appears without any lean too: a neutral kneel that sees, with its task cleared at the Move, took 4.19 s in one run and 7.88 s in the other.
- **A finding outside the lean.** Return fire from the neutral kneel (`viewReact`) held the Move for 4.5–4.9 s on both builds before its fire task ended, which fits its minimum engagement time (`engageUntil`). One soldier of three never made 3 m in the probe window. It is not part of the lean and is not changed here. Traced no further.

### Obstructed fire and changing bearings

`f8f392b` against `978a05c` in `bench_lean`. Lean-lane holds: 18 per build in each settled scenario (three repeats), 27 assignments in the encounter and 63 in the crossing (seven repeats). Each cell reads `f8f392b` · `978a05c`. The runs, their composition and the per-scenario detail are in the [research](../research/native_lateral_adjustment.md#where-the-opportunities-are-bench_lean). In each of these runs the base PBO was the one built from `f8f392b` (SHA-256 `ea31d912…`). The head was built from the working tree before the commit, and its PBO is byte-identical to `978a05c`'s (`399814de…`). The observer gained diagnostic rows between runs; the counted metrics did not change.

| Stage | `lean_settled` | `lean_settled_lead` | `lean_encounter` | `lean_crossing` |
| --- | --- | --- | --- | --- |
| 1 Opportunity: a lean would see the opponent screened, the kneel would not | 18 · 18 | 18 · 18 | 0 · 0 | 31 · 30 |
| 2 Perceived: his own sighting at most 2 s old at such a moment | 18 · 18 | 18 · 18 | — | 0 · 0 |
| 3 Eligible: the lean offered against his estimate | 18 · 16 | 18 · 18 | — | 0 · 0 |
| 4 Selected | 7 · 18 (16 by a stopped round) | 18 · 18 | 0 · 0 | 0 · 0 |
| 5 Command issued | 7 · 18 | 18 · 18 | 0 · 0 | 0 · 0 |
| 6 Pose entered | 7 · 18 | 18 · 18 | 0 · 0 | 0 · 0 |
| 7 Fired from the lean | 7 · 18 | 18 · 18 | — | — |
| 8 Reached the opponent with the torso screened | 7 · 18, first at 2.8 · **1.5 s** | 18 · 18, first at 4.0 · 3.8 s | 7 · 7, all by the edge walk | 22 · 21, all from the neutral kneel |
| 9 Protection kept: leaned samples with fewer than two points screened | 0 · 0 | 0 · 0 | — | — |
| 10 Restored, and 3 m on the next Move (all assignments) | 27/27 · 27/27, in 3.90 · 3.94 s | 27/27 · 27/27, in 3.83 · 3.87 s | 27/27 · 27/27 | 62/63 · 62/63 |

At stage 3 on `978a05c`, most soldiers leaned within half a second of the wall, so the 2 Hz observer sampled one moment per hold. In two left holds that moment found no lean offered; both leaned anyway.

**Costs**

- **Rounds into the wall** per lean-lane hold: 11.6 · 1.2 in `lean_settled`, 0.1 · 0.7 in `lean_settled_lead` and 5.2 · 5.3 in `lean_crossing`.
- **Exposure under return fire.** In the settled duel lanes the opponent fired 10 · 28 rounds per soldier, because more soldiers showed themselves. Hits registered were 5 · 5. Damage was off.
- **Residual.** Unchanged per lean: +0.17 m right, −0.22 m left. More leans mean more holds that end 0.17–0.22 m nearer the end.
- **Order.** No change in obedience or in the time to 3 m. The crossing's two misses (one per build) involved no lean.
- **Work.** One pair of projectile handlers per round of an eligible holder, and at most one comparison per maintenance clock. In the crossing the trigger ran 48 times in 63 holds and found no look to take.

**What it shows**

- **Same-frame holds.** The trigger reached every lean-lane soldier, at 1.5 s instead of 2.8 s, and doubled the protected links (4.9 → 10.4 per hold).
- **Wall-first holds.** No blind fire, and the corrected prototype already leaned in every hold. The trigger changed nothing there. The fixture's same-frame timing made the problem look larger than it is when the wall stands first.
- **Natural encounter.** Still no opportunity. The edge walk produced every protected response.
- **Crossing contacts.** Opportunities exist in about half the holds, but only when the sighting is at least 3.1 s old or unavailable. No lean was offered on either build. The soldier was fully exposed while he could see the walker past the end.

### Tests

| Check | Revision | Result |
| --- | --- | --- |
| `hemtt check`, `hemtt build --no-bin` | every commit | No warnings. 24 SQF files at `905a200`, 25 from `9f123c7` |
| `run_tests.py self-test` | `deae7bc`, `4ecdcf0`, `978a05c` | Pass |
| `test_lean`, `test_settings_init`, `test_hc_locality` with HC | `4ecdcf0` | 2/2 each, no script errors |
| `test_lean` | `9f123c7`, then after each gate (`c93c8a0`) | 3/3, 2/2, 2/2, 2/2, 2/2 |
| `test_lean` | `f8f392b` | 3/3 in the last run before the commit, then passed in the full suite. No script errors |
| `test_hc_locality` with HC, while correcting | The working tree before `f8f392b` | 1/2, 3/4, then 4/4. The first failure was the parent's edge-walk stride assertion. In the second, the transfer lane's soldier had a fresh sighting at the usual spot but was offered no lean, so that repeat never tested the transfer. Not traced: the offer is tested against the engine's estimate, which varies between runs |
| `test_lean` | `978a05c` | 2/2 twice, then passed in the full suite. No script errors |
| `test_hc_locality` with HC | `9f123c7`, `1f86e8e` and `978a05c` (in the full suite) | Pass, no script errors |
| Full suite `--hc -j auto` | `9f123c7` | 76/81. `test_settings_init` was fixed (switch registered). Four others passed three focused repeats each |
| Full suite `--hc -j auto` | `1f86e8e` | **79/81**, HC locality passed, 0 script errors |
| Full suite `--hc -j auto` | `f8f392b` | 79/81, 0 script errors. `test_hc_locality` failed on its line-of-fire transfer assertion and passed 3/3 on rerun. `test_cover_launch_waypoints` failed |
| Full suite `--hc -j auto` | `978a05c` | **79/81**, HC locality passed, 0 script errors. `test_hc_cover_launch` and `test_cover_launch_waypoints` failed |
| `test_hc_cover_launch`, `test_cover_launch_waypoints` ×3 with HC, same host load | `978a05c`, then `f8f392b` | 1/3 and 2/3 on `978a05c`; 1/3 and 0/3 on `f8f392b` |

Every cover-launch failure is on the same assertions about the waypoint panel's hop launch ("pending plan at actual first issue", "uninterrupted launch", once "duoCover now has followers"). The parent `6123611` failed `test_hc_cover_launch` on the same assertion in the first study, and `1f86e8e` failed `test_cover_launch_waypoints`. With the switch off, `978a05c` differs from `f8f392b` only by a boolean test in `FiredMan` and an unused fourth element in the opening plan, and `f8f392b`'s lean branches all exit early. The host was shared with another Arma server throughout. No full run of any build has passed every test under `-j auto` on this host. None shows a failure attributable to the lean.

### Playtest

The kit is in the contributor worktree, `tmp/lean_playtest` (the first study's kit is kept as `tmp/lean_playtest_520d39b`):

- `@bCombat/addons/bcombat_main.pbo` built from `978a05c`;
- `LeanResponse.VR`, an Eden observation mission adapted from the parent's `EdgeResponse.VR`;
- `PLAYTEST.md` and `SHA256SUMS`.

The zipped kit is `tmp/bCombat-native-lean-978a05c.zip`.

The settled scenes build a bCombat hold just inside the end of a concrete wall, with the benchmark recipe. They are synthetic: an ordinary Halt stops half a metre to a metre deeper. The mission switches the lean on for each scene and restores the setting afterwards. Scenes:

- the lean right and left, quiet and against return fire, with the wall arriving with the permission to fire;
- the wall standing 2 s first;
- a personal Move during the lean;
- an animation lock during the lean, and a mission animation replacing it;
- a contact crossing behind the wall and back;
- controls: too deep, already seeing, and an ordinary approach.

Each scene uses a fresh site, and the wall waits until the soldier has seen the opponent himself. That is scene control only, never fed to the soldier. Soldiers placed where an earlier scene had stood sometimes did nothing at all. In two smoke runs at one reused site, 4 of 22 lean scenes did nothing. The one traced never knew of the opponent: `knowsAbout` stayed 0 for 35 s. With a fresh site per scene, all 16 leaned. The cause was not traced. The same pattern may explain the never-acquired holds of the first four-scenario benchmark run, whose scenarios reuse their lane sites.

**Headless smoke run** of all twelve scenes on the kit's PBO, two missions (`tmp/logs/scene_smoke6`): every scene completed and restored its settings, with no script error.

| Scenes | Result in each mission |
| --- | --- |
| Right and left, quiet and return fire | Leaned and fired: 5 of 8 by a stopped round, 3 by the look in a lull. Restored in 0.53–0.73 s |
| Wall first | Leaned by the look in a lull, no round into the wall |
| Order during the lean | The restore began 0.07–0.13 s after the Move and was done within 0.85 s. He then walked about 21 m to the goal. An ordinary initiative step followed his arrival there |
| Animation lock | Restore deferred with no command during the lock, then restored by the guard once it lifted |
| Mission animation | Record released with no command; the mission's prone transition stood |
| Crossing contact | 85–96 rounds, none from a lean. The round-stopped look ran and chose nothing |
| Too deep, already sees | No lean |
| Ordinary approach | No lean; one edge walk |

**Watch for:**

- a round or two into the wall, or none, then the soldier leaning out and firing within about half a second;
- the torso staying behind the wall;
- the kneel after the lean, a hand's width closer to the end;
- the restore on the Move or when the opponent is removed;
- no repeated leaning;
- no gait left after the order;
- nothing at all during an animation lock, and the restore once it lifts.

**Then in ordinary missions with damage:**

- walls of other kinds and heights, and other weapons;
- soldiers who reach cover while firing;
- a lean seen from a remote client;
- an HC transfer mid-lean;
- Zeus orders during a lean;
- whether the residual is noticeable.

No human playtest has been done.

### Contributor handoff

| | |
| --- | --- |
| Branch | `codex/native_lateral_adjustment` from `6123611` (`codex/cover_edge_response`) |
| Corrected prototype | `f8f392bf0f7dd39b87c5b8b9029f9457563395e2`, the comparison point |
| Tested gameplay commit | `978a05c4df3a31571685fd6ea63981050d2d93da`. Every second-study benchmark and the full suite above |
| Branch tip | The documentation commit that adds this record. Documentation does not enter the PBO |
| Playable PBO | `bcombat_main.pbo` built by `hemtt build --no-bin` at `978a05c`, SHA-256 `399814de2e97ac2bd9c9a9f415e550ee5d27d1a51ce5577b31775830caf5caea`. `f8f392b`: `ea31d91280d243595abf1fa88b0ecee3e87cfc47d05baded51846a76ae820ffd`. First study, built at `4ecdcf0` (the same code as `520d39b`): `bcd2d64fb05a63177d57868e153998b0707f5f71e002c489ec912921634bebda` |
| Evidence | This record and the [research](../research/native_lateral_adjustment.md). Raw A/B directories (all four files kept) in the worktree's `.hemttout/test/ab/`. Probe and test logs in `tmp/logs`. The kit is `tmp/lean_playtest`, zipped as `tmp/bCombat-native-lean-978a05c.zip`. The second study's runs, logs, reader outputs and smoke probes are packed, with a checksum list, in `tmp/bCombat-native-lean-evidence-978a05c.zip`. The worktree is `/home/ced/arma-dev/bCombat-native-lateral-adjustment` on dev.home.arpa |

**Recommendation**

- **Ordinary gameplay.** Not yet. Keep it experimental and off by default until a playtest shows soldiers reaching the band in ordinary missions.
- **Beyond the edge walk.** Only in settled holds 0.25–0.45 m inside an end, against a contact the soldier still tracks. In the natural encounter and against crossing contacts it added nothing, and the edge walk and the neutral kneel gave every protected response.
- **Obstructed fire as a trigger.** Worth keeping within the switch. The evidence is the soldier's own, it arrives while the sighting is still current, and where no lean is possible it changed nothing measurable.
- **Movement cost.** Understood and acceptable. The restore overlaps the start of the move. The remaining second belongs to the engine's handling of a visible contact, with or without a lean.
- **The limit.** Mostly engine and product. The engine fires only at a sighting it is still renewing, the pose has fixed offsets and no graded form, and nothing places a soldier within 0.2 m. Whether that narrow geometry and the residual justify a switch is a product decision. The engineering issues found were fixed: permissions, restore and trigger.

**Limits for the coordinator:**

- No merge, release or version change.
- No roadmap or workpad edit.
- The lean is narrow: one wall, one rifleman, the kneel only.
- Ordinary Halt never reaches it, and a moving contact never makes it eligible.
- Every lean costs 0.17–0.22 m of position.
- Opponents shoot at a leaning soldier.
- The round-stopped look is tied to the lean's switch. With the lean off nothing changes.
- Inherited from the parent and not re-examined here: the transfer hazard before a first stride, waypoint-edit misses.

**Next steps, as separate studies:**

- the same round-stopped evidence for soldiers without the lean, for whom the comparison would offer a rise or the edge walk sooner;
- the 0.17 m lean-and-restore step as a deliberate move;
- the reactive fire task holding a personal Move for 4.5–4.9 s in the neutral kneel;
- whether a fast-transition entry also removes the [seven-second silence of the high kneel](../workpad/cover_participation.md#when-to-end-the-pose).
