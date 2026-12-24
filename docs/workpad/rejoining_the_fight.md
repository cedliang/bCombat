# Back into the fight from cover, and what the squad tells a soldier

[Coordinator index](README.md) · [Roadmap: leaving cover](../decision_roadmap.md#leaving-cover) · A discussion between the maintainer and the coordinator, 24 December 2026 · **In progress. Nothing is commissioned or built.** It is meant to end in wording for the [charter](../../AGENTS.md#1-charter-what-bcombat-is-and-is-not), after more discussion.

This page keeps the discussion so that it can be continued: what the maintainer wants, what the soldier does today, what was agreed, what the coordinator proposed and what is open. Figures are from the code at `8c218f9` and from the records linked.

## What the maintainer wants

In his words, in the order he said them.

- On the feature: *"it seems like a feature that is indeed within scope for a mod like bcombat, I don't think an AI mod would really be "smart" without it. the question is how we go about it, and whether we need groundwork to be done first."*
- On its purpose: *"I've been talking about this as a means to make soldiers who took deep cover for evasive purposes rejoin the fight safely."*
- On leaving cover: *"a soldier who is currently in cover isn't able to reason about if leaving that piece of cover will make him exposed or not, if he's not currently being shot. that seems like something that a soldier should be able to understand, if we allow map knowledge."*
- On the middle ground: *"there's something in between 'fully hide' and 'decide to leave cover'. fighting effectively from cover, shooting from cover is perfectly expected of a soldier in war."*
- On the squad: *"I don't see it as against bcombat's charter if squad level information is used to enhance individual soldier decision. soldiers in squads should fight better than a collection of individuals."*
- On how exact to be about speech: *"I wonder to what degree the engine is already simulating delayed speech. and I don't think we necessarily need to simulate speech delays with too much minutiae, this is a part where heuristics would be fine."*
- On soldiers who leave cover into view and are hit: *"something that might be improved with animations/movement/execution work."*

So the aim is one soldier's path through four states: **hidden, fighting from his cover, moving to a place he can fight from, and leaving**. He should choose among them knowing the ground, remembering the enemy, and hearing his squad.

## Where the question came from

**Map knowledge is permitted.** The previous coordinator's [handoff](coordinator_handoff.md#decisions-to-carry-forward) records the maintainer's decision: a soldier may forecast line of sight, muzzle clearance, body screening and route exposure between places he is not at and a perceived or remembered enemy point. That point is never updated from the hidden enemy's true position. A forecast can justify a look or a trip. It cannot authorise a shot.

**It started voluntary positioning**, now on master and released in v1.29: three independent prototypes, a [synthesis](../plans/voluntary_positioning_synthesis.md), the maintainer's playtest and the merge in `8b239cc`. In staged blind positions 20 of 21 soldiers regained sight against none before. How often such chances come in a real fight was never measured.

## What the soldier does today

### When his hold in cover ends

Read in `bcombat_fnc_cover_exit_reason` (`task.sqf`).

| Situation | What he considers | Result |
| --- | --- | --- |
| Five quiet seconds, and no sighting or danger of his own from the enemy for ten | Nothing. The threat counts as lost | He leaves at once, by the way the hand-back gives |
| Quiet, and his order resumes | Nothing | He leaves |
| His leader has moved off and the threat is fresh | One forecast (`bcombat_fnc_cover_rejoin_exposed`): is the straight line to his leader in view of the enemy's perceived position, at its midpoint or its end, standing | If so he waits four seconds for covering fire, then goes anyway |

- **He forgets after ten seconds.**
- **The one forecast is two points at standing height,** and changes only when he goes, never by which way.
- **Leaving is not compared with anything.**

### What he may do from the hold

- **Rise, lean or step to the edge of his cover** to look or fire: shipped ([fighting from cover](../plans/fighting_from_cover.md)), the lean experimental and off. A new look at the same enemy needs a later sighting of his own.
- **Cross to a better place**: voluntary positioning. It needs a fresh sighting of his own, each sighting buys one trip (`bcombat_fnc_position_fresh`), and the worth of a firing position is what remains of 24 seconds since that sighting.
- **A soldier on a live route who is not in a hold** is offered no such trip. Player-led squads are left out of the long moves.

### What he knows of an enemy a squadmate sees

`targetKnowledge` gives: known by my group, known by me, when I last saw him, when he last endangered me, an error and a position.

- **Measured** ([perceived evidence](../plans/perceived_evidence.md#adversarial-review-and-bounded-exceptions)): a soldier behind a screen, in the group of one who sees the enemy, has "group yes, me no", both clocks unset, and the position with an error of 0.015 m.
- **So within a squad the engine passes the place on at once and exactly.** It simulates no spoken report there. What it does between squads, and how the point ages once nobody sees the enemy, is not measured here.

| Decision | Does a squadmate's report count? |
| --- | --- |
| Which side of his cover protects him, and the one forecast on leaving (`bcombat_fnc_get_threat_anchor`) | Yes, with the exact point, up to 60 s old |
| Whether the threat still exists when his hold ends | No. A clock of his own, within ten seconds |
| A decision without a new incoming round (`bcombat_fnc_perceived_contact`): a look, a trip | No. A clock of his own |
| Opening fire | No. His own sight |

The same report is trusted to the centimetre for where to hide and not at all for whether the fight is still on.

**What nobody tells him:** whether a squadmate sees the enemy now or only remembers him, who is firing at that enemy, who is moving, who is down, and how many enemies the squad knows of.

**Squad information is already used** for individual decisions: cover reservations and occupancy, the line-of-fire check on squadmates, the squad's halt state, support fire for a squadmate under fire.

## What the logs already say

- **A blind place is safe and useless.** In the 80 m fights of the [replay](../research/position_replay.md), a soldier holding unseen was hit 0.006 times a second and fired 0.18 rounds a second. Kneeling in view he was hit 0.094 times and fired 1.74.
- **Much of the time at his cover he is seen anyway.** In the seven seconds after arriving, shipped soldiers held unseen for 3.0 s, held while seen for 2.1 s (0.17 hits a second) and had already gone on for 0.9 s, nearly all of it in view (0.18 hits a second). The logs do not say why they left.
- **His fire protects him and the squad.** Men in the open were hit a quarter as often while the enemy's suppression stood above 0.5. Staying and firing gets the enemy there at 80 m and hardly at 200 m.
- **Leaving without knowing costs a return.** In the [study of departures](../research/cover_departures.md) on v1.27.1, of 40 departures followed by movement, new pressure and a new claim, 39 followed holds without a confirmed sighting of his own or a shot linked to an impact, and 25 came back within 3 m.
- **At a "threat lost" release there was no opening in his ordinary posture** in any of 35 cases of [eight fights](../research/probes/cover_departures/exit/README.md).
- **The freshness rule does much of the refusing.** In the [count of followers](../research/follower_bound.md), of the places that beat advancing, about half had a contact recent enough for the comparison to run at all.

## What was explored, and what it does not tell us

Three explorations by contributors on 22 to 24 December tried to get soldiers moving forward under contact: [a bound along the route, a preference for cover ahead](../research/closed_contact_prototypes.md) and a [count of protected ground ahead of a stopped follower](../research/follower_bound.md). None was merged.

**They answer a different question.** They are about advancing under a move order. None tested a soldier coming back into the fight from deep cover, which voluntary positioning already does in part. The coordinator first answered the maintainer with that other question and was corrected.

What they leave standing for this question:

- **The body arrives.** 15 of 19 bounds and 97 of 125 forward cover choices reached their place. A start from standing still is the body's best case: its arrival is predicted to 0.3 s.
- **The count asked for protected ground ahead and found almost none** on flat ground with barriers 48 m apart. It never asked for a view from nearby, such as the end of his own wall.
- **The cover score charges 2.0 points for every metre nearer the perceived threat** and drops places before the comparison sees them. Nobody has tested changing it.

## Where the discussion stands

**Agreed by the maintainer on 24 December.**

- Squad information may be used to improve one soldier's decision. This is information, not orders, and no squad planner.
- The list below of what a soldier may and may not take from his squad.
- Speech needs no detailed simulation. A heuristic is enough. First find out what the engine already does.
- Fighting from cover is the middle that matters: between hiding and leaving stands shooting from where he is.
- The soldier in cover should be able to tell whether leaving will expose him, since he knows the ground.
- What happens to soldiers on their way out of cover is partly a matter of execution, the work on the body.

**Proposed by the coordinator, not decided.**

- **One line for squad information:** a soldier may use what a squad member could tell him by voice or radio, at about the precision and delay speech carries. He may not use what nobody on his side has perceived.
- **Blur the exact point** of a report: a few metres and a share of the range. Forecast over a patch, which is also more robust.
- **The remembered enemy outlives ten seconds,** with his age and his uncertainty, for forecasts and never for fire.
- **An order of preference at the end of a blind hold:** fight from this cover; step to its edge; a hidden way to a place with a view; a short rush across an open stretch; leave for his duty. Staying hidden a little longer competes with all of them.
- **The odds belong in it.** Outnumbered, hiding longer should win. The squad's count of enemies is what makes that possible.

**The tension.** The maintainer's own feedback is that soldiers are too static after taking cover. A soldier who remembers longer and only gains a reason to stay will hide longer. So the memory and the forecast must change how he comes back more than whether. His order and his leader's distance still pull him out in the end.

## What a soldier may take from his squad

| | Allowed | Why |
| --- | --- | --- |
| That an enemy exists, roughly where, and that someone still sees him | Yes, with who and when | A contact report |
| The exact point | Blurred | Nobody can say a position to the centimetre |
| What he can see or hear of his squad: who fires, who moves, who is down | Yes | This is what makes one man's move cheap while others fire |
| How many enemies the squad knows of | Yes | For the odds |
| The enemy's inner state, or his true position once nobody sees him | No | No soldier could know it |
| Fire on a report alone | No | His own sight, as now |

## Groundwork, in the order proposed

Not commissioned.

1. **A count from logs already held.** For every soldier who went blind in cover: how long he stayed; how he came back (the hold ran out, Arma's attack order, a trip, a rise or lean); what happened to him in the next ten seconds; whether the way he took was in view of the last perceived enemy point and whether a hidden way existed; whether his own cover had an opening within a step or two; and whether a squadmate still saw that enemy when his hold ended as "threat lost".
2. **One engine probe on what a squad knows.** How the group's point and its error behave after the last man loses sight, how soon a report reaches another squad, and whether Arma delays any of it.
3. **A prototype behind an experimental setting,** once the count says where the chances are: the choice at the end of a blind hold, on the squad's report and the remembered point.
4. **Play early,** in the wall scenes the maintainer used for the positioning build.

Related work already running: the [moving start](../research/moving_start.md) for the execution, and formation renewal under Arma's alarm on the second host.

## A second thread, kept apart: travelling under contact

The coordinator's first answer was about a different need, a soldier with a move order who owes ground. It stands as a thread of its own and is not what the maintainer asked for here.

- **The idea.** Under contact a soldier with a live order travels by short rushes along the path he already has, between screened spots, started when the price is low, with staying and firing as the alternative each time. No waypoint is made.
- **Why the closed prototypes do not settle it.** They asked "is there a better place?", which for a man with a working shot is no. They offered the move to a stalled man only, knew hard objects only, tied nothing to the enemy's state, and one man's move was nobody else's.
- **Its unknowns:** the price of a rush by length, range and what the squad is doing; how far apart screened spots lie on real terrain and not flat test ground; a scene and a measure that could see an effect; and followers free to move under Arma's alarm.
- **The position comparison's missing term,** what his fire does to theirs, is the same physics. One valuation should serve both.

## Toward the charter

Drafts to discuss, not yet proposed for `AGENTS.md`.

- **Knowledge.** *A soldier knows the ground. He may forecast what he would see and show from a place he is not at, toward an enemy he has perceived, remembers or has been told of by his squad.*
- **The squad.** *A soldier may use what a squad member could tell him by voice or radio. Soldiers in a squad should fight better than the same men alone. No decision is taken for the squad: each soldier still decides for himself.*
- **Memory.** *An enemy who drove a soldier into cover is not gone because he is quiet. The soldier remembers where he was and grows less sure of it.*
- **Fire.** *A report or a forecast never authorises a shot. That needs his own sight and permission.*
- **Cover.** *Cover is a place to fight from as well as to hide in. A soldier who is safe and blind looks for a way to rejoin the fight that does not get him shot.*

## Open questions for the next discussion

- How long does a remembered enemy count, and what ends it: a squadmate's report that he is down, the squad moving past, a time?
- Is a blurred report worth the trouble, when the engine hands over the exact point anyway and a player's soldier gets a marker on some difficulties?
- May a report justify suppressive fire at a place nobody sees into now? It was tried once and never used in 20 fights.
- Does any of this apply to a player's squad, which today is left out of the long moves?
- What should a soldier do who is safe, blind and outnumbered, with no way out that is hidden?
- Which of this is one piece of work and which is three?
