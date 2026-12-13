# bCombat decision roadmap

**Active roadmap · 13 December 2026 · Baseline v1.25 (`527e4d9`)**

**Next work — P1.** Explain why a soldier sometimes throws smoke after choosing a cover move. Compare that response with moving now and carrying on. Start with a trace of both existing smoke paths and a controlled test that varies shelter while keeping distance constant.

The maintainer playtested the integrated cover and alertness changes positively. Preserve that feel as decisions expand. Focus on moments when a soldier has several reasonable options at once. A soldier who stays behind a wall, continues to engage and rejoins when ordered can be doing everything right.

| Order | Decision | State |
| --- | --- | --- |
| [P1](#p1) | Smoke, move now or carry on | Next |
| [P2](#p2) | What evidence still justifies action after contact changes | Proposed |
| [P3](#p3) | Which contact offers a useful response | Proposed |
| [P4](#p4) | What to do during a halt or lull | Proposed |
| [P5](#p5) | Which position and posture work together | Proposed |

Use the [project charter](../AGENTS.md#1-charter-what-bcombat-is-and-is-not) and [planning workflow](AGENTS.md). Read the decision model, then the relevant item and its code. The [checkpoint archive](checkpoint_roadmap_2026_12.md) is available for specific prior experiments. This document is sufficient to start planning without reading it.

## 1. Decision model

**One soldier, one perceived situation, one utility function across the eligible alternatives.** This is the target architecture. Section 2 describes how far the released build gets. Each step below should remove a concrete instance where call order, a random roll or a later override decides something the soldier could have weighed coherently.

### What belongs in one comparison

A decision is an opportunity to change what the soldier is doing. Compare the outcomes that can replace one another now, including leaving the engine or the current task alone. A new event can interrupt a slow decision. A quiet maintenance tick should never delay an immediate reaction.

Consider a soldier sheltering behind a low wall. Staying and engaging can be one plan. Shifting to a second position may buy a better view at the cost of temporarily losing protection. A third plan may be to keep following an existing order. Treating each verb as a separate rival would force a choice between activities that can coexist. Conversely, letting two systems each choose a move leaves the result to whichever command runs last.

Keep triggers cheap. A trigger supplies new evidence and identifies which alternatives might have changed. It need not run every sensor or consider every action on every bullet. If two paths can choose between the same feasible plans in the same situation, they should agree on the ranking. A different outcome needs a named difference in evidence, urgency, permissions or commitment.

### From evidence to action

1. **Read the situation once.** Capture the triggering event and time, current action and claims, orders and formation constraints, perceived threats with source, age and uncertainty, current protection, posture and movement. Read suppression, effective alertness and the soldier's persistent disposition. Gather extra facts only when a candidate needs them. Keep observations separate from proposals.
2. **Establish permission.** Locality, player or mission ownership, explicit orders, feature locks, permitted knowledge, safety, physical feasibility and resource conflicts can rule an action out. A player order cannot be outscored. A bearing sufficient to judge cover does not identify a target. Existing order and formation rules determine how much freedom remains.
3. **Offer feasible plans.** Include the current action when valid. A proposal describes what the existing executor can actually deliver. State any required posture, destination, commitment or follow-up. During comparison, leave commands, claims, reservations, action cooldowns and failure counters untouched. A bounded search may record its own cost.
4. **Score once.** Compare expected protection, exposure during the action, ability to engage, progress toward the existing objective and the cost of delay or switching over a comparable interval. Use named contributions in common units. Suppression, alertness and disposition can change the relative value of those outcomes. Record the same total that selected the winner.
5. **Commit through the existing owner.** Revalidate changing conditions before issuing commands. If the winner became invalid, take a still-valid fallback from the same decision or yield. A changed order invalidates the old choice. Dispatch must not substitute an unrelated preference. Only the admitted action acquires the resources it needs.
6. **Observe and release.** Distinguish selected, admitted, started, achieved, interrupted and released. Arrival alone cannot prove protection. Yield to a new order. Reserve movement recovery for a failure of a move that bCombat still owns. Ownership may survive a task, so check what the soldier is still holding before handing control back.

### How to extend the score

Use the cover comparison as the starting scale. Keep specialised geometry, perception and execution code in the modules that understand them. A common maximum over unrelated totals does very little. For example, a small burst-versus-shift score from initiative cannot meaningfully compete with dozens of cover points until both describe the same trade-off.

For each new rival, write down two situations in which the preferred choice should reverse, changing one input where possible. Also name a case where the outcome must stay the same. Use those cases to calibrate the terms before tuning against noisy live fights. Avoid paying twice for the same benefit through a gate, a score and a dispatch rule.

Keep explicit, stable tie rules and a reason to finish a good action. Commitment can fade or end when material evidence changes. A fresh order, a lost permission or an invalid destination cannot be held off by a commitment bonus. Use the existing per-soldier disposition for persistent variation. Review randomness that chooses actions separately from variation in execution timing.

**A useful boundary test.** With a known threat, permission to engage and an otherwise eligible loose pass, suppression 25 can allow a low cover position up to 15 engagement points. At 26, [reactive intent](../addons/main/lib/cover.sqf) changes and the bonus disappears. This also affects the current smoke override. Test both sides before changing either rule. If the jump produces poor choices, compare a declining weight in a separate change. Keep permissions absolute.

### Bound the cost

Reuse cheap measurements, shortlist before expensive queries and prefer a conservative estimate to delaying an urgent reaction. Keep “unmeasured” distinct from “measured and exposed”. A winning upper bound must account for every eligible rival and the tie rule. A shortcut proved for destinations alone might miss a new action. Test the shortcut alongside a small exhaustive comparison on controlled inputs.

Reuse a recent decision only while the relevant evidence, order, pose and protection still support it. A cache hit should avoid work without hiding a changed situation. Preserve the fallback when a probe budget runs out. Measure both operation counts and elapsed cost before widening a search or sharing results across soldiers.

## 2. What v1.25 already does

The following is a map of the released implementation. Check the current checkout before scoping work. Function names in this document omit the common `bcombat_fnc_` prefix.

| Area | Existing behaviour and boundary |
| --- | --- |
| [Utility](../addons/main/lib/utility.sqf) and [cover](../addons/main/lib/cover.sqf) | `cover_situation`, `cover_held`, `cover_choose` and `cover_evaluate` compare Stay, Continue, Press and individual destinations. Stay uses protection here, Continue considers an existing protected destination and Press represents carrying on. Movement drive falls as pressure rises. Press includes boldness, alertness and recent commitment. |
| [Reactive decisions](../addons/main/lib/suppression.sqf) and [events](../addons/main/lib/event_handlers.sqf) | Incoming fire, hits and explicit requests have different permissions. Compatible protected reactions can be reused for up to a second after a protection check. A hit can reopen an ordinary search. Smoke and scripted return fire still sit outside the shared comparison. |
| [Perception](../addons/main/lib/geometry.sqf), [hearing](../addons/main/lib/hearing.sqf) and [danger](../addons/main/lib/fsm.sqf) | Alertness and suppression are separate. Heard gunfire contributes the strongest gain in a one-second window. A recent, precise enemy fix within 150 m can keep effective alertness at 20 while underlying recovery continues. Ordinary friendly and own reports supply no enemy bearing. |
| [Movement](../addons/main/lib/movement.sqf) and [tasks](../addons/main/lib/task.sqf) | Search estimates shelter along a straight segment. Travel logic observes actual progress and engine plan changes. It allows detours and can reconsider a lost reactive move once. A route estimate cannot establish reachability. |
| [Halt](../addons/main/lib/halt.sqf), [contact](../addons/main/lib/contact.sqf) and [initiative](../addons/main/lib/initiative.sqf) | Halt uses shared destination scoring. Contact uses the shared comparison with extra eligibility and switching costs. Initiative looks for an engagement from here before comparing a burst and a shift, with a possible later hand-back. [Maintenance](../addons/main/lib/maintenance.sqf) orders these attempts. |
| [Owner](../addons/main/lib/owner.sqf) and [unit lifecycle](../addons/main/lib/unit.sqf) | Task priority controls preemption. A cover hold, hearing scout or continuing burst can still occupy a resource after the initiating task. Check `owner_may_act` and the [command inventory](command_ownership.md). A free task slot alone is insufficient. |

**Defaults to preserve.** Halt cover is enabled for AI-led squads and opt-in for player-led squads. Contact Cover and the continuous line-of-fire safety experiment remain opt-in. Direct Cover Hops default on for the [branch playtest](plans/direct_hop_smoothness.md). The [settings source](../addons/main/config.sqf) and [settings test](../tools/test_harness/bcombat_test.VR/tests/test_settings_init.sqf) describe the interface. Preserve existing alertness gains and suppression recovery while comparing new decisions.

**Known limits.** Attack travel can time out even when a replacement is detected promptly. The north-wall fire-bearing case has intermittently ended exposed. The [v1.25 implementation record](cover_decision_implementation_plan.md) distinguishes those failures from confirmed engine takeovers. Retain the checks and report repeated failures. The positive playtest does not establish that every experimental option or multiplayer configuration was exercised.

## 3. Work programme

The order follows the decisions we can isolate and observe. It is a recommendation for the next planning passes. A reproduced mission or ownership regression takes priority. Keep implementation details, comparisons and handoffs in a linked plan for the work being undertaken.

### P1

**Smoke, move now or carry on**

A soldier can select a good cover move and then abandon it during dispatch. In `cover_dispatch`, a run longer than 14 m with no selected engagement stance can trigger `react_smoke`. In `bullet_react`, an empty cover result can also trigger it. Smoke has separate skill and suppression rolls. Neither path uses the exposed metres already estimated for measured routes. No follow-on move is committed.

**First investigation.** Trace both callers and distinguish an actual lack of cover from throttling, an ownership refusal, an invalidated command and a deliberate choice to press on. Check what the soldier could perceive when the current [smoke eligibility code](../addons/main/lib/grenades.sqf) reads live enemy state. Use the relevant evidence rules from P2 here. Record how often the winner differs from the action that starts.

**Proposed scope.** Bring the existing smoke response into the same comparison as the eligible cover plans. Account for current exposure, measured exposure on the way, delay, visibility lost and commitment. Replace preference rolls with stable inputs. Preserve independent settings, group and individual cooldowns, safety checks and the response when cover is disabled. Preserve the existing distinction between incoming fire, hits and explicit requests. A missing measurement must not look like a perfectly sheltered route.

Do not give smoke credit for a future move the executor never performs. Leave a committed follow-on move, new smoke uses and changes to the throw animation for a separate decision after measuring the first change.

**What would justify shipping.** Hold travel distance constant and vary shelter. Compare the selected plan, actual action, time to protection, independently measured exposure and progress. A sheltered run should suffer fewer unnecessary diversions. An exposed soldier must retain a useful response even when no destination exists. Include unavailable smoke, an existing protected position, a spent probe budget and a new order before dispatch. Simply reducing smoke use tells us little.

Start with `test_cover_decide`, `test_tasks`, `test_throwables` and `test_night`. Add a paired decision benchmark. `bench_route_exposure` measures the route trade-off, `bench_throw` exercises execution directly and `bench_lull` counts uses. None on its own tests the whole choice.

### P2

**What the soldier still knows**

A soldier who loses sight of the player should remember enough to behave cautiously. Following the player's unseen movements would feel unfair. Distinguish the last place the soldier had reason to suspect from the location we as developers can see.

**Current gap.** `get_target_knowledge` combines personal and group knowledge and uses the more recent sighting or danger time. `get_threat_anchor` can admit an unknown age. `perceived_contact` and `precise_fix` apply stricter conditions. The incoming-fire caller and ordinary gunshot relay skip silenced shots, yet `reveal` itself can still apply a reduced knowledge boost for an unseen or silenced source. A scout's claim expires without a recall command. The effect on actual pursuit needs measurement.

**Proposed scope.** Trace one contact from sight or sound through knowledge changes, alertness, pursuit and loss. Separate observation, group report, danger cue and scripted boost as far as the engine can substantiate. Carry source, time, uncertainty and remembered position through the decision. Explicitly handle unknown evidence. Audit `fire_bearing_record` as well. Its noisy range estimate currently depends on distance to the shooter. Establish which observations can justify that estimate. Check for hidden dependencies by moving an unseen target after the cue while holding the soldier's evidence fixed.

Define what evidence suffices for caution, voluntary movement and continued pursuit. Reuse the narrow checks from P1. Keep the limits of incoming-fire bearings. Respect `ignoreTarget` mid-action. Track whether bCombat, an order or the engine initiated each movement before proposing cancellation. A lost claim is insufficient reason to issue a return command to a soldier now under someone else's control.

**What would justify shipping.** In a corner scene, break sight, change direction and reappear elsewhere. Compare with and without Enhanced Threat Reveal. Include a group-only report, anonymous sound, an old fix, a newly ignored target and a player order during a search. Observe the last justified destination, repeated commands, time to abandon stale pursuit, reacquisition and formation recovery. Reject a change that hides tracking by making soldiers permanently unresponsive.

Start with `test_perception`, `test_alertness`, `test_ai_locks`, `test_waypointless_movement` and `test_mp_hearing`. Measure the frequency of chase and hand-back in `bench_lull`. Leave the hearing transport, morale curves and general pathfinding alone.

### P3

**Which contact offers a useful response**

A soldier can experience several events in one danger queue. All relevant events can affect morale. Only the highest-priority event currently reaches the action checks in `danger_handle_queue`. A blocked first contact or a non-actionable event can leave a good second option unexamined. The [close-range scan](../addons/main/lib/cqb.sqf) already considers multiple candidates but can turn attention to several during the scan. Hits, near misses and initiative have their own response gates.

**Proposed scope.** Use P2's evidence rules. Preserve event effects while deriving a small set of viable responses. Start with the danger queue. Compare the current assignment, a second eligible contact and continuing native behaviour. Keep explicit player assignments authoritative. A failed check on one candidate should not consume the whole decision when another can still qualify. Commit attention once.

Trace the other entry points before consolidating them. The general-skill and suppression rolls in `react_return_fire` affect one scripted path. Determine which preferences they express, how they interact with the existing disposition and when a native response is already under way. Preserve genuine urgency differences. Do not loosen hold-fire, mission locks, line checks or perceived-knowledge requirements to get more activity.

**What would justify shipping.** Exercise a blocked first contact with a visible second one, an explicit assignment, a casualty in the same batch, an ignored contact, and a change of order during selection. Keep morale effects intact. Measure useful response delay, lost opportunities, unnecessary switches, interruptions and command churn. Include a case where no scripted response is the correct choice.

Start with `test_danger_queue`, `test_hold_fire`, `test_lof_safety`, `test_initiative_guards` and `bench_contact`. Add a controlled multi-contact scene. Retain the existing danger FSM during this work so changes to event delivery cannot obscure the result.

### P4

**What to do during a halt or lull**

Maintenance tries several activities in sequence. A successful early request can close the decision for everything that follows. There is no reason to combine actions that never compete. In particular, a halted squad and a moving formation normally admit different cover triggers.

**First investigation.** Count simultaneous eligibility and decisions changed by call order. Observe a stationary soldier who could take nearby halt cover or act from the current position. Inspect an owned cover stop, an engine attack that is stationary and a mission stop separately. Similar poses can have different owners. Check whether a rejected proposal changes a timer or counter that affects the next opportunity.

One [reproduced case](plans/direct_hop_smoothness.md#a-second-move-after-an-order) starts after the soldier finishes a Move past a wall. The wall still screens him. Halt Cover can send him back towards it because it is too far away to count as close cover. This occurs with ordinary travel and direct hops.

**Proposed scope.** Start with that measured overlap. Reuse the common comparison and the eligibility and evidence work from P2 and P3. Offer remaining active here, continuing the existing plan and moving to a better position. Price the actual advantage of the new position over the current one, including lost time and distance from the formation slot. Preserve halt admission, the group halt epoch, the threat-driven hold and its release rules. Keep deliberate waiting available when nothing improves the situation.

Extend the comparison to initiative options only once their outcomes can be scored in the same units. Reuse existing execution and preemption. Keep urgent reactions on their own timing. Do not introduce a group planner or a general scheduler as part of this work.

**What would justify shipping.** Verify that changing proposal enumeration cannot change a non-tied winner. Check the leader moving off, player Stop and Move orders, a stalled engine attack, a formation member already sheltered and a new incoming event mid-decision. Compare idle time with knowledge, exposure, task switches, repeated short moves, distance from formation and time to rejoin. Preserve useful stationary activity.

Start with `test_halt_cover`, `test_halt_player_squad`, `test_initiative`, `test_ownership_fight` and `test_cover_hold`. Compare `bench_halt_cover`, `bench_lull`, `bench_advance` and `bench_attack`.

### P5

**Which position and posture work together**

A low wall can be excellent cover for a crouched soldier and almost useless for a standing one. The Contact Cover pilot requires protection in the current pose and checks again on arrival. The original pilot often counted a hold that gave little actual protection. The stricter version can miss useful opportunities. Results at raised cover have varied and forward progress can suffer.

**Proposed scope.** Start with a short, voluntary move and a posture the soldier can actually adopt. Use the comparison from P4 to weigh changing posture here, continuing and moving with a feasible arrival posture. Account separately for travel exposure and protection after arrival. A theoretical crouch earns no protection if a mission stance or the execution path prevents it. Check who owns the posture, when it can change, how it is restored and whether the soldier can still act from there.

Preserve the pilot's boundaries while measuring. It is restricted to eligible subordinates in moving AI-led formations in COMBAT with fresh contact and Cover Eligible Units set to All units. Keep the opt-in default, independent cooldown and ability to inherit or yield an existing move or hold. Trial travel posture and later peeking as separate changes only where observations support them.

**What would justify shipping.** Compare pilot off, the current pilot and the proposed change at low, raised and full cover, in open ground and around buildings. Repeat with standing, crouched and mission-fixed units. Observe actual body protection, time exposed, engagement opportunity, progress, posture oscillation and successful rejoin. Check incoming fire during the walk, loss of contact and a halt during the hold.

Start with `test_contact_cover`, `test_contact_cover_guards`, `test_contact_cover_hold`, `test_evade_posture`, `bench_prefire` and `bench_advance`. A default change needs a separate decision informed by comparative playtests.

## 4. Supporting work

### Explain and measure each decision

Extend [debug output](../addons/main/lib/debug.sqf) where an actual decision is hard to explain. Level 30 already reports cover comparisons and level 70 records ownership transitions. Connect the two when diagnosing a mismatch. Record the trigger, evidence, rejected alternatives and reasons, winner, runner-up, named contributions, measurements skipped, actual action and release reason. Keep the common path cheap with diagnostics off. Add visualisation only where the trace cannot explain the geometry.

The [test and benchmark registry](../tools/test_harness/bcombat_test.VR/initServer.sqf) is the current inventory. Use controlled cases for ranking and policy invariants, repeated live comparisons for consequences and a human playtest for feel. Include both a case the change should improve and one it must leave alone. Report a same-build comparison for noisy scenes. Count failures and timeouts alongside successes. Do not hide a failure behind a successful rerun.

Track cost where the change runs. For example, measure the number of candidates, route samples and stance checks per reaction, plus elapsed time in busy frames. Compare sheltered bursts, open terrain and dense geometry. A reduction in probes may make little difference to total time if building the situation dominates. Profile before sharing geometry between soldiers or moving decisions to another frame.

### Mission compatibility and reliability

- **Orders and hand-back.** Prioritise a reproduced lost order, stale stop or leaked override. Verify player-led command changes on the player's machine. The group `CommandChanged` event does not identify the affected soldier. Retain independent order checks where necessary.
- **Movement.** Separate delayed start, legitimate detour, engine takeover, short arrival and timeout. Reproduce a problem with `test_attack_cover`, `test_fire_bearing`, `bench_detour` or `bench_attack` before changing retry timing. For legacy unstuck behaviour, establish sustained lack of progress and ownership before considering a replacement command. An instant of zero velocity is weak evidence.
- **[Direct cover hops](plans/direct_hop_smoothness.md).** Awaiting playtest. Native directional strides reduce turns, and a Move issued during braking survives hand-back. Direct Cover Hops default on in the branch build. Merging accepts the default. Separately, an accelerating soldier using ordinary `doMove` can overrun a nearby spot after the task reports arrival. Compare `arrived` and `inArea` in `bench_hop/short_approach`.
- **Mission integration.** A concrete framework conflict can justify a narrow unit or group opt-out, diagnostic or documented local event. Specify cleanup for units that leave scope and test locality transfer. Respect mission ownership without guessing intent from the presence of another mod.
- **Release confidence.** Use the [testing workflow](../tools/AGENTS.md) and its [manual release matrix](../tools/AGENTS.md#manual-release-matrix). A headless run cannot settle how a player order feels, how the options appear or whether a Zeus handoff is seamless.

## 5. Deferred opportunities

Each row states what would make the question worth reopening. The older proposals and probes remain searchable under the references in the [checkpoint archive](checkpoint_roadmap_2026_12.md). These references are for retrieval only.

| Opportunity | Revisit when | Prior work |
| --- | --- | --- |
| Longer advances, actual path exposure and reachability | P2 attributes avoidable exposure to bCombat-initiated moves, or straight-line errors explain enough missed arrivals to justify more queries. Separate native movement and explicit orders. | A7, A12, U1 |
| Dispatch latency, shared cover geometry and scheduling | Profiles show repeated discovery, queue delay or frame spikes. Keep live permissions, blockers, reservations and scores local to the decision. | A11, B3b, C2, H5 |
| Per-unit state and compilation changes | Measured cost or repeated lifecycle bugs justify a specific migration. Avoid a project-wide conversion during behavioural work. | B7, H4 |
| Optional danger FSM and hearing transport | Demonstrate equivalent evidence for each observer and reliable remote delivery on dedicated servers and Headless Clients. Check native behaviour when an override is absent. | B2, B5, G3 |
| Formation tuning | Observation isolates a native limitation and an opt-in trial improves the experience without lost orders or animation regressions. Global config changes need a distribution decision. | A9 |
| Suppression resistance and native suppression | Evidence shows a specific mismatch with mission skills or native behaviour. Courage already contributes to disposition. Keep the existing recovery decision settled. | D2, D5, D7 |
| Continuous friendly line checks and sidesteps | Compare positioning and dispatch checks with the opt-in watcher on crossing scenes. Include false blocks, stuck states and release. | E2 |
| Additional voluntary actions, coordination and ammo awareness | P3 or P4 exposes a concrete missed opportunity that can be resolved from one soldier's perceived situation. Preserve player control. | E3, E4, F3, W2, W3, W5 |
| Remembered danger, armour, buildings and range cues | Reproduce a specific failure of the existing evidence or geometry. Avoid blanket indoor rules and unearned knowledge. | W1, W4, W6, W7 |
| Presets and new public controls | Playtests show a stable choice between styles that missions actually need. Recheck dependencies before retiring a setting. | G2, H3 |

## 6. Decisions reserved for the maintainer

No open question blocks P1. Bring these back with the indicated evidence when a choice is due.

- Should Contact Cover ever default on for AI-led formations? Bring the P5 comparisons, including progress lost and actual protection in towns.
- Should distribution include optional PBOs for the danger FSM or global formation settings? Bring demonstrated compatibility benefits, installation costs and the behavioural effect on otherwise untouched AI.
- Should the continuous line-of-fire watcher remain experimental or be retired? Bring crossing-scene results and the cost of intervention alongside playtest observations.

Detailed decisions and results belong in the [implementation record for each change](AGENTS.md). After release, shorten the relevant item to its outcome, limits and a link. Keep the next decision easy to find.
