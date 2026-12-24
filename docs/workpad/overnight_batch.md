# The overnight batch of 23 December

[Desk](README.md) · [Roadmap](../decision_roadmap.md#what-to-do-next) · 23 December 2026

**Five contributor branches came back from a night nobody supervised. Three hold up under the coordinator's checks and sit together on a playtest branch. Two are negative results whose findings matter more than their prototypes. Nothing was merged at that review. A second round of five agents followed.**

## How it ran

At 02:02 the maintainer asked for five or six parallel overnight tasks. The coordinator session launched six subagents, each in its own worktree. Two launches failed on a worktree check because they were created at the same moment. One was retried. The teamfight harness task never ran. Straight after the launch every reply of the coordinator session was stopped by the model's safety filter, so nothing was steered or reviewed overnight. The five agents ran to the end on their briefs alone, pushed their branches once, as the briefs told them, and reported between 04:19 and 05:38.

When the request came again at 10:12 the coordinator first launched six new agents, then found the night's branches and stopped all six within five minutes. Nothing of theirs is kept.

**For a successor.** Launch agents one at a time. A brief must stand alone, because the coordinator may not be there to steer. The reports and briefs of this batch are in the coordinator session's transcript on dev2. Each branch carries its own plan or report, which is the durable record.

## What came back

All five branches start from master `c95a855` and are on origin.

| Branch | Tip | Outcome | Coordinator's verdict |
| --- | --- | --- | --- |
| `claude/suite_reliability` | `c1302e7` | Why the suite fails by turns, with fixes. Tests and tools only | **Merged on 23 December in `a238276`** |
| `claude/route_planner_agent` | `13f1b20` | Route planning no longer puts a civilian into the mission. Planning cost in towns bounded | Held on 23 December for [three questions](#the-planning-agent) |
| `claude/combat_handback` | `28bd50b` | bCombat gives its COMBAT order back after a fight. Squads walk on at about 91% of the pace of Arma's own soldier | Playtest |
| `claude/advance_under_contact` | `707a734` | A bound to cover farther along the route. Rarely chosen, no gain | Not merged. Keep the benchmark and the diagnosis |
| `claude/covering_fire` | `8273776` | Covering fire for a squadmate's run. Almost nobody to recruit, no help to the runner | Not merged. Keep the findings |

`claude/advance_under_contact_control` at `5e0656f` is a local control arm of the fourth branch.

## The playtest build

**`claude/combat_handback_playtest` at `3df95bc`** is master with the first three branches merged in that order. The only conflict was one line each in the research index. PBO SHA-256 `dba7040fac25e3b0e07b46ad1920f3db91c3cede5085aa47a8a28b8f080d39c7`.

| Check, by the coordinator on dev2 | Result |
| --- | --- |
| `hemtt check`, `hemtt build --no-bin`, self-test | Pass |
| Full suite `--hc -j 4` on the playtest build | **93 of 93, no script errors, `test_hc_locality` passed** |
| Full suite `--hc -j 4` on `c1302e7` alone, run beside it | 90 of 91, no script errors. `test_hc_locality` failed "new destination and real progress", the one open item its report names |
| The new trigger case in `test_steady_travel` | "8 of 8 planned, triggers []" |
| `ab --base c95a855 --head . -k bench_combat_order --repeat 2 -j 4`, run `ab1-eae43aead385`, 8 trials a side | No fixture failures or script errors. After contact 204 → 474 m in 150 s, four or more walking 20% → 70%, order returned at 47.7 s. Second ambush: standing 3.4 → 6.0 of 6, hits 21.6 → 2.5, dead 3.1 → 4.0 |

To play it, the hand-back is **Give COMBAT Back After Contact** (`bcombat_allow_combat_handback`, on). The plan on the branch, `docs/plans/combat_handback.md`, has three scenes: a squad on a Move waypoint after a short fight should stand up and walk on 45 to 60 s after the enemy is gone; with the enemy alive and hidden nearby it should stay in COMBAT; a second ambush half a minute after it stands shows the cost. Debug level 50 logs `combat order returned` and `combat order dropped`.

## Review by branch

### Suite reliability

**The suite does not fail because of host load.** Frame rate, simulated against real time, CPU and memory wait and swap looked the same in failing and passing runs. The causes are specific.

- **Tests inherit engine state from earlier fights on the same ground.** After several fights on one spot the engine keeps a stopped soldier out of its own `ATTACK`, with bCombat switched off too. `test_attack_codex` failed 21 of 22 times after the five tests that fight on its ground and 0 of 15 after any one of them. Three tests moved to ground nobody else uses. What the engine keeps is not identified.
- **Two fixtures left settings changed** for every later test in their mission: initiative off and degradation off.
- **One missed round in `test_fire_bearing` became 111 script errors.** Fixed. Why the round is sometimes not recorded is unknown.
- **`test_attack_cover` fails 9 of 41 fresh missions alone.** That is a real shortfall of a cover move while the engine attacks, and no test fault. Not fixed.
- **`test_hc_locality` now and then sees a soldier stand after his group returns from the Headless Client.** Slow or failed in 9 of 33. Cause unknown. The coordinator's run caught one with the new trace: he runs two seconds, then stands 63.6 m from his order with command `MOVE`, the ordered destination and an empty bCombat log.
- Of 70 archived full runs since 16 December, 32 passed, so a pass on the first attempt was never the norm.

The branch also adds a conditions line for each failed test, a history file with `tools/suite_history.py`, and a section on how to judge a full run. The coordinator read every change to a test: three moves of ground, restores, diagnostics, and dependent checks in `test_fire_bearing` that now run only when the record exists. No timeout is wider and no check accepts a new outcome.

### The planning agent

`calculatePath` plans on a hidden civilian. The branch plans on an agent bCombat creates itself, of class `VirtualMan_F`, which is the class of Zeus's own entity and of side Game Logic. A **Civilian present** trigger over the soldier went from 78 of 78 to 0. He stands on the soldier's spot and never on the cover.

What it costs: `createAgent` makes the agent on every machine for a few frames, where `calculatePath`'s civilian lived on one. A **Game Logic present** trigger now sees him. Other mods' init handlers for men run for him on the owning machine unless they exclude the class, as bCombat's do. The contributor did not check Zeus or a spectator, and nobody has run it beside ACE. Check both before a release.

The second half is a plain gain: shortening a planned route cost up to 88 ms in one call in Kavala and is now capped at 32 lane checks, 8.6 ms at most, with 165 of 187 town routes unchanged and the rest at most 3.2 m longer.

**Held on 23 December.** The maintainer questioned the merge and was right to. The coordinator's first verdict called this a small change to merge at once. It is a trade, and one option was never tried.

- *What the contributor did establish.* Thirteen carriers compared. The same routes in the same frames, 104 of 104. **Anybody present** sees both planners. **Game Logic present** sees only the new one, 78 of 78 evaluated every frame and 6 of 78 at the default half second, where **Civilian present** saw the old one 78 of 78 and 5 of 78. The agent is deleted in the handler that receives the route and is never on the cover. It answers sooner, so fewer answers are lost: over 0.15 s in 7 of 507 town runs against 33. `bench_steady_travel` was level over five repeats, 97% of walks reaching cover against 99%, without a same-build control.
- *What nobody tried.* `calculatePath` takes a class: "man" is only a preset for `C_man_1`, and the wiki says any other name is used as given. All thirteen arms passed "man". `calculatePath ["VirtualMan_F", …]` might remove the civilian with a one-argument change and keep the planner on one machine.
- *Why one machine matters.* The maintainer's server runs three Headless Clients. A planner made off the server is hidden only on the machine that made it, which the contributor inferred and did not measure. Everywhere else he is an unhidden man with collision geometry on the soldier's spot for three to five frames.
- *Asked of the contributor,* resumed on the same branch: the exact-class carrier through the same table, what a server sees of a Headless Client's planner, a same-build control, what a headless run can say about Zeus and ACE, and a recommendation between keeping `calculatePath`, giving it a class, and the branch as it stands. The cap on shortening looks independent of the carrier and may be worth merging alone.

### The COMBAT hand-back

The study behind it stands by itself. Arma lets its alarm lapse about 30 s after the squad loses the last living enemy it saw (9 of 9 in each of four cases). With the enemy alive and hidden nearby the alarm held for about 386 s in 15 of 18 squads and never lapsed in 3. `combatBehaviour` of a group reads the alarm, of a unit the order.

The feature records each soldier's order before any of bCombat's three escalations and gives it back when Arma's alarm has been down for 15 s, bCombat has had no trigger for 45 s, the squad is on a MOVE waypoint and no soldier is busy with a bCombat action. Squads the mission put in COMBAT, player-led squads and squads holding a place keep their behaviour.

| 150 s after contact | Master | Hand-back | "Plain Arma", corrected below |
| --- | ---: | ---: | ---: |
| Distance gained | 205 m | 474 m | 505 m |
| Four or more walking | 19% | 71% | 79% |

| Second ambush 80 s after the contact | Master | Hand-back | "Plain Arma", corrected below |
| --- | ---: | ---: | ---: |
| Leader in COMBAT at the first shot | 64 of 64 | 0 of 32 | 0 of 96 |
| Half the squad down after | 1.0 s | 3.8 s | 4.8 s |
| Hits on the ambushers | 22.6 | 2.8 | 6.3 |
| Dead, of 6 | 2.7 | 3.7 | 4.35 |

**Corrected on 24 December** by [the study of Arma's own soldier](../research/true_arma_arms.md), [recounted](evening_round.md#the-combat-hand-back-against-armas-own-soldier). The "plain Arma" column above came from a switched-off bCombat, which up to v1.29 still stopped soldiers to fire, and from a scene played after another ambush on the same ground, where more than half the squads turned back. Against Arma's own soldier in fresh missions: 528 m and 80% walking, half the squad down after 5.6 s, 2.5 hits on the ambushers and 4.9 dead of six. The hand-back gains 481 m, 91% of that.

**One thing to settle before a merge.** In the scene where the enemy hides nearby and no order goes back, the hand-back build still fired and hit less in the coordinator's run: 232 → 124 rounds, 73 → 29 hits, 1.0 → 2.3 dead, with the leader in COMBAT throughout on both sides. The contributor's main run showed the same direction (79 rounds and 42 hits fewer) and the plan reads it as run-to-run spread, since sides of the same build ranged from 28 to 70 hits. Two runs in one direction are not proof either way. The plain-Arma scene, where no build can matter, differed by 59 m in the same run. A same-build control with more trials would settle it. **Settled on 24 December: there is no such deficit.** In fresh missions the scene gave 163 against 157 rounds, −6 ±8. The earlier runs played it after two other scenes on the same ground, and the 59 m in the plain scene fits the mix of squads that walked on and squads that turned back.

The design fits the charter: it cleans up bCombat's own order, reads the engine's alarm, and restores what the mission had set. The cost is what one would expect of a squad that believes the fight is over. Whether it feels fair is for a playtest. A mission's own `setBehaviour "COMBAT"` given after bCombat's order is handed back too, a stated limit.

### The advance under contact

The prototype offered a soldier who had gained under 4 m in 10 s a bound to cover farther along his route, in the shared comparison. Soldiers chose it about once per squad per two-minute fight. Mean gain went from 82.5 to 88.4 m while master against itself differed by 82.5 against 108.1 m between two runs. The formation-refresh control did nothing either.

Its diagnosis is the result. In 470 leader-seconds sampled every half second:

| Leader's state | Seconds | Bouts | Median bout |
| --- | ---: | ---: | ---: |
| Standing on MOVE, no task | 132 | 53 | 2.1 s |
| Walking | 124 | 51 | 2.1 s |
| In a bCombat task, mostly cover moves | 103 | 27 | 2.6 s |
| Holding cover on bCombat's STOP | 82 | 15 | 5.7 s |
| Standing in Arma's ATTACK | 21 | 13 | 1.6 s |

**The leader's stand on MOVE is Arma's stop-and-go, not one long stall. About 40% of his time is bCombat's own reactive cover and the hold after it.** Across all soldiers Arma's `ATTACK` was the largest single state at 32% of samples. That reactive cover is the main brake is inferred from time shares. Nobody switched it off to prove it. The benchmark `bench_advance_contact` (commit `ad66029`) reproduces the stall and is worth keeping whatever happens to the prototype.

This refines the [recount](positioning_playtest.md#recount-by-how-far-the-fight-had-got). The share of time spent standing on a live route with no task is real, but it is made of two-second stands, so a timer on standing rarely opens. The candidate in the roadmap, a protected next position offered to a soldier who stands, is what this branch built.

### Covering fire

A settled soldier who sees the threat fires on it while a squadmate runs to cover. Every guard held. It found about half a soldier to recruit per crossing, who fired a quarter of a round.

- On master the squad already fires 20 to 30% more while a man runs, and 2.6 to 3.1 of 4 settled soldiers are firing.
- **At 170 m the squad's fire has no relation to the enemy's fire at the runner** (r = −0.04 over 56 crossings). The enemy's suppression level was 5 to 10 of 100. At 90 m there is a relation (r = −0.41) with the level at 21 to 25.
- `suppressFor` adds nothing to an engaged rifleman's rate of fire and appears to fire nothing at an enemy out of sight. `doSuppressiveFire` leaves a `Suppress` command that the usual cleanup does not end.

The squadmate who could add fire is the one who knows where the enemy is and cannot see him, and no command yet makes him fire. The larger point is on the receiving end: if being fired on does not change what an enemy does at ordinary range, fire and movement has nothing to work with.

## What the night changes

1. **The stalled advance is mostly bCombat's own reactive cover cycle and Arma's `ATTACK`.** The next experiment is the direction of the reactive cover move and the hold after it, not another offer to a standing soldier.
2. **Fire may not suppress at range.** Until that is measured, covering fire and a mover who times his run are both guesses.
3. **Caught walking in AWARE, bCombat's squads fire half as many rounds as plain Arma's** (63 against 127) and hit less than half as often, for a difference in deaths inside the noise. Untraced. It concerns every first contact. *Corrected on 24 December against Arma's own soldier: 62% of the rounds (67 against 108), as many hits (2.3 against 2.5) and about one man fewer dead (3.9 against 4.9).*
4. **A full run can be judged again**, once the suite branch is merged. Until then each branch carries the known failures.
5. **Two orders are carried out late**: the walk after a Headless Client round trip, and a cover move under `ATTACK`.

## Waiting on the maintainer

- `claude/suite_reliability` is merged (`a238276`).
- `claude/route_planner_agent` was held until the contributor's follow-up reported, and was merged on 24 December, squashed, as `ab5f758` ([record](body_round.md#the-route-planner-on-master)). See [the planning agent](#the-planning-agent).
- **Play `claude/combat_handback_playtest`** and decide on the hand-back.
- Whether `bench_advance_contact` should go to master by itself.

## The second round

Launched on 23 December after the review, one agent at a time. Each builds on `c1302e7`, the suite branch, so that its full runs mean something. If the suite branch is not merged, these branches carry it. The briefs are in the main checkout on dev2 under `tmp/ov/briefs/`, with shared rules in `RULES.md` and a wrapper that queues Arma runs between agents, `tmp/overnight/arma_run.sh`.

| Branch | Question |
| --- | --- |
| `claude/cover_ahead` | Does a route soldier's reactive cover go sideways when forward cover protects as well? Measure the direction and the hold, then prototype a bias if the measurement supports it |
| `claude/first_contact` | What do bCombat's soldiers do in the first ten seconds after being fired on while walking, and is half the return fire a good trade? |
| `claude/fire_effect` | How much does a soldier's fire fall when he is fired on, by range and miss distance, for bCombat and plain Arma? Can a soldier fire at a remembered position? |
| `claude/late_orders` | The stand after a Headless Client round trip, then the cover move under `ATTACK`: bCombat or the engine? |
| `claude/teamfight_harness` | The harness at `bcfa7f0` on current master, a review for merge, and a 24 against 24 baseline of master against v1.25 |

## Results of the second round

### The teamfight harness and the baseline · `claude/teamfight_harness` at `9dcc7c4`

Reported 12:20 on 23 December after 72 missions in four panels. The branch is `c1302e7` plus the harness re-applied and nine small commits, with nothing under `addons/`. Its report is `docs/research/larger_fights_baseline.md` and its merge review is in `docs/plans/teamfight_benchmarks.md`, both on the branch.

**Master still stands still more than v1.25 in a 24 against 24 assault, in 10 of 10 mirrored pairs, and it did so before this week's merges.**

| Broken ground, 150 s, ten pairs | v1.25 | Master | Pairs lower/equal/higher |
| --- | ---: | ---: | :---: |
| Sustained stops, share of living attackers | 0.29 | 0.39 | 0/0/10 |
| Same, master against itself | 0.38 | 0.39 | 6/1/3 |
| Leader still on MOVE, no task, six or fewer defenders left | 0.39 | 0.54 | 0/0/8 |
| Follower, the same | 0.47 | 0.57 | 1/0/7 |
| Leader stalls of 10 s or more, ten missions | 17, 232 s | 40, 769 s | 0/0/10 by seconds |
| Cover moves that make progress | 0.68 | 0.82 | 10 of 10 |
| Cover moves abandoned per mission | 34 | 11 | 10 of 10 |
| Blind stationary time | 0.10 | 0.17 | 8 of 10 higher |
| Defenders alive at 150 s | 0.09 | 0.18 | 8 of 10 higher |

- **Early in the fight the extra stillness is cover holds, which is intended. Late, with six or fewer defenders left, it is soldiers on MOVE with no task, leaders first.** The leader who stands is no more suppressed than one who walks. He knows where an enemy is, mostly sees none, is screened, and is ahead of his squad. His planned destination is his own waypoint, 27 to 138 m away. That he waits for his squad is inferred and not confirmed.
- **Arma's alarm rose 4 to 11 s into every fight and never lapsed**: 0 lapses in 192 squad-fights. Long strides and the hand-back both wait for it to lapse. Neither can reach this soldier. The hand-back gave no order back in 36 squad-fights, so this panel says nothing for or against it.
- `5f6d839`, master before this week's three merges, reads 0.39 against 0.41. The week did not reduce the stall. Its clearest gain is more hits from protected positions, 10 of 10.
- Attacker losses did not change against v1.25. Gain toward the objective fell from 81 to 67 m in 7 of 10 pairs, inside the same-build spread.

**Coordinator's checks.** Self-test, `test_teamfight_tools` (7 run, 1 skipped for want of node) and `test_analyze_benchmarks` (55 of 55) pass in a separate checkout of `9dcc7c4`. The recount rerun on the raw logs of `ab1-f6a503c2a9af` reproduces the leader rows above. No full suite was run on the branch.

**This rehabilitates the question the bound prototype asked.** In the small scene of `claude/advance_under_contact` a leader's stands lasted two seconds and the bound was rarely offered. Late in a larger fight leaders stand for 10 s and more, unsuppressed and screened, which is what that trigger was written for. The same contributor was sent back to run master against `707a734` on this panel, ten pairs, then master against the formation-refresh control `5e0656f`.

**Merge review of the harness.** The contributor's verdict is ready to merge after the branch's fixes, and the coordinator agrees on what was read. It changes nothing for someone who never runs a teamfight beyond one more file per `ab` run and a stricter parse of the benchmark list. One decision first: in full mode the observer replaces `bcombat_fnc_cover_evaluate` with a pass-through timing wrapper for the length of the fight. It changes no decision and is the observer's only write into the mod. Making it opt-in would keep the observer read-only. Larger items can follow a merge: log records read by position with no layout version, the leader approximated as the lowest living soldier of a squad, frames about every 1.25 s where the readers assume 1 s, and archived runs that drop the worker logs the readers need. The raw runs are in the contributor's worktree `.claude/worktrees/agent-a35d4d84388214fc2` under `.hemttout/test/ab/` and `tmp/runner/.hemttout/test/ab/`. Copy them out before removing that worktree.

### Cover ahead on the route · `claude/cover_ahead` at `8749645`

Reported 13:30. **The lever does not hold up.** The measurement is by the contributor and was not rerun by the coordinator. Its full suite passed 92 of 92.

- **Reactive cover moves by soldiers with a route duty go 29% forward, 46% sideways and 24% back** in the sparse scene (192 moves), 24%, 63% and 13% in a dense one (105).
- **They go sideways because nothing protected is near ahead.** Of 136 sideways or backward moves in the sparse scene, a forward spot of equal protection reached the comparison in 6 and lost by a median 75 points. The nearest object ahead was a median 40 m away. When an object lay within 25 m ahead, the move went forward 53 times against 24. In the dense scene forward cover was compared 43 times in 80 and lost by a median 32 points, mostly to the penalty for closing on the threat and to the longer run.
- **The search is not blind ahead by radius or count.** It is blind by score beyond about 25 m.
- **Holds are near their minimum**: a median 7.2 s, ended by "order resumed" after the 5 s quiet window, 10 to 17% of a leader's time.
- **With damage on, a leader stands on his MOVE with no bCombat claim 0.52 of the time, against 0.09 in bCombat's cover cycle.** The 40% for the cover cycle reported by the first night's branch came from the scene with damage off, where the two are about level. So the reactive cover cycle is not the leader's main brake in a fight that can be won.
- The prototype (**Experimental: Cover Ahead on the Route**, off by default) doubled the forward share of followers' cover moves and left the squad's advance inside the same-build spread: 78.6 → 88.4 m, where one build against itself gave 107.0 against 85.9 m.

Not merged. Its measurement commits (`cebcd39`, `0ff95e1`, `d7171a8`, `c96d1e8`, `478f038`) carry `bench_advance_contact`, a cover-decision trace and a reader, and could go to master without the prototype.

### Where this leaves the stalled advance

Three results now describe one soldier: a squad leader, late in the fight, on a live MOVE route with no bCombat task, screened and unsuppressed, under Arma's alarm. Reactive cover is not what holds him and long strides cannot reach him. Two candidates act on him and both are being measured on the 24 against 24 panel:

- **The bound** of `claude/advance_under_contact`: a run to cover farther along his route. The harness contributor is running it.
- **Long strides under the alarm**: `claude/alarm_strides`, commissioned at 13:40. An earlier [study](../research/movement_execution.md) got a soldier under fire walking with AWARE and `AUTOCOMBAT` off, 53 of 59 against 26 of 59 for a stock move, and nobody had tried that pairing for the planning moment of a stride. `AUTOCOMBAT` is a lock that belongs to the mission, so the brief makes the restore, and a change of machine during it, a condition of building anything.

### What incoming fire does to a soldier's own fire · `claude/fire_effect` at `4b7ddca`

*Reported 23 December 15:55. Verified by the coordinator: on origin, 16 commits on `c1302e7`, research and probes only, nothing outside `docs/`. The numbers below are the contributor's and have not been recounted.*

**bCombat's suppression already works on the soldier who receives close passes. Covering fire looked flat because too few passes reached each enemy.**

- Behind low cover, one round a second passing within 0.5 to 6 m cut a bCombat rifleman's rounds to 22–44% of the no-fire control at 50 to 300 m (eight lanes a cell), and his hits to 2–33% at 100 to 200 m (four lanes). He pauses 8 to 15 s where the control pauses 2 to 3. The key cases repeated at 60 frames a second gave the same result.
- The cut comes through posture, and the level does little: in the open, at the same level, he kept 86–100% of his rate. Tripling the penalty for a close bullet doubled the level and deepened the cut only from 26–40% to 16–30%.
- Plain Arma keeps its rate at one round a second and loses only aim (53–83% of its hits).
- At 175 m four rifles delivered no more close passes than two. The engine's `Suppressed` event has a 6 m radius and does not fire for rounds that strike his cover.
- **A probable defect.** `doSuppressiveFire` at a remembered position fires 14 to 20 rounds in 15 s at an enemy hidden behind a wall. `doWatch` or `doTarget` followed by `suppressFor` fires none or one. Those are the commands bCombat's own suppressive burst issues for an unseen enemy, so that burst very likely fires nothing. The commands were tested directly and bCombat's function was not.
- The engine's `Suppress` command lasts 15 s and only `doWatch objNull` ends it early. An `ATTACK` often follows it, after which `doFollow` never brings the soldier back (35 of 35). In plain Arma `enableAttack false` prevents that `ATTACK`. Under bCombat it came anyway in 4 of 5 lanes, issuer unknown.

**What it means.** Work on fire and movement belongs at the giving end: get rounds close to one perceived enemy and fire at a remembered position with the command that actually fires. No tuning of the receiving end. Three small checks are named in the report: bCombat in the open with hits counted, the real `bcombat_fnc_suppress` path against an enemy hidden for more than ten seconds, and who issues the `ATTACK` after `Suppress`.

**Owed:** the coordinator's recount of the headline cells from the raw logs in the contributor's worktree (`tmp/fe/`), and the check of `bcombat_fnc_suppress` before the defect is called confirmed.

## The benchmark's frame rate and how long a run takes

An independent contributor on `dev` studied how to shorten the feedback cycle and how close the benchmark server is to the maintainer's real one. It changed no code. Its reports were uncommitted in a research worktree, so the coordinator fetched the evidence archive over SSH on 23 December (`bcombat-benchmarks-6eb6de8.tar.gz`, SHA-256 `5f50b1cf…1c4c41`, identical to the copy the maintainer attached). It is kept unpacked in the main checkout on dev2 under `tmp/bench_speed_6eb6de8/`. The coordinator recounted the headline tables from the raw files and they hold. The archive's harness files are identical to master's.

**What the evidence shows.**

| Finding | Numbers | Limits |
| --- | --- | --- |
| Every no-client run is held at 30 server frames a second | A dedicated server without a client is capped by `idleFPSLimit`, 30 unless set, range 5 to 60. Measured 30.1, 49.7 and 62.0 for stock, 50 and 60 | Engine default, added in 2.22 |
| The real server is nowhere near 30 | The maintainer's Antistasi server over three days: 299 readings, median 70, 59.6 with 200 or more units, 52.5 with 300 to 399. One reading below 30 and 18 below 40 | One deployment, a reading every 30 s |
| One merged feature measured the same at both caps | Keep Moving Under Fire in its squad ambush: +21.5 points at 30 and +20.4 at 60, twelve pairs each, 10 and 12 pairs positive | One behaviour. Same-build pairs at 60: two |
| The cap costs CPU and no time | 37% more CPU in the mission at 60, same wall time | Small scene |
| Sustained 2× simulation works and changes the mod | The mod's CBA timers follow wall time, so the reactive cover retry (a 2.05 to 4 s window) stops happening and the start of a turn takes twice as long. Saves 40% of a 95 s run | Against the engine's documentation |
| Booting is the CPU peak, on `dev` | Twelve servers launched together boot in 16.4 s each against 7.7 s alone and burn twice the CPU. In the fight the twelve use about two logical CPUs | 12 logical CPUs on six cores |
| The Headless Client shard sets the suite's run time, on `dev` | 351 s against 121 s for the longest other worker. Three pairs ran the same eight tests in 147, 100 and 91 s | One measurement |

**The coordinator's assessment of the proposals.**

1. **An idle cap of 60 at normal speed: adopt, in two steps.** 30 is below nearly everything the real server does and 60 is close to its median under load. First make the cap an explicit, recorded property of a run, with today's default. Then change the benchmark default once these are measured: same-build spread at 60, the full suite at 60, whether a 24 against 24 server with the observer can hold 60, and whether the [larger-fights finding](#results-of-the-second-round) survives there. That finding steers the main line of work and was measured at 30. Use about 40 as the slow-server sensitivity check, since the real server's slow end is 37 to 45.
2. **A 2× mode: keep it out of the standard tool.** It measures a mod whose timers run at half speed against the fight. A fast null rules nothing out and a fast positive must be rerun at 1×. Parallel runs at 1× buy more. The research runner stays available for a one-off.
3. **Staggered launches: measure before building.** The scheduler already limits simultaneous boots to one per logical CPU and holds new admissions while the host is over 70% busy. Pacing the first wave lowers the peak without clearly shortening it, so it can only pay with a backlog. dev2 is a different machine: 32 logical CPUs and 31 GiB, where memory sets the limit (18 live processes, about 7 automatic workers).
4. **Dividing the Headless Client shard: the clearest gain, with one condition.** The [suite study](#suite-reliability) found that which tests share a mission decides who inherits spoiled ground. A split changes that mix. Make the shard plan deterministic, a fixed roster for each shard that does not follow the worker count or the timing cache, and speed and comparability are both served.

**One more thing the study exposes.** The suite never runs near a realistic frame rate. No-client shards run at 30 and the Headless Client shard runs uncapped: the coordinator's last full run logged it at 954 when `test_hc_locality` failed. Steering by `setDestination` was sound at 30 and fell apart above it, and a route answer was lost 9 times in 120 at 30 against 4 or 5 at 62. So a frame-rate effect is a live explanation for the late orders, in either direction. The agents on `claude/late_orders`, `claude/alarm_strides`, `claude/first_contact` and `claude/fire_effect` were told on 23 December to state the frame rate beside their findings and, queue time allowing, to repeat a headline case at 60.

**Commissioned: `claude/harness_speed`**, the sixth agent, built on `claude/teamfight_harness` at `9dcc7c4` so that it sits on both pending harness changes. Its first commit carries the contributor's two reports and probes. It then adds the cap as a recorded option and measures the four things above on dev2, prototypes a deterministic shard plan with the Headless Client work divided, measures boot contention here, and writes an assessment of acceleration without building it. Nothing under `addons/` changes and every default stays. The brief is `tmp/ov/briefs/harness_speed.md` in the main checkout.

**Before those reports reach master,** the maintainer should decide whether they may name the Antistasi deployment, its launch settings and its frame-rate log.

### What dev2 itself costs, and the run queue

Measured by the coordinator on 23 December between 14:20 and 14:45, with one comparison on the machine: eight no-client servers of one contact benchmark.

| | Measured |
| --- | --- |
| Ordinary phases | 2 to 4 of 32 logical CPUs for all eight servers, median 2.5. About 1.03 GiB resident each |
| Memory | 13.4 to 14.5 GiB available with eight running, 22 GiB with none. Swap is zram. The scheduler's admission leaves room for about 15 processes |
| Booting eight at once | No peak at five-second resolution, 5 to 8 CPUs. On `dev` booting was the peak |
| One scene | A prone squad facing an enemy it cannot see: each server climbed to about 3.3 CPUs over a minute, the eight reached 26 of 32, tasks waited for CPU 34% of the time, and the benchmark's own record shows the frame rate falling from 30 to a minimum of 18 |

So the host idles at about 90% through most of a run, memory is the standing limit, and the CPU limit is a property of particular fights. A worker count that suits a small scene starves a costly one, with nothing else on the machine. That last row also means part of `claude/first_contact`'s evidence ran starved, and its agent was told.

**The queue was changed to match.** Until 14:50 the wrapper gave every run larger than two servers the machine to itself, and four agents waited up to two and a half hours behind one long run. It now has four kinds: `small` (two processes, three at a time), `big` (up to eight in ordinary scenes), `heavy` (more than eight, 24 against 24 panels, repeats with a Headless Client) and `solo` (nothing else runs, for measuring the machine). A small, a big and a heavy run share the machine. The harness's own admission is host-wide and keeps memory safe. Each agent was told to compare the frame rate of a run that shared the machine with one that did not, and to repeat a starved case before counting it. Runs queued before the change keep the old behaviour until their agent resubmits them. The host log is `tmp/overnight/hostcpu.csv` in the main checkout.

## The static round

Launched on 23 December about 15:30, while the simulation queue was the bottleneck. Three agents that start no Arma server: they read code, history, public sources and output already on disk. Each builds on master `d7e1241`. Shared rules are `tmp/ov/briefs/RULES_STATIC.md` in the main checkout, with one brief each beside it.

| Branch | Question | Why now |
| --- | --- | --- |
| `claude/late_stall_origin` | What did v1.25 do for the leader who now stands late in the fight? Every path in v1.25 that could command him, what became of each, and what ends a stand in the recorded 24 against 24 frames of each build | Three attempts tried to move him. Nobody asked what used to. The routine cut back in v1.26 is the first suspect |
| `claude/frame_rate_audit` | What in the mod depends on the frame rate or on which clock it reads? With a prediction, committed first, of which tests and measures shift at 60 | The mod was tuned at 30 and plays at 20 to 170. The prediction turns `claude/harness_speed`'s runs at 60 into a test of the reading |
| `claude/framework_compatibility` | What do Antistasi Ultimate, ACE3 and Zeus Enhanced do to a soldier and to a short-lived agent, read from their public source against bCombat's guards | It is where the mod is played, with three Headless Clients, and it answers by reading part of what holds `claude/route_planner_agent` |

Each hands back ranked findings, what is fine, and the runs it wants scheduled. None may be merged without review. A research report alone is the coordinator's to merge.

## The planned restart

*Agreed with the maintainer on 23 December. **The wind-down began at 16:05**: handoffs due on each branch by 16:45, the queue closes at about 16:55, then the shutdown. The instructions each agent was given are `tmp/ov/briefs/HANDOFF.md` in the main checkout.*

The maintainer has a second 32 GiB stick for dev2: 32 to 64 GiB, single to dual channel. Installing it means a shutdown, which ends every agent and the coordinator session, since both run on that host.

**Why it is worth doing mid-batch.** Since the queue change the host ran a median of 10 servers and at most 15, where available memory reaches the 7 GiB at which the harness stops admitting. CPU sat at a median of 2.9 of 32 logical CPUs and never passed 16. zram swap held 12.7 of 15.5 GiB. About eight heavy runs were waiting, one at a time. And `claude/harness_speed` measures the machine, so its numbers go stale at the upgrade.

**What a reboot destroys.** Every agent's working context and the coordinator's. `/tmp`, which is tmpfs: the session scratchpad, the harness's temporary directories and every queue wait. Worktrees with their raw output, the game volume and commits survive on disk. Resuming a subagent after its parent process has restarted is untested: assume it cannot be done.

**Procedure.**

1. *Status round*, sent 16:05 to the nine running agents: done, remaining, time to finish, what is queued. The harness agent was told to hold every run that measures the machine and to release its queued heavy runs. All were told to commit and push now.
2. *Sort.* An agent that can finish within about an hour without new heavy runs finishes. The rest hand over.
3. *Handoff on the branch, committed and pushed*: dead ends and why, how far each result can be trusted, exact commands and where raw output is, what was queued and never ran, the remaining plan with its decision rules.
4. *The coordinator reads each handoff and asks one round of questions* while its author still has the context.
5. *Drain.* The coordinator takes the queue's `solo` place so running runs finish and none start. No paired series straddles the hardware change.
6. *After boot.* Confirm both sticks and their speed, and run a memory test pass. Re-measure the limits, rerun one comparison from before the upgrade as calibration, including the scene that starved, and widen the queue. Same-build spread is never pooled across the change.
7. *Successors.* The resumed session runs the current Claude Code, where `opus` is Opus 5.6. One successor per unfinished branch, in a new worktree, reading raw output from the old one. Its brief is the original brief, the handoff, and a bounded review first: recount the headline numbers from raw output, list what it would not sign, and report disagreements to the coordinator.

**For a successor coordinator.** Agent identifiers, briefs and the first night's reports are in the main checkout on dev2 under `tmp/ov/` (`NOTES.md`, `briefs/`, `scratch_copy/`). The queue wrapper and the host log are under `tmp/overnight/`.

### Status round, 23 December about 16:00

As each agent reported it. None of this is verified by the coordinator yet. Every branch named is on origin.

| Branch | Tip | State | Headline so far | To a pushed report |
| --- | --- | --- | --- | --- |
| `claude/fire_effect` | `4b7ddca` | Finished | See [above](#what-incoming-fire-does-to-a-soldiers-own-fire--claudefire_effect-at-4b7ddca) | Done |
| `claude/late_orders` | `9680a17` | **Finished 16:15.** Addon unchanged: docs, probes and a trace in the test fixture | **The late walk after a Headless Client round trip is the engine's and no fix is warranted.** The fixture asks for the group back 0.2 s after it left. In 44 of 60 lanes the soldier was back within 2.4 s. In 16 nothing came back for about 9 s, and that followed an enemy detection on the client before the request in 16 of 17 lanes against 0 of 43. The check failed in 9 of 16 slow returns and 1 of 44 quick ones. bCombat on or off: 10 of 24 against 4 of 24, p = 0.11, launches disagree. Its reveal is ruled out. Measured with the server near 930 frames a second and the client at 50. **Under `ATTACK`**: the game's own orders stopped him in 13 of 13 plain lanes. bCombat's preempted cover task ran on in 4 of 6 lanes where a `moveTo` re-issue landed 0.04 to 0.09 s before its own `doStop`, and 0 of 4 without. Inferred, not confirmed | Done. Open check first: confirm the re-issue timing at 30 and 60, command in the report. Then a candidate fix behind a setting. Suggests `test_hc_locality` count progress from the order. Edited `docs/command_ownership.md` section 4.6, to review |
| `claude/first_contact` | `50794ac` | **Finished about 16:00.** Nothing under `addons/` changed. Two prototype fixes did nothing beyond same-build noise and are kept as patches | In the first 10 s at 200 m Arma's soldiers fire 6.2 rounds each and bCombat's 2.0. About 1.8 of Arma's are an artefact: bCombat's fallback FSM stops the reference squad to fire. About 2.4 are the cover move, and with Reactive Cover off bCombat matches. The fault is the hold: from 10 to 30 s a soldier lies blind behind the barrier for about 5 s. Against invulnerable ambushers cover saves 1.6 of 6 soldiers. Against killable ones the kill gap is between none and one ambusher: 0.97 at eight servers, 0.21 at two, 1.44 at 60 frames a second, on a machine whose minimum frame rate was 12 to 23. Smoke scenes cost about 3 cores a server for either AI | Done. One quiet-machine run of `cover_200_lethal` is owed after the upgrade, command in the report |
| `claude/framework_compatibility` | `b7d7cfd` | **Finished 16:10, corrected 16:20.** Source reading only, nothing run. A guard is in its own commit `a2850f5`, never run and incomplete | Antistasi surrenders a garrison when a zone falls and plays the hands-up move once. A soldier mid-hop brakes with `playMoveNow` over it, because `hop_may_brake` never tested `captive`. Expect the odd soldier, not the garrison, and it is unknown whether the pose holds even without bCombat. The guard leaves a gap of up to 0.08 s. New: ACE's flashbang divides skills by 50 and multiplies them back, bCombat adopts both as the mission's own, and a suppressed soldier can lose skill for good (0.5 to about 0.20). `restore_ai_state` re-enables features a framework locked in between. Fine: undercover, incapacitation, garrison locks, hold fire. **Its first verdict on the planning helper was wrong and is withdrawn**: a Headless Client's `createAgent` planner is unhidden on the server, which is the normal case on the maintainer's server | Done, with a handoff. First for a successor: a surrender probe with a control without bCombat, then a flashbang skill probe that needs no ACE |
| `claude/late_stall_origin` | `e7770df` | **Handed over 16:10, amended 16:35 after a check at 60 frames a second.** Report and handoff pushed. Control arms described, not built | v1.25's legacy recovery (`bcombat_fnc_unstuck_unit`) gave a standing formation leader a `doMove` to his own planned waypoint point on every 3 s maintenance tick, and `b947d0e` in v1.26 stopped it for any soldier with a command. Stands begin equally often on every build (4.45, 3.97 and 4.34 a leader-minute). Stands that begin from a walk with the squad 16 m or more behind last 10 s in 3 of 83 on v1.25, 91 of 225 on master, 19 of 48 on the control: 493 of the 537 s gap. v1.25's restarts lock to the tick (36 pauses, p = 0.0002) and master's do not. v1.25 leaders set off with the squad about 25 m behind. The followers' excess is separate: bCombat holds, doubled from 0.080 to 0.161. Evidence strong but circumstantial, since the observer logs no recovery **At 60 the account only partly holds, and its author lowered his confidence to moderate.** v1.25 still cuts these stands short (7 of 57 last 10 s against 32 of 87 on master) but its restarts no longer lock to the tick (29 pauses, p = 0.92, and the proxy still works there). That lock was the only evidence of a command on the tick. Likelier now: a split formation. v1.25's followers plan to the waypoint themselves in 0.38 of samples against 0.05 on master, at both rates, and a leader whose followers answer to someone else has nobody to wait for. The recovery could cause that split, and so could v1.25's replayed waypoint after cover (`a676d6a`). The 30 fps p-value was the smallest of several variants tried | First for a successor: build arm A (master with the routine restored behind a switch) and run it against `c95a855` on the panel, ten pairs. A tick lock is no longer required: match the arm's logged commands to the ends of stands. If it fails, bisect v1.25 to v1.26, then test `a676d6a`. Then arm B: leader only, re-issued as `doFollow` himself. Open: v1.25's stall rises at 60 frames a second, which this account does not predict |
| `claude/frame_rate_audit` | `5d0d39f` | **Finished 16:15.** Code audit, nothing run. Blind prediction of what shifts at 60 at `1c485b0` | The cover retry stores its window in `time` and schedules its check on CBA's clock with 0.05 s of margin, and on a dedicated server CBA follows wall time: a frame over about 0.15 s during the wait drops the retry, and the landing review, with no margin, slips to the next sweep. Planner attempts last 0.15 s, which is 3 frames at 20, 5 at 30, 9 at 60 and 26 at 170. The maintenance sweep, every 3 s plus its own length, paces hold releases, initiative and strides and comes round sooner at high rates. Single-player pause is safe and acceleration mostly safe, from CBA's source | Done. First for a successor: score the prediction against `claude/harness_speed`, then the forced-long-frame probe |
| `claude/alarm_strides` | `2972cc9` | **Handed over 16:10.** Code at `40d06fe` passes the build check and self-test. No guard test has passed and the panel never ran | Under the alarm, `AUTOCOMBAT` off for the planning moment gets a stopped leader a path within the second (114 of 143 stops, probe at 30 frames a second), and he walks about 87 m in place of 25 m. A leader ordered COMBAT also needs AWARE borrowed. Neither works alone. A Headless Client transfer is safe: the switch stays on the machine that made it (16 of 16). **The cost: over 150 s the leader gets about 450 m ahead while the slowest follower is 200 to 281 m behind.** `bench_stride`, three repeats: quiet lanes unchanged, gains on the alarm lanes | First for a successor: the guard tests, then a cohesion probe (leash at 25 and 50 m and a re-issued `doMove` against the plain stride, all untested), then the 24 against 24 panel with cohesion measures. Handoff at `docs/research/probes/alarm_strides/HANDOFF.md` |
| `claude/harness_speed` | `d69ec48` | **Handed over 16:15.** Options built with defaults unchanged. Handoff at `docs/research/probes/harness_speed/HANDOFF.md` | **Recommends `idleFPSLimit` 60 at normal speed as the benchmark baseline**: every mission held 62. The larger-fights gap holds at 60 (0.31 against 0.41, 6 of 6 pairs, same-build −0.03) on a shared machine. Not settled: the composition, since v1.25's leader stall rose at 60 on six missions. The positive control reproduces at both caps, +21.6 and +20.9 points, 6 of 6 each. The fixed shard plan ran 157 s against 346 s with all workers and failed three tests that passed in every replay, and at `-j 4` it was 5 to 10% slower. Staggered launches do not pay here: a boot costs 6 to 9 CPU-seconds. No 2× mode. **The 30 fps panel's minimum frame rate was 15.6 to 17.5** | First for a successor: the panel at both caps in one batch, then the same-build spread and the suites at both caps, then every machine measurement again on 64 GiB as a before and after |
| `claude/route_planner_agent` | `d2be75c` | **Handed over 16:20.** Handoff at `docs/research/probes/movement_execution/HANDOFF.md` | `calculatePath` given an exact class still plans on a hidden local `C_man_1` civilian, 60 of 60 requests a class, so the one-argument change does not exist. A Headless Client's `createAgent` planner is unhidden on the server for all 151 of its frames, and a server-side enemy holds it in `targets` at `knowsAbout` 4 in 40 of 40 requests, without turning or firing. That enemy already knew the soldier. Planners: 0.7 to 1.2 a soldier-minute. Same-build control: last night's benchmark difference is noise. ACE and Zeus Enhanced react to the agent only through options that are off by default (source only) | **Recommendation: merge the cap on shortening alone, hold the carrier.** First for a successor: `probe_planner_reveal`, never run, six minutes, which decides between the agent for all, a choice by locality, and master as it is |
| `claude/teamfight_harness` | `61e02ee` | **Handed over 16:15.** Handoff at `docs/research/probes/larger_fights_baseline/HANDOFF.md`, every run id listed | **The bound prototype rarely acts**: 19 bounds in ten mirrored pairs, 6 of 36 leader stalls of 10 s or more ended, leader stalls 37 (610 s) against 36 (533 s), sustained stops 0.39 against 0.38. A bound itself works, about 24 m to a screened spot unhit, and then he stands again 20 m farther from a squad that does not close. **The formation-refresh control acts, on followers**: sustained stops 0.40 to 0.36 in 5 of 6 pairs, twice the same-build spread, while its leaders stood more. Both panels shared the machine: `fpsmin` about 4 in 16 of 32 missions against 15 to 18 alone, though the observer saw no frame over 85 ms, unexplained | First for a successor: reconcile the 60 fps result (the leader measure uses the lowest uid as the leader), test the re-issued leader move on the panel, rerun both prototype panels whole on a quiet machine |

**All ten agents had stopped by 16:15**: five finished (fire effect, first contact, late orders, frame-rate audit, framework compatibility) and five handed over (teamfight, alarm strides, harness speed, the planning agent, the late-stall origin). Every branch is on origin with a clean worktree, and each handoff has the same eight sections, ending with where its author would doubt the work. One was resumed for a last check that needs no server: the late-stall study's own scripts on the 60 frames a second panel.

Two readings of the standing leader now exist, a re-issued order (v1.25's routine) and a stride with `AUTOCOMBAT` off, and one caution: at 60 the leader measure does not yet separate the builds. Hold the choice between them until the batch at both caps is in.
