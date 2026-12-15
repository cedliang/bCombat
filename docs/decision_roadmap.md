# bCombat decision roadmap

**Active roadmap · 15 December 2026 · [v1.26](../changelog.txt) · P2 merged in `be6872d`**

**Next, protect late orders at [cover launch](#cover-launch).** Then run the [P3 contact experiment](#p3). A separate investigation can measure [reachable cover](#reachable-cover) on the released build in parallel. Integrate any resulting decision changes in sequence before revisiting [Halt Cover](#p4).

The maintainer playtested and approved both the combined smoke and Direct Cover Hops work and the later perception and movement changes. Preserve the soldier's ability to act promptly, remain protected when that is useful and follow a changed mission route. A pause alone is a poor measure of failure.

| Order | Decision | State |
| --- | --- | --- |
| [P1](#p1) | Smoke, move now or carry on | Released in v1.26 |
| [P2](#p2) | What evidence still justifies action after contact changes | Released in v1.26 |
| [Cover launch](#cover-launch) | Does the soldier still have permission to start moving? | Next · candidate held for waypoint and travel checks |
| [P3](#p3) | Which contact offers a useful response | Planned · test real overlaps first |
| [Reachable cover](#reachable-cover) | Which route can deliver the promised protection? | Proposed · repeat on v1.26 |
| [P4](#p4) | What to do during a halt or lull | Recheck after contact and cover work |
| [P5](#p5) | Which position and posture work together | Proposed |

Use the [project charter](../AGENTS.md#1-charter-what-bcombat-is-and-is-not) and [planning workflow](AGENTS.md). Read the decision model, then the relevant item and its code. The [checkpoint archive](checkpoint_roadmap_2026_12.md) is available for specific prior experiments. This document is sufficient to start planning without reading it.

## 1. Decision model

**One soldier, one perceived situation, one utility function across the eligible alternatives.** This is the target architecture. Section 2 describes the current implementation. Each step below should remove a concrete instance where call order, a random roll or a later override decides something the soldier could have weighed coherently.

### What belongs in one comparison

A decision is an opportunity to change what the soldier is doing. Compare the outcomes that can replace one another now, including leaving the engine or the current task alone. A new event can interrupt a slow decision. A quiet maintenance tick should never delay an immediate reaction.

Consider a soldier sheltering behind a low wall. Staying and engaging can be one plan. Shifting to a second position may buy a better view at the cost of temporarily losing protection. A third plan may be to keep following an existing order. Treating each verb as a separate rival would force a choice between activities that can coexist. Conversely, letting two systems each choose a move leaves the result to whichever command runs last.

Keep triggers cheap. A trigger supplies new evidence and identifies which alternatives might have changed. It need not run every sensor or consider every action on every bullet. If two paths can choose between the same feasible plans in the same situation, they should agree on the ranking. A different outcome needs a named difference in evidence, urgency, permissions or commitment.

**Match evidence to the decision.** An [engine estimate](research/engine_knowledge.md) can drift after sight loss while reporting tiny error. Preserve the original source and time. Separate personal sight, shared information, imminent danger and unknowns. An [event](research/event_delivery.md#decision-table) can prompt a local read but can be late, absent or delivered on another machine. Recheck authority where the command runs. An administrative casualty notification alone cannot tell a soldier who caused it.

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
| [Halt](../addons/main/lib/halt.sqf), [contact](../addons/main/lib/contact.sqf) and [initiative](../addons/main/lib/initiative.sqf) | Halt uses shared destination scoring. Contact uses the shared comparison with extra eligibility and switching costs. Initiative looks for an engagement from here before comparing a burst and a shift, with a possible later hand-back. [Maintenance](../addons/main/lib/maintenance.sqf) orders these attempts. |
| [Owner](../addons/main/lib/owner.sqf) and [unit lifecycle](../addons/main/lib/unit.sqf) | Task priority controls preemption. A cover hold, hearing scout or continuing burst can still occupy a resource after the initiating task. Check `owner_may_act` and the [command inventory](command_ownership.md). A free task slot alone is insufficient. |

**Defaults to preserve.** Halt Cover is enabled for AI-led squads. The player-led setting defaults off. Contact Cover and the continuous line-of-fire safety experiment remain opt-in. [Direct Cover Hops](plans/direct_hop_smoothness.md) and Confirm Visible Contacts default on. The [settings source](../addons/main/config.sqf) and [settings test](../tools/test_harness/bcombat_test.VR/tests/test_settings_init.sqf) describe the interface. Preserve existing alertness gains and suppression recovery while comparing new decisions.

**Known limits.** Attack travel can time out even when a replacement is detected promptly. The north-wall fire-bearing case has intermittently ended exposed. The [v1.25 implementation record](cover_decision_implementation_plan.md) distinguishes those failures from confirmed engine takeovers. Retain the checks and report repeated failures. The positive playtest does not establish that every experimental option or multiplayer configuration was exercised.

## 3. Work programme

The order follows the decisions we can isolate and observe. It is a recommendation for the next planning passes. A reproduced mission or ownership regression takes priority. Keep implementation details, comparisons and handoffs in a linked plan for the work being undertaken.

### P1

**Smoke, move now or carry on**

Merged in `ae8da5f` after a positive combined playtest. Defensive smoke requires a recent personal sighting and competes with staying, continuing and moving to cover. A deferred search cannot trigger a throw. A new order can interrupt startup. In 40/40 smoke-enabled wall trials the combined build followed the cover choice and finished protected. A reduction in damage remains unproven. See the [implementation and results](plans/smoke_and_cover.md#combined-build-with-direct-cover-hops) and [playtest record](plans/smoke_and_cover.md#playtest-and-merge).

### P2

**What the soldier still knows** · [Implementation and playtest](plans/perceived_evidence.md)

The maintainer approved the playtested branch at `7ac4152`. A soldier may pursue a lost assignment once per corroborated personal sighting, to the sampled point. A sound retains its own location. Only a precise, still-visible sight can earn scripted confirmation. The proximity scan is gone.

An active MOVE reserves the leader against voluntary searches. Followers can refresh formation during a long advance and a leader leaving cover can rejoin the shared route. Preserve later waypoint edits. [Reissuing a point](plans/perceived_evidence.md#what-accounts-for-the-slower-advance) can restore travel while silently taking control from the mission.

The [first-contact confirmation](research/cover_freeze.md#confirmation-on-the-playtested-build) found 0/27 exposed halts on this build and 27/27 when either former knowledge boost was restored separately. Keep visual confirmation and the existing morale tuning. Already recognised enemies, subordinate pauses and exposed landings remain distinct cases.

### Cover launch

**Protect orders issued after validation and before the first movement command.** In the [captured scheduling gap](plans/perceived_evidence/movement.md#a-real-order-can-also-arrive-too-late-for-the-first-check), ordinary travel overwrote 10/10 Moves and 2/2 Stops. Hops physically reached the old area in 19/19 and 6/6 cases respectively. These are conditional reproductions. They say little about frequency.

The [movement authority study](research/movement_authority.md) found that `23b407c` blocked 40/40 selected late starts but missed the next turn in 6/6 cases per owner when a waypoint edit preceded replanning. The [held revision](plans/cover_launch_integrity.md#waypoint-revision) keeps the final check through native travel and hops. It declines a pending detour if the same plan gains or loses its MOVE waypoint match, or a still-matching point now calls for a different return. It kept the second turn in controlled comparisons at the cost of real shelter. The [separate cooldown correction](plans/cover_launch_integrity.md#cooldown-correction) restored protection after refusal but also exposed missed later turns on isolated leaders and repeated interruptions under recurring conflicts. Keep it held for coordinator review.

Retain normal launch, locks, cancellation and HC transfer as controls. A refusal should release only this task's claims and leave the new order intact. Before playtest, investigate [uninterrupted cover travel during ATTACK](research/movement_authority.md#travel-without-a-replacement-order) separately. The study could not explain the earlier arrival loss. Preserve the late-order checks throughout.

Keep the [pending follower problem](plans/perceived_evidence/movement.md#a-separate-loss-between-acceptance-and-travel) separate. A leader's departure can change a follower's plan and veto a valid launch. Retain the veto. Test a bounded wait independently only if ordinary play warrants the delay. This also differs from [a Move hidden under ATTACK during release](plans/perceived_evidence/release.md#attack-can-hide-a-later-order). Neither a blanket wait nor replaying a saved point is safe there.

### P3

**Which contact offers a useful response** · [Plan and first experiment](plans/contact_responses.md)

Pin the current master after the launch fix. The [danger queue](../addons/main/lib/fsm.sqf) selects one event before checking whether a response is possible. P2's two close contacts are tested in separate calls. Put them in one batch, reverse the order, then establish whether real batches contain useful alternatives that the soldier misses. Separate a missing cue from a rejected choice and a choice the executor cannot carry out.

Apply event effects once. Evaluating a contact must never grant knowledge or redirect attention. Compare eligible responses with continuing the present activity, respect explicit assignments and commit attention at most once. Keep the danger FSM, hearing relay, urgent timing and existing task ownership. Defer other entry points until the first comparison is justified. If opportunities rarely coexist, use the evidence to narrow or close this step.

### Reachable cover

**Value shelter the soldier can reach and keep.** Against a recognised opponent, the [wall comparison](research/cover_freeze.md#does-the-short-turn-still-work-on-the-new-layouts) improved sustained screening by ten seconds from 12/72 to 48/72 with extra points and checked short routes, then to 65/72 without the obstructed approach bonus. Extra corner checks alone cost a median 4 ms per soldier in that fixture. A [short landing](research/cover_freeze.md#allowing-for-where-the-soldier-stops) can leave a nominal arrival exposed.

First reproduce the choice on the released build with a separately pinned fixture. Vary wall shape, direction, landing depth, congestion and blocked turns. Include ordinary fights, an already protected soldier, a long native detour and hops disabled. Count sustained screening, final protection, collisions, lost orders, time to first response and simultaneous search cost in towns. Keep direct hops within 12 m. Treat buildings separately.

If warranted, inspect `cover_eval_outdoor` before it discards alternatives from the same object. Test a bounded shortlist and score feasible approaches **inside the existing utility comparison** against staying, continuing, pressing on and eligible smoke. Separate approach exposure from protection at rest. Audit the eight-point approach bonus, pruning bounds, fallback with no budget and actual clearance at dispatch. Avoid a second selector in the executor. Defer recovery commands and behaviour overrides.

### P4

**What to do during a halt or lull** · [Completed investigation](research/maintenance_decisions.md) · [Replay instructions](research/probes/maintenance_decisions/README.md)

**Recheck after P3 and the reachable-cover decision.** The investigation used P2 candidate `c4c1926`. Changes to attention or task timing can remove a choice before maintenance runs. Preserve the original replay pins. On the accepted build, [repeat the decisive cases](research/maintenance_decisions.md#recheck-before-design-or-adoption) with a separately pinned fixture. Record both stages in one implementation plan when design starts.

#### P4a

**Compare staying sheltered with moving.** In the [completed Move case](research/maintenance_decisions.md#a-second-move-with-no-new-protection), all eight soldiers ordered 6.35 m behind a wall moved again with Halt Cover enabled, despite continuous screening. None moved again with it disabled. At 8 m the search found no destination. Conversely, [exposed members](research/maintenance_decisions.md#where-leaving-the-slot-helped) gained the full 14 measured seconds of protection by relocating.

Check the opt-in player path separately. The only scheduled call to `halt_try` sits inside the [AI-led maintenance guard](../addons/main/lib/maintenance.sqf). Verify actual dispatch with a human leader before claiming coverage from direct helper tests.

Start with ordinary [Halt Cover](../addons/main/lib/halt.sqf). Give the current position credit for effective shelter against the perceived threat, including screening beyond the close-cover probe. Compare the additional benefit of each eligible destination with travel time, exposure and displacement from the slot. Leave the shared arrival and proximity checks unchanged. Repeat both wall depths, the exposed control and both leader departures. Preserve useful moves and measure actual member progress after release.

#### P4b

**Include useful stationary activity if the conflict persists.** In [seven controlled choices](research/maintenance_decisions.md#how-many-decisions-really-had-two-options), Halt took the task slot before initiative every time. Two soldiers missed the opening and five used it from the new position. [Team fights](research/maintenance_decisions.md#ordinary-team-lulls) yielded no verified conflict in eight offers, with three uncertain. Recheck short and long openings, native activity with both features off, and ordinary team lulls. If only the shelter case survives, stop at P4a.

At a free halt, value staying and acting from a permitted posture together. Compare that plan with waiting and relocating over the same interval. Account for time to benefit without assuming when the opening will close. Leaving Arma in control can win without requesting a task. Keep bursts, shifts, hand-back, pursuit, recovery and Contact Cover outside this change.

**Checks for both stages.** Preserve orders, permissions, halt epoch, owner, release rules and urgent preemption. Separate the cost of an actual search or attempt from evaluating a proposal. Reverse enumeration and verify the same non-tied winner. Check owned and mission stops, ATTACK, a replacement Move and an intervening reaction. Observe protection, missed openings, task switches and physical rejoin. [Idle time alone](research/maintenance_decisions.md#what-happened-after-an-idle-check) can hide useful waiting or activity.

Start with `test_halt_cover`, `test_halt_player_squad`, `test_initiative`, `test_ownership_fight` and `test_cover_hold`. Compare `bench_halt_cover`, `bench_lull`, `bench_advance` and `bench_attack`.

### P5

**Which position and posture work together**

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
- **Pace during a straight MOVE.** In [five release comparisons](plans/perceived_evidence.md#playtest-and-integration) at FULL, average progress in 75 s fell from 64 to 43 m. Trace the leader, active contact, formation changes and each member’s progress. Separate useful pauses from lost movement. Keep the waypoint turn during and after cover as controls. A speed gain that loses a later order is unacceptable.
- **Subordinate pauses.** The [group follow-up](research/cover_freeze.md#confirmation-on-the-playtested-build) found two-second pauses in 9/27 followers despite an order preceding recognition. Distinguish an issued order from actual travel. Compare the same route solo, leading and following. Record the formation leader, command, progress of each member and [native town circling](plans/perceived_evidence/movement.md#dense-towns-and-a-soldier-walking-in-circles) before proposing recovery.
- **Cover travel under ATTACK.** Intermittent `test_attack_cover` failures predate P2 and recurred during P2. Preserve the assertions. If investigating, capture the first divergence between the controller's decision and [actual movement](research/benchmark_reliability.md#controller-observations). Separate startup, [detour, plan replacement, arrival and departure](research/movement_semantics.md). Use `bench_detour` and `bench_attack`. Keep this separate from group waypoint recovery.
- **[Direct cover hops](plans/direct_hop_smoothness.md).** Merged in `9d7c8d4` after playtesting. Native directional strides reduce turns, and a Move issued during braking survives hand-back. Separately, an accelerating soldier using ordinary `doMove` can overrun a nearby spot after the task reports arrival. Compare `arrived` and `inArea` in `bench_hop/short_approach`.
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
| Formation tuning | Observation isolates a native limitation and an opt-in trial improves the experience without lost orders or animation regressions. Global config changes need a distribution decision. | A9 |
| Suppression resistance and native suppression | Evidence shows a specific mismatch with mission skills or native behaviour. Courage already contributes to disposition. Keep the existing recovery decision settled. | D2, D5, D7 |
| Continuous friendly line checks and sidesteps | Compare positioning and dispatch checks with the opt-in watcher on crossing scenes. Include false blocks, stuck states and release. | E2 |
| Additional voluntary actions, coordination and ammo awareness | P3 or P4 exposes a concrete missed opportunity that can be resolved from one soldier's perceived situation. Preserve player control. | E3, E4, F3, W2, W3, W5 |
| Remembered danger, armour, buildings and range cues | Reproduce a specific failure of the existing evidence or geometry. Avoid blanket indoor rules and unearned knowledge. | W1, W4, W6, W7 |
| Presets and new public controls | Playtests show a stable choice between styles that missions actually need. Recheck dependencies before retiring a setting. | G2, H3 |

## 6. Decisions reserved for the maintainer

Bring these back with the indicated evidence when a choice is due.

- Should bCombat decline non-smoke throws against unseen contacts even if that removes the current default behaviour? [P2 reproduced a hidden-position dependency](plans/perceived_evidence.md#adversarial-review-and-bounded-exceptions) at admission with a fixed perceived point. Keep that decision separate from P3 ranking. Report legitimate cases lost if disabled and retain all physical and friendly safety checks.
- Should Contact Cover ever default on for AI-led formations? Bring the P5 comparisons, including progress lost and actual protection in towns.
- Should distribution include optional PBOs for the danger FSM or global formation settings? Bring demonstrated compatibility benefits, installation costs and the behavioural effect on otherwise untouched AI.
- Should the continuous line-of-fire watcher remain experimental or be retired? Bring crossing-scene results and the cost of intervention alongside playtest observations.

Detailed decisions and results belong in the [implementation record for each change](AGENTS.md). After release, shorten the relevant item to its outcome, limits and a link. Keep the next decision easy to find.
