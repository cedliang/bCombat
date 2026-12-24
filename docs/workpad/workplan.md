# Work plan: from research to features

[Coordinator index](README.md) · [Roadmap](../decision_roadmap.md) · Kept by the coordinator since 24 December 2026, at the maintainer's request · **Agreed in outline with the maintainer on 24 December. Nothing is commissioned until the maintainer gives the word for [the first four assignments](#ready-to-start).** The coordinator answers "where are we?" from this page. Changes are noted [at the end](#changes). Items keep their letters when the order changes.

## Where we are

- **Master is played and accepted** by the maintainer on 24 December, as it stood: v1.29.1 and the COMBAT hand-back.
- **The last three days were fixes, research and tooling.** Five prototypes closed negative, all on one question: getting a squad forward under contact by something said to single soldiers.
- **Three measured losses are open.**
  1. **A third of all cover requests come from a moving soldier who is refused a hop.** He needs 2.5 s to be 2 m nearer his cover. 0.7 to 0.8 s of it can be taken back ([moving start](../research/moving_start.md)).
  2. **A soldier in a blind hold is safe and useless, and comes back badly.** He forgets the enemy after ten seconds, leaves without comparing anything, and 25 of 40 who left were back within 3 m ([rejoining the fight](rejoining_the_fight.md)).
  3. **bCombat's squad loses the ambush it could win.** At 200 m it kills 1.9 of three ambushers in a minute where Arma's own soldiers kill 2.7, for no fewer dead, and 12 s of each minute a soldier lies without sight of the enemy ([first contact](../research/first_contact.md)). The maintainer's reading: the answer is not to stand in the open. It is to reach cover sooner and to fight from it.

## Direction

**Two lines of feature work, as the maintainer set them: what the body carries out, and what the soldier decides in and around cover.** The goal of the second line is a squad that fights cover to cover by itself once it knows of an enemy, with no waypoint and no command asking for it.

**What stops.** No further attempt to move the squad forward under contact by orders to individuals. No study that cannot end in "build" or "closed". No branch that waits for days and falls 190 commits behind.

**Rules for this phase.**

