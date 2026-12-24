# Keeping tests off each other's ground

[Testing guide: isolation](../../tools/AGENTS.md#writing-tests-toolstest_harnessbcombat_testvrtests) · Proposal, nothing built, 24 December 2026 · Step 1 deferred by the maintainer · Base `3807f2d4` · Work `claude/test_ground_plan`

This is test tooling with no roadmap item. It answers the gap that the ground map on `claude/ground_map` (`ac6e2d8b`, merged on 24 December in `4277853`) laid open.

## In short

- **Recommendation: let the shard plan keep tests apart by mission, not by place.** What spoils a test is a fight earlier in the same mission. Twelve missions are twelve empty maps, and each needs room for only about eight tests.
- **The present twelve missions are enough.** A plan exists in which no listed test follows a near neighbour, with the longest mission at 156 s, as today. It still exists when every pair that *might* be under 250 m is kept apart as well.
- **Today's plan breaks the rule 11 times for certain.** In 11 pairs one of the eleven listed tests runs after a test whose soldiers stood within 750 m.
- **Do not expect a clean suite from it.** Of 12 test failures in 21 recent full runs on a written plan, 2 look like spoiled ground.
- **Second, a probe of a cleanup that releases Arma's memory.** It is the only option that also helps inside one test, and it might cost almost no time. Two engine facts decide it.
- **First step:** give the plan's generator the 750 m rule for the eleven tests, and write the plan again.

## Decision and scope

**Problem.** The isolation rule asks for 250 m between any two tests, and 750 m round a test that needs Arma's own `ATTACK` or a walked route. The map is too full for that. A new test finds 1.5% of the map free, and none if it needs `ATTACK` itself.

**Outcome that justifies a change.** A new test can be placed without a search for free ground, and a listed test never fails because of what ran before it.

**Unchanged.** The mod, what each test checks, the number of missions, and the way benchmarks run (each scene in a fresh mission).

**For the maintainer.** Whether to spend about six hours of machine time on the [comparison](#did-it-help) that shows whether failures drop. The rule can be adopted without it, but then no claim of fewer failures should be made.

## Evidence

### Read in code or records

- **Sequence.** `initServer.sqf` runs a mission's tests one after another and logs each test's `GROUND`: the 250 m cells its soldiers stood on, sampled every half second. A soldier who lives for less can be missed.
- **Cleanup.** `BCT_cleanup` (`tests/helpers.sqf`) calls `deleteVehicle` on living soldiers. No test kills its enemies as a cleanup step, though some kill in the course of a case.
- **The memory.** An enemy deleted alive stays in the other side's memory for the rest of the mission, and that side's routes bend up to about 600 m to either side ([used ground](../research/used_ground.md)). A living soldier who knows him and learns that he is dead or captive releases it.
- **The plan.** `generate_shard_plan` places tests by weight alone: client tests over three missions, then the rest, longest first. It knows nothing of ground. `check_shard_plan` tests only that every test is listed once and that client tests have a client.
- **Order inside a mission.** Client tests come first, then the others in registration order, then `HC_LAST`.
- **Reporting.** `mark_shared_ground` (`run_conditions.py`) already notes on each test the earlier tests of its mission in the same or a touching cell. It does not reach 750 m.

### Counted for this plan

From the saved suite log of the release check on master, with the branch's tool. The solver was a throwaway script using the plan's own weights. Nothing was run in Arma.

| Pairs of tests | On the map | In one mission of today's plan |
| --- | ---: | ---: |
| 750 m rule certainly broken | 114 | 11, each with the listed test second |
| 750 m rule possibly broken, the certain ones included | 207 | 16, 13 of them with the listed test second |
| 250 m rule possibly broken | 435 | 39 |
| Sharing a cell | 153 | 14 |

The tool reports four certain pairs in one mission because it counts only those that also share a cell. The eleven, first test first:

- `bullet_sensor` and `throwables` before `steady_travel`
- `chase_orders` before `initiative`
- `cover_convention` and `hearing_evidence` before `c3_hop_guards`
- `hc_cover_convention` before `hc_attack_codex`
- `hc_cover_launch` before `hc_steady_travel` and `hc_long_strides`
- `hold_fire` before `cover_launch`
- `lean` and `peek_completion` before `attack_codex`

### How much of the unreliability is ground

**The mechanism is real.** `test_attack_codex` failed 21 of 22 after five tests that fought on its old ground, 0 of 6 alone and 0 of 4 when moved ([record](../research/suite_reliability.md#test_attack_codex-ground-spoiled-by-earlier-fights)). A new test 350 to 450 m from its present lanes made it fail 6 of 6.

**Its share of today's failures is small.** I read the run histories kept on the test machine:

- **21 full runs on a written plan**, 23 December 23:57 to 24 December 17:14, several branches among them. 13 were clean. The other 8 had 12 failed tests.
- **Two of the 12 show the sign of spoiled ground, a refused `ATTACK`:** `attack_codex` after `lean` and `peek_completion`, and `c3_hop_guards` ("squad leader should assign ATTACK") after `hearing_evidence`. In both cases the plan broke the rule.
- **The other ten do not show it.** They are, for example, a hop refused with "no room to blend", a stance, or requests that shared the engine's script time.
- **Breaking the rule usually does no harm.** `attack_codex` ran after those two tests in all ten runs on plan `fe0109cd` and failed once.
- **Over 64 full runs of all plans there is no correlation to see.** Listed tests failed 15 of 545 times after a certain near neighbour and 11 of 159 times without one. Builds and test fixes changed throughout, so this neither proves nor refutes an effect.

### Inferred or unconfirmed

- *Inferred:* the refused `ATTACK` comes from the same memory that bends routes. The study says this was not tested. If it is wrong, option 1 still works, because it does not depend on the cause. Option 2 would not help `attack_codex`.
- *Inferred:* 21 tests name no hostile soldier in their files or helpers, so they cannot leave the memory behind. Four of the eleven listed tests are among them.
- *Verify:* how far the refused `ATTACK` reaches. 750 m was measured for routes only.
- *Verify:* whether a warm server (`--pool`) keeps the memory when it restarts its mission.

## The options

| | What it costs | What it cannot do |
| --- | --- | --- |
| **1. Rule of missions** | A constraint in the planner and a stored ground map. No server time | Help a test spoiled by its own earlier cases, or a `-k` selection in one mission |
| **2. Release at cleanup** | 40 to 60% more server time if each test waits, perhaps nearly none if it need not | Repair enemies that a test deletes alive midway |
| **3. More ground** | A second mission file, new coordinates, new calibration | Remove the cause: the new ground fills up too |
| **4. Fewer fights** | Editing and re-proving many tests | Reach the tests whose subject is a fight |
| **5. Only checking** | Nothing more | Admit a new test that needs `ATTACK`, or mend the 114 pairs |

### 1. A rule of missions in the shard planner

**The rule.** A listed test never runs after a test whose ground may be within 750 m. If the listed test can run first, the two may share a mission. Two listed tests that are near each other get different missions. Later, on a finer map, no two tests within 250 m share a mission at all.

**Can twelve missions keep it?** Yes. Search results with three client missions; "longest" is the estimate from the plan's weights, 156.5 s today:

| Rule | Pairs that need separate missions | Breaches left | Longest mission |
| --- | ---: | ---: | ---: |
| 750 m certain, listed test first where possible | 23 | 0 | 156 s |
| **750 m possible, listed test first where possible** | 47 | **0** | **156 s** |
| 750 m possible, always separate | 207 | 0 | 166 s |
| The bold rule and 250 m possible | 459 | 0 | 156 s |
| The same on the union of four suite logs | 498 | 1 | 163 s |

- **Balance.** All tests together take 1,856 s, so twelve missions cannot go below 155 s. The rule costs nothing measurable.
- **The search.** The present method, longest first into the emptiest mission, with forbidden missions skipped, already solves the bold row at 156.5 s. The strict row needs a short repair by swaps: skipping alone leaves one breach. The repair must be deterministic, with a fixed seed or order.
- **Fewer missions.** The bold rule can be kept with as few as four, the strict one not with eight or ten in this search. `-j` does not matter: it sets how many missions run at once, not what they contain.
- **Room to grow.** If *every* test were on the 750 m list, always separate and with certain breaches only, twelve missions would still do (159 s). With possible ones the search left three breaches. So there should be room for the fifteen tests the map's author was unsure about.

**What the planner must know.** The ground of each test, kept in the repository beside the weights. The run history belongs to one checkout, and the plan must come out the same on every host.

- Store the *union* of several full runs. Between four logs 29 tests changed cells.
- Record the runs and the cell size.
- Four tests never show a soldier (`settings_init`, `degradation`, `danger_queue`, `smoke_scores`). List them as having no ground, so that they differ from tests nobody has mapped.

**A new test.** Its author must run it alone ten times anyway. `shard-plan --write` takes its ground from such a run. Without any ground it refuses and names the command to run. The self-test already fails on a test missing from the plan, and would fail on one missing from the map.

**Order.**

- Listed tests move to the front of their group: after the client tests, or among them.
- `test_hc_long_strides` must stay late, because its setting can be lost in the first seconds ([harness speed](../research/harness_speed.md#part-2-a-written-shard-plan)). Its neighbours therefore go to other missions.
- A listed test should not be the very first either. A mission's first seconds are different, and one quiet test before it is enough.

**The client missions.** Client tests stay in three missions. Nine pairs of them break the 750 m rule or may, six of those with `test_hc_attack_codex`, and the three missions can hold them apart. Their lanes count like any others, because the sampler reads all soldiers on the server.

**Selections and repeats.**

| Run | Behaviour |
| --- | --- |
| Full suite, `--fixed-shards` with `-k` | Keeps the rule. Dropping tests from the plan cannot add a breach |
| `-k` without it, `--timed-shards` | Shared out by weight as now. Breaches are **printed, not refused**: replaying a spoiled mission on purpose must stay possible |
| `--repeat N` | Every copy has its own servers, so copies cannot spoil each other. By default all selected tests share one mission in each copy, so the same notice applies |
| `--pool` | As `-k`, and see *verify* above |

**Reporting a breach.**

- In the written plan: `check_shard_plan` names both tests, their order and the distance, and the self-test fails.
- After a run: the runner compares the ground just logged with the stored map. A test that strayed into another's reach gives a warning, not a failure.
- On a failed test: its conditions name earlier tests within 750 m if it is a listed one.

**Verification.** Offline: unit tests with made-up maps for a separable pair, a pair solved by order, two listed neighbours, `HC_LAST`, an unmapped test and an impossible plan. Then [the comparison](#did-it-help).

### 2. Releasing the memory at cleanup

**What is known.** One soldier of each side is told of the other side, everybody else dies, and after 10 s all are deleted. That released everything (0 of 72 walks bent, with 5 s of waiting). After fights in which some lived, 5 s failed in 1 of 4 missions and 15 s in none of 3. Making the known enemy captive 15 s before deletion worked too (0 of 36). Bodies removed within half a second spoiled it.

**What waiting would cost.** 78 tests name enemies. One wait of 10 to 15 s each is 780 to 1,170 s on top of 1,856 s, so missions grow from about 155 to 220 to 250 s. Some tests clean up between cases (`test_initiative` in ten places), which would cost more.

**A design without the wait.** Two captive witnesses, one of each side, stand in a far corner for the whole mission. Cleanup tells them of the enemies and kills the soldiers. The test goes on at once, and the bodies are deleted 15 s later in the background. Whether a far witness, or bodies hidden at once, still releases the place is **unconfirmed**.

**What else a death does.**

| Effect | Source | Consequence |
| --- | --- | --- |
| The mod's `Killed` handler clears sight, pause and movement evidence | Read, `XEH_postInit.sqf` | Harmless on soldiers about to go |
| Squadmates get a "dead body of the group" danger event, which raises alarm | Read, `lib/fsm.sqf`, cause 5 | A squad must die in one frame. Partial cleanups are at risk |
| `LeaderChanged` clears the squad's movement evidence, and a leaderless squad takes no orders for a while | Read, and a known engine trap | The same: never kill part of a squad a test still uses |
| Bodies and dropped weapons lie on the next test's ground | *Inferred* | Another reason for option 1 first |
| Tests that count or check things right after cleanup, such as `test_combat_stress` on the suppression loop | Read | Each must be run again |
| `setDamage 1` raises `Hit`, names a killer or changes ratings | *Verify* | Would reach the mod's hit handler |
| `reveal` and `setDamage` for soldiers owned by the headless client | *Verify* | May have to run on the client |

Enemies deleted directly by a test or fixture (`edge_fixture`, `lean_fixture`, `opening_fixture`, `test_cover_hold`) bypass `BCT_cleanup` and need their own change.

**The probe that settles it.** Extend [`used_ground`](../research/probes/used_ground/README.md), nine lanes to a mission. First scene as in the study: a full fight with damage. Then, on the same ground, walkers of *both* sides at 0, 5 and 15 s after the cleanup, and the three `ATTACK` lanes of `test_attack_codex` 350 to 450 m away.

| Arm | Cleanup |
| --- | --- |
| A | Nobody was there (clean control) |
| B | Deleted alive, as today (spoiled control) |
| C | The study's reset: witness 350 m away, 10 s wait |
| D | Standing witnesses at least 3 km away, bodies deleted after 15 s |
| E | As D, bodies hidden at once |
| F | Nobody dies: all made captive and hidden, deleted after 15 s, witnesses told |
| G | As D, with the squads owned by the headless client |

Twelve missions an arm. Arms A to F run with and without bCombat. It also logs `Hit`, `Killed` and rating changes on the dying, and danger events in a bystander squad 100 m off.

*Criteria, fixed before the run.* A walk is bent when its first planned route leaves the straight line by more than 28 m, as in the study.

1. **The probe is valid** if B bends at least 9 in 10 walks that start on the old ground, and A none.
2. **The `ATTACK` link holds** if B refuses at least one lane in 6 or more of 12 missions and A in at most 1. If B refuses in 2 or fewer, the memory does not explain `attack_codex` under these conditions. Anything between is undecided.
3. **A cleanup works** if no walk of either side is bent at 15 s in any mission and it refuses `ATTACK` no more often than A. If it also passes at 0 s, no gap is needed between tests.
4. **It is harmless** if the bystander squad gets no danger event and bCombat logs no script error.

If only C works, do not build it into every cleanup: the time buys what option 1 gives for nothing. If D, E or F works, take the simplest one that is harmless.

### 3. More ground

- **Altis** is in the test server's files, and `ab --world Altis` already runs a benchmark there. Stratis, Malden, Livonia and Tanoa map files are present as well (I listed the volume, nothing was started).
- **To check first:** whether the server loads the last three without further content or licences, their usable flat and empty areas, boot time and memory, and whether the 100 or so tests with fixed coordinates pass on uneven ground. `run` has no `--world` option, only `ab` has.
- **Against it.** Tests rely on VR's flat, empty ground, where every wall is one they placed. The Altis mission is also a hand-kept copy that drifts from the VR one.
- **Moving groups of tests apart on VR** cannot work for all: the map is full. Moving one test is still right when the planner finds no solution.

Twelve missions already provide twelve maps. A second terrain is worth a look only when a test needs terrain for its own sake.

### 4. Fewer fights on shared ground

- **Without enemies already:** 21 tests, by a search for hostile sides and classes in each file and its helpers. The planner may put these before a listed test freely. The search could miss a side passed as a variable, so check each before relying on it.
- **Could lose their live enemy:** tests that need only a stimulus or a stored sighting. Candidates to read are `test_evidence`, `test_danger_queue`, `test_long_frame_retry`, `test_long_frame_landing` and `test_ownership_rules`. I judged these by name and by the search, not by reading each through.
- **Cannot:** anything about sight, fire, suppression, cover under threat or `ATTACK`, which is most of the suite.
- **Cheaper than removing an enemy:** make him captive 15 s before the end of a test that waits anyway, while a soldier who knows him lives.

This is a habit for new tests, not a project. With an enemy-free mark, the certain 750 m pairs that need separate missions fall from 23 to 9, but the plan is solvable without it.

### 5. Doing nothing but checking

`ground_map.py --check` before a commit stops a new test on ground known to be used. It lets through:

- the 114 pairs already there
- a test whose soldiers walk further than its author says
- a neighbour that is harmless until the plan is written anew and puts the two in one mission

It would also turn away nearly every new test, since 98.5% of the map is refused. As the only measure it blocks work without mending anything. As a **report** it stays useful.

## Recommendation

| Step | What | Check |
| --- | --- | --- |
| 0 | Finish the two suite runs already owed for `claude/ground_map`, then merge it. It supplies the map and the tool | Both pass, the 25 m log is complete |
| **1** | **The 750 m rule for the eleven tests in `generate_shard_plan` and `check_shard_plan`, a stored ground map, a new plan** | Offline: no breach, longest mission at most 172 s (10% over today). Then five full runs |
| 2 | The same check printed for `-k`, `--timed-shards` and `--repeat`; strays reported after a run | Unit tests |
| 3 | The 250 m rule, on the 25 m map | Offline as in step 1 |
| 4 | The cleanup probe. Adopt a cleanup only if it passes, one test family at a time | Its criteria above |

**The smallest first step** is step 1 with the 250 m cells of a saved log. It needs neither the finer map nor any change to the mission, and can be written and checked without Arma. Counting "possible" as "broken" is safe because the plan stays solvable.

**What it replaces in `tools/AGENTS.md`.** The "Own ground" paragraph would become, in substance:

> Two tests may use the same ground if they never share a mission. The shard plan sees to that: `shard-plan --write` keeps a test listed in `ground_rules.json` from running after another test within 750 m. Record a new test's ground from a run of its own, then write the plan. If the plan cannot be solved, move the test. In a `-k` selection the runner names pairs that are too near, and a failure there says nothing until the test has also failed alone.

The history of the collisions stays in [suite reliability](../research/suite_reliability.md). Until step 3 is in, the 250 m rule remains as advice.

**What the eleven-test list becomes.** Its meaning changes from "keep others 750 m away" to "**must not run after a fight within 750 m**". The names and reasons stay. Each entry could gain a distance of its own once the probe has measured one. A test joins when it waits for Arma's `ATTACK` or judges a walked route. The fifteen unsure ones can join after step 1 if the plan stays solvable. If step 4 yields a cleanup that works, the list shrinks to tests whose neighbours delete enemies midway.

## Did it help?

**Criteria, to be fixed before the run.** Old plan against new plan, same commit, `--hc`, stock frame rates, run by turns. **60 full runs of each**, at about 3 minutes a run (six hours). Missions with the drag pose are void and rerun, whichever plan they belong to.

A **place failure** is counted from the message alone, before looking at the plan. It is one of these:

- `test_attack_codex` or `test_hc_attack_codex`: "native engagement present"
- `test_attack_cover`: the subordinates "should take an engine ATTACK"
- `test_c3_hop_guards`: the leader "should assign ATTACK"
- `test_cover_launch` or `test_initiative`: no soldier found in a real engine `ATTACK`
- `test_cover_route`, `test_long_strides`, `test_steady_travel` or their client copies: a planned route bent away from the straight or expected one

| Question | Yes | No |
| --- | --- | --- |
| **Fewer place failures?** (runs with at least one) | One-sided Fisher p below 0.05: 5 against 0, 7 against 1, 9 against 2 | Otherwise not shown |
| **Could the comparison tell?** | The old plan has at least 5 such runs | Undecided, and reported as such |
| **Anything worse?** | No test fails in more than 6 of 60 on the new plan while failing at most half as often on the old | Put that test back in its old place, find out why, repeat |
| **As fast?** | Median wall time at most 10% longer | Revise the balance |

- **It may well be undecided.** At the rate seen (2 of 21 runs) the old plan reaches 5 of 60 in about two tries out of three, even if the new plan ends every place failure.
- **A cheaper look first.** Run only the old missions that hold a certain breach against the new missions with the same listed tests. That shows the same failures for less server time, but not the effect on the rest of the suite.
- **A place failure under the new plan** with no neighbour inside 750 m would mean that the distance is too short or the cause is another. Replay that mission in its order before changing anything.
- **Report the total of clean runs too,** without making it a criterion. Most failures have other causes, and this change does not touch them.

**When to abandon the rule of missions.** If a listed test fails as often alone in a fresh mission as after near neighbours, take it off the list.

## What I would not do

- Give each test its own mission. About 100 boots of 6 to 10 s cost more than the rule does, and it hides real leaks between tests.
- Refuse a `-k` run because two tests are near. That blocks the replays that find such faults.
- Rerun a failed listed test automatically, or loosen its check.
- Put a kill and a 10 s wait into every cleanup before the probe.
- Move tests again to satisfy the 750 m rule on one map, or port the suite to another terrain for room.
- Generate the plan from one checkout's history. Hosts would stop running the same missions.

## Limits of this plan

- The map comes from 250 m cells, so most distances are ranges. The plan estimates use stored weights, not a run.
- The solver is a random search. "0 breaches" is a proof by example, but "1 breach" does not prove that no better plan exists.
- The failure counts mix branches and builds, and rest on histories that not every checkout still has.
- A new plan puts tests in new company. The first written plan exposed `test_hc_long_strides` that way, so expect a surprise of that kind.

## Open questions

1. Does the refused `ATTACK` come from the enemy memory, and how far does it reach?
2. Does a witness kilometres away release a place, and do bodies hidden at once still count?
3. Is the memory of soldiers owned by the headless client kept on the server, on the client or on both?
4. Does `--pool` carry the memory from one restart to the next?
5. Which of the fifteen unsure tests belong on the list?

**Next action** — Step 0 is done: both suites ran on 24 December (99 of 99 on the default grid, 98 of 99 on cells of 25 m with one failure on record as failing by turns) and the map is merged. **Step 1 is deferred:** the maintainer decided on 24 December that the rule of missions is to be built at some point and not now. It is listed under the roadmap's [deferred opportunities](../decision_roadmap.md#5-deferred-opportunities). Nothing else here has been built or run.
