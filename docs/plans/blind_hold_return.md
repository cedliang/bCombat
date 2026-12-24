# Back from a blind hold

[Moving between positions](../decision_roadmap.md#moving-between-positions) · **Draft for the coordinator and the maintainer, 25 December 2026. Not reviewed, not agreed, nothing built.** · Base `27917665` · Evidence on `claude/holds_groundwork`: [holds and places](../research/holds_and_places.md)

This draft was written by the contributor who did the groundwork and was handed on before anyone read it. Every figure is from the report linked above. The build order and the decisions at the end are proposals.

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
| Today's rise is refused mostly because the sight time is not the soldier's own | The trace shows another gate refusing most blind moments, such as pressure or the stance rule in `bcombat_fnc_may_raise_in_cover` |
| A view of the place he holds for the enemy is, often enough, a view of the man | In the trial, soldiers who rise or step out on a squadmate's report see an enemy no more often than those sent back today, 62% to 66% within 10 s on VR |
| Staying costs less than walking off and coming back | Hits and deaths in the 10 s after the decision are not lower for those who stay |

**Verify**

- Which gate refuses each blind moment today. Not measured. The first step below.
- The place is clamped to 1.5 m above the ground by `bcombat_fnc_anchor_from_knowledge`. A view of that point over a low wall need not be a view of a kneeling man. Not measured.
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

Nothing built. The evidence, the readers and the commands are in the [report](../research/holds_and_places.md) and its [probe guide](../research/probes/holds_and_places/README.md). Next action: the coordinator and the maintainer read this draft and settle decision 1.