1. **Work in progress reaches master behind a dev feature** ([root guide](../../AGENTS.md#3-workflow-for-any-change)). One switch for a whole line of work, off by default, in a settings section of its own. It is an artifact between releases: no release ships one. All body work is one dev feature. Its parts need no playtests of their own; the switch shows the state of the line on master. *Decided by the maintainer on 24 December, against a growing list of options.* `Experimental:` stays what it was: a finished option under longer evaluation.
2. **A decision feature is judged first by what soldiers do and how it plays.** Kills and lives are reported beside a same-build control. They may dip while the body is still being improved, and stop a feature only when the loss is large. *The maintainer's allowance, 24 December.*
3. **Every feature reports its funnel:** offered, chosen, started, arrived, effective, with the times between.
4. **One writer for a module at a time.** The run to cover is one module, the hold and its end another.
5. **Size before building,** where a count or a short run can be had in an hour.

## The streams

### A. The body: to cover faster, and fighting from it

All behind the dev feature **Body** (`bcombat_dev_body`). **Two lines:** the run to cover, A1 to A4, one writer in that order, in the hop and the cover move. And the body at his cover, A5, which begins with a measurement.

| | Feature | Evidence in hand | Next step |
| --- | --- | --- | --- |
| A1 | **A wounded soldier with sound legs may hop** | 313 of 903 refused as wounded, 4% of all requests, 3.3 s to 2 m against 1.8 to 1.9 s for a hop | Build. One condition and a test |
| A2 | **The moving start:** the hop stops a moving soldier and turns him meanwhile; upright run, kneel on arrival; cover at 90° or more; 1.3 m and 0.8 m of free ground past the spot, or an earlier brake | 0.7 to 0.8 s in lanes, 18% of all requests, hand-back clean | **Build.** Its benchmark is the study's fight run: time to 2 m and to the hold, hits between request and hold. Taken out again if the gain does not appear in fights |
| A3 | **Upright first hop from standing** | 0.4 to 0.6 s at the start, and a faster run. Whether he is hit more is not known | After A2, with the same fight run |
| A4 | The wait before a walk; finishing a leg when an order replaces the run | Not examined. 23% of runs are called off | A reader over the fight logs already held, then decide |
| A5 | **Fighting from cover: the lean, the stance and the sidestep.** A soldier at his cover gets a shot out and himself back by what his body can do there: lean round an end, the stance that just clears the top, a driven step sideways to the place where either works, and back | **Asked for by the maintainer on 24 December.** v1.28 ships a rise, one walk to the right-hand edge and a kneeling lean, the lean experimental and off. See [below](#a5-what-is-known) | **A measurement first, as for the run to cover:** what the body can do at a wall, how long each way out and back takes, how exactly a driven step places him and how much of him shows. Then the build |

`claude/leaderless_cover` also brakes a running man and hops him. Whatever is decided about it, the writer of A2 takes its hop code over.

#### A5: what is known

- **The lean works and almost never happens.** From the right spot a kneeling soldier fires round the end of a wall within half a second with his torso screened: 43 of 44 who leaned hit their man ([study](../research/native_lateral_adjustment.md)). The spot is a band 0.1 to 0.2 m wide. A soldier who stops at cover lands half a metre to a metre deeper, and in the natural encounter nobody reached the band.
- **The walk to the edge cannot place him that exactly.** It recovered a firing angle for 14 of 45, with less of the shoulder covered and more hits taken ([record](../plans/cover_edge_response.md)).
- **So the missing piece is placement, which is what driving the body is for.** A driven step sideways that ends in the band, then the lean, and the same step back. A player does all three with his own keys, so it is within the charter's line. Aiming stays the soldier's.
- **Not known:** which sideways steps and stances the engine offers a rifleman and what each takes; whether a driven step can end within 0.1 m; the same for the top of a low wall, where the question is the stance and not the side; other weapons; how it looks.
- **It serves B2.** B2 decides that he fights from here or steps to the edge. A5 is how his body does it. The measurement runs beside B2's groundwork and feeds B2's plan.
- **At its end the lean stops being a setting of its own.** One option fewer.

### B. Decisions: fight from cover, and cover to cover

One writer. **The order is B2, then B4.** B3 is welcome and not pressing. B1 is set aside.

| | Feature | Where it stands | Next step |
| --- | --- | --- | --- |
| B2 | **Back from a blind hold.** The enemy is remembered beyond ten seconds. A squadmate's report counts for a look and for a trip. At the end of a blind hold the soldier chooses: fight from here, which includes rising to shoot; step to the edge; a hidden way to a view; a short rush; or leave | **Important to the maintainer.** Agreed in outline. The freshness rule refuses about half the chances today. The rise to shoot exists as a prototype (Fight From Cover on `claude/contact_posture`) | **Two small pieces of groundwork, side by side, no mod code:** the count of soldiers who went blind in cover, from logs held, and one engine probe on what a squad knows. Then a plan, then a build behind a dev feature, played early in the wall scenes |
| B4 | **Cover to cover with no order: the goal of this stream.** A squad that knows of an enemy and has no waypoint or command pulling it fights by itself. Each soldier keeps asking whether a place near him is better to fight from than his own, and goes there when it is | The maintainer's aim, 24 December. Nothing designed. It grows out of B2: the same worth of a place, asked at more moments than the end of a blind hold | A design after B2's groundwork, as a plan before any code. See [below](#b4-in-a-few-lines) |
| B3 | **Cover to cover under a move order:** short rushes between screened spots along his route | Good to have, not high for the maintainer. Five negatives stand next to it, on a different question | After B4. One measurement may run earlier: how far apart screened spots lie on real ground |
| B1 | **Stand and fight when the odds allow** (Answer Close Fire on `claude/close_contact`) | **Set aside by the maintainer.** At 80 m a soldier would seek cover, or at least concealment, before he fires back, and better execution may make the question go away | Reopen only if the ambush at 80 m is still lost once A2 and A3 are in and B2 is played |

#### B4 in a few lines

A first statement for the maintainer to correct, not a design.

- **When.** Enemies are known to the squad. No waypoint is being travelled, no player or mission order stands, the group is free. Orders come first, as everywhere.
- **What each soldier weighs,** himself, with hysteresis: the place he is in against places near him. Protection from the threats he perceives, a view or a shot there by forecast, and what the trip costs and shows. Staying is always one of the choices.
- **How far he goes follows the combat mode.** In YELLOW he betters his place near the squad. In RED he may close with the enemy, cover by cover. That is the maintainer's earlier feedback: restraint in YELLOW, reasonable aggression in RED.
- **The squad informs, nobody plans.** What a squadmate could tell him counts: where the enemy is, who is firing, who is moving. One man moving while others fire then comes out of single decisions.
- **It takes over three things that exist:** Halt Cover, the experimental Contact Cover, and voluntary positioning. One behaviour for them is also fewer settings.

### C. What the features need

| | Work | Why now |
| --- | --- | --- |
| C2 | **Funnel records, stage 1:** the run to cover, end to end ([design](../plans/funnel_logging.md)) | A2 is the first feature that needs the time to the first metre. Lands before A2 starts |
| C1 | **Comparing a dev feature with itself switched off, in one command,** and the standard panel as a preset. Also the release guard: the harness refuses a release heading in the changelog while a dev feature exists | `ab` gives a forced setting to both sides today, so every such comparison needs a hand-edited checkout |
| C3 | **A scene with cover every 10 to 20 m, and the dry runs on a real map** | The panel's scenes have 45 to 50 m between covers. B4 cannot show there, and A2's ground check has only seen flat lanes |

### D. Branches that wait

**Deferred by the maintainer on 24 December until this round of feature work is done.** Not dropped.

| Branch | What it is | When its turn comes |
| --- | --- | --- |
| `claude/handback_keeps_order` `ac4eb8a` | A mission's order given during an attack survives the end of a hold | Take master, one run beside the attack test, play |
| `claude/leaderless_cover` `e63e5e0` | A soldier whose leader has just fallen stays in his cover | Take master, play. Its hop code goes to A2 before that |
| `claude/contact_posture` `d6aa981` | Fight From Cover | Its rise to shoot goes into B2. The branch is not played as it is |
| `claude/close_contact` `ba233a5` | Answer Close Fire | With B1, set aside |
| `claude/wounded_cover_time` `85541fb` | A wounded soldier walks on past ten seconds while he gets nearer | No play. One run of three times the size settles it, on the machine |
| On a real server | A hosted fight with Zeus and ACE; the [checklist with the frameworks](../research/framework_compatibility.md#checklist-for-a-server-with-the-frameworks) | When a server evening allows |

## Ready to start

Four assignments, each a Claude session, on the maintainer's word. They touch different things and can run together.

| | Assignment | Scope | Stops at |
| --- | --- | --- | --- |
| 1 | **Body.** A1, then A2, behind `bcombat_dev_body` | The hop and the cover move. Starts with A1 while assignment 2 builds the records, takes A2 up when they are in | A handoff for each: tests, the fight run with the switch on against off, the funnel |
| 2 | **Records.** C2, then C1 | Logging in the mod, `tools/` | Stage 1 merged, then the one-command comparison and the release guard |
| 3 | **Blind holds.** B2's groundwork: the count and the engine probe | `docs/research/` only | A report that says where the chances are, and a draft plan for B2 |
| 4 | **The body at his cover.** A5's measurement | `docs/research/` only | A report with the times, the placement a driven step reaches and what shows in each pose, and a method to build |

- **Assignments 1 and 2 meet in the run to cover.** The records land first. A1 is small enough not to wait.
- **The second implementer, for B2,** starts when assignments 3 and 4 have reported. B4's design follows. Who builds A5 is settled then: it sits in the hold, which is that implementer's module.
- **The coordinator** reviews and merges, runs the larger trial for the wounded walk, and reads the queue's usage when panels begin to fill it.

## The machine

- **dev2:** 32 CPUs, 62 GiB. The queue starts servers up to 70% of the CPUs, which is room for about 27 at once. Over the last hours it was 10% busy. The second host is free.
- **The limit today is how much we ask of it.** The queue's share is worth tuning only when panels fill it. Then: the same-build panel at 70% and at 85%, and the frame rates decide.
- **The standard panel** (C1): the ambush at 80 and 200 m, 24 against 24 on broken ground and in the village at 30 and 60 frames a second, steady travel, and for the body the moving-start fight run. Twenty mirrored pairs a scene where ten were run, each beside a same-build control.
- **Twice the speed** stays a screen for the one scene cleared for it. Normal speed supports a merge.
- **Marginal results are settled by size,** not argued: the wounded walk first.

## What is decided, and what is open

| | Question | Answer |
| --- | --- | --- |
| 1 | Merge work in progress behind a switch and play it on master? | **Yes, as dev features:** one a line of work, marked as such, none in a release |
| 2 | A1, A2 and the funnel records? | **Yes.** To start on the maintainer's word once this planning is done |
| 3 | The first decision feature? | **B2.** B1 set aside, B3 low, B4 the goal |
| 4 | The waiting branches and the real-server checks | **Deferred** until this round of feature work is done |
| 5 | Who builds? | **Claude sessions,** unless the maintainer asks otherwise |

**Open, for the maintainer.**

- The word to start the four assignments.
- Whether [B4 in a few lines](#b4-in-a-few-lines) says what is wanted, above all the part on YELLOW and RED.
- The name and place of dev features in the menu. Taken here as a section of its own, `bCombat Dev`, with every entry labelled `Dev:`.

**A release to aim at,** the maintainer's to call: v1.30 when the body line is done and its dev feature is dissolved into the mod.

## Not now

Each with where it stands: the [second version of the position comparison](body_round.md#the-replay-the-sum-fails-its-own-stop-rule), which B2 and B4 will inform; the first probe of [distant and silenced fire](body_round.md#fire-from-far-away-and-from-a-silenced-weapon); the [stalled advance](../research/closed_contact_prototypes.md), five negatives; the rule of missions for tests and the cleanup of commit history, both in the roadmap's [deferred table](../decision_roadmap.md#5-deferred-opportunities); wording for the charter, which follows B2.

## Changes

- **24 December 2026.** Written as a proposal.
- **24 December 2026, after the maintainer's answers.** Master played and accepted. Dev features replace "an experimental setting a feature". B1 set aside, B2 first, B4 added as the goal of the stream, B3 lowered. The waiting branches and the real-server checks deferred until after this round. The grid of odds is dropped with B1. Sessions are Claude's.
- **24 December 2026, later.** A5 added at the maintainer's request: fighting from cover by lean, stance and a driven sidestep, with a measurement as its first step and a fourth assignment for it.
