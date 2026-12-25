# Work plan: from research to features

[Coordinator index](README.md) · [Roadmap](../decision_roadmap.md) · Kept by the coordinator since 24 December 2026, at the maintainer's request · **Agreed with the maintainer on 24 December, who gave the word to start that evening. [Four assignments are under way](#ready-to-start) from master `27917665`.** The coordinator answers "where are we?" from this page. Changes are noted [at the end](#changes). Items keep their letters when the order changes.

## Where we are

- **Master is played and accepted** by the maintainer on 24 December, as it stood: v1.29.1 and the COMBAT hand-back.
- **Master was verified on 24 December before the word to start,** at `ed0f7b56`. `hemtt check`, the build and the self-test pass. The full suite with a Headless Client passed once and failed once: `test_cover_intents` and `test_fallback_scope`, no script errors, the locality test passed. Both pass 12 of 12 when repeated alone. The host had 14 GiB in swap at the time. *A contributor who meets a red suite repeats the failed test alone before reading it as his change.*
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
6. **In the body line, "no gain in the benchmark" and "it moved him" close nothing by themselves.** First ask whether the benchmark could have seen the behaviour at all, and where he ended up. A way of moving is closed by a safety fault that no check removes, by an engine fact a probe has shown, or by a conflict with missions that has survived a second design. *The maintainer's word, 24 December: be more persistent, without giving up mission compatibility.* See [A6](#a6-a-toolkit-for-moving-round-structures-and-ground).

## The streams

### A. The body: to cover faster, and fighting from it

All behind the dev feature **Body** (`bcombat_dev_body`). **Three lines:** the run to cover, A1 to A4, one writer in that order, in the hop and the cover move. The body at his cover, A5, which begins with a measurement. And A6, which is not one feature but a standing aim: a set of driven moves for getting a soldier round structures and ground, of which the first two lines supply the first pieces.

