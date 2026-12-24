# Work plan: from research to features

[Coordinator index](README.md) · [Roadmap](../decision_roadmap.md) · Written by the coordinator on 24 December 2026 at the maintainer's request · **A proposal until the maintainer has answered [the five questions](#what-the-maintainer-decides).** The coordinator keeps this page current and answers "where are we?" from it. Changes are noted [at the end](#changes).

## Where we are

- **Released:** v1.29.1, which the maintainer has not played. Master has since gained the COMBAT hand-back, also unplayed, and tooling: the run queue, the screen at twice the speed, the ground map.
- **The last three days were fixes, research and tooling.** Five prototypes closed negative, all on one question: getting a squad forward under contact by something said to single soldiers.
- **Three measured losses are open, and features should close them.**
  1. **bCombat's squad loses the ambush it could win.** At 200 m it kills 1.9 of three ambushers in a minute where Arma's own soldiers kill 2.7, for no fewer dead: 12 s of each minute a soldier lies without sight of the enemy. At 80 m the gap is 1.0 kill and 0.27 of a life ([first contact](../research/first_contact.md), [close contact](../research/close_contact.md)).
  2. **A third of all cover requests come from a moving soldier who is refused a hop.** He needs 2.5 s to be 2 m nearer his cover. 0.7 to 0.8 s of it can be taken back ([moving start](../research/moving_start.md)).
  3. **A soldier in a blind hold is safe and useless, and comes back badly.** He forgets the enemy after ten seconds, leaves without comparing anything, and 25 of 40 who left were back within 3 m ([rejoining the fight](rejoining_the_fight.md)).

## Direction

**Two lines of feature work, as the maintainer set them: what the body carries out, and what the soldier decides in and around cover.** Both attack the same thing: the time a soldier is neither protected nor fighting.

**What stops.** No further attempt to move the squad forward under contact by orders to individuals. No study that cannot end in "build" or "closed". No branch that waits for days and falls 190 commits behind.

**Four rules for this phase.**

