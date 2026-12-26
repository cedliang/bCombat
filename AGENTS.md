# AGENTS.md — bCombat

bCombat is an **individual-infantry AI mod for Arma 3 (engine ≥ 2.22, CBA required)**. It runs in SP, hosted MP, on dedicated servers, on Headless Clients, under Zeus and with JIP. The product is *qualitative*: the goal is soldiers that feel smart, decisive and fair. Judge every change by how fights play, then prove it does not break missions.

More specific guides live next to the code:

- [`addons/main/AGENTS.md`](addons/main/AGENTS.md): SQF conventions, locality, AI-state ownership, hot paths.
- [`tools/AGENTS.md`](tools/AGENTS.md): the headless test harness and how to write tests.
- [Decision roadmap](docs/decision_roadmap.md) and [planning guide](docs/AGENTS.md) for current priorities, implementation records and handoffs. Earlier roadmaps are archives.
- [Research queue and workflow](docs/research/README.md) for independent investigations, reproducible probes and evidence for later design decisions.

### Project coordinator

Work as a contributor unless the maintainer explicitly designates you as bCombat's project coordinator. There is **one coordinator at a time**. A new designation transfers the role immediately and permanently retires the previous coordinator. The role stays with the designated conversation. Reviewing a branch, planning a feature, running on `master` or receiving a delegated task confers no such role.

- **Coordinator** — Read the [coordinator guide](docs/coordinator.md) and [workpad index](docs/workpad/README.md) when taking over. Maintain the workpad and oversee every integration into `master`.
- **Contributors** — Follow the normal workflow below. Keep your handoff in the assigned plan, report or change description. Flag conflicts with other work and assumptions that no longer hold. Deliver your branch, tested revision and outstanding checks to the coordinator through the handoff. Leave the workpad and integration into `master` to the coordinator.

---

## 1. Charter: what bCombat is and is not

**In scope**: decisions made by an individual soldier on foot. That covers firing (acquisition, return and suppressive fire, line-of-fire safety), cover (threat-directional selection, posture, peeking), suppression and morale, micro-movement (cover moves, fire pauses, CQB reactions, clean return to formation) and throwables. Group-level effects such as fire-and-movement or covering fire should *emerge* from individual decisions.

**Anti-goals: do not implement these, and push back if asked to "just add" one**:
- vehicle, crew or turret AI; static weapons; artillery; drones; support call-ins
- squad planners, synthetic waypoints, flanking or bounding orders, garrison assignment
- custom damage handlers, medical, revive, drag, surrender, captive or forced fleeing
- changing group `setSpeedMode`, `enableAttack`, `setFormation`, skills or loadouts, or world settings (fatigue and similar)
- anything that cheats: `setAnimSpeedCoef`, `HandleDamage` caps, reading the ground-truth position of an enemy the soldier has not perceived

**Driving the body is not cheating.** The test is: could a player's soldier do this, at this speed, knowing only what this soldier knows? Where Arma does not carry out a decision in the time a player would need, bCombat may start, steer, turn and change the posture of the soldier itself, as direct hops do with the crouched run. It may not make the body faster than its animations, turn it faster than a player turns, or aim for the soldier.

**Guiding principles**

