# The evening round, 23 December 2026

[Workpad index](README.md) · [The successor round](successor_round.md) · [Release 1.29](../plans/release_1_29.md)

After v1.29 the maintainer asked for six pieces of work, each by a contributor in its own worktree and branch from master `67a037c`. He allowed up to six at once. Their rules are in `tmp/ov/briefs/RULES_ROUND3.md` in the main checkout, outside the repository, with one brief each beside it. Every contributor checks the findings its brief rests on before building, and reports that check first.

| Branch | The question | What can end it early | State |
| --- | --- | --- | --- |
| `claude/skill_baseline_fix` | Fix the fault by which a soldier's skill stays lowered after suppression, with a test that fails on master every time, then measure what it cost in fights | Nothing: a fix is wanted | **Merged** into master in `9e7b266` on 24 December, with the maintainer's approval. Unreleased |
| `claude/follower_bound` | Does a follower in a quiet hold, or standing near his slot late in a fight, have protected ground ahead that he could choose? If so, build that move behind a setting and measure it | A count that finds nothing to choose | **Ended at the count**: nothing to choose. Record on master in `8f61b19` |
| `claude/covering_fire_volume` | Review the study of what incoming fire does. Can a soldier fire at a position he remembers while the enemy is out of sight, and can that fire be owned and ended? If so, reopen the covering-fire prototype | The review, or no usable command | **Handed back** at `349c9d6`, about 00:55 on 24 December: a negative. [Recounted](#covering-fire-at-a-remembered-place-closes-negative). Research and probes on master in `68fe7c0`, the behaviour stays on the branch |
| `claude/test_reliability` | Four tests fail by turns. For each: a real fault, a fixture too tight, or a dependence on load? Fix what can be shown | Nothing | **Handed back** at `a5bbf36`, about 02:30 on 24 December. [Recounted](#the-test-repairs-under-review-and-one-fault-they-uncovered), both suites 95 of 95 on the tip. Waits for the maintainer **Merged 24 December, `8310d7e`.** |
| `claude/first_contact_review` | Review the study of the first ten seconds of contact. What does a switched-off bCombat run, and why does a soldier at rest fire half as fast as Arma's? Research only | Nothing | **Handed back** at `fe3461f`. Reopened for the fix and two prototypes |
| `claude/framework_guards` | Reproduce the framework study's conflicts with scripted stand-ins and fix the real ones: a stop animation over a surrender, and AI features restored over a framework's own lock | A conflict that does not reproduce | **Merged** into master in `b1ae7f1` on 24 December, with the maintainer's approval. Unreleased. [Review](#the-framework-guards-under-review). The server checklist with real frameworks is still owed |

The last three came out of the coordinator's reading of research branches that nobody had reviewed. Each of those studies names something that may be a fault.

A seventh piece followed at 21:50, in the place the follower's bound left free:

| Branch | The question | What can end it early | State |
| --- | --- | --- | --- |
| `claude/clock_margins` | The frame-rate audit on `claude/frame_rate_audit` predicts three faults that no test at a steady frame rate can see: a cover retry dropped after one long frame, a landing review deferred by up to 3 s, and route answers lost when their request is replaced. Reproduce each with an injected long frame, and fix and test the ones that are real | A finding that does not reproduce | **Handed back** at `9dad491`, about 01:15 on 24 December: two of three reproduce and are fixed, the third is something else. [Recounted](#the-clock-fixes-under-review). Waits for the maintainer **Merged 24 December, `ec7f541`.** |
| `claude/skill_hit_curve` | Research only, from the skill fix's review: on a firing range, what `aimingAccuracy` and `spotDistance` do to hits and to spotting, and so what suppression's penalty costs a soldier | Nothing | **Handed back** at `f02249c`, about 00:35. [Recounted](#what-aim-buys-on-a-range) and merged into master in `db17356`, research and probes only. Its follow-up at `43f8d23` is [recounted](#the-follow-up-his-change-of-posture-is-the-largest-named-cause) and merged in `7669cfb` |
| `claude/fallback_scope` | From the first-contact review, by the same contributor reopened: a soldier bCombat does not run gets no stop and no gesture, so "off" is Arma. A fix with a test | Nothing: a fix is wanted | **Handed back** at `73df3ae`, about 01:00 on 24 December. [Recounted](#the-fallback-fix-under-review-switched-off-now-means-arma), suite 94 of 94 on a trial merge. Waits for the maintainer **Merged 24 December, `4e1b0d1`.** |
| `claude/contact_posture` | The same contributor: two prototypes behind experimental settings, default off. A soldier crouches and looks before he lies down. A soldier in a hold may rise to fire under moderate fire | Measurements that say a prototype does not earn its place | **Handed back** at `883316b`, about 03:35 on 24 December. [Recounted](#two-contact-postures-one-earns-a-playtest-one-stops): Fight From Cover wins back half the kills at no cost in lives, Look Before Lying Down does not earn its place. Waits for the maintainer's playtest |

**The night of 23 to 24 December.** The maintainer asked for the pipeline to stay filled while he slept, five or six contributors at a time, a new task whenever one handed back. Nothing but research and documents goes into master without him. Their rules are in `tmp/ov/briefs/RULES_ROUND4.md`. From about 02:00 new contributors run at high effort and resumed ones keep their earlier setting, by his instruction. **At about 08:00 on 24 December he asked that no new contributor be started.** The last two branches came back at about 10:00, and since then nothing is running. Those running finish their work, and no idle one is given a further task. Follow-ups named below wait for him or are done by the coordinator.

| Branch | The question | State |
| --- | --- | --- |
| `claude/unseen_suppress` | Does bCombat's own burst fire at an enemy out of view, and is a repair worth it? | **Closed negative**, research on master in `0dc6537`. [Record](#the-burst-at-an-enemy-out-of-view-first-check) |
| `claude/locality_audit` | What does bCombat leave behind when a soldier changes machine? | **Handed back** at `71da0de`. [Recounted](#the-locality-audit-under-review): one fault fixed, a watch that came back with the soldier, and the three cases that started it are not bCombat's. Found the hold-fire fault below on the way. Waits for the maintainer **Merged 24 December, `f2b122f`.** |
| `claude/bench_shipped_defaults` | Benchmarks at the settings the mod ships with | **Handed back** at `57e4403`. [Recounted](#benchmarks-at-shipped-settings-under-review): the burst changes nothing the panels can see, and one scene's contact lanes never measured bCombat's fight. Waits for the maintainer, with one question: should the five far-away scenes run at full detail **Merged 24 December, `a6926fa`.** |
| `claude/sweep_and_routes` | How long is a maintenance sweep in a large fight, and route answers that come too late | **Handed back** at `9d67a09`. [Recounted](#the-sweep-the-route-answers-and-the-squad-without-a-leader): two fixes, and a squad without a leader takes no order. Waits for the maintainer **Merged 24 December, `9ce69fa`.** |
| `claude/true_arma_arms` | Run the "plain Arma" arms again as Arma's own | **Handed back** at `3d13997`, research on master in `3ea8915`. [Recounted](#the-combat-hand-back-against-armas-own-soldier): the hand-back walks at 91% of Arma's pace and is caught nearly like Arma |
| `claude/fire_order_release` | A soldier bCombat told to fire keeps firing after a hold-fire order | **Handed back** at `19de933`. [Recounted](#the-fire-order-that-outlived-hold-fire-under-review): one line, the fire task assigns a target and no longer orders fire. 18 of 18 fired on under hold fire on master and none on the branch. The coordinator's check under RED found no fire lost. Waits for the maintainer **Merged 24 December, `9268903`.** |
| `claude/leaderless_cover` | A soldier whose leader has just died walks off his cover or towards the dead man. Hold him by bCombat's own lock until Arma names a leader | **Handed back** at `b82db13`. [Recounted](#the-soldier-without-a-leader-the-prototype-under-review): he stays in cover, 36 of 36 against 0 of 36. Not shown to save lives, and a doubt under RED. A playtest, not a merge |
| `claude/handback_keeps_order` | The end of a cover hold must not wipe a mission's order | **Handed back** at `80b7ebc`. [Recounted](#the-end-of-a-hold-that-kept-a-missions-order-under-review): every such order was lost and none is now. The fix interrupts Arma's attack order at the end of every hold under one, which the fights do not show as harm. A playtest before a merge |
| `claude/close_contact` | Why does bCombat as shipped lose at 80 m, where half its dead die on a run to cover? | **Handed back** at `ccc4b50`. [Recounted](#at-80-m-bcombat-takes-the-soldier-off-his-shot-the-study-and-its-prototype-under-review): two orders take the soldier off a shot he has, the run to cover and the order to lie flat. A prototype behind an experimental setting brings the squad level with Arma's handling at 80 m. A playtest, first in the list |
| `claude/used_ground` | Why do squads turn back in a scene played on ground where an earlier fight took place? | **Handed back** at `7c84aff`. [Recounted](#ground-that-has-seen-a-fight-the-cause-and-what-it-touches): Arma routes a side round enemies deleted alive, for the rest of the mission, with or without the mod. Research on master. Its analyser change waits for the maintainer **Merged 24 December, `bdc2640`.** |
| `claude/cover_under_attack` | A fifth of the cover moves under Arma's attack order never arrive: why, and how often in a fight? | **Handed back** at `b5a8d8f`. [Recounted](#cover-moves-under-armas-attack-order-and-the-wounded-soldiers-ten-seconds-under-review): the attack order's own plan takes the walk over within a second. Giving the walk again at once brings 142 of 144 to cover where 229 of 288 arrived. In fights it concerns one cover move in a hundred. Merge after `claude/test_reliability` **Merged 24 December, `b0154a6`.** |
| `claude/wounded_cover_time` | A wounded soldier walks to cover and is stopped after a fixed 10 s whatever the distance: 106 of 445 such moves ran out of time. Let him walk on while he gets nearer | **Handed back** at `db73e28`. [Recounted](#cover-moves-under-armas-attack-order-and-the-wounded-soldiers-ten-seconds-under-review): four panels, all leaning to fewer dead, none passing the mark written beforehand. Off by default, not a merge |
| `claude/far_away_decisions` | Four merged decisions whose contact evidence ran in the far-away mode, run again at full detail | **Handed back** at `ccc14d2`, research only. [Recounted](#four-decisions-measured-again-at-full-detail): all four stand. Found on the way: for about 25 s after a contact nothing in the shipped build gets a squad moving, and the formation renewal would. Goes into master with `claude/bench_shipped_defaults` **Merged 24 December, `5e212cc`.** |

## What waits for the maintainer on the morning of 24 December

**Decided and integrated on the afternoon of 24 December.** The maintainer approved all ten recommended merges and three choices. What is still his to decide follows below.

### Integrated on 24 December

Ten branches went into master as true merges, in this order, at about 13:45. None carried a private path in its history. Conflicts were confined to the changelog, the two research indexes, the testing guide's rule on a test's own ground and, for `claude/used_ground`, four analyser files where both sides were kept.

| Merge | Branch | What a player or a contributor gets |
| --- | --- | --- |
| `8310d7e` | `claude/test_reliability` | A soldier called off a run to cover during an attack no longer walks on to it. Six test fixtures repaired |
| `4e1b0d1` | `claude/fallback_scope` with `claude/fallback_scope_ground` | A switched-off bCombat, or a soldier left out by side, group or unit, behaves as Arma's own |
| `ec7f541` | `claude/clock_margins` | A cover retry and a landing review survive one long server frame |
| `9ce69fa` | `claude/sweep_and_routes` | A soldier whose way to cover is blocked gets his route sooner in large fights |
| `f2b122f` | `claude/locality_audit` | A soldier back from a Headless Client no longer faces an old point for good |
| `9268903` | `claude/fire_order_release` | A soldier bCombat told to shoot obeys hold fire |
| `b0154a6` | `claude/cover_under_attack` | A cover walk under Arma's attack order is given again at once |
| `a6926fa` | `claude/bench_shipped_defaults` | Benchmarks run the settings players get |
| `5e212cc` | `claude/far_away_decisions` | Research: four decisions measured again at full detail |
| `bdc2640` | `claude/used_ground` | The analysers refuse to mix chained and fresh benchmark runs |

**Verified before master moved**, on the merged result `09b31ff` with the written shard plan regenerated: `hemtt check`, `hemtt build --no-bin`, the self-test and the analysers' own tests pass. **Full suite with a Headless Client: written plan 99 of 99, default plan 99 of 99, no script error, `test_hc_locality` passed in both.**

**Three choices of the maintainer, carried out by the coordinator** as four commits on top:

| Commit | What | Checked |
| --- | --- | --- |
| `2ed3f95` | **The five far-away benchmark scenes run at full detail.** Each sets the detail distance itself, as every other benchmark does. `bench_stride` keeps its four lanes and gains two contact lanes with the walls of its quiet lane, YELLOW and RED, all six on the map in two rows. The study's patch had replaced the quiet lanes. Keeping them leaves earlier readings by lane their meaning | An A/A run of the five under `ab`'s new defaults: twenty missions of one scene each, servers at 62 fps, every scenario logs the detail distance at −1, no fixture failure, twelve stride rows |
| `bf4a500` | **A soldier beyond the detail distance gets Arma's own danger handling.** One more condition in the two functions of the danger fallback: no stop of 4 to 8 s to fire and no freeze signal for him. With the default that is everyone more than 1,250 m from a player and everyone on a server without players | `test_fallback_scope` F5 and F6 rewritten: asked directly he gets neither, and a squad with the real danger FSM never stops or signals and still opens fire. **No benchmark shows it**, because every benchmark now runs at full detail. What it removes was measured on v1.29: 5.4 rounds a soldier in the first ten seconds against Arma's 4.6 to 4.8. Nobody has played it |
| `b85a91a` | **Harness defaults.** `ab` runs one fresh mission a scene at 60 server frames a second. The full suite runs the written shard plan. `--chained`, `--idle-fps 30` and `--timed-shards` give the earlier behaviour, and a `-k` selection is still shared out by weight | Self-test cases for each default and each contradiction |
| `a6a739d` | **Six engine facts** from the merged studies added to the known traps in `AGENTS.md`, each with its record | Figures checked against the records |

**Verified before master moved again**, on `a6a739d`: `hemtt check`, `hemtt build --no-bin` and the self-test pass. **Full suite with a Headless Client: 99 of 99 under the new default, which picked the written plan unasked, and 99 of 99 with `--timed-shards`. No script error, `test_hc_locality` passed in both.**

**What the merge costs, as foreseen.** Every benchmark control so far is void: the mission's settings, five scenes, the frame rate and the mod itself changed on one day. The first panel on the new master needs its own same-build control beside it.

**Not done, and not asked for**: no release was cut, and the merged branches still exist on the remote.

### Playtests

- **Answer Close Fire**, an experimental setting on `claude/close_contact`, default off, **first to play** *([no longer first](body_round.md#the-maintainers-two-objections-to-the-close-contact-result))*: a soldier shot at from 100 m or less who has an enemy in view stays and fires back, instead of running 6 m to a wall or lying flat. At 80 m it wins back +0.75 ±0.08 of three kills and 0.20 ±0.02 of each soldier's life, which is the whole gap to Arma's own handling on that evening's panel, and it changes nothing at 200 m. *(The [study by arms](../research/close_contact.md) later measured the gap at 1.02 ±0.07 kills and 0.27 ±0.02 of a life.)* [Review and what to look for](#at-80-m-bcombat-takes-the-soldier-off-his-shot-the-study-and-its-prototype-under-review). Play it without Fight From Cover: together they do worse at 80 m. A merge must be a squash.
- **`claude/handback_keeps_order`**: a mission's order given to a soldier in cover during an attack survives the end of his hold. Every such order was lost before. The fix interrupts Arma's attack order at the end of each hold under one, so it touches every fight, and the fights show no harm from it. [Review](#the-end-of-a-hold-that-kept-a-missions-order-under-review). It was built on `claude/test_reliability`, which is now in master.
- **Fight From Cover**, an experimental setting on `claude/contact_posture`, default off: a soldier in a hold under moderate fire rises to shoot. [Review](#two-contact-postures-one-earns-a-playtest-one-stops). On clean one-wave missions it wins back +0.31 ±0.08 of three kills at 200 m, just under its own mark, saves 0.04 ±0.02 of a life there, and shows nothing at 80 m. Its merge must be a squash. The second prototype on the branch, Look Before Lying Down, stops.
- **`claude/leaderless_cover`**, a script switch: a soldier whose squad leader has just fallen stays in the cover he reached and does not walk to the dead man. It changes how a close fight looks and is not shown to change who lives. [Review](#the-soldier-without-a-leader-the-prototype-under-review).
- **`claude/combat_handback_playtest`**: bCombat gives its COMBAT order back once Arma's alarm has lapsed. [Figures against Arma's own soldier](#the-combat-hand-back-against-armas-own-soldier).
- **`claude/route_planner_agent`**, held since the successor round. *Merged on the afternoon of 24 December: [record](body_round.md#the-route-planner-on-master).*

**Every branch above was cut before these merges.** Each needs master merged in and its suite run again before it can go in. *What has been done since is in the [body round](body_round.md).*

### Choices still open

- **Should the formation renewal run while Arma's alarm keeps Long Strides away?** After a contact a shipped squad stands two thirds of the next 25 s and nothing gets it going. In a test-mission arm the renewal gave it 8.9 m more, in 16 of 16 blocks. It needs a branch, a 24 against 24 panel and a playtest, and nobody is building it. [The finding](#four-decisions-measured-again-at-full-detail).
- **How long should a soldier stay low once the shooting has stopped?** Two thirds of the ground a squad loses at full detail goes after the last shot, crawling and crouching while suppression fades. Same section.
- **A squad whose leader has just died** takes no order until Arma names another. [Four options](#the-sweep-the-route-answers-and-the-squad-without-a-leader), of which `claude/leaderless_cover` builds one.
- **Should the last of the danger fallback go as well?** With the detail-distance decision, the stop to fire and the freeze signal are left only for a soldier near a player whom bCombat is not running: a captive, a fleeing one, or one a Zeus has taken over. Arma's own soldiers have neither, and bCombat's charter is to yield to those states. Removing them would empty two states of the danger FSM. *Done: removed in `cdf7d47`.*
- **A wounded soldier's walk to cover**: `claude/wounded_cover_time` lets him walk on past the 10 s while he gets nearer. Its trials lean to 5 to 7 fewer dead in a hundred of the soldiers concerned and did not pass the mark written beforehand, so it is off. One more run of three times the size would settle it. [Review](#cover-moves-under-armas-attack-order-and-the-wounded-soldiers-ten-seconds-under-review).
- **Should suppression cost a soldier his aim at all?** [What it costs on a range](#what-aim-buys-on-a-range).
- **The benchmark of `claude/first_contact_review`**, and whether to cut 1.30 from what is merged (the benchmark itself is on master since `8e5a5d7`).

**Engine facts.** Those proved by the merged branches are now among the known traps in `AGENTS.md`. One waits for its branch: after a scripted move Arma can set a soldier back onto his old path, 8 to 14 m in one frame, under any speed or `PATH` lock, and a `setDestination` with `DoNotPlan` onto his own spot ends it (`claude/leaderless_cover`).

## What the first checks found

Each contributor recounted the numbers its brief rests on. All of them reproduce. What changed is how to read them.

**Covering fire.** The study of the receiving end holds: every cell recomputed from raw shot times matches. Three readings do not survive, one of them the coordinator's own.

- **The response to incoming fire is a switch, not a dial.** At 175 m a soldier under 2 to 20 close passes in ten seconds fires at about a third of normal whatever the number, and only above 20 does it fall further. One pass holds him for about twelve seconds.
- **So the closed prototype did not lack volume**, as the coordinator had inferred. Its enemies were already taking 2.3 to 3.8 passes in ten seconds each, the flat part of the curve, and they did respond: an enemy with under one pass fired 10.0 rounds in ten seconds, with 2 to 4 passes 8.2 and with 4 to 8 passes 6.5 (264 crossings pooled, a correlation). The prototype's record had reported only the noisier passes on the runner.
- **The gain is in the first passes on an enemy nobody is firing at**, which is when the squad has lost sight of him. The existing benchmark, with everyone in view and the enemy already pressed, would not show it.
- **A risk for fire at a remembered position**: an enemy is out of sight because something is in the way. If it stops bullets the rounds strike it, and strikes do nothing. The contributor will measure passes delivered for each kind of screen.
- The study's range of 22% to 44% is really 22% to 55%, and its own rows suggest the suppression level, not posture, is what costs aim.

**The follower's bound.** The brief's numbers reproduce from the raw logs with the contributor's own scripts. Five readings are narrowed.

- **"On a plan of his own toward the waypoint" overstated v1.25.** 0.56 was time on a plan of his own to anywhere. Late followers whose destination is within 3 m of the goal are 0.29 to 0.35 of the time on v1.25 and 0.03 to 0.05 on master. The direction holds.
- **The earlier bound's negative does not cover these men.** It was offered to followers too, but aimed at the formation slot and refused to a man already near it.
- **The panel scene is sparse**: lee to lee is 45 to 50 m, beyond the mod's 40 m search radius.
- **A first estimate from geometry alone**, an upper bound: protected ground at least 4 m ahead and within 40 m exists in about 1% of quiet-hold samples and about 60% of samples near the slot after 90 s (25% within 25 m).
- **Read in code:** on a live MOVE waypoint a hold's own search area is 8 m around the formation slot, and a free soldier gets no offer of a trip at all. So today's comparison never sees ground ahead at either moment. That is a deliberate leash and not a comparison that was lost.
- Next: thresholds in a commit, then a log-only trace with the mod's own solver on the panel scene and a village.

**The unreliable tests.** The study's account of `test_hc_locality` reproduces and its proposed correction looks right: the late walk is the engine's and the fixture counts from the wrong moment. Its account of `test_attack_cover` K2 does not survive.

- **K2 is not a stop lost to a re-issued move.** In 25 archived failures with a decision log, 3 had no re-issue at all and in the other 22 the re-issue came 0.55 to 5.4 s before the stop. The new lead: the stop works but stays buried under the ATTACK, the move's destination is left behind, and the engine resumes it later. To be shown.
- **`test_initiative` points to its fixture**: 24 of 33 logged failure lines say the soldier was crouched when asked, where the fixture wants a prone pose the engine may raise. The lines include copies of the same run, so this is not a rate. The contributor is measuring the fixture directly.
- **`test_cover_launch_waypoints`** fails first in a mission 8 of 16 times with a Headless Client connecting and 0 of 8 without one, and 2 of 24 later in a run. Always the hop is refused and replaced by a walk.

**First contact.** Every cell recounted from the raw logs reproduces: rounds, kills, deaths and frame rates. Two of the study's four conclusions do not follow from them.

- **"A soldier at rest fires under half as fast" is mostly bookkeeping.** The study's reader counted only time without a bCombat task. A bCombat soldier who engages gets a fire task, so his firing time was taken out, and Arma's soldier has no tasks, so his stayed in. Over all time stationary, seeing and knowing the ambusher, the rates at 200 m are 0.75 against 0.89 rounds a second at 30 fps and 0.73 against 0.94 at 60. Over six scene pairs the ratio is 0.65 to 0.88, not 0.27 to 0.51. A gap of 12% to 35% is left to trace.
- **"The stop to fire adds 1.8 rounds" is not settled.** Each arm had one fixed ground and one fixed place in the mission. Twin scenes that should match differ by 8 squad rounds, nearly the size of the claimed effect.
- **No arm of the study was plain Arma.** Its bare arm still ran bCombat's danger FSM and gesture, and the ambushers were bCombat everywhere. Its reference was a side removed from `bcombat_allowed_sides`, not the enable setting. Both lead to the same fallback in code.
- **The fallback reaches further than "off"**: with the default detail distance of 1250 m it runs for every AI soldier further than that from a player, and so for all of them on a server with nobody connected. That is the setting's purpose, but it means a study of the fallback is also a study of distant fights.
- Next: a truly inert build as the plain arm, fresh missions in random order, and the rate at rest over all stationary time.

**The framework guards.** Read in code at `67a037c`, nothing run yet. The study's reading of both conflicts is right, and it misses a wider one.

- **Surrender during a hop**: the calls are as described. The hop's end plays its brake because the check for a brake does not look at `captive`. What a player would see is inferred, and nobody has run the same soldier without bCombat. That control comes first.
- **Wider than the study says**: a hop is refused at the start when `ANIM` is locked, but the running hop never looks at `ANIM` again. So a lock on `ANIM` without `captive` does not end a hop at all: a framework's medic during a revive, its radio operator, Zeus's ambient animation. The forced prone drop under suppression does not look at `ANIM` either, so a medic under fire could be dropped out of his revive.
- **Restore over a foreign lock**: as described, and already a known limit in our own records. The engine shows one flag and no owner, so the bare case, a lone `disableAI "MOVE"` during a hop, probably has no contained fix.
- **A partial fix to test**: bCombat never touches `ANIM`, and in the sources read 10 of the 11 places that lock `ANIM` on infantry lock `MOVE`, `TARGET` and `AUTOTARGET` with it. A locked `ANIM` is then good evidence of another owner, and the restore can wait for it. It would not cover locks without `ANIM`.
- The study marked "`disableAI` and `forceSpeed` are local in effect" as unverified. `test_hc_locality` already measures it both ways.

**The skill fault.** The fault is real on `67a037c`. The cause in the earlier record is wrong, and away from the server it is far worse. These are the contributor's measurements, not yet recounted by the coordinator.

- **Reproduces**: a soldier's skill is lost one frame after a write, 5 to 6 times a mission in a mirrored pair at 30 fps. A recount of the earlier log gives 8 and 6 on master and 3 and 1 on v1.25.
- **Not the cause**: "a scheduled script reads a frame behind". Single writes read back correctly in every phase, on the server and on a client (180 of 180 a cell).
- **What the engine does** (120 of 120 a cell): `setSkill` applies at once and is applied again two frames later. Write to a soldier in two consecutive frames and the older value comes back for one frame, for every reader. Rounds, hits and maintenance passes in neighbouring frames therefore cause it. In the fight 13 of 15 losing calls were event handlers and 2 were maintenance.
- **Away from the server it is every suppressed soldier.** On a machine that is not the server the second application comes back through the server, later if the server is slow, and rounded to a step of 1/254. That error is up to 0.002 and the rule's tolerance is 0.001, so bCombat takes its own penalty for the soldier's normal skill, again and again. One suppression and no further fire: 12 of 12 soldiers on a Headless Client lost skill for good, eight of them from 0.5 to 0.10, and 0 of 12 on the server. A player's own squad on his client should be the same. That is inferred and not run.
- **What follows**: the note in v1.29's changelog, "a few soldiers in a large fight", is true of soldiers local to the server only. Any measurement with soldiers local to a Headless Client has crippled aim and spotting after first contact. The 24 against 24 panels are local to the server and carry the small version.
- **The fix it is building**: remember bCombat's own recent writes and treat a reading that matches one of them, within the rounding, as its own. A mission's change matches none and is still adopted. Tests on the server and on a Headless Client. A lowered skill written by another mod, such as ACE's flashbang, cannot be told apart this way and stays a written limit.

## The skill fix under review

`claude/skill_baseline_fix` at `c25cf83`. The gameplay change is one function, `bcombat_fnc_suppression_apply_skills` (`ed0f2d8`): it remembers its own writes of the last 2 s, at most 32, and treats a reading that matches one of them as its own, within 0.0002 on the server and 0.0021 on a client. Any other value is a mission's change and becomes the normal skill as before. A scheduled caller now runs it in one piece. The plan is `docs/plans/skill_baseline.md` on the branch, with the candidates it rejected and the limits it keeps.

**The coordinator's review so far, 23 December about 22:00.**

- **Read**: the function, both new tests and their fixture, the plan, the changelog line and the ownership row. The design holds. A change of owner in the middle of a suppression, the case most likely to be missed, is covered by `test_hc_skill_baseline` (six soldiers written to in neighbouring frames up to the hand-over, a mission change on two of them, and back).
- **Hygiene**: four commits, no absolute path or name in any of them.
- **Trial merge** with local master (`1619187` in `tmp/ov/merge_skill`): no conflict beyond an index row, `hemtt check`, `hemtt build --no-bin` and the self-test pass.
- **Full suite with a Headless Client, `-j 4`, on the trial merge: 92 of 93, zero script errors, `test_hc_locality` passed, both new tests passed.** The one failure is `test_hc_cover_launch` as the first test of its mission while the client connects ("duoCover now has followers", "both partners moved to cover"), with 34 servers live on the host. On master's addons the same test in the same place failed 11 of 32 times tonight, twice with the same lines. Run at the same moment as master in the replay below, it failed 2 of 15 on this build and 2 of 15 on master.
- **The contributor's own run** at its tip: 93 of 93.

**The fights, in at `a1ac590` about 22:20.** `addons/` is still exactly `ed0f2d8`; the new commits change one test, a probe and documents.

| Arm | v1.29 | Fix |
| --- | --- | --- |
| Attackers local to a Headless Client, ten fights each: living attackers with a lowered normal skill at 150 s | 194 of 198 | 0 of 200 |
| The same fights: their mean normal aim, from 0.5 | 0.22 | 0.50 |
| The same fights: attackers and defenders alive, of 24 | 19.8 and 4.7 | 20.0 and 4.0 |
| All on the server, 0.2 s bursts, six fights each: soldiers who lost skill | 26 | 0 |
| All on the server, 1.5 s bursts, six fights each | 27 | 0 |

- **The coordinator recounted the first three rows** from the raw logs (`hcbase.rpt`, `hcfix.rpt` in the contributor's `tmp/logs`), with his own reading of the `skillfight` lines. They match.
- **No outcome moved.** Hits per 100 rounds by the attackers on the client were 9.1 against 9.0. Ten fights a side would show a change of about 4.5 men or two fifths in the hit rate, and nothing smaller. So the fault is real and nearly universal off the server, and it did not change who won these fights. **The coordinator first read this as "more than halving aim changed nothing", and that does not follow** (the firing-range contributor's check, about 23:38). The 0.22 is the normal skill at 150 s, not the aim a soldier shot with. A suppressed attacker on the fixed build shoots with lowered aim as well, so the contrast in real aim is smaller, and nobody logged it. The whole-fight rate also includes the first 30 s, while the fault is still building. From 30 to 150 s the rate is 7.25 against 8.09 hits per 100 rounds, standard error 1.12: the expected direction and not evidence. What the aim penalty buys is being measured on a range (`claude/skill_hit_curve`).
- **Burst length does not change how many soldiers reach the fault.**
- **The standard panel**: one row met the mark at 30 fps (followers stood less after 90 s, −0.050, 3.0 standard errors, nine of ten pairs) and not at 60 (−0.022, five of ten). Not claimed.
- **A late write after a change of owner** could not be produced in 288 hand-overs under four combinations of slow and fast machines, on one host with no network delay. No rule was added, because refusing changes after a hand-over would lose the skill a mission sets when it moves soldiers to a client. `test_hc_skill_baseline` now keeps the old owner writing up to the last frame in both directions.
- **Repeats on the fix, alone**: `test_suppression_fsm` 20 of 20, `test_skill_baseline` 20 of 20 twice, `test_hc_skill_baseline` 20 of 20 before the hand-over case was added.

**Final hand-back at `9a6eb89`, 23 December about 23:25. The review is complete and positive.**

| Alone, twenty missions each, zero script errors | v1.29's addons | Fix |
| --- | --- | --- |
| `test_skill_baseline` | 0 of 20 | 20 of 20 |
| `test_hc_skill_baseline`, with the hand-over case | 0 of 20 | 20 of 20 |
| `test_suppression_fsm` | 20 of 20 | 20 of 20 |

- **Recounted by the coordinator** from the run output in the contributor's `tmp/logs` (`t3base_20`, `t3fix_20`, `svbase_20`), test by test. The base side is the branch's tests with `suppression.sqf` put back to `67a037c`.
- **`addons/` is `ed0f2d8` at every later tip.** Seven commits, none with a path or a name. The last one changes the plan only.
- **Trial merge refreshed to `b715f0c`**: static checks and the self-test pass, and the branch merges into today's master without conflict. The targeted run of the final tests passed on the merge before it (`1f17dc3`), and the full suite's 92 of 93 was on the same `addons/`.
- **What stays open, by the contributor's own account**: a real network connection, a player's own squad on a remote client (inferred from the Headless Client), ACE's flashbang (a remedy is written in the plan), and why outcomes did not move. For the last it suggests a small firing-range test of what `aimingAccuracy` alone does to hits.

**Merged on 24 December in `9e7b266`**, a normal merge, after the maintainer approved it. One conflict, a row of the probe index beside the firing range's. The merged `addons/` and `tools/` equal the trial merge `b715f0c` that was tested, and `hemtt check`, the build and the self-test pass on master. The confirmation suite on master itself (`8adae3a`, `--hc -j 4`, 01:00): 92 of 93, no script errors, `test_hc_locality` passed. The one failure is `test_cover_launch_waypoints` at its `hopClear` lane, a test that fails by turns on master. Done with the merge: the roadmap's item, a line under the known traps of `AGENTS.md` (a skill write is applied twice, and comes back rounded off the server), and, if `claude/harness_speed` goes in as well, a regenerated shard plan for the two new tests. The "Known issue" line stays in the v1.29 section of the changelog, since v1.29 shipped with it.

## First contact: bCombat as shipped loses the fight it could win, and "off" is not Arma

`claude/first_contact_review` at `fe3461f`, handed back 23 December about 23:30. Research, with the study's benchmark and its one-line registration as the only change under `tools/`. Measured on unmodified v1.29 at shipped settings: a squad of six caught walking at 200 m by three riflemen who hold their ground, flat ground with a wall of 0.78 m, YELLOW. Each panel is 40 missions with the arms fighting side by side in every mission. The record is `docs/research/first_contact.md` on the branch and carries nine dated corrections to the study it reviewed.

**Against ambushers who can be killed, first 60 s.** The coordinator counted these from the raw event lines with his own script (`tmp/ov/coord_check/fc_kills.py`) and they equal the contributor's reader to the last digit.

| Squads | Ambushers killed, of 3, at 30 and 60 fps | Ambush cleared | Deaths a soldier |
| --- | --- | --- | --- |
| Arma's own danger handling | 2.77 and 2.66 | 0.89 and 0.85 | 0.23 and 0.25 |
| **bCombat as shipped** | **1.85 and 1.89** | **0.47 and 0.52** | 0.23 and 0.21 |
| bCombat with Reactive Cover off | 2.54 and 2.63 | 0.77 and 0.83 | 0.21 and 0.20 |
| bCombat with Reactive Cover and the stance orders off | 2.67 and 2.87 | 0.86 and 0.93 | 0.23 and 0.20 |
| bCombat with only the stance orders off | 2.02 and 1.91 | 0.56 and 0.55 | 0.23 and 0.26 |

- **Reactive Cover costs 0.7 kills of three in a minute for no fewer dead** (−0.69 ±0.09 and −0.74 ±0.10, 240 squads an arm). The cost is the hold, not the move: 12.3 s of each minute lying still with no sight of the enemy, against under 2 s with it off. He may rise to fire only after 3 to 9 s of quiet, and in 77% of that time a round had passed close within the last 3 s. The last sentence is inferred from code and counts.
- **Under fire a soldier lies down before he has looked.** The order comes 0.1 s after the first near round, almost 2 s before he knows who is shooting. His first shot comes at 5.7 s against 4.4 s. It saves 0.09 ±0.06 hits a soldier in 20 s. In the first ten seconds bCombat's men fire 2.3 rounds each against Arma's 4.6 to 4.8, and half as many of them die in the first twenty.
- **"Enable bCombat" off is not Arma: a fault.** `config.cpp` puts bCombat's `danger.fsm` on every soldier whatever the settings, and for a soldier out of scope it runs a copy of an old Arma routine that stops him for 4 to 8 s to fire. With the setting off soldiers fire 5.76 rounds in ten seconds against 4.84 with no mod at 30 fps, 5.47 against 4.60 at 60, and hit half as often again. Taking the stop out removes the difference. The coordinator read `bcombat_fnc_danger_fallback_may_stop` and the setting's description ("disable all bCombat infantry AI behavior"): the stop does not ask whether the soldier is in scope. The same routine ran in several "plain Arma" references of earlier work: the combat hand-back's plain squads, `bench_contact`, `bench_lull` and `bench_fighting_from_cover`. The `2e7063c` panels, the fire-effect study, the town study and the movement-authority study really were Arma.
- **Withdrawn**: "a soldier at rest fires half as fast". He starts later and then fires alike.
- **The forced 0.2 s burst** made no measurable difference in three scenes, which agrees with the coordinator's panel. A proposal for the harness is written and not built.
- **Limits**: one scene, one kind of wall, one enemy who does not move, one distance for most of it, YELLOW only. Neither the stance rule nor the quiet rule asks for the combat mode today, so RED and YELLOW behave alike here.

**What the coordinator makes of it.** This is the measured form of the maintainer's own remark that soldiers are too static after taking cover. It is also the first scene in which bCombat as shipped loses to Arma on the outcome and not on a proxy. The contributor is reopened to build what its findings point to, on a branch of its own and behind settings: the fix that makes "off" mean off, and two prototypes for play, a soldier who crouches and looks before he lies down, and a soldier in a hold who may rise to fire under moderate fire.

## The fallback fix under review: switched off now means Arma

`claude/fallback_scope` at `73df3ae`, handed back 24 December about 01:00. Not merged: it changes what soldiers do, so it waits for the maintainer.

**What it changes.** One condition in each of two functions of `lib/fsm.sqf`. bCombat's danger script is on every soldier. For a soldier bCombat does not run, it kept two behaviours that Arma's infantry does not have: a stop of 4 to 8 s when he can fire, and a freeze signal. Both now ask `bcombat_fnc_in_scope`, which is the setting **Enable bCombat** and the three allowed lists. A soldier in scope whom bCombat is not running at the moment keeps both. That is mostly the soldier beyond the detail distance. The branch also carries the test `test_fallback_scope`, the plan `docs/plans/fallback_scope.md`, a changelog entry and corrected sentences in the readme and the command-ownership record.

**Recounted by the coordinator.**

- **The diff** is the two conditions, a comment in `danger.fsm` and the test. Nothing else under `addons/`.
- **Rounds in the first ten seconds.** His own script (`tmp/ov/coord_check/fc_rounds.py`) reads the raw event lines of the 48 missions and gives the plan's table to the last digit: Arma without mods 4.89 ±0.22 and 4.76 ±0.06 at 30 and 60 fps, bCombat switched off 4.58 ±0.06 and 4.67 ±0.07. On v1.29 the switched-off squads fired 0.9 rounds more than Arma's. One server without mods ran a mission in which no squad took a step, and its soldiers fired 7.0 rounds. The plan keeps it in the table and says so.
- **Nobody is held.** In about 257,000 samples of switched-off soldiers, forced speed was never 0. In the v1.29 run it was 0 in 37,535 of 110,583.
- **The suite.** Trial merge with master `26ab6a0` (`2cef1e9` in `tmp/ov/merge_fs`, one conflict in the changelog, both sides kept): `hemtt check`, `hemtt build --no-bin` and the self-test pass. Full suite with a Headless Client: **94 of 94, no script error, `test_hc_locality` passed.** The contributor's own suite on its branch was 91 of 92 with `test_cover_launch_waypoints` failing, which fails by turns on master. A dry merge with master `d8aa46d` still conflicts in the changelog alone.

**Not checked.** No human has played it. The thing to look for is a squad with bCombat off that keeps walking when it meets the enemy.

**For the maintainer.**

- **Merge?** The coordinator recommends it. The setting's description promises that off disables bCombat's behaviour, and until now it did not.
- **Should the soldier beyond the detail distance also be Arma's?** With the default, that is everyone more than 1,250 m from the nearest player and everyone on a server without players. Today they stop for 4 to 8 s to fire, which gives 5.4 rounds a soldier in the first ten seconds against Arma's 4.6 to 4.8. It would be one more condition in the same two functions. The coordinator recommends leaving it for now: the stop is the same on both sides of the line today, and nothing measured says a player would see the difference at that distance.
- **Earlier comparisons with "plain Arma" need a second look.** Several switched bCombat off by the setting or a list, so their Arma arm had the stop: it fired more early and moved less than Arma does. The plan lists them. The ones a decision rests on are the combat hand-back's 63 rounds against 127 and 474 m against 505 m, `bench_contact`'s `vanilla_200m` and `bench_lull`. Those arms have been run again as Arma's own: [the result](#the-combat-hand-back-against-armas-own-soldier).

### The combat hand-back against Arma's own soldier

`claude/true_arma_arms` at `3d13997`, handed back 24 December about 04:00. Research and probes only, merged into master in `3ea8915` ([study](../research/true_arma_arms.md)). 596 missions, all arms of a comparison at the same moment, one fresh mission a scene, 30 fps, shipped burst lengths.

**Recounted by the coordinator** from the benchmark's own trial rows with his script (`tmp/taa_review/recount.py`): the second-ambush table below, every cell within one unit of the last digit. The ground gained, the runs at 60 fps and with 0.2 s bursts, the contact and lull scenes and the hidden lull are the contributor's and are not recounted.

**Caught walking by a second ambush**, mean ± one standard error over 12 missions, 96 trials an arm:

| | v1.29 | Hand-back | Arma's own | Old "plain" arm |
| --- | ---: | ---: | ---: | ---: |
| Standing at the first shot, of 6 | 3.4 ±0.1 | 6.0 | 6.0 | 6.0 |
| Seconds until half the squad is down | 1.4 ±0.1 | 4.4 ±0.3 | 5.6 ±0.1 | 4.7 ±0.2 |
| Rounds a squad in 45 s | 103 ±5 | 67 ±4 | 108 ±6 | 124 ±8 |
| Hits on the ambushers | 17.0 ±1.5 | 2.3 ±0.5 | 2.5 ±0.4 | 4.1 ±0.9 |
| Dead of six | 2.7 ±0.2 | 3.9 ±0.2 | 4.9 ±0.2 | 4.6 ±0.2 |
| Metres gained in the 150 s after a fight | 205 ±2 | 481 ±1 | 528 ±1 | 527 ±1 |

"Arma's own" is the build with the fallback fix and bCombat switched off. A server with no mod at all gave 95 ±7 rounds, 1.8 ±0.5 hits, 5.1 ±0.2 dead and 531 m, so the fix does give Arma's soldier.

- **The hand-back walks at 91% of Arma's pace**, where the record said about 95%.
- **Caught walking it fires 62% of what Arma's own squad does**, 42% in the first ten seconds, hits as often and loses one man fewer. The record said half the rounds, less than half the hits and deaths inside the noise.
- **What the playtest weighs is unchanged and sharper.** v1.29's squad, still standing in its alarm with three men already down in cover, hits the second ambush seven times as often and loses 2.7 men where the hand-back loses 3.9. It gains 205 m where the hand-back gains 481 m. The hand-back walks like Arma and is caught nearly like Arma.
- **The hidden-lull deficit does not exist.** The 232 against 124 rounds that the coordinator wanted settled before a merge came from a scene played after two others on the same ground. In fresh missions: 163 against 157.
- **A trap for every benchmark in which a squad walks into fire.** A scene played after another ambush on the same ground in one mission made plain squads turn back in 14 of 24 trials, against 0 of 504 in fresh missions. bCombat's squads do it too. `ab` chains a benchmark's scenes in one mission unless `--fresh-missions` is given. By the contributor's reading of the code, `bench_steady_travel`, `bench_cover_route` and `bench_launch_repeat` are the most exposed. Only `bench_combat_order` was measured.
- **`bench_contact`'s `vanilla_200m` and `bench_lull`'s `vanilla_180m_damage` cannot show bCombat beating Arma.** The west wins there with no mod at all. With bCombat's west in place of Arma's own on open ground at 200 m, 3.0 of four stay alive instead of 3.6 and hits fall from 17 to 13.9 for as many rounds. That agrees with the first-contact review and goes to the study of close contact.
- **Known since**: the squads do not turn back, they detour from the start, and the cause, reach and duration are [measured](#ground-that-has-seen-a-fight-the-cause-and-what-it-touches).

The corrections the study lists for master's documents are made, with their date, in the roadmap, [the overnight batch](overnight_batch.md) and two older records. Those on `claude/combat_handback` and `claude/fallback_scope` are for their branches.

### Ground that has seen a fight: the cause, and what it touches

`claude/used_ground` at `7c84aff`, handed back 24 December about 09:15. It contains master `4abf1a9`. Its study, probes and the correction to the page above are on master as research. Its change to the analysers is tooling and waits for the maintainer.

**The cause is Arma's, not the mod's.** Arma keeps for each side the places where it believes enemies are and plans that side's routes around them. An enemy deleted alive stays in that memory for the rest of the mission. The section above said squads turn back on contact. They do not: they leave their start on a wide detour before anyone sees an enemy.

- **What makes it**: a side that knew an enemy there. Not fire, bodies, objects, the old group or bCombat's state. Two known enemies who never fired are enough.
- **What releases it**: a living soldier who knows the enemy learns that he is dead, or captive. If nobody is left to learn it, it stays.
- **Reach**: up to 600 m to either side and none at 750 m. Along the route there is no safe distance short of not crossing the place. Unchanged after 30 minutes.
- **Resets**: nothing works once the soldiers are gone. Before the deletion one does: one captive soldier a side is told of the other side, everybody else dies, 10 to 15 s pass, then all are deleted.

**Recounted by the coordinator** with an own reader of the walk lines in every mission log of the probe (`tmp/ug_review/recount.py`), a route counting as bent when it leaves the straight line by more than 28 m:

| First scene, then every soldier deleted | No mod | bCombat |
| --- | ---: | ---: |
| Nobody there, 18 missions an arm | 0 of 282 | 0 of 282 |
| Full fight, on the old ground, 18 missions | 59 of 66 | 57 of 66 |
| Two enemies known, no shot fired, on the old ground, 21 missions | 73 of 75 | 69 of 75 |
| The enemies made captive first | 0 of 36 | 0 of 36 |
| The squad forgets every enemy first | 21 of 36 | 24 of 36 |
| Bodies left lying | 17 of 36 | 14 of 36 |
| Walkers of a third side that had met nobody | 0 of 48 | 0 of 48 |

The rows that map one to one onto his table are his to the digit. His pooled rows hold more lanes and say the same. Hygiene scan and `git diff --check` clean. Not recounted: the reach, the 30 minutes and the benchmarks chained against fresh.

**What it touches in the benchmarks**, his measurement on `956b3c3`, at least eight missions an arm and scene: little. One of 25 later scenes had bent routes, `bench_launch_repeat/renewed_isolated`, 9 of 24 leaders against none fresh. Two more differ from the mission's first seconds and not from the ground, and `bench_opening` is shifted by about a second by the scene before it. By his reading of the records no merged decision needs to be reopened, because both builds of a comparison always shared a chain. Distances from `renewed_isolated` should not be quoted.

**What it touches in the test suite** is inferred and not shown. The suite's cleanup deletes soldiers alive, so a later test on the same ground meets the same memory. `test_attack_codex` fits: it waits for the engine's own `ATTACK` and fails when earlier tests of its mission used its ground. Moving a test 750 m from its neighbours is cheaper than a reset in the cleanup.

**The tool change**: the analysers state whether a run chained scenes or gave each a fresh mission, from `plan.json`, so for old runs too, and refuse to pool the two kinds. It conflicts with `claude/bench_shipped_defaults` in four files, both sides to be kept. His suites failed five different tests in two runs, each of which passed 4 of 4 alone, and nothing under `addons/` or the harness changed.

**For the maintainer**: should `ab` give every scene a fresh mission by default? One full repeat goes from 30 to 41 minutes at `-j 8`. He recommends yes, with ten quiet seconds before the first scene, and the coordinator agrees: the cost is a third and nobody has to remember the trap. New runs could then not be pooled with old chained ones.

**For mission makers** it is a fact worth a line in the README if the maintainer wants one: a squad sent across ground where its side met enemies that a script later deleted alive will walk round it, up to 600 m wide, with or without the mod.

## Two contact postures: one earns a playtest, one stops

`claude/contact_posture` at `883316b`, handed back 24 December about 03:35. It contains master `710a18a` and the whole of `claude/first_contact_review`. Not merged. Both settings are off by default.

**What it builds**, from the first-contact review, each behind an experimental setting under Cover & Stance:

- **Fight From Cover.** A soldier holding cover without a view may rise and fire while rounds are still coming in, where today he waits for a lull that steady fire never gives. It is the existing comparison of options with the pressure as the cost of rising. Heavy suppression or a recent hit keeps him down, he rests a few seconds between rises, and a kneeling soldier with a shot stays up for at most 8 s at a stretch.
- **Look Before Lying Down.** The first close round after a quiet spell gives a soldier who is up six seconds on one knee before he goes flat. A hit, a round within a metre, heavy suppression or a blocked view puts him down.

**Recounted by the coordinator.** His own script (`tmp/ov/coord_check/fc_post.py`) reads the raw event lines, leaves out missions that lost their frame rate by the rule written beforehand, and pairs each arm with shipped inside each mission. **Every cell of the table below equals the contributor's**, means and standard errors. The criteria were committed in `04672d8` before the panels ran.

Difference from bCombat as shipped, ± one standard error over missions, first 60 s unless noted:

| Scene | Measure | Shipped | Fight | Look | Reactive Cover off | Arma's handling |
| --- | --- | ---: | --- | --- | --- | --- |
| 200 m, low walls, YELLOW, 83 missions | Kills of 3 | 1.93 | **+0.39 ±0.08** | +0.13 ±0.08 | +0.73 ±0.08 | +0.77 ±0.08 |
| | Deaths a soldier | 0.22 | −0.05 ±0.01 | −0.01 ±0.02 | −0.03 ±0.01 | +0.01 ±0.02 |
| The same in RED, 41 missions | Kills | 1.85 | +0.30 ±0.13 | +0.12 ±0.15 | +0.80 ±0.13 | +0.91 ±0.10 |
| Enemy cannot be killed, 20 s, 40 missions | Deaths | 0.14 | −0.02 ±0.01 | −0.01 ±0.01 | +0.06 ±0.01 | +0.10 ±0.02 |
| 80 m, 32 missions | Kills | 2.04 | +0.33 ±0.12 | −0.25 ±0.14 | +0.24 ±0.15 | +0.80 ±0.12 |
| | Deaths | 0.55 | −0.10 ±0.03 | +0.04 ±0.04 | −0.07 ±0.04 | −0.25 ±0.04 |
| 200 m, open ground, 32 missions | Kills | 2.52 | −0.04 ±0.10 | +0.21 ±0.10 | −0.07 ±0.11 | +0.31 ±0.07 |
| | Deaths | 0.26 | −0.01 ±0.02 | −0.05 ±0.03 | +0.01 ±0.02 | −0.05 ±0.03 |

- **Fight From Cover wins back about half of what Reactive Cover costs, and costs no lives.** It clears its mark of +0.36 kills only just, and the higher mark of +0.5 is not reached. It keeps the whole of bCombat's saving in the first twenty seconds. It holds at 80 m, where it also saves lives. On open ground it does nothing, as expected: nobody there is in a hold.
- **Look Before Lying Down does not earn its place.** Nothing at 200 m with cover, the wrong way at 80 m, and +0.21 on open ground against the +0.3 asked for.
- **No difference between RED and YELLOW**, so no mode switch.
- **In 24 against 24** with both on, 20 pairs, the contributor reports no script error and everything within the control's spread. Not recounted.
- **The read of the code.** With both settings off every new path returns at once, so shipped behaviour is unchanged apart from one cheap call a second for a suppressed soldier. The rise is decided by the same utility comparison as every other opening, through the existing owner.

- **The suite on the tip**, both settings off as shipped: `hemtt check`, `hemtt build --no-bin` and the self-test pass. Full suite with a Headless Client **96 of 97, no script error, `test_hc_locality` passed**. The one failure is `test_attack_codex` on its fixture's own precondition, "native engagement present": Arma's attack order did not arise within 16 s. It ran as the 24th test of its mission on ground two earlier tests had used. Alone it passed 16 of 16 missions on the branch and 16 of 16 on master at the same moment, so it is put down to the suite's conditions and added to the list of tests that fail by turns.

**Not checked.** Nobody has played either. Taller cover, a moving enemy, night, machine guns and a Headless Client are not measured. A gap the contributor names: a soldier who stood up and then finds one knee is enough goes flat for 1 to 4 s instead of firing from the knee.

**A caution found afterwards, 24 December about 04:15: the panels fought three waves a mission on ground 60 m apart.** The contributor's next check found that later waves there fall into [the trap of ground that has seen a fight](#the-combat-hand-back-against-armas-own-soldier): at 80 m shipped bCombat's kills rise from 1.62 in the first wave to 2.42 in the third while Arma's stay level. The coordinator recounted both lethal panels by wave with the same script (`tmp/ov/coord_check/fc_post_wave.py`). Difference from shipped, first waves only:

| First waves only | Fight: kills | Fight: deaths | Look: kills | Look: deaths | Arma's handling: kills | Deaths |
| --- | --- | --- | --- | --- | --- | --- |
| 200 m, low walls, 83 missions | +0.30 ±0.13 | −0.03 ±0.02 | −0.09 ±0.15 | +0.03 ±0.03 | +0.72 ±0.11 | −0.02 ±0.03 |
| 80 m, 32 missions | **+0.77 ±0.23** | **−0.20 ±0.05** | **−0.97 ±0.27** | **+0.23 ±0.05** | +1.28 ±0.19 | −0.40 ±0.06 |

At 200 m the second and third waves gave Fight +0.35 ±0.14 and +0.51 ±0.13. So on fresh ground **Fight From Cover is below its mark at 200 m and well above it at 80 m, where it also saves a fifth of a life a soldier. Look Before Lying Down is harmful at 80 m.** Both verdicts stand, the second more firmly. The gap to Arma's handling at 80 m is larger than the table above says: 1.28 kills and 0.40 of each soldier's life. The contributor's new panels fight one wave a mission and will confirm Fight at both ranges.

**Withdrawn, 24 December about 09:50.** The 80 m row above mixes each arm with the fields it stood on, and neither bold verdict in it holds. The clean figures are in [the close-contact review](#at-80-m-bcombat-takes-the-soldier-off-his-shot-the-study-and-its-prototype-under-review): Fight From Cover +0.13 ±0.10 kills at 80 m and +0.31 ±0.08 at 200 m, Look Before Lying Down +0.34 ±0.14 at 80 m, the gap to Arma's handling 1.02 ±0.07 kills and 0.27 ±0.02 of a life.

**A finding that matters more than either prototype.** At 80 m bCombat as shipped loses 0.80 kills of three **and 0.25 more of each soldier's life** against Arma's own danger handling: 0.55 deaths a soldier against 0.30. *(On the larger panels of the [study by arms](../research/close_contact.md): 1.02 ±0.07 kills and 0.27 ±0.02 of a life, 0.60 deaths against 0.33.)* Reactive Cover explains under a third of either. It is the first scene in which shipped bCombat gets its own soldiers killed, at the range where fights in villages and woods are decided. A study of it by arms is the next task for this contributor (`claude/close_contact`).

**For the maintainer.** Play Fight From Cover: addon options, Cover & Stance, *Experimental: Fight From Cover*, with Reactive Cover and Initiative in Lulls on. An AI-led squad of six in YELLOW crossing towards low walls, three riflemen 150 to 250 m behind them, then 80 to 100 m, then a village. It works if a pinned soldier waits a few seconds, takes a knee, fires for up to 8 s and goes down, and the fight ends sooner. It has gone wrong if he bobs every second or two, the whole wall rises together, he rises into machine-gun fire or within 5 s of a hit, or the squad sticks at the wall longer than with the setting off. **A merge has to be a squash**: one commit of the first-contact study in the branch's history carries a private path.

## At 80 m bCombat takes the soldier off his shot: the study and its prototype under review

`claude/close_contact` at `ccc4b50`, handed back 24 December about 09:45. Cut from `claude/contact_posture` at `883316b`, so it carries that branch's two settings too. Not merged. The study is `docs/research/close_contact.md` on the branch, the prototype's record `docs/plans/answer_close_fire.md`.

**The finding.** A squad of six walks into three ambushers 80 m away, with a low barrier 6 m in front of every soldier. In the first ten seconds shipped bCombat takes the soldier off a shot he already has, by two orders: the run to the barrier and the order to lie flat. Either alone costs little, because the other takes its place. Without both the squad fights as well as under Arma's own handling.

- **The run is not sound at that range.** It costs 2.5 s and 0.75 hits and brings 0.05 rounds. The same time on one knee brings four rounds for 0.33 hits. 48% of the shipped dead died on a run.
- **He leaves before he knows.** 71% of the runs in the first two seconds begin before he has found the shooter, and 96% of soldiers have found him two seconds after the first close round.
- **bCombat's own fire task helps**: without it a squad kills 0.34 ±0.11 fewer. The `doTarget` form of `claude/fire_order_release` does as well as `doFire` here.
- **At 80 m nothing else acts.** With every bCombat reaction off the squad equals Arma's handling.

**The prototype**, *Experimental: Answer Close Fire* (`bcombat_allow_answer_fire`, off by default). The shot in hand becomes one more option in the cover decision the soldier already makes, worth most up to 100 m and nothing from 150 m.

- **It exists only while the shot does**: an enemy he has found himself, in view from his present stance, muzzle clear, no comrade in the line, a weapon with rounds, leave to fire, suppression of 60 at most.
- **The first close round gives him two seconds** to find the shooter before the old decision returns.
- **While the shot is worth anything he is not laid flat** either.
- **It gives no command of its own**, and reads only what the soldier has perceived.

**Recounted by the coordinator** with an own reader over the raw logs (`tmp/cc_review/recount.py`, `tf.py`). Differences from shipped, by mission, ± one standard error. Kills are of three ambushers.

| Panel | Squad | Kills | Deaths a soldier |
| --- | --- | --- | --- |
| 80 m, 320 missions | Shipped | 1.78 | 0.60 |
| | Arma's handling | +1.02 ±0.07 | −0.27 ±0.02 |
| | Every bCombat reaction off (192) | +1.09 ±0.09 | −0.27 ±0.02 |
| | No run to cover (128) | +0.45 ±0.15 | −0.06 ±0.04 |
| | No stance orders (128) | −0.22 ±0.15 | −0.01 ±0.04 |
| | Neither (64) | +0.86 ±0.15 | −0.26 ±0.05 |
| 80 m, the prototype, 224 missions | Answer Close Fire | +0.75 ±0.08 | −0.20 ±0.02 |
| | the planned 128 of them | +0.91 ±0.09 | −0.25 ±0.03 |
| | the 96 later ones | +0.54 ±0.15 | −0.15 ±0.04 |
| | Arma's handling | +0.76 ±0.09 | −0.22 ±0.02 |
| | with Fight From Cover as well (128) | +0.59 ±0.12 | −0.17 ±0.03 |
| 200 m, 128 missions | Answer Close Fire | +0.02 ±0.11 | +0.01 ±0.02 |
| | the same without its limit of range | +0.72 ±0.10 | −0.01 ±0.02 |
| | Arma's handling | +0.68 ±0.11 | +0.07 ±0.03 |

- **Every row is his figure to the last digit.** His control holds: the two shipped squads of a mission differ by +0.05 ±0.11 kills in my pairing.
- **24 against 24, 40 pairs with the setting on**: attackers alive at the end +0.02 ±0.04, defenders −0.04 ±0.03, against −0.01 ±0.02 and +0.03 ±0.02 for the same build beside itself. Attacks that lost more than half their men: 2 with the setting, 4 without, of 40.
- **Without the limit of range, 20 pairs**: 3.4 ±1.3 more attackers dead of 24 and 0.14 ±0.05 fewer alive. So the limit stays, as he concluded.
- **The diff under `addons/`** read in full, about 110 lines. With the setting off every new path returns at once.
- **Hygiene scan and `git diff --check`** clean. The history below `883316b` carries a private path, so a merge has to be a squash.
- **It merges into master without conflict**, and into the reviewed branches with conflicts in the changelog, the research index, the test weights and the written shard plan.
- **Not recounted**: the tables of the mechanism, the four other scenes at 80 m, the enemy who takes no damage, 300 m, and his suite (97 of 98, `test_cover_launch_waypoints`).

**The coordinator's earlier first-wave reading is withdrawn.** [The caution of 04:15](#two-contact-postures-one-earns-a-playtest-one-stops) read the three-wave panels by their first waves. At 80 m the nine fields of that scene are not equal: the middle column kills 0.30 ±0.03 fewer whatever the arm. The old panels rotated arms by three fields, so in first waves Look Before Lying Down always stood on the middle column, Arma's handling on the best one and shipped never on it. I checked the old logs: it is so in all 32 missions. The clean figures, one wave a mission and every arm on every field:

| | Fight From Cover: kills | Deaths | Look Before Lying Down: kills | Deaths |
| --- | --- | --- | --- | --- |
| 80 m, 256 and 128 missions | +0.13 ±0.10 | −0.04 ±0.03 | +0.34 ±0.14 | −0.07 ±0.04 |
| 200 m, 256 missions | +0.31 ±0.08 | −0.04 ±0.02 | not run | |

- **Fight From Cover's gain at 80 m is not shown.** At 200 m it is real and just under its own mark of 0.36.
- **Look Before Lying Down is not harmful at 80 m.** It still misses its mark and stays stopped.
- **The gap to Arma's handling at 80 m** is 1.02 ±0.07 kills and 0.27 ±0.02 of a life, not 1.28 and 0.40.

**The coordinator's reading**

- **This is the round's most useful result for play.** It names why shipped bCombat does worse than Arma alone in a close ambush, in kills and in lives, and the prototype removes it inside the decision model: one more option in the same comparison, through the existing owner.
- **It makes bCombat equal to Arma there, not better.** At 200 m nothing changes: shipped bCombat still gives up 0.4 to 0.7 kills of three for 0.07 of a life.
- **Both sides have it**, so a close fight is decided sooner: in 24 against 24, 2.9 ±0.8 more of the 24 defenders are dead after a minute (his figure).
- **Two settings do not add up.** At 80 m this one with Fight From Cover does worse than alone, −0.31 ±0.11 kills. One run, cause unknown.
- **Its numbers are tuned on one scene family**: riflemen, daylight, open ground with walls.

**Recommendation**: a playtest of Answer Close Fire alone, ahead of Fight From Cover. If it plays well, squash-merge it switched off, and decide then whether it should be on by default, since it removes a measured loss in shipped behaviour. Before a merge decide whether Look Before Lying Down, which is stopped, should be taken out of the stack.

**Not checked by anyone**: a human playtest, night, machine guns, towns, a player's squad, a fight on a Headless Client, and what the new checks cost a frame.

**Open from it**

- **At 200 m, everything off beats Arma's handling** by 0.27 ±0.09 kills and 0.07 ±0.03 of a life. Something bCombat keeps running there helps. One panel.
- **The leader**: 54% of his own runs to cover kill him, a third of all deaths on a run.
- **A soldier called off in mid-run** is dead within ten seconds in 45% of cases, against 23% of those who reach their hold.
- **Why the middle column of fields loses at 80 m** is not known. Any panel on that scene must put every arm on every field.

## Rate of fire, not accuracy, is what a suppressed bCombat rifleman loses

The covering-fire contributor's recount of the fire-effect study's one case with hits counted, about 22:50. Barrier lanes at 50 to 200 m, 20 to 40 s under fire, 18 cells of four lanes, each against the no-fire control at its range. Brackets are 95% bootstrap intervals. Its statement, not recounted.

| Under close passes | Rounds, share of control | Hits a round, share | Hits, share | Part of the loss that is rounds |
| --- | --- | --- | --- | --- |
| bCombat, behind a low barrier | 0.34 (0.30 to 0.38) | 0.66 (0.55 to 0.75) | 0.22 (0.17 to 0.28) | 72% (65 to 79) |
| Plain Arma, in the open | 0.98 (0.97 to 0.99) | 0.83 (0.77 to 0.89) | 0.81 (0.75 to 0.87) | 12% (6 to 20) |

- The rows differ in cover as well as in build, so each is read against its own control.
- The rate falls mostly through posture: prone and hidden, a soldier fires 0.00 to 0.03 of control, and up and exposed still 0.44 to 0.62.
- The accuracy part is not split into its causes: bCombat's lowered aim, Arma's own suppression and firing while moving are all inside the 0.66.
- The skill fix's fights fit this and do not prove it. They exclude only a change above two fifths in hits a round, and the loss here is a third.
- **For covering fire**: it has to keep the enemy's head down, so it is being judged on his rounds fired and on passes at the runner. The burst at a remembered place now fires, about 9 rounds a crossing in the hidden scene, with no comparison yet.

## What aim buys on a range

[The study](../research/skill_hit_curve.md), from `claude/skill_hit_curve` at `f02249c`. Research only: a firing range in VR with no mods, a crouched rifleman firing single shots for 30 s at a standing man, 15 missions and 6,949 lanes.

**Recounted by the coordinator** with a reader of its own (`tmp/shc_review/recount.py`, outside git): all 24 cells of the main table reproduce, shooters and hits a round alike. The log does not carry a lane's range, which comes from the seeded schedule. Rounds fired in 30 s fall into four groups by range (62, 44, 27 and 18), which checks the schedule against the log. The spotting tables and the prediction for the fire-effect lanes were not recounted.

| Suppression level | Aim, normally 0.5 | Hits a round at 100 m, share of normal | At 200 m |
| ---: | ---: | --- | --- |
| 25 | 0.34 | 0.91 | 0.79 |
| 50 | 0.20 | 0.81 | 0.66 |
| 75 and above | 0.10, the floor | 0.78 | 0.52 |

**What it means**

- **bCombat's aim penalty is a modest cost.** At its floor it takes a fifth of a rifleman's hits a round at 100 m and half at 200 m. At 50 m it takes little.
- **It is a small part of what a suppressed rifleman loses.** On the fire-effect lanes his aim averaged about 0.40, which predicts 0.94 of normal hits a round. Arma's own suppression predicts 0.85, both together 0.81. Measured: 0.64. About half of the loss in hits a round has no named cause yet. The contributor has been reopened to log each shot's level, Arma's suppression, posture and time since the last change of posture on those lanes.
- **Arma's own suppression is the stronger lever by far.** Held at 0.5 it leaves 0.06 of normal hits a round at 100 m. bCombat's formula softens its own penalty as Arma's rises.
- **The skill fault's null result is explained.** Attackers at 0.22 in place of 0.50 keep 0.82 of their hits a round at 100 m and 0.68 at 200 m. Ten fights a side could show a change of two fifths.
- **`spotDistance` is a limit and not a delay.** A still, silent man is noticed out to 300 m at 0.5 and 260 m at the penalty's floor. A man who runs or fires was known to everyone out to 400 m at every value. So the spotting half of the penalty changes little in a firefight.
- **Difficulty moves every number.** At Veteran the floor costs more (0.65 of normal at 100 m against 0.78). What a typical server runs is not known.

**For the maintainer's decision** on whether suppression should cost aim at all: the penalty as built is neither the main thing a suppressed soldier loses nor nothing. Rounds not fired are three quarters of his loss, and posture is the suspect for the unexplained part of the rest. That points at the stance orders, which the first-contact review also found costly.

### The follow-up: his change of posture is the largest named cause

`claude/skill_hit_curve` at `43f8d23`, handed back 24 December about 01:40. Research and probes only, merged into master in `7669cfb`. The fire-effect lanes ran again with a row for every round: 228 lanes and 1,973 rounds under fire, 48 control lanes and 1,266 rounds, three missions.

**Recounted by the coordinator** from the raw rows with his own reader (`tmp/shc_review/recount2.py`): the lanes and rounds, the share of 0.60 of the control's hits a round, and the table below to every digit and count. The first round leaves 0.90 s after the change (median, 315 first rounds), and 41% of his rounds are among the first three after a change. The scheduled arms on plain Arma and the split into causes are the contributor's and are not recounted.

| Rounds fired crouched, by number since his stance last changed | 1st | 2nd | 3rd | 4th to 6th | 7th and later |
| --- | --- | --- | --- | --- | --- |
| Hits a round as a share of a crouched soldier nobody shoots at | **0.02** | 0.39 | 0.57 | 0.68 | 0.84 |
| Rounds | 265 | 229 | 211 | 451 | 698 |

- **He fires before the weapon is on the target.** The contributor's schedule on plain Arma, where a soldier crouches and lies down by turns and nobody shoots at him, gives 0.17 for the first round and 0.76 for the second: getting up from prone costs nearly the whole first round. From standing to one knee it costs about half of one.
- **The parts of the loss in hits a round**, the contributor's: bCombat's lowered aim 0.11, Arma's suppression 0.22, change of posture 0.36, unnamed 0.31. The unnamed part sits in later rounds fired with the weapon still swinging. Once it has settled nothing is left to explain.
- **The changes follow bCombat's stance orders**: 293 of the 315 first rounds were fired in the posture the order asked for. The control never changed stance.
- **With the stance orders off he fired nothing at all in this scene**: he lay down behind the barrier as Arma's soldier does and could not see over it, 0 rounds in 76 lanes. Here the orders are what lets him fire.
- **Its size in the whole**: posture's accuracy is about a tenth of all hits lost under fire. Rounds not fired are about two thirds.
- **A correction to the coordinator's brief.** It put the kills lost at 200 m in the first-contact review on the stance orders. By that review's own figures the blind hold cost 0.71 kills and the stance orders 0.09 to 0.19.

**What follows.** Each trip down and up wastes about one and a quarter rounds. That counts for both prototypes on `claude/contact_posture`, the crouch before lying down and the finished burst before dropping, and it is one more cost of changing stance often under fire. Whether a suppressed soldier should hold a stance once taken is a question for after those prototypes report.

## Covering fire at a remembered place closes negative

`claude/covering_fire_volume` at `349c9d6`, base `67a037c`. The contributor recommends against merging the behaviour and the coordinator agrees. [The study](../research/unseen_fire.md) and [the closing record](../research/closed_contact_prototypes.md#second-attempt-fire-at-a-remembered-place) are on master since `68fe7c0`. The behaviour, its two tests, `bench_covering_fire` and the plan stay on the branch.

**What was shown.** One command makes a rifleman fire steadily at a place where he sees nobody: `doSuppressiveFire` or `commandSuppressiveFire` given a position, about a round a second. bCombat can end it within 0.14 s. A settled rifleman without a view of the threat was made to cover a squadmate's run with it.

**Recounted by the coordinator** from the runs' rows with a script of its own (`tmp/cf_review/panel_recount.py`, outside git). Every cell of the hand-back's table reproduces. Mean per crossing with contact, 22 pairs of missions a scene:

| | 170 m, branch against master | Master against itself | 90 m, branch against master | Master against itself |
| --- | --- | --- | --- | --- |
| Covering rounds | 6.3 | 0 | 7.5 | 0 |
| Squad rounds close to the enemy | 7.2 to 11.8 (+5.8 SE) | +1.6 SE | 19.5 to 24.1 (+5.0 SE) | +0.9 SE |
| Enemy rounds | 27.7 to 24.4 (−1.8 SE, 13 of 22 pairs) | −1.4 SE | 27.7 to 24.2 (−3.0 SE, 18 of 22) | +0.3 SE |
| Near passes on the runner | 13.3 to 11.3 (−2.3 SE, 16 of 22) | −2.1 SE, 16 of 22 | 7.1 to 6.0 (−2.3 SE) | −0.5 SE |
| Hits on the runner | 2.9 to 2.5 (−1.2 SE) | −0.7 SE | 1.4 to 0.9 (−2.5 SE) | −0.4 SE |

- **More fire arrives and the runner is no safer by the rule set beforehand** (3 SE and 20 of 22 pairs). At 170 m the fall in near passes is the same size as between two copies of master. At 90 m the enemy fires an eighth less, which is suggestive and no more.
- **One covering round in about 2,200 passed 0.73 m from a squadmate**, while the shooter was probably still turning from his last target. The line-of-fire check does not watch that turn.
- **In 20 whole fights nobody used it.** The coordinator counted the logs: 12 covering bursts, all at an enemy in view, none at a remembered place. A settled soldier's line to the place he remembers mostly ends at his own cover.

**What it leaves on the table.** Read in master's code by the coordinator: `bcombat_fnc_suppress` on an enemy out of view gives `doWatch` and `suppressFor`, and the study's lanes show that pair firing a round or two and then nothing. That function is bCombat's return fire at a shooter nobody has seen and its suppressive burst. If it is silent in exactly the case it exists for, that is a fault in a shipped feature and not a new behaviour. The contributor has been reopened on `claude/unseen_suppress` to measure it through bCombat's own function and in fights, before anything is built.

## The burst at an enemy out of view: first check

`claude/unseen_suppress`, 24 December about 01:30, build `6ce9de3` with the shipped burst lengths of 1.5 s and 4 s. The contributor's measurements, not recounted. Nothing under `addons/` is changed.

- **Most bursts begin without a view**: 450 of 478 in eight 24 against 24 missions, 211 of 238 in eight first-contact missions at shipped settings.
- **In the large fights the unseen burst mostly does not fire**: 91% of 412 unseen rifle bursts fired no round, 0.11 rounds a burst. In first contact 49% were silent and a burst fired 1.01 rounds. Bursts are 1% and 4% of all rounds fired.
- **More than half are aimed into the soldier's own cover.** The line to the remembered place stops within 3 m of the shooter in 249 of the 450 and in 61 of the 211, and those are 96% to 97% silent.
- **On lanes**, 36 a cell: with knowledge 4 s old the burst gives 1.94 rounds in its first 1.5 s against 1.03 with no call, and 0.56 of them on the place. The fire task gives 0.33, with 31 of 36 lanes silent. At a shooter he has never seen, a soldier with three rounds passing close fired nothing in 24 lanes.
- **The position form of the command is too slow for the burst.** Its first round comes at a median of 1.7 s, so it fires 0.33 rounds in 1.5 s. A repair with it would need a burst of 3 to 4 s, and orders are lost for that time.
- **The cost of the silent bursts is small.** Bursts into a soldier's own cover last 0.41 s a soldier a minute in 24 against 24 and 0.45 s in first contact. One scenario, `hidden_120_lethal`, reaches 1.02 s. That is the most they can have held back.
- **A baseline for any later rule**: 10 of 97 rounds in unseen bursts already pass within 1.5 m of a friendly on master, by geometry alone.

**Decided by the coordinator.** No repair with the position command. The contributor then counted, with a watcher that changes no decision, how often a running burst was the only reason another choice was refused.

**Closed negative on 24 December about 02:10**, `claude/unseen_suppress` at `3dda4b6`, research and probes only, merged into master in `0dc6537` ([report](../research/unseen_suppress.md)). In 24 missions, bursts into a soldier's own cover held back 12 choices other than a further burst: 0.05 s a soldier a minute in 24 against 24 and 0.20 s in first contact, against a limit of 1 s set beforehand. **The silent burst is a wasted command that costs little, and it is not why soldiers stand still after taking cover.**

**Recounted by the coordinator** from the watcher's raw rows with his own reader (`tmp/us_review/recount.py`): in the two 24 against 24 runs 969 bursts, 928 without a view, 91% and 90% of unseen rifle bursts silent at 0.11 and 0.12 rounds a burst, 493 into his own cover of which 472 silent. The second first-contact run and `hidden_120_lethal` agree to the digit as well. The held-back choices come to 9 to 15 rows depending on how a row is matched to its burst, where the contributor counts 12: the conclusion does not turn on it. The lanes are not recounted.

**Left open, as leads and not as work**: the fire task fired less than doing nothing on lanes with knowledge four seconds old (0.33 rounds against 1.03), perhaps because it switches `AUTOTARGET` off. Bursts at an enemy in view were silent in 32 of 51, with an open line and the soldier often turned away. Neither has been looked at in a fight.

## The clock faults: two reproduce, one is something else

The contributor's first check on `claude/clock_margins`, 23 December about 22:10. Server without a client so far. Its measurements, not recounted.

- **Mission time gains exactly 100 ms in any longer frame**: 30 of 30 long frames of 0.12 to 1 s. `CBA_missionTime`, `serverTime` and `diag_tickTime` gain the whole length and nothing catches up afterwards. The audit had inferred this.
- **The cover retry is lost to one long frame.** At 30 fps, 120 of 120 retries acted with no long frame. With one frame of 0.2 s during the wait, 0 of 120 acted, and with 0.5 s, 0 of 120. Eight soldiers share each long frame, so the independent count is 15 an arm.
- **The landing review arrives before its own deadline** in 240 of 240 with a long frame, and then waits for the next sweep. It applies only after a voluntary move or a second position in one hold. Every other landing waits for the sweep by design.
- **Route answers are not lost the way the audit says.** In a clean lane at 30 fps, 0 of 160 walks went without an answer. Above about 33 fps the planner is deleted in the frame its request can be replaced, so no late answer exists.
- **The "9 in 120" has a source, and the audit cites the wrong one.** It is on `claude/route_planner_agent`, in `docs/research/movement_execution.md`: a planner that needed longer than its life of 0.15 s and five frames, in dense clutter and in towns, 9 of 120 at 30 fps and 4 of 120 at 62. The workpad of the overnight batch repeated the figure without that source. The contributor will measure it on master in ground that makes planning slow and write down the candidate, a longer minimum life in frames. No route fix tonight: that branch touches the same lines and waits for a playtest.
- **Not known**: how often a live server has a frame over 0.15 s.

The fixes under way: wake the retry and the landing review on mission time.

## The clock fixes under review

`claude/clock_margins` at `9dad491`, handed back 24 December about 01:15. Not merged: it changes what soldiers do, so it waits for the maintainer.

**What it changes.** Two waits in the mod. Both were judged by mission time and woken by `CBA_fnc_waitAndExecute`, which counts the whole of a long frame while mission time gains at most 100 ms of it. After one long frame the wake came before its own deadline and the decision was dropped.

- **The cover retry** (`lib/task.sqf`). A soldier whose run to cover is broken off by Arma's attack order looks for cover once more about 2 s later. It is now woken by `CBA_fnc_waitUntilAndExecute` on mission time, and the check no longer tests a window.
- **The landing review** (`lib/owner.sqf`). A soldier who has just moved to a second position weighs it against others within a second. The same change.
- With them: a rule in `addons/main/AGENTS.md` (judge a decision and wake it by the same clock), a test helper that injects one long frame, two tests, the changelog, the plan `docs/plans/clock_margins.md`, the frame-rate audit cleaned for the repository (`docs/research/frame_rate_audit.md`) and probes.

**Recounted by the coordinator.**

- **The diff.** Read in full. Every reader of the retry token on the branch tests only its presence or its identity, so the token's new form is safe. Hygiene scan of all nine commits and `git diff --check` clean.
- **The probes**, from the raw lines, on each of the four machines: with a long frame of 0.2 s or 0.5 s the retry acted in 0 of 120 on `67a037c` and 120 of 120 on the branch, and the review came early in 240 of 240 and then 0 of 240. Without a long frame the review came early in 2, 5 and 2 of 240 at ordinary frame rates and 36 of 240 at about 837 fps.
- **The two tests**, final versions: on the server at 30 fps the base fails both in 12 of 12 and the branch passes both in 12 of 12. With a Headless Client, 0 of 6 and 6 of 6. Earlier versions of the landing test also failed on the branch, as the plan says.
- **24 against 24** with master's own analyser, ten pairs a cap: the share of time in a sustained stop goes from 0.38 to 0.40 at 30 fps (95% interval −0.02 to +0.05) and stays at 0.40 at 60. Two copies of one build gave +0.00 and +0.03. The contributor's figures use the window after 20 s and are not recounted to the digit. Attackers reaching the objective are fewer with the branch at both caps (0.04 to 0.01 and 0.08 to 0.02), and the same-build control at 60 shows the same (0.05 to 0.02), so it is not evidence.
- **The suite.** Trial merge with master `d8aa46d` (`d54d12c` in `tmp/ov/merge_cm`). Two conflicts, the changelog and the probes' index, both sides kept. The written shard plan had to be regenerated for the two new tests, which a merge must repeat. `hemtt check`, `hemtt build --no-bin` and the self-test pass. Full suite with a Headless Client: **95 of 97, no script error, both new tests passed.** The failures are `test_hc_locality`, on the hand-back that returned after 9.2 s, and `test_attack_cover` K1.

**Not recounted:** `travel_ambush`, the counter runs and the route-answer counts.

**What the coordinator makes of it.** Both faults are real and the fixes are two lines each. The contributor claims no visible gain and is right not to: in four missions of 24 against 24 the two decisions came due three times. The fix matters where a server has long frames, and nobody has counted those on a live server. **Recommendation: merge.**

**The check on `test_attack_cover`.** Its K1 case is a cover move under Arma's attack order, close to what the branch changes, so the coordinator ran the test alone on the trial merge and on master at the same moment, 16 missions each. The rule was written first: the branch is suspect if it fails at least 4 more missions than master.

| | Missions failed, of 16 | With K1 failing | K2 | K3 |
| --- | ---: | ---: | ---: | ---: |
| Master `d8aa46d` with the clock fixes | 6 | 2 | 3 | 1 |
| Master `d8aa46d` | 4 | 2 | 2 | 1 |

Not suspect. K1 fails as often on master, and it is an explicit request, which schedules no retry. The test fails a quarter of its missions alone on master tonight, which goes to `claude/test_reliability`.

## The follower's bound ends at its count

The contributor's statement, 23 December about 21:25, not yet recounted. Limits were committed before the first run (`1ea366d`). The runs trace master `67a037c` and change no behaviour: 20 missions each on the panel scene at caps 30 and 60 (`ab1-9bc9f71e714d`, `ab1-e63eb89fafa3`) and in Sofia at 30 (`ab1-de3824691e63`). Candidates come from the mod's own geometry, protection, occupancy and reservation checks, searched to 55 m.

| Moment, lasting 4 s or more | Panel scene, cap 30 and 60 | Sofia |
| --- | --- | --- |
| Quiet hold with protected ground ahead, within 40 m of the man and of his leader | 1 of 249 and 0 of 224. The next belt of cover is about 48 m away | 48 of 100 |
| Standing free near the slot after 90 s, the same | 61 of 168 and 76 of 189. Within 25 m, 21% and 16% | 9 of 19 |
| How often a mission | Quiet holds 12.4 and 11.2. Late standing 8.4 and 9.4. Median 6 s each | 5.0 and 0.9 |

- **Why it stops.** One move to the nearest such place at every one of those moments would add walking worth 0.008 and 0.011 of follower time, and 0.004 in Sofia. If every second of those states became walking it is 0.025 and 0.033. The gap to v1.25 is about 0.08 and ten pairs resolve 0.05. A perfect version could not be shown to work on this measure.
- **What the ground loses to today.** In late standing on the panel scene, 17 of 61 and 20 of 76 places beat the worth of advancing in the voluntary position score, and only 9 and 12 of those have a contact recent enough for that comparison to run at all: 21 moves in 40 fights. Metres in the open and no shot from the new place decide the rest. The reactive cover score charges for coming closer to the threat (median −26) and for travel (−23 to −30).
- **The wider version** (55 m search, 50 m leash) finds ground in 63% of quiet holds and lifts the ceiling to about 0.06. It is a 48 m dash with 26 to 32 m in the open, out of cover he already has. The contributor does not recommend it and the coordinator agreed not to try it.

**What the coordinator takes from it.** The follower is not static because he refuses ground within his leash. On open ground there is none, and in a village the moments are few. The standing gap to v1.25 therefore lies where the late-stall study put it: followers who used to walk on toward the waypoint on a plan of their own. Asked for in the write-up: the finding in terms a player would see (moves a mission), the same breakdown for Sofia, the closer-to-threat charge written down precisely, and the leash named as deliberate.

## The framework guards reproduce, and one rule of the brief changes

The contributor's probe counts on its working tree, about 21:27. Both conflicts reproduce on `67a037c`.

- **The brief's rule would have left him running.** "A captive or animation-locked soldier gets no animation from bCombat" sounds right and is wrong: bCombat's run cycle goes on by itself when nothing replaces it. A bare captive ran 18 to 21 m, and a soldier under an `ANIM` lock 59 m in 20 s and was still running. The released build stops the bare captive in about 1.3 m, by playing its brake over whatever the framework played.
- **What it is building**: the dash ends at once with no animation. Half a second later one stop is played only if his body is still in bCombat's own run. Poses played with `playMoveNow`, `playActionNow` or the Surrender action then stand, 4 of 4 each, against 0 of 4 on `67a037c`. An unposed soldier stops within about 2.4 m.
- **What it gets wrong**: a pose sent about 0.3 s after the claim was lost in 2 of 4 runs, where `67a037c` keeps 4 of 4. The coordinator asked for the half second to be watched by animation events instead of sampled once, and for the trade to be stated if that cannot close it.
- **Also reproduced**: the prone drop under fire overrides a locked animation (6 of 6). A suppressed soldier who goes to the Headless Client and back stays prone or crouched with no suppression left (3 of 3). The second gets a commit of its own.

## The framework guards under review

`claude/framework_guards` at `da1e122`, four commits from `67a037c`. Its history carries no paths and `git diff --check` is clean. The code is about a hundred lines in six files of `addons/main/lib`. With it come two tests, the plan (`docs/plans/framework_guards.md`) and the framework study (`docs/research/framework_compatibility.md`), all on the branch.

**What it does**

- **One rule for the body.** A soldier who is captive, or whose `ANIM` a script has switched off, belongs to the mission (`bcombat_fnc_body_claimed`). A dash ends in the frame the claim is seen and plays nothing. Half a second later bCombat stops its own stride, only if no other animation has started. It listens for `AnimChanged` over that half second, as asked.
- **One rule for the features.** If `ANIM` became locked while a bCombat action held `MOVE`, `TARGET`, `AUTOTARGET` or `FSM` off, they are owed and not given back. They return once `ANIM` is free and no other action holds them. A soldier posed before the action began gets everything back at its end, as in 1.29.
- **Smaller changes.** A soldier with `ANIM` off is no longer sent to cover, which he could not walk to anyway, and is no longer thrown prone. A weak stance that suppression or a dash had asked for is released when the soldier comes back from another machine. 1.29 did this for a peek only.
- **No setting.** Yielding to the mission is not optional.

**Recounted by the coordinator** from the contributor's raw logs, with a reader of its own (`tmp/fg_review/pfw.py`, outside git):

| Claim | Recount |
| --- | --- |
| A surrender during a dash loses its pose on 1.29, 12 of 12, and gets its features back on | 12 of 12 and 12 of 12, in three arms of four. Without bCombat 0 of 16 lost. Standing still with bCombat 0 of 4 |
| A revive animation in mid-dash is broken off, 8 of 8 | 8 of 8, against 0 of 4 without bCombat |
| The table of late poses | Every cell reproduces: 1.29 loses 8 of 8 at 0 s and none later. The branch keeps all up to 0.3 s, then 9, 7, 4 and 4 of 10, and all from 0.55 s |
| An unposed soldier runs on 2.4 to 3.0 m, against 0.6 to 1.2 m | The same |
| `test_hc_framework_guards` fails on 1.29, 5 of 5, in the two stance cases | 5 of 5, and passes 5 of 5 on the branch in the same replay |
| Both new tests pass ten times of ten alone | 10 of 10 each |
| Two full suites, 92 of 93, no script errors | Both, and both fail `test_hc_locality` at the same check |

**What the coordinator weighed**

- **The blind spot has moved, not gone.** 1.29 loses every pose that comes with the claim, which is how every framework read sends it. The branch loses some poses that come 0.35 to 0.5 s after it. The engine shows nothing of an animation order until the body takes it up, so no script can close this. The trade is the right one.
- **The cost of the feature rule.** A mission that locks only `ANIM` on a soldier in the middle of a bCombat action, and wants him to keep targeting, finds `TARGET` and `AUTOTARGET` off until it unlocks `ANIM`. Ten of the eleven posing scripts the study read lock those features themselves, so this is the rarer mistake and it errs toward doing less.
- **A lock without `ANIM`** that arrives during an action is still lifted at its end. One flag has no owner, so this stays as documented.
- **Every animation bCombat plays** was checked against the guard: the dash and its brake, the forced prone and the rolls (through `can_reposition`). The lean's exit is not guarded. The lean is off by default and the plan says so.
- **A small point, not blocking**: the snapshot marks "no speed saved" with −2. A mission that had set a forced speed of −2 or lower would not get it back. −1 is the documented reset, so nothing is known to do this.

**`test_hc_locality` failed in both of the branch's full suites.** That check fails about one full run in six on any build today, so two of two would happen by chance about three times in a hundred. The contributor's replays speak against a cause in the change: alone the test passes 10 of 10 on the branch and 8 of 10 on 1.29, and with its shard replayed in order 5 of 5 and 4 of 5. The failing check depends on how late the group returns from the Headless Client, and `claude/test_reliability` is already moving that test's clock. The coordinator's own suite gives a third full run.

**Both fixes together.** The guards and the skill fix touch the same three files by adjacency only: the changelog, the probe index and the test lists of `run_tests.py`. Keeping both sides resolves each. On that merge (`926e7f5`, a scratch worktree) `hemtt check`, the build and the self-test pass.

**The change asked for is in.** The branch is at `d6de497`: the snapshot records with a flag whether a speed was saved, so no speed value has a special meaning. The contributor found that Arma reads a forced speed of −3 back as −1, so the old marker could not have been hit that way, and the change removes a dependence and no fault. On the merge with master and the skill fix (`22ab0f9`) the coordinator's targeted run passed 7 of 7 with no script errors: `test_framework_guards`, `test_ai_locks`, `test_fire_pause`, `test_fire_pause_ownership`, `test_c3_hop_guards`, `test_skill_baseline` and `test_suppression_fsm`.

**The full suite on the merge fails the same check a third time.** `926e7f5`, `--hc -j 4`, 00:12 on 24 December: 94 of 95, no script errors, and `test_hc_locality` failed at "new destination and real progress", as in both of the contributor's suites. Three of three is no longer chance at a rate of one in six. What the logs show so far:

- **The signature is the one 1.29 shows too.** The group is back from the Headless Client 9.3 to 9.5 s after the cover hold's cap. The soldier holds a `MOVE` to the right point, planned by his leader, kneels and does not walk for the ten seconds the check allows.
- **A fast return passes.** The return is either at once or about nine seconds late, with nothing between: 0.3 s after the cap, or 9.3 to 9.5 s. In the contributor's saved logs and the three suites, 25 missions had the group back at once and 24 passed, on both builds. Eight had it back late and five failed. Alone, the test saw a late return in 5 of 20 missions, 2 of 10 on the branch and 3 of 10 on 1.29.
- **So the question is whether the branch makes the late return more frequent**, by its code or by its new Headless Client test earlier in the same mission. The contributor's replays say no (10 of 10 alone, 5 of 5 with the shard in order), the three suites say yes.

### The three-arm replay: the branch does not make the late return more frequent

Three arms at the same moment, each replaying the failing suite's first shard in its order with a Headless Client, ten missions an arm (`tmp/fg_review/arms.sh`, criteria written before the run, 00:18 to 00:52 on 24 December).

| Arm | Group back late, of 10 | Hand-back check failed |
| --- | ---: | ---: |
| A: master, the guards and the skill fix, with the guards' new Headless Client test | 1 | 1 |
| B: the same build without that test | 3 | 3 |
| C: master and the skill fix, no guards | 1 | 1 |

- **By the rule written beforehand, neither the code nor the new test is the cause.** The test would have been it with four more late returns in A than in C, the code with the same in both A and B.
- **The check fails exactly when the return is late**: 5 of 5 late returns failed and 0 of 25 prompt ones. The return time has two values and nothing between, 0.3 s and 9.3 to 9.4 s.
- **Over everything counted tonight** the group came back late in 9 of 39 missions on builds with the guards and 4 of 25 without. Three of three in the full suites was the unlucky end of that.
- **Why it is late, and why the soldier then stands**, by `claude/test_reliability`, not recounted: a late return goes with the soldier's danger handling reporting an enemy on the client just before the group is asked back (16 of 17 against 0 of 43), and the stand under a `MOVE` appears with bCombat switched off as well. The engine's rule is not known.
- **Other failures in the 30 missions**, none of them new: `test_hc_cover_launch` 1, 2 and 4 times, `test_halt_position` twice in C, and one `test_hc_locality` failure at another check (a fire bearing) in A.

**With the repaired check the full suite passes.** `22ab0f9` (master, the guards at `d6de497`, the skill fix) with `expiry_fixture.sqf` and `handback_trace.sqf` taken from `claude/test_reliability` at `c750b0f`: 95 of 95, no script errors, `test_hc_locality` passed, 00:40. The return was prompt in that run, so it shows that nothing else fails, not that the repaired check survives a late return. The repair itself arrives with that branch's own review.

**Merged on 24 December in `b1ae7f1`**, a normal merge, after the maintainer approved it. Four conflicts by adjacency (changelog, two research indexes, the test lists), both sides kept. The guards' files equal the trial merge `22ab0f9` that was tested, and the merged mod differs from it only by the cap on route shortening. On master `hemtt check`, the build and the self-test pass, and a targeted run of eight tests passed with no script errors (`test_framework_guards`, `test_ai_locks`, both fire-pause tests, `test_c3_hop_guards`, `test_skill_baseline`, `test_suppression_fsm`, `test_steady_travel`). On master the suite will go on failing `test_hc_locality` about one run in six until the repaired check is in, with or without the guards. After the merge: the server checklist at the end of the framework study, with the real frameworks loaded. No automated run replaces it.

## The locality audit under review

`claude/locality_audit` at `71da0de`, four commits from `d8aa46d`, handed back 24 December about 04:15. Not merged: its fix changes `addons/`, so it waits for the maintainer. The record is `docs/plans/locality_audit.md` on the branch.

**What it holds**

- **A table of everything bCombat puts on a soldier**, 21 rows: where each state lives, what happens to it when he leaves for another machine, what the new owner sees and what comes back with him. Most rows are probed between a dedicated server and one Headless Client, in both directions, and again with bCombat's `Local` handler taken out to show the engine alone.
- **One fault, fixed.** bCombat ends its own watch in two places: after the look that closes a peek, and at the end of a cover walk by `moveTo`. Both cleanups run when the soldier leaves, find him remote and skip the command. A `doWatch` belongs to the machine that gave it, so the point came back with him and he faced it for good. `bcombat_fnc_watch_release` (`lib/unit.sqf`, eleven lines) now ends both. For a remote soldier it leaves a note on the machine he left, and the `Local` handler settles the note when he returns. A watch without one of bCombat's two marks is left alone, so a mission's own watch still comes back.
- **The three cases that started the audit are not bCombat faults.** The danger fallback's speed cap is released by the danger FSM in the frame after the soldier returns. A burst cut by a transfer leaves nothing locked. A strong `setUnitPos` is lost by the engine, with or without bCombat.
- **A fault that needs no transfer**: the fire task's `doFire` overrides hold fire. It is described on the branch and fixed on `claude/fire_order_release`.

**Recounted by the coordinator**

- **The diff under `addons/`** read in full: the new function, one line in the `Local` handler placed before the exit for a switched-off mod, so the note is settled even then, and the two cleanups that now call it. Hygiene scan of all commits and `git diff --check` clean.
- **The new test cases**, from his raw outputs: on the base `test_hc_framework_guards` fails 10 of 10, each time at W1 and W2 with the soldier 30 degrees off the old point, which is where an idle soldier stops turning. On the branch 10 of 10 pass, with 120, 120 and 30 degrees for the peek, the cover walk and the mission's own watch.
- **The bare watch**, with the coordinator's own reader over the three logs of the states probe (`tmp/la_review/recount.py`): 22 of 22 soldiers who left the server faced within 45 degrees of the watched point after their return, and all 22 were more than 45 degrees off it while away. 11 of them ran without bCombat's handler. With the 5 of the orders probe that is his 27 of 27.
- **`test_hc_locality` alone, base and branch in turn**: base 14 passed, 2 failed and 4 skipped for a late client. Branch 16 of 20, at the checks he names. The late return is the known one.
- **A trial merge with master** (`9a69527` in `tmp/ov/merge_la`): one conflict, the probes' index, both sides kept. `hemtt check`, `hemtt build --no-bin` and the self-test pass.
- **Not recounted**: the other rows of the table, the 25 of 25 for the fallback's pause and the hold-fire counts.

**What stays open**

- **A soldier who returns with a target assigned** loses the note and keeps the watch. The guard is the one master had. Whether the old point shows again once the target is gone is not measured. It is small.
- **A new owner without bCombat does not give a lowered skill back**, and a player who takes over a suppressed soldier is the same case. Read, not probed.
- **Only server and Headless Client were measured.** A player's own machine runs the same code.

**Recommendation**: merge. The fix is small, sits where the watch lives, and has a test that fails without it. Its contributor's suite passed 92 of 95 with no script errors and `test_hc_locality` passing, and the three that failed are tests that fail by turns on master. The branch is part of [the six-branch rehearsal](#the-reviewed-branches-together).

## The fire order that outlived hold fire, under review

`claude/fire_order_release` at `19de933`, handed back 24 December about 05:35. It contains master `c03b61f`. Not merged: it changes what soldiers do, so it waits for the maintainer. The record is `docs/plans/fire_order_release.md` on the branch.

**The fault.** bCombat's fire task gave the soldier `doFire`. The engine lets an explicit `doFire` outrank hold fire until the target dies. A soldier whose squad was then told to hold fire kept shooting at that enemy, and `bcombat_fnc_lof_cancel_fire_order`, which was meant to take the order back, does not end a `doFire`. Present on v1.29. A player meets it when he orders his squad to hold fire in a firefight and some men go on shooting. A mission meets it when a script or a waypoint sets a hold-fire mode.

**The fix** is one line: the fire task gives `doTarget` where it gave `doFire`. An assigned target does not outrank hold fire, so nothing has to be taken back. bCombat then gives no `doFire` anywhere, and one on a soldier is the mission's or the player's. No setting, no helper object, no event handler.

**His counts**, soldiers who fired on after hold fire had settled, each in a lane of his own:

| Case | Master | Branch |
| --- | ---: | ---: |
| The group told BLUE, GREEN or WHITE | 18 of 18 | 0 of 18 |
| The soldier's own mode | 16 of 18 | 0 of 18 |
| A `FIREWEAPON` lock lifted under BLUE | 6 of 6 | 0 of 6 |
| The task over for 8 s, then BLUE | 8 of 8 | 0 of 8 |
| The enemy out of sight for 60 s, then back | 6 of 6 | 0 of 6 |
| A waypoint brings the mode | 6 of 6 | 0 of 6 |
| A friend blocked the lane and left, line-of-fire safety on | 16 of 16 | 0 of 16 |

Plain Arma does the same with a script's `doFire`, 18 of 18, and without any order nobody fires, 0 of 42. A mission's own `doFire` at the same enemy still stands under hold fire on the branch, 24 of 24.

**Recounted by the coordinator**

- **The diff under `addons/`** is that one line and its comment. On master it is the only `doFire` in the mod. Hygiene scan of all commits and `git diff --check` clean. The two existing tests it touches change a position and the wording of a message, no assertion.
- **The new test** from his raw outputs: on master `test_fire_order` fails with 15 or 16 rounds after hold fire in each of five lanes. On the branch it passed 10 of 10 repeats.
- **The 24 against 24 panel** with the coordinator's own reader over the per-soldier lines of all forty missions (`tmp/fo_review/recount.py`). His table comes out:

  | A soldier, ten mission pairs | Master → branch | Master → master, same moment |
  | --- | ---: | ---: |
  | Rounds | 26.9 → 26.6, −1% with an error of 6% | 29.1 → 30.0 |
  | Hits | 1.62 → 1.67, +3% with an error of 5% | 1.69 → 1.73 |

  The control's two sides are one PBO, and the trial's two differ, as they should.
- **A scratch merge with the six reviewed branches** (`ee5b1b5` in `tmp/ov/merge_seven`): one conflict, the written shard plan, regenerated. `hemtt check`, `hemtt build --no-bin` and the self-test pass.
- **Its full suite**, about 06:30: 99 of 99 on the default plan. 98 of 99 on the written plan, where `test_attack_codex` failed at "native engagement present". No script errors, and `test_hc_locality` passed in both. The failure is not put down to the fix. The regenerated plan put that test eighth in a mission whose earlier tests (`test_fallback_scope`, `test_peek_completion`, `test_lean`) had each used a cell of its ground, and the contributor had met the same thing with another neighbour: 3 of 6 beside `test_framework_guards` 500 m away, 6 of 6 once that test was moved, 8 of 8 on base and branch away from it. **The replay ran at 09:40 and names the cause**: `test_fallback_scope` alone, whose enemies stood 350 to 450 m from a lane of the attack test. With that test moved both suites pass 99 of 99. [The replay and the repair](#the-attack-tests-failure-under-the-written-plan-one-new-test-stood-on-its-ground).
- **Not recounted**: the lane counts above, the small fights and what ends a `doFire`.

**What stays open**

- **Soldiers standing in formation under RED: checked by the coordinator, and the fix holds.** In plain Arma lanes `doTarget` fired as soon and as often as `doFire` in every case but this one, 14.5 rounds against 23, and every fight he measured was YELLOW. The coordinator ran bCombat's real fire task in that lane on master and on the branch at the same moment, with his probe and an own reader (`tmp/fo_review/red.sh`, `red2.sh`, `red_pool.py`). The criterion was written first: suspect if the branch's median rounds fall below three quarters of master's in both rounds, or three fewer of twelve soldiers fire. Neither happened.

  | Lane, master → branch | Soldiers a build | Fired | Rounds in 28 s | Rounds in the first 5 s | First round, median |
  | --- | ---: | ---: | ---: | ---: | ---: |
  | Squad member, RED | 72 | 64 → 67 | 26.4 → 27.5 | 3.0 → 2.2 | 2.7 → 3.1 s |
  | Squad member, YELLOW | 72 | 70 → 67 | 26.6 → 25.7 | 3.0 → 2.5 | 2.8 → 2.9 s |
  | Lone soldier, RED | 24 | 24 → 24 | 30.8 → 33.0 | 7.0 → 6.7 | 0.13 → 0.73 s |
  | Lone soldier, YELLOW | 24 | 24 → 24 | 36.5 → 36.3 | 6.9 → 6.8 | 0.15 → 0.17 s |

  Over 28 s nothing differs, and as many soldiers fire. **Under RED the first round comes later with the fix**: by 0.3 s on the mean for a lone soldier and 0.9 s for a squad member, each at 2.7 to 2.8 standard errors, and the member fires 0.8 fewer rounds in his first five seconds, at 2.4. By ten seconds the gap is gone. Under YELLOW no gap shows. In the first twelve-soldier round 5 of 24 members under YELLOW did not fire on the branch against 1 of 24. That was not a written criterion, so it was tested on 48 new soldiers a build: 48 fired on the branch and 47 on master. It was chance.

  So the plain lane's gap of a third of the rounds is not there for bCombat's task. What is there is a slower opening under RED, indicated and not shown at three standard errors. It is the price of an order that hold fire can end, and the coordinator finds it worth paying. The maintainer should know it is there when he plays a squad under RED.
- **The line-of-fire lock.** With line-of-fire safety on, which is off by default, a soldier whose lane was blocked when his task ended keeps `FIREWEAPON` off for as long as hold fire lasts. It was built against the lingering `doFire`, is no longer needed and would silence a mission's own `doFire` in that state. `test_lof_safety_crossing` asserts it. Removing it is a small separate change.
- **Not checked by him**: a Headless Client, a change of machine, a player-led squad, a friend walking across the lane, terrain other than VR.

**Recommendation**: merge. The check under RED shows no loss of fire, and a first round that comes a little later. The fault breaks a rule the mod puts first, that hold fire is the mission's and the player's to give, and the repair removes an order where another design would have added one.

## The test repairs under review, and one fault they uncovered

`claude/test_reliability` at `a5bbf36`, handed back 24 December about 02:30. It contains master `8900e69`. Not merged: it changes the mod and the tests, so it waits for the maintainer.

**What it holds.**

- **Seven tests that failed by turns, each with its cause.** Six are fixtures: `test_hc_locality`'s hand-back check (the engine returns the group up to 9 or 18 s late), `test_initiative` (bCombat's own stance refresh raced the fixture), `test_cover_launch_waypoints` and `test_hc_cover_launch` (40 requests shared one frame's script time), `test_lean` (one lane stood on the edge of sight), `test_edge_response` (smoke left by `test_lean`) and `test_perception` (the squadmate had two frames in the open before he was locked). The harness now clears smoke still burning after each test.
- **One is a fault in the mod**, the K2 case of `test_attack_cover`. A soldier called off a run to cover while Arma's attack order holds him stops, and 4 to 8 s later walks on to the cover he gave up. If a mission's order arrived under the attack order, it was lost. The fix interrupts the attack order just before the stop, with the interruption and the guards bCombat already uses when a run starts, and gives no command at all when the order underneath is not bCombat's own. Three functions in `lib/task.sqf`, an optional argument in `lib/predicates.sqf` and a note in `lib/owner.sqf`. A script switch restores the old behaviour for a comparison. Plan `docs/plans/cover_leg_end.md`.
- **The late-orders study**, reviewed and corrected, and the suite-reliability record extended.

**Recounted by the coordinator.**

- **The diff under `addons/`** read in full. Hygiene scan of all commits and `git diff --check` clean.
- **K2**, from the test's own lines with his reader (`tmp/tr_review/k2.py`): on v1.29 with the corrected test 0 of 16 missions passed and 87 of 106 soldiers came within 6 m of the abandoned spot. On the branch 16 of 16 passed and 0 of 102 did, the nearest 7.6 m. On the merge with master 63 of 64 missions passed. The released test on v1.29 passed 8 of 16.
- **The fixtures add assertions and loosen none**: 62 to 65 in `test_initiative`, 48 to 53 in `test_attack_cover`, 32 to 33 in the hand-back fixture, the rest unchanged. The contributor broke the guarded behaviour in scratch builds and six of the tests failed as they should, which the coordinator did not repeat.
- **The suite, twice, on the tip**: `hemtt check`, `hemtt build --no-bin` and the self-test pass, and the written plan reports no problem. **Default plan 95 of 95 and written plan 95 of 95, no script error, `test_hc_locality` passed in both.** Master `d8aa46d` gave 92 and 90 of 95 an hour earlier under the same load. The contributor's own two runs on the merge were also 95 of 95.

**Not recounted:** the sixteen-mission tables of the other six tests, and the benchmarks.

**What it does not show.** No benchmark reaches the changed code: of 573 cover tasks that ended in the small attack, contact and advance fights, 25 ran under an attack order and none was called off. The fault is rare in fights of that size and only the test shows the fix. No human has played it.

**Still failing by turns**, by the contributor's count: `test_peek_arrival` on the Headless Client shard (8 of 19 missions), and once each `test_attack_cover`'s player-squad case, two checks of `test_hc_locality`, and `test_cover_launch_waypoints` when it runs late on the Headless Client shard.

**Found and not fixed, the more serious one.** The end of a cover hold can wipe a mission's order. While Arma's attack order covers a personal move order, bCombat's hand-back takes the soldier for one standing on bCombat's own stop, and its `doFollow` clears the order underneath. In `bench_attack_codex` 24 of 26 orders were lost when the hold ended after the order, against 6 of 205 when it ended before. It is on v1.29 too. It also explains that benchmark's `gain`, which depends on where the 3 s maintenance round falls and not on the build. A cover run that times out under an attack order walks on as well, 23 of 25. The contributor is reopened for both on a branch of its own.

**Recommendation: merge.** The suite goes from three to five failures a run to none, with reasons, and the one change to what soldiers do removes a walk nobody ordered.

## The end of a hold that kept a mission's order, under review

`claude/handback_keeps_order` at `80b7ebc`, handed back 24 December about 08:45. Cut from `claude/test_reliability` at `a5bbf36`, with master `30cfe51` merged in. Not merged: it changes what soldiers do in every fight. The record is `docs/plans/handback_keeps_order.md` on the branch.

**The fault.** A soldier holds cover while his squad attacks, and a mission sends him somewhere with a `doMove`. Under the engine's `ATTACK` that order does not show. When the hold ended, bCombat sent him back to his formation and the order was gone: 20 of 20 soldiers on `a5bbf36`, at each of five ends of a hold. On v1.29 too. A second loss needs no `ATTACK`: the end of an overwatch pause gave `doFollow` over an order in plain view.

**What the branch does**

- **The hand-back looks first.** `bcombat_fnc_task_rejoin` interrupts the `ATTACK` for one frame, as the cleanup of a called-off run already does on `claude/test_reliability`, and reads the command below. If it is not bCombat's own, it gives no command and drops its claim. Where the existing guards forbid the interruption (a player's squad, a waypoint that ties him, a mission lock, hold fire) he gets the old hand-back, 3 of 189 counted.
- **The overwatch pause** gives its `doFollow` only to a soldier with no command or already in formation. No interruption is involved.
- **A benchmark repaired**: `bench_attack_codex` gave its order between the hold's cap and the sweep that ends the hold, so its `gain` measured which came first. Nine earlier runs are named whose `gain` is in doubt. The coordinator read the three records that cite them. **One sentence on master rested on it**: the "later withdrawal gain 17.57 to 11.48 m" that [the Codex record](../plans/attack_tactical_authority_codex.md) lists as contrary evidence for its screened openings, now marked there. Its recommendation did not depend on it. The synthesis quotes the figure nowhere, and its three archived runs read −5.05, −1.34 and +5.75 m, which is what a figure set by the maintenance round would do. `cover_leg_end.md`, on `claude/test_reliability`, quotes it in two runs and explains it itself in the next paragraph. Three of the nine runs are archived nowhere and cited only there.
- **A switch**, the script global `bcombat_handback_keeps_order`, turns the first change off.

**His evidence that orders survive**: `test_handback_order`, six cases with an order, 120 of 120 soldiers walked to the ordered place in ten missions, where the old hand-back lost every one. In `bench_attack_codex` 14 of 32 orders were lost before and none after.

**The price, as he names it.** After the interruption the `ATTACK` often stays away for seconds. Two limits he had written beforehand were about that, and both were met: later than 4 s or never for 24 of 60 hand-backs in `bench_attack` and 29 of 33 in 24 against 24, and 0.03 less of a soldier's time under an `ATTACK`. No limit on rounds, ground or survivors was crossed. One scripted scene loses fire after a hand-back, 9.4 rounds in 10 s against 4.0.

**Recounted by the coordinator**

- **The diff under `addons/`** read in full, 53 lines in four files. One issuer as before, the mode written and restored inside one frame while the claim is held, the `ownMove` mark kept until the next `doStop` or the release. Hygiene scan of his commits and `git diff --check` clean.
- **The test**, from his raw outputs: ten missions passed on the branch. On the old code the first case fails, without the guards the player's squad case fails, and with the soldier's own `doMove` taken for a mission's the case for it fails.
- **Survivors in the large fights**, with the coordinator's own reader over the per-soldier lines (`tmp/hk_review/recount.py`), switch off against on and the control beside it:

  | Attackers alive at the end | Mission pairs | Switch off → on | Off → off, same moment |
  | --- | ---: | ---: | ---: |
  | Fights of 48 soldiers | 18 | 0.65 → 0.76, +0.10 with an error of 0.05 | 0.73 → 0.68, −0.05 with 0.07 |
  | Every fight of the run, 8 to 96 soldiers | 30 | 0.68 → 0.77, +0.09 with 0.04 | 0.69 → 0.69, 0.00 with 0.05 |

  His table has sixteen pairs and +0.10 with 0.06. Rounds a soldier are level in both, 22.7 → 23.0.
- **It merges into the seven reviewed branches** with conflicts in the changelog and the written shard plan only.
- **Not recounted**: the return times of the `ATTACK`, `bench_attack`, the count of hand-backs. No suite by the coordinator: the run queue is full of the contributors' panels. His were 96 of 96 on the written plan and 95 of 96 on the default one, with `test_peek_arrival` failing at a check that fails by turns on v1.29.

**The coordinator's reading differs from his in one point.** His limits treat every second without the engine's `ATTACK` as harm. The fights do not bear that out. No measure of fire, ground or lives got worse, and in the large fights more attackers lived, at two standard errors over thirty pairs. What a soldier does in those seconds is take up his squad's `MOVE` along its route, which is what a hand-back is for and what the maintainer has asked of squads. So the interruption may be a gain and not a price. Neither is shown: thirty pairs at two standard errors is a lead, and `bench_attack` leans the other way, 4.1 → 3.5 alive of six with an error of 0.4 beside a control of −0.3.

**Recommendation, in three parts**

- **The overwatch pause's fix and the benchmark's repair** (`32fd51a`, `385c56f`): merge. They cost nothing in a fight and each stands alone.
- **The hand-back that looks first**: a playtest before a merge, with the switch to compare. It changes the end of every hold under an `ATTACK`, 106 of 180 hand-backs in the small scenes and 83 of 1,177 in 24 against 24, for the sake of an order no counted fight gave. What to look for is in his record: attacks that lose heart, with men drifting back to the leader, or a man left standing in `STOP`.
- **Two measurements are owed before a merge**: the change together with `claude/fire_order_release`, since both alter how long a soldier stays under an `ATTACK`, and one panel at 60 frames a second.

**Still open after it**: the `doStop` on arrival, the `doStop` of a run that ends by itself and the line-of-fire sidestep can each take an order hidden under an `ATTACK`, and a mission's own `doStop` given there cannot be told from bCombat's. All four are listed in `docs/command_ownership.md` on the branch.

## The sweep, the route answers and the squad without a leader

`claude/sweep_and_routes` at `9d67a09`, handed back 24 December about 04:25. It contains master `956b3c3`. Not merged: two of its changes alter what soldiers do, so it waits for the maintainer.

**What it holds.** Two fixes, each with a test that fails on master, and three studies.

- **Route answers** (`lib/route.sqf`), two commits. *The handler*: master creates the route planner and adds the handler for his answer several lines later, from a scheduled script. A busy scheduler can stop the script in between and the answer finds no handler. Planner and handler are now created in one unscheduled go. *The planner's life*: a planner lives 20 frames and at least 0.15 s where he lived 5 frames and 0.15 s, and a request is replaced only when its planner is gone. Master asks again after 0.15 s, so a lost answer costs a soldier time and not his walk.
- **The second look at cover** (`lib/task.sqf`, one line and one constant). The rule that refuses a first look at an expiring hold as "late" now allows 1.5 s for the sweep's own length.
- **Studies**: the length of a maintenance sweep in a large fight, a squad whose leader has just died, and the turn before a hop beside an uneven load.

**Recounted by the coordinator.**

- **The diff under `addons/`** read in full. One place creates a route record, so the new key is always there. Hygiene scan of all commits and `git diff --check` clean.
- **The route panel**, from the raw rows with his reader (`tmp/sr_review/recount.py`), village and broken ground 24 against 24, eight missions an arm and cap, the branch beside three arms of master at the same moment:

  | | Branch | Master, three arms |
  | --- | --- | --- |
  | 30 fps: walks that waited 0.15 s or longer for their route | 16 of 121 (13%) | 112 of 382 (29%; 27%, 28% and 33%) |
  | 30 fps: walks that ended without an answer | 0 of 121 | 10 of 382 |
  | 30 fps: first planners never answered | 0 | 115 |
  | 60 fps: walks that waited 0.15 s or longer | 0 of 111 | 26 of 305 (9%) |
  | 60 fps: first planners never answered | 0 | 28 |

  Every count equals the contributor's. His denominators for the branch's first planners differ from the coordinator's (65 and 100 against 105 and 108) by how a first question is defined. The criterion was committed in `c28b4df` before the panel ran.
- **The sweep's length**, from the raw rows (`tmp/sr_review/sweep.py`): median 0.33 to 0.43 s at 30 fps and 0.16 to 0.18 s at 60, longest 1.49 s and 1.11 s, with more than 40 soldiers 0.44 to 0.56 s and 0.20 to 0.25 s. The contributor's table groups the same sweeps by scene and agrees.
- **Not recounted**: the split of a soldier's waiting into "not asked yet" and "asked and kept", the lanes, the dead-leader probes and the turn before a hop.
- **The suite**: the contributor's on its mod code, 94 of 95 with no script error and `test_hc_locality` passed, the failure `test_attack_cover`. The coordinator ran it as part of [the combined trial merge](#the-reviewed-branches-together).

**What the studies say.**

- **The sweep's pace is a small part of why soldiers stand**: 0.7 to 1.1 s a soldier minute, nearly all of it the 3 s clock and little of it the sweep's length. Candidates to change the pace were weighed and left, with the figures, in `docs/research/maintenance_sweep.md`.
- **Soldiers who were visited and still kept cost as much or more**: 0.8 to 1.9 s a soldier minute, on few men for a long time. Their leader is dead and not yet replaced (44 men in 16 missions, median 31 s at 30 fps, longest 93 s), or their leader is in a hold himself (94 men, median 7 s).
- **A squad whose leader has just died takes no order at all until Arma names another**, neither a move nor a stop: 0 of 320 lanes, and the order is lost, not late. In 32 fights that lasted up to 6 s for 48 of 90 squads, about 30 s for 18, and longer for 13, up to 63 s. bCombat's wait for the promotion is right.
- **A fault on master, found there and not fixed.** A cover move under a dead leader goes wrong: a soldier who reaches cover by a hop is not held and walks off, and one sent by `doMove` walks 25 to 35 m towards the dead man. In a probe 0 of 36 such walks were held against 33 of 36 with a living leader. In fights it is a little over one hold a fight.
- **What the engine does accept in that time**: `moveTo` moves a stopped man (48 of 53) and `disableAI "PATH"` holds a free one (3 of 3 in [the study's table](../research/leaderless_squad.md#results)).

**For the maintainer.**

- **Merge?** The coordinator recommends it. The handler fix alone is a plain correctness repair. The planner's longer life has one cost a mission maker could see: the hidden civilian that Arma's route planning puts on the spot can now stand for up to 20 frames where he stood for 5, so a "civilian present" trigger over a firefight can see him for longer. `claude/route_planner_agent`, which waits for a playtest, replaces that civilian, conflicts with this branch in `route.sqf`, and gains as much from the longer life. The plan says how to merge the two.
- **The squad without a leader is a design question.** The options: leave the wait as it is; while the leader is dead use only direct hops and hold the man by a lock of bCombat's own; let a man whose hold is over move by `moveTo`; or name a leader at once. The last one changes a group and was not tested. The contributor recommends the second if the fault is worth a change. The coordinator would first ask what a man without a leader should do at all, since the answer decides between the second and the third.

## The soldier without a leader: the prototype under review

`claude/leaderless_cover` at `b82db13`, handed back 24 December about 09:25. Cut from `claude/sweep_and_routes` at `9d67a09`. An experiment behind a script switch, not merged. The record is `docs/plans/leaderless_cover.md` on the branch.

**What it does.** While a squad's leader is dead and Arma has not named the next, no `doMove`, `doStop` or `doFollow` reaches its men. On master a soldier who hops into cover then walks off again, and one sent by order walks towards the dead man. With the switch `bcombat_leaderless_cover` at 1:

- **He gets to cover by hops alone**, up to three in a row, straight, round a corner or along a route. A running man is braked first. The refusal "leader is moving to cover" does not apply to a dead leader.
- **He is held there by a speed cap** of 0.01 through the snapshot the cover pause already uses, not by a lock of `PATH` or `MOVE`. So a mission's `PATH` lock is never touched, and he still turns and fires. With `MOVE` off 0 of 15 did.
- **When Arma names a leader** the cap becomes the ordinary `STOP` of a hold within a quarter of a second, and the hold ends by its usual rules. Under a new leader who is a player the cap goes and nothing is ordered.
- **Value 2** lets him rejoin at once. **Value 0** is master.

**A new engine fact from it**: after a hop Arma can set a man back onto his old path, 8 to 14 m in one frame, under every speed or `PATH` lock tried. One `setDestination` with `DoNotPlan` onto his own spot ends it: 0 of 24 jumped against 9 of 24.

**Recounted by the coordinator**

- **The diff under `addons/`** read in full: about 350 lines, most in `lib/owner.sqf` and the cover move of `lib/task.sqf`. One new function decides whether a squad is leaderless, and a squad under a player keeps master's rules. Hygiene scan and `git diff --check` clean.
- **The probe that showed the fault**, with an own reader over his logs: a soldier who hops into cover under a dead leader is at his spot when the next leader is named in 36 of 36 on the branch and 0 of 36 on the base, six runs each at 30 and 60 frames and on a Headless Client. With a living leader both builds hold him, 36 of 36. His record counts five runs, 30 of 30.
- **Sent by order with hops off**, nobody is held on either build, and he ends 16 to 21 m from his spot on the branch against 35 m on the base.
- **It merges into the reviewed branches** with conflicts in the changelog, the written shard plan and one test that two branches extend.
- **Not recounted**: the fights. No suite by the coordinator: his was 95 of 96 with `test_cover_launch_waypoints` failing, which fails 1 of 3 alone on both builds.

**The fights, his figures.** First contact at 80 m, new path minus two copies of the reference, per squad whose leader fell, 90% intervals:

| Missions | Deaths while leaderless and 5 s after | Deaths in the whole fight | Ambushers killed |
| --- | ---: | ---: | ---: |
| YELLOW, 64 | −0.23 (−0.44 to −0.03) | −0.34 (−0.61 to −0.07) | +0.18 (−0.04 to +0.39) |
| RED, 96 with the repeat | +0.03 (−0.12 to +0.18) | +0.24 (+0.02 to +0.45) | −0.19 (−0.36 to −0.01) |
| All 160 | −0.08 (−0.20 to +0.04) | +0.01 (−0.16 to +0.17) | −0.04 (−0.18 to +0.09) |

- **It is not shown to save lives.** YELLOW leans its way and RED leans against it, and his two identical references differ "significantly" in 5 of 70 comparisons, so one row proves little either way.
- **It runs often in a close fight**: 16% of cover moves at 80 m under YELLOW and 18% under RED are asked for under a dead leader, 2% at 200 m. The lock held a man 557 times in 160 missions, 1.7 s in the median and 31 s at most.
- **Nothing got worse** at 200 m or in 24 against 24.

**The coordinator's reading.** The prototype does what was asked: nobody leaves his cover to walk to where the leader fell. What it buys is how the fight looks, not who lives. It costs 350 lines in the cover move, which is the mod's most intricate part, a check five times a second for each held man, and a doubt under RED that 96 missions did not settle.

**Recommendation**: a playtest, not a merge. Walk a squad into close fire so that its leader falls first, with the switch at 1 and at 0. If the maintainer wants it, the RED doubt should be settled first with more missions, and it should merge after `claude/sweep_and_routes` and `claude/handback_keeps_order`, which touch the same functions.

**Not checked by him**: a human playtest, fights on a Headless Client, how often the new path runs in 24 against 24, frameworks that name leaders themselves, and a mission's `forceSpeed 0` given before the lock.

## Cover moves under Arma's attack order, and the wounded soldier's ten seconds: under review

Two branches from one contributor, handed back 24 December about 10:00. Both are cut from `claude/test_reliability` at `a5bbf36` with master merged in, so they merge after it. Neither is merged.

### `claude/cover_under_attack` at `b5a8d8f`: the walk is given again at once

**What he found** (`docs/research/cover_under_attack.md` on the branch). Arma's attack order has a destination of its own, about 115 m off and beyond the enemy. Mostly 0.2 to 0.9 s after bCombat's `moveTo` it takes the soldier's plan over. bCombat gave the `moveTo` again only 2 s or more later.

- **Of 70 soldiers whose plan left the spot in the first 3 s, 18 arrived.** Of the other 218, 211 did.
- **The test's fifth is no rate for fights.** There 25 of 2,569 cover moves, 1%, went by `moveTo` under an attack order and failed for another reason than death.
- **Those who arrive lose nothing**: 5.6 s for the move and 1.8 s standing, as without an attack order.

**The change**: about a dozen lines in the cover move. The `moveTo` goes out again as soon as the soldier's plan is more than 2.5 m off the spot. The old limits hold, eight times and 1.5 s apart. No new order and no new issuer. A script switch, on.

**Recounted by the coordinator** from the test's own line in each mission log (`tmp/cc_review/k1.py`), 16 missions an arm, all arms at the same moment:

| Arm | Arrived, first trial | As built |
| --- | ---: | ---: |
| Unchanged | 115 of 144 | 116 of 144 |
| Unchanged, second copy | 114 of 144 | 113 of 144 |
| `moveTo` again as soon as the plan leaves the spot | **138 of 144** | **142 of 144** |
| Attack order interrupted at every such leg, then `doMove` | 91 of 144 | not built |

- **Every count is his.** The code change is read in full, the hygiene scan and `git diff --check` are clean.
- **Not recounted**: the fights, where 77 of 92 survivors sent this way arrived against 194 of 249 (p 0.29), and the cost. He names two measures that went against the build in 24 against 24 from the eastern spawn only: attackers took 2.2 s longer to move on after cover and gave up 3.5 more cover moves a mission. 14 of 284 measures crossed his line, which is what chance gives.
- **His suite**: 95 of 95 with a Headless Client, no script error.
- **Conflicts** with the reviewed branches: the changelog, and `cover_leg_end.md` against `claude/handback_keeps_order`.

**The coordinator's reading.** A small repair of a rule that `claude/test_reliability` brings: a soldier sent to cover under an attack order now arrives 99 times in 100 on the test's lanes where 80 did. In fights it can change about one cover move in a hundred, and no gain shows there. The other remedy matters for later work: **interrupting the attack order to send him by `doMove` made it worse**, 63% arrived, because that walk gets 10 s where a `moveTo` gets 18.

**Recommendation**: merge it after `claude/test_reliability`. `test_attack_cover` then asks for six arrivals of nine and not four.

### `claude/wounded_cover_time` at `db73e28`: the trial did not pass, and it stays off

**What he found.** A soldier gets 10 s to reach cover. One with wounded legs walks at about 1 m/s, so cover farther than about 8 m is out of his reach.

- **106 of 445 cover moves by wounded soldiers ran out of time**, against 40 of 2,124 by whole ones. 81 of the 106 were still getting nearer.
- **Stopped in the open, 24 of 73 were dead within 20 s.** Of those who arrived from 8 m or more, 2 of 42.

**The prototype**: when the 10 s are up, a wounded soldier walks on while he keeps getting nearer, for 25 s at most, which is how long his spot is reserved. Script switch `bcombat_cover_wounded_walk_on`, off. It gives no order. `test_wounded_cover_time` covers it.

**Recounted by the coordinator** with an own reader over the mission logs (`tmp/cc_review/wct.py`). 24 against 24, all arms at the same moment. Counted is each wounded soldier whose cover move reached the old limit, from that moment on.

| Panel | Dead within 30 s: reference | Walks on | Dead within 60 s: reference | Walks on |
| --- | ---: | ---: | ---: | ---: |
| 1. Half the soldiers start with wounded legs, 30 fps, 48 missions | 510 of 1,024 (50%) | 217 of 477 (45%) | 707 (69%) | 292 (61%) |
| 2. The fight as it is, 24 missions | 76 of 180 (42%) | 37 of 76 (49%) | 111 (62%) | 48 (63%) |
| 3. As 1 at 60 fps, 24 missions | 260 of 494 (53%) | 98 of 267 (37%) | 341 (69%) | 163 (61%) |
| 4. Confirmation, as 1, 48 missions | 234 of 506 (46%) | 221 of 517 (43%) | 347 (69%) | 329 (64%) |

- **All four panels are his figures to the soldier.**
- **By the criteria written before each run it did not pass.** Panel 1 at 30 s: 4.3 points fewer dead, p 0.12. Panel 4 at 60 s: 4.9 points fewer, p 0.10.
- **Every wounded panel leans the same way**, and added up afterwards they give 7 points fewer dead. That sum was not planned and decides nothing.
- **The one panel of an ordinary fight shows no gain**, on 76 soldiers.
- **What it changes for certain**: wounded cover moves that arrive rise from 24% to about 41%, and he stands still in an enemy's view for 4.5 s of the next 30 instead of 7.5. He fires a little less.
- **His suite**: 95 of 96 three times, `test_attack_codex` each time. See [the replay](#the-attack-tests-failure-under-the-written-plan-one-new-test-stood-on-its-ground).

**The coordinator's reading.** He judged it by his own rule and against his own hope, which is the right call. The lean is steady enough to be worth one more run of about three times the size, with the measure fixed beforehand. **Not a merge.**

**A better question he raises and did not build**: the choice of cover never asks about the soldier's legs. 37% of the moves of soldiers already wounded went farther than 12 m. Pricing the way by his own pace belongs in the cover decision, where the other costs are.

## The reviewed branches together

A scratch merge of master `956b3c3` with `claude/fallback_scope`, `claude/clock_margins`, `claude/test_reliability` and `claude/sweep_and_routes`, in that order (`bab1b55` in `tmp/ov/merge_all`). The only conflicts are the changelog and the probes' index, both sides kept each time. The written shard plan is regenerated for the three tests it did not know. `hemtt check`, `hemtt build --no-bin` and the self-test pass.

**The full suite passes under both plans**, 24 December about 04:25: 98 of 98 on the default plan and 98 of 98 on the written one, no script errors, `test_hc_locality` passed in both. Not one of the tests that fail by turns on master failed, which is what the repairs on `claude/test_reliability` were for. Two runs prove little about tests that failed once in four to twenty missions. They do show that the four branches do not disturb each other.

**Order at the merge.** `claude/test_reliability` first, then `claude/fallback_scope`, `claude/clock_margins` and `claude/sweep_and_routes`. After the last, `python3 tools/run_tests.py shard-plan --write` for the three new tests.

**Six branches.** A second scratch merge adds `claude/locality_audit` and `claude/bench_shipped_defaults` (`51e53da` in `tmp/ov/merge_six`), with the same two conflicts and no other. `hemtt check`, `hemtt build --no-bin`, the self-test, the shard plan's check and the tests of the analyser and the teamfight tool pass.

**Its full suite fails one test under each plan, and neither failure is put down to the two added branches.** 97 of 98 on the default plan, with `test_contact_cover` failing ("Expected contact cover", no cover move started). 97 of 98 on the written plan, with `test_c3_hop_guards` failing at G8 ("no room to blend"). No script errors, and `test_hc_locality` passed in both. At each failure the host was 74 to 80% busy with the contributors' panels. No such figure exists for the four-branch run, which had no failure to log one.

The coordinator then ran both merges side by side at the same moment, the two tests and their two neighbours in one mission, sixteen missions an arm (`tmp/six_review/arms.sh`). The criterion was written before the run: an added branch is suspect if its arm fails a test in at least three more missions of sixteen.

| Test | Six branches `51e53da` | Four branches `bab1b55` |
| --- | ---: | ---: |
| `test_contact_cover` | 16 of 16 | 16 of 16 |
| `test_contact_cover_hold`, `test_contact_cover_guards` | 16 of 16 each | 16 of 16 each |
| `test_c3_hop_guards` | 15 of 16 | 15 of 16 |

Both arms lost `test_c3_hop_guards` once, at G9 each time (a step of 1.5 m on arrival under an `ATTACK`). That test has now failed at three of its cases in one night, on master and on every merge, and `claude/test_reliability` did not repair it. `test_contact_cover` did not fail again in 32 missions. It had not failed in nine earlier suites of the night either, so one failure in a busy suite is all there is against it.

### The attack test's failure under the written plan: one new test stood on its ground

The replay owed since 06:30 ran at 09:40 on 24 December, on the seven-branch scratch merge `ee5b1b5` (`tmp/seven_review/codex.sh`, `codex2.sh`). The criterion was written first: a neighbour is the cause if `test_attack_codex` fails in at least 3 of 6 missions after it and in at most 1 of 6 alone.

| Tests of the mission, in order | `test_attack_codex` passed |
| --- | ---: |
| alone | 6 of 6 |
| after `test_fallback_scope` | **0 of 6** |
| after `test_fire_order` | 6 of 6 |
| after `test_smoke_decision` | 6 of 6 |
| after `test_peek_completion` | 6 of 6 |
| after `test_lean` | 6 of 6 |
| after `test_fallback_scope`, `test_fire_order` and `test_smoke_decision` | **0 of 6** |
| after all seven of its group in the written plan | **0 of 6** |

- **The cause is `test_fallback_scope` alone**, the new test of `claude/fallback_scope`. Its squads walk up to enemies at y 350 and 700 who are deleted alive, 350 to 450 m from the attack test's lane at (6700, 600). That is [ground that has seen a fight](#ground-that-has-seen-a-fight-the-cause-and-what-it-touches): the side remembers those enemies, and Arma's attack order does not arise there for the rest of the mission.
- **The attack test's band at y 600 had been called ground no other test uses.** Both branches were written in the same night, and neither contributor could see the other's test.
- **The default plan passed only because it happened to put the two in different missions.**
- **A mistake in the first replay**: with three missions at once the harness put the two tests of each pair into separate missions, so its pair cases tested nothing. The second replay kept every case in one mission, and its logs say so in their first line.

**The repair**, by the coordinator: `claude/fallback_scope_ground` at `6fb1278`, one commit on top of `claude/fallback_scope`. It moves that test east of the map's edge to x 9500 to 10700, y 2000 to 2350, 2 km from the nearest lane of the attack test and 1.5 km from `test_framework_guards`. Nothing but the test's coordinates and a comment changes. Criterion written first: the attack test passes at least 5 of 6 after the moved test, and the moved test 6 of 6 everywhere.

| With the move (`tmp/seven_review/fix.sh`) | Result |
| --- | --- |
| `test_fallback_scope`, then `test_attack_codex` | 6 of 6 and 6 of 6 |
| the whole group of eight in one mission | all eight 6 of 6 |
| `test_framework_guards`, `test_fallback_scope`, `test_attack_codex` | all three 6 of 6 |
| `test_fallback_scope` on its own branch | 6 of 6 |

**Both full suites then pass on the merged stack**, `a3675d8` (the seven reviewed branches and this commit), with a Headless Client, 10:00 to 10:16 on a host that ran nothing else: **written plan 99 of 99, default plan 99 of 99, no script error, `test_hc_locality` passed in both.** At 06:30 the written plan had given 98 of 99.

**Two more neighbours cleared.** The last contributor's suites failed the attack test four times late in a mission. After `test_peek_arrival` alone and after `test_edge_response` alone it passes 6 of 6 (`tmp/seven_review/neigh.sh`). Three of his four failing missions had run `test_framework_guards` at its old place, which `claude/fire_order_release` moves away for this reason. The fourth is not explained, so the test stays on the list of those that fail by turns.

**The rule for test authors is corrected** in `tools/AGENTS.md`: 250 m of own ground is not enough beside a test that needs Arma's attack order or a walked route. 750 m is.

## The benchmark mission forces riflemen's bursts to 0.2 s

Found by the first-contact contributor and confirmed by the coordinator in the checkout. `tools/test_harness/bcombat_test.VR/cba_settings.sqf` holds one line, `force bcombat_suppressive_fire_duration_infantry = 0.2;`. It dates from `4166325` on 30 November and exists for `test_settings_init`, which asserts that a mission's forced value reaches the live setting. The benchmarks pack the same mission and nothing sets the value back. The shipped default is 1.5 s.

- **What reads it**: the reaction burst at whoever fired, the default inside `bcombat_fnc_suppress`, and the fire task's burst at an enemy out of sight. Machine gunners keep 4 s.
- **What it does not spoil**: a comparison of two bCombat builds has it on both sides.
- **What it may spoil**: every comparison with plain Arma or with a build that lacks the setting, every statement about how much bCombat's riflemen suppress, and the fire-effect study's finding that the burst at an unseen enemy fires almost nothing. The closed covering-fire prototype may have been short of burst length for the same reason. Both are for the covering-fire contributor to check, and it has been told.
- **On the 24 against 24 panel it changes nothing that ten pairs can see.** The coordinator ran master's mod against the same mod with the burst kept at 1.5 s (`claude/burst_default_instrument`, `5dc869c`, local, never to be merged), ten mirrored pairs at each cap, criteria written before the run: `ab1-6ae815044a53` at 30 and `ab1-57163a556b35` at 60 in `tmp/ov/runner_hs`. The base PBO is the released 1.29 and the head PBO carries the instrument.

  | Attackers, 1.5 s minus 0.2 s | Cap 30 | Cap 60 |
  | --- | --- | --- |
  | Standing share after 20 s | −0.024 (SE 0.017, higher in 2 of 10) | −0.001 (0.017, 4 of 10) |
  | Standing share after 90 s | −0.025 (0.028, 2 of 10) | +0.026 (0.026, 5 of 10) |
  | Shot records with no assigned target, a mission | +19.5 on 72 (SE 11.1, 7 of 10) | +20.3 on 73 (13.7, 6 of 10) |
  | Defenders alive at the end | 0.20 to 0.10 | 0.18 to 0.19 |

  No measure of `tools/teamfight_analysis.py` meets the rule of 3 standard errors and 9 of 10 pairs at either cap, and the hints at 30 do not repeat at 60. The same-build controls move the untargeted shot records by +9 and +8, so that line is inside the floor as well. **So the panels of the last days stand as measured.** The panel does not count bursts, and shot records are throttled to one in 1.2 s a shooter, so this says nothing about how many more rounds a rifleman fires at 1.5 s. The first-contact and covering-fire contributors measure that in their own scenes.
- **Owed**: benchmarks should run the shipped defaults. The repair belongs in the harness. On this evidence it does not need a new baseline for the panel, only a same-build control as after any harness change. Not started.


### Benchmarks at shipped settings: first check, and five scenes in the far-away mode

`claude/bench_shipped_defaults`, from master `d8aa46d`, 24 December about 01:40. The contributor's measurements unless marked.

- **The burst is the only setting off its default.** A log-only probe read 86 bCombat settings in seven running benchmarks before any benchmark code ran. One differs: the rifleman's burst, 0.2 s against 1.5 s.
- **The coordinator's burst panel reproduces** to the last digit, and it does count rounds: 1.5 s against 0.2 s gives −26 ±124 rounds of 1,344 at 30 fps and −21 ±77 of 1,368 at 60, where two copies of one build gave +76 ±91 and +181 ±130. The earlier panels stand.
- **Five benchmarks run bCombat's far-away mode.** `bench_cover_launch`, `bench_cover_route`, `bench_formation`, `bench_stride` and `bench_waypoint` never set the detail distance. With nobody connected, the shipped 1,250 m puts every soldier beyond it, and cover search, hearing and more are gated on it. Every soldier in all five measured as outside detail range. The coordinator confirms by reading that these five files never name the setting and that the other benchmarks do. **Not known yet**: which of the things each of the five measures is gated, and whether a merged decision rested on one. Long strides used `bench_stride`. The contributor is asked for that table and for a same-moment run of each scene at the default and at −1. The five scenes stay as they are until the maintainer chooses.
- **The plan**: `ab` runs the shipped settings by default and can still run the suite's, the choice goes into the manifest and the mission digest, the analysers refuse to mix the two, each scenario logs the settings it changes, and a run fails if a setting is off its default before the first scenario. "Shipped defaults" will not describe a whole benchmark: most scenes switch features off on purpose, and the record will show that per scenario.

### Benchmarks at shipped settings under review

`claude/bench_shipped_defaults` at `57e4403`, handed back 24 December about 04:15. It contains master `2f0ea2c`. Not merged: it is tooling, and merging it ends every benchmark series made so far. The record is `docs/plans/bench_shipped_defaults.md` on the branch.

**What it changes.** Nothing under `addons/`, no test and no scene.

- **`ab` runs what players get.** It empties `cba_settings.sqf` in its frozen copy of the mission, so every setting starts at its shipped default. The suite keeps the checked-in file, which `test_settings_init` needs.
- **`--force-setting bcombat_NAME=VALUE`** forces a setting for one run on both builds. It goes into the manifest and, through the settings file, into the mission digest.
- **Every server logs its settings**: the defaults once, what differs before the first scenario, and what each scenario runs off its default whenever that changes. The report and the manifest carry it.
- **Three new run problems**: a setting off its default that the run did not force, a forced one that did not arrive, a scenario without a record.
- **The analysers refuse to mix** runs with different forced settings. A manifest from before the change counts as 0.2 s, which is what it ran.

**What it measured**

- **The rifleman's burst, 1.5 s against 0.2 s, changes nothing that these panels can see.** 24 against 24 at both caps, twenty missions an arm: 4 of 114 measures passed three standard errors at cap 60 and none at cap 30, where two copies of one build give one or two. Small fights the same, and the one pattern that pointed one way (the west's accuracy in `vanilla_200m`) did not repeat in 32 missions an arm. The expected rise in rounds did not come either, for the reason the unseen-burst study found: nine in ten rifle bursts are asked for at an enemy out of sight and fire nothing.
- **Three of the five far-away scenes measure the same thing in both modes.** Cover launch, cover route and formation have no enemy, and nothing in them asks for what the detail distance gates. The waypoint scene's choice of scouts is identical.
- **`bench_stride` in contact does not measure bCombat's fight.** At the default the danger queue never ran in its two contact lanes: 604 rounds passed without a reaction, and the engine's fight plus the fallback's stop to fire is what the scene read. At full detail the yellow lane covers half the ground.
- **What rested on it**: long strides took nothing from the scene. The contact rows of formation renewal, the control of voluntary positioning, the contact half of the combined movement check and one sentence of steady travel describe far-away soldiers. `claude/far_away_decisions` runs those four again at full detail.

**Recounted by the coordinator**

- **The diff under `tools/`** read in full. The settings record is written from the sampler that already runs twice a second and does nothing outside a benchmark scenario. Hygiene scan of all commits and `git diff --check` clean.
- **The yellow contact lane**, from the raw rows of `ab1-daa02bbfe10f` (default) and `ab1-3ab3b33e89e4` (full detail), eight missions each, paired by mission copy with the coordinator's own arithmetic. Every figure of his table comes out:

  | Yellow contact lane | Far away | Full detail | Difference in SE |
  | --- | ---: | ---: | ---: |
  | Mean gain north, m | 41.8 | 22.8 | −5.7, lower in 8 of 8 |
  | Slowest man's gain, m | 28.4 | 11.8 | −5.0, 8 of 8 |
  | Mean longest stride, m | 16.2 | 10.3 | −4.7, 7 of 8 |
  | Gain after the opponents are gone, m | 25.5 | 17.1 | −3.0, 7 of 8 |
  | Shots | 155 | 147 | −1.3 |

  The two quiet lanes show nothing beyond chance, as he says. So does the red contact lane, which gains 10 m in either mode: that squad barely moves whoever runs its fight.
- **Both manifests** carry the forced setting as recorded, none and `bcombat_degradation_distance=-1`.
- **It merges into the other reviewed branches without a conflict**, and the analyser's and the teamfight tool's tests pass on that merge.
- **Not recounted**: the burst panels and the count of what ran in each mode.

**Recommendation**: merge, after the maintainer has chosen for the five scenes, so that the mission digest changes once. The coordinator agrees with the contributor that all five should run at full detail: three do not change, and a benchmark of a travelling squad in contact should show the soldier a player meets nearby. Far-away behaviour is what most soldiers of a large mission run, and it deserves a scene of its own, written for it.

**What a merge costs.** Every control so far is void for new panels, the two of 24 December included. The new ones are the shipped arms of his panels, `ab1-4cc8e21933ed` at cap 60 and `ab1-7408d2f73d58` at cap 30, for as long as neither the mission nor the mod changes. A branch keeps running 0.2 s until it takes master in.

### Four decisions measured again at full detail

`claude/far_away_decisions` at `ccc14d2`, handed back 24 December about 08:50. Research and probes only, on top of `claude/bench_shipped_defaults` at `57e4403` with master merged in. It goes into master with that branch, not before: its report links to that branch's record. The report is `docs/research/far_away_decisions.md` on the branch.

**The four decisions stand. Nothing needs reverting.** One build (`d8aa46d`), shipped settings but for the one switched off, all arms of a block at the same moment in fresh missions, 30 fps, criteria committed before the runs. `bench_stride` could not test three of the four at any detail distance, because its contact lanes are bare ground and its RED lane lies off the map. So the claims ran in a stride scene with an enemy in every lane and walls in two, and in `bench_advance` without and with damage.

| Decision | Verdict at full detail | What it did there |
| --- | --- | --- |
| Voluntary positioning | Stands: no cost. **Its benefit is untested** | Not one trip in 580 missions. A squad on a live waypoint may make a trip only from a hold |
| Formation renewal | Stands, with a **larger** effect than recorded | About 41 renewed orders a squad. The gain comes after the shooting stops |
| Movement and cover combined | Stands. The overlap its record left unconfirmed is shown | Four men moving at once in 10% of samples against 2%, all of it from the renewal |
| Steady travel | Stands: level | Walks to cover given up as timed out: 3 of 232 with it, 24 of 108 without |

**Recounted by the coordinator**, with an own reader of the benchmark rows in all 288 mission logs of the claims run (`tmp/fad_review/recount.py`), paired by block:

| Ground, feature off → on | Bare lanes, north | Bare lanes, east | Walled lanes, north | Walled lanes, east |
| --- | ---: | ---: | ---: | ---: |
| Combined, 32 blocks | 22.0 → 29.6 m, +7.6 with an error of 1.0 | 18.9 → 28.4, +9.5 with 1.0 | 32.5 → 34.7, +2.1 with 1.5 | 20.3 → 33.1, +12.8 with 1.7 |
| Renewal, one copy of its reference | 22.2 → 29.6, +7.4 with 1.1 | 19.2 → 28.4, +9.1 with 1.1 | 31.7 → 34.7, +3.0 with 1.3 | 18.8 → 33.1, +14.2 with 1.4 |
| Steady travel | 22.0 → 21.9, −0.2 with 0.8 | 25.6 → 24.0, −1.6 with 1.0 | 31.2 → 32.1, +0.9 with 1.1 | 23.4 → 26.1, +2.7 with 1.6 |
| Two copies of the shipped build | −0.5 with 0.9 | −1.3 with 1.0 | +1.0 with 1.2 | +1.8 with 1.1 |

The combined row is his to the digit. The renewal row differs by a few tenths because his reference is the mean of two copies. Shots are level in every row. Hygiene scan and `git diff --check` clean. Not recounted: the advance scenes, the split of the lost ground and the arm that renews during the alarm.

**What the study found beside its question**

- **After a contact the shipped build has nothing that gets a squad moving again.** Long Strides replaced the formation renewal, and they need Arma's alarm to be down. For about 25 s after the last shot neither acts, and a squad on a MOVE stands two thirds of that time. Shipped against the renewal on bare ground: 7.5 m less before the turn, with an error of 0.9.
- **The renewal beside Long Strides gives that ground back in the scene.** An arm in the test mission renews formation orders while the alarm is up and Long Strides are on: 21.1 → 30.0 m north on bare ground, +8.9 with an error of 1.2, higher in 16 of 16 blocks, no loss elsewhere beyond a tenth. It is all YELLOW. A RED squad is mostly under Arma's attack order, where nothing is renewed. What it does in a fight that goes on is not known: the scene with damage renewed 1.9 orders a squad.
- **In full detail a squad loses its ground to posture, not to standing.** It stands as long as a far-away squad. It crawls at 0.8 m/s or walks crouched where the other gets up and runs at 3, and it goes on doing so while suppression fades: 11.5 of the 17.2 m are lost after the last shot. Returning fire and going prone together explain 84% of the loss, and neither does much alone.
- **No other record rests a contact claim on a far-away scene.** All 45 benchmarks were checked.

**For the maintainer, from the study**

1. **Should the formation renewal also run while Arma's alarm keeps Long Strides away?** One more condition in `lib/maintenance.sqf`, no new setting. The contributor recommends a branch of its own with a 24 against 24 panel and a playtest before any merge, and the coordinator agrees. It bears on the two things the maintainer has named most often: squads that stay static after taking cover with nobody shooting, and the advance that stalls under Arma's alarm. Nobody is building it: no new contributor is started.
2. **If the five scenes go to full detail, should `bench_stride` get walls in its contact lanes and all lanes on the map?** Yes. It is four lines and the mission digest changes with the switch anyway.
3. **How long should a soldier stay low once the shooting has stopped?** A matter of taste as much as of figures: it looks careful and it is slow. Its price in a large fight is unmeasured, where two thirds of the moving is also done crouched or prone.

## `claude/harness_speed`

Handed back at `dc89e17` and cleaned to `9bb6e35` at the coordinator's request: the probe scripts carried absolute home paths. Tools and documents only, 70 files, nothing under `addons/`. Six earlier commits of its history still carry those paths, so it goes to master as a squash.

**The coordinator's review, 23 December 21:00 to 23:30.**

- **Trial merge** with master `67a037c` (`74b373f` in `tmp/ov/merge_tf`): no conflict, `git diff --check` clean, `hemtt check` and `hemtt build --no-bin` clean, the self-test and both tool test files pass, document links resolve.
- **Read**: the scheduler's reserve (a fifth of memory, now at most 8 GiB), the `PERF` line's two new fields and the per-frame sampler behind them, the launch script's frame options, the written shard plan and its checks. A default run launches the same server with the same arguments as before.
- **Full suite under the default plan on the trial merge: 88 of 91, zero script errors, `test_hc_locality` passed.** `test_initiative` and `test_attack_cover` are known. The third, `test_edge_response`, was new to the coordinator and was chased down, because for an hour it looked like the branch's doing.

**What the chase found: two more tests that fail by turns on master, and no effect of the branch.** The default plan had happened to put `test_lean` and `test_edge_response` on the shard with a Headless Client, straight after the `test_hc_*` tests. Replaying that shard's first eight tests in its order (`tmp/hs_review/ordered_run.py` keeps an order inside one mission, which `-k` cannot):

| Arms run one after another, 8 missions a chunk | `test_lean` | `test_edge_response` |
| --- | --- | --- |
| Master's addons and tools (`33f8b25`), 32 missions | 3 | 1 |
| The trial merge, 32 missions | 5 | 5 |
| The trial merge without its per-frame sampler, 24 missions | 3 | 2 |

| Arms run at the same moment, 15 missions each | `test_lean` | `test_edge_response` | `test_hc_cover_launch`, first in its mission |
| --- | --- | --- | --- |
| Master's addons and tools | 2 | 0 | 2 |
| The trial merge | 2 | 0 | 7 |
| Master's tools with the branch's `initServer.sqf` | 0 | 1 | 3 |
| The branch's tools with master's `initServer.sqf` | 1 | 2 | 3 |
| Master with the skill fix merged | 1 | 2 | 2 |

- **The first table misled for an hour.** After two rounds it stood at 1 failing test-run in 48 for master against 13 in 80 for the branch's tools. The arms ran in turn under a load that kept changing. Run at the same moment, the five builds fail 2, 2, 1, 3 and 3 times in 30. The lesson is the one the same-build control taught for panels: arms that are compared must run together.
- **Both tests pass 8 of 8 in the opposite order with no `test_hc_*` tests before them**, on both builds. The failing lines are always the same: the `view` lane of the lean fixture ("the neutral eye already sees") and the `complete` lane of the edge fixture ("complete admission"). The server runs at 800 to 900 frames a second on that shard. Host load, the mission's census at the start of the test and its longest frame do not separate failures from passes. Whether it is the ground, the frame rate or the fixture's margin is with the test-reliability contributor, with the recipe.
- **`test_hc_cover_launch` as the first test of a mission while the client connects** failed 13 of 47 on master and 15 of 47 on the trial merge over the evening. Corrected at 00:05: the written plan does put it first, on its second shard, so the plan as written carries this fault. It passed in the one written-plan run below.
- **The branch's written plan keeps `test_lean` and `test_edge_response` in separate missions without a client**, which is one more reason to prefer it over a plan that changes with each checkout's timing history.

**The full suite under the written plan** (`--fixed-shards --hc`, trial merge `74b373f`, 00:02 on 24 December): 90 of 91, no script errors, `test_hc_locality` passed. Twelve missions of 136 to 177 s each, 335 s in all, against four missions of 400 to 428 s and 429 s in all under the default plan three hours earlier on an equally loaded host. The one failure is `test_attack_cover` at K2 ("the cover moveTo must not run on"), on a shard without a client at 30 frames a second. That test is on the list of those that fail by turns on master.

**Recommendation to the maintainer: merge, squashed.** The branch does not change how often any test fails, the mod's built addon is identical with and without it, and both plans run clean apart from tests already known to fail by turns. Two things to do with the merge, neither blocking:

- **Regenerate the written plan** after the skill fix's and the framework guards' tests are in, and move a test that needs no client ahead of `test_hc_cover_launch` on its shard, or have that test wait for the client. `claude/test_reliability` has been told.
- **Run a fresh same-build control** for the 24v24 panel on the merged tools before any panel is read against them.

Left for the maintainer to choose: 60 frames a second as the benchmarks' default, and the written plan as the suite's default.

**Merged on 24 December in `9525eec`**, squashed, after the maintainer approved it. The merge with master was clean. Done with it:

- The sentence of `tools/AGENTS.md` about a run's health is brought up to date.
- The written plan is regenerated for the four tests master had gained (`shard-plan --write`, which keeps the plan's pinned weights and takes the new tests' defaults). It reports no problems. `test_lean` and `test_edge_response` are still in separate missions without a client. `test_hc_cover_launch` is still first on its shard.
- On master: `hemtt check`, the build, the self-test and both tool test files pass, and three tests ran through the merged runner with no script errors, each with its new longest-frame figure.
- **The two suites on master `d8aa46d`**, 24 December about 01:25, on a host at load 50 to 75 with 37 to 40 harness servers live. No script error in either.

  | Plan | Result | Time | `test_hc_locality` | Failed |
  | --- | --- | ---: | --- | --- |
  | Default, 4 shards | 92 of 95 | 471 s | Failed: the hand-back returned after 9.3 s | `test_cover_launch_waypoints`, and `test_perception` on "pacified squadmate should have no personal sighting" |
  | Written, 12 shards | 90 of 95 | 202 s | Passed | `test_hc_cover_launch` first in its mission, `test_initiative`, `test_cover_launch_waypoints`, `test_cover_followers` on "brief follower also started", `test_c3_hop_guards` G9 on "squad leader should assign ATTACK before cover hop" |

  Three names are new to the list of tests that fail by turns: `test_perception`, `test_cover_followers` and `test_c3_hop_guards`. Each failed once. `test_perception` passed in about twenty other suite logs of the last days. The contributor on `claude/test_reliability` has the first of them. One run a plan cannot rank the plans. It does say that twelve servers on a host this loaded do not give a cleaner suite, so **the coordinator would not make the written plan the default before the reliability fixes are in and both plans have run on a quiet host.**
- **The fresh same-build control**, master `d8aa46d` against itself on master's own tools, ten mirrored pairs a cap, both caps in one batch: `ab1-df6797743508` at 30 and `ab1-88598576db22` at 60, in `tmp/ov/master_hs/.hemttout/test/ab/` of the main checkout. All twenty pairs healthy, at 29.9 and 59.6 frames a second. Read with `tools/teamfight_analysis.py`, second copy minus first, with the 95% interval:

  | Measure | At 30 | At 60 |
  | --- | --- | --- |
  | Share of time in a sustained stop (`aSustStp`) | 0.36, −0.00 (−0.03 to +0.03) | 0.41, −0.01 (−0.04 to +0.03) |
  | Ground gained (`aFwdM`) | 70 m, +6.4 m (−7.5 to +19.4) | 66 m, −3.3 m (−18.0 to +11.1) |
  | Attackers alive (`aAlive`) | 0.83, **+0.06 (+0.01 to +0.11)** | 0.86, −0.08 (−0.18 to +0.03) |
  | Defenders alive (`dAlive`) | 0.12, −0.02 (−0.08 to +0.04) | 0.11, +0.08 (−0.01 to +0.17) |
  | Attackers at the objective (`aObjArr`) | 0.03, +0.06 (−0.00 to +0.13) | 0.02, +0.02 (−0.02 to +0.07) |

  One build against itself moved attackers alive by 0.06 with an interval that excludes zero. So at ten pairs: under 0.05 in standing share, under about 20 m of ground and under 0.1 in survivors is not evidence, and an interval that just clears zero on one measure of many is not either. These two runs replace `ab1-c8d34a056de8` and `ab1-c0f857f2c312` as the control for panels run from master's tools.

**At the squash**: one sentence of `tools/AGENTS.md` from master's side of the merge is out of date and is corrected by hand ("Judge a run's health by `fps`, `ratiomin` and `maxms`, the longest frame. In records without `maxms`, an `fpsmin` near 4 is the mission's loading frame, not a slow fight."). A test added to master after the branch, such as the skill fix's two, needs `python3 tools/run_tests.py shard-plan --write`. The mission digest changes, so the first panel series afterwards needs its own same-build control.
