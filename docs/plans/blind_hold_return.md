# Back from a blind hold

[Moving between positions](../decision_roadmap.md#moving-between-positions) · **The first step, a trace, is built; its counts are [below](#the-trace). Steps 2 and 3 are built and [adopted](dev_adoption.md), on by default (until 26 December 2026 behind the dev feature `bcombat_dev_cover`, now `bcombat_blind_compare` and `bcombat_blind_squad_clock`): [what they do](#steps-2-and-3-what-is-built), [what 24 against 24 showed](#the-panel). A look works when it is taken, it is taken too seldom to change a fight, and [one figure for the dead is open](#more-dead-one-in-48-not-explained).** · Base `9b2ac597` · Work `claude/blind_hold` (the trace), `claude/blind_hold_assumed_1` (steps 2 and 3) · Evidence: [holds and places](../research/holds_and_places.md)

The plan was drafted by the contributor who did the groundwork, and its six decisions were [answered](#decisions-for-the-maintainer) on 25 December. The contributor who builds it checked its premises against the code. Where they did not hold, [corrections](#corrections-to-the-draft) says so and the draft's text is left as it was. Figures up to "Implementation and verification" are from the report linked above.

## Decision and scope

**Problem.** A soldier holding cover without a view of an enemy does nothing with the hold and is then sent back to his squad by a clock. In 138 fights of 24 against 24, half to two thirds of all holds are blind by the observer's test, and 40% to 47% of those end as "threat lost". In the next 10 s three in four of these soldiers walk more than 3 m, 9% are hit, and a quarter of those who walked are holding again within 3 m of the old place inside 20 s. When the hold ended, a squadmate had seen an enemy himself within 10 s in 87% to 94% of cases.

**Outcome that would justify a change.** A blind hold ends through one comparison of what the soldier can do from where he is, with staying and leaving among the options, and no longer through a clock that reads his own sight time alone. More blind holders get a view without walking into the open, and fewer walk off and come back.

**Unchanged.** Every permission and order: `disableAI` locks, waypoint kinds, player orders, hold-fire combat modes, `doStop`, `forceSpeed`, captive and incapacitated states. The leash of orders, then formation, then initiative. The cover decision that chooses the place. The hold with a view. Who owns the soldier's actions. No squad plan: each soldier decides for himself from what he perceives.

**Needs the maintainer.** Six decisions, listed at the end. The first, whether a squadmate's own sight time may date a report, decides whether most of this is worth building.

## Evidence before implementation

**Confirmed** (see the [report](../research/holds_and_places.md) for counts and commands)

- "Threat lost" is said by `bcombat_fnc_cover_exit_reason` when the hold is quiet and the hold's threat, or else the nearest known enemy, has no sight or danger time of the soldier's own younger than `bcombat_cover_threat_lost_age`, 10 s. It compares nothing.
- At "max hold reached" `bcombat_fnc_cover_reassess` does compare, and a blind soldier leaves through it.
- The rise and the edge walk exist: `bcombat_fnc_initiative_opening`, `bcombat_fnc_initiative_edge`, `bcombat_fnc_task_peek`. `bcombat_fnc_opening_age` asks for the unit flag, a sight time of his own, an age under 30 s and an error figure of 2 at most. A blind holder stood up in 2% of holds.
- The engine gives every member of a squad the spotter's place in the same sample as the spotter's first sight, 0.1 m off the truth, at 10 m and at 150 m, with radios or without. It gives him no sight time. Another squad gets nothing. With the mod and without, engine 2.22.154089.
- The place and its error figure do not age. The flags go 360 s after the last sight renewal. The error figure therefore says nothing about how old a report is.
- A heard shot sets the sight time of a soldier within about 50 m without any line to the man who fired.
- `targetKnowledge` read on a machine that does not own the soldier returns another record.
- What the place offered when a blind hold ended as "threat lost", toward the place he held for the enemy, on VR broken ground, the VR village and an Altis village: a rise 27%, 20%, 1%; a step to an edge within 2.5 m 20%, 18%, 3%; a straight way of up to 9 m unseen 36%, 37%, 16%; none of these or no place 13%, 22%, 72%.
- `bcombat_fnc_anchor_from_knowledge` accepted the place for an enemy a squadmate had seen in 92%, 93% and 75% of these cases.

**Hypotheses**

| Hypothesis | What would rule it out |
| --- | --- |
| Today's rise is refused mostly because the sight time is not the soldier's own. **Refuted by the [trace](#the-trace)** | The trace shows another gate refusing most blind moments, such as pressure or the stance rule in `bcombat_fnc_may_raise_in_cover` |
| A view of the place he holds for the enemy is, often enough, a view of the man | In the trial, soldiers who rise or step out on a squadmate's report see an enemy no more often than those sent back today, 62% to 66% within 10 s on VR |
| Staying costs less than walking off and coming back | Hits and deaths in the 10 s after the decision are not lower for those who stay |

**Verify**

- Which gate refuses each blind moment today. **Measured:** [the trace](#the-trace).
- The place is clamped to 1.5 m above the ground by `bcombat_fnc_anchor_from_knowledge`. A view of that point over a low wall need not be a view of a kneeling man. **Measured:** about a quarter of the rises that show the one do not show the other on broken ground, one in ten in a village.
- Ways round a corner. The dry run counted straight ways only, so "none of these" in a village is an upper bound.
- All Altis figures are from one village.

## Proposed change

**Trigger.** Wherever `bcombat_fnc_cover_exit_reason` would say "threat lost", and at the blind branch of "max hold reached". Asked once there, and then at the pace of the existing hold tick while the hold stays blind.

**Perceived situation.** The enemy this soldier's squad knows best: the engine's place for him from the soldier's own `targetKnowledge`, accepted by `bcombat_fnc_anchor_from_knowledge`, dated by the youngest sight time any living member of his own group holds for that enemy. Never another squad's knowledge, which the engine does not give him, and never a true position.

**Options compared together**

| Option | Eligible when | Exists today |
| --- | --- | --- |
| Stay hidden | Always | Yes, as "resume" at "max hold reached" only |
| Fight from here: rise or lean | The place is in view from a higher stance at his spot, and the cover stops a round below it | Yes, the opening |
| Step to the edge | An edge within 2.5 m with a man's width hidden behind it and the place in view from it | Yes, the edge walk, to 1.8 m |
| A hidden way to a view | A spot within 9 m, reached unseen from the place, with a view | For a soldier who is not holding, as "shift" |
| Short rush | A spot within 6 m with a view, the way shown | No |
| Leave: back to his duty | Always | Yes, today's only blind outcome at "threat lost" |

Hard limits stay hard: orders, locks, the leash, a wounded or suppressed man, a place refused by the anchor. Among what is left the comparison uses the price of exposure and the worth of a view that the cover decision already uses. Staying has a price that grows with the time held blind and with the age of the squad's sighting, so a man does not sit behind a wall for the rest of the fight. A choice once started is finished before the next comparison.

**Two clocks, both the mod's own.** A report may be acted on while the squad's youngest sight time is under `bcombat_initiative_memory_seconds`, 30 s. "Threat lost" may be said only when no member of the squad has a sight time under `bcombat_cover_threat_lost_age`, 10 s. The engine's own forgetting, at 360 s, is of no use for either.

| Situation | Expected result | Reason |
| --- | --- | --- |
| Blind behind a low wall, a squadmate sees the enemy now | He rises and fires, comes down after his burst | The place is in view from his own spot at no walk |
| The same, cover taller than a man, an edge 1 m to his right | He steps to the edge | The next cheapest view |
| The same, no edge, the place screened by houses beyond his cover | He stays or leaves by the comparison | No view is on offer; on Altis this is most cases |
| Nobody in his squad has seen an enemy for 10 s | He leaves as today | The squad's clock has run out too |
| Only another squad sees the enemy | He leaves as today | The engine gives him no place; the mod does not carry one across |
| The sight time comes from a heard shot | Open: decision 3 | |
| An order, a lock, hold fire, a formation leash that has run out | Unchanged | Permissions and task priority come first |

**Ownership and locality.** The comparison runs where the soldier is local and reads `targetKnowledge` there. The owner record of the hold stays the one issuer. The rise, the edge walk and the shift keep their present issuers and their release. A handover of the soldier ends the choice in progress as a hold ends today. [Command ownership](../command_ownership.md) changes only if the short rush or the corner routine brings a new issuer.

**Build order.** 1. A trace with no change of behaviour. 2. The squad's clock. 3. The comparison at "threat lost" with the options that exist. 4. The hidden way for a holder. 5. A corner routine in place of the edge walk. 6. The short rush, last, and only if the earlier steps leave a case for it. In a village most cases are staying against leaving, so step 3 carries most of the effect there.

**From the work on fighting from cover** ([record](fighting_from_cover.md); read by the author of this draft before the handover, to be checked against that record before it is relied on). Worth taking: its shape, in which one comparison decides the rise and the coming down, pressure is a cost, the soldier finishes his burst and rests 1 to 4 s; and its method, a trace of the moments first and criteria fixed before the runs. Its limit: it serves a low wall, which is 34% to 40% of holds on the VR maps and 11% on Altis. To reconsider: its rule of no second look on the same sighting, once a squadmate's later sighting can renew the reason.

**Rejected.** Lengthening `bcombat_cover_threat_lost_age`: the soldier stays blind longer and does nothing more. Carrying a place from another squad by script: it is knowledge the engine does not give him. A routine for each kind of place before the comparison exists: the comparison decides whether a routine is ever asked for.

## Implementation and verification

Everything behind one dev feature, off by default (decision 6).

| Step | Functions or files | Check and expected outcome |
| --- | --- | --- |
| Trace of blind moments | The hold tick and `bcombat_fnc_cover_exit_reason`, log only | For each blind moment and each "threat lost": the options eligible and the gate that refused each. Fights are unchanged with the trace on |
| The squad's clock | `bcombat_fnc_knowledge_from_raw`, `bcombat_fnc_opening_age` | VR test: a squadmate behind a wall may act on a report 5 s old, and may not on one 40 s old or on another squad's |
| Comparison at the end of a blind hold | `bcombat_fnc_cover_exit_reason`, `bcombat_fnc_cover_reassess`, `bcombat_fnc_cover_expiry_choice` | Wall lanes: a blind holder with a squadmate's sighting rises or steps out. Every existing hold test still passes |
| Hidden way for a holder | `bcombat_fnc_initiative_offer` | A lane with a way unseen to a spot with a view |
| Corner routine | New, in place of the edge walk | The work on seating a soldier at a routine's anchor, in the [work plan](../workpad/workplan.md), and decision 2 first |

**Smallest experiment that could disprove it.** Step 3 with the rise and the edge walk as they are and the squad's clock, against the same build with the feature off, on the wall lanes and the broken ground. Criteria fixed before the run. The change fails if a view within 10 s of the decision is no more frequent than after today's hand-back (62% to 66% on VR), or hits in those 10 s are higher by more than two standard errors, or fewer than one offer in ten is chosen and started. Report how many choices started, arrived and took effect, and the time of each step.

**In play.** Soldiers behind walls who come up when a squadmate is firing at something; nobody rising again and again on a stale report; nobody left behind by his squad.

## Decisions for the maintainer

Answered on 25 December 2026. Those marked *maintainer* are the maintainer's, the others the coordinator's.

1. **May a squadmate's own sight time date a report?** The engine hands over the place but no time. Without this the report cannot be told from one six minutes old. **Yes, within his own squad** (*maintainer*). Another squad's knowledge is not used: the engine does not hand it over, and nothing is built to.
2. **What is a corner routine for on real ground?** A view of a known place from his corner is on offer in one hold in ten on Altis. A watch from the end of his cover is on offer in half. **The view of a known place first,** since it can be measured by the shot it gives, and the choice of cover is to prefer an end that shows the threat's place, which is what raises the one in ten. The watch from the end of his cover comes second.
3. **Is a heard shot a sighting?** The engine sets the sight time from it within about 50 m. **It keeps the threat alive and is not a view** (*maintainer*). A hold does not end as "threat lost" while the enemy fires nearby, and no shot or view is credited to a place for it.
4. **How far may staying resist the formation?** A man who stays while his squad moves on. **No further than today's leash** (*maintainer*). Orders, then formation, then his own initiative.
5. **The 1.5 m height of the place.** Keep it, or test the view against a kneeling man. **Trace both** in the plan's first step and decide from the trace.
6. **Which dev feature** this line of work belongs to. **A second one, `bcombat_dev_cover`,** for the decisions in and around cover (*maintainer*). The body's routines stay behind `bcombat_dev_body`.

## Results and handoff

### Corrections to the draft

| The draft says | The code and the engine |
| --- | --- |
| "Threat lost" compares nothing | True for a squad on a route. In a squad without a waypoint `bcombat_fnc_task_rejoin` puts the ending off for one call of `bcombat_fnc_initiative_try` after a run to cover, and there going back to his duty competes with a rise |
| The edge walk is an option today | Only in the hold of a halted squad without a waypoint, to his right, once a hold, to 1.8 m. Those holds are 1% of blind looks on the VR maps and 14% in the Altis village |
| "Threat lost" after 10 s | 60 s in the hold of a halted squad |
| The nearest known enemy | `findNearestEnemy` gives nothing for a soldier whose squad alone knows the enemy, until his own flag turns true some seconds later. The draft's "enemy his squad knows best" therefore needs a list of its own: `targetsQuery` has it |

### The line "look ended"

The decision log has a line for the end of every voluntary look over or round cover: `look ended`, with the seconds from the choice to the raise, the pose and the sight of the enemy, whether he fired, and why it was over (`bcombat_fnc_opening_log`). It is written whether the dev feature Cover is on or off, for the shipped look as well as for the blind one, and decides nothing.

### The trace

`lib/blind_hold.sqf` writes one line for each look the mod takes at a begun hold, at level 2 of the [action records](funnel_logging.md) and never otherwise. It says how the hold ends, what he and his squad know, what his spot would show of an enemy's place by a rise and by a step to the edge, at 1.5 m and at the height of a kneeling man's eyes, and **every** rule that refuses each. The questions about the spot are the mod's own (`bcombat_fnc_cover_rises`, `bcombat_fnc_cover_find_peek_pos`), asked as if the squad's sight time were his. It gives no command, rolls no die and leaves no variable. `tools/blind_holds.py` reads it.

24 against 24, both sides the same build: 12 fights on broken ground and 12 in the village (`ab1-2ba46cdd2a79`), 8 in the Altis village (`ab1-643fc88cb594`). No script error. A soldier is looked at about every 3 s, so looks of one hold are not independent; the counts of holds are the ones to rest on.

| | Broken ground | Village | Altis village |
| --- | --- | --- | --- |
| Holds, looks | 1,192, 4,662 | 545, 2,573 | 537, 2,057 |
| Blind looks (no enemy in view within 1 s) | 3,804 (82%) | 2,296 (89%) | 1,931 (94%) |
| Holds blind at every look | 815 (68%) | 392 (72%) | 469 (87%) |
| Blind looks on a route to a waypoint | 61% | 54% | 53% |
| Holds that end as "threat lost", at the longest time | 38%, 37% | 29%, 35% | 39%, 14% |
| Sight of the threat under 10 s old at a blind look: his own, any squadmate's | 44%, 76% | 46%, 78% | 54%, 75% |
| **Blind looks at which his spot shows the place of one of the eight enemies his squad saw last** | | | |
| already in view, by a rise, from the edge, any of them | 15, 19, 14, 42% | 9, 11, 11, 29% | 12, 14, 1, 23% |

**What refuses a rise that would show an enemy's place.** The first rule in the mod's order:

| | Broken ground, 712 looks | Village, 256 | Altis village, 264 |
| --- | --- | --- | --- |
| Under pressure | 28% | 18% | 3% |
| He fired lately | 26% | 21% | 23% |
| He was shot at lately | 9% | 18% | 12% |
| He never had contact himself, or too long ago | 9% (too old) | 9% (never) | 17% (both) |
| Nothing: the rise was open to him | 7% | 6% | 8% |
| Refused by his own knowledge and nothing else, all rules counted | 1% to 2% | 1% to 2% | 7% |

**The sight time is not what keeps him down.** In the same terms by holds:

| Holds in which, at a blind look, a rise would show an enemy's place | Broken ground | Village | Altis village |
| --- | --- | --- | --- |
| at all | 272 (23%), 22.7 a fight | 94 (17%), 7.8 | 115 (21%), 14.4 |
| and no rule but his own knowledge is against it: **what the squad's clock alone would open** | 35 (3%), 2.9 | 14 (3%), 1.2 | 15 (3%), 1.9 |
| and today's choice of enemy and the pause between two actions are set aside too: **the most a comparison could open** with pressure, rounds come in lately, orders and locks kept | 97 (8%), 8.1 | 36 (7%), 3.0 | 44 (8%), 5.5 |

On the VR maps 3 and 2 blind holders rose in 12 fights each. Of the looks the last row counts, those in the middle of a hold outnumber those at "threat lost": 137 to 36 on broken ground, 42 to 7 in the village.

**The moment "threat lost" is said to a blind holder:**

| | Broken ground, 412 | Village, 148 | Altis village, 204 |
| --- | --- | --- | --- |
| His own sight of the threat under 10 s old | 1% | 1% | 5% |
| **A squadmate's sight of that threat under 10 s old** | **58%** | **59%** | **40%** |
| His spot would show an enemy's place: by a rise, from the edge, any with those in view | 15, 10, 33% | 7, 6, 20% | 7, 0, 17% |

Median time left of the hold's longest time: 15 s on broken ground, 11 s in the village. About three quarters of these soldiers are on a route.

**A step to the edge** was refused in every look where it would have shown an enemy's place, on all three maps. The rule that refused all of them on the VR maps, and 9 of 10 on Altis, is that his squad is not halted.

**The two heights (decision 5).** Toward the threat itself, a rise shows the 1.5 m point in 250 looks and a kneeling man in 193 on broken ground, 75 and 68 in the village, 110 and 102 on Altis.

**What the trace cannot say.** A view of the place is not a view of the man. The rules were asked at the pace of the sweep, 3 s, and a pause of a few seconds may open between two looks. Altis is one village.

### What this means for the next steps

- **The squad's clock** changes how holds end more than what a soldier does from them. It would keep about half of the blind holds that end as "threat lost", for 11 to 15 s more at the median, and would open one to three rises a fight.
- **The comparison** is worth building if it weighs the enemy whose place his spot can show and not only the nearest or assigned one, and if it is asked while the hold goes on and not only at its end. Its ceiling is then 3 to 8 holds a fight. Asked at "threat lost" alone it is a fifth of that or less. The build order's step 3 names the end of the hold; its trigger paragraph already allows the hold tick.
- **The edge walk** adds nothing to a comparison unless its permission is widened beyond halted squads. That is not in the plan's decisions.
- **The heights:** test the view of a kneeling man for the rise. It costs one more line of sight and drops the views most likely to show nobody.

### Engine facts found on the way

Engine 2.22.154089, plain Arma ([probe](../research/probes/blind_hold/README.md), one field a case; [what a target order adds](../research/probes/report_target/README.md) for a soldier who has not seen the man himself):

- After a wall cuts the view, the spotter's sight time is renewed for some seconds more: 3.5 s in the probe, 12 to 14 s in the test's fixture. A sight time under 10 s old is not proof of a view within 10 s.
- `targetsQuery` gives the squad's youngest sight time less 1 s. In the fights this matched the living members' youngest within 0.1 s in 89% of looks; in the rest the list was younger. **It keeps the date of a dead squadmate**, so it can sort enemies but cannot answer "has a living member seen him".
- When the spotter leaves the squad he loses his sight time and the soldier who stays has it as his own, with his personal flag set.
- One `targetsQuery` costs 1 µs, one `targetKnowledge` 7.5 µs, each with one enemy known.

### Engineering choices

- "Threat" in the trace is the hold's own threat, or the nearest enemy the squad has seen within 60 s where it has lost that one. Judging only the enemy seen last, as a first version did, understated what a rise offers.
- Endings are read before the mod acts on them. Where a comparison then puts one off, the reader takes the hold as going on.
- `ab --action-trace` raises the level on the sides that record. It costs 0.5 to 1.1 ms a look, so a traced run counts decisions and compares no builds.
- The dev feature is not registered yet: nothing exists for it to switch.

### Verification of the first step

- Tier 1 clean. Tier 2 passes, with four tests of the reader and seven of the record reader.
- Tier 3: 106 of 107 tests, no script error. `test_hc_locality` failed ("LOF fire task should enter LOF-inhibited state before HC transfer"), before any handover. Repeated alone it passed 17 of 18, the other failure being "observed a real stride before transfer"; `9b2ac597` passed 12 of 12 beside 12 of those 18. The trace runs only at level 2, which no line of that test sets.
- `test_blind_hold_trace` covers what the line says, that a look leaves owner record, variables, stance and command as they were, that level 1 writes none, and the cost.
- Not run: a comparison of fights with the trace on and off. That it changes nothing rests on the test and on reading the code.

## Steps 2 and 3: the criteria, written before the first run

25 December 2026, on `claude/blind_hold_assumed_1`. One build, the feature on one side only, 24 against 24.

**A screen first:** six pairs on broken ground and six in the village, four in the Altis village, with the trace on both sides. Read with `docs/research/probes/blind_hold/compare_holds.py`. It stops the work if any of these holds:

1. Fewer than one look in ten that his spot offered and no rule refused is chosen, or fewer than half of those chosen reach the pose.
2. A view within 10 s of a look comes no more often than within 10 s of today's hand-back.
3. Hits in the 10 s after a look are more frequent than after today's hand-back.
4. A soldier is blind for longer in a hold with the feature on than with it off, by more than one standard error, without a larger share of holds that got a view or a round off.

**Then a panel** of the same scenes without the trace, in blocks of five pairs a scene, at least ten and at most twenty. It stops when the first measure below is two standard errors from zero in either direction on both VR scenes, or at twenty. For it:

- *Wanted:* a larger share of holds with a view or a round; fewer who walk off and are back within 3 m in 20 s.
- *Not allowed, beyond two standard errors:* longer blind seconds a hold; more hits in the 10 s after a decision; more dead.
- Everything else is reported and proves nothing by itself.

**The third screen,** written on 25 December after the first two failed the second criterion on broken ground ([what they showed](#the-screens)). The build has changed: a look lasts up to 12 s while nobody shows, since Arma tests a still enemy again only every 15 s or so, and rising from the ground no longer ends it. It is the last version to be screened in this round. Ten pairs on each VR scene, six on Altis, the same four criteria. Criterion 2 is also read as "one of the three nearest enemies in line of sight within 10 s", the same test for both, because the engine leaves a man who has just stood up without a sight of a still enemy he is looking at. If 2 fails by both readings the feature does not go to a panel.

## Steps 2 and 3: what is built

`lib/blind_hold.sqf`, asked on the existing maintenance sweep of a holder, about every 3 s. With `bcombat_dev_cover` off nothing of it runs but one line in the owner's log when a voluntary look is over.

**The squad's clock.** While a hold is quiet and his own knowledge would end it as "threat lost", he asks whether a living member of his own group has a sight time under 10 s old for any enemy he may know. If so the hold goes on. The date of a dead member is never used, nor another squad's knowledge. A heard shot counts here and nowhere else.

**The comparison.** A holder without a view of an enemy joins the comparison that already exists, with these options beside it:

| Option | Worth |
| --- | --- |
| A look at a place his squad has had in view in the last 30 s, for each of the eight enemies seen last | The terms of today's opening, with the squad's view for the age and the eyes of a kneeling man at the place |
| Stay | 8 points for a sighting made now, falling to 0 at 30 s, less 0.4 for each second he has been without a view; 3 more while a look is there to be had and only his own pause stands before it |
| Go back to his duty, once the rules of a quiet hold let him | The terms of today's resume. The seconds without a view count for it only where no look is to be had |

So with a squadmate's eyes on the enemy all the time, going back beats staying after about six seconds without a view. Another module offers an option of its own through `bcombat_blind_offers`, with the code that carries it out. No other file changes for it.

**A look** goes up to 12 s while nobody shows, and at least 6 s from the first sight of him. A round close by ends it at once, as do pressure, an order, a friend in the line, or a reported place that jumps more than 8 m from one check to the next, about half a second. His look follows an enemy who walks: that was meant, and until the adoption this record put it as 8 m for the whole look. Once he has seen him himself he fires, and stands up for it if his weapon does not clear from his knee ([adoption](dev_adoption.md#how-far-he-rises-for-a-look)). Until 26 December 2026 a clear line to the enemy near the reported place was enough for that, and the six seconds ran from then ([the decision and its cost](corner_routine.md#a-look-on-a-squad-mates-report)).

**The rules that refuse a rise,** each with what was decided. Counted in the first trace as holds a fight in which a rise would be open, on broken ground, VR village and Altis village:

| Rule | Open today | Open if changed | Decision |
| --- | --- | --- | --- |
| Pressure (suppression over 30 to 60 by boldness) | 4.9, 2.0, 2.6 | 6.7, 2.4, 2.6 | Stands. A suppressed man stays down |
| Fired lately, task ended lately | | 7.3, 2.8, 4.2 | 2 s in place of about 6 for a blind holder. The rule protects fire that works, and he has none |
| Shot at lately | | 5.8, 2.4, 3.1 | 2 s only while a living squadmate has had that enemy in view within 3 s, else as today |
| Both at 2 s | | 10.0, 3.8, 5.6 | |
| The pause after his own last look, longer after each fruitless one | | | Stands. He does not bob |

**How it reckons with what the engine sees.** Beyond 50 m Arma tests again whether a soldier sees a man only as time passes and either of them moves; a still enemy may stay unseen for 15 s though the line is clear, and a sight may read as current for some 13 s after it was lost ([probe](../research/probes/blind_hold/README.md), and the coordinator's note on the corner routine's own probe). Of 78 looks 77 were taken at a threat beyond 50 m. Therefore:

- A sight time alone never counts as a view, neither his own nor a squadmate's. It needs a line to the place now, or the mod's own stamp from when there was one.
- The comparison forecasts a view of the *place*, by geometry. It does not know whether the enemy moves and does not discount for it. That is why a look lasts up to 12 s.
- "Saw" in the log of a look on a report is his own sight of the enemy since 26 December 2026. In the figures here it is a clear line to the enemy near the reported place, which is not yet the engine's sight, and he fires only on that. Of 29 looks with a clear line 17 got the engine's sight within 3.2 s and 10 fired, while 8 had to wait 10 s or more or got none.

## The screens

Each on one build, off against on, mean of the paired difference ± its standard error. Three versions of the feature: these are three trials of an idea that was changed twice, so a figure that is good only in the third is weaker than it looks.

| | Broken ground | VR village | Altis village |
| --- | --- | --- | --- |
| Pairs: first, second, third screen | 6, 6, 10 | 6, 6, 10 | 4, 4, 6 |
| Seconds blind a hold | +1.9 ±0.4, −0.6 ±0.7, **−1.8 ±0.6** | +1.1 ±1.0, −1.1 ±0.7, +0.2 ±0.4 | +0.3, −2.4 ±1.4, −0.1 ±0.7 |
| Blind looks a fight | 2.2, 2.0, 2.0 | 1.3, 0.2, 0.8 | 1.8, 0.8, 0.8 |
| Reached the pose, had the line, fired (third) | 17, 8, 6 of 20 | 7, 4, 4 of 8 | 4, 1, 0 of 5 |
| A view in 10 s: after a look, after today's hand-back (third) | 82%, 74% | 65%, 64% | 38%, 20% |
| Hit in 10 s: after a look, after today's hand-back (third) | 0%, 18% | 5%, 16% | 0%, 4% |

- **The first version made men sit longer for nothing on broken ground,** and failed the fourth criterion there. The squad's clock did that: "threat lost" fell from 38% of the endings of blind holds to 8% and "max hold reached" took its place, while the comparison found little to do with the time. **The clock is not worth having alone.** The switch covers both or neither.
- **The second version** gave staying a lower worth and a price that runs from his own last view. Blind time no longer grew. Looks ended after 0.8 s at the median and a view followed in 45% against 68%, so it failed the second criterion.
- **The third version** let him stay up for 12 s, no longer ended a look for the movement of getting up, and no longer weighs his blind seconds against a look he can have. **It passes all four criteria on all three scenes.** A look that is on offer is chosen in 20 of 36, 8 of 16 and 5 of 7 cases; mostly it loses to recovering from suppression.
- **It is small, as the trace said it would be:** two looks in 60 holds on broken ground, one in 40 to 60 in the villages. Most blind holders are refused by the ground. In 1,759 of 3,183 comparisons of the third screen no place his squad has in view would show from his spot, against 643 refused by pressure and 60 in which a look was there to be had.

## The panel

The third version as it stood, no trace, 20 mission pairs on each VR scene and 20 on Altis, in blocks (`ab1-ef0ce18dae94`, `ab1-96328fdc4918`, `ab1-4fe2a1ad875f`, `ab1-dbc9b25b834d`). On less off ± standard error:

| | Broken ground | VR village | Altis village |
| --- | --- | --- | --- |
| **Wanted:** holds with a view or a round (off: 59%, 45%, 34%) | +0.4 ±2.0 points | −2.7 ±2.9 | +1.0 ±2.7 |
| **Wanted:** walked off and back within 3 m in 20 s | −5.3 ±3.7 points | +6.7 ±4.5 | −1.1 ±2.0 |
| Seconds blind a hold | +0.1 ±0.7 | −0.5 ±1.1 | −0.2 ±0.5 |
| Length of a hold, s | −0.3 ±0.7 | −0.4 ±1.0 | −0.3 ±0.6 |
| Hit in the 10 s after leaving a blind hold | +0.9 ±2.5 points | −4.4 ±2.3 | +1.5 ±1.6 |
| Dead, of 48 (off: 24.2, 27.8, 12.2) | +1.3 ±0.8 | +1.2 ±0.8 | +0.6 ±0.9 |

**The wanted effect is not shown on any scene, and nothing that was not allowed crossed two standard errors.** The panel ended at 20 pairs by its own rule. The three figures for the dead point the same way without any of them reaching two standard errors; [pooled they do](#more-dead-one-in-48-not-explained).

**A look does what it is for, and there are too few of them to move a fight:**

| | Broken ground | VR village | Altis village |
| --- | --- | --- | --- |
| Looks a fight: chosen, raised, in the pose | 3.3, 3.3, 2.9 | 1.4, 1.4, 1.3 | 1.5, 1.4, 1.1 |
| of them had the line to him, fired | 1.9, 1.0 | 0.9, 0.5 | 0.2, 0.2 |
| Median seconds from the choice: raised, in the pose, had the line, over | 0.0, 0.5, 0.6, 2.9 | 0.0, 0.6, 0.9, 2.3 | 0.0, 0.5, 0.9, 1.2 |
| An enemy in view in 10 s: after a look, after today's hand-back | 69%, 72% | 63%, 58% | 31%, 19% |
| An enemy in line in 10 s, the same | 85%, 81% | 78%, 66% | 42%, 24% |
| Hit in 10 s, the same | 2%, 16% | 6%, 13% | 8%, 4% |

A look and a hand-back do not happen at the same moments: a man looks when it has been quiet and his spot shows a place. So the fewer hits are partly the moment and not the choice.

## The ambush at 80 m

Not among the criteria, run because the switch should do no harm where the first seconds decide. Six soldiers walk into three ambushers, 80 m off (`cover_80_lethal`). The first 15 pairs were worse with the switch on: 3.97 of six dead in the first minute against 2.95, standard error 0.38. Most of that was there in the first ten seconds, before any look was taken, and at 200 m it went the other way.

So the reading was fixed before a repeat: 0.5 dead more and beyond two standard errors is real, anything else is chance. **Twenty new pairs gave 3.77 against 3.77, standard error 0.34** (`ab1-19d11335e6b8`; the first were `ab1-e8d90c33ca73`, `ab1-c11e0ffc2c5d`). It was chance.

## Squads without a waypoint

22 pairs of `waypointless_shift_24v24`, with the trace on both sides (`ab1-5a96f3fbc471`, `ab1-0207de54ec1e`), run for the [next plan](cover_to_cover.md) and read here as well. Three looks a fight. Holds with a view: +4.3 ±2.1 points, of 38%. Nothing else moved.

In the first six pairs the soldiers of the switch made far fewer moves to a better position: 17 against 44. The reading of a repeat was fixed before it ran: a loss beyond two standard errors is real. The 16 new pairs gave 75 against 90, −0.9 ±1.0 a fight. **Not confirmed. A small loss is not excluded:** all 22 pairs together say −1.9 ±0.9, but they hold the six that raised the question. Staying beat such a move twice in all the first six fights, so the choice itself is not what costs them.

## More dead: one in 48, not explained

**Seven comparisons of this one build, 108 pairs, say 1.1 ±0.4 more dead a fight with the switch on, of 48 soldiers.** That is three standard errors. No criterion asked for it: each scene alone stays within two. Both sides have the switch, so this is a deadlier fight and not a loss of one side. Read with [`who_died.py`](../research/probes/blind_hold/who_died.py):

| Dead a fight | Off | On less off |
| --- | ---: | ---: |
| All | 22.9 | +1.1 ±0.4 |
| Before the switch can act, up to 3 s after the first hold of the fight | 1.8 | +0.4 ±0.2 |
| After 20 s | 18.0 | +0.8 ±0.4 |
| Had never held cover | 13.5 | +0.7 ±0.3 |
| In a hold | 1.9 | +0.2 ±0.2 |
| Within 10 s of a hold that ended as "threat lost" | 0.6 | −0.5 ±0.1 |
| of a hold he left to go back to his duty | 0.1 | +0.5 ±0.1 |
| of a hold at its longest time | 1.2 | −0.3 ±0.2 |
| Within 10 s of his own look | 0.0 | 0.0 |

- **A third of it cannot be the switch,** because it falls before anybody has a hold to decide about.
- **Two thirds of it are soldiers who never held.** The switch does nothing to them directly. Among those it does act on, one ending has taken the place of another and the sum is nought.
- **What is left is +0.8 ±0.4.** That can be chance, and it can be an effect by way of the enemy: a holder who stays or looks is one who can shoot. The records do not tell the two apart.
- **To settle it** takes about 100 more pairs, some 10 server hours, for ±0.35. Not run: it matters only if the switch is to become normal behaviour as it stands, and the recommendation is that it should not.

## What stands, and what is open

**Recommendation.** Keep the switch as the ground for the next step, and do not present it as a gain. One switch covers the clock and the comparison: the clock alone made soldiers sit longer for nothing.

**Checks on the final code**

| | Result |
| --- | --- |
| `hemtt check`, `hemtt build --no-bin` | Clean |
| Self-test, `tools/test_blind_holds.py` | Pass |
| Full suite with a Headless Client, 108 tests, 35 other servers up | 107 passed, no script error, `test_hc_locality` passed. `test_combat_stress` failed: one survivor still in a cover move at the ceasefire check. Alone it passed 12 of 12 |
| `test_blind_hold` | 10 of 10 |
| `test_blind_hold_trace`, `test_opening` | 10 of 10, 4 of 4 |

**Cost.** One comparison takes 0.4 ms for a holder every 3 s, and finding out what his squad has seen 0.02 ms. The experiments: 380 missions, 18 server hours (screens 6.2, panel 6.4, ambush 2.9, squads without a waypoint 2.5), beside the suite and about 60 single tests. Two of the three screens judged versions that were then changed.

**Open**

- The figure for the dead above.
- Not played by anybody. To watch: a soldier who comes up from behind cover, looks for up to 12 s and goes down again. Does it look like a man looking, or like a target?
- Not tried on a hosted server, under Zeus or with a change of owner in the middle of a look, beyond what the test and `test_hc_locality` cover.
- A run whose last action begins in the final 0.1 s of a mission is refused by `tools/action_records.py` ("no ending", one log of 44 here). Not mended here.
- `shard_plan.json`, `initServer.sqf` and the counts in `test_settings_init.sqf` will conflict with other branches. `hop.sqf` and `route.sqf` are untouched.

**Next action** — the coordinator reviews `claude/blind_hold_assumed_1`. The corner routine can offer itself to the comparison through `bcombat_blind_offers`. The work goes on with [cover to cover with no order](cover_to_cover.md), a plan without code.