1. **Mission tangentiality.** Missions, Eden, Zeus and frameworks (Antistasi, Liberation, campaigns) own the unit. bCombat yields to `disableAI` locks (`PATH`, `MOVE`, `AUTOCOMBAT`, `COVER`, `SUPPRESSION`, `FIREWEAPON`, `HEARING`, …), to waypoint semantics (`HOLD`/`GUARD`/`SENTRY`/`GET IN`…), to player orders (`STOP`, `Move`, return-to-formation), to hold-fire combat modes, to mission `doStop` and `forceSpeed`, and to `captive`/`fleeing`/incapacitated states. When in doubt, do less.
2. **Perceived knowledge only.** Decisions use `targetKnowledge`, `getHideFrom`, `knowsAbout`, `checkVisibility` and incoming-fire cues. Never use the position of an enemy the unit has not perceived.
3. **Engine first.** If Arma has a native mechanism (event handler, native FSM, command, config parameter), use, read or tune it before scripting a parallel one. Scripts fill the gaps. Note that the engine floor is 2.22, so newer commands are available. The same holds for carrying a decision out: measure what Arma's own handling takes against what the animation itself takes, and drive the action directly where the gap is large (see the test under the anti-goals).
4. **Orders > formation > initiative.** Every repositioning feature respects one leash hierarchy: explicit orders first, then the formation slot or waypoint area, then the soldier's own initiative.
5. **Decide once, act decisively.** Avoid per-event dice rolls and self-cancelling commands (`doFollow` fighting `doStop`, re-issued `doMove`). Use persistent state and hysteresis. Exactly one controller owns a unit's actions at any moment.
6. **Measure the qualitative.** A behaviour change ships with a test or scenario that shows the intended outcome. Write playtest observations down.
7. **Compare eligible alternatives together.** For a soldier with competing choices, build one perceived situation and use a common utility comparison, including continuing the current action. Keep permissions hard. Task priority governs interruption. Commit the winner through the existing owner and explain any difference between the choice and what actually ran. See the [decision model](docs/decision_roadmap.md#1-decision-model).
8. **A decision is worth what the body delivers.** A benchmark measures the decision and its execution together, and a poor result does not say which failed. Report how many choices started, arrived and took effect, and how long each step took. Price each option by what the soldier can physically do from where and how he stands. See [what the body can deliver](docs/decision_roadmap.md#what-the-body-can-deliver).

---

## 2. Repository map

| Path | What |
| --- | --- |
| `addons/main/config.cpp` | `CfgPatches` (`requiredVersion = 2.22`), XEH hooks, `CAManBase.fsmDanger` override |
| `addons/main/XEH_preInit.sqf` | Compiles `lib/*.sqf` in dependency order, registers CBA settings, syncs array settings |
| `addons/main/XEH_postInit.sqf` | Class EHs (`InitPost`, `Local`, `Hit`, `FiredMan`, …), CBA events, maintenance start |
| `addons/main/config.sqf` | Every `CBA_fnc_addSetting` (the full user-facing configuration surface) |
| `addons/main/lib/*.sqf` | Domain modules defining `bcombat_fnc_*` (see `addons/main/AGENTS.md`) |
| `addons/main/fsm/danger.fsm` | Thin danger FSM that delegates to `lib/fsm.sqf` |
| `tools/run_tests.py`, `tools/test_harness/` | Docker dedicated-server + HC test harness |
| `.agents/skills/bcombat-testing/SKILL.md` | **Load this before verifying anything** |
| `.agents/skills/arma-queue/SKILL.md`, `tools/arma_queue.py` | The queue every Arma run on a machine goes through: who runs, who waits, how to hold a place |
| `docs/` | Active decision roadmap, implementation records in `plans/`, investigations in `research/`, command inventory and historical references |

Build: `hemtt check && hemtt build --no-bin` (HEMTT ≥ 1.22; PBO prefix `x\bcombat\addons\main`).

---

## 3. Workflow for any change

1. **Start from the [decision roadmap](docs/decision_roadmap.md)** for architecture and behaviour work. Read the relevant item and linked plan, then verify the premise against the checkout. Describe any gap for unlisted work. Consult historical documents only when needed.
2. **Plan before coding** for anything behavioural. Follow [the planning guide](docs/AGENTS.md). A small fix can use an inline plan. For roadmap implementation, cross-module behaviour or multi-session development, create or update a linked record in `docs/plans/`. Cover the trigger, alternatives, guards, ownership, commands, release and verification.
3. **Keep mechanical and behavioural changes in separate commits or PRs.** Pure refactors must not change behaviour. An optimisation that changes semantics (for example which objects count as cover) is a behaviour change.
4. **Verify** using the [testing skill](.agents/skills/bcombat-testing/SKILL.md). For documentation-only changes check links, references, consistency and `git diff --check`. For code changes run all three tiers.
   - Tier 1: `hemtt check`, `hemtt build --no-bin`.
   - Tier 2: `python3 tools/run_tests.py self-test`.
   - Tier 3: `python3 tools/run_tests.py --hc -j auto`.

   A run passes only with **zero RPT script errors or warnings** and `test_hc_locality` passing. Add or extend a VR test for every behaviour or invariant you touch.
   - For a behaviour change, add or extend a [benchmark](tools/AGENTS.md#comparing-builds-run_testspy-ab) where coverage is missing. Run `python3 tools/run_tests.py ab --base master --head .`, then [review the run with the analyzer](tools/benchmark_analysis.md#standard-behaviour-review). Record the evidence for and against the intended outcome.
5. **Update the record.** Keep detailed design, evidence and remaining work with the implementation plan. Leave only the current state, outcome and link in the roadmap. Update [command ownership](docs/command_ownership.md) for changed issuers or cleanup, and the README, changelog and settings descriptions for user-facing changes.
6. **Report honestly.** Distinguish automated results, human playtest observations and open checks. See the [manual release matrix](tools/AGENTS.md#manual-release-matrix). Mark engine facts you could not confirm.

Branches follow the existing pattern (`new_horizons_tN`, `refactor_rN`, descriptive `snake_case`). Commit, push or merge only as authorised. Permission to deliver a branch covers that branch alone.

**Integration into `master`.** The coordinator oversees all changes to `master`, including fast-forwards and direct commits. The coordinator may maintain the workpad and independently commit and merge changes confined to documentation or workpad notes. For features, fixes, tooling and other substantive changes, the coordinator reviews the delivery and decides with the maintainer whether to merge. Apply the [integration rules](docs/coordinator.md#who-integrates-into-master) to the full diff. Push to origin when authorised by the maintainer.

**Pre-2.0 compatibility policy:** Until a public 2.0 Steam Workshop release, the mod is iterated on locally with no external users depending on old config variable names. Prefer clean, consistent CBA setting and variable names now—breaking config renames are welcome pre-2.0 rather than accumulating legacy naming debt.

**Dev features.** Work in progress reaches `master` behind a *dev feature*: one switch for a whole line of work, off by default, named `bcombat_dev_<line>`, labelled `Dev:` and kept in a settings section of its own, `bCombat Dev`. All work on one line shares its switch: the body is one dev feature, not one for each branch. With every dev feature off, `master` behaves as the last release with its fixes. A dev feature can be merged before it is played, with the maintainer's word as for any behaviour, and is then played on `master`. It is an artifact between releases. Before a release each one is dissolved: its behaviour becomes the mod's, or a normal setting, or an `Experimental:` one, or it is removed. **No release ships a dev feature,** and the self-test refuses a release state while one is registered. `Experimental:` means something else: a finished option under longer evaluation, which players may keep.

**No roadmap codes in code or logs.** Roadmap item codes (`A12`, `D1`, `F2`, `T7`, …) belong in `docs/` only. Do not put them in code comments, debug or log messages, test assertion messages or benchmark descriptions: once `master` moves on, "A12" in an RPT line or a comment means nothing. Name the behaviour instead ("cover decision", "alertness", "line-of-fire safety"). Debug messages that belong together share a plain-word prefix so the RPT can be filtered (`perception`, `lof`). A test's own case labels (`G1`, `H9a`), defined in its header, are fine.

---

## 4. Engine facts: verify, don't guess

- The BI wiki (`community.bistudio.com`) **refuses automated fetches** (HTTP 403). Do not rely on remembered syntax for anything newer than about 2.10. Ways to verify:
  - Official changelogs at `dev.arma3.com/post/spotrep-*`: 2.18 = #00115, 2.20 = #00118, 2.22 = #00120.
  - The seeded server in Docker volume `bcombat_arma3_test`. Grep `arma3server_x64` for command, event handler and feature names. Unpack game configs (`dta/bin.pbo`, `addons/characters_f.pbo`) with `hemtt utils pbo extract` + `hemtt utils config derapify` into the scratchpad, never into the repo.
  - A small VR probe test that logs actual parameters and return values.
- Mark anything still unconfirmed as *verify* in plans and docs, and write down how you confirmed the things you did confirm.
- Known traps:
  - `combatPace` is player-only.
  - The `EnemyDetected` group EH is reported never to fire.
  - Arma 3 has no navmesh API.
  - `calculatePath` fires its event handler twice and returns only the first segment of a long path.
  - Native scripted FSMs cannot call native-FSM condition functions.
  - A `setSkill` is applied at once and again two frames later. Off the server the second copy comes back through the server rounded to steps of 1/254. A value read back can therefore be one's own earlier write ([probes](docs/research/probes/skill_readback/README.md)).
  - A `doWatch` at a point belongs to the machine that gave it, and comes back with a soldier who returns to that machine. While a soldier is remote his danger FSM stands still on the machine he left and goes on in the frame after he returns. `setUnitPos` reaches a new owner only sometimes: lost in 17 of 44 handovers ([audit](docs/plans/locality_audit.md), [probes](docs/research/probes/locality_audit/README.md)).
  - A squad whose leader has just died takes no `doMove`, `doStop` or `doFollow` until Arma names another, and the order is lost, not kept. In 24 against 24 that lasted over a minute for a tenth of the squads ([study](docs/research/leaderless_squad.md)).
  - A `calculatePath` answer takes frames, not seconds: two as a rule, up to twenty among houses ([route answers](docs/plans/route_answers.md)).
  - Mission `time` gains at most 100 ms in one frame, however long the frame took, while CBA's timers gain the whole frame ([clock margins](docs/plans/clock_margins.md)).
  - An explicit `doFire` outranks a hold-fire combat mode until the target dies, and neither `doTarget objNull` nor `doWatch objNull` ends it. The group event `CombatModeChanged` did not fire in 12 changes on 2.22 ([fire order](docs/plans/fire_order_release.md), [probes](docs/research/probes/fire_order_release/README.md)).
  - A fire order is no command to `currentCommand`: `doFire` and `commandFire` leave it as it was, and Arma's own attack reads `ATTACK`. The 2.22 server holds the name `ATTACK AND FIRE` and no `ATTACKFIRE`, the reverse of the wiki's list that HEMTT's `L-S62` goes by, so keep both in the shared list in `predicates.sqf` and compare against that list ([probes](docs/research/probes/fire_order_release/README.md#what-currentcommand-returns-under-a-fire-or-attack-order)).
  - `PathCalculated` on a soldier names each plan Arma makes for him, for an order, a waypoint or an engine attack, and he keeps within 1.5 m of it. Followers in step with their leader (planning mode `DoNotPlanFormation`) raise none. In COMBAT and under an attack order Arma plans about 25 m at a time. Seen in VR only ([probes](docs/research/probes/overlay_paths/README.md)).
  - Set at height 0 on level ground, `Land_i_House_Small_01_V1_F` gave an AI soldier no route in or out (0 of 8 each) and `Land_i_House_Big_01_V1_F` one in 3 of 8 and out 4 of 8: he stands with `DoNotPlan`. Set 10 cm up both work, on VR and on Altis; 3 cm was tried on VR only ([probe](docs/research/probes/real_ground/README.md#houses-on-level-ground)).
  - An enemy deleted alive stays in his opponents' side memory for the rest of the mission, and that side plans routes up to about 600 m round the spot. It is released when a living soldier who knows him learns that he is dead or captive ([used ground](docs/research/used_ground.md)).
  - Beyond 50 m Arma tests again whether a soldier sees a man only when the seconds since the last test, plus ten for every metre either has moved, come to 20. Until then the last result stands both ways: a free `checkVisibility` does not mean he sees, and "seen now" in `targetKnowledge` can be 20 s old. An enemy who fires is seen at once; no `reveal`, `doTarget` or `doWatch` brings the test about ([study](docs/research/sight_retest.md)).