| | Feature | Evidence in hand | Next step |
| --- | --- | --- | --- |
| A1 | **A wounded soldier with sound legs may hop** | 313 of 903 refused as wounded, 4% of all requests, 3.3 s to 2 m against 1.8 to 1.9 s for a hop | Build. One condition and a test |
| A2 | **The moving start:** the hop stops a moving soldier and turns him meanwhile; upright run, kneel on arrival; cover at 90° or more; 1.3 m and 0.8 m of free ground past the spot, or an earlier brake | 0.7 to 0.8 s in lanes, 18% of all requests, hand-back clean | **Build.** Its benchmark is the study's fight run: time to 2 m and to the hold, hits between request and hold. Taken out again if the gain does not appear in fights |
| A3 | **Upright first hop from standing** | 0.4 to 0.6 s at the start, and a faster run. Whether he is hit more is not known | After A2, with the same fight run |
| A4 | The wait before a walk; finishing a leg when an order replaces the run | Not examined. 23% of runs are called off | A reader over the fight logs already held, then decide |
| A5 | **Fighting from cover, as routines by the kind of place.** A soldier at his cover gets a shot out and himself back by what his body can do there: lean round an end, the stance that just clears the top, a driven step sideways to the place where either works, and back. Each kind of place gets its own way of doing it, with today's behaviour as the fallback ([below](#a5-routines-by-the-kind-of-place)) | **Asked for by the maintainer on 24 December.** v1.28 ships a rise, one walk to the right-hand edge and a kneeling lean, the lean experimental and off. See [below](#a5-what-is-known) | **A measurement first, as for the run to cover:** what the body can do at a wall, how long each way out and back takes, how exactly a driven step places him and how much of him shows. Then the build |
| A6 | **A toolkit for moving round structures and ground.** Driven moves a decision can choose from, each with a known cost, a check of its ground, one owner and a clean hand-back: the run to a spot, the stop with the turn in it, a step that ends where it was asked to, and on those a way round a corner, through a doorway, over a low wall and back from an edge | **Asked for by the maintainer on 24 December,** together with a second look at ways rejected before. See [below](#a6-a-toolkit-for-moving-round-structures-and-ground) | Starts inside A5's measurement, which becomes the first entries of its catalogue. Then one move at a time, each given to the maintainer as a small mission to watch before it is judged by numbers |

`claude/leaderless_cover` also brakes a running man and hops him. Whatever is decided about it, the writer of A2 takes its hop code over.

#### A5: what is known

- **The lean works and almost never happens.** From the right spot a kneeling soldier fires round the end of a wall within half a second with his torso screened: 43 of 44 who leaned hit their man ([study](../research/native_lateral_adjustment.md)). The spot is a band 0.1 to 0.2 m wide. A soldier who stops at cover lands half a metre to a metre deeper, and in the natural encounter nobody reached the band.
- **The walk to the edge cannot place him that exactly.** It recovered a firing angle for 14 of 45, with less of the shoulder covered and more hits taken ([record](../plans/cover_edge_response.md)).
- **So the missing piece is placement, which is what driving the body is for.** A driven step sideways that ends in the band, then the lean, and the same step back. A player does all three with his own keys, so it is within the charter's line. Aiming stays the soldier's.
- **Not known:** which sideways steps and stances the engine offers a rifleman and what each takes; whether a driven step can end within 0.1 m; the same for the top of a low wall, where the question is the stance and not the side; other weapons; how it looks.
- **It serves B2.** B2 decides that he fights from here or steps to the edge. A5 is how his body does it. The measurement runs beside B2's groundwork and feeds B2's plan.
- **At its end the lean stops being a setting of its own.** One option fewer.

#### A5: routines by the kind of place

**Proposed by the maintainer on 24 December, and taken as A5's shape.** Beside "holding cover" there is "fighting from this kind of cover": from the corner of a building, from behind a low wall or fence, from a window. These are the *how*. The decision is the *what*, and stays where it is.

**Three layers, each asking only the one below.**

| Layer | Answers | Where |
| --- | --- | --- |
| Decision | Fight from here, step to the edge, move, leave. Whom to fight. When to stop | Stream B |
| **Routine** | How the body fights from this kind of place | A5 |
| Tool | One driven move: a step, a lean, a change of stance, a turn | [A6](#a6-a-toolkit-for-moving-round-structures-and-ground) |

**A routine answers four questions and nothing else.**

1. **Does it apply here, and where should he stand?** Read from the shape of the place: where the end is, how high the top, whether there is an opening. By rays and not by the names of objects, so that it holds on any map and with any mod's buildings. The answer includes the routine's [anchor](#a5-seating-him-at-the-anchor): the one place, facing and stance it starts from.
2. **What would it give?** Time to the first shot, what of him shows meanwhile, time to be back. This is the price the decision compares.
3. **Do one turn of it:** out, fire, back.
4. **Stop now.** Back behind his cover, or handed over, within a bound of about a second.

**Rules.**

- **It never decides whether, whom or how long.** The hold stays the owner. An order, a grenade, suppression or a better choice ends the routine at its next safe point, and the bound in question 4 says how soon that is.
- **Today's behaviour is the fallback,** wherever the place is not recognised or a routine gives up. At first that will be most places.
- **A routine is built from tools and holds no way of moving of its own.** Otherwise each special case repeats the ground check and the hand-back, and one of them gets it wrong.
- **No setting for each.** All behind the body dev feature. At release they are the mod's behaviour, and the lean's own experimental setting goes.

**The corner comes first.** *The maintainer, 24 December:* it is the simple case, and a great deal of fighting among buildings comes out of it.

**Recognising a corner: a first heuristic.** *From the maintainer's sketch of 24 December, offered as an illustration of what is possible and not as a prescription.* A corner serves toward one threat when two rooms are both there:

- **room to be hidden:** a man's width of free ground from which that threat sees none of him;
- **room to come out:** free ground beside it, past the edge, from which he sees the threat.

| Case in the sketch | Hidden | Out | Corner routine |
| --- | --- | --- | --- |
| The outer corner of a house, open ground past the edge, the enemy along the far face | Yes | Yes | Yes |
| The same corner with a crate standing where he would come out | Yes | No | Not toward that enemy. The crate's own far corner serves toward an enemy on the other side |
| A jog in a wall, narrower than a man | No | Yes | No |

It is directional by construction: the same stones are a corner toward one enemy and nothing toward another. The maintainer's suggestion for finding it is two walls that meet at 70 to 110°.

**The coordinator's reading, for assignment 4 to test.**

- **The two rooms are the test. The angle describes what was found.** Asked as "what can this threat see from here, and from one step to the side", the same test also finds the end of a free wall, the side of a vehicle and the edge of a rock, with no angle known. The angle then tells a house corner from those, which matters for what covers his back and later for going round it.
- **The angle can be read.** A house in Arma is one object, so its walls are found by rays in any case. A ray returns the face it hit and which way that face points, so two rays give the angle between two faces. *Verify on house walls and on rocks.*
- **The shipped lean already asks both questions, only where he happens to kneel:** eye and muzzle clear toward the estimate, three points of the torso screened, in the lean and after it. Missing are the search for the place when the cover is chosen, so that he goes to the hidden room itself, and a check of the ground he comes out onto.
- **Two sizes.** For the lean the room to come out is the band of 0.1 to 0.2 m. For a step out it is a body's width of free ground, which is the crate's case.
- **Right or left changes the price, not the answer.** More of him shows on one side. That belongs in what the routine says it would give.
- **The threat's place is the perceived one, with its error.** The opening is asked again before every turn.
- **The routine is asked toward one threat.** Whether the hidden room is also safe from the others is the cover choice's question, as today.

Assignment 3 counts with the same two tests how often a hold on a real map has a corner toward the threat. Assignment 4 builds the sketch's three cases as lanes.

**The first routines.**

| Place | Today | The routine |
| --- | --- | --- |
| Anywhere (the fallback) | The rise and the peek of v1.28 | Unchanged |
| **Behind a low top:** wall, fence, sandbags, a car | The same rise, whatever the height | The stance that just clears the top, and down again |
| **At an end:** the corner of a building, the end of a wall | The kneeling lean, where he happens to stand in its band, which is almost never | The step into the band, the lean, the step back. Later the corner a slice at a time |
| **At an opening:** a window, a gap | Arma's own behaviour at a building position | **Last.** Indoors the body is Arma's, and missions place soldiers at windows with their own locks. Where a mission has locked his path the routine takes no step |

**What it should change in play.**

- **A soldier whose place gives him shots stays there longer, with no timer added.** Staying is credited with what the routine delivers. A hold ends today as "threat lost" after ten seconds without a sighting of his own; a routine that gets him sightings keeps it alive by itself.
- **It answers the earlier remark that soldiers in cover are too static.** Static meant blind and still. A man who comes out, fires and goes back is neither.
- **Variation without dice,** as an idea to test: shot at while out at one end, he comes out next at the other height or the other end, where the place has one.

**Cautions.**

- **Recognising the place is the hard part, not the animation.** Real maps are rocks, wrecks and broken walls. A count comes first: at what kinds of place soldiers hold on a real map, and how many of those the first two routines would recognise.
- **The decision must be able to tell what ran.** Each turn of a routine goes into the funnel: recognised, offered, begun, out, fired, back, and why it ended.
- **Within the charter as it stands.** Posture and peeking at cover are in scope, a player does each of these with his own keys, and the routine is always under the decision.

#### A5: seating him at the anchor

**Proposed by the maintainer on 24 December:** a soldier near one of these places is drawn onto its standard starting point, so that every routine begins from the same baseline, such as the same distance from the edge of a corner. Whether before the move or after it was left open.

**Both, at two scales.**

| When | What | Why there |
| --- | --- | --- |
| **When the cover is chosen** | If the chosen spot lies within the catchment of a recognised place, his destination becomes its anchor. The choice between covers is not changed, only the last metre of where he is sent | He should run to the right place, not be corrected for the wrong one |
| **On arrival** | If he stands within the catchment and not on the anchor, one driven step seats him: to the place, facing and stance | Arma does not deliver him that exactly. Stops at cover land 0.5 to 1 m deep, the lean's band is 0.1 to 0.2 m, and `moveTo` ignores a goal nearer than a metre |
| **After every turn** | "Back" means back to the anchor | The lean left him 0.17 m further out each time and walked him out of his cover. Returning to one point ends that |

**What it buys.**

- **One baseline for each routine.** Its timing and what shows of him are measured from one place, so what the routine says it would give is true where he stands.
- **Lanes measure the routine from the anchor only.** Fights then measure something else: how often he was seated. Recognised, aimed at, arrived within the catchment, seated, turns taken.
- **Less to build.** The routine has no case for "half a metre too deep".

**Limits.**

- **Seated by a step, never moved by a jump.** A player shuffles into place. Setting his position is a teleport and stays out.
- **One step, decided once.** Outside the catchment, or where the step is refused, he fights from where he stands by the fallback.
- **Both rooms are kept for him.** The anchor and the room to come out are reserved, or a squadmate becomes the crate of the [sketch](#a5-routines-by-the-kind-of-place).
- **The hold owns it.** No step under a mission's lock on his path, and none once an order has replaced the hold.

**To be measured by assignment 4:** where the anchor lies for the corner (distance from the edge and from the wall), how near a driven step ends to it, and from how far it may fetch him, which sets the catchment. The [earlier trial of three depths at the end of one wall](../research/reachable_cover.md) is the precedent for changing the last metre at the choice: 119 of 152 lasting screens against 23.

#### A6: a toolkit for moving round structures and ground

**The aim, from the maintainer on 24 December.** A mod like bCombat must in the end give its soldiers better ways to move round structures and terrain than Arma's planner does. The animation system can do more than the work so far has asked of it. Not to copy what other mods show, such as slicing a corner, but to keep trying for such behaviour here, with missions, orders and perceived knowledge as the limits.

**Where the body stops today.**

- **The hop is the only driven move, and it works on bare ground.** It refuses a spot that is not on the terrain itself (a floor, a bridge, a pier, a rock), a spot under a roof and a height difference above 1.2 m. It knows two straight legs with one turn of at most 75°, or follows a route planned for it. A spot inside a building is not offered to it at all. Everything else is `doMove`: Arma's planner, with its waits.
- **Driven strides to the side and backward exist and are fast.** A standing soldier gained 2 m backward in 1.2 s with a driven stride, against 2.8 s today ([body study](../research/body_floor.md)). Only the run was measured. The slow step with the rifle up, which is the one that matters at a wall or a corner, was not.
- **The fights we measure with see little of this.** In 138 held fights of 24 against 24, on broken ground and in a village of about ten houses, of 13,574 cover moves ordered one was refused a hop for a roof, 301 (2%) for an obstacle, and 414 hops (3%) ended on something in the way. Whether a soldier went into a house is not marked in those records. So "no gain in the benchmark" says little here until a scene asks the question and a record can answer it ([C3](#c-what-the-features-need)).

**The tools.** Each is something a player's soldier does with his own keys, at his own speed.

| Tool | State |
| --- | --- |
| Run to a spot | Shipped: the hop |
| Stop, turn and run | A2 |
| **A step that ends where it was asked to,** to the side or back, rifle up | A5's measurement. The base of everything below. Its first use is [seating him at the anchor](#a5-seating-him-at-the-anchor) |
| Step out from cover and back; the stance that just clears the top | A5 |
| **Round a corner a slice at a time:** short steps on an arc round the corner, facing it, stopping when he sees what he expected or the far side is clear | After the step is measured. In body terms it is the step repeated with a turn |
| Back away into cover, facing the enemy | After the step is measured |
| Over a low wall | Feet clear 0.80 m and fail at 0.95 m. Needs a mission to watch and the maintainer's eye |
| Through a doorway, on a floor, under a roof | Refused today. First a count on a real map of how often, then a probe of what a driven body does on a floor and a stair |

**How a tool is judged.** In this order, and a later step never closes an earlier one:

1. **Can the body do it, and how does it look?** A lane measurement, and a small mission the maintainer can open and watch: the test servers have no screen, and how a body looks is judged in the game. This is where persistence belongs: an animation that does not do it is followed by the next one, and by a different way of stopping, before the move is given up.
2. **Is it safe, and is it handed back?** A driven body passes through walls and men, so every tool checks the ground it will use and stays on it. Mission locks are read by the tool itself, because a driven animation ignores them. One owner, and the order he had comes back.
3. **Only then: when should he choose it?** That is stream B's question, on what he perceives.

**"It moved him" is judged by where he ends:** is he protected there, can he fight from there, is he within his leash, and does he come back when the reason is gone.

**What stays as it is.** Orders, then formation, then initiative. Mission locks. No knowledge he has not perceived: he rounds a corner because he heard or saw something beyond it, or because it lies on his way with an enemy known near. No animation faster than it plays, no turn faster than a player's, no aiming for him. And the charter's line on squads: one soldier taking a corner well is in scope. Two soldiers assigned to clear a house is a squad plan, and stays out unless the maintainer moves that line.

**Rejected before, read again.** What was turned down in the studies of the last weeks, by the kind of reason.

| Tried | Turned down because | Kind of reason | Now |
| --- | --- | --- | --- |
| Braking an animation by script, and correcting a soldier's place more than once, at the edge of his cover ([record](../plans/cover_edge_response.md)) | Ruled out in the study's brief, before anything was measured | Scope, as then read | **The reason is gone.** It is A5's method |
| A timed step to the side with a brake ([study](../research/cover_participation.md#the-animated-step-after-an-actual-approach)) | No dependable length: 0.4 m, 1.1 m, and five of 72 ran four metres when the brake came before the animation had begun. The ground was checked once and not reserved | He ended elsewhere, and a safety fault | **Again, by another method:** stop him by where he is, every frame, as the hop steers. The moving-start prototype stayed within 0.28 m of its checked ground in 3,586 takeovers. Reserving the ground stays a requirement |
| The lean's own 0.17 m sideways step as a way to place him ([record](../plans/native_lateral_adjustment.md)) | "Movement with accumulating drift", left for a study of its own | He ended elsewhere | **Again,** in A5: drift is a thing to measure and correct |
| The lean from standing | A larger leftover shift than kneeling, and the comparison of that study did not keep standing soldiers in a lean | He ended elsewhere, and the benchmark | **Again,** in A5 |
| A higher kneel behind low cover ([record](../plans/fighting_from_cover.md)) | Gave up shots without a reliable gain in fully screened shooting | Benchmark | **Again,** as the stance that just clears the top, against measured wall heights |
| A different spot at the same wall, tried at three depths ([study](../research/reachable_cover.md)) | 119 of 152 lasting screens against 23, but 4 m less progress in a minute, and no gain in survival shown | Benchmark, and he ended elsewhere | **Again, under B4.** The lost progress is a cost under a move order. With no order it is the behaviour asked for |
| The step out of a squadmate's line of fire, experimental and off | Waits for a comparison on crossing scenes that was never run. It is carried by a `doMove` of 2 m to the side, 1.7 to 2.5 s from rest | Not judged | **Again** once the driven step exists: the same decision with a faster body |
| A walk to the edge and the lean after it | `moveTo` ignores a goal nearer than a metre | Engine fact | **Stands, and is the argument for the driven step** |
| `AdjustR` and `AdjustL` given as actions | Seven seconds without fire, movement or a change of stance | Engine fact | Stands. The transition played directly is the way in use |
| Placing him with `switchMove` | Seen on one machine only, and a jump | Locality, and it is not a movement | Stands |
| Firing during a driven run | The run animation forbids it | Engine fact, for the run | Stands for the run. **Not known for the slow step with the rifle up:** the first thing to measure |
| CARELESS for a whole walk; writing his destination every frame; making him forget the enemy ([record](../plans/steady_travel.md)) | Can stay with him for good after a transfer and cannot be told from a mission's own; overwritten at 60 frames a second; throws away what he knows | Mission compatibility, engine, perceived knowledge | Stand. These are the reasons that should close a way |
| A hop under a roof, on a floor, a bridge or a pier | The check cannot prove the ground | Safety | Stands until the check can. The work is on the check, not on the rule |
| Stepping over a low wall | "Low": nobody has looked at it | Not judged | A mission for the maintainer to watch |

**What changes in the plan.** Assignment 4 measures the step as a tool, not only as a way into the lean: to the side and back in each stance, whether he can fire during it, how near to a mark it ends, and what Arma does with him afterwards. It delivers a mission to watch with its numbers. C3 gets lanes at a corner and at a doorway. Nothing else is added to the first round: the corner and the doorway wait for what the step turns out to be.

### B. Decisions: fight from cover, and cover to cover

One writer. **The order is B2, then B4.** B3 is welcome and not pressing. B1 is set aside. All behind a second dev feature, **Cover** (`bcombat_dev_cover`), agreed by the maintainer on 25 December.

**Settled for B2 by the maintainer on 25 December,** from the [holds research](../research/holds_and_places.md): a squadmate's own sight time may date his report, within the squad and no further; a heard shot keeps the threat alive and is not a view; staying in cover resists the formation no further than today's leash. Recorded with the [draft plan](../plans/blind_hold_return.md#decisions-for-the-maintainer).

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
| C4 | **Getting more out of the machine** ([below](#how-experiments-are-run)): rules for every assignment from the first day, three measurements by the coordinator, and two small additions to the tools | Asked for by the maintainer on 24 December. The machine was a tenth busy over the last hours of research and review |
| C3 | **A scene with cover every 10 to 20 m, lanes at a corner and at a doorway, and the dry runs on a real map** | The panel's open scenes have 45 to 50 m between covers. Its village has streets and houses, and no record of what the body does at them. B4 and A6 cannot show there, and A2's ground check has only seen flat lanes |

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

**Under way since the evening of 24 December,** on the maintainer's word: four Claude sessions, each on a branch and worktree of its own from master `27917665`. The two builds run at high effort, the two research assignments at the highest, since their method is not known in advance. Since 25 December all run on Opus 5.6. They touch different things and run together.

| | Branch | First delivery |
| --- | --- | --- |
| 1 | `claude/body_dev` | The dev feature `bcombat_dev_body`, A1 behind it, and the plan for A2 with no code for it yet. Resumed for A2's build once the records are merged |
| 2 | `claude/funnel_records` | C2 alone. Resumed for C1 and the two additions to the queue |
| 3 | `claude/holds_groundwork` | The whole of its row |
| 4 | `claude/step_and_corner` | The whole of its row |

**State on 25 December, early.** Assignments 1 and 2 have delivered their first parts, which are merged, and run on with their second: the build of A2 on `claude/body_moving_start`, and C1 with the release guard on `claude/dev_compare`. Assignment 3 has delivered a draft, which is merged as research. Assignment 4 runs on, taken over by a second contributor from the first one's handoff.

- **Records, second delivery** (`claude/dev_compare` `e2add79a`), reviewed and **merged on the maintainer's word, 25 December:** one build against itself with a setting or the records on one side only (`ab --base . --head . --head-setting bcombat_dev_body=true`), the standard panel in one command in blocks that stop when a stated rule is met or refuted (`tools/panel.py`), a release guard inside the self-test, and the diagnostics setting `bcombat_dev_mode` renamed `bcombat_diagnostic_overlays`. The coordinator's replay on a local merge with master: build, self-test with the guard, five offline test files, the full suite at 105 passed with no script error, and a one-sided run in which 0 of 18 wounded soldiers hopped on the side without the switch and 18 of 18 on the side with it.
  - **After its merge:** the fights of the shelf are run again with the panel command, since the benchmark mission and the fight observer have changed and old runs no longer pool with new ones. The old name in `settings_1_26.md` is corrected. The release procedure gains two lines: the self-test before a tag, and `Unreleased` back on top of the changelog after it.
  - `test_c3_hop_guards` failed 21 of 356 times in other checkouts' histories, with three different messages. It is with the builder of A2.
- **Beside the four, at the maintainer's request (25 December), merged the same day:** the developer overlay draws the path a soldier is on (`claude/overlay_paths` `06d979f2`). A run the mod steers is a solid line read from the hop's record, marked `direct route` when it is a long one round obstacles and `hop` otherwise, colours unchanged. Arma's reported plan is dashed. Where no path is known the old straight line stays, faint. The marker counts the metres left along the path. Overlay only, no behaviour: with the overlay off no handler, record or loop exists. The coordinator's replay on the tested revision, which already holds master: build, self-test, and the full suite at 106 passed with no script error and the locality test passing. **Nobody has seen the picture yet:** the server has no screen, so the tests check what is collected and sent. To look at in a playtest: the lines on slopes and in towns, whether the faint line is faint enough and still visible by day, and frame rate with 40 soldiers in view. Two engine facts from its probe are in the root guide: followers in step with their leader raise no `PathCalculated`, and in COMBAT Arma plans about 25 m at a time. The overlay reads `route`, `path`, `leg`, `dest` and `start` from the hop's record, so a change to those names in the hop must change the overlay with it.
- **An order ends the fire pause, delivered and merged on 26 December** (`claude/order_ends_pause` `6fe5a7b2`; the contributor's figures; suite 109 of 109).
  - **With the repair he covers his first metre about as fast as plain Arma's soldier:** a rifleman firing 3.1 s against 6.9 s with the rule off and 4.2 s on plain Arma; a machine gunner 3.3 s against never, and 3.3 s on plain Arma.
  - **How it knows of an order:** it reads his command, his plan and his squad's waypoint on every look of the fire task and compares with the reading before; the mod's own orders are marked where they are given. The pause is held at a speed of 0.01 in place of 0, so that a mission's own `forceSpeed 0` reads differently and stays.
  - **The price:** rounds before he leaves, a machine gunner 65 to 22, a rifleman 8.5 to 4.8.
  - **One state misses its rule:** a soldier with no task of the mod at the order takes 8.1 s with the repair and without, against 4.3 s on plain Arma. No pause holds him; Arma's own attack order came over the order in 31 of 79 against 17 of 259 on plain Arma. Whether the mod's fire makes Arma order more attacks was not examined.
  - **In 24 against 24** seven of eight figures are within the floors; defenders alive lean up by about 0.04 over 60 pairs, neither shown nor excluded. Five pauses in 80 fights ended with no order given, where Arma sends a squad without a waypoint somewhere itself.
  - **The coordinator's review, 26 December:** the whole change under `addons/` read. Tiers and a full suite pass on the branch (109 of 109, no script error) and again on the branch merged with master `04745ac2` (109 of 109). The test holds a case for an order given in the frame a danger reaction takes the fire task over. A pause speed of 0.01 reads like 0 in every other place that asks for the forced speed. One question went to the builder (**the repair is delivered on `claude/order_edge_walk` `50fd1339`:** one condition in `bcombat_fnc_order_new`, a point under the mod's own STOP counts as a "moveto" order only when it is more than 3 m from him; a new lane in `test_edge_response` fails without it, 0 of 6, and passes 20 of 20 with it; the builder's suite 109 of 109 on the second run, after one failure of `test_attack_codex`, which is on the list of unsteady tests. The builder corrects his example: an edge walk is allowed only without an active waypoint, so the order that was lost was always one already carried out. **His open question:** under the mod's own cover stop a waypoint already carried out goes on counting as a standing order, so he takes no fire pause there; whether it should stand only while it is the squad's current one is not sized. **Merged on 26 December on the maintainer's word,** after the coordinator's tiers and a full suite on the merged tree, 109 of 109 with no script error. The open question stays open): the edge walk's `moveTo` is not marked as the mod's own. **Answered by reading, nothing run:** it can read as somebody's "moveto" order when a fire task follows a completed edge walk within the 10 s memory. No pause is lost or refused by it, since the point is under 3 m away. One side effect is real: the false reading overwrites and then clears a true order on record, such as a leader's new waypoint, so his next fire task may pause although that order stands. The builder's repair, not built: count a "moveto" as new only when its point is more than 3 m away, one condition in `bcombat_fnc_order_new`; marking the walk as the mod's own would wipe the reading and could make an order that arrives during the walk look old. **A follow-up for the maintainer's word.** **Merged on 26 December on the maintainer's word;** the merged tree differs from the tested one in workpad notes only.
  - **For the coordinator's review:** the reading is 140 lines of inference from polled state. A mod order that is not marked would read as somebody else's; the edge walk's `moveTo` and the sidestep's second `doMove` are not marked.
  - **Passed on by the builder:** `bench_combat_order.sqf:233` and `bench_cover_route.sqf:69` take `_forEachIndex` inside `apply`, which does not define it, so their ground-gained figures need a second look. And twelve replays of a fixture with a script error logged none.
- **Four tools branches merged on 26 December, on the maintainer's word:** `claude/record_reader`, `claude/cover_scenes`, `claude/village_houses` and `claude/pair_symmetry`, with the reviewer's corrections made by the coordinator (the corner's floor is about nine lanes of 24; the line on the houses in the root guide says what the probe shows). Tiers and the tools' own tests pass on the merged tree, full suite 107 of 107 with no script error. `claude/queue_classes` went back to its builder for its two faults. The village of the standard panel has changed. The control on the shelf was run again on master `74949a13`, with the order repair merged (panel `eca8d273`, every pair kept): the floors are as before, on the repaired village too ([shelf control](shelf_control.md)).
- **The two faults of `claude/queue_classes` repaired, 26 December** (`3c935837`, with master `04745ac2` merged in; the contributor's figures; suite 107 of 107; the coordinator has read the repair).
  - **Swap:** servers are now found by the program they were started as, one function for the queue and its status. All 21 live Arma processes called themselves `rvMain`. With 20 servers up the queue read 0.57 GiB in swap, as a separate sum over `/proc` did. The test now uses processes as a real host shows them and fails with the old match put back.
  - **`--background` in a checkout from before the class is refused,** exit 2 and nothing started, with the ways on named. A warning would not do: such runs start when nobody watches. `BCOMBAT_ARMA_BACKGROUND=1` given to an old harness directly is still ignored without a word.
  - **Open:** no background run finished after the repair, because the coordinator's panel always had an ordinary request in line, which is the first limit the record states. Fewer servers may start on a busy night now that swap counts; by how much is not measured.
- **The four tools branches, reviewed on 26 December by an independent reviewer** at the maintainer's suggestion (local merges with master, tiers, one full suite at 107 of 107 on the scenes with the repaired tests, every new benchmark run once, 52 servers). Nothing under `addons/` in any of them and their histories are clean.
  - **`claude/record_reader`: merge as it is.** Eleven built cases of cut or disagreeing logs are all refused. Over 1,893 logs on disk the old and new reader agree, and two more are read.
  - **`claude/queue_classes`: two changes first.** The count of compressed swap never sees a real server: it looks for a process called `arma3server_x64` and the 2.22 server's is `rvMain`, so with 15 servers up it read 0 where 3.1 GiB lay in swap, and its test writes the expected name into a made-up `/proc`. And `--background` becomes an ordinary run without a word in any checkout that has the queue and not this commit. Nothing was found that makes ordinary runs less safe than today. A background run can wait without bound, and an ordinary run can wait for one background mission to end: to be said in the record.
  - **`claude/cover_scenes`: one figure to correct.** Lanes of one mission move together, so two copies of one build differ by seven or more lanes of 24 at the house corner 15% of the time. The floor is about nine lanes, not seven. Code and floors of the close fights check out.
  - **`claude/village_houses`: wording.** The proposed line for the root guide says more than the probe shows: the small house gives no route at height 0, the big one a route in rarely and out about every second time, and 3 cm was tried on VR only. That the standard village changes for anyone comparing with older runs is to be said on the shelf page.
  - **Found on the way, on master already:** 516 logs on this machine crash the records reader with a missing `id`. Not traced.
- **Corners against his other known enemies, delivered on 26 December** (`claude/corner_known_enemies` `96cd3c20`, a merge of the corner routine and B2's branch; both dev switches must be on; the contributor's figures; suite 114 of 114).
  - **A coin in 48 fights, 1,212 tosses, the 30 s after each:** hits dealt 0.39 against 0.27, the interval +0.03 to +0.22; hits taken 0.29 against 0.33. The rule written first is passed. So the routine's gain repeats on the build with the new ways of holding fire and of moving in a stride.
  - **For an enemy other than the one he fights,** seen by a living squadmate: hits dealt 0.48 against 0.24. They stay. **Enemies known by report only** show nothing and stay out.
  - **The coordinator's count of 190 offers to 433 does not hold:** with the gate on a squad's view it is 41 corners a fight against 30.
  - **A man without a view is now sent by B2's comparison,** through its hook. This is where the two lines meet, and it is the first use of B2's groundwork that shows a gain.
  - **A correction:** holding a hidden man's fire through the weapon's shot timer leaks. In a longer probe 9 of 64 men in full view fired while held, about one round in thirty. In fights it is 0.03 rounds a man.
  - **Open:** four turns of ten find nobody to fire at. No whole-fight panel for harm was run for this change. Nobody has watched it.
- **The hold without a leader and the wounded walk, behind the body's dev switch, delivered on 26 December** (`claude/body_leaderless` `1bd2e861`, which contains `claude/body_walk_arrival`; the contributor's figures; suite 114 of 114 on `928ceb66`; not reviewed by the coordinator).
  - **What it does.** A soldier whose leader has just fallen stays in the cover he reached, where today Arma's missing leader loses his orders; `bcombat_leaderless_cover = 0` switches this part off alone. A soldier with wounded legs walks on past the ten-second limit while he still gets nearer, for 25 s at most.
  - **The walking ambush at 80 m in YELLOW, 48 missions, 216 squads an arm, the switch on in both and only the hold differing:** runs to cover ended as "order replaced" 5.2% against 20.1%; runs that hold the cover 66% against 55%. Deaths among the other five in the 20 s after the leader fell 1.50 against 1.59, not shown.
  - **A cost, found afterwards and not in the rule: the squad shoots and kills less after its leader falls.** Rounds a living second in the next 10 s 0.61 against 0.76. Kills of the three ambushers after the fall 0.87 against 1.31, the interval −0.69 to −0.19. Their own deaths do not differ. The cause is not known: a man on a hop does not fire, and a held man fires less from the second to the fifth second of his hold. The earlier branch had this doubt under RED only.
  - **Of 54 requests given up, 47 were men with wounded legs,** who cannot hop and cannot begin the longer walk while nobody leads.
  - **Where the lost fire goes, sized on 26 December from the same 48 missions** (the builder's reading; looked at after the panel was seen). Of 0.15 rounds a living second lost in the first 10 s: more running 0.03, the men held without a leader 0.08 (0.04 if only the first 5 s of a hold count), left over 0.04. So the held men are a quarter to a half of it, and running is little. Of 0.51 kills a squad lost in 20 s where the leader fell, fewer kills for each round fired are 0.24 with an interval that reaches zero, the held men's fire 0.12, fewer living seconds 0.09.
  - **Part of the drop is chance from before the fall:** squads with the hold had 3.85 other men left against 4.13 and their leader fell 2.6 s later. With that taken out the drop is 0.12 rounds a second in 10 s and the kills 0.44 [0.18, 0.72].
  - **A held man fires 0.86 rounds a second against 1.32 for the same man with nothing holding him,** and more than a man in an ordinary hold (0.60). In seconds 2 to 5 of the hold 71% fire against 84%; two thirds of the gap is men who fire but less, a third men who are silent. **Whether the silent ones cannot see or can and do not shoot the records cannot say:** they hold no sight or posture after a hold begins. That needs new missions with an observer; not begun.
  - **With master merged (`cb3791dd`):** no change to the mod was needed beyond the merge. Every order the body line gives goes through a function the order repair marks. The hold without a leader uses the same forced speed as the fire pause, 0.01; by reading the two never lie on one man, and a new test (`test_body_orders`, 20 of 20) holds a firing man in the hold who gets a new leader with and without an order, and the mission's `forceSpeed 0`.
  - **For the maintainer when watching:** does the squad still fight back in the ten seconds after its leader falls, or do too many sit in cover, in YELLOW and in RED?
  - **Open:** RED not run again; the larger panel for the wounded walk; the shard plan must be made again at integration.
- **The walk to cover that stops in the open, confirmed and repaired, the repair left off** (`claude/body_walk_arrival` `02eab8fd`; the contributor's figures; suite 110 of 110 on the second run).
  - **It is the mod's own arrival test.** In 83 of 90 walks Arma's move was still running when the mod's stop came, 0.90 m before the spot. He never closes the rest: the middle of him is open in 72% at the hold and 57% five seconds later.
  - **Arma itself ends a `doMove` 0.5 to 1.0 m before its goal,** so asking for "hidden" at the spot would not mend it.
  - **Two repairs failed their rules.** The third works: one order whose goal lies 1.2 m past the spot, and the mod stops him once both shoulders are hidden. A fresh panel of 120 missions, 174 walks: a shoulder open one second after the hold 0% against 80%; an enemy who knows him sees his place 0% against 47%. Hits in 20 s 0.82 against 1.04, not shown. The price is 0.43 s in the last metre.
  - **It missed two limits by one man each** (dead after 2 s +5.4 points for a limit of 5, no hold after 2 s +6.0), so by its rule it is off: `bcombat_cover_walk_past`.
  - **Orders in the last metre win within 0.6 s,** tested. Watch in play for an unhurt runner sliding up to 1.7 m past the spot.
  - **Open:** 16% of requests with such a walk end as "order replaced" in the ambush, alike in both arms. Probably the leader's death again, as the record on called-off runs found; not checked.
- **B3's trace, delivered in the night** (`claude/route_rushes` `cd88c54a`; no mod code; the contributor's figures; plan, table of the five earlier negatives and the rule committed before the trace ran). 48 fights, 29,812 looks at attackers under a move order.
  - **It passes its rule, on dense ground only.** A spot ahead within 15 m, screened from every known enemy and reached unseen or in under 2 s: 29% of free looks on the close ground and in the Altis village, 0.8% on the two shelf scenes. Where there is one he gains under 4 m in the next 6 s in 77 and 82% of cases. So the ground ahead is there and goes unused, where cover is dense.
  - **These men are not pinned:** 4% are being shot at and 1% are open to a known enemy. For a follower, his leader stands too in three cases of four. **The whole squad is slow, not single men.**
  - **Fire pauses do not explain it:** 1 to 2% of looks on the dense scenes. Arma's own attack order holds 61% of the looks on Altis.
  - **A rush would put many ahead of the squad,** over 15 m ahead of its middle in 29 and 43%. Kept within 10 m ahead of his leader the spots fall to 16%, and the rule would fail. He can fire from 1% of the spots.
  - **Today:** he stands in 69 to 82% of looks and gains 0.23 to 0.32 m a second. His runs to cover end to the side or level more than forward.
- **An order that waits for a soldier's fire, sized in the night and merged as research** ([record](../research/order_delay.md); lanes of one soldier and an enemy who cannot be hurt at 120 m, five missions an arm; read by the coordinator, the probes not run again).
  - **The mod's fire pause holds an order back.** Time to the first metre after an order, at the median: an idle soldier 1.4 s with the mod and without. A rifleman firing in the open 2.9 s on plain Arma and 8.5 s with the mod. **A machine gunner 3.0 s on plain Arma and not within 20 s with the mod.** With the pause released at the order, 3.2 to 3.6 s.
  - **It makes no difference who gives the order:** a script, a command, a waypoint, a player as leader. No human was in these missions.
  - **How often:** 7% of orders to standing attackers in 24 against 24 met a pause, 2% of those to defenders. Over all orders the mod's soldiers set off sooner than Arma's.
  - **The pause is meant, the wait is a side effect** of `forceSpeed 0` in the fire task with no way out for a new order. An earlier record removed it for a settled cover stop only.
  - **The walk along a wall that never starts is Arma's:** 1.9% of bare `moveTo` orders on plain Arma never move in 20 s. It is about twice as common with the mod loaded, not explained. A real `doMove` elsewhere frees him every time.
- **Where a hop lands, sized and repaired in the night** (`claude/body_landing` `3309c45f`; the contributor's figures; suite 109 of 109).
  - **An ordinary hop ends with a shoulder open to the threat its cover was chosen for** in 9% of cases in 24 against 24 and 12 to 25% in the ambush; the middle of him in 2 to 7%. Half of it is the stop and half the spot itself, mostly near the ends of low cover.
  - **One more stride** where this stop leaves a shoulder open and the next leaves none. Among the 170 hops in 96 missions where it would act, split by a coin: a shoulder open at the hold 1% against 94%, hits in 20 s 0.91 against 1.42, dead after 20 s 21% against 47%, shots 11.6 against 8.0. The builder's caution: the groups are small and the deaths are more than one stride should be worth. It concerns about two men a fight.
  - **The walk to cover lands far worse than the hop,** and is next: the middle of him open at the hold in 49% of walks in the ambush and 22% in 24 against 24, though the spot is screened in 93 and 86%. Read from the code: within 1 m of the spot the arrival is accepted without asking whether the cover hides him.
  - **Hops round a corner end as `blocked`** in 13% of route hops with corners against 3% of straight ones, about 1.4 a fight, each some 2 s longer. Probably the hop's check looks along his facing and still sees the wall as he comes round. Not built.
- **The houses that could not be entered, explained and repaired in the scenes** (`claude/village_houses` `6b65c347`; the contributor's figures). **It is Arma:** `Land_i_House_Small_01_V1_F` and `Land_i_House_Big_01_V1_F` give a soldier almost no route when they stand exactly on level ground or up to 10 cm into it, with bCombat off as well. Set 3 cm up they work: 8 of 8 in and out. On real maps the ground slopes and it hardly shows. The scene builder now sets them 10 cm up: in the village 62 of 64 soldiers get in where 21 did. **The village figures of the shelf did not rest on it:** attackers spend under 0.2% of their time in those houses, and the repaired scene against the shelf shows no difference at both frame rates. The fact is proposed for the root guide on that branch.
- **The unsteady tests, repaired in the night** (`claude/steady_tests` `6e256735`; tests and records only, no change to the mod or the harness; the contributor's figures).
  - **Before:** 17 of 36 full suites red in 24 hours over all checkouts, some of them real faults of branches in work. **After:** 10 of 10 green, 1,060 tests, beside other sessions' runs. Ten clean runs exclude a rate above about one in four.
  - **It was never load.** No failure went with long frames or a busy machine. Shards without a client run at 30 frames and the three client shards at about 900, so a plain `-k` replay of a client-shard test ran it at 30 frames and "it passed alone" said nothing. The right replay is `--hc --fixed-shards --repeat N` with the shard's list.
  - **Nine fixture faults in eight tests,** each repaired and replayed 40 to 100 times.
  - **To review:** some fixtures now wait longer or try again, and `test_opening` no longer covers an order given during a danger event. Listed in the record on the branch under "Changes to accepted outcomes".
  - **Three findings about the mod, not changed:** a direct run stops 0.35 m short to 0.72 m past its spot on a 30-frame server with no player near, and one of 120 ended past a low wall, unprotected. When a look has turned into ordinary fire, an explicit `Move` waits for it: 2 of 130 soldiers stood shooting for 3.9 and 6.8 s. About one walk along a wall in 40 never starts before the mod gives it up at 4 s.
- **The trial of driven trips in RED, delivered in the night** (`claude/cover_to_cover_assumed_1` `f512d23c`, behind `bcombat_dev_cover`; the contributor's figures; suite 110 of 110 twice). **It failed its rule.**
  - **A coin in 96 fights, 669 tosses, the 30 s after each:** the man who goes is 13.6 m nearer. He takes 0.26 hits against 0.13 and dies in 6.6% against 3.8%. Hits dealt by him and his squad are the same. His squadmates kill 0.82 against 0.68, the interval +0.02 to +0.30. Dead in the squad are the same.
  - **What the body did:** 63% of trips arrive, in 7.2 s. On arrival he hides again: hidden 96% of the remaining time, an enemy in sight for 11% of it, 1.2 rounds. The ground is gained and not used. A third of his hits fall while he runs.
  - **A hint, not a result:** trips whose whole way was out of view cost +0.08 hits, those partly in view +0.23.
  - **On Altis it is nearly silent,** since six looks in ten there are under Arma's own attack order.
  - **The second coin, ways wholly out of view, 96 more fights and 349 tosses: undecided by its rule.** 12.5 m nearer. Hits taken 0.23 against 0.15, the interval −0.03 to +0.22. Hits dealt by the squad the same. **The squadmates' kills of the first coin do not repeat:** +0.04. The bar makes trips rarer, 1.9 a fight against 3.4, and not clearly cheaper. A way priced as hidden is still in an enemy's sight a tenth of the time, probably because more than half of the trips begin round a corner. On arrival he hides and fires one round.
  - **The step beside his cover is handed to the corner routine** with its interface. Where it shows an enemy, another known enemy has him open in 27, 70 and 37% of cases on the three grounds.
- **The arrival at the cover, found and repaired in the night** (`claude/body_arrival` `d1ec69d5`; the contributor's figures; suite green at the first attempt).
  - **The cause was the spot.** An upright runner often stopped 0.41 m short and stood beside his cover: 17 of 85 places open to an enemy at 80 m, against 3 of 64 for the crouched run. A stop falls only between strides, and an upright stride is 0.76 m on a server that moves him five times a second. The kneel, the turn, what the enemy knows and who owns him were each looked at and are not it.
  - **The change is one more stride** where this stop would be open to the threat his cover was chosen for and the next one screened, with free ground.
  - **With it the upright start gains in fights,** 96 fresh missions, criteria written first: hits in the 20 s after asking 2.90 against 3.31, dead at 20 s 56% against 62%, shots in 20 s 5.5 against 4.3. Open places 2 of 193 at 80 m.
  - **One rule narrowly missed:** hits a second in his first 10 s at the cover +0.04 where +0.03 was allowed.
  - **The takeover never had the fault,** and by the same measures has 10 to 13 points fewer dead at 20 s.
  - **Ordinary crouched hops land open too in the 40 m scene,** 20 of 80. Being sized.
  - **Open:** near a player, where Arma may move him every frame. One upright stop in 70 comes a stride late.
  - **A4, as a reader over the logs held, merged as research** ([runs to cover that are called off](../research/called_off_runs.md); counts, not experiments). Runs are hardly ever called off because someone else wants the soldier elsewhere: the squad's waypoint changed beside 1 of 202 replaced runs. **The two causes are the squad leader's death and the mod's own ten seconds.** In the walking ambush 23% of orders are replaced, 88% of them with the first leader dead; in 24 against 24 it is 3%, and 8% run out of time, three quarters of them wounded men stopped about 9 m short. The wait before a walk is the body starting: 2.1 s for the first half metre from a crouch, 0.9 s with a hop.
  - **Its recommendation: build nothing new.** `claude/leaderless_cover` and `claude/wounded_cover_time` answer the two causes and their premises hold. Both would go behind `bcombat_dev_body`, the leaderless hold first, and it could lift the takeover's refusal under a dead leader. Not to be done: finishing a leg against Arma's own order. **For the maintainer.**
  - **For the cover decision:** the choice of cover does not take his legs into account. Men with wounded legs are sent farther than 12 m in 44% of runs.
- **The corner routine, built and delivered in the night** (`claude/corner_routine` `0697fe46`, behind `bcombat_dev_body`; the contributor's figures, the code not yet reviewed by the coordinator; suite 111 of 111). **The first feature of the round with a gain that shows in fights.**
  - **Measured by a coin inside the fight:** at the moment the routine would act, a toss decides whether it takes the soldier. Both groups are in the same 96 fights of 24 against 24. In the 30 s after the toss: hits dealt 0.29 without and 0.43 with, the interval +0.05 to +0.22. Hits taken 0.30 and 0.25. Killed 0.07 both.
  - **The first build lost men** (hits taken 0.52 to 0.65, killed 0.16 to 0.22) because he was sent to wait just inside the edge. **As delivered he stays where he is until a turn is worth taking,** then walks up to 2.2 m and comes out at once, and not where another enemy he knows would see him.
  - **Funnel:** of 733 who set off, 654 were seated, 609 began a turn, 478 came out and 263 got a round off. The first round comes 1.75 s after the word.
  - **In the corner lanes,** lanes of 24 that hit: house 11 to 19, wall's end 2 to 18, in RED 15 to 23, low wall 15 to 19, wire fence 9 to 9.
  - **Where it wins nothing:** between squads in dense cover without an order. Whole fights show neither gain nor harm; about one hold in five gets a corner. In the village attackers' sustained stops rose by 0.012 over 40 pairs against a limit of 0.013: the loss does not stand, narrowly.
  - **Open:** one turn in three finds nobody to fire at. It looks for a corner against one enemy only; against the others he knows, offers would go from 190 to 433. A mission's `FIREWEAPON` lock given while he hides is lost at the hand-back, which is being closed before it is played.
- **B4's trace, delivered in the night** (`claude/cover_to_cover` `34a9f637`; the contributor's figures; the suite 109 of 109 twice). Looks at a soldier hidden from the enemy his squad knows best with no view for 3 s, in 32 shipped fights. Looks repeat on the same man.
  - **Another cover is rarely where the missing view is.** A cover within 15 m that shows an enemy and hides him when down: 8% in the dense fight without orders, 3% in the open one, 13% in the Altis village. Within 25 m: 18, 12 and 17%.
  - **The view is mostly past the end of the cover he has.** A step of up to 3 m at his own place shows an enemy in 47, 79 and 23% of those looks. Today's held edge walk would have offered a step in 108 of 2,217 looks where a view lies within 2 m.
  - **This is the corner routine's ground,** and the two lines now meet there: the routine's reach along the face, and a forecast that scores the place against every enemy the squad has had in view.
  - **The forecast is good:** a view within 12 s in 36 to 53% of cases where it said yes, 9 to 12% where it said no. It costs 8.7 ms a search, over the limit of 8.
  - **Baseline:** 72% of living seconds screened without a view in these fights.
  - **Not known:** what a trip earns or costs in men, since none was driven.
- **A3, the upright first hop from standing, built and delivered in the night** (`claude/body_upright_start` `3b2066b5`; the contributor's figures, the code not yet reviewed by the coordinator). Suite green at the first attempt.
  - **In lanes** he is 0.6 to 0.9 s sooner at 2 m and 0.9 to 1.2 s sooner at the cover; 720 starts, all arrived, knelt and were released.
  - **In the ambush, a deciding panel of 96 missions with its rule written first:** hits from the request to the hold 1.97 against 2.29, holding within 4 s 54% against 33%, dead after 10 s 57% both. The rule gave "no harm that matters". A first version that braked early failed its panel after one block and was changed.
  - **The cost comes after he arrives, in measures not named beforehand:** in his first 10 s at the cover he is hit nearly twice as often, 0.16 against 0.09 a second. At 80 m he fires 3.4 shots in 20 s against 6.0. He is often still standing when he holds and lies prone more. Not explained.
  - **It reaches few men in the fights held:** one run in 150 to 350 in 24 against 24, 2.3 a mission in the ambush of a walking squad.
  - **The moving start rerun on the final code:** 0.71 s sooner at 2 m and 0.70 s at the cover for turns of 90° and more; it was 0.82 and 0.81 before the gait-change rule.
  - **A caution for every panel of ten:** a one-sided block gave attackers lost 2.7 against 5.0, three standard errors, from five upright starts. That is luck.
- **B2, built and delivered in the night of 25 December** (`claude/blind_hold_assumed_1` `c116da01`; the contributor's figures, the code not yet reviewed by the coordinator). The squad's clock and a comparison of stay, look and go back about every 3 s for a holder without a view, behind `bcombat_dev_cover`. Third version; the first two failed their screens.
  - **A look works when he takes one, and he takes one to three a fight.** In the pose after 0.5 to 0.6 s, a line to the enemy after 0.6 to 0.9 s. Of 3.3 looks a fight on broken ground, 1.9 had the line and 1.0 fired.
  - **24 against 24 comes out the same,** 20 pairs a scene on three scenes: holds with a view or a round +0.4, −2.7 and +1.0 points, none beyond its error. Seconds blind and the length of a hold are unchanged.
  - **Why it stays small:** in 1,759 of 3,183 comparisons his spot shows no place his squad has in view.
  - **The clock alone made men sit longer for nothing,** so both steps are behind one switch.
  - **Open: about one more dead in 48 with the switch on,** +1.1 ±0.4 a fight over 108 pairs. No single scene shows it and a third falls before the switch can act. About 100 more pairs would settle it, and it matters only if this were to become normal behaviour.
  - **The baseline B4 has to move:** over 22 fights soldiers without orders spend 66% of their living seconds screened and seeing nobody. A fight has about 107 runs to cover for incoming fire and 6 to a better position.
- **The close-cover scenes, delivered in the night of 25 December** (`claude/cover_scenes` `04f42d72`; the contributor's figures; nothing under `addons/` changed).
  - **Dry run at six places on Altis.** The next cover toward the enemy stands 10 to 13 m off by the median. **A direct run reaches only 2 to 10% of the next covers ahead,** 39% in walled fields, so going cover to cover will mostly need runs that follow a route. In villages and the town 43 to 50% of the next covers ahead lie under a roof. A corner awaits him at 6 to 19% of the chosen covers.
  - **Close fights** (`bench_close_fight`, `panel.py run --only close`): 24 against 24 with things 13 m apart, one pair of scenes with waypoints and one in which the squads know of the enemy and have no order. Floor at 20 pairs: stops ±0.03, ground gained ±4.4 m, alive ±0.10. They tell a known difference in the action records, not in the panel's own measures at 4 pairs.
  - **Corner lanes** (`bench_corner`): soldiers hold 0.9 to 1.5 m inside the edge, out of the shipped lean's reach. Copies of one build differ by 9 to 15 lanes of 24 at a house corner.
  - **Doorway lanes** (`bench_doorway`), a baseline: going in takes 6 s for a shed and 17 to 22 s for a house, for about 10 m of way.
  - **Eight of the twelve houses of the standard village can hardly be entered on the VR map,** 1 and 2 times in 12, while the same houses on Altis work. Not explained. The village scene of the shelf rests on them.
  - **The suite on that branch was red three times of three,** on `test_peek_arrival`, `test_opening` and `test_cover_intents`, which pass alone.
- **An engine fact found in the night by the corner routine's builder, written up and merged as research** ([when Arma looks again](../research/sight_retest.md), with its probes and a line in the root guide; read by the coordinator, the probes not run again)**:** beyond 50 m Arma tests a soldier's sight of a man again only when the seconds since its last test plus ten times the metres either man has moved since then reach 20. Within 50 m it looks at once.
  - A man who comes out 0.65 m sees a still enemy 13.5 s after the last test, by 2 m at once. A change of stance counts as about 0.47 m. An enemy who moves or fires is seen at once.
  - It holds both ways: a man who stepped back behind a wall keeps a "current" sight time for up to 13 s, and one who came out stays blind as long although `checkVisibility` from his eye says 1.
  - **It touches every rise, peek and step out, and the blind test itself.** A rise against a still enemy beyond 50 m may bring no sight for a quarter of a minute. Passed on to B2's builder. It would explain why turns at 60 m in `bench_corner` brought no round while the 40 m lanes always did.
- **The moving start, delivered in the night of 25 December** (`claude/body_moving_start` `39a9d885`; the contributor's figures, the code not yet reviewed by the coordinator). Tiers pass on the third full suite; the first two each failed tests that pass alone.
  - **In lanes it does what the study said:** 0.82 s sooner to 2 m and 0.81 s sooner at the cover for a turn of 90° and more, at 60 and 30 frames alike. The gain begins near 60° for an upright man. 1,434 takeovers kept to within 0.26 m of the checked ground.
  - **In the ambush it holds up:** 2 m nearer in 1.66 s against 2.70 s, an interval of 0.5 to 1.8 s. 60% hold their cover against 49%, and hits on the way are not higher. 62% of takeovers arrived where 80% was asked; the shipped hop from rest arrived in 58% of the same fights, and the coordinator accepts that as the measure.
  - **In 24 against 24 the whole switch came out worse for the attacker, twice:** ground gained −16 and −28 m, defenders alive +0.12 both times, attackers alive −0.10 and −0.07. Neither part alone shows it, and the takeover happens about once a fight. **Unexplained.** The wounded hop, which is on master behind the switch, alone gave attackers alive −0.06 over ten pairs.
  - **Looked into the same night** (`5d9d15ae`; the contributor's figures). **Most of the size came from a lucky control:** the switch-off missions of those panels gained 77 m and lost 11% of the attackers, where 80 master missions on the shelf gained 64 m and lost 18%. A deciding panel with its rule written first, 40 missions a side: attackers alive −0.02 with an interval of −0.10 to +0.06, ground −6.8 m with −15.6 to +2.1. By its own rule it ends open.
  - **What remains is that more defenders live with the switch on,** +0.08 over all missions. Total deaths are about equal. With the switch for one side only, the side that has it does better and the fight with only the attackers having it looks like a fight without. Per fight the switch acts on 8.4 wounded hops, 5.5 of them the defenders', and 1.3 takeovers.
  - **The wounded hop does its job in fights:** 64% of wounded men hold their cover against 50%, 5% are called off against 18%, 2 m nearer in 2.54 s against 3.06 s. Hits on the way and deaths after 30 s are within chance.
  - **So the attacker's measures of the 24 against 24 are the wrong lens by themselves** for a feature that helps whoever uses it. Both sides and total deaths are reported from here on.
  - **It can be played once the coordinator has reviewed the code.** The gait-change limit is smaller after one more condition, built after the lanes and fights: 10 of 2,012 takeovers more than 0.3 m off the checked ground, the worst 0.48 m.
  - **A third of the men it could take over are refused by a shipped rule:** their leader is running to cover himself.
  - **`test_c3_hop_guards`:** the set-back is Arma's, 4 of 882 soldiers on plain master, about 2 m, after the hop hands `MOVE` back under an attack order. No small repair found.
- **B2's trace, delivered in the night of 25 December** (`claude/blind_hold` `2b1ed7bf`; the contributor's counts, not yet run again by the coordinator). 24 against 24 on one build, 12 fights on each VR scene and 8 in the Altis village.
  - **A sight time of his own is not what keeps a blind holder down.** Of the holds in which a rise would show an enemy's place, 23, 8 and 14 a fight, his own knowledge alone refused 3, 1 and 2. What refuses first is pressure, having fired lately and having been shot at lately.
  - **So B2 as drafted is small.** The squad's clock alone would open one to three rises a fight. The whole comparison opens three to eight at most, and only if it weighs the enemy his spot can show and is asked during the hold. Asked at "threat lost" alone it reaches a fifth of that.
  - **The squad's clock mostly changes how holds end:** about half of the blind "threat lost" holders would stay 11 to 15 s longer. Longer and still blind is what the maintainer finds too static, so the build has to show that staying buys a view or a shot, and the two steps go behind the switch together or not at all.
  - **68 to 87% of holds are blind at every look.** This is the holds research again, from inside the mod: the gain is in where he chooses to stand, which is B4.
  - **The draft was wrong in three places:** "threat lost" already compares options in squads without a waypoint, the edge walk exists for halted squads only, and halted squads use a clock of 60 s, not 10.
  - **Engine:** `targetsQuery` keeps a dead squadmate's sight date, so the squad's clock loops over the living.
- **The step and the corner, delivered and merged as research on 25 December** ([report](../research/step_and_corner.md), `4d076dfc`). The coordinator ran its readers over four of its record sets and got its figures: the step's error, the arms, RED with the pulse, the catchment.
  - **The step works.** A driven step of 0.2 to 1.5 m ends within 0.05 m of its mark by the median, 0.14 m at worst in 1,080, in 1.1 to 1.4 s. He does not fire while he strides. A stride played by script obeys no lock and passes through walls and men, so the tool checks both itself.
  - **The corner routine works in lanes.** From a spot 1.3 m behind the face and 0.3 to 0.4 m inside the edge he hits a still enemy at 40 m in every lane, 10 to 17 times a minute, where plain Arma and bCombat as shipped hit in 0 of 64 and 1 of 24. **He pays for it:** an enemy who fires back hits him 12 to 26 times a minute, and the soldiers who never come out are not hit at all.
  - **Catchment 1.5 m.** Every soldier offered a corner within it was seated, 0.05 to 0.08 m from the spot.
  - **In RED Arma's `ATTACK` walks him off within 4 to 8 s.** One change of his own combat mode there and back kept him in 64 of 64 lanes.
  - **Not known:** how any of it looks, since nobody has seen it on a screen. What it is worth in a fight: the enemy stood still and nobody could die. Single player and hosted play.
  - **A fault of the shipped mod met on the way, sized the same night and repaired on `claude/throw_at_wall` `01ac937a`, merged into master on the maintainer's word on 26 December:** the check before a throw looks along a line a third of a metre above the one the grenade flies on, so for each wall height there is a band of distances a few tenths of a metre wide where it allows a throw that comes back. In the 24 against 24 fights held it does not show, since nobody throws a hand grenade there. In close fights among walls 32 of 325 grenades burst within 8 m of the thrower, and 12 of 305 with one more ray in the check. In lanes, throws allowed that came back went from 36 to 0 of 720, good throws allowed from 405 to 383. Not behind a switch: it is a fix for everybody ([record](../research/throw_at_wall.md)). The coordinator's own run on `01ac937a`: build and self-test pass, the full suite 107 passed with no script error and the locality test passing, the new test 6 of 6 alone. The change to the mod is nine lines in `bcombat_fnc_throw_envelope`, read.
  - **To watch:** `docs/research/probes/step_and_corner/StepAndCorner.VR`, copied into the missions folder and opened in the editor.
- **Holds, delivered as a draft** ([report](../research/holds_and_places.md), [draft plan for B2](../plans/blind_hold_return.md), merged `5af8e71a`). The coordinator ran its readers over the raw records and got its headline figures: 2,105 of 4,126 holds blind on broken ground, 982 of them ended as "threat lost", a squadmate with a sighting of his own in the last 3 s for 788 of those; on Altis an edge to fight from at 240 of 2,138 holds.
  - **Half to three quarters of all holds are blind,** a median of 10 s. A blind holder fires in 11 to 18% of them and stands up in 2%.
  - **Nearly half of them end as "threat lost" while his squad still sees the enemy:** a squadmate had a sighting of his own within 3 s in 71 to 80% of those endings. Three in four then walk a few metres, and a quarter of those are back within 3 m inside 20 s.
  - **Arma already tells his squad where the enemy is,** at once and to 0.1 m, and tells another squad nothing. It gives no time with it. A heard shot within about 50 m sets his sight time as a sighting would.
  - **A corner toward the enemy's known place is there at half the holds on the VR maps and at one in ten in the village on Altis.** There something further off screens that place too. His cover ends within reach at half the holds on Altis as well. Where there is an edge it is within a metre of where he stopped, and a second face meets it at 70 to 110° in 71 to 92% of cases, as the maintainer's sketch supposed.
  - **What it means for the plan.** On real ground the larger gain is in where he chooses to stand, not in what his body does where he stopped: the anchor has to be aimed at when the cover is chosen. The rise is a behaviour of low walls and is all but absent in a village.
  - **Open:** all Altis figures are from one village. Which of today's rules refuses a blind holder's rise is not measured and is the draft plan's first step. Six decisions for the maintainer are listed in the draft plan.

- **Body, first delivery** (`claude/body_dev` `e86955ea`): the section `bCombat Dev` with `bcombat_dev_body`, A1 behind it, and the [plan for A2](../plans/moving_start_build.md). The coordinator's replay: build, self-test, its two tests 6 of 6, the full suite, and one pass of its lanes with the same result as the contributor's. Off equals master: no wounded soldier hopped with the switch off, 18 of 18 hopped and arrived at every level of body damage with it on.
- **What A1 turned out to be.** A body wound does slow him, by 12 to 19%, and it slows the hop's run and Arma's walk alike. The hop still has him 2 m nearer his cover 0.5 to 1.4 s sooner, at every level up to 0.97. No bound on body damage was kept. The gain is in the first 2 m, not at the hold. Of the 313 refused soldiers the count rested on, about a third can hop today; 124 were moving and wait for A2.
- **Records, stage 1** (`claude/funnel_records` `e44ac8c8`): one record for a run to cover, a reader, and `--action-records` for the suite. Off unless a run raises it; nothing outside its module reads its state, and it gives no command. Read by the coordinator at every hook.
- **Both are merged into master on the maintainer's word, 25 December:** `fdcd322a` and `5e032046`, with the shard plan written anew. Verified on a local branch of the same content before the merge: build, self-test, the tools' offline tests, the full suite with the records off and with them on, each 105 passed, no script error, locality test passed. Build and self-test again on master.
- **The coordinator's answers to the open points of A2's plan:** no takeover in a squad whose leader is dead; refuse where the ground past the spot is not free; the limit at 90° with lanes at 60° and 75° to see where the gain begins; a body-wounded soldier is taken over if his lane cell keeps its ground; the upright run as decided, with the crouched one a script variable away and hits reported with their interval; the ground check may take 10 ms at the 99th percentile, and at most one soldier is checked in a frame; records first, then A2, the leaderless branch last.
- **A test that is right about an unsteady fault.** `test_c3_hop_guards` fails about once in twelve on master (11 of 12, and 17 of 18 on the merged branch): after a hop that arrives under ATTACK the soldier is set back 1.2 to 2.2 m onto his old path. The merges do not change the rate. It is in the code A2 changes, and A2's writer takes it up.
- **Other tests that failed once under load and pass alone:** `test_cover_intents`, `test_fallback_scope`, `test_hc_locality`. The last with 45 servers up and a frame of 659 ms.

| | Assignment | Scope | Stops at |
| --- | --- | --- | --- |
| 1 | **Body.** A1, then A2, behind `bcombat_dev_body` | The hop and the cover move. Starts with A1 while assignment 2 builds the records, takes A2 up when they are in | A handoff for each: tests, the fight run with the switch on against off, the funnel |
| 2 | **Records.** C2, then C1 | Logging in the mod, `tools/` | Stage 1 merged, then the one-command comparison and the release guard |
| 3 | **Holds.** B2's groundwork: the count of soldiers who went blind in cover, the engine probe on what a squad knows, and the count of the kinds of place soldiers hold at on a real map, with how many of them have an end or a low top | `docs/research/` only | A report that says where the chances are and how often a corner is there to use, and a draft plan for B2 |
| 4 | **The step and the corner.** A5's measurement, taken as the first entries of [A6](#a6-a-toolkit-for-moving-round-structures-and-ground)'s catalogue: the driven step to the side and back in each stance, then the corner as the first routine | `docs/research/` only | A report with the times, whether he can fire during a step, the placement a driven step reaches and what shows in each pose, a mission in which the maintainer can watch each, and a method to build, written as the first [routine](#a5-routines-by-the-kind-of-place): at an end, which is the corner. Behind a low top follows |

- **Assignments 1 and 2 meet in the run to cover.** The records land first. A1 is small enough not to wait.
- **The second implementer, for B2,** starts when assignments 3 and 4 have reported. B4's design follows. Who builds A5 is settled then: it sits in the hold, which is that implementer's module.
- **The coordinator** reviews and merges, keeps the control on the shelf, runs the larger trial for the wounded walk and the [three measurements of the machine](#how-experiments-are-run).

## The night of 25 to 26 December

**The maintainer's word, before going to sleep for seven hours:** when an assignment finishes, the coordinator gives it the next piece of work of its stream. Where a choice would be the maintainer's, the coordinator guesses what the maintainer would choose, writes the guess down here, and the work goes on **on a new branch made from the commit at which the choice came up.** In the morning the two go through the list. A guess the maintainer would have made is accepted and the branch merged into its line. Another is redone from the checkpoint. On stream B the order is B2, B4, B3, and nothing of B1 is started. The other streams keep their own order.

**How it is done.**

- An assignment that meets such a choice stops and hands the question to the coordinator, with the commit it stands at. It does not guess by itself.
- The coordinator answers, enters the row below, and the assignment goes on, on a branch named `<its branch>_assumed_<n>` from that commit.
- **Nothing that rests on a guess reaches master overnight.** The coordinator merges only what is his to merge: documentation and reviewed research. Builds wait for the maintainer, guessed or not.
- New sessions run on Opus 5.6, builds at high effort.

**Choices made for the maintainer.** Empty rows mean none came up.

| # | Stream | The choice | Guess, and why | Checkpoint | Branch that goes on | Maintainer |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | B | Whether B2's build starts before the corner report is in. The plan said after it | **Start now, with the steps that do not need the corner:** the trace, the squad's clock and the comparison with the options that exist. The maintainer asked for B2 to be built tonight, and the corner routine is step 5 of its plan | master `f54856b2` | `claude/blind_hold` | |
| 2 | C | What the tools' line does next | **First the cause of the lean between two copies of one build** ([shelf](shelf_control.md#the-two-copies-are-not-quite-equal)), since every comparison of the round is read against it. Then the two additions to the queue, then the scenes of C3 | master | `claude/pair_symmetry` | |
| 3 | A | Whether the corner routine is built before the maintainer has watched the mission of the [research](../research/step_and_corner.md) | **Build it now behind `bcombat_dev_body`,** as the research's method says. What only an eye can judge is kept as a variable to switch, and watched in the morning | master, with the research merged | `claude/corner_routine` | |
| 4 | A | May a step out stop by `switchMove`? First round 0.4 s sooner and a third fewer hits taken, but the pose snaps | **Not by default.** The stride plays out. The snap is one script variable away, so both can be watched. The maintainer judges by how soldiers look, and a cut pose is the kind of thing that reads as wrong | the same | the same | |
| 5 | A | May a hold change his own combat mode to BLUE and back against Arma's `ATTACK` in RED? Without it he walks off within 4 to 8 s, up to 31 m | **Yes, for a soldier seated by a routine, and for no longer than the hold's own rules keep him.** The mod does this already when it starts a cover move under an attack order. Aggression in RED stays with the decision that ends the hold | the same | the same | |
| 6 | A | Shall he hold his fire while hidden? Plain soldiers put 10 to 14 rounds a minute into their own cover | **Yes, inside the routine only,** with the flag held as briefly as the research asks and given back at every end | the same | the same | **Repaired in the night** (`claude/corner_routine` `8262b638`): the routine and the step no longer switch any AI feature off, so no lock of a mission can be lost to them. His fire while hidden is held by the weapon's own shot timer, set each frame (`setWeaponReloadingTime`): 0 rounds in 4.5 s in full view of an enemy, against 9.6 with nothing. A coin in 48 fights: rounds fired while hidden 0.03 a man against 0.32; fewer hits taken is likely and not shown. `MOVE` stays on in a stride, with a straight path to the mark set each frame, after leaving it on alone failed in fights (37% of strides played without moving him). **For the maintainer to judge:** holding fire through the weapon's timer is a new means, with one variable to turn it off; whether a player beside him sees the bolt stand back, and how it sits with weapon mods, is not known |
| 7 | A | Shall the cover move aim at the routine's spot, 1.3 m behind the face? | **Yes where a routine applies, and the step on arrival within 1.5 m for the rest.** It is the catchment the maintainer sketched, at both moments | the same | the same | **Overtaken in the night: the guess cost men in fights.** A coin inside 48 fights decided for each soldier offered a corner whether his run ended there. With the run moved to the corner, hits taken in the next 30 s rose from 0.60 to 0.78 and deaths from 0.19 to 0.27; hits dealt did not rise. The place just inside an edge covers him from the one enemy it was chosen against, the middle of a face from many. The builder switched the aim off, kept as a variable. Now he goes to the corner only when a turn is worth taking, from up to 3 m along the face, and not where it opens him to another enemy he knows |
| 8 | A | Shall the lean that ships ask for 1.2 m of free ground now? | **No, it waits.** The lean is experimental and off, and the routine takes its place behind the switch | the same | none | |
| 9 | A | How long may a routine keep him? | **The hold's rules, unchanged.** Whether a soldier with a routine should stay longer is a question for the comparison in stream B | the same | the same | |
| 10 | C | Whether the new fights with cover every 10 to 20 m join the standard panel, which every session then pays for | **Chosen by name, not on by default,** built so that adding them is one line. The panel's cost stays as it is until the scenes have shown what they tell | `claude/cover_scenes` `b601421b` (the plan) | the same | |
| 11 | B | Whether the edge walk is widened beyond halted squads, so that the comparison at a blind hold can offer it | **Not now.** The comparison is stay, rise or leave, and takes a further option from another module later. The corner routine is to take the edge walk's place, and on Altis an edge showed an enemy's place in 1% of blind looks | `claude/blind_hold` `2b1ed7bf` (the trace alone) | `claude/blind_hold_assumed_1` | |
| 12 | B | Which of the rules that refuse a blind holder's rise are relaxed. As they stand, a rise is open in 4.9, 2.0 and 2.6 holds a fight on the three scenes; with both relaxed, 10.0, 3.8 and 5.6 | **Pressure stands:** a suppressed man stays down, and a round close to him ends a rise. **"Fired lately" drops to 2 s for a blind holder,** since a man without a view has no working fire to disturb. **"Shot at lately" drops to 2 s only while a living squadmate has had that enemy in view within 3 s.** The pause after his own last look stands, so he does not bob. The builder's proposal, accepted; one constant each | `claude/blind_hold` `2b1ed7bf` | `claude/blind_hold_assumed_1` | |
| 13 | A | Whether the moving start is played or put to a deciding panel first. Lanes and ambushes show its gain; two panels of the whole switch in 24 against 24 came out worse for the attacker | **Neither yet.** First what the switch changes for soldiers who are not taken over, from the records held: the takeover happens about once a fight and cannot move one by 28 m. A panel only if that leaves it open. Nothing is given to the maintainer to play while a loss is unexplained | `claude/body_moving_start` `39a9d885` | the same, diagnosis only | |
| 14 | A | Whether a takeover is exempt from the shipped rule that refuses a first hop to a man whose leader is running to cover himself. It refuses a third of the candidates | **No exemption now.** It is a shipped rule about the squad, and loosening it is the maintainer's. The builder writes down why it exists and what it refuses | the same | none | |
| 15 | A | Whether the body's line is sound enough to go on to A3 after the loss in fights was looked into | **Yes.** The loss did not come back at its size: a deciding panel of 40 missions a side excludes the 22 m and leaves a loss of up to 5 points in attackers alive possible. No path behind the switch does something it was not meant to. More defenders live with the switch on, which fits a switch that helps its owner and is used more by the defender | `claude/body_moving_start` `5d9d15ae` | `claude/body_upright_start` | |
| 16 | C | What the tools' line does once its three tasks are done | **The unsteady tests first:** four contributors each met a red suite tonight whose failed test passed alone, and one branch was red three times of three. **Then the houses of the standard village that soldiers can hardly enter** on the VR map, eight of twelve, before the shelf is run again | master | `claude/steady_tests`, then `claude/village_houses` | |
| 17 | B | What B2 is, now that it is built and shows no gain | **Groundwork behind the switch, not a feature to present, and not on by default.** The builder's reading, accepted. Whether it stays at all is for the maintainer once B4 uses its comparison | `claude/blind_hold_assumed_1` `c116da01` | none | **Confirmed, 26 December** |
| 18 | B | B4's six open points ([plan on the branch](../plans/blind_hold_return.md), `docs/plans/cover_to_cover.md`) | **As the plan assumes, each a constant:** YELLOW trips to 15 m within 25 m of the leader, RED trips to 25 m within 50 m of a squadmate. RED closes by itself to no nearer than 30 m from a known enemy place. Arma's own attack order is respected in the first build. The leader moves at most 6 m. Nothing new when nobody has seen an enemy for 30 s. One setting in the end, decided after play. It is the maintainer's sketch of restraint in YELLOW and reasonable aggression in RED, put into figures | `claude/blind_hold_assumed_1` `c116da01` | `claude/cover_to_cover` | |
| 19 | A | What the body's line does after A3. Its builder lists four next steps; the work plan has A4 | **First the arrival at the cover:** the upright start has him there a second sooner, and he is then hit nearly twice as often in his first ten seconds and lies down more. The takeover ends the same way, so this decides what both are worth. **Then A4 as a reader over the logs held.** The upright runner whose cover lies ahead, corners, and a ground check of 0.4 m in place of 1.3 m wait for the maintainer | `claude/body_upright_start` `3b2066b5` | `claude/body_arrival`, then `claude/body_called_off` | |
| 20 | B | What B4 becomes, after its trace stopped it by its own rule: another cover within 15 m that shows an enemy and hides him is there in 8, 3 and 13% of blind looks, while a step of up to 3 m at his own cover shows one in 47, 79 and 23%. The builder offers: A, stop and hand the forecast to the corner routine; B, trips to the ends of other covers; C, RED closes cover to cover for its own sake | **A for the view:** the forecast and the squad's sightings go to the corner routine, one builder on those metres. **And a small trial of C,** because the trace says what a trip would show him and not what it earns or costs, and the maintainer asked that this area is not closed on a forecast: in RED only, no order, only while a squadmate has a view or fires, existing movers, a coin inside the fight, stop rules first. YELLOW and squads with orders untouched | `claude/cover_to_cover` `34a9f637` (the trace alone) | `claude/cover_to_cover_assumed_1` | |
| 21 | A | What the corner's line does once the routine is built and passes its fight test | **First the mission's lock** (row 6). **Then corners against every enemy his squad has had in view,** the largest gain left by the builder's count, 190 offers to 433 in 8 fights, on a branch that joins the routine with B2's comparison, where B4's trace said the two lines meet. **Then the research for the second routine, behind a low top,** stopping before its build so that the rise is reconciled with B2's look | `claude/corner_routine` `0697fe46` | `claude/corner_known_enemies`, from a merge with `claude/blind_hold_assumed_1` `c116da01` | |
| 22 | A | Whether the upright start and the takeover are kept and played, with the arrival repaired and one of its two written rules missed by 0.01 hits a second at the cover | **Yes, kept behind the switch and played,** once the coordinator has reviewed the code. The gain rule is met (hits in 20 s 2.90 against 3.31, dead at 20 s 56% against 62%), and what is left lies in his first second at the cover | `claude/body_arrival` `d1ec69d5` | the same | |
| 23 | B | What follows the trial of trips in RED, which failed its rule: he gains 14 m in 30 s, takes 0.26 hits against 0.13, and hides on arrival. Trips whose whole way is out of view looked far cheaper, in a split not named beforehand | **One second coin, changing only that the whole way must be out of view,** with squadmates' kills named this time. The idea is not closed on trips that were partly in view. **No trip is offered under Arma's own attack order,** which keeps it nearly silent on Altis | `claude/cover_to_cover_assumed_1` `f512d23c` | the same | |
| 24 | B | How B3 is begun, which the maintainer asked for after B4 | **As a plan and a trace with a stop rule, no behaviour,** and a handoff of the plan before any build. Orders are involved, and five earlier attempts at getting a squad forward under contact closed negative | the then-current tip of `claude/cover_to_cover_assumed_1` | `claude/route_rushes` | |
| 25 | C | What the tools' line does last | **Size two of its findings about the mod against plain Arma, no change to the mod:** a `Move` that waits for a soldier's fire, since an order delayed by the mod ranks first for the maintainer, and the walk along a wall that never starts. And mend the reader that refuses a log whose last action opens in the final 0.1 s | master | `claude/order_delay` | |
| 26 | A | Whether the extra stride for every hop that would land with a shoulder open is kept | **Yes, behind the switch, played with the arrival change.** It met its rules, with the builder's own caution that 26 points fewer dead is more than a stride should be worth in groups of 85 | `claude/body_landing` `3309c45f` | the same | |
| 27 | A | What the body's line builds next, of three findings | **The walk to cover that is stopped in the open just short of it:** about seven walks a fight, the middle of him open at the hold in 49% in the ambush and 22% in 24 against 24, while the spot itself is screened. One condition in the cover move's arrival test, behind the switch. The spot's shoulders are the cover decision's and wait; the hop check round a corner waits | `claude/body_landing` `3309c45f` | `claude/body_walk_arrival` | |
| 28 | C | Whether an order ends the mod's hold on a firing soldier's speed. In a fire pause an order reaches its first metre after 8.8 s at the median where plain Arma takes 2.9 s, and a machine gunner did not move within 20 s. The price of ending it: about half the rounds before he leaves | **Yes, for everyone, as a repair and not a dev feature,** with no setting and one script variable for the comparison. Orders come first. It concerns 7% of orders to standing attackers in 24 against 24 | master, with the [research](../research/order_delay.md) merged | `claude/order_ends_pause` | **Confirmed, 26 December** |
| 29 | B | What becomes of the trips in RED after the second coin, which is undecided by its rule: 12 m nearer again and nothing done with them, hits taken 0.23 against 0.15 with an interval that includes nought | **The trips rest,** behind the switch, until the corner routine has shown what a turn out of the end is worth where he already stands. Then trips and the turn in one coin. A trip adds little to the chance of such a turn: 40% of arrivals have one within 3 m, 32% of the places he left. The builder's recommendation, accepted | `claude/cover_to_cover_assumed_1` `9fc141b8` | none | |
| 30 | B | Whether B3 is built after its trace passed its rule. The builder recommends not yet, and asks how far a man under a move order may go ahead of his leader by himself: A, at most 10 m ahead and within 25 m of him; B, as far as the spots lead, within 25 m of a squadmate, in RED only; C, the leader rushes and the others follow as in A | **Not built tonight, and this one is not guessed.** It is about waypoint obedience and the squad's shape, the maintainer's first rules, and it should wait in any case for the repaired walk to cover and for the order that ends a fire pause. Stream B stops here for the night, before B1, as the maintainer said | `claude/route_rushes` `cd88c54a` (plan, probe and reader; no mod code) | none | |
| 31 | A | Whether the repair of the walk to cover is on inside the dev feature. It ends the open landings and narrowly missed two limits of its own rule, each by one man | **Left as the builder left it: off, one word to turn on.** By its rule it goes out, and the rule was too fine for 85 walks an arm. The builder recommends on for playing only; the maintainer decides when playing. **The body's line stops here for the night:** seven pieces are stacked on one branch and none is reviewed | `claude/body_walk_arrival` `02eab8fd` | none | |

**Started for the night.**

| Stream | Session | Branch | Work |
| --- | --- | --- | --- |
| B | Stopped for the night | none | B2 delivered, no gain shown (`claude/blind_hold_assumed_1`). B4's trace stopped the design (`claude/cover_to_cover`); the trips in RED failed and then were undecided, and rest (`claude/cover_to_cover_assumed_1`). **B3's trace is delivered** (`claude/route_rushes` `cd88c54a`) and passes its rule; its builder recommends not building yet. Nothing of B1 is started |
| C | Stopped | none | **Merged on 26 December:** `claude/record_reader`, `claude/cover_scenes`, `claude/village_houses`, `claude/pair_symmetry`, the order repair `claude/order_ends_pause` and `claude/queue_classes` (`3c935837`; suite 109 of 109 on the merged tree). **Merged too:** `claude/order_edge_walk` `50fd1339`, the one condition that keeps the edge walk from reading as somebody's order |
| A | Stopped for the night | none | **Delivered on `claude/body_walk_arrival` `02eab8fd`, which holds all of the run to cover:** A2, A3, the repaired arrival, one more stride for a hop that would land open, and the walk past the spot, off. A4 is merged as research. All wait for the coordinator's review and the maintainer's word |
| A | Stopped | none | **Delivered on `claude/body_leaderless` `cb3791dd`,** with master `74949a13` merged in: all of the run to cover, the hold without a leader and the wounded soldier's longer walk, behind `bcombat_dev_body`. Suite 117 of 117 by the builder. Not reviewed. The lost fire after the leader falls is sized |
| A | The corner's session, resumed on the maintainer's word, 26 December | `claude/corner_known_enemies` | **Delivered:** the step tool and the corner routine (`claude/corner_routine` `8262b638`), and **corners against the enemies his squad has in view** (`claude/corner_known_enemies` `96cd3c20`, a merge with B2's branch, both switches on). The research for the routine behind a low top is not begun |

## The machine

- **dev2:** 32 CPUs, 62 GiB. The queue starts servers up to 70% of the CPUs, which is room for about 27 at once. Over the last hours it was 10% busy. The second host is free.
- **The limit today is how much we ask of it,** not the queue. See [how experiments are run](#how-experiments-are-run).
- **The standard panel** (C1): the ambush at 80 and 200 m, 24 against 24 on broken ground and in the village at 30 and 60 frames a second, steady travel, and for the body the moving-start fight run. Twenty mirrored pairs a scene where ten were run, each beside a same-build control.
- **Twice the speed** stays a screen for the one scene cleared for it. Normal speed supports a merge.
- **Marginal results are settled by size,** not argued: the wounded walk first.

## How experiments are run

**Asked for by the maintainer on 24 December:** faster first answers, and a machine that is used.

**The [control on the shelf](shelf_control.md)** holds the same-build floors of the standard panel for master. Twenty pairs of a fight tell sustained stops apart at two to three points and attackers alive only at 8 to 14.

**With four assignments running,** three hours on 24 to 25 December: 1,129 servers started, 45 at most at once, the CPUs 20% busy on average. 33 of 942 ran a test below 90% of their frame rate. Waits: median 1 s, one in ten over 26 s, the longest 11 minutes. **Corrected on 25 December by the contributor who rebuilt the queue's admission, not checked again by the coordinator:** all 33 were the Altis village fight at 60 frames, 33 of its 42 servers, and no suite shard was slow. That scene is nearly too much for one server by itself: 93 to 95% of its rate with the machine a third busy. So the reading "at its busiest the machine is past what the tests bear" does not stand; cheap runs were held back by the line and by CPU booking, hardly by memory.

**What the queue shows.**

- **It already follows the machine.** It reads the CPUs in use over the last ten seconds, adds what booting servers will take, and has learned what each kind of run costs. Nothing waited: the median wait over three hours was 0 s.
- **For cheap runs the limit is memory, not CPUs.** A server takes 9 s to boot and then very little: 0.1 to 0.2 CPUs in the test suite and the travel benchmark, about one in a fight. Each process is booked at 1.3 GiB with 8 GiB kept back, which is room for about 30. The full suite with fifteen servers up was seen at 13% of the CPUs.
- **So more cheap servers do not fill the machine. Fuller missions do:** more lanes side by side in one server.
- **For fights the limit is CPUs:** about 22 at once at the 70% share.
- **Twice the speed holds for small scenes and fails for large ones.** The ambush kept 8 of 10 pairs and found its effect. In 24 against 24, 27 of 40 missions lost the clock. A mission that loses time is excluded with its partner, so trying costs little. But while a fast run is up, every session on the machine is held to 40% of the CPUs.

**Rules for every assignment, from the first day.**

1. **A ladder, and the cheap rung first.** A count from records already held. Then lanes. Then a screen in fights of four or five mirrored pairs, which looks for a large effect or a breakage and decides nothing. Then the deciding panel.
2. **Ask for everything at once.** The whole grid in one command with `-j auto`. The queue paces it. No run is held to a handful of servers by hand.
3. **Lanes get their first pass at twice the speed.** At that speed the engine has about 30 frames to a mission second, which is the low-frame condition the body studies run anyway. The figures a report rests on are taken again at normal speed, for the cells that matter. *Whether a probe's own mission keeps its clock at twice the speed is shown on its first run, one mission both ways.*
4. **A screen compares with the control on the shelf.** Half of every panel is its same-build control. The coordinator keeps one for each revision of master. A deciding panel still runs its own beside it.
5. **A deciding panel runs in blocks of five pairs and stops when it has decided.** The effect worth having, and the rule for stopping either way, are written down before the first block.
6. **Every handoff states what it cost:** process hours, and how many runs were thrown away.

**The coordinator measures, in the first days.**

| Question | How | Changes what |
| --- | --- | --- |
| Do fast lanes keep their clock beside a full machine? | Fast lanes while a fight panel holds the machine at its share. Count the missions that lose time | If they do, a fast run of a small scene no longer holds everyone to 40% |
| Does a fight panel hold its frame rate at 85% of the CPUs? | The same-build panel at 70% and at 85% | The share for fights: about a fifth more at once |
| What do 1.3 GiB a process and 8 GiB kept back rest on, and does swap on the host cost us tests? | Read what servers took and what else the host runs. Other services hold 14 GiB in swap, and one of two full suites failed two tests that pass alone | The number of cheap servers at once, and whether a suite can be trusted on a host that swaps |

**Two additions to the tools,** for assignment 2 after the comparison command: a class of run that starts only when nobody waits, for the control on the shelf and for repeats, so that idle hours do useful work; and a limit that depends on the kind of run, since one soldier in a lane bears a fuller machine than 48 in a fight. Both keep to shares, which mean the same on any host.

## What is decided, and what is open

| | Question | Answer |
| --- | --- | --- |
| 1 | Merge work in progress behind a switch and play it on master? | **Yes, as dev features:** one a line of work, marked as such, none in a release |
| 2 | A1, A2 and the funnel records? | **Yes.** Started on the maintainer's word, 24 December |
| 3 | The first decision feature? | **B2.** B1 set aside, B3 low, B4 the goal |
| 4 | The waiting branches and the real-server checks | **Deferred** until this round of feature work is done |
| 5 | Who builds? | **Claude sessions on Opus 5.6,** unless the maintainer asks otherwise |
| 6 | The dev feature for the decisions in and around cover? | **`bcombat_dev_cover`,** a second switch beside the body's |
| 7 | What a soldier may use of his squad's knowledge at the end of a blind hold? | **A squadmate's place for the enemy and that squadmate's own sight time, within the squad.** A heard shot keeps the threat alive and is not a view |
| 8 | Does an order end the mod's hold on the speed of a soldier who is returning fire? | **Yes, for everyone, as a repair with no setting** (26 December; row 28 of the night confirmed). He fires about half as many rounds before he leaves |
| 9 | May bCombat move a soldier by itself while Arma has him under its own attack order? | **Yes, for the micro part** (26 December; the night's rows 20 and 23 assumed no). The maintainer's words: the attack order is both a declaration of intent, macro, and an indication to the engine of how to execute it, micro; taking control of some moves of the micro part is within the mod's remit. The intent stays Arma's: what the mod does under it must serve the attack and not replace it |
| 10 | B2, the rise to look from a blind hold? | **Kept behind `bcombat_dev_cover` as groundwork,** judged only together with the corner routine (26 December; row 17 confirmed) |
| 11 | `claude/leaderless_cover` and `claude/wounded_cover_time`? | **Behind `bcombat_dev_body`, to be watched** (26 December). No longer deferred. Being built on `claude/body_leaderless` |
| 12 | Short rushes under a move order (B3): how far may a man go ahead of his squad by himself? | **Option A is not built. Option B is the one to test, with two qualifications of the maintainer's** (26 December). A soldier may be ahead of his squad on a waypoint move, and how a squad fights together may differ from Arma's where that is smarter. First: a spot may be up to 25 m from a squadmate if a squadmate has a line of sight to it, and 15 m if none has, as behind a building. Second: the allowance shrinks as the squad nears its waypoint, and nobody rushes past the waypoint, so that the squad bounds on the way and closes up at arrival. Nothing is built until the walk repair, the order repair and the corner routine are in |
| 13 | The corner routine's choices of the night (rows 4, 5, 7, 8, 9 and 21) | **Confirmed** (26 December): the stride plays out and the cut pose stays off; the hold may take Arma's attack order off him in RED; the run to cover does not aim at the corner; corners against the enemies a squadmate has in view; the hold's rules for how long; the shipped lean waits. **Row 6, the means of holding his fire while hidden: the weapon's shot timer is accepted** (26 December), with the check for an enemy who has him in view made in every state that holds his fire and far oftener than once a second, and an enemy vehicle counted as such an enemy. The corner's builder is making that change on `claude/corner_known_enemies` and measuring a man with a launcher at a corner when a vehicle comes into view. Open: whether a player sees the bolt of a held weapon, which needs eyes. Read in the code on the way: the routine takes turns against men only and with the rifle only, and a man who selects another weapon ends it within 0.2 s |
| 14 | Why did the run aimed at the corner cost men: because he did not end up at the spot, or because the corner is the wrong place among several enemies? | **Not separated by the test that switched it off,** the maintainer's point of 26 December. The runs were alike and the loss came while waiting at the corner; who hit him was not looked at, and the build had the two arrival faults the body's line found later. The corner's builder reads it from the 48 fights held. Considered next, nothing built: the aimed run again with the arrival repairs in, and a term in the cover score for exposure to every enemy he and his squad can place. The score today knows one threat point only |

**Open, for the maintainer.**

- Whether work behind a dev feature that is off by default, passes all three tiers and the coordinator's review may be merged on a standing word, reported each time. Until answered, each merge is asked for.
- Whether [B4 in a few lines](#b4-in-a-few-lines) says what is wanted, above all the part on YELLOW and RED.
- Which mods showed the behaviour the maintainer has in mind, if they are for Arma 3. How they drive the body is worth reading before assignment 4 measures.

**A release to aim at,** the maintainer's to call: v1.30 when the body line is done and its dev feature is dissolved into the mod.

## Not now

Each with where it stands: the [second version of the position comparison](body_round.md#the-replay-the-sum-fails-its-own-stop-rule), which B2 and B4 will inform; the first probe of [distant and silenced fire](body_round.md#fire-from-far-away-and-from-a-silenced-weapon); the [stalled advance](../research/closed_contact_prototypes.md), five negatives; the rule of missions for tests and the cleanup of commit history, both in the roadmap's [deferred table](../decision_roadmap.md#5-deferred-opportunities); wording for the charter, which follows B2.

## Changes

- **24 December 2026.** Written as a proposal.
- **24 December 2026, after the maintainer's answers.** Master played and accepted. Dev features replace "an experimental setting a feature". B1 set aside, B2 first, B4 added as the goal of the stream, B3 lowered. The waiting branches and the real-server checks deferred until after this round. The grid of odds is dropped with B1. Sessions are Claude's.
- **24 December 2026, later.** A5 added at the maintainer's request: fighting from cover by lean, stance and a driven sidestep, with a measurement as its first step and a fourth assignment for it.
- **24 December 2026, later still.** A6 added at the maintainer's request: a toolkit for moving a soldier round structures and ground, as a standing aim, with the ways rejected before read again. Rule 6 added: in the body line a benchmark that shows nothing, or a soldier who ended elsewhere, closes nothing by itself. Assignment 4 and C3 widened.
- **24 December 2026, after that.** A5 takes the shape the maintainer proposed: a routine for each kind of place, as the how under the decision's what, built from A6's tools, with today's behaviour as the fallback. Assignment 4 adds the count of the kinds of place and writes its method as the first two routines.
- **24 December 2026, before the word to start.** The corner is the first routine, on the maintainer's word. The count of the kinds of place moves to assignment 3, so that assignment 4 is the step and the corner. C4 added at the maintainer's request, with rules for how experiments are run: the cheap rung first, everything asked at once, lanes first at twice the speed, a control on the shelf, deciding panels that stop when decided.
- **26 December 2026, the order repair.** `claude/order_ends_pause` merged on the maintainer's word after the coordinator's review. The control on the shelf started again on the result. `claude/body_leaderless` delivered, not reviewed.
- **26 December 2026, the edge walk.** `claude/order_edge_walk` merged on the maintainer's word. Open beside it: whether a waypoint already carried out should go on counting as a standing order under the mod's own cover stop; not sized.
- **26 December 2026, the afternoon.** `claude/queue_classes` merged after its two faults were repaired. The control on the shelf rerun on master `74949a13`. The corner routine's overnight choices confirmed by the maintainer, all but the means of holding fire, which is under discussion. The lost fire of the hold without a leader sized; what to do with it is the maintainer's to walk through.
- **26 December 2026, the tools.** Four tools branches merged on the maintainer's word after an independent review and the coordinator's corrections. Short rushes: option B with two qualifications is the one to test later (decided, row 12). The order repair reviewed by the coordinator.
- **26 December 2026, the morning.** The maintainer is back; nothing more is queued. `claude/throw_at_wall` merged on the maintainer's word. The review of `claude/steady_tests` begun. `claude/steady_tests` merged on the maintainer's word after the coordinator read every changed line and ran three full suites on the merged tree, 107 of 107 each. Two of its tests no longer exercise a known fault of the mod: an order given during a danger reaction (`test_opening`) and a run that stops past the end of its wall (`test_cover_intents` I7). **To check when `claude/order_ends_pause` and the body line are reviewed: that each brings its own test for it.** An independent reviewer is reading the four tools branches that change no mod code.
- **25 December 2026, the corner.** The research of assignment 4 merged. Six choices it leaves to the maintainer guessed and recorded, and its build begun on a branch of its own.
- **25 December 2026, the night.** The maintainer's word for seven hours: assignments go on to the next work of their stream, choices are guessed, recorded and built on a branch of their own. B2's build and a look at the lean between copies of one build started. The shelf rerun with the panel command is in.
- **25 December 2026, the overlay merged.** `claude/overlay_paths` is on master, as the maintainer said it could be once reviewed. Not yet seen in the game.
- **25 December 2026, the tools merged.** `claude/dev_compare` is on master.
- **25 December 2026, the overlay.** A fifth, small assignment commissioned at the maintainer's request: real paths in the developer overlay.
- **25 December 2026, the tools for dev features.** Assignment 2's second delivery reviewed, waiting for the maintainer's word.
- **25 December 2026, B2's ground rules.** The maintainer's answers to the draft plan's questions recorded: squad knowledge with its sight time, the heard shot, the leash, and `bcombat_dev_cover`. The section `bCombat Dev` with `Dev:` labels is settled by the merge of the first switch.
- **25 December 2026, the holds.** The research of assignment 3 merged as a draft with its probes. Assignment 3 is not restarted: what remains is review and the first step of B2's plan.
- **25 December 2026, the first merges.** The body switch with A1 and the funnel records, stage 1, merged into master on the maintainer's word. **From here on every assignment runs on Opus 5.6,** at the effort agreed for it: the maintainer's word, for cost. The two research assignments were asked to write a handoff, commit and stop, and are restarted so.
- **25 December 2026.** First deliveries of assignments 1 and 2 reviewed and merged on a local branch, waiting for the maintainer's word. The control on the shelf written. The coordinator's answers to the open points of A2's plan recorded.
- **24 December 2026, the word to start.** The four assignments commissioned from master `27917665`.
- **24 December 2026, the anchor.** Seating a soldier at a routine's standard starting point added under A5, on the maintainer's proposal: aimed at when the cover is chosen, seated by one driven step on arrival, returned to after every turn.
- **24 December 2026, with the maintainer's sketch.** A first heuristic for recognising a corner added under A5: room to be hidden and room to come out, toward one threat, with the coordinator's reading of it for assignment 4.
