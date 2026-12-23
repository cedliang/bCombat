# bCombat decision roadmap

**Active roadmap · 23 December 2026 · [v1.29](../changelog.txt) released · [Release record](plans/release_1_29.md)**

**[Next](#what-to-do-next)** · v1.29 was released on 23 December. Voluntary positioning and long strides went in after a positive playtest of both together. Squads travel again between fights and a rifleman behind a blind fence can find a better place. The advance that stalls during contact is the next behaviour to work on. [Keep Moving Under Fire](plans/steady_travel.md#integration-on-master) shipped with them: a soldier under fire now runs the whole way to cover instead of standing while Arma plans. An [overnight batch](workpad/overnight_batch.md) on 23 December returned five branches that wait for review and play.

**Product direction.** Soldiers should routinely consider how to use cover throughout a fight, even between incoming rounds. Slower progress is welcome when it buys protection, recovery and sustained participation. Preserve prompt reactions and the ability to resume the right order. Allow [more freedom from formation](#formation-and-orders) in AI-led groups without an active waypoint or competing orders.

| Area | Decision | State |
| --- | --- | --- |
| [P1](#p1) | Smoke, move now or carry on | Released in v1.26 |
| [P2](#p2) | What evidence still justifies action after contact changes | Released in v1.26 |
| [Cover launch](#cover-launch) | Can the soldier start the move and return to the right order? | CEH released in v1.27 |
| [Player-led Halt](plans/player_squad_halt_cover.md) | Can AI subordinates seek cover when their player leader stops? | Fixed in v1.27 · opt-in |
| [P3](#p3) | Would revisiting a second contact in the same queue call help? | Closed on current evidence · no selector |
| [Participation from cover](#participation-from-cover) | What does the current position let the soldier do? | Study complete · common measure for the next decisions |
| [Leaving cover](#leaving-cover) | Which decisions make soldiers leave? | Measured on v1.27.1 · [squad traces](research/cover_departures.md) |
| [P4a](#p4a) | Is the proposed trip better than using the current opening? | Accepted at a free AI-led halt · [limits and evidence](plans/halt_position_value.md) |
| [Formation and orders](#formation-and-orders) | Should cover replay a search that bCombat initiated? | Search return and interrupted peeks accepted · [ownership limits](plans/using_cover.md#movement-duties-and-voluntary-searches) |
| [P5a](#p5a) | Can a soldier recover a useful view from a hold? | [Released in v1.28 · rise, edge walk and optional lean](plans/fighting_from_cover.md) |
| [Replacement Move](plans/fire_pause_ownership.md) | Can a soldier move away while returning fire? | Released in v1.29 · the cover STOP can supply timing without a second speed lock |
| [ATTACK](#attack-as-an-objective) and [expiry](plans/cover_reassessment.md) | When can the soldier keep engaging from shelter? | Released in v1.29 · merge `3092c49` · watch for static holds |
| [Movement fluidity](#movement-fluidity) | Can more soldiers make useful progress at once? | Long strides released in v1.29 · COMBAT hand-back built for playtest · the stalled assault is open |
| [Moving between positions](#moving-between-positions) | Can a soldier leave a blind hold for a better fighting position? | Voluntary positioning released in v1.29 · watch exposure at the shot |
| [Larger fights](#larger-fights) | Do these choices help across multiple squads? | Harness merged in `f1ae7de` · read every panel against a same-build control |
| [Reachable cover](#reachable-cover) | Would a different landing have helped? | Conditional on losses at the stop · keep J experimental |
| [P4b](#p4b) | Does Halt still preempt useful initiative? | Conditional on remaining conflicts after P4a |
| [P5b](#p5b) | Is a new voluntary detour worth taking on contact? | Deferred · Contact Cover remains opt-in |

Use the [project charter](../AGENTS.md#1-charter-what-bcombat-is-and-is-not) and [planning workflow](AGENTS.md). Read the decision model, then the relevant item and its code. The [checkpoint archive](checkpoint_roadmap_2026_12.md) is available for specific prior experiments. This document is sufficient to start planning without reading it.

## 1. Decision model

**One soldier, one perceived situation, one utility function across the eligible alternatives.** This is the target architecture. Section 2 describes the current implementation. Each step below should remove a concrete instance where call order, a random roll or a later override decides something the soldier could have weighed coherently.

### What belongs in one comparison

A decision is an opportunity to change what the soldier is doing. Compare the outcomes that can replace one another now, including leaving the engine or the current task alone. A new event can interrupt a slow decision. A quiet maintenance tick should never delay an immediate reaction.

Consider a soldier sheltering behind a low wall. Staying and engaging can be one plan. Shifting to a second position may buy a better view at the cost of temporarily losing protection. A third plan may be to keep following an existing order. Treating each verb as a separate rival would force a choice between activities that can coexist. Conversely, letting two systems each choose a move leaves the result to whichever command runs last.

**Value the position over time.** For each feasible plan estimate protection against perceived threats, what the soldier can observe or do now, and what a permitted change of posture could restore in time. Recent personal use of an opening is evidence. Discount it as the contact, geometry or pose changes. A group report can warn of danger without demonstrating a personal view. Credit a possible rise only if the soldier can execute it, use the opening and relinquish the pose.

A lull in incoming fire can mean shelter is working. As suppression falls, the soldier may be able to rejoin the fight from the same position. Distinguish a soldier ducking between opportunities from one repeatedly unable to see out. Reconsider on material changes and at existing task and hold checks. Let the comparison choose what to continue or change. Keep command sequencing, interruption and cleanup with the existing executors.

Keep triggers cheap. A trigger supplies new evidence and identifies which alternatives might have changed. It need not run every sensor or consider every action on every bullet. If two paths can choose between the same feasible plans in the same situation, they should agree on the ranking. A different outcome needs a named difference in evidence, urgency, permissions or commitment.

**Match evidence to the decision.** An [engine estimate](research/engine_knowledge.md) can drift after sight loss while reporting tiny error. Preserve the original source and time. Separate personal sight, shared information, imminent danger and unknowns. An [event](research/event_delivery.md#decision-table) can prompt a local read but can be late, absent or delivered on another machine. Recheck authority where the command runs. An administrative casualty notification alone cannot tell a soldier who caused it.

### From evidence to action

1. **Read the situation once.** Capture the triggering event and time, current action and claims, orders and formation constraints, perceived threats with source, age and uncertainty, current protection, posture and movement. Read suppression, effective alertness and the soldier's persistent disposition. Gather extra facts only when a candidate needs them. Keep observations separate from proposals.
2. **Establish permission.** Locality, player or mission ownership, explicit orders, feature locks, permitted knowledge, safety, physical feasibility and resource conflicts can rule an action out. A player order cannot be outscored. A bearing sufficient to judge cover does not identify a target. Existing order and formation rules determine how much freedom remains.
3. **Offer feasible plans.** Include the current action when valid. A proposal describes what the existing executor can actually deliver. State any required posture, destination, commitment or follow-up. During comparison, leave commands, claims, reservations, action cooldowns and failure counters untouched. A bounded search may record its own cost.
4. **Score once.** Compare expected protection, exposure during the action, ability to engage, progress toward the existing objective and the cost of delay or switching over a comparable interval. Use named contributions in common units. Suppression, alertness and disposition can change the relative value of those outcomes. Record the same total that selected the winner.
5. **Commit through the existing owner.** Revalidate changing conditions before issuing commands. If the winner became invalid, take a still-valid fallback from the same decision or yield. A changed order invalidates the old choice. Dispatch must not substitute an unrelated preference. Only the admitted action acquires the resources it needs.
6. **Observe and release.** Distinguish choice, admission, command, physical response, result, interruption and release. Arrival alone cannot prove protection. Yield to a new order. Reserve movement recovery for a failure of a move that bCombat still owns. Ownership may survive a task. Check what the soldier is still holding and which order they actually follow after release.

**Check what reached the comparison.** A useful contact can disappear during event processing, a useful point when reducing each object to one candidate, or a stationary action when an earlier caller takes the task slot. Before changing weights, recover the excluded alternative in a controlled case. Test whether it was permissible, executable and worth the extra work. A safe way to give movement back matters when deciding whether to borrow it in the first place.

### How to extend the score

Use the cover comparison as the starting scale. Keep specialised geometry, perception and execution code in the modules that understand them. A common maximum over unrelated totals does very little. For example, a small burst-versus-shift score from initiative cannot meaningfully compete with dozens of cover points until both describe the same trade-off.

For each new rival, write down two situations in which the preferred choice should reverse, changing one input where possible. Also name a case where the outcome must stay the same. Use those cases to calibrate the terms before tuning against noisy live fights. Avoid paying twice for the same benefit through a gate, a score and a dispatch rule.

When time to benefit differs, [compare over a fixed interval](research/utility_ai_literature.md) justified by the opportunity. Include the transition, possible interruption and remaining benefit. Compare with today's rule before adding terms. Test late successes and failures separately. Keep uncertain outcomes explicit until a measurement supports a probability.

Keep explicit, stable tie rules and a reason to finish a good action. Commitment can fade or end when material evidence changes. A fresh order, a lost permission or an invalid destination cannot be held off by a commitment bonus. Use the existing per-soldier disposition for persistent variation. Review randomness that chooses actions separately from variation in execution timing.

**A useful boundary test.** With a known threat, permission to engage and an otherwise eligible loose pass, suppression 25 can allow a low cover position up to 15 engagement points. At 26, [reactive intent](../addons/main/lib/cover.sqf) changes and the bonus disappears. This also affected the v1.25 smoke override. Test both sides before changing either rule. If the jump produces poor choices, compare a declining weight in a separate change. Keep permissions absolute.

### Bound the cost

Reuse cheap measurements, shortlist before expensive queries and prefer a conservative estimate to delaying an urgent reaction. Keep “unmeasured” distinct from “measured and exposed”. A winning upper bound must account for every eligible rival and the tie rule. A shortcut proved for destinations alone might miss a new action. Test the shortcut alongside a small exhaustive comparison on controlled inputs.

Reuse a recent decision only while the relevant evidence, order, pose and protection still support it. A cache hit should avoid work without hiding a changed situation. Preserve the fallback when a probe budget runs out. Measure both operation counts and elapsed cost before widening a search or sharing results across soldiers.

## 2. Current implementation

Check the current checkout before scoping work. Function names in this document omit the common `bcombat_fnc_` prefix.

| Area | Existing behaviour and boundary |
| --- | --- |
| [Utility](../addons/main/lib/utility.sqf) and [cover](../addons/main/lib/cover.sqf) | `cover_situation`, `cover_held`, `cover_choose` and `cover_evaluate` compare Stay, Continue, Press and individual destinations. Stay uses protection here, Continue considers an existing protected destination and Press represents carrying on. Movement drive falls as pressure rises. Press includes boldness, alertness and recent commitment. |
| [Reactive decisions](../addons/main/lib/suppression.sqf) and [events](../addons/main/lib/event_handlers.sqf) | Incoming fire, hits and explicit requests have different permissions. Compatible protected reactions can be reused for up to a second after a protection check. A hit can reopen an ordinary search. On incoming fire, eligible smoke joins the shared comparison. Scripted return fire remains a separate, compatible follow-up. |
| [Perception](../addons/main/lib/geometry.sqf), [hearing](../addons/main/lib/hearing.sqf) and [danger](../addons/main/lib/fsm.sqf) | Alertness and suppression are separate. Heard gunfire contributes the strongest gain in a one-second window. A recent, precise enemy fix within 150 m can keep effective alertness at 20 while underlying recovery continues. Hearing and incoming fire cannot grant scripted recognition. Visible confirmation requires a fresh, precise personal sighting while Arma is registering it. |
| [Movement](../addons/main/lib/movement.sqf) and [tasks](../addons/main/lib/task.sqf) | Search estimates shelter along a straight segment. Travel logic observes actual progress and engine plan changes. It allows detours and can reconsider a lost reactive move once. A route estimate cannot establish reachability. |
| [Halt](../addons/main/lib/halt.sqf), [contact](../addons/main/lib/contact.sqf) and [initiative](../addons/main/lib/initiative.sqf) | At a free AI-led halt a demonstrated opening can beat or tie an ordinary destination. Continuing takes no task or movement claim. Contact uses the shared comparison with extra eligibility and switching costs. Initiative looks for an engagement from here before comparing a burst and a shift, with a possible later hand-back. [Maintenance](../addons/main/lib/maintenance.sqf) orders these attempts. |
| [Opening](plans/fighting_from_cover.md#decision-and-ownership) | The existing initiative comparison can use a rise from a hold, one [right-edge walk](plans/cover_edge_response.md) at a free Halt or an [optional kneeling lean](plans/native_lateral_adjustment.md). Each requires its own permissions. A change of posture or a step does not renew the hold. |
| [Cover release](../addons/main/lib/task.sqf) | Since [v1.27.1](plans/cover_cohesion.md), `task_rejoin` checks horizontal distance to the movement anchor against 80 m before `cover_exit_reason` considers the minimum hold, pressure and threat. This is separate from the [formation slot used in selection](../addons/main/lib/movement.sqf). A [witnessed return duty](plans/cover_reassessment.md) can admit one comparison at ordinary expiry, granting up to ten more seconds. [ATTACK travel and retention](plans/attack_tactical_authority_synthesis.md) spend that opportunity when used. An observed departure beyond 3 m retires positional benefits while preserving STOP cleanup. |
| [Owner](../addons/main/lib/owner.sqf) and [unit lifecycle](../addons/main/lib/unit.sqf) | Task priority controls preemption. A cover hold, hearing scout or continuing burst can still occupy a resource after the initiating task. Check `owner_may_act` and the [command inventory](command_ownership.md). A free task slot alone is insufficient. |

**Defaults to preserve.** Halt Cover is enabled for AI-led squads. The player-led setting defaults off. Contact Cover, Native Lean and continuous line-of-fire safety remain opt-in. [Direct Cover Hops](plans/direct_hop_smoothness.md) and Confirm Visible Contacts default on. The [settings source](../addons/main/config.sqf) and [settings test](../tools/test_harness/bcombat_test.VR/tests/test_settings_init.sqf) describe the interface. Preserve existing alertness gains and suppression recovery while comparing new decisions.

**Known limits.** Attack travel can time out even when a replacement is detected promptly. The north-wall fire-bearing case has intermittently ended exposed. The [v1.25 implementation record](cover_decision_implementation_plan.md) distinguishes those failures from confirmed engine takeovers. Retain the checks and report repeated failures. The positive playtest does not establish that every experimental option or multiplayer configuration was exercised.

## 3. Work programme

### What to do next

**Three accepted changes were released in v1.29 on 23 December** ([release record](plans/release_1_29.md))**.** The maintainer played [voluntary positioning](plans/voluntary_positioning_synthesis.md#integration-on-master) and [long strides](plans/long_strides.md#integration-on-master) together, found that the build plays well and accepted both. Merge `8b239cc`. [Keep Moving Under Fire](plans/steady_travel.md#integration-on-master) followed in merge `9dedbdf` after its own playtest. Earlier feedback still applies: keep the restraint in YELLOW, reasonable aggression in RED and waypoint obedience, and use the same tactical valuation in both colours.

**An unsupervised overnight batch on 23 December returned five branches. One is merged: the suite fixes, in `a238276`.** The [coordinator's review](workpad/overnight_batch.md) has the evidence for each. Three are verified together on `claude/combat_handback_playtest` at `3df95bc`: the full suite passed 93 of 93 there. Seven follow-up branches were commissioned the same day and are named below.

**The host was restarted that afternoon for a memory upgrade, and five unfinished branches passed to successor agents.** Each reviewed what it inherited before continuing. Every recount reproduced, and the reviews changed what the numbers can carry, item 2 above all. See [the successor round](workpad/successor_round.md). The coordinator has not yet recounted the reviews.

1. **Decide on two branches.**
   - `claude/route_planner_agent`, held. Route planning no longer puts a civilian into the mission, but the agent it uses exists on every machine and a **Game Logic present** trigger sees him. The maintainer asked whether `calculatePath` given an exact class would remove the civilian with a one-argument change. It does not: the planner is still a civilian. For a soldier owned by a Headless Client the branch's agent is not hidden on the server, and whether it teaches an enemy where an unseen soldier is has not been measured. A successor is running the probe that decides it and is branching the route-shortening cap off alone. See the [review](workpad/overnight_batch.md#the-planning-agent) and [the successor round](workpad/successor_round.md#clauderoute_planner_agent).
   - Play `claude/combat_handback_playtest`. bCombat gives its COMBAT order back once Arma's alarm has lapsed. Squads gained 474 m in the 150 s after contact, against 205 m on master and 505 m in plain Arma. A second ambush soon after finds them standing.
2. **[The advance that stalls during contact](#movement-fluidity).** The [24 against 24 baseline](workpad/overnight_batch.md#results-of-the-second-round) locates it: a squad leader late in the fight, on a live MOVE route with no bCombat task, screened and unsuppressed, under Arma's alarm. Two attempts did not reach him. A bound to cover farther along the route (`claude/advance_under_contact`) was chosen about once per squad in a small scene. A preference for cover ahead (`claude/cover_ahead`) shifted cover choices and not the advance, because cover moves go sideways for want of protected ground near ahead. The bound was then measured on the 24 against 24 panel and rarely acts there. Two experiments are running on that panel: long strides under the alarm (`claude/alarm_strides`), and master with v1.25's old recovery routine restored (`claude/late_stall_origin`), which asks what v1.25 did for this leader. **A [review on 23 December](workpad/successor_round.md#the-leader-is-a-small-part-of-the-gap) found the leader to be about 12% of the gap.** The coordinator's recount agrees. A [reference panel](workpad/successor_round.md#the-reference-panel) of ten pairs at each of 30 and 60 frames a second then showed the same gap and the same make-up at both: followers in cover holds between 20 and 90 s, followers standing free on a move order after 90 s, and leaders rising no more than followers. Followers are held longer than the fire lasts: seconds held with no near miss in the last six seconds double. **Long strides under the alarm came back negative**: strides are rare in a real fight (14 and 5 in ten fights), the stall does not move, and the squad does not follow. The maintainer closed these three prototypes and covering fire on 23 December. None is merged, and [one page](research/closed_contact_prototypes.md) records what each showed and what would justify trying again. A later split found the difference in the followers' destinations: on v1.25 a follower is on a far destination of his own for twice as much of his time, and on master he stands in formation near his slot. **The restored-routine experiment confirmed it** ([report](research/late_stall_origin.md)): master with v1.25's recovery routine switched back on recovers about 70% of v1.25's advantage at 30 frames a second, in all ten pairs, by taking every man out of his formation with each re-issued move. Commanding the leader alone or the followers alone does not. At 60 the change is no larger than [master's distance from itself](workpad/successor_round.md#the-same-build-control-and-what-it-does-to-each-comparison) and is unproven. The leader was never the point. It costs cohesion and by an earlier study waypoint edits, so the routine is not a candidate as it stands. By the route-edit scene v1.25's squads largely ignored a moved waypoint (111 of 133 men still on the old goal), and the restored routine brings a third of that back. **The longer holds are not the 80 m hold limit's doing**: with the limit [back at 25 m](workpad/successor_round.md#the-hold-limit-back-at-25-m-keep-80-m) nearly half the holds end on arrival, the rest last as long, and standing does not change, so the limit stays. [What ends v1.25's holds sooner](workpad/successor_round.md#what-ends-a-hold) is mostly that a quarter of them belong to followers with no formation leader to return to, who resume the ordered move after a few quiet seconds. On master a follower stays in cover while he remembers the enemy and his leader has not advanced. **[Plain Arma was then run on the panel](workpad/successor_round.md#plain-arma-master-stands-about-as-much-and-v125-is-the-outlier): master stands about as much as Arma without the mod, and v1.25 is the outlier.** Plain Arma reaches the objective and loses most of the squad, master keeps twice as many alive and does not arrive in the time, and v1.25 sat between them by breaking formation. **The question this leaves for the maintainer** is how far a soldier in contact should leave his formation on his own initiative, and how much of master's survival he would trade for ground. How much of the extra standing is soldiers firing is [not settled](workpad/successor_round.md#standing-and-firing).
3. **Does fire suppress at ordinary range?** Covering fire was built on `claude/covering_fire` and found almost nobody to recruit ([closed](research/closed_contact_prototypes.md#covering-fire-from-individual-decisions)). At 170 m the squad's fire had no relation to the enemy's fire at a runner. Measure what incoming fire does to a soldier's own fire before any further work on fire and movement: `claude/fire_effect`, commissioned.
4. **The first seconds of contact.** Caught walking in AWARE, bCombat's squads fired 63 rounds against plain Arma's 127 and hit less than half as often. Nobody has traced why: `claude/first_contact`, commissioned.
5. **[Larger fights](#larger-fights).** The teamfight harness is on master, merged in `f1ae7de` from `claude/teamfight_harness` at `81bfa9a` on the maintainer's decision: tools and documents only, the full suite 91 of 91 on the coordinator's [trial merge](workpad/successor_round.md#claudeteamfight_harness). Its [baseline](workpad/overnight_batch.md#results-of-the-second-round) shows master standing still more than v1.25 in 10 of 10 mirrored pairs, with Arma's alarm up throughout. That headline reproduces. Its reading "late in the fight, leaders first" does not survive the review of item 2.
6. **Two orders carried out late.** A soldier who stands after his group returns from a Headless Client, slow or failed in 9 of 33 missions, and a cover move under an engine `ATTACK`, failed in 9 of 41: `claude/late_orders`, commissioned.
7. **[Loose end of the merge](plans/long_strides.md#remaining-work).** A joint automated scene for a release from a hold followed by a stride.
8. **The benchmark's frame rate.** Every no-client test and benchmark runs at 30 server frames a second, the engine's idle cap, and the Headless Client shard runs uncapped near 950. The maintainer's real server runs at about 70, and 52 to 60 under load. One merged feature measured the same at 30 and 60. `claude/harness_speed` makes the cap a recorded option and shortens the suite with a deterministic shard plan. **The larger-fights finding of item 5 holds at 60**: on the [reference panel](workpad/successor_round.md#the-reference-panel), ten pairs per cap on the upgraded host, the gap to v1.25 is the same size and has the same make-up at both caps. See the [coordinator's assessment](workpad/overnight_batch.md#the-benchmarks-frame-rate-and-how-long-a-run-takes).
9. **A soldier can lose skill for good after suppression.** Found on 23 December on the way to something else: in the frame after bCombat lowers a suppressed soldier's aiming accuracy and spotting distance, the maintenance pass can read the old value, take the difference for a change the mission made and keep the lowered skill as his normal one. Counted in a 24 against 24 fight: 8 and 6 losses per mission on master, 1 and 3 on v1.25, skill falling from 0.5 to between 0.14 and 0.48. The charter forbids changing skills. Not fixed. See [the record](workpad/successor_round.md#a-fault-on-master-found-on-the-way-a-soldier-can-lose-skill-for-good).

One owner handles free formation travel: long strides while the setting is on, the formation refresh while it is off. The cover owner handles the choice and execution while a hold exists.

### Movement fluidity

**Long strides merged in `8b239cc` after the maintainer's playtest. Released in v1.29.** See the [plan and integration record](plans/long_strides.md), the [study](research/combat_strides.md) and the [v1.25 comparison in towns](research/town_fluidity.md).

In COMBAT Arma plans one short trip to the next cover and then waits. A soldier who has stopped on an AI-led squad's MOVE route now reads AWARE for about a quarter of a second while Arma plans his next stretch. He gets no order, so a moved waypoint has nothing to undo. The leader does it once he has stood for 20 s, adjustable from 10 to 30 s.

| Quiet travel in COMBAT, twelve Altis street routes | v1.25 | Before | Long strides |
| --- | ---: | ---: | ---: |
| Four or more of six moving, % of time | 23 | 6 | 45 |
| Mean gain in 150 s, m | 114 | 55 | 117 |
| Farthest from the leader, m | 105 | 43 | 51 |
| Leaders on a moved waypoint, % | 0 | 100 | 100 |

- **It cannot act during contact.** While Arma's own alarm is up a soldier reads COMBAT whatever he is ordered, so the borrowed AWARE changes nothing. Strides help a squad that was ordered into COMBAT and has no alarm, which is where bCombat leaves most squads after a fight.
- **The stalled assault is open.** Soldiers [standing on a live route](workpad/positioning_playtest.md#recount-by-how-far-the-fight-had-got) while defenders are known need a different answer. A bound offered to a soldier who stands did not supply it. The stands are two-second stops, and bCombat's own reactive cover takes about 40% of a leader's time. See the [overnight review](workpad/overnight_batch.md#the-advance-under-contact).
- **Known costs.** About one passage through a house wall per squad in 200 s, against one per three squads. Men finish their path after a waypoint is deleted. The measurements are automated runs on a 30 fps server.
- **The formation refresh is kept, and is off while strides are on.** v1.28 renewed the follow order of a follower more than 20 m from his place behind a moving leader. The [movement experiment](plans/movement_fluidity.md) widened that through a leader's pause. It could act during contact, where strides cannot, so the default build no longer has it there. It helped on open ground, did nothing in streets (5.7% against 5.2%) and stopped men who were already walking. The maintainer keeps the code (22 December) to try it during contact.
- **Built, waiting for a playtest.** `claude/combat_handback` gives bCombat's own COMBAT order back once Arma's alarm has lapsed and the squad has been left alone for 45 s. Arma's alarm lapses about 30 s after the last living enemy the squad saw is gone, and holds for about six minutes while he is alive and hidden nearby. Gain and cost are in the [overnight review](workpad/overnight_batch.md#the-combat-hand-back).

The [old helper](plans/perceived_evidence/follow.md#master-needs-the-personal-move-to-create-this-pattern) reached the same pace by personal moves and lost later waypoint edits.

### Larger fights

**The harness is on master, merged in `f1ae7de` from `claude/teamfight_harness` at `81bfa9a`.** The observer's one write into the mod is opt-in and the real leader is logged. Read every panel against a [same-build control](workpad/successor_round.md#the-same-build-control-and-what-it-does-to-each-comparison) first. Its first [baseline](workpad/overnight_batch.md#results-of-the-second-round) on 23 December: sustained stops 0.29 on v1.25 against 0.39 on master in ten mirrored pairs, 10 of 10, with a same-build spread of ±0.02. The baseline read the stall as late, on a live MOVE route without a task, leaders first. A [review on 23 December](workpad/successor_round.md#the-leader-is-a-small-part-of-the-gap) and a [reference panel at both frame caps](workpad/successor_round.md#the-reference-panel) put leaders at 11% to 18% of the gap, which is their share of the soldiers. The rest is followers: in cover holds between 20 and 90 s, standing free on a move order after that. Arma's alarm never lapsed in 192 squad-fights. The [benchmark brief](workpad/fluidity_and_cover.md#larger-fights-and-replay) starts at 24 versus 24 with damage. Compare fresh paired missions, balanced roles and same-build controls. Report distributions across missions, including the worst outcomes, observer cost and simulation load. Use replay to distinguish effective pauses from stalling. Preserve the small controls. Measure how often each branch actually has an opportunity to act before crediting it for a field outcome.

### P1

**Smoke, move now or carry on**

Merged in `ae8da5f` after a positive combined playtest. Defensive smoke requires a recent personal sighting and competes with staying, continuing and moving to cover. A deferred search cannot trigger a throw. A new order can interrupt startup. In 40/40 smoke-enabled wall trials the combined build followed the cover choice and finished protected. A reduction in damage remains unproven. See the [implementation and results](plans/smoke_and_cover.md#combined-build-with-direct-cover-hops) and [playtest record](plans/smoke_and_cover.md#playtest-and-merge).

### P2

**What the soldier still knows** · [Implementation and playtest](plans/perceived_evidence.md)

The maintainer approved the playtested branch at `7ac4152`. A soldier may pursue a lost assignment once per corroborated personal sighting, to the sampled point. A sound retains its own location. Only a precise, still-visible sight can earn scripted confirmation. The proximity scan is gone.

An active MOVE reserves the leader against voluntary searches. Followers can refresh formation during a long advance and a leader leaving cover can rejoin the shared route. Preserve later waypoint edits. [Reissuing a point](plans/perceived_evidence.md#what-accounts-for-the-slower-advance) can restore travel while silently taking control from the mission.

The [first-contact confirmation](research/cover_freeze.md#confirmation-on-the-playtested-build) found 0/27 exposed halts on this build and 27/27 when either former knowledge boost was restored separately. Keep visual confirmation and the existing morale tuning. Already recognised enemies, subordinate pauses and exposed landings remain distinct cases.

### Cover launch

**Editable routes are the default after cover.** The maintainer accepted CEH after playtesting. [The implementation](plans/cover_launch_integrity.md#editable-routes-and-overlapping-cover-moves) keeps the first-issue permission checks and cooldown correction. A leader can wait briefly for a direct follower already starting an independent detour. A follower can take an ordinary first leg when the leader is also leaving. These changes helped both members reach shelter and obey the later turn in the [overlap comparison](workpad/cover_policy.md#separating-shelter-from-the-later-turn).

**Mission convention.** Use [editable group waypoints](../readme.md#for-mission-makers-and-server-admins) for squad routes. A matching self-led AI Move follows the route after cover even while isolated. A coincident personal or team order can lose its independence, including one given during admission. Protect distinct destinations, player orders and movement locks. Keep the [old private-duty scores](research/cover_policy.md#what-earns-its-place) visible. Revisit [Recovery](workpad/cover_policy.md#revisiting-recovery) if repeated losses in real missions warrant the trade. Keep reconsideration after an edit separate.

**Keep the historical ATTACK travel investigation closed.** The [primary comparison](research/attack_launch.md#primary-replication) found 331 versus 333 arrivals in 568 common requests on v1.26 and the original guard at `23b407c`. It neither explains the earlier loss nor tests the merged build. Reopen for a reproducible departure on the current build, starting with [that approach](research/attack_launch.md#implications). Keep stationary starts, uninterrupted travel, a hidden order and leaving shelter after a hold separate.

### Participation from cover

**Measure the whole encounter.** Over the same encounter window, count time with actual protection and fresh personal observation together, useful responses from shelter, exposed pauses and the longest gap in participation. Keep brief looks and returns visible. Include every assigned soldier, even those who never arrive. A soldier losing sight behind a wall is still in the comparison. Independently mark when the opponent moves, stops applying pressure or leaves the fight. Check whether waiting made sense and how quickly the soldier adapts. Observer knowledge stays out of the decision.

In the [Town B comparison](workpad/cover_policy.md#separating-shelter-from-the-later-turn), 115 of 384 soldiers on the previous build and 141 of 384 on the CEH prototype both gained shelter and obeyed the later order. Adding a requirement to fire again before withdrawal left 23 on each. This does not establish whether they had a useful view or a reason to act.

Use the [existing observer](research/cover_participation.md#what-counts-as-participation). Include justified waiting, lost opportunities, time to recover after a change, repeated trips without a gain and actual rejoin. At group level, observe how many members remain involved as pressure shifts. A useful advance by one soldier while another holds can look like cycling. Check what each gained and whether the group retained contact. Keep decisions local to each soldier.

### Leaving cover

**The [v1.27.1 study](research/cover_departures.md) reproduced cycling.** Of 40 departures followed by movement, renewed pressure and a new claim in initially unordered squads, 39 followed holds without confirmed personal sight or an impact-linked shot. Twenty-five returned within 3 m. Some pauses may have bought recovery. A separate 51 holds across all duties gave way directly to another movement claim. A new shooter can invalidate an otherwise useful position.

A [working opening](research/position_value.md) now competes at a free halt. During a hold, a soldier who has lost sight of the fight may still be able to recover a view or reach a better position. In [eight further fights](research/probes/cover_departures/exit/README.md), an ordinary posture showed a nominal opening to the initiative focus at nine of 24 time limits and none of 35 threat-loss releases. Check [during the hold](plans/using_cover.md#from-arrival-to-the-next-opening) while there is still time to act. Preserve useful waiting, immediate defence and legitimate departures. No general increase in hold duration.

#### Formation and orders

**Check the source of the duty.** The [80 m limit](plans/cover_cohesion.md) stays. No hold ended on that limit in the main panel. The maintainer accepts extra separation where only native formation competes. A soldier with no waypoint can still owe movement to a script. Preserve mission and player orders, locks, safety, locality and waypoint semantics.

In the [turn comparison](research/cover_departures.md#which-duty-survived), all ten edited routes ended with the correct leader plan. All ten scripted group moves ended on the old point, against zero with cover disabled. The [native check](research/probes/group_turn/README.md) reproduces this cost of personal replay and the loss of private orders with unconditional self-follow. Keep the editable route convention and the current policy for ambiguous duties.

**Accepted in `aa68412`.** A distinct MOVE can supersede [a locally proven investigation or pursuit](plans/voluntary_move_ownership.md) that began without a waypoint. The leader can resume the route. A member needs a search outside the permitted area and a leader already following that route. [Interrupted peeks](plans/peek_ownership.md) no longer supply a private return point when the leader’s spent step is still identifiable. Preserve genuine personal orders. If all newly rejoined followers move independently, ambiguity can still cost the leader a turn. Verify the actual travel after hand-back.

#### ATTACK as an objective

[Integrated in `3092c49`](plans/attack_tactical_authority_synthesis.md#integration-on-master). A fresh urgent reactive trip can interrupt an AI-led attack on its first planner leg. A useful screened hold can instead briefly slow the soldier while ATTACK remains active. Keep native pursuit as a genuine option. Track the body, assigned opponent, actual view and next action. A STOP retained for cleanup does not establish tactical use of the old position. Preserve player Engage and [hidden-order controls](research/movement_authority.md#commands-concealed-by-attack).

#### Moving between positions

**Merged in `8b239cc` after the maintainer's playtest. Released in v1.29.** [Voluntary positioning](plans/voluntary_positioning_synthesis.md#integration-on-master) compares using the current angle, recovering, resuming duty and crossing to a better place in one decision. A soldier in a blind hold can transfer and keeps the original duty and area. A new sighting can permit another move. At a settled halt with no active waypoint a free soldier gets the same choice. It grew from the [successive-cover candidate](workpad/prototype_review.md#fighting-from-successive-positions), whose staged results follow. Watch how much of the body a soldier gives up for the shot, and unproductive second trips. No build offers a bound forward under a live route. Preserve [CEH](#cover-launch), distinct orders, fixed posts and immediate reactions. Keep history local to the current episode until a broader use has a demonstrated benefit.

In deliberately staged blind positions, 20/21 regained sight against none on master. Only 3/21 hit from a held position with a clear view and at least two torso points screened. The opponent held fire. Play with damage and moving opposition. Check whether the soldier keeps a useful first angle, where the body lands and how soon the right duty resumes. The frequency of these opportunities in live team fights remains unknown.

### P3

**Close the same-batch contact selector.** The [study](research/contact_opportunities.md) reproduced a lost second option in controlled queues. In 26 fully observed server missions, eight alternatives looked eligible when the winner failed. Five faced an existing task constraint and the other three had evidence of a timely response. The study found no clear opening a second choice could recover.

Keep the current handler. Reopen if representative play repeatedly shows a free soldier losing a permitted alternative in the same call and remaining unresponsive until the opportunity closes. A visible opening without a matching cue raises a separate question about what the soldier perceived. See the [decision and conditions for reopening](plans/contact_responses.md#decision-and-scope).

### Reachable cover

**Reopen for a recurring landing problem.** If soldiers arrive blind, try the [other position on the same object](research/cover_participation.md#which-alternatives-survive) through a real approach. If stopping variation erases the advantage, changing the ranking alone will do little. If the approach itself is obstructed, J is the first selector comparison. The [participation recount](workpad/cover_participation.md#what-to-carry-forward-from-gemini) found little additional simultaneous view in the small current sample.

[J](research/reachable_cover.md#engineering-recommendation) tries three landing depths at the end of one object, reprices the approach conditionally and checks room across the end once. Keep the original offer as fallback. Leave Stay, Continue, Press and smoke in the common comparison. Preserve the executor's independent route check and native fallback. In the [formation tests](research/reachable_cover.md#where-the-smaller-change-does-affect-live-play), soldiers still reached a hold in 13 of 22 cases where the executor declined the full initial hop.

In [deliberately challenging layouts](research/reachable_cover.md#does-the-end-check-pay-for-itself) J delivered 119/152 sustained screens against 23/152 on v1.26. The Altis street panel compared J with a more expensive alternative and found no added winners. The favourable wall encounters reduced exposure and progress together. Compare the current selector directly with J on ordinary routes with both freestanding and continuous walls. Distinguish improving a planned detour from inducing a new one. Require [useful shelter](#participation-from-cover), later obedience, tolerable spacing and measured cost before a gameplay proposal. [Rebase explicitly](research/probes/reachable_cover/README.md) and preserve the original pins.

### P4

**What to do during a halt or lull** · [Completed investigation](research/maintenance_decisions.md) · [Replay instructions](research/probes/maintenance_decisions/README.md)

Use the same position assessment as [P5a](#p5a). Recheck timing conflicts after a material change to candidate generation or task timing.

#### P4a

**[Free Halt accepted](plans/halt_position_value.md) in `aa68412`.** At a free AI-led halt, staying scores 45 when the soldier has a fresh personal sighting, a clear view and nearby hard cover screening all three torso points. Staying wins a tie with a low hard-cover move. A better destination can still justify a trip. Keep player-led Halt, active ATTACK and reactive cover on their existing paths.

This first comparison can trade shoulder protection for participation. It leaves the relative value of different openings and the duration of an existing hold open for further work. Revisit the value if the exposure cost outweighs the opening in play, or if useful positions are repeatedly missed. Keep the [joint design](plans/using_cover.md) for decisions during a hold.

In the [position panel](research/position_value.md#at-the-actual-decision) a fresh personal fix and a clear line from the actual eye to the perceived point distinguished all eight working MIDDLE positions from all eight inner ones. The nominal stance test missed the opening. Seven of eight AUTO soldiers had no current eye line despite recent screened responses. Treat a positive observation as useful evidence. Leave room for a temporary duck and for geometry to change.

Retain the [completed Move control](research/maintenance_decisions.md#a-second-move-with-no-new-protection), exposed start, disappearing opening, low barrier, opposition and formation recovery. Require useful observation or responses from shelter and actual obedience. Fewer trips alone are insufficient.

#### P4b

**Include useful stationary activity if the conflict persists.** In [seven controlled choices](research/maintenance_decisions.md#how-many-decisions-really-had-two-options), Halt took the task slot before initiative every time. Two soldiers missed the opening and five used it from the new position. [Team fights](research/maintenance_decisions.md#ordinary-team-lulls) yielded no verified conflict in eight offers, with three uncertain. Recheck short and long openings, native activity with both features off, and ordinary team lulls. If only the shelter case survives, stop at P4a.

At a free halt, value staying and acting from a permitted posture together. Compare that plan with waiting and relocating over the same interval. Account for time to benefit without assuming when the opening will close. Leaving Arma in control can win without requesting a task. Keep bursts, shifts, hand-back, pursuit, recovery and Contact Cover outside this change.

**Checks for both stages.** Preserve orders, permissions, halt epoch, owner, release rules and urgent preemption. Separate the cost of an actual search or attempt from evaluating a proposal. Reverse enumeration and verify the same non-tied winner. Check owned and mission stops, ATTACK, a replacement Move and an intervening reaction. Observe protection, missed openings, task switches and physical rejoin. [Idle time alone](research/maintenance_decisions.md#what-happened-after-an-idle-check) can hide useful waiting or activity.

Start with `test_halt_cover`, `test_halt_player_squad`, `test_initiative`, `test_ownership_fight` and `test_cover_hold`. Compare `bench_halt_cover`, `bench_lull`, `bench_advance` and `bench_attack`.

### P5

**Which position and posture work together**

#### P5a

**[Use the existing hold while the opportunity lasts](plans/fighting_from_cover.md).** Released in v1.28. A blocked view can open again. During the original synthesis, 10/18 soldiers in the three main reopening cases responded with two torso points screened against 0/18 on the parent. None of those linked shots kept all three points screened. A [single short walk](plans/cover_edge_response.md) can recover a right edge at a free AI-led Halt. The [optional lean](plans/native_lateral_adjustment.md) helps at some settled positions. Natural approaches rarely landed in its narrow band.

Keep [the current position assessment](plans/using_cover.md#from-arrival-to-the-next-opening) shared with [P4a](#p4a). A finer pose would need a new advantage over the ordinary rise on comparable landings and an owner that can [restore it at a safe transition](workpad/cover_participation.md#when-to-end-the-pose). Keep lateral displacement under movement authority. Keep [timed steps](research/cover_participation.md#the-animated-step-after-an-actual-approach) separate. Leave release timing and the accepted [walking peek](plans/peek_ownership.md#short-step-arrival) alone.

#### P5b

**Choose a new position and posture on contact.** Revisit if the [departure comparison](#moving-between-positions) shows a moving soldier repeatedly missing a useful protected opening. Start with the opt-in follower pilot.

A low wall can be excellent cover for a crouched soldier and almost useless for a standing one. The Contact Cover pilot requires protection in the current pose and checks again on arrival. The original pilot often counted a hold that gave little actual protection. The stricter version can miss useful opportunities. Results at raised cover have varied and forward progress can suffer.

Before widening the search, repeat the [collection and burst measurements](research/performance_profile.md#concentration-in-one-frame) in representative towns on the then-current build. Count fresh collections, simultaneous requests, elapsed time to the first response and missed options. The peak in a constructed v1.25 scene needs confirmation under ordinary load.

**Proposed scope.** Start with a short, voluntary move and a posture the soldier can actually adopt. Use the comparison from P4 to weigh changing posture here, continuing and moving with a feasible arrival posture. Account separately for travel exposure and protection after arrival. A theoretical crouch earns no protection if a mission stance or the execution path prevents it. Check who owns the posture, when it can change, how it is restored and whether the soldier can still act from there.

Preserve the pilot's boundaries while measuring. It is restricted to eligible subordinates in moving AI-led formations in COMBAT with fresh contact and Cover Eligible Units set to All units. Keep the opt-in default, independent cooldown and ability to inherit or yield an existing move or hold. Trial travel posture and later peeking as separate changes only where observations support them.

**What would justify shipping.** Compare pilot off, the current pilot and the proposed change at low, raised and full cover, in open ground and around buildings. Repeat with standing, crouched and mission-fixed units. Observe actual body protection, time exposed, engagement opportunity, progress, posture oscillation and successful rejoin. Check incoming fire during the walk, loss of contact and a halt during the hold.

Start with `test_contact_cover`, `test_contact_cover_guards`, `test_contact_cover_hold`, `test_evade_posture`, `bench_prefire` and `bench_advance`. A default change needs a separate decision informed by comparative playtests.

## 4. Supporting work

### Explain and measure each decision

Extend [debug output](../addons/main/lib/debug.sqf) where an actual decision is hard to explain. Level 30 already reports cover comparisons and level 70 records ownership transitions. Connect the two when diagnosing a mismatch. Record the trigger, evidence, rejected alternatives and reasons, winner, runner-up, named contributions, measurements skipped, actual action and release reason. Keep the common path cheap with diagnostics off. Add visualisation only where the trace cannot explain the geometry.

The [test and benchmark registry](../tools/test_harness/bcombat_test.VR/initServer.sqf) is the current inventory. Use controlled cases for ranking and policy invariants, repeated live comparisons for consequences and a human playtest for feel. Include both a case the change should improve and one it must leave alone. For [noisy comparisons](research/benchmark_reliability.md), name the outcome and meaningful difference up front, check same-build variation and alternate launch order where practical. Count independent missions, retain per-mission results, misses, timeouts and incomplete observations. A passing rerun cannot erase a failure.

Track cost where the change runs. For example, measure the number of candidates, route samples and stance checks per reaction, plus elapsed time in busy frames. Compare sheltered bursts, open terrain and dense geometry. A reduction in probes may make little difference to total time if building the situation dominates. Profile before sharing geometry between soldiers or moving decisions to another frame.

### Mission compatibility and reliability

- **Orders and hand-back.** Prioritise a reproduced lost order, stale stop or leaked override. Verify player-led command changes on the player's machine. The group `CommandChanged` event does not identify the affected soldier. Retain independent order checks where necessary.
- **Order integrity.** The [recovery study](research/unstuck_ablation.md) found valid orders lost at zero speed. v1.26 limits legacy recovery to an idle formation leader with an empty command and `LEADER PLANNED`. This still cannot establish authorship. If a stall recurs, trace the actual issuer, waypoint changes, individual plans and [physical progress of each member](research/native_formation.md#temporary-leaders). Require sustained failure of a still-owned move before adding any retry. Keep a clearing obstruction and a later route edit as controls.
- **[Pace during a straight MOVE](#movement-fluidity).** In [five release comparisons](plans/perceived_evidence.md#playtest-and-integration) at FULL, average progress in 75 s fell from 64 to 43 m. Trace the leader, active contact, formation changes and each member’s progress. Separate useful pauses from lost movement. Keep the waypoint turn during and after cover as controls. A speed gain that loses a later order is unacceptable.
- **Subordinate pauses.** The [group follow-up](research/cover_freeze.md#confirmation-on-the-playtested-build) found two-second pauses in 9/27 followers despite an order preceding recognition. Distinguish an issued order from actual travel. Compare the same route solo, leading and following. Record the formation leader, command, progress of each member and [native town circling](plans/perceived_evidence/movement.md#dense-towns-and-a-soldier-walking-in-circles) before proposing recovery.
- **Cover travel under ATTACK.** Intermittent `test_attack_cover` failures predate P2 and recurred during P2. Preserve the assertions. If investigating, capture the first divergence between the controller's decision and [actual movement](research/benchmark_reliability.md#controller-observations). Separate startup, [detour, plan replacement, arrival and departure](research/movement_semantics.md). Use `bench_detour` and `bench_attack`. Keep this separate from group waypoint recovery. On 23 December it failed 4 of 20 repeats on master and 3 of 20 on the merged build, and the full suite failed one or two tests in most runs on both. See the [coordinator's note](workpad/movement_execution.md#the-suite-on-dev2). The [suite study](research/suite_reliability.md), merged in `a238276`, then separated the causes. The other tests failed because they inherited engine state from earlier fights on the same ground. This one fails 9 of 41 fresh missions alone, which is a real shortfall of the cover move: a preempted soldier runs on to the old spot for three seconds, or stands eight seconds before a move that then times out. `claude/late_orders` is commissioned to find the first divergence.
- **[Direct cover hops](plans/direct_hop_smoothness.md).** Merged in `9d7c8d4` after playtesting. Native directional strides reduce turns, and a Move issued during braking survives hand-back. Separately, an accelerating soldier using ordinary `doMove` can overrun a nearby spot after the task reports arrival. Compare `arrived` and `inArea` in `bench_hop/short_approach`.
- **[Keep moving to cover under fire](plans/steady_travel.md#integration-on-master).** Merged in `9dedbdf` on 23 December after a positive first playtest and a fix to how turns are drawn. A hop follows a planned route when the engine would hold the walk. In squad ambushes walks given up fell from about one in five to none in the coordinator's run. Open before a release: route planning puts a hidden civilian into the mission for a few frames, which a **Civilian present** trigger can see. `claude/route_planner_agent` replaces him with a Game Logic agent that every machine sees. It is held while the contributor probes a smaller change, `calculatePath` given an exact class. Still to watch in play: the turns after the fix, towns, and a client on a dedicated server. The [study](research/movement_execution.md) lists what else was tried.
- **Mission integration.** A concrete framework conflict can justify a narrow unit or group opt-out, diagnostic or documented local event. Specify cleanup for units that leave scope and test locality transfer. Respect mission ownership without guessing intent from the presence of another mod.
- **Release confidence.** Use the [testing workflow](../tools/AGENTS.md) and its [manual release matrix](../tools/AGENTS.md#manual-release-matrix). A headless run cannot settle how a player order feels, how the options appear or whether a Zeus handoff is seamless.

## 5. Deferred opportunities

Each row states what would make the question worth reopening. The older proposals and probes remain searchable under the references in the [checkpoint archive](checkpoint_roadmap_2026_12.md). These references are for retrieval only.

| Opportunity | Revisit when | Prior work |
| --- | --- | --- |
| Longer advances and full path estimates | The bounded short-route comparison leaves substantial losses on longer bCombat moves. Separate native navigation, buildings and explicit orders. | A7, A12, U1 |
| Dispatch latency, shared cover geometry and scheduling | Profiles show repeated discovery, queue delay or frame spikes. Keep live permissions, blockers, reservations and scores local to the decision. | A11, B3b, C2, H5 |
| Per-unit state and compilation changes | Measured cost or repeated lifecycle bugs justify a specific migration. Avoid a project-wide conversion during behavioural work. | B7, H4 |
| Optional danger FSM and hearing transport | Demonstrate equivalent evidence for each observer and reliable remote delivery on dedicated servers and Headless Clients. Check native behaviour when an override is absent. | B2, B5, G3 |
| Global formation tuning | Keep [individual positioning](#formation-and-orders) in scope now. Revisit engine-wide changes only for an isolated native limitation with demonstrated benefit and a distribution decision. | A9 |
| Suppression resistance and native suppression | Evidence shows a specific mismatch with mission skills or native behaviour. Courage already contributes to disposition. Keep the existing recovery decision settled. | D2, D5, D7 |
| Continuous friendly line checks and sidesteps | Compare positioning and dispatch checks with the opt-in watcher on crossing scenes. Include false blocks, stuck states and release. | E2 |
| Additional voluntary actions, coordination and ammo awareness | Contact or maintenance observations expose a concrete missed opportunity that can be resolved from one soldier's perceived situation. Preserve player control. | E3, E4, F3, W2, W3, W5 |
| Remembered danger, armour, buildings and range cues | Reproduce a specific failure of the existing evidence or geometry. Avoid blanket indoor rules and unearned knowledge. | W1, W4, W6, W7 |
| Presets and new public controls | Playtests show a stable choice between styles that missions actually need. Recheck dependencies before retiring a setting. | G2, H3 |

## 6. Decisions reserved for the maintainer

Bring these back with the indicated evidence when a choice is due.

- Should bCombat decline non-smoke throws against unseen contacts even if that removes the current default behaviour? [P2 reproduced a hidden-position dependency](plans/perceived_evidence.md#adversarial-review-and-bounded-exceptions) at admission with a fixed perceived point. Keep that decision separate from contact ranking. Report legitimate cases lost if disabled and retain all physical and friendly safety checks.
- Should Contact Cover ever default on for AI-led formations? Bring the [P5b comparisons](#p5b), including progress lost and actual protection in towns.
- Should distribution include optional PBOs for the danger FSM or global formation settings? Bring demonstrated compatibility benefits, installation costs and the behavioural effect on otherwise untouched AI.
- Should the continuous line-of-fire watcher remain experimental or be retired? Bring crossing-scene results and the cost of intervention alongside playtest observations.

Detailed decisions and results belong in the [implementation record for each change](AGENTS.md). After release, shorten the relevant item to its outcome, limits and a link. Keep the next decision easy to find.
