# 24 December, afternoon: the body, and six branches on today's master

[On the coordinator's desk](README.md) · [The evening round](evening_round.md) came before this · Written by the coordinator, 24 December 2026

## Where things stand

- **Master holds, since the [integration of the morning](evening_round.md#integrated-on-24-december):** the removal of the danger fallback (`cdf7d47`) and the route planner on a helper of bCombat's own (`ab5f758`), both merges the maintainer decided; the maintainer's line on driving the body (`30ca605`); the brief for the study that follows from it (`58724f7`); and the first-contact benchmark and close-contact probe as tools (`8e5a5d7`).
- **The next work is the body, not another decision.** The maintainer made it first priority on 24 December. Stage 1, a measurement by a Codex session, is [done and reviewed](#the-body-study-reviewed): the gap is not where the coordinator expected it. It is the soldier who is already moving when he needs cover. Stage 2 is now a study of that moving start, not yet commissioned.
- **Every waiting branch held master as of the early afternoon** and passed the full suite on it, apart from one test that fails by turns. Two of them are since merged in whole or in part: see below.
- **Answer Close Fire is no longer a playtest candidate by itself.** See [below](#the-maintainers-two-objections-to-the-close-contact-result).

## The maintainer's direction

Three statements of 24 December, in the order they came. They are in the [charter](../../AGENTS.md) and the [roadmap](../decision_roadmap.md#what-the-body-can-deliver); this is how they arose.

### The maintainer's two objections to the close-contact result

The study on `claude/close_contact` found that at 80 m bCombat takes the soldier off a shot he has, and its prototype, Answer Close Fire, recovers three quarters of the loss in a fight of six soldiers against three ambushers ([review](evening_round.md#at-80-m-bcombat-takes-the-soldier-off-his-shot-the-study-and-its-prototype-under-review)). The maintainer objected twice, and both objections hold. *Corrected the same evening: the coordinator had described the fight to him as three against three. The probe builds a squad of six against three ambushers, so the prototype was shown to work at two to one in the squad's favour, and the first objection is stronger than it was put.*

1. **Kills and deaths are one effect there.** The lives saved come from killing three enemies sooner. Against ten, a kill removes a tenth of the fire and the soldier stays as exposed. The branch's own record: against six ambushers, which is six against six, every squad is wiped out in every arm. The prototype was run there, against what this page first said: +0.23 ±0.11 kills of six and 0.02 ±0.01 fewer deaths a soldier, so it cost nothing and decided nothing. In 24 against 24 it changes nothing. With its range limit removed it costs 3.4 ±1.3 more attackers. *Outnumbered with cover he can fight from was never measured.*
2. **Cover is not one thing.** A soldier could be made more effective in cover, choose cover he can fight from, or move from poor cover to better. These are related, and the study tested them one at a time: the prototype with Fight From Cover gave +0.59 kills, less than the prototype alone.

**What the coordinator concluded, and the maintainer did not dispute.** Every position, the one he stands on included, has protection against the threats he perceives, a shot or none in a given stance, and a cost to reach it. How outnumbered he perceives himself to be sets the weight between protection and shot. Answer Close Fire is the case "here, unprotected, with a shot, at no cost". Immediate Return Fire is the older answer to the same intent: a short fire task at priority 10, decided by dice once for every window of close rounds (a new window opens after 0.1 s by default) and asked only of a soldier whom the cover decision kept or sent on, refused to a soldier who runs, and interrupted by any cover move at priority 100. Answer Close Fire fires nothing itself; it declines the run and the order to lie down, and leaves the firing to Arma and to return fire. One comparison should replace both.

### Decisions and execution are judged together

The maintainer: the work was driven by tactical decisions, and a benchmark of a decision is only as good as the soldier's ability to carry it out. The evidence was already in the same study: a run to cover at 80 m lasts 2.5 s, 1.14 s of it nearly still, and more than half of the deaths on a run fall in the still parts ([table](../decision_roadmap.md#what-the-body-can-deliver)).

### Driving the body is not cheating

The coordinator had written that turning and posture changes are Arma's animations and cannot be touched. The maintainer corrected that: making a soldier turn at a superhuman rate would be cheating, but carrying out normal behaviour ourselves so that it follows the intent is what direct hops already do. The test now in the charter: could a player's soldier do this, at this speed, knowing only what this soldier knows? "Never aim for him" is the coordinator's addition; the maintainer has read it and not objected.

The [roadmap](../decision_roadmap.md#what-the-body-can-deliver) lists what this reopens. The first two, leaving the idle animation at once and getting up from prone into the run, are the largest measured losses and change no decision.

## The study of the body's floor

**Stage 1, measurement.** [Brief](../research/body_floor.md). For eight kinds of action: what the animation itself takes, what Arma's soldier takes, what bCombat's takes. The maintainer runs it on Codex, whose usage has no five-hour limit, so that the coordinator's usage stays free for coordination. The session leads its own subagents: one per part in its own worktree on `codex/body_floor_<letter>`, a fresh subagent that replays every figure of a part before it counts, a status table in the report's resume note, and the result merged on `codex/body_floor`. The prompt the maintainer was given is in the coordinator's reply of 24 December; its rules are those of the brief plus: at most three subagents on Arma at once, every run through the host's queue, nothing merged.

**Stage 2, building.** One contributor owns the change to the start of a hop, since the first two candidates meet in one file. An independent recount follows. Then the key panels of the six branches are run again on the new base, which is the maintainer's real question: do the branches, and some closed prototypes, look different once the body is quicker?

**Why not otherwise.** Agents that talk to each other help where they own different parts and must agree an interface; here there is one part and one test host. One workflow for both stages would fix in advance what stage 2 must learn from stage 1.

## Six branches on today's master

The maintainer asked for every branch that awaits a playtest or a decision to take master, one Sonnet contributor a branch, and an Opus contributor for a conflict that blocks. Closed prototypes, instruments and archived branches were left alone.

| Branch | Tip | Full suite with a Headless Client on it | What was changed beyond the merge |
| --- | --- | --- | --- |
| `claude/close_contact` | `ba233a5` | 101 of 102 at `c6022be`: `test_answer_fire`. 6 of 6 alone after the move below | Holds the updated `claude/contact_posture`. `test_answer_fire` moved from 200 m beside an attack-test lane to (2950, 3900) |
| `claude/contact_posture` | `d6aa981` | Not run alone; both moved tests passed in the suite above | `test_contact_look` to (4700, 7800), `test_hold_fight` to (400, 6500), out of the attack test's band |
| `claude/handback_keeps_order` | `5c5b767` | 99 of 100: `test_c3_hop_guards`, G9 | Two limits its own fix closed were dropped from the cover-leg plan, which listed them as open and as fixed |
| `claude/leaderless_cover` | `e63e5e0` | 99 of 100: `test_c3_hop_guards`, G8 | Both new lanes of `test_hc_framework_guards` kept. Its lane moved east of the map's edge |
| `claude/wounded_cover_time` | `85541fb` | 100 of 100 | Nothing |
| `claude/first_contact_review` | `44f46e4` | Not run: it changes no code | A benchmark comment that described the removed fallback |

No run had a script error, and `test_hc_locality` passed in each.

- **`test_c3_hop_guards` failed once in two of four suites, at different cases.** Alone, six missions each: 6 of 6 on master `58724f7`, on `claude/leaderless_cover` and on `claude/handback_keeps_order`. The rule written before the run asked for 3 failures of 6 on a branch against at most 1 on master. So it is the test that [fails by turns in a full suite](evening_round.md), not the branches.
- **A test placed beyond the map's edge can fail for the place alone.** The coordinator first moved `test_answer_fire` to (9200, 6800). There the soldier found no cover to run to, and three cases failed. `test_fallback_scope` stands out there and passes, because it needs no cover. *A lane of `test_hc_framework_guards` on `claude/leaderless_cover` is out there too and passed once.*
- **Still against the ground rule.** `test_handback_order` has four lanes 550 to 750 m from attack-test lanes, and `test_leaderless_cover` shares ground with other fighting tests. Neither shares a mission with the attack test under the written plan. Both need a place before a merge.
- **One merge commit names its model.** The contributor on `claude/wounded_cover_time` signed with a model name against its brief. It is pushed; changing it needs a forced push, which nobody has asked for.
- **The branches are two documentation commits and one merge behind master again.** None of it conflicts with them.

**The two that were blocked** conflicted with master in the route planner itself. An Opus contributor resolved both: `claude/route_planner_agent` to `b78c2b4` and `claude/combat_handback_playtest`, which contains it, to `f06a616` (full suite 100 of 101, the failure G9 of `test_c3_hop_guards`, which it then ran 40 times a build: 1 failure on master, 0 on the branch).

### The route planner on master

`claude/route_planner_agent` at `b78c2b4`, squashed into master as `ab5f758` on the maintainer's word. Squashed because one early commit carried a private path.

- **What it is.** A soldier's route round an obstacle is planned on a hidden agent bCombat makes itself, of class `VirtualMan_F` and side Game Logic, on the soldier's own spot. `calculatePath` planned on a civilian of Arma's, whom a **Civilian present** trigger counts and whom Arma moves onto the cover with the answer.
- **How the conflict was resolved.** The branch's helper under master's rules: a life of 0.15 s and 20 frames, one planner at a time, a request that stays open while he lives. With a life of five frames `test_steady_travel` fails 3 of 3. The helper answers sooner than the civilian: median wait in the open 67 ms against 100 ms at 30 frames a second, 32 against 48 at 60. Among houses nine answers in ten come within 11 to 14 frames.
- **One departure from [the written plan](../plans/route_answers.md).** The plan let master's `isNil` wrapper go. It is kept: without it no answer was lost (0 of 40, three times), but a busy scheduler left the helper unhidden or without a goal for 73 frames over 120 requests. The deletion timer moved inside it.
- **The maintainer asked whether the 20 frames are a step back.** Against master, no: the 20 frames came in with the route fix of the morning, for Arma's civilian. Against the branch as last reviewed, yes: a slow or unanswered helper stands 20 frames where he stood 5. A default trigger checks every half second, so a full stay of 0.67 s at 30 frames is always caught and one of 0.33 s at 60 about two times in three (*arithmetic, not measured*). So master before this merge was worse than v1.29 for **Civilian present** triggers in a town, and the merge ends that. The coordinator had not put the morning's cost plainly before the maintainer; it is recorded here.
- **The maintainer asked whether `setDestination` makes the soldier walk.** It is given to the helper, never to the soldier. The handler that receives the route deletes the helper in its first lines; with no route he has no path, and the timer deletes him. *That he takes no step is read from the code and the contributor's statement, not measured as a displacement.*
- **The coordinator's review.** The merged `route.sqf` and `hop.sqf` read against master: the helper is made, hidden, given handler, goal and deletion timer in one uninterrupted step, and `hop.sqf` knows a planner by his class. A changelog entry for the route cap came twice and was removed once. Replay on `b78c2b4`: `test_steady_travel` 6 of 6 with a Headless Client, full suite 99 of 99, no script errors. The contributor's suite: 99 of 99. The merged test fails 3 of 3 on the old master and 3 of 3 with the old branch's code.
- **Open.** The playtest the successor asked for: a hosted fight round walls with Zeus and ACE, Keep Moving Under Fire on, a **Civilian present** trigger over it. No benchmark compares fights before and after; `bench_steady_travel` was level on the old branch.

### The first-contact tools on master

`8e5a5d7`, on the maintainer's word: `bench_first_contact`, the arms probe with its readers, and the reports of both studies, taken from `claude/first_contact_review` and `claude/close_contact` as files, without their history and without a line under `addons/`. Stage 2 of the body work needs them to measure a run to cover before and after.

- **Two fits to today's master.** The probe wrapped the fallback's stop function, which no longer exists, and failed outright when the fire task no longer said `doFire`. Both are now conditions: on builds from 24 December the arms `X` and `XB` are one arm and the suffix `order` changes nothing. The benchmark's `*_bare` scenes repeat `*_plain` there.
- **Run on master by the coordinator, to see that they work.** The probe: two missions of nine squads at 80 m, both passed, no script error, 62 frames a second, and both readers print their tables. The benchmark against itself (`ab1-d97f92486902`, the `cover_80_lethal` scenes, one repeat): every container finished with no fixture failure and no script error. Neither is a measurement: two missions and one repeat.
- **Arms for settings master does not have** (`look`, `fight`, `answer`) change nothing on master. The close-contact report says so at its head, with the maintainer's objections.


## The danger fallback is gone: review and merge

`claude/fallback_removal` at `f5100bd`, merged in `cdf7d47` on the maintainer's word.

- **What it removes.** The stop of 4 to 8 s to fire and the freeze signal that bCombat's danger FSM still gave soldiers in scope and in detail range whom it does not run, with the three FSM states and the two functions that served them.
- **Who that was.** Measured by the contributor on `ea2cb9d`, 24 men of a kind, 35 s with an enemy in view: captives held 22 of 24, fleeing soldiers 0 held and 8 gestures, uninitialised 19. Two kinds the coordinator's question to the maintainer had not named: infantry in a civilian-side group that a mission made hostile, held 24 of 24, and soldiers riding in a truck or open car, never held, 21 gestures among 48. The maintainer was told of both before deciding.
- **Zeus.** Arma made no call to the danger FSM for a soldier under `remoteControl` in four turns of 15 s, against 23 to 30 when he was not controlled. A Headless Client gave the commands; no human curator took part. *A human Zeus taking and releasing a soldier in contact is the open check.*
- **The coordinator's reading of the code.** The FSM that remains hands bCombat's own soldiers to the queue handler and empties the queue for everyone else. Nothing else refers to what was removed. The `forceSpeed 20` of a hop stays, with a comment that no longer names the stop.
- **The coordinator's replay.** `test_fallback_scope` and `test_danger_queue` 6 of 6 each, every logged case with nobody held and nobody signalling. Full suite with a Headless Client 99 of 99, no script errors. The contributor reported the same, and 2 of 2 failures of the rewritten test on master.
- **Not measured.** No benchmark has such soldiers, so there is no comparison of fights. The merged tree itself was built and self-tested, not run through the suite again: it differs from the tested one by documents only.

## The body study, reviewed

`codex/body_floor` at `6d27c26`, handed back by the maintainer on 24 December: [report](../research/body_floor.md), eight parts, 44 measured missions and 44 replays by reviewers who had not seen the authors' reasoning, 2,046 of 2,140 timing cells reproduced within each reviewer's tolerance and every miss listed. Research and probes only. **Merged into master in `21ec3f5`** as documentation, under the coordinator's own authority: history clean of private data, nothing under `addons/` or `tools/`. Measured on `58724f7`; master has moved since.

**What the coordinator checked.** The cells quoted below read straight from the committed table. The historical counts aggregated with a reader of his own: 4,481 requests, 1,748 refused for no room, 1,558 first hops, 495 wounded, 304 with a leader moving to cover, 159 obstacles, the same totals as his recount of the close-contact study that morning. *The raw archive of those fights was not read again, and no probe was rerun.*

**The coordinator's two first candidates are gone.** He had recommended leaving the idle animation at once and getting up from prone into the run. No soldier was idle at any of 4,194 requests with a recent sample, because knowing of an enemy already ends the idle animation. And the hop already uses the rising transitions: asking for the rise explicitly gains 0.08 s. The 0.37 s a run "changing posture" in the close-contact study was all posture changes together and cannot be had back.

**What the coordinator draws from the counts, beyond the report.** The report says most soldiers with no room to blend were moving. Counted over every request:

| Soldier at the request | Requests | First order a hop |
| --- | ---: | ---: |
| Still | 1,711 | 1,060, 62% |
| Moving | 2,483 | 431, 17% |
| No recent sample | 287 | 67 |

Of the 1,748 refused for no room, 1,620 were moving and 1,443 of those upright: the squad walking when the ambush opens. The rule that refuses them (`bcombat_fnc_hop_can_join`) is a safety rule: a moving man carries his stride into the new animation and can leave the cleared lane. It refuses any sideways or backward gait, any goal nearer than one second of travel, and any goal more than about 43° off his heading at a run. So a walking soldier whose cover is beside or behind him, or close in front, gets `doMove`. From rest `doMove` gains 2 m toward a goal ahead in 0.9 s, beside in 1.7 to 2.5 s, behind in 3.1 to 3.4 s. **Nobody has measured it from a moving start**, and that is where a third of all requests are.

**Accepted**

- The gap is the moving start, and it is the next assignment. The contributor recommends the same.
- A hop from standing pays for its crouch: 0.98 s to the first half metre against 0.40 s upright, 1.34 s to 2 m against 0.90 s, and then 2.9 against 3.9 m/s. Whether a soldier under fire should run upright and crouch on arrival is a question of exposure against time, to be measured with the moving start.
- The hop's refusal of the wounded is wider than the body's limit. Overall damage of 0.7 with sound legs still runs at full speed; the hop refuses at overall damage 0.5. Leg damage of 0.5 makes him limp, 2 m in 2.0 s, and driving the limp gains nothing. *How many of the 495 wounded requests had sound legs is not known.*
- Closed: idle exit, explicit rise, a driven limp, crawling to near cover (1.33 m/s at best), firing during a driven run (no shot by the soldier's own decision in any driven stride), driven turning for the sake of the shot (he fires before he is square, and the wait is in finding the target).
- Low: a sprint (5.05 against 3.93 m/s, a slide of 1.1 m upright and up to 2.9 m crouched, 5% of hops are 7 m or more) and stepping over (feet clear 0.80 m, the look of the body unconfirmed).

**Costs for the decision model.** These can price an option now, in place of distance over speed:

| From rest, to gain 2 m toward the goal | Hop | `doMove` |
| --- | --- | --- |
| Crouched | 1.05 to 1.24 s, any direction | 1.07 s ahead, 2.0 s beside, 3.1 s behind |
| Upright | 1.34 to 1.60 s, any direction | 0.94 s ahead, 1.7 s beside, 3.2 s behind |
| Prone | 1.85 s, any direction | 2.3 s ahead, 2.5 s beside, 3.4 s behind |

Then 2.9 m/s crouched and 3.9 m/s upright, and a slide of 0.6 to 0.9 m at the stop. Lying down costs 0.8 s at the next start whatever carries him, which belongs in the decision to lie down. Whether a hop is admitted is known before the choice, from the dry run. *From a moving start none of these is known.*

**Unresolved**

- Time from a moving start, by speed, by the bearing and distance of the cover, for `doMove`, for a brake followed by a hop, and for a stride carried into the hop.
- Whether an upright run to cover costs more in hits than it saves in time.
- The damage of each wounded request.
- A player's own turn rate. Arma turns a standing soldier at about 70° a second; the hop steers at 300 and 170. Nobody has timed a player.
- The 304 requests refused because the leader was moving to cover: why that rule exists and what it costs.

**The maintainer on turning, 24 December.** A body that is drawn is turned with `setVectorDir`, not `setDir`, which stutters. The record agrees: hops were changed for exactly that ([Keep Moving Under Fire](../plans/steady_travel.md)). The study's probes used `setDir` only to place soldiers before the clock started, and measured no driven turn at all. The rule is now in the [code guide](../../addons/main/AGENTS.md#driving-the-body) and goes into the next brief. One `setDir` remains in the mod, a single snap before a throw.

**Next assignment, recommended to the maintainer:** the moving start. First measure on live fights what a moving soldier's cover request looks like and how long he then takes to gain ground toward the cover. Then, in probes only, compare today's `doMove` with a brake and a hop (which `claude/leaderless_cover` already does for a squad without a leader) and with a stride carried into the hop on a wider cleared lane.

## Benchmarks at twice the speed: a second look

The maintainer asked on 24 December for a reassessment of the [recommendation against acceleration](../research/time_acceleration.md#integration-recommendation), after an independent Codex session measured a correction for CBA's timers on `750c760`. Its evidence is uncommitted, in that session's worktree on the host under `tmp/clock_2x_750c760` (73 missions, a per-mission table, the temporary correction and a reader). Nothing is built.

- **Recounted by the coordinator** from the per-mission table with a reader of his own: every headline figure comes back. A turn's first animation request 0.343 s corrected at 2× against 0.349 s at 1× and 0.688 s uncorrected. A two-second CBA delay 2.026 s against 4.021 s. The fight at 200 m, eight missions a speed: no measure differs beyond its error, and a worker takes 37.2 s against 60.7 s. The raw logs show the correction loaded in all eight fast missions and 46.9 mission seconds in 23.9 real ones.
- **What that evidence cannot carry.** Eight missions a side could only have shown a difference of 7% in the first shot, 16% in rounds and 20% in survivors. One scene, one build, no comparison of builds.
- **Corrected 2× at a cap of 60 behaves as 1× at 30 did**, in what was measured: 31 frames a mission second, a turn in 11 or 12 frames against 23, a peak turn of 9.8° a frame against 10.3° at 1× and 30. So what is known to differ between 30 and 60 frames differs here: route answers among houses went unanswered 10 times in 120 at 30 frames and once at 60.
- **The correction as written would spoil a comparison of builds.** It takes twelve functions from the checkout that runs the harness and overrides them in the mission, so both builds of an A/B would run the head's version of them. A correction has to be made from each build's own functions, at run time.
- **Load.** A mission frame gains at most 100 ms, so at 2× every real frame over 50 ms loses time. Two of six fast missions lost a step in the batch that overlapped with others. A 24 against 24 fight has not been tried.
- **The idle Headless Client** restores 62 frames a mission second at 2×, costs a second process of about 1 GiB, and ran 23 s behind the server. With it a mission saves 32% of its time, not 39%, and the frames a mission costs the host are those of 1×: it shortens the wait for a result and saves the host nothing.
- **Recommended to the maintainer:** build the opt-in mode with the two parameters he named, keep 1× the default and the only ground for a merge or a release, and settle by one experiment which benchmarks may use which mode. The reply of 24 December has the design and the experiment.

## What waits for the maintainer

- **Start the Codex session** for the [body's floor](../research/body_floor.md).
- **A playtest of master:** as Zeus, take over and release a soldier in contact; watch an armed captive and a hostile civilian-side fighter meet an enemy. They should keep moving.
- **The playtests of the [morning's list](evening_round.md#playtests)** stand, except that Answer Close Fire is no longer first. The maintainer expects the body work to put the six branches in a new light, so none of them is urgent before it.
- **Choices still open** are [those of the morning](evening_round.md#choices-still-open).
