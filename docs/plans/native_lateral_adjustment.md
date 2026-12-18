# Native lean round the end of cover

Follow-up to [P5a](../decision_roadmap.md#p5a) and [a blocked view near the end of a wall](cover_edge_response.md) · Contributor prototype, awaiting coordinator review and playtest · 2026-12-18 · Base `6123611` (`codex/cover_edge_response`), executable baseline `4cae5aa` · Work `codex/native_lateral_adjustment` · Research: [native lateral adjustment](../research/native_lateral_adjustment.md)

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

The switch is off by default (`bcombat_allow_lean`, "Experimental: Native Lean"). With it off the only code paths added are early exits.

**Decisions for the maintainer:**

- whether a fixed 0.17–0.22 m sideways residual per lean is acceptable in play;
- whether a narrow, rarely reached opportunity is worth an experimental switch at all.

## Evidence before implementation

**Confirmed** ([research](../research/native_lateral_adjustment.md)):

- The AI fires from the adjusted kneel within 0.4–0.6 s when the lean is entered with `playMoveNow` of the entry transition. Entered by the action, or by `playMoveNow` of the settled state, it does not fire or start a move for about 7.2 s. That explains the earlier silence.
- A lean is held indefinitely. Turning, `AWARE` and `setUnitPos` do not end it. A move order walks him off leaned and he stops leaned. **Whoever enters a lean must end it.**
- Every native restore leaves +0.17 m (right) or −0.22 m (left). No replicated command avoids it.
- `PlayerCrouch` sent before the entry transition starts is a no-op.
- On the test wall the right lean protects from 2.25–2.45 m and the left from 2.32–2.42 m. The neutral kneel protects from 2.62–2.75 m on the right only.
- The engine fires only at a contact it still tracks.

**Hypotheses:**

- A soldier can decide from his own threat estimate and a projection of the lean. If so, leans would only start where the observer later finds a protected view. The benchmark polls test this.
- Gating on the sighting age avoids leans that never fire. The benchmark's lean-shot count tests this.

**Verify:**

- other walls, weapons and classes;
- multiplayer clients seeing the same pose;
- damage.

## Proposed change

**Trigger.** Two existing decision points can choose a lean. The lean is only another entry in the comparison they already make.

1. **Voluntary look.** Initiative in Lulls calls `bcombat_fnc_initiative_opening`. It compares continuing, recovering and each feasible rise with `bcombat_fnc_opening_choice`, and now also each feasible lean.
2. **The fire task's own peek.** `bcombat_fnc_task_fire_update_peek` is reached from return fire and other reactive fire. When no rise would see the estimate, it runs the same comparison for a held kneeling soldier.

**Perceived evidence.** `bcombat_fnc_cover_leans` adds the lean entries. It reads:

- the soldier's personal last-seen age (`bcombat_fnc_opening_age`);
- his own threat estimate (the opening point);
- his own hitpoints and eye;
- fixed per-pose offsets measured once in VR.

For each side it projects the leaned eye and muzzle. It then checks the existing eye and muzzle rays to the estimate and the existing hard-cover test on three torso points, both for the lean and for the kneel the restore will leave. No observer value or true enemy position is read.

**Eligible alternatives.** These are the existing ones: continue, recover, each rise and now each lean. A lean pays like a crouching rise: 3 points of cost plus 4/3 for each torso point given up. `opening_choice` already uses that cost. Ties keep the existing order (continue, recover, rises, then leans), so continuing or an ordinary rise wins a tie. The parent's edge walk, when offered, costs 9 and comes last.

**Hard gates.** These are permissions, not preferences:

- the switch is on;
- a settled neutral rifle kneel (`amovpknlmstpsraswrfldnon`), on foot;
- the stance request is Middle;
- the personal sighting is no more than 2 s old (`bcombat_lean_sight_age`);
- the lean keeps at least two torso points screened (`bcombat_lean_min_screen`), and so does the kneel it leaves;
- fewer than two leans on this hold (`bcombat_lean_per_hold`).

The reactive path also needs:

- an owned STOP hold (`_held`);
- `currentCommand` STOP;
- `may_raise_in_cover`, which holds the existing order, lock, ATTACK and assignment checks.

The after-restore screen and the cap could become utility terms. They are hard gates here because the residual is a consequence the utility does not otherwise see, and repeated leans walk the soldier out.

| Situation | Expected result | Reason |
| --- | --- | --- |
| Held kneel 2.35 m right of centre, fresh sighting, no rise clears | Lean right, first shot in about 0.5 s, torso screened | Lean wins: gain minus cost beats continue and recover |
| Same at 2.72 m (neutral eye clears) | No lean | The neutral kneel already sees; continuing wins |
| Same at 1.39 m, deeper | No lean | The projected eye does not clear |
| Same at 2.55 m | No lean | The lean or the kneel after it bares the torso |
| Sighting 3 s old or more | No lean | The engine would not fire |
| Lean in progress, then personal Move | Restored at once, moves | Keep rule needs STOP |
| Lean, then heavy suppression | Restored | Suppression drop |
| Lean, then a cover move at priority 100 | Restored, moves | Peek cleared on preemption |
| Lean, then reactive return fire on the same contact | Kept while it sees | Same hold and permissions, and the lean still opens |
| Lean, peek record lost, task gone or locality changed | Restored by maintenance | `lean_guard` |
| Two leans already on this hold | No further lean | Residual cap |

**Ownership.** One decision owner and one execution owner.

| Role | Owner |
| --- | --- |
| Choice | `bcombat_fnc_opening_choice`, from the voluntary look or the fire task's peek |
| Execution | The fire task's peek: `bcombat_fnc_task_fire_raise` → `bcombat_fnc_lean_enter` (`playMoveNow` of the entry transition). `bcombat_peek_stance` holds the pose name. The stance request stays Middle |
| Hold and residual | The cover hold's `leans` field, cleared with the hold |
| Restore | `bcombat_fnc_lean_exit`, from `bcombat_fnc_peek_clear` (every peek end), the suppression drop and grenade evasion. `PlayerCrouch` from a kneeling lean, `playMoveNow` of the neutral kneel if the transition has not yet started, the opposite action from a standing or prone lean |
| Keep rule | `bcombat_fnc_task_fire_update_peek` keeps a lean outside its opening plan only while the soldier stays on STOP, `may_raise_in_cover` allows it and the lean still sees the estimate |
| Safety net | `bcombat_fnc_lean_guard` from the maintenance tick and the out-of-scope release. It restores any lean whose peek, STOP, fire task or scope is gone, including after a locality change: `bcombat_lean` is public |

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

## Implementation and verification

| Step | Functions or files | Check and expected outcome |
| --- | --- | --- |
| Characterise | [Probes](../research/probes/native_lateral_adjustment/README.md) | Mechanics, fire, exits, walk-then-lean. See the research |
| Mechanical preparation (`905a200`) | `bcombat_fnc_peek_reached` in [suppression.sqf](../../addons/main/lib/suppression.sqf), used three times in [task.sqf](../../addons/main/lib/task.sqf) | Same results: the peek counts as reached when the stance equals the peek. `hemtt check` |
| Lean (`9f123c7`) | New [lean.sqf](../../addons/main/lib/lean.sqf). Lean branches in `cover_rises`, `initiative_opening`, `opening_probe`, `held_fire_intact`, `task_fire_raise`, `task_fire_update_peek`, `peek_reached`, `peek_clear`, `stance_set`, `suppression_step`, `grenade_evade`, maintenance and the owner record. Setting in [config.sqf](../../addons/main/config.sqf) | [test_lean](../../tools/test_harness/bcombat_test.VR/tests/test_lean.sqf) |
| Benchmark (`deae7bc`, `1f86e8e`) | [bench_lean.sqf](../../tools/test_harness/bcombat_test.VR/bench/bench_lean.sqf), `test_settings_init` | A/B below |
| Gates (`c93c8a0`) | Sight age, both screen gates, the reactive path, the trigger in the owner log | `test_lean` exposed and reactive lanes, A/B |

**Regression.** The [fixture](../../tools/test_harness/bcombat_test.VR/tests/lean_fixture.sqf) places eleven synthetic holds at a `Land_CncWall4_F`, 1.9 m behind it, after a personal sighting in the open.

| Lane | Requires |
| --- | --- |
| `right`, `left` | Chosen, entered by the fast transition, fired, residual between 0.05 and 0.3 m |
| `view`, `deep`, `exposed` | No lean |
| `order` | Restored within 2.5 s and moving |
| `pressure` | Restored within 2.5 s |
| `takeover` | Kept, still seeing |
| `preempt` | Restored and moved more than 3 m within 12 s |
| `orphan` | Restored by the guard |
| `reactive` | The soldier's own return fire chooses the lean, logged with trigger "fire" |

On the `right` lane it also asserts no lean:

- with the switch off;
- with an Up stance request;
- at a stale sighting;
- at the cap.

The HC run moves a leaning soldier's group to the headless client. The guard there must restore him.

**Benchmark.** [`bench_lean`](../../tools/test_harness/bcombat_test.VR/bench/bench_lean.sqf) has two scenarios, nine lanes each, on separate walls.

`lean_settled` uses synthetic settled holds on the edge-fixture recipe at y = −1.9:

- right: 2.25, 2.35, 2.45 and 2.0 m;
- left: −2.35 and −2.0 m;
- three duel lanes with a returning opponent: right 2.35, left −2.35 and right 2.0.

`lean_encounter` uses natural Halt approaches from y = −6.38:

- x = 2.15, 3.5, −2.15, 0, 2.5 and −2.5;
- three duel lanes.

In both, the opponent is removed at 27 s and a personal Move follows at 28 s. The observer:

- links shots;
- samples the torso screen and view against the opponent's actual eyes;
- records leans, restores, residual and obedience to the Move.

**What would lead to abandoning it:**

- leans that never fire;
- protected time that falls on lean lanes;
- a lean left in place after an order;
- any change with the switch off.

## Results and handoff

**Implemented as designed.** After the first pilots, three changes were made to the original design:

- the 2 s sight-age gate, because leans at a contact the engine no longer tracked never fired;
- the after-restore screen gate, because second leans bared the torso;
- the reactive path. The danger FSM's return fire replaced the voluntary look, and the old peek rule then undid the lean.

### Benchmark comparison

Arma 3 2.22.154089 x64 and CBA 3.20.0.261124. Each side's PBO was built by the runner from the named commit. The `bench_lean` scenarios come from checkout `1f86e8e`. There were five repeats per side, one mission per worker (`-j 10`), and no exclusions. The analyzer confirmed all 68 metrics comparable in each run. Every container finished with no fixture failure and no script error.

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
- **Screening while leaned.** Over the polls of the first two runs, every leaned sample kept at least two torso points screened. That held at every leaned origin, 2.4–2.6 m right and −2.6 to −2.7 m left. The first lean from 2.25 m kept all three in every sample.
- **Time to obey the Move.** Leaners reached 3 m in 3.73–3.97 s, a mean per sample. Others took 3.60–3.79 s.

**Cost under return fire.** On the base builds the duel opponent never fired: the soldier was never visible. On the tested build, 11 of 40 duel lean-lane soldiers leaned. The opponent then fired 241 rounds and registered 8 hits on them. Damage was off.

**Missed leans are blind fire.** On the tested build, every one of the 76 lean-lane soldiers who did not lean fired into the wall instead, with no link. On the bases, 13/30 and 8/30 lean-lane soldiers never fired at all. Every other lean-lane soldier fired blind there too. The lean seems to reach the soldiers who otherwise sat silent, not those who fire blind. The engine's blind fire comes first and leaves the contact stale. Changes in the lean rate between samples of one build (7–14 of 30) are larger than any difference between runs. Only "none" against "about a third" is established.

**Natural encounter.** No lean in any of the 180 assignments of the tested build. Protected responders were 9, 13, 9 and 10 of 45, against 10 on the parent and 0 on `4cae5aa`. All of them come from the inherited edge walk: 14, 17, 10 and 12 walks against 13. All 270 encounter assignments on all builds made 3 m on the Move.

**Switch off.** No lean entry appeared in any log.

- **Responders.** The edge encounter had 4 vs 3 protected responders of 18 and all 18 obeyed. Opening scenarios showed 38 vs 54 (hold) and 45 vs 46 (recovery) protected links.
- **Links per actor.** Mean links per actor in the edge encounter were 3.67 and 3.44 on the parent and 2.89 and 1.89 on the head. The parent's own same-build control `ab1-842c3c27498b` ranged 1.67–3.44 per repeat.
- **One missed order.** One edge-change assignment on the head missed its 3 m. It was the edited-route lane, with no edge walk and no claim. The [parent record](cover_edge_response.md#paired-result) documents misses on the same lane on both of its builds.

With the switch off, `cover_leans`, the reactive lean branch and the maintenance guard all exit before doing anything. Read these differences as run-to-run variation.

### Tests

| Check | Revision | Result |
| --- | --- | --- |
| `hemtt check`, `hemtt build --no-bin` | every commit | 25 SQF files, no warnings |
| `run_tests.py self-test` | `deae7bc`, `4ecdcf0` | Pass |
| `test_lean`, `test_settings_init`, `test_hc_locality` with HC | `4ecdcf0` | 2/2 each, no script errors |
| `test_lean` | `9f123c7`, then after each gate (`c93c8a0`) | 3/3, 2/2, 2/2, 2/2, 2/2 |
| `test_hc_locality` with HC | `9f123c7` and `1f86e8e` (in the full suite) | Pass, no script errors |
| Full suite `--hc -j auto` | `9f123c7` | 76/81. `test_settings_init` was fixed (switch registered). Four others passed three focused repeats each |
| Full suite `--hc -j auto` | `1f86e8e` | **79/81**, HC locality passed, 0 script errors |

The two failures at `1f86e8e` were `test_contact_cover_guards` and `test_cover_launch_waypoints`. Both also failed in the first full run, and both passed focused reruns.

- `test_contact_cover_guards` failed on "guard control must initially allow admission".
- `test_cover_launch_waypoints` failed on "hop pending plan at actual first issue".

Neither reaches lean code with the switch off.

Same load on the parent (`6123611`, worktree run after the evidence): **75/80**, HC locality passed, 0 script errors. Both tests above passed there. The parent failed five other tests:

- `test_hc_cover_launch`, on the same "pending plan at actual first issue" assertion as `test_cover_launch_waypoints`;
- `test_opening`;
- `test_attack_cover`;
- `test_grenade_evade`;
- `test_c3_hop_guards`.

No full run of either build has passed every test under `-j auto` on this host. Neither shows a failure attributable to the lean.

### Playtest

The kit is in the contributor worktree, `tmp/lean_playtest`:

- `@bCombat/addons/bcombat_main.pbo` at the branch tip;
- `LeanResponse.VR`, an Eden observation mission adapted from the parent's `EdgeResponse.VR`;
- `PLAYTEST.md`.

The settled scenes build a bCombat hold just inside the end of a concrete wall, with the benchmark recipe. They are synthetic: an ordinary Halt stops half a metre to a metre deeper. The mission switches the lean on for each scene and restores the setting afterwards.

**Watch for:**

- the soldier leaning out and firing within about half a second;
- the torso staying behind the wall;
- the kneel after the lean, a hand's width closer to the end;
- the restore on the Move or when the opponent is removed;
- no repeated leaning;
- no gait left after the order.

In two headless smoke runs of the mission's scene script on the tip PBO, 3 of 13 lean-capable scenes leaned (two left, one right). Every scene completed with no script error. The non-leaners fired 17–19 rounds blind into the wall. In the order scene the lean was restored 2.5 s after entry on the Move, and the soldier left. Expect to replay scenes.

**Then in ordinary missions with damage:**

- walls of other kinds and heights, and other weapons;
- a lean seen from a remote client;
- an HC transfer mid-lean;
- Zeus orders during a lean;
- whether the residual is noticeable.

No human playtest has been done.

### Contributor handoff

| | |
| --- | --- |
| Branch | `codex/native_lateral_adjustment` from `6123611` (`codex/cover_edge_response`) |
| Tested commit | `1f86e8eb79a231385ff1235d8df8e61506d10bf0`. All benchmark and full-suite results above |
| Branch tip | The documentation commit that adds this record. It sits on `4ecdcf0`, which after the tested commit changes only the setting's description |
| Playable PBO | `bcombat_main.pbo` built by `hemtt build --no-bin` at `4ecdcf0`, SHA-256 `bcd2d64fb05a63177d57868e153998b0707f5f71e002c489ec912921634bebda`. Documentation does not enter the PBO. Parent PBO for comparison: `1dc43badf4cf68c042772b637b72ca9f372dddcc03c5d3350946684f23f668ac` |
| Evidence | This record and the [research](../research/native_lateral_adjustment.md). Raw A/B directories (all four files kept) in the worktree's `.hemttout/test/ab/`. Probe logs in `tmp/logs`, analysis in `tmp/analysis`, the kit in `tmp/lean_playtest`. The worktree is `/home/ced/arma-dev/bCombat-native-lateral-adjustment` on dev.home.arpa |

**Limits for the coordinator:**

- No merge, release or version change.
- No roadmap or workpad edit.
- The lean is narrow: one wall, one rifleman, the kneel only.
- Ordinary Halt never reaches it.
- Blind fire into the wall pre-empts it in about two thirds of settled holds.
- Every lean costs 0.17–0.22 m of position.
- Opponents shoot at a leaning soldier.
- Inherited from the parent and not re-examined here: ATTACK coexistence, the transfer hazard before a first stride, waypoint-edit misses.

**Next steps, as separate studies:**

- a trigger that recognises a soldier firing into his own cover;
- the 0.17 m lean-and-restore step as a deliberate move;
- whether a fast-transition entry also removes the [seven-second silence of the high kneel](../workpad/cover_participation.md#when-to-end-the-pose).