1. **A feature is an experimental setting, off by default.** It is merged on automated evidence and review, with the maintainer's word, and switched on by default only after play. Master is then the one build to play, with the settings menu as the switch. *Proposed: today a behaviour waits on a branch for its playtest.*
2. **Every feature reports its funnel** (offered, chosen, started, arrived, effective, with times) **and runs the [standard panel](#the-machine) beside a same-build control.**
3. **One writer for a module at a time.** The run to cover is one module, the hold and its end another.
4. **Size before building.** A count or a short run first, where one can be had in an hour.

## The streams

### A. The body: to cover faster

One writer, in this order. All of it is in the hop and the cover move.

| | Feature | Evidence in hand | Next step |
| --- | --- | --- | --- |
| A1 | **A wounded soldier with sound legs may hop** | 313 of 903 refused as wounded, 4% of all requests, 3.3 s to 2 m against 1.8 to 1.9 s for a hop | Build. One condition, a test, the fight run as measure |
| A2 | **The moving start:** the hop stops a moving soldier and turns him meanwhile; upright run, kneel on arrival; cover at 90° or more; 1.3 m and 0.8 m of free ground past the spot, or an earlier brake | 0.7 to 0.8 s in lanes, 18% of all requests, hand-back clean | **Build behind a setting.** Its benchmark is the study's fight run: time to 2 m and to the hold, hits between request and hold. Closed if the gain does not appear in fights |
| A3 | **Upright first hop from standing** | 0.4 to 0.6 s at the start, and a faster run. Whether he is hit more is not known | After A2, with the same fight run |
| A4 | The wait before a walk; finishing a leg when an order replaces the run | Not examined. 23% of runs are called off | A reader over the fight logs already held, then decide |

*Changed since the [review of the moving start](body_round.md#the-moving-start-measured-review):* I recommended the prototype in fights as a probe first. I now recommend the build. The prototype already replaces the hop's own functions, so the probe run would need code that is thrown away, and a setting that is off is as easy to drop as a probe.

`claude/leaderless_cover` also brakes a running man and hops him. Whatever is decided about it, the writer of A2 takes its hop code over.

### B. Decisions: fight from cover, come back into the fight

One writer, in this order. All of it is in the reaction to fire, the hold and its end.

| | Feature | Evidence in hand | Next step |
| --- | --- | --- | --- |
| B1 | **Stand and fight when the odds allow.** One decision from the two prototypes that exist: stay and answer close fire, rise to shoot from a hold | +0.75 of three kills at 80 m and +0.31 at 200 m, at two to one in the squad's favour. Even and outnumbered were hardly measured, which was the maintainer's objection | **A grid of odds on the machine, no new code:** six against three, six and nine or twelve, at 80 and 200 m, with both prototypes. It says where staying turns from right to wrong. Then one setting with a gate on the odds the squad perceives |
| B2 | **Back from a blind hold.** The enemy is remembered beyond ten seconds. A squadmate's report counts for a look and for a trip. At the end of a blind hold the soldier chooses: fight from here, step to the edge, a hidden way to a view, a short rush, or leave | Agreed in outline with the maintainer. The freshness rule refuses about half the chances today | **Two small pieces of groundwork, side by side:** the count of soldiers who went blind in cover, from logs held, and one engine probe on what a squad knows. Then a prototype, played early in the wall scenes |
| B3 | **Cover to cover under a move order:** short rushes between screened spots along his route | The idea, and five negatives next to it that asked a different question | Not before A2 is in and B2 has shown how a place is valued. One measurement can start now: how far apart screened spots lie on real ground |

Fight From Cover and Answer Close Fire together did worse at 80 m than the second alone. B1 is therefore one comparison and not two switches.

### C. What the features need

| | Work | Why now |
| --- | --- | --- |
| C1 | **The standard panel as one command** | Every feature is judged on the same fights, with a control, at a size the machine now allows |
| C2 | **Funnel records, stage 1:** the run to cover, end to end ([design](../plans/funnel_logging.md)) | A2 is the first feature that needs the time to the first metre. Lands before A2 starts |
| C3 | **A scene with cover every 10 to 20 m, and the dry runs on a real map** | The panel's scenes have 45 to 50 m between covers. B3 cannot show there, and A2's ground check has only seen flat lanes |

### D. Branches that wait

| Branch | What it is | How it is settled |
| --- | --- | --- |
| `claude/handback_keeps_order` `ac4eb8a` | A mission's order given during an attack survives the end of a hold | Take master, one run beside the attack test, then play: [first sitting](#playtests-that-are-outstanding) |
| `claude/leaderless_cover` `e63e5e0` | A soldier whose leader has just fallen stays in his cover | Take master, play: first sitting. Its hop code goes to A2 |
| `claude/contact_posture` `d6aa981`, `claude/close_contact` `ba233a5` | Fight From Cover, Answer Close Fire | Become B1. Not played as they are |
| `claude/wounded_cover_time` `85541fb` | A wounded soldier walks on past ten seconds while he gets nearer | No play. Its trial leaned the right way and missed its mark: one run of three times the size settles it, on the machine |

## What runs side by side

| Lane | Work | Kind of session | Touches |
| --- | --- | --- | --- |
| 1 | A1, then A2, then A3 | One implementer | The hop and the cover move |
| 2 | B1 once the grid is read, then B2 | One implementer | The reaction to fire, the hold and its end |
| 3 | B2's count and engine probe, A4's reader, C3's measurement | Research, one or two sessions, no mod code | `docs/research/` only |
| 4 | C2, then C1 | One toolsmith | Logging in the mod, `tools/` |
| Coordinator | B1's grid of odds, the larger run for the wounded walk, bringing the waiting branches onto master, every review and merge | This session | The machine |
| Maintainer | Two sittings of play, and the questions below | | |

- **Lanes 1 and 2 meet in one file** (`task.sqf`) and in different functions. Short branches, merged often, keep that cheap.
- **C2 before A2.** A1 is small enough to go first while C2 is built.
- **Lane 3 can start at once** and blocks nothing.
- Four contributor sessions at a time is what I can review without the queue of handoffs growing.

## Playtests that are outstanding

| | What | Where | What to look for |
| --- | --- | --- | --- |
| 1 | v1.29.1 | Master | As Zeus, take over and release a soldier in contact. An armed captive and a hostile civilian-side fighter meet an enemy and keep moving. Machine gunners fire when they stop for overwatch. A soldier ordered to Engage during a run to cover goes |
| 2 | The COMBAT hand-back | Master, on by default | A squad caught again within a minute of standing up. The half minute after the last enemy falls: do they dawdle? |
| 3 | The order kept at the end of a hold | `claude/handback_keeps_order` | Order a soldier in cover to move during an attack. He goes when his hold ends. Fights look as before |
| 4 | Leaderless cover | `claude/leaderless_cover`, a script switch | Kill a leader in a close fight. His men stay in cover and do not walk to him. Watch it under RED |
| 5 | On a real server | Master | A hosted fight with Zeus and ACE, for the route planner's helper. The [checklist with the frameworks](../research/framework_compatibility.md#checklist-for-a-server-with-the-frameworks) |

**First sitting, as soon as the maintainer likes:** rows 1 to 4 on one build, master with the two branches behind switches. I prepare it. **Second sitting:** B1 and A2 when they are built. Row 5 whenever a server evening allows.

## The machine

- **dev2:** 32 CPUs, 62 GiB. The queue starts servers up to 70% of the CPUs, which is room for about 27 at once. Over the last hours it was 10% busy. The second host is free.
- **The limit today is how much we ask of it.** The queue's share is worth tuning only when panels fill it. Then: the same-build panel at 70% and at 85%, and the frame rates decide.
- **The standard panel** (C1): the ambush at 80 and 200 m, 24 against 24 on broken ground and in the village at 30 and 60 frames a second, steady travel, and for the body the moving-start fight run. Twenty mirrored pairs a scene where ten were run, each beside a same-build control.
- **Twice the speed** stays a screen for the one scene cleared for it. Normal speed supports a merge.
- **Marginal results are settled by size,** not argued: the wounded walk first.

## What the maintainer decides

1. **Merge behind a setting that is off, play on master?** Rule 1 above.
2. **Go for A1, A2 and C2?** A2 as a build, not a probe first.
3. **B1 as the first decision feature,** with the grid of odds first, and B2's groundwork at once?
4. **The first sitting:** four rows on one build.
5. **Who builds:** which lanes go to Codex sessions and which to Claude's.

**A release to aim at,** the maintainer's to call: v1.30 with A1 and A2, B1, and rows 3 and 4, each after its sitting.

## Not now

Each with where it stands: the [second version of the position comparison](body_round.md#the-replay-the-sum-fails-its-own-stop-rule), which B2 will inform; the first probe of [distant and silenced fire](body_round.md#fire-from-far-away-and-from-a-silenced-weapon); the [stalled advance](../research/closed_contact_prototypes.md), five negatives; the rule of missions for tests and the cleanup of commit history, both in the roadmap's [deferred table](../decision_roadmap.md#5-deferred-opportunities); wording for the charter, which follows B2.

## Changes

- **24 December 2026.** Written. Nothing in it is commissioned.
