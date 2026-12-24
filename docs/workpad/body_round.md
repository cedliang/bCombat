# 24 December, afternoon: the body, and six branches on today's master

[On the coordinator's desk](README.md) · [The evening round](evening_round.md) came before this · Written by the coordinator, 24 December 2026

## Where things stand

- **Master holds, since the [integration of the morning](evening_round.md#integrated-on-24-december):** the removal of the danger fallback (`cdf7d47`) and the route planner on a helper of bCombat's own (`ab5f758`), both merges the maintainer decided; the maintainer's line on driving the body (`30ca605`); the brief for the study that follows from it (`58724f7`); and the first-contact benchmark and close-contact probe as tools (`8e5a5d7`).
- **The next work is the body, not another decision.** The maintainer made it first priority on 24 December. Stage 1, a measurement by a Codex session, is [done and reviewed](#the-body-study-reviewed): the gap is not where the coordinator expected it. It is the soldier who is already moving when he needs cover. Stage 2, the [study of that moving start](../research/moving_start.md), is [done, reviewed and merged as research](#the-moving-start-measured-review): a hop that orders the stop itself and turns him meanwhile is worth building, in lanes. No fight has been run with it and nothing is built.
- **Every waiting branch held master as of the early afternoon** and passed the full suite on it, apart from one test that fails by turns. Two of them are since merged in whole or in part: see below.
- **Answer Close Fire is no longer a playtest candidate by itself.** See [below](#the-maintainers-two-objections-to-the-close-contact-result).
- **Later the same evening:** two branches were made ready for play and [read by a second reviewer](#two-branches-made-ready-for-play-and-what-a-second-reader-found), who found that the combat hand-back relaxes a squad under distant fire; [the record was audited](#the-record-audited); [the test ground turned out nearly full](#the-test-ground-is-nearly-full); and a [design for funnel records](#a-design-for-funnel-records) is merged as a proposal. The [check before 1.29.1](#the-check-before-1291-and-the-release) found no difference in play, and the maintainer released v1.29.1 that evening.
- **Late on 24 December, after the release:** the [replay stopped the position comparison as designed](#the-replay-the-sum-fails-its-own-stop-rule); a [study of distant and silenced fire](#fire-from-far-away-and-from-a-silenced-weapon), a [plan for keeping tests apart](#the-test-ground-is-nearly-full) and a second pass of the audit are merged; and the [run queue](#the-queue-built-review) is built, merged in `8c218f9` and in use on this host in place of the temporary script. The [accelerated benchmark mode](#the-mode-built-and-measured-review) came back from its Codex contributor, was reviewed, combined with the queue and merged in `7ab9e17`.
- **Formation renewal under the alarm came back negative** and is [closed](#formation-renewal-under-the-alarm-review-and-closing), its record and readers on master.
- **Two documentation studies came back the same evening and are merged:** a [design for one comparison of positions](#the-position-comparison-a-design-reviewed), a proposal with nothing built, and a [re-read of the closed prototypes](#the-closed-prototypes-read-again-with-the-funnel), which found that the body did not sink them.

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
| `claude/handback_keeps_order` | `5c5b767`, since moved to `ac4eb8a` | 99 of 100: `test_c3_hop_guards`, G9 | Two limits its own fix closed were dropped from the cover-leg plan, which listed them as open and as fixed |
| `claude/leaderless_cover` | `e63e5e0` | 99 of 100: `test_c3_hop_guards`, G8 | Both new lanes of `test_hc_framework_guards` kept. Its lane moved east of the map's edge |
| `claude/wounded_cover_time` | `85541fb` | 100 of 100 | Nothing |
| `claude/first_contact_review` | `44f46e4` | Not run: it changes no code | A benchmark comment that described the removed fallback |

No run had a script error, and `test_hc_locality` passed in each.

- **`test_c3_hop_guards` failed once in two of four suites, at different cases.** Alone, six missions each: 6 of 6 on master `58724f7`, on `claude/leaderless_cover` and on `claude/handback_keeps_order`. The rule written before the run asked for 3 failures of 6 on a branch against at most 1 on master. So it is the test that [fails by turns in a full suite](evening_round.md), not the branches.
- **A test placed beyond the map's edge can fail for the place alone.** The coordinator first moved `test_answer_fire` to (9200, 6800). There the soldier found no cover to run to, and three cases failed. `test_fallback_scope` stands out there and passes, because it needs no cover. *A lane of `test_hc_framework_guards` on `claude/leaderless_cover` is out there too and passed once.*
- **Still against the ground rule.** `test_handback_order` has four lanes 550 to 750 m from attack-test lanes, and `test_leaderless_cover` shares ground with other fighting tests. Neither shares a mission with the attack test under the written plan. Both need a place before a merge. *Since then `ac4eb8a` moved the lanes of `test_handback_order`.*
- **One merge commit names its model.** The contributor on `claude/wounded_cover_time` signed with a model name against its brief. It is pushed; changing it needs a forced push, which nobody has asked for.
- **The branches were two documentation commits and one merge behind master again when this was written.** None of it conflicted with them.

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

Of the 1,748 refused for no room, 1,620 were moving and 1,443 of those upright: the squad walking when the ambush opens. The rule that refuses them (`bcombat_fnc_hop_can_join`) is a safety rule: a moving man carries his stride into the new animation and can leave the cleared lane. It refuses any sideways or backward gait, any goal nearer than one second of travel, and any goal more than about 43° off his heading at a run. So a walking soldier whose cover is beside or behind him, or close in front, gets `doMove`. From rest `doMove` gains 2 m toward a goal ahead in 0.9 to 2.3 s, beside in 1.7 to 2.5 s, behind in 3.1 to 3.4 s. **Nobody has measured it from a moving start**, and that is where a third of all requests are.

**Accepted**

- The gap is the moving start, and it is the next assignment. The contributor recommends the same.
- A hop from standing pays for its crouch: 0.98 s to the first half metre against 0.40 s upright, 1.34 s to 2 m against 0.90 s, and then 2.9 against 3.9 m/s. Whether a soldier under fire should run upright and crouch on arrival is a question of exposure against time, to be measured with the moving start.
- The hop's refusal of the wounded is wider than the body's limit. Overall damage of 0.7 with sound legs still runs at full speed; the hop refuses at overall damage 0.5. Leg damage of 0.5 makes him limp, 2 m in 2.0 s, and driving the limp gains nothing. *How many of the 495 wounded requests had sound legs is not known.*
- Closed: idle exit, explicit rise, a driven limp, crawling to near cover (1.33 m/s at best), firing during a driven run (no shot by the soldier's own decision in any driven stride), driven turning for the sake of the shot (he fires before he is square, and the wait is in finding the target).
- Low: a sprint (5.05 against 3.93 m/s, a slide of 1.1 m upright and up to 2.9 m crouched, hops of 7 m or more are 5% of requests) and stepping over (feet clear 0.80 m, the look of the body unconfirmed).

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

## The moving start, measured: review

`claude/moving_start` at `51ead1f`, handed over by the maintainer late on 24 December. [Report](../research/moving_start.md), [probes](../research/probes/moving_start/README.md). Merged as research in `175268b`: nothing under `addons/` or `tools/`. The review's own changes are in `8e27ed1` and `dcf358c`.

**What it says.** Half of all cover requests in a fight come from a soldier who moves. Six in ten of those are refused a hop for want of room to blend, 31% of all requests, and get `doMove`: they run on, stop, turn on the spot and start again. Braking first does not help. A hop that orders the stop itself, turns him while he stops and asks for the run when he nearly faces the cover was 0.7 to 0.8 s sooner at 2 m and at the cover, where the cover lies beside or behind him. An upright man runs upright and kneels on arrival.

**What I checked.**

| Check | Result |
| --- | --- |
| `results.tsv` from the raw logs with the branch's reader | Byte for byte. Four single-cell replays of the first scene are pooled in, six trials each |
| The second lane scene, which nobody had recounted, with a reader of my own over its 18 missions | All 1,524 cell medians within 0.005 s. Gains +0.67 / +0.68 s at 60 frames and +0.75 / +0.71 at 30. Reach 720 of 1,096, 683 with the cover in the 90° cell or beyond |
| The ground, with a second reader of my own | None of 3,586 takeovers of the open lanes more than 0.3 m off the checked ground, 0.28 m at most. None of 4,180 with the blocked and squad lanes. Shipped hops in the same lanes: about 230 of 3,142 |
| Part 1 | Tables and both weight files reproduce. A plain count of request lines gives 7,216 and 3,640 moving. My cruder join of the dry run to the request finds 2,194 refused where the report has 2,208 |
| The runners on `master` | The call to the old queue script is out of both. Two heavy cells ran again, 16 trials each: 0.60 / 0.59 s and 0.86 / 0.80 s gained. One fight ran and read cleanly |
| History and files | No private path, host name or roadmap code in nine commits |

**Sized in the review: the guard a build should use.** The report recommends checking 1.3 m past the spot, 0.8 m crouched, and had asked the reach with 1 m and 0.6 m only. In 16 further fights (1,402 requests, 445 refused, 31.7%) the wider guard takes over 272 of 445 against 280. With the cover in the 90° cell or beyond that is 257, **58% of the refused and 18% of all requests**. If the limit is drawn at 90° itself it is 53% and 17%: the cell begins at 67.5°, and no lane was run between 45° and 90°. The script and its counter are in the probe folder.

**My reading.**

- **The verdict holds as far as lanes can carry it.** The saving is a quarter of the three seconds such a man takes to stand at his cover today, for one request in five or six. The method keeps within the charter's line: the stops, the turn rates of the shipped hop, the run at its own speed, `setVectorDir`.
- **It is slower than today with the cover ahead,** by up to 0.6 s in 16 of 79 cells. The limit at 90° is therefore part of the method and not a tuning.
- **What lanes cannot say:** whether the 0.8 s appears in a fight, whether an upright runner is hit more, how often the stop's ground is free on a slope or in a street, and corners, which 38% of these men have on their way and which were run at 6 m only.
- **The check costs about 3 ms in one frame,** once a refused request. That is acceptable once a request and not on a timer.

**The contributor's four questions.**

| Question | Answer | Whose |
| --- | --- | --- |
| Merge the research? | Done, as research | Coordinator |
| Commission a prototype in the mod? | **Not yet. First the prototype in fights, where it lives now: in the probe's mission.** Four of the nine squads, 32 missions, low barriers at 80 m, with lane cells at 60° and 75° beside it. The dry run with the longer guard is done, above. A build in the mod follows only if the 0.8 s shows there, and should be the first user of [funnel records](#a-design-for-funnel-records). *Revised the same day in the [work plan](workplan.md#a-the-body-to-cover-faster): build behind a setting that is off, with the fight run as its benchmark* | Maintainer: one research session |
| Should an upright man run upright and kneel on arrival? | **Yes, within the takeover.** He is already running upright, and the crouch costs him 0.2 s at 2 m and 0.4 s at the cover. No panel of 180 missions an arm for it now: read the hits between request and hold in the fight run above, and judge the look in play | Maintainer |
| Repair the unguarded ground past the spot in the shipped hop, as a fix of its own? | **Not as a fix of its own.** Sized below | Coordinator, with the maintainer |

**The three things found in the shipped mod, sized.**

- **A hop that runs past its spot.** In the fights 112 of 1,847 first hops that ended in a hold stood more than 0.45 m past the spot along the line of the request (6.1%), 42 more than 0.8 m and 19 more than 1 m. Solid things are looked for up to 0.45 m. *Nobody has counted a soldier who ended inside one in a fight.* The lanes' two of 441 had a wall placed 0.6 m past the spot on purpose. The plain repair, a longer check, would refuse about one hop in ten: for the refused movers 10% of spots have something solid within a metre. So count first, with one more note in the fight run above, and solve it once for both hops in the build, by braking a step earlier where that ground is not free.
- **A soldier refused a hop because the man he follows is moving to cover, in a squad whose leader is dead,** loses his `doMove`: 60 of 62. That is 62 of 7,216 requests. It belongs to `claude/leaderless_cover`, which waits, and is one more reason for that branch.
- **Wounded with sound legs:** 313 of 903 refused as wounded, 4% of all requests, 2 m nearer after 3.3 s where a hop takes 1.8 to 1.9 s. One condition in the hop's guard, reading the legs and not the whole body. This is the cheapest of the three and the only one I would build now: a small branch with its test and the fight probe as its measure.

**Kept outside the repository:** the raw logs of the study in the contributor's worktree `.claude/worktrees/agent-aa9a55ef847646ee3` (135 MB), and the review's runs under the main checkout's `tmp/ov/branch_logs/ms_smoke` and `ms_reach13`. The worktree can go once the fight run has started from a copy of what it needs.

## The position comparison: a design, reviewed

`claude/position_comparison` at `83457cb`, handed back 24 December about 17:00 and merged as documentation in `c4932a4`. [The design](../plans/position_comparison.md). Nothing is built or run. It is a proposal, and its questions wait for the maintainer.

**What it proposes.**

- **Plans, not places.** A soldier under fire compares a place, a posture there and what he does there. "Here, exposed, with a shot" becomes one of the plans. Today it is not on the list.
- **One unit:** a second of kneeling in the enemy's view, over ten seconds. A run costs its measured time by stance, bearing and method, weighted 2.3 because running men were hit that much more often. A second of aimed fire buys exposure back.
- **The odds enter in one place,** the price of that fire, which is divided by the odds he perceives. The odds are the larger of two measures: enemies he knows of over himself and the able friends near him, and the close rounds on him against what one rifle sends. They are held between a third and three.
- **Hard permissions stay outside the score.** Triggers, executors and hand-backs stay separate and share only the valuation.
- **Order of work:** a replay of existing fight logs with no change to the mod; then the run priced by time; then the odds; then cover he can fight from. Each behind its own experimental setting.

**It found two errors of mine,** both confirmed in the files and corrected in `b1ccca4`.

- **The fight was six against three.** `arms.sqf` builds a squad of six. I had described it to the maintainer as three against three, and the roadmap and this page said so. The prototype was shown to work at two to one in the squad's favour.
- **The prototype was run against six ambushers,** which this page denied: +0.23 ±0.11 kills of six and 0.02 ±0.01 fewer deaths a soldier, with every squad wiped out in every arm.
- It also corrected "a dice roll for every round": return fire is decided once for a window of close rounds, and asked only of a soldier whom the cover decision kept or sent on.

**Checked.**

- **In code:** the squad of six, the window in `bcombat_fnc_bullet_incoming`, and return fire asked only when `bcombat_fnc_evasive_cover` says so in `bcombat_fnc_bullet_react`. The other rows of its table of what decides what today were not checked.
- **Its table of run lengths, recomputed from its formula:** 1.40, 2.56, 3.14 and 3.33 s to a hiding cover, 1.96 and 2.61 s to a fightable one at the two better odds, and 3.72 s with a worthless shot. The two lower rows of the fightable column equal the hiding ones because a cover is worth the better of hiding and rising there.
- **The sum gives the measured fight.** At one enemy to two friends a run pays only under 1.4 s. The measured run took 2.5 s.
- **The logs its replay needs exist:** the close-contact panels, 973 MB of mission logs, with the worktree that ran them on this host. The moving-start session now works in that worktree, so they are read and never written.

**Where I disagree or add.**

1. **The ten seconds are a second place where the odds enter.** The interval comes from a fight that six men decided against three in ten seconds. Against ten it is not over in ten, and the protected seconds after the tenth are where cover pays. At twenty seconds and a worthless shot the longest run that pays is 7.4 s, not 3.7 s. So "no run longer than 3.7 s pays at any odds" is a property of the interval, not a finding. The replay must vary the interval with the price.
2. **All four weights come from one scene at one range,** and from men who knelt longer once the enemy was dying. The design says so. This is why the replay comes first and may stop the work.
3. **Its own known weakness stands:** with a worthless shot the sum prefers a 2.5 s run, and the fights against ambushers who could not be killed say the opposite. The replay must explain that first.
4. **Its question 1, to merge Answer Close Fire first: not now.** The maintainer deferred that branch on the same day. The replay needs no change to the mod, and stage 1 can be cut from `claude/close_contact` when it starts.
5. **The panels are large:** nine scenes at 128 missions each. A pilot must size them. If [benchmarks at twice the speed](#benchmarks-at-twice-the-speed-a-second-look) are validated, this is where they would pay.

**The replay is commissioned,** on the maintainer's word of 24 December about 17:30: one contributor on `claude/position_replay`, no change to the mod, no Arma runs. It writes its criteria down and commits them before it compares outcomes. It is asked for seven things: what the logs let it join to each run; predicted against actual time; whether slow runs end worse; the four weights estimated again as hazards; the explanation of the fights against ambushers who cannot be killed; the price and the interval, fitted on half the missions and tested on the other; and a verdict against the design's stop rule. Its hand-back will be `docs/research/position_replay.md`.

### The replay: the sum fails its own stop rule

`claude/position_replay` at `fb4ffb7`, handed back 24 December about 18:00, merged as documentation in `3e8b3d2`. [The report](../research/position_replay.md), [its readers](../research/probes/position_replay/README.md). No change to the mod and no new fight: 1,060 logged missions of the close-contact study. Its criteria were committed 40 minutes before its results.

**What it found.**

- **The second half of the stop rule fails.** Against ambushers who cannot be killed, staying saves 0.21 ±0.06 deaths a soldier at 80 m and costs 0.15 ±0.03 at 200 m. Nothing in the sum differs between the two but a run priced a few tenths of a second longer, so it gives both the same advice.
- **The first half cannot be told, and leans toward the design.** Runs priced slow do end worse: +0.18 ±0.06 hits and +0.06 ±0.02 deaths for each predicted second, between arms.
- **The times are right, the weights are not.** A still start's arrival is predicted to 0.3 s. A run weighs 1.7 times a second on one knee and not 2.3, lying in view 1.1, and a place behind a low barrier 0.56 for the whole stay and not 0.23, because he is seen for much of his time there. At 200 m a run weighs 3.0 to 3.5.
- **What the sum lacks: his fire lowers theirs.** Men seen in the open were hit a quarter as often while the ambushers' suppression stood above 0.5 as while it stood under 0.05, all else equal (0.24 [0.21, 0.27] at 80 m). Staying gets the ambushers to 0.57 at 80 m and to 0.15 at 200 m.
- **The simple rule that did best is the one the prototype has:** stay within 100 m and run beyond, 0.021 ±0.009 fewer deaths a soldier than always staying. The sum, with its price and interval chosen on half the missions, chose never to run.

**Checked.** I ran every reader again on the panels: they give the report's tables, among them the 6,879 requests of which 6,666 join, the two figures for the ambushers who cannot be killed, the slope between arms and the table of rules. That checks the report against its readers, not the readers against a second count. **The suppression it uses is the engine's own value** (`getSuppression` of each ambusher), so the effect does not rest on bCombat's suppression of soldiers it runs. It says nothing about a human enemy.

**What follows.**

- **The design is stopped as written.** Its status and next action say so.
- **The maintainer's objection stands sharper than before.** Nothing in these logs speaks for or against the flip with the odds: the one scene with six ambushers has no survivors in any arm. A panel that somebody survives is the first thing a second version needs.
- **A second version would differ in three ways:** fire has two parts, the kill and the suppression; the range limit stays; a place is weighed by what he will see from it. The report lists what the next panel must log. Not commissioned.
- **For the body work:** the moving start under `doMove` takes half a second longer than the design's high guess, which is the study that already runs.

## The closed prototypes, read again with the funnel

`claude/funnel_reread` at `9c97245`, handed back 24 December about 17:05 and merged as documentation in `238eb41`. [The page](../research/closed_prototypes_funnel.md). Reading and recounting, no runs.

**The answer goes against what the maintainer and I expected.**

- **The body did not sink the movement prototypes.** What was chosen mostly arrived: 15 of 19 bounds, 97 of 125 forward cover choices, 17 of 19 long strides.
- **They failed before and after.** The move was rarely there to choose: forward cover stood in 12% of decisions, 19 of 152 judged leader stands qualified for a stride, ten fights of 48 men gave 19 bounds. And one man's move did not bring his squad: followers made about 5 m while the leader made 22.
- **The fire prototypes failed in execution, at the first round.** 766 of 848 rifle bursts at an unseen enemy fired nothing. Covering fire at a remembered place fired 2,188 rounds on the bench and none in 720 runs to cover in whole fights, because the soldier's own cover stood in the line.
- **None of the ten deserves another run because of the moving start.**

**What it recommends.**

- **Run now, for other reasons:** formation renewal while the alarm is up, which no result ever closed, and Look Before Lying Down on open ground, where it kept 424 of 576 men up and gained +0.21 ±0.10 kills against a mark of +0.3 when the whole gap to Arma's handling is +0.31. The second at low priority.
- **Wait for a posture change:** covering fire at a remembered place, once a soldier has a reason to rise or step out to fire. This meets the design above (rising from cover) and the roadmap's open candidate of stepping out from cover that hides him.
- **Seven stay closed.**

**Its limit.** The bound, both covering fires in their bench and the look never logged how often they were offered, and no prototype logged the time from order to first step or whether the man was moving when he chose. So the page cannot say what the start delays cost, only that most moves arrived in spite of them.

**Checked.** The stride records of both raw runs, recounted by outcome and reason: 14 and 6 planned, one of them a defender's; 15 paths found and 5 timeouts; 55 refusals for having just fired, 20 for a target Arma held, 10 in his pause. All as the page has them. Without its filter for attacking leaders I count 160 refusals against its 133. Nothing else was recounted. The history holds no private data.

**What it changes.**

- **The body work stays first, for its own reason:** the run to cover of every soldier, measured in the close-contact fights. It is not a key to the closed prototypes.
- **"One man's move is not the squad's"** points at what follows a leader's move: the formation renewal, not another single mover.
- **A prototype logs every offer and the time to the first metre from now on.** The roadmap says so.

## Formation renewal under the alarm: review and closing

`claude/alarm_renewal` at `366e34b`, base `a8a0b54`, built and measured on the second host and handed over by the maintainer late on 24 December. [Record](../plans/alarm_renewal.md), on master with its [readers](../research/probes/alarm_renewal/README.md) since `b37da0d`. The behaviour is **not merged and closed**, as its contributor recommends. It is the fifth entry of the [closed prototypes](../research/closed_contact_prototypes.md#formation-orders-renewed-while-armas-alarm-is-up).

**What it showed.** In 40 mirrored pairs of 24 against 24 sustained stops moved +0.007 ± 0.008 with every follower ordered and +0.011 ± 0.008 with only standing men, against −0.004 ± 0.008 for the build against itself. Its own log says where it fails: late in a fight the conditions for the order hold in 9 to 12% of the time followers stand free. A standing man who does qualify sets off as often without the order. A walking man it reaches drops to a near halt in 88% of cases against 39%.

**What I checked.** With a reader of my own over each run's table of missions: every panel of sustained stops, ground, attackers and defenders alive for the three arms and the repeated village panel, and the two side leads. All as recorded. The branch's `panel.py` and `funnel.py`, run from master on copies of the logs, print the record's tables. The head sides ran with the setting on. *Not recounted:* the table of refusals and the contact lanes.

**The three questions of the handoff.**

1. **Close it in the roadmap and the closed-prototypes page: yes.** Done.
2. **Take only the record and the readers: yes.** Done. The setting, the test, the changelog line and the inventory entry stay on the branch. Its first commit, `85a7f3a`, only makes the guards name their refusal and is there for whoever builds funnel records.
3. **Does a lead deserve a study of its own?** None now:
   - *Within 8 m of a place that does not move* (28 to 29% of late standing). He is where the formation wants him, and the place stands because the leader does. This is evidence for [rejoining the fight](rejoining_the_fight.md): what is left to such a man is a choice of his own within the leash.
   - *Following a team-mate* (15 to 16% late, about 30% before). Arma pairs men off in COMBAT, and an order to follow the leader would break the pairing. If the maintainer wants the stalled advance pursued, one reading of the logs already made tells what the man he follows is doing. No new run.
   - *Standing men only, in the minute after a won contact.* The lanes' gain lies in the 45 quiet seconds that the [hand-back](#the-combat-hand-back-repaired-review) waits, and the branch is older than the hand-back. Watch that half minute when the hand-back is played. If squads dawdle, a shorter wait is one constant on master, and this setting would be a second mechanism for the same stretch.

**Kept outside the repository:** the twelve runs, about 280 MB, in the contributor's worktree on the second host and copied to the main checkout's `tmp/ov/branch_logs/alarm_renewal/` on dev2. With the copy made, the worktree on the second host is no longer needed.

## Two branches made ready for play, and what a second reader found

On the maintainer's word of 24 December about 16:50 a Sonnet contributor brought `claude/handback_keeps_order` and `claude/combat_handback_playtest` onto master, and about 17:45 an Opus contributor read both as a reviewer who changes nothing.

**The branches.**

| Branch | Tip | What changed beyond the merges | The contributor's runs |
| --- | --- | --- | --- |
| `claude/handback_keeps_order` | `ac4eb8a` | Six lanes of `test_handback_order` moved, with a comment that says why | The test alone 6 of 6; in one mission with `test_attack_codex` 6 of 6; full suite with a Headless Client 100 of 100, no script error |
| `claude/combat_handback_playtest` | `86282c5` | A second copy of the route planner's changelog line removed. `route.sqf`, `hop.sqf` and `test_steady_travel.sqf` are master's, byte for byte | The focused tests 3 of 3; full suite 101 of 101, no script error. Run one documentation merge before the tip |

- **The lanes keep 974 to 2,466 m from the attack tests and 400 to 600 m from the nearest other test.** No place inside the map is 750 m from every test. See [the ground](#the-test-ground-is-nearly-full).
- **My replay beside the attack test, in one mission:** 2 of 3, then with the criterion of the morning written first, 6 of 6, 6 of 6 alone, and 5 of 6. Both failures are the attack test's own precondition, Arma's attack order missing on two lanes after 16 s, on a host that ran the release benchmarks at a load of 23 to 31. By the criterion the lanes are accepted: it asked for 3 failures of 6 beside and at most 1 alone to call them the cause. *In all, 19 of 21 beside and 6 of 6 alone. Repeat on a quiet host before a merge.*
- **The playtest build does not contain `claude/handback_keeps_order`.** Playing both together needs a build of both. Their code does not conflict.

**What the reviewer found.** It read every changed line with its callers and ran nothing.

*`claude/combat_handback_playtest`: not to be played as it is.*

1. **The quiet clock does not see much of the fire that is still landing.** *Confirmed by my own reading of `combat_order.sqf`, `bcombat_fnc_danger` and `bcombat_fnc_react_safe_ambush`.* The 45 s clock restarts when bCombat raises a squad, and in `bcombat_fnc_danger` only for an enemy nearer than 250 m. A SAFE patrol shot at from 400 m is raised once by the ambush reaction, which then leaves early on every later round because the leader reads COMBAT. Nothing stirs the clock again. About 45 s later the squad is SAFE with rounds still coming in, and the next miss raises it again. A suppressed shooter inside 250 m does the same, since no shot is heard. Only a member in a task or a hold at that pass holds it back. The setting, the changelog and a comment in the code all say a near miss keeps the order.
2. **A COMBAT order that Zeus or a script gives after bCombat's own is undone a minute after the fight.** The two orders look alike. The plan admits it; the setting's text and the changelog say it cannot happen.
3. **Smaller, all traced:** an old SAFE record can replace a later AWARE order; a soldier who joins after the raise is never handed back; a leader's borrowed AWARE during a long stride can be recorded as his order; a squad that goes to a Headless Client and back keeps its old clock; one unconscious member blocks the hand-back; two calls in production have no test.

*`claude/handback_keeps_order`: playable as it is.*

1. **The half that guards the end of an overwatch pause fixes a path play cannot reach.** Every end of a fire task clears the flag before the function that reads it. *I checked the order in `bcombat_fnc_task_clear`.* Harmless, but a changelog line claims a fix nobody could see.
2. **A leader's own waypoint route can count as somebody else's order.** A leader under Arma's attack order who reaches cover without a hold would then have his attack broken and walk on along the route. *The code is traced; that the route lies under his attack order is likely and not confirmed.*
3. **The changelog understates who pays and who is still not covered:** every hand-back of an AI squad under an attack order breaks the attack, order or none, and the order is still lost under hold fire, a HOLD, GUARD or SENTRY waypoint, a mission lock, a remote leader, and beyond the detail distance.

**What it means.**

- **The combat hand-back needs its first finding fixed before a playtest.** The repair is small: every processed near miss and every hit stirs the clock. It needs a test with a SAFE patrol under distant fire, and the setting's text corrected for the second finding.
- **`claude/handback_keeps_order` can be played.** Watch for a leader who leaves good cover to drift along the route, and after several hand-backs give the group hold fire and see that everyone obeys.
- **A second reader before a playtest paid for itself.** Both branches had passed the suite and my own review.
- **The repair is commissioned,** on the maintainer's word of 24 December about 17:50: one Opus contributor on `claude/combat_handback_playtest`. The main fault in a commit of its own, with cases that fail on `86282c5`; the eight smaller points each repaired, written down as a limit or refuted; the texts made to say what the code does; and the benchmark once more, so that the gain after a contact that has ended is seen to stand.

### The combat hand-back, repaired: review

The Opus contributor handed back on 24 December about 19:50: `claude/combat_handback_playtest` from `86282c5` to `9bbffae`, three commits (the main fault with its tests, the smaller gaps with theirs, the texts and the record), pushed. The record is the section "Repair of 24 December" of `docs/plans/combat_handback.md` on the branch.

**The repair.** While a squad carries bCombat's COMBAT order and Arma's own alarm is down, the maintenance pass now also reads two times every soldier already keeps: his last near miss from an enemy and his last hit. They hold at any range and whether or not the shot was heard, so nothing was added to what each round costs. A round that kills needed a line of its own, because the man is dead when his `Hit` event arrives.

**The fault was narrower than the reviewer and I had written.** Arma raises an alarm of its own at a near miss: in 81 of 81 probe squads it was up at the first one, from created rounds and from a real suppressed machine gun at 200 to 390 m, and it lapsed 15 s after the last round where the leader had not learned the shooter. So a squad under steady fire was never relaxed. The hole was a shooter who pauses for longer than that alarm and the settle together, 30 to 45 s. With rounds 35 s apart the old build gave the order back before the third round; the repair holds it until 46 s after the last.

**The eight smaller points:** five repaired with a test each (an AWARE record that never expired, a soldier who joins between two raises, AWARE borrowed by a long stride, a squad that goes to a Headless Client and back, an unconscious member with a hold), one repaired though never seen (the settle now counts passes, not seconds), one covered by tests (the two untested calls), and one written down as a limit: a COMBAT order from Zeus or a script on top of bCombat's own cannot be told from it and goes back with it. The setting, the changelog and the readme now say so and name the way round, a waypoint that sets COMBAT.

**Read and checked by the coordinator.**

- **The code,** line by line with its callers: the pass visits each leader once a round of the maintenance loop, so counting passes is sound; a near miss is stamped only for an enemy's round on an AI soldier within the detail distance; a member on another machine keeps his times there and does not count, which the record states as a limit.
- **One engine fact the new line for a killing round rests on, probed on 2.22:** `side grpNull` is `UNKNOWN`, `west getFriend` it is 0 and raises no error. A dead man hit by an empty vehicle or by nothing stirs his squad, a squadmate's round does not, and his group is still his 8 s after death.
- **Merged with today's master in a disposable checkout** (one conflict, in the research index): `hemtt check`, build and self-test pass; **the full suite with a Headless Client passes 102 of 102 in 213 s** with no script errors; the three hand-back tests pass 4 of 4 repeats. The contributor's own run on the branch was 102 of 102.
- **The benchmark recounted** from the two saved runs with the analyzer and a reader of my own: every figure of its table comes back. After a contact that has ended the pace is unchanged (481.3 to 477.4 m in 150 s, the same build twice 480.7 to 477.6) and the order goes back after 47 to 48 s as before. In the arm left out of bCombat, where the builds cannot differ, three measures moved the same way in 4 of 4 repeats: that is this benchmark's noise.
- **The benchmark does not exercise the fault,** and says so: its contact ends for good. What the repair does under fire that goes on rests on the new tests, one of them with real rounds every 17 s, and on a probe table of nine identical squads a cell.
- **The new test's ground** overlaps only `test_combat_order`, which runs in another mission.

**Was the fault large enough to repair? Asked by the maintainer the same evening. Its headline, no.**

- The repair changes what a squad does in one case only: it already carries bCombat's COMBAT order from something close, and then rounds keep passing 30 to 45 s apart from far off or from a suppressed weapon. Closer together, Arma's own alarm held the squad before. Further apart, the order goes back with the repair as well. In that band the squad now keeps the order about 15 s longer.
- What the old build did there is what plain Arma does, and what master does today for any squad that had no close contact first: 15 s of alarm after each round, then walking on. The man shot at goes down or to cover either way. If soldiers who walk on under a distant marksman are a problem, it is the one of the [study of distant fire](#fire-from-far-away-and-from-a-silenced-weapon), which this repair does not touch.
- **The coordinator overrated it.** The reviewer read code and ran nothing; I confirmed the reading and called the branch unfit to play. Neither of us asked what Arma does by itself. The contributor's first probe answered that in minutes, and a probe of that kind before the commission would have left this for the merge instead of holding the playtest.
- **What the repair is worth keeping for** are four of the smaller points. Three could make bCombat give a squad a behaviour the mission did not order: a mission's COMBAT lowered to AWARE because the leader was in a long stride at the raise, an old SAFE record replacing a later AWARE order, and joiners losing theirs. One switched the feature off without a sign: a member who lies unconscious with a hold kept the squad in COMBAT for as long as he lay. And the setting's text promised what the code did not do.
- **Its cost, now paid:** about 40 lines more in the mod, one loop over the squad every 3 s in that one state and nothing per round, and a test with real rounds that adds 55 s to one mission of the suite. Taking it out again would cost more than leaving it.

**Merged on 24 December in `aa1a1ba`.** The maintainer reads the hand-back as a repair of bCombat's own lasting order, tangential enough to need no dedicated playtest, and asked for the merge if the coordinator agreed. The coordinator agreed: the gain lasts for the rest of a mission, the cost is confined to a second ambush soon after and is what Arma's own squad pays, and a setting turns it off. It went in as one commit without the branch's history, because one commit it inherited from the route planner's branch carries a contributor's absolute paths. Its changelog entry stood under `Unreleased`, which master had released as v1.29.1 in the meantime, so it now stands under a new `Unreleased` heading. The same will hold for `claude/handback_keeps_order`. The plan's comparison with "plain Arma" got its [correction](../plans/combat_handback.md#results-and-handoff) with the merge. On the merged commit, before it was pushed: `hemtt check`, build and self-test pass, and the full suite with a Headless Client passes 102 of 102 in 239 s with no script errors.

**Two findings beyond the task.**

- **`bcombat_fnc_react_safe_ambush` probably never runs in play.** It needs a leader who does not read COMBAT, and a live near miss raises Arma's alarm first: none of 27 probe squads got bCombat's order from near misses. Not changed. It deserves a look of its own.
- **The alarm study said near misses seldom raise Arma's alarm (2 of 9).** The contributor corrected it on the branch with a dated note. It also bears on the [study of distant fire](#fire-from-far-away-and-from-a-silenced-weapon), which read from the code that the rest of an AWARE squad walks on under near misses: by bCombat's order it does, by Arma's alarm it is in COMBAT until 15 s after the last round. That study's first probe should read both.

**To watch in play, now on master:** put a marksman or machine gun 300 to 400 m from a squad on a Move waypoint, pausing 20 to 40 s between bursts, and a suppressed rifle at 150 m: the squad should keep COMBAT until about 45 s after the last close round. After a fight that is over it should walk on after about a minute, as before.

## The record, audited

A Sonnet contributor checked the roadmap's work programme, this page, the research index, the known traps and three sections of the evening round against their sources: about 460 links, all sound, and about 230 figures and states.

- **25 statements corrected** and merged in `61a6086` after I checked each against its source: 12 stale, 4 branch states, 4 dropped conditions, 3 figures, 2 contradictions.
- **The three that mattered:** the roadmap still called Answer Close Fire first in the list of playtests; it said reactive cover takes 40% of a leader's time, which holds with damage off and is 9% with damage on; and it gave "5% of hops are 7 m or longer" where the source has 239 of 1,558 hops and 5% of requests.
- **Five it left to me,** settled in `139b7cc`. The largest: the roadmap put v1.25's shorter holds mostly down to followers who resume their order, where the successor's count gives the 25 m limit about 2.5 s and the resumed order about 1.8 s, by arithmetic and not by experiment.
- **Not covered:** every figure of the research index against its full report, three of the known traps, and most of the evening round.

**A second pass, the same evening** (`claude/record_audit_2`, merged in `786975d`): the status lines of plans and reports and the rest of the evening round, 31 lines in 24 pages, each checked against its source. Of the cases it left to me, three are settled in `f267921`: the 80 m gap in the evening round now carries the later study's 1.02 ±0.07 kills and 0.27 ±0.02 of a life beside the evening's figures, "the whole gap" is marked as that panel's, and the `PATH` lock is 3 of 3 as the study's table has it, not 9 of 9. Two stand: "about 2,200 covering rounds" covers both counts, and the trap "a tenth over a minute" rests on 13 of 90 squads beyond 32 s with times around 62 s, which the study states though its table has no such column.

## The test ground is nearly full

A Sonnet contributor built a ground map on `claude/ground_map` at `ac6e2d8`: for each test its ground, its nearest neighbour and the breaches of both rules, a search for free places, and a check to run before committing a test. **Merged on 24 December in `4277853`, on the maintainer's word, after the two suites below.**

**What it shows on the saved suite log of master.**

- **Room left for a 60 m circle:** 2.7% of the map under the 250 m rule, 1.5% when 750 m from the listed tests is kept too, and none for a new test that itself needs Arma's attack order. The best spot for one is 216 m short.
- **Breaches of the 750 m rule that are certain:** 114 pairs. Four of them share a cell and a planned mission: `bullet_sensor` with `steady_travel`, `chase_orders` with `initiative`, and `hc_cover_launch` with `hc_long_strides` and with `hc_steady_travel`.
- **The 250 m rule cannot be proved either way** on cells of 250 m: 435 pairs cannot be ruled out.
- **Eleven tests are on its list for 750 m,** each with a sentence saying why. It named fifteen more it was unsure of.

**Checked.** Its 14 unit tests pass. The report runs on the saved log and gives the figures above. I read the change to the mission: with the default grid it writes the same line as before.

**What follows, and is not decided.** The rule of place cannot be kept on this map. What spoils a test is a fight earlier in the same mission, so the rule that can be kept is one of missions: the written shard plan could keep two tests apart whose grounds are too near, and the tool already knows which pairs share a mission. The other way is to release the engine's memory at cleanup, which the [study of used ground](../research/used_ground.md) says a death known to a living soldier does. Neither is built.

**The two suites it owed, run by the coordinator on 24 December after the release** (`ac6e2d8`, with a Headless Client, logs in `tmp/ov/branch_logs/`):

- **Default grid: 99 of 99,** no script error. 92 ground lines in the old form, none with a cell size.
- **Cells of 25 m: 98 of 99,** no script error. 109 ground lines for the same 92 tests, each naming its cell size, the longest 653 characters, three tests spread over more than one line. The tool reads them.
- **The one failure is `test_peek_arrival` at "step8 fire handoff",** a check on record as failing by turns on v1.29 and before this branch. Alone it passed 6 of 6 with the finer cells and 6 of 6 without. I count the branch's condition as met and say so to the maintainer.
- **Merged without conflict.** On the result the static checks, the self-test and the tool's 14 unit tests pass. Master differs from what the suites ran on, under `addons/` and `tools/`, in the version files and the settings test's three asserts.

**What the finer map shows,** and the coarse one could not:

- **The 250 m rule is certainly broken by 227 pairs of tests,** and may be by 62 more. Three of the pairs share a cell and a planned mission. On cells of 250 m none could be proved.
- **The 750 m rule is certainly broken by 174 pairs.**
- **There is more room than the coarse map allowed:** 11.9% of the ground is 250 m from every test, 6.2% when 750 m from the listed tests is kept too, and one place exists for a new test that needs Arma's attack order, with 4 m to spare.
- **So the rule of place has not been kept for a long time, and the suite passes.** That speaks for the plan below: keep tests apart by mission, and use the map as a report.

**A confirming suite on merged master** (`57a23cd`, with a Headless Client, at the harness's automatic width): 98 of 99, no script error, in 214 s, where the release suite at four missions wide had taken 25 minutes under another session's admission hold.

- **The one failure is `test_c3_hop_guards` at its own precondition,** "squad leader should assign ATTACK". Alone it passed 6 of 6.
- **The suite's report now says why, with the merged map:** the test ran eighth in its mission, on ground that `test_cover_convention` and `test_hearing_evidence` had used before it, with the host 75 to 90% busy and 38 harness servers live.
- **This is a pair the plan below names** among the eleven that break the 750 m rule in today's written plan, and the failure it counted once in 21 runs. The load is not the cause: over all run histories this kind of failure is no more frequent on a loaded host ([below](#the-host-runs-at-a-fifth-what-binds-and-the-queue-to-be-formalised)).

**A plan for keeping tests apart** (`claude/test_ground_plan`, merged as a proposal in `9101af5`): [the plan](../plans/test_ground.md). It recommends a rule of missions in the shard planner: a test on the 750 m list never runs after a test whose ground may lie within 750 m. Then a probe of a cleanup that releases Arma's memory, adopted only if it passes. The ground map stays a report, not a gate.

- **The twelve missions can keep the rule:** 47 pairs to separate, none left, the longest mission 156 s as today.
- **Today's plan breaks the rule in 11 pairs, not 4,** and in all of them the listed test runs second.
- **It expects a small effect.** Of 12 failed tests in 21 full runs only two show the refused attack order that marks spoiled ground. Its own criterion for a claim is 60 full runs a plan, about six hours.
- **Not checked by me:** its figures come from scripts outside the repository. The rule itself will be checked by the planner's own test when it is built.
- **Order:** after the ground map's two suites and its merge, which brings the tool.
- **Deferred by the maintainer on 24 December:** the rule is to be built at some point, not now. Until then a failure of `test_c3_hop_guards` or `test_attack_codex` at its own precondition, in a full suite, is read as this known cause and repeated alone before anything else is concluded.

## A design for funnel records

`claude/funnel_logging` at `4ad793b`, merged as documentation in `6b5f71c`. [The design](../plans/funnel_logging.md). Nothing is built.

- **One action record beside the owner log.** The code that owns a step writes it, an id ties the steps of one action together, and every id closes once.
- **Offers are counted, not listed:** one line a squad every ten seconds. A line for each option only while tracing.
- **The first half metre is measured by one handler** that watches only soldiers with an open move, and exists only while recording.
- **A shipped game records nothing.** The cost is one comparison at each place that could write.
- **Stage 1 is the run to cover, end to end:** about 200 lines in the mod, a new observer version, one shared reader.

**Faults it found in today's records,** read in code and not yet checked by me: the benchmark's `covMov` counts log lines and not runs; an arrival whose hold a newer order refuses gets no ending; a dead soldier's last entries are dropped; the owner log is wiped when a soldier changes machine. *The first matters for reading any cover funnel: both builds of a comparison are counted alike, so differences stand, and the absolute numbers do not mean runs.*

**Its questions,** and what I would answer: the records ship switched off, so that a comparison tests the build players get; only the fight benchmark and the arms probe switch them on; and stage 1 comes before a prototype of the moving start, so that the prototype is measured with it. The first was the maintainer's, since it puts code into the mod. **He agreed on 24 December about 17:50:** the records may ship, switched off. Stage 1 is not commissioned yet.

## Fire from far away and from a silenced weapon

`claude/distant_fire_audit`, merged as research in `65da393`. [The study](../research/distant_and_silenced_fire.md), by reading alone, asked after the [fault in the combat hand-back](#two-branches-made-ready-for-play-and-what-a-second-reader-found) whether master has the same blind spot.

- **The soldier who is shot at reacts at any range, silenced or not.** His squad mostly does not.
- **An AWARE squad is seldom raised to COMBAT by near misses.** Beyond 250 m the code refuses. Within, a second gate scaled by skill stops most: at skill 0.5 in the open a round must pass within 0.3 m from the front, and at 0.7 none passes.
- **A SAFE squad reacts less to the louder shot.** A shot heard from 250 to about 450 m turns it AWARE, and the near miss that follows finds no SAFE squad to startle. A silenced shot, or one from 600 m, raises COMBAT.
- **A silencer forbids return fire to a near miss and support fire even when the shooter stands in plain view.** A rule of 2014.
- **Nobody turns toward a shooter he has not placed,** and a covered man's hold ends after 4 to 6 quiet seconds, so a slow sniper finds him leaving cover.
- **Checked:** its table of how close a round must pass, recomputed from the penalty formula and the shipped defaults, agrees to a tenth of a metre. The 250 m gate I had read for the hand-back review. The rest is its reading.
- **What it cannot say** is how often a player sees any of it: Arma has reactions of its own. It lists the probes, first a patrol under a live rifle at 300, 400 and 600 m with and without bCombat.
- **For the hand-back repair:** raising squads at any distance should wait for it, since a COMBAT order on master is never given back.

## The evening's commissions

- **The replay for the position comparison** runs on `claude/position_replay`. See [above](#the-position-comparison-a-design-reviewed).
- **A second host is free,** without this one's queue. The maintainer has a prompt for one session there: formation renewal while Arma's alarm is up, on `claude/alarm_renewal`, behind an experimental setting, with a second arm that leaves a walking man alone, criteria committed before the first panel, ten pairs of 24 against 24 a scene at both frame rates beside same-build controls, and its own funnel.
- **Not chosen for that host, and why:** a panel of uneven fights (three against 3, 6 and 10) should wait for the replay, which is to say what such a panel must log.

## The check before 1.29.1, and the release

**Released on 24 December about 18:00 on the maintainer's word,** who chose to stop the check's last comparison and release. [The release record](../plans/release_1_29_1.md) has what ships, the known issues, the package and the open checks. What the check had found by then, on `750c760`, with master since gaining documentation only (logs in `tmp/ov/release_logs/`):

- **Full suite with a Headless Client:** 99 of 99, no script error, `test_hc_locality` passed.
- **24 against 24, v1.29 against master,** ten matched pairs each on broken ground and in the village (`ab1-3f5c0f7d8f4d`): none of 90 measures has an interval that excludes zero.
- **The same build against itself** (`ab1-d4a8516c26a9`): three of the same 90 exclude zero by chance. So master's fights lie inside the same-build spread.
- **The changelog's Unreleased section is complete:** every behaviour-changing merge since v1.29 has its entry, and the readme and the settings text agree.
- **Stopped:** every other benchmark against v1.29, two repeats. It had started 23 of 496 missions in 43 minutes: with one fresh mission a scene the whole panel needs several hours. *A release check needs a shorter panel than "everything".*
- **On the release commit `ab86d28`:** the static checks and the self-test pass, and the full suite with a Headless Client passed 99 of 99 with no script error.
- **A second reader went through the shipped code while the suite ran,** and the release waited for the one point that could have held it. He suspected that machine gunners in an overwatch pause no longer fire, since the pause switches `TARGET` off and the order is now `doTarget`. A probe in plain Arma cleared it: 10 of 10 fired under either order, with as many rounds over 20 s (64 and 64 at 120 m). The first round is later when his leader walks on, 2.0 s against 0.4 s. [The lanes are in the fire-order probe](../research/probes/fire_order_release/README.md), the figures in [its plan](../plans/fire_order_release.md#dotarget-fires-as-soon-and-as-often).
- **One changelog sentence was corrected for it** (`2e4290e`): far from players a hit still suppresses a soldier and can start return fire. The package was built again at that commit, and its PBO is the same file the suite ran on.
- **The review's other points are in the release record** as known issues and open checks: a route helper that could outlive a dropped Headless Client, the repeated `moveTo` in a player's squad, a lock on `ANIM` alone during a cover walk. None was confirmed in Arma.
- **The suite took 25 minutes for 12 missions** because another session's experiment held the harness's admission. See [the next section](#the-host-runs-at-a-fifth-what-binds-and-the-queue-to-be-formalised).

## The host runs at a fifth: what binds, and the queue to be formalised

The maintainer observed on 24 December that the allocation is very conservative: high peaks and a low average. Measured at 18:08 on dev2 (32 CPUs, 62 GiB) with three sessions running Arma: 22% of the CPU busy over 20 s, load average 9 to 11, 1 to 2% CPU pressure, 39 GiB available, nine test containers using 2.7 cores and 7.6 GiB between them. A two-hour series of the same figures is in the coordinator's scratch (`util_1810.txt`), not in the repository.

**What bound, in the order it was met that evening:**

- **The queue wrapper's classes.** `tmp/overnight/arma_run.sh` is an untracked script with counts set by hand (6 small, 2 big, 2 heavy). One session's runs filled the small class and six more of its runs waited ahead of everyone else, while the big class stood empty. Committed pages tell contributors to use this script, which is not in the repository.
- **Memory reserved on paper.** The harness counts every server still marked as booting as 1.35 GiB not yet in use. An experiment held 21 to 24 such tickets for its whole run, so 28 to 32 GiB were reserved while 39 GiB were free, and other runs were admitted one server at a time. Containers held 0.85 GiB each on average.
- **The boot peak.** A new server is admitted only when the last half second was under 70% busy. A boot is a burst and a mission then needs well under a core.
- **Each run's own width.** The release suite ran four missions at a time.

**What is real about the limit, corrected the same evening.** I had written that the attack test fails only at host load 23 to 31, and that the servers' frame rate is the guard that matters. Both were wrong, and the contributor's count from the run histories shows it. Recounted by me over 21,722 test records from 143 checkouts:

- **`test_attack_codex` fails less on a loaded host, not more:** 55 of 251 at a load under 10, 25 of 171 from 10 to 25, 5 of 120 above 25. Its failures follow earlier fights on its ground.
- **Servers keep their frame rate.** Of 10,436 tests without a client at the 30 frames cap, one ran under 27, on a host 8% busy while the disk stalled. None of 385 at 80% busy or more.
- **What does rise is failures under CPU pressure:** 0.9% of tests in full suites under 2% pressure, 0.6% and 0.7% up to 20%, and 2.3% from 20 to 50%. So pressure is the guard, and a few tests carry the effect.

**Decided with the maintainer, 24 December:** the queue has become infrastructure and is to be formalised in the repository as part of the harness toolkit: scripts, instructions in `tools/AGENTS.md`, and possibly a skill kept in the repository. The tuning is to be host agnostic, measured from the machine and adjusted by the tool, not set by hand for dev2. Whether it joins the pool that test runs use is to be examined, with different binaries and mods per item as the likely obstacle. It is built on a branch. The running sessions stay on the temporary queue until it drains, and the switch-over is a merge decision. Commissioned as `claude/run_queue`.

### The queue, built: review

`claude/run_queue` at `4f65bc5` on master `992cbd1`, handed back 24 December about 19:05 by an Opus contributor. [The record](../plans/run_queue.md) is on the branch. **Merged on 24 December in `8c218f9` on the maintainer's word.** The temporary script on this host is not yet replaced.

**What it builds.**

- **One scheduler.** `tools/harness_scheduler.py` keeps its ticket files, whose format does not change, and gains a line in front of them. Sessions take turns: the next place goes to the session that holds the fewest server processes, and nobody passes the first in line, so a large request cannot be starved.
- **Room by measurement.** Memory free less what booting servers will still take, CPUs in use over ten seconds under 70%, CPU pressure under 15%. What a server costs (memory, CPUs at boot and in its kind of run, seconds to boot) is learned from the servers the host itself ran. No class and no number set by hand.
- **A ticket marked as booting stops reserving memory** after three times the slowest recent boot.
- **A command** (`tools/arma_queue.py`): `status` (who holds, who waits and why), `usage` (how much of the machine was used), `limits` (a human's override), and `run` for programs that start servers themselves, with `--servers N`, `--alone` and `--quiet`.
- **`-j auto` widens as room appears** for the suite and for comparisons.
- **A skill** (`.agents/skills/arma-queue`), instructions, and fourteen probe runners that no longer name the temporary script.
- **The pool stays outside.** A warm server fits one build, and the day's 1,285 runs came from 110 checkouts. A boot takes 8 to 16 s of a median run of 295 s.

**Checked by the coordinator.**

- **The code read:** the gate, the line, the room and the tickets. Admission and every change of the files happen under the one gate lock, a dead waiter's file is cleared, and a waiter that stops looking for 30 s is passed over.
- **Tier 1 and 2 pass,** with its 39 tests, among them the scheduler of v1.29.1 run against the same files.
- **Full suite with a Headless Client on the tip:** 99 of 99, no script error, 196 s.
- **Its three figures recounted** from the run histories, above. They hold.
- **`status` and `usage` on the live host** read the running sessions of older checkouts correctly and change nothing.
- **Nothing private** in the committed text.

**Where it corrected me.** The limit I had named was wrong, as above. And it says plainly what I had implied otherwise: on this host its rule is no faster than the old one (480 against 495 s for the same simulated work). The gain comes from dropping the lanes and the reservations on paper, and how large it is will only show in a day's log.

**Open, by its own account.**

- **`--alone` and `--quiet` ran only in unit tests,** not with real servers.
- **No real small host.** On simulated hosts of 4 to 8 CPUs the new rule is 14 to 78% slower than the old, because the old one filled the CPUs to where tests fail twice as often.
- **One combination can block:** an old program that keeps servers while it asks for more, and a new run waiting to be alone. The status shows both, and ending the waiting run frees it.
- **Old checkouts** ignore quiet mode and limits set by hand, and can pass the first in line for up to a minute.
- **Disk stalls** are not guarded against.

**A mistake it reported itself.** It ran one comparison from another contributor's worktree, because its own clone failed on a folder that already existed. It changed no tracked file there and left one run and a build cache in ignored folders. The other contributor is told.

**The switch-over, as the record has it and rehearsed with a copy of the script:** merge (the old script and the queue end at the same gate, so nothing has to drain); tell the sessions to start runs without the script; when no `solo` run waits or runs, move a shim over the script; remove the folder when its last waiter is gone.

**Switched over on 24 December at 19:35, in place.** The maintainer asked whether the queue had to drain first. It did not. Checked just before: the live script was byte for byte the copy `arma_run_v4.sh` beside it, no `solo` run waited or ran (the last ended on 23 December), the lanes held no waiter, and two `heavy` runs of the hand-back repair were going. The shim of the [record](../plans/run_queue.md#switch-over) was written to a new file and moved over `tmp/overnight/arma_run.sh`. Afterwards: the two runs went on; a call with `small` and one with `big` from the main checkout returned 0 and 1; `heavy` from a checkout older than the queue waited for its turn and returned 7; `small` from a plain folder held two processes and returned 0; a call as an old waiter makes it (`_slot`) reached the kept copy and wrote to the old log; and the repair's next run, started through the script as before, appeared in `arma_queue.py status` under its own session. **The lanes no longer limit anyone**: the four words are kept only so that running sessions need not be told anything. **To go back:** `cp tmp/overnight/arma_run_v4.sh tmp/overnight/arma_run.sh.old && mv tmp/overnight/arma_run.sh.old tmp/overnight/arma_run.sh`. **Left to do:** remove `tmp/overnight/` once the two runs have ended and no session calls the shim (the moving-start session and the repair still do), and read `python3 tools/arma_queue.py usage --hours 24` a day later for what the host now carries.

**The two-hour log of the evening says nothing about the gain yet.** From 18:12 to 20:06, a minute a sample: the CPUs 23% busy on average (median 14%, over half busy in 13% of the minutes, at most 84%), never less than 18 GiB of memory available. In the 83 minutes before the switch 28%, in the 32 after it 11%, but that is demand falling as the evening's sessions finished, not the queue. What the queue changed is seen in single runs: the full suite at automatic width took 189 to 214 s three times that evening, where four missions at a time under the lanes had taken 25 minutes. How much more the host carries when several sessions want it at once is still to be read from a day's usage.

## Benchmarks at twice the speed: a second look

The maintainer asked on 24 December for a reassessment of the [recommendation against acceleration](../research/time_acceleration.md#integration-recommendation), after an independent Codex session measured a correction for CBA's timers on `750c760`. Its evidence is uncommitted, in that session's worktree on the host under `tmp/clock_2x_750c760` (73 missions, a per-mission table, the temporary correction and a reader). Nothing is built.

- **Recounted by the coordinator** from the per-mission table with a reader of his own: every headline figure comes back. A turn's first animation request 0.343 s corrected at 2× against 0.349 s at 1× and 0.688 s uncorrected. A two-second CBA delay 2.026 s against 4.021 s. The fight at 200 m, eight missions a speed: no measure differs beyond its error, and a worker takes 37.2 s against 60.7 s. The raw logs show the correction loaded in all eight fast missions and 46.9 mission seconds in 23.9 real ones.
- **What that evidence cannot carry.** Eight missions a side could only have shown a difference of 7% in the first shot, 16% in rounds and 20% in survivors. One scene, one build, no comparison of builds.
- **Corrected 2× at a cap of 60 behaves as 1× at 30 did**, in what was measured: 31 frames a mission second, a turn in 11 or 12 frames against 23, a peak turn of 9.8° a frame against 10.3° at 1× and 30. So what is known to differ between 30 and 60 frames differs here: route answers among houses went unanswered 10 times in 120 at 30 frames and once at 60.
- **The correction as written would spoil a comparison of builds.** It takes twelve functions from the checkout that runs the harness and overrides them in the mission, so both builds of an A/B would run the head's version of them. A correction has to be made from each build's own functions, at run time.
- **Load.** A mission frame gains at most 100 ms, so at 2× every real frame over 50 ms loses time. Two of six fast missions lost a step in the batch that overlapped with others. A 24 against 24 fight has not been tried.
- **The idle Headless Client** restores 62 frames a mission second at 2×, costs a second process of about 1 GiB, and ran 23 s behind the server. With it a mission saves 32% of its time, not 39%, and the frames a mission costs the host are those of 1×: it shortens the wait for a result and saves the host nothing.
- **Recommended to the maintainer:** build the opt-in mode with the two parameters he named, keep 1× the default and the only ground for a merge or a release, and settle by one experiment which benchmarks may use which mode. The reply of 24 December has the design and the experiment.

### The mode, built and measured: review

A Codex contributor delivered `codex/accelerated_benchmarks` at `3193868` on 24 December: 23 commits from master `ee20d0a`, about 2,300 lines in 29 files of `tools/` and `docs/`, nothing under `addons/`. Its [plan](../plans/accelerated_benchmarks.md) and its [report](../research/benchmark_acceleration.md) came with it. **Merged on 24 December in `7ab9e17` on the maintainer's word**, as combined below.

**What it is.** `run_tests.py ab --time-scale 2 --server-fps 60` runs a comparison at twice the speed with 30 frames a mission second, and `--server-fps 120` adds an idle Headless Client for 60. Nothing else accelerates: the suite refuses the option. The mission copy of such a run loads a clock that reads each build's own loaded functions, divides its CBA delays, periods and timeouts by two, doubles its steering deltas, and stops the mission at any clock or CBA call it does not know. Every scene records its speed, frames a mission second and step lengths. A mission that misses its speed by 3%, its cadence by 10%, or has one step at the 100 ms ceiling is excluded with its partner, in the runner and in both readers, while its raw rows stay. Such runs are named `fast1-`, carry a warning on their first line, and no reader takes a noise estimate from them or pools them with other clocks. This answers the fault found in the second look above: the correction is now made from each build's own code.

**Its experiment, and what it clears.** Five modes run side by side in blocks on dev2 under shared load, 330 missions, with the rules fixed in a commit before the first panel.

| Scene | Result | May use |
| --- | --- | --- |
| Dense route answers | Unanswered walks of 120 at normal speed and 30 frames, normal and 60, 2× and 60, 2× and 120 with client: 11, 1, 10, 1, the same in a second copy | 2× only with the client |
| `bench_steady_travel/travel_ambush`, Keep Moving Under Fire against its parent | Arrivals +21.4 points at normal speed, +25.75 at 2× and 60 in 8 of 8 valid pairs. Two of ten pairs lost to one step at the ceiling each, which is exactly the limit, and the difference from normal was +5.1 inside ±5.7 | 2× and 60, to find the direction of an effect this large |
| Broken ground 24 against 24, v1.25 against master | Normal speed: sustained stops +0.094 in 10 of 10 pairs. At 2×, 27 of 40 missions lost steps without the client and 39 of 40 with it | Normal speed only |
| Everything else | Not measured | Normal speed only |

A mission of the ambush took 57.5 s against 96.3 s and three quarters of the CPU time. With the client a mission costs two processes and more CPU time than at normal speed, for a third less waiting.

**Recounted three ways.** A reader of the coordinator's own over the tracked table of 330 missions returns every figure of the report's three tables and both decision rules. The contributor's extraction, run with the combined revision's readers on copies of the 21 raw bundles, gives the tracked table byte for byte. Counted straight from the raw logs: the route lines (11, 1, 1, 10, 1 unanswered, twice each) and the steps at the ceiling (2 in the ambush at 2× and 60; 135 in 27 missions and 369 in 38 for the fight). The contributor's worktree and its raw bundles were read and copied, not changed.

**What the coordinator adds to its reading.**
- The fight failed under the load of its own experiment: sixteen server processes of one block beside other sessions. Whether a fight alone on the machine keeps 2× is not known, and the report says so.
- The ambush passed at two of its limits at once. It clears a screen for an effect of twenty points, not a measurement.
- At normal speed not one of 82 missions had a step at the ceiling, the 24 against 24 fights included. That agrees with the [correction on what limits the host](#the-host-runs-at-a-fifth-what-binds-and-the-queue-to-be-formalised).
- The clock record also works at normal speed (`--server-fps 60` without `--time-scale`). That gives any timing-sensitive comparison a measured cadence and drops missions that lost a step, which the body work can use. Nobody has used it that way yet.
- The second look's recommendation is met, and its boundaries are now the table above. The [earlier study](../research/time_acceleration.md#integration-recommendation) stays as the record of why.

**It no longer merges as delivered.** The branch extends the scheduler that the [run queue](#the-queue-built-review) replaced a few hours before the hand-back: five conflicts in the scheduler, one in its tests, small ones in the runner. The coordinator combined the two on `claude/accelerated_benchmarks_combined` (merge `4de8845`, tip `8c6d219`, pushed):

- The queue's files are master's. The delivery's own rule is left out: one process a logical CPU on the whole machine while a fast worker lives, through a ticket that older checkouts read as held places, and its six tests.
- A run at 2× takes the queue's quiet mode: while it is up, every session starts servers only below 40% of the CPUs and 5% pressure. It never plans more processes than logical CPUs, and what its missions take is learned under a kind of their own.
- Weaker than the delivery in two respects: a checkout from before the queue is not held back, and on a machine busy with something else the first server starts anyway. The clock check protects the result in both cases.
- The research collector and the extraction no longer name the old interface. **No panel was collected under the queue**, so the experiment's figures describe the host under the rule of the time.

**Checked on the combined revision `4de8845` on dev2**, beside eight to twenty server processes of other sessions: `hemtt check`, build and self-test pass; 63 analyzer, 12 teamfight (one skipped for want of Node) and 14 ground-map tests pass; the live rewrite passes on five builds in 58 s; a default `ab` of master against itself from a clean master checkout and from the combined one has the same mission, configuration, plan, addon and unpacked worker bytes; at 2× and 120 the client connects and the pair is kept, with a turn in 23 frames as at normal speed and 60; at 2× and a cap of 15 both missions are excluded and the raw rows kept; a run at 2× shows the quiet mark and the 40% and 5% limits in the queue's status; **the full suite with a Headless Client passes 99 of 99 in 189 s** with no script errors. The tip adds unit assertions and the record, after which the self-test passes again.

**On merged master `7ab9e17`:** `hemtt check`, build, self-test and the readers' tests pass, and the full suite with a Headless Client passes 99 of 99 in 204 s with no script errors.

**Recommended to the maintainer, who agreed: merge the combined branch.** It is tooling that is off unless asked for, the default path is shown unchanged on today's master, the mode refuses where it cannot vouch for a clock, and the rule that only normal speed supports a merge or a release is written into `tools/AGENTS.md` with it. What the maintainer takes on with it: about 2,100 lines of tooling; a rewrite that must be taught every new timer the mod gains, or fast runs of that build stop with its name; and a fast run that slows every other session while it is up. Before a third scene is cleared for 2×, a panel should be collected under the queue. The contributor's worktree and raw bundles can go once the merge is decided.

## Hosts and paths in what is published

**The maintainer's decision of 24 December 2026, in two parts.** Branches on origin that carry such lines are deleted now. **The cleanup of commit history is deferred until before the mod is published on the Steam Workshop.** The repository is public already, and the maintainer accepts what its history holds until then. The deferred part stands in the roadmap's [deferred table](../decision_roadmap.md#5-deferred-opportunities).

**What is known.**

- **Master's files are clean** since `22722a2`. A search of the tree for home-directory paths, session scratch paths and the hosts' network names finds nothing. Nine older records had named a home directory or the second host's network name.
- **Master's history is not.** Those nine records keep their old text in every commit before `22722a2`.
- **Six branches are deleted from origin,** on the maintainer's word. `claude/route_planner_agent` (`b78c2b4`) and `claude/combat_handback_playtest` (`9bbffae`) carried commit `d2be75c5` with a contributor's absolute paths, and both are on master as squashes without it. `claude/harness_speed` (`9bb6e35`), `claude/late_stall_origin` (`827c118`), `claude/first_contact_review` (`44f46e4`) and `claude/first_contact` (`50794ac`) followed after the search below: master holds all they delivered. The tips are kept on dev2 under `refs/archive/`, which no push sends. A hosting service can go on serving a deleted commit by its id for a while.
- **Six more branches carry such lines and hold unmerged work.** A search of every other branch on origin, 216 of them, over the patches that are not on master found ten. Four are deleted, above. These six are still there. **The maintainer deferred them on 24 December to the cleanup of history below:**

  | Branch | Lines | What it holds that master does not |
  | --- | ---: | --- |
  | `claude/frame_rate_audit` | 7 | A page of notes and a handoff file |
  | `claude/alarm_strides` | 7 | A closed prototype with its record and probes. The [page of closed prototypes](../research/closed_contact_prototypes.md) sends readers to this branch |
  | `claude/fire_effect` | 4 | A study that was never merged, 25 files |
  | `claude/framework_compatibility` | 1 | One change to the mod and a handoff file |
  | `claude/contact_posture` | 1 | A deferred prototype, its plan and two tests |
  | `claude/close_contact` | 1 | A deferred prototype, two plans and three tests |

  Deleting them would take unmerged work off origin. That work can stay public if the branch is published again as one commit without the lines, under the same name, which is a forced push and changes the commit ids that records quote.
- **Not audited:** tags, commit messages and author fields, and anything that names the maintainer's server or community.

**The cleanup of history, when it is due.**

1. **Audit every ref on origin again,** patches and messages: home-directory paths, scratch paths, host network names, user names, mail addresses other than the hosting service's no-reply ones, and the maintainer's server or community name.
2. **Settle the six branches with unmerged work,** listed above: delete each from origin, or publish it again as one commit without the lines.
3. **Decide what happens to master's history.** Rewriting it moves every tag, orphans every open branch and breaks the commit ids that plans, reports and release records quote. Publishing from a fresh history that starts at the release, with this repository kept private as the archive, breaks none of that. The maintainer's decision.
4. **Check the package itself.** The Workshop item is built from the tree, which is clean, so this is a search of the built archive and of the item's description, not a repair.

**Until then.** Keep the tree clean. Read the history of every incoming branch, not only its diff, and bring in as a squash any branch whose history carries such a line. Write no absolute path and no host's network name into a record. The short name dev2 is accepted. Deleting a branch on origin needs the maintainer's word for that branch.

## What waits for the maintainer

- **[Accelerated benchmarks](#the-mode-built-and-measured-review)** are merged in `7ab9e17` on the maintainer's word, as combined with the run queue. Open: a panel under the queue before a third scene is cleared for 2×, and the contributor's worktree with its raw bundles, which nothing needs any more.

- **[Back into the fight from cover, and what the squad tells a soldier](rejoining_the_fight.md):** a discussion in progress with the maintainer, meant to end in charter wording. Open: the count it proposes, and the engine probe on what a squad knows.
- **The [position comparison](#the-replay-the-sum-fails-its-own-stop-rule)** is stopped as designed. Open: whether to commission a second version, with fire in two parts, and the panel it needs.
- **[Distant and silenced fire](#fire-from-far-away-and-from-a-silenced-weapon):** whether to run its first probe, a patrol under a live rifle at 300 to 600 m with and without bCombat.
- **[Keeping tests apart](#the-test-ground-is-nearly-full):** whether the six-hour comparison is worth the machine. The rule can go in without it, but then nobody should claim fewer failures.
- **The [run queue](#the-queue-built-review)** is merged in `8c218f9` on the maintainer's word. A fresh clone queued and passed one test with no setup. The temporary script on this host was [replaced by the shim in place](#the-queue-built-review) the same evening. Open: removing its folder once nothing calls it, and the usage figure a day later.
- **[Hosts and paths in what is published](#hosts-and-paths-in-what-is-published):** six branches with such lines, whose work master holds, are deleted from origin, and the cleanup of commit history is deferred until before the mod goes on the Steam Workshop, both on the maintainer's word of 24 December. Six more branches with such lines hold unmerged work and are deferred with the history.
- **[The moving start](#the-moving-start-measured-review)** is measured and merged as research. Open, in this order: whether to commission the prototype in fights (one research session, no change to the mod); whether an upright man keeps his upright run in the takeover, which I recommend; and a small branch that lets a wounded man with sound legs hop.
- **[Formation renewal under the alarm](#formation-renewal-under-the-alarm-review-and-closing)** is closed, negative in whole fights. Open only if the stalled advance is pursued: one reading of its logs on men who follow a team-mate. The worktree on the second host can go.
- **The combat hand-back** is [merged](#the-combat-hand-back-repaired-review) in `aa1a1ba` on the maintainer's decision of 24 December, without a dedicated playtest. Open from it: nobody has played it, so watch a squad that is caught again within a minute of standing up, and whether `bcombat_fnc_react_safe_ambush` ever runs in play.
- **`claude/handback_keeps_order`** can be played. Its lanes need one more run beside the attack test on a quiet host before a merge.
- **The [ground map](#the-test-ground-is-nearly-full)** is merged. Open: the rule of missions that the plan proposes, which can now be built on it. The first suite on merged master failed at one of the pairs the plan names. **Decided 24 December: to be built at some point, not now.** It stands under the roadmap's deferred opportunities, with what would bring it forward.
- **[Funnel records](#a-design-for-funnel-records):** agreed that they ship switched off. Open: when to commission stage 1.
- **A playtest of v1.29.1,** which nobody has played: as Zeus, take over and release a soldier in contact; watch an armed captive and a hostile civilian-side fighter meet an enemy. They should keep moving. From the [review of the shipped code](../plans/release_1_29_1.md#a-review-of-the-shipped-code): machine gunners fire when they stop for overwatch, a player's soldier goes when ordered to Engage during a run to cover, and nothing stays behind after a Headless Client restarts.
- **The playtests of the [morning's list](evening_round.md#playtests)** stand, except that Answer Close Fire is no longer first. The maintainer expects the body work to put the six branches in a new light, so none of them is urgent before it.
- **Choices still open** are [those of the morning](evening_round.md#choices-still-open).
