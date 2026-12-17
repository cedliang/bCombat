# Deciding whether to keep using cover

[Roadmap](../decision_roadmap.md#leaving-cover) · [P4a](../decision_roadmap.md#p4a) · [P5a](../decision_roadmap.md#p5a) · Updated 18 December 2026 · Original baseline `v1.27.1` (`3eaebab`)

## Decision

**A useful opening now competes with a new Halt trip.** The [first implementation](halt_position_value.md) and the [movement corrections](#movement-duties-and-voluntary-searches) are accepted on master. Keep the value of the current position in one design across Halt, renewed danger, attack and release. Prove each caller separately. Next test [recovery of a useful view during a hold](#from-arrival-to-the-next-opening).

[First implementation](#first-implementation-at-a-free-halt) · [During a hold](#from-arrival-to-the-next-opening) · [ATTACK](#attack-is-a-continuing-objective) · [Tests](#build-and-decision-gates)

**Cycling needs a different test.** Most observed trips out and back began after a blind hold. A soldier behind a wall can be safe, unaware of the contact and unable to help. Leaving may be a reasonable attempt to rejoin. The question is what that trip can buy relative to recovering a view, moving to a different opening or continuing to shelter while under pressure. Waiting longer by default would also prolong many blind pauses.

### What changed the recommendation

- In the [opposed wall comparison](../research/position_value.md), turning Halt off left ordinary combat responses available. At the working MIDDLE edge it yielded 16.29 vs 3.61 mean seconds both screened and observing and 118 vs 41 screened shots subsequently linked to impacts across eight mission pairs. The detour screened both shoulders for longer. At the exposed BLUE start, disabling Halt lost all 40.06 mean seconds of screening. On AUTO the free arm faced substantially more enemy fire. These are whole-feature controls with damage off.
- In the [larger fights](../research/cover_departures.md), distinguish a fresh detour, a hand-back and movement under a still-owned STOP. There were 592 holds in 30 missions before the first scripted intervention at 62 s. None ended on the 80 m limit. Of 94 releases in groups with no initial mission order, 40 were followed by more than 3 m of displacement, renewed pressure and a fresh incoming claim inside ten seconds. In 39 the preceding hold showed neither corroborated personal sight nor a linked shot. Twenty-nine left on threat loss. Treat repeated episodes within missions as dependent.
- The hotfix's [80 m limit](cover_cohesion.md) stands. Keep genuine leader departure, a new duty and native command changes visible. Neither study estimates how common each cause is in play. The group study did not compare 25 m against 80 m.

## One comparison, several callers

A decision can keep a soldier firing from a gap while a neighbour, under heavier fire, ducks behind the same wall. As the pressure falls, the second soldier may be able to use the same gap. Neither soldier should need a fresh near miss to value the position. Each acts on their own evidence.

| Opportunity | What continuing means | Existing authority |
| --- | --- | --- |
| At rest with no movement claim | Decline a new Halt trip. Leave the engine, later initiative and any orders alone. | [Maintenance](../../addons/main/lib/maintenance.sqf) calls [halt_try](../../addons/main/lib/halt.sqf). It currently considers destinations only. |
| Already holding shelter | Keep the owned STOP while it remains legitimate. Fire and observation can overlap it. | [task_rejoin](../../addons/main/lib/task.sqf) runs from task cleanup as well as maintenance. Release can precede initiative. |
| Under renewed fire | Stay, duck, continue a protected leg, press on, move or use smoke, as permitted. | [evasive_cover](../../addons/main/lib/suppression.sqf) already compares the eligible options. Ordinary Stay cannot cancel an outstanding Move. |
| Opportunity to fight from a hold | Continue using the present pose or change it if the opening can be used in time. | [Initiative](../../addons/main/lib/initiative.sqf) and the existing fire, peek and stance paths retain their permission and interruption rules. |

The common input is a description of what this soldier can do here now. It must not write an order, claim, reservation, timer, sight memory or fire permission. Each trigger supplies the same facts where applicable. Keep the reason for missing or skipped evidence. Use one comparison across incompatible **plans**. A plan can include both observing from the present posture and retaining a hold. Keep resource lifetimes with the [existing owner](../command_ownership.md). No polling loop, new movement mode or squad assignment.

### What the soldier can know

Use one decision time, position, actual stance and permitted stances, suppression, active task and movement owner, known obligation, and the threat relevant to this choice. Keep threat identity, direction, date, precision and source together. Check protection against each relevant bearing separately. Do not scan every enemy or let the observer nominate a better one.

For Halt, take one raw knowledge sample for the existing perceived enemy. Derive the old defensive age and point with [knowledge_from_raw and anchor_from_knowledge](../../addons/main/lib/geometry.sqf). Keep personal sight on its original clock. A danger timestamp may justify shelter but cannot refresh a sighting. A shared report is not a personal view. Preserve the pre-existing admission rules. Unknown, ignored, invalid or stale data cannot earn new credit.

Do not feed true enemy coordinates, hits, future responses or the observer's geometry back into scoring. The pursuit memory `bcombat_last_sight` is tied to a particular assignment, order, group and setting. Reading it as general perception would couple cover to pursuit. The [fire timestamp](../../addons/main/lib/event_handlers.sqf) identifies neither a target nor a successful response. A claim, a recently won score or an arrival label does not certify the present stop.

### A bound that affects the design

[Halt](../../addons/main/lib/halt.sqf) searches without an incoming travel context. On level ground, a hard destination starts at 45 for low cover or 55 for full. The [engagement check](../../addons/main/lib/cover.sqf) adds at most 15 or 5 respectively. There is no advance credit or incoming approach bonus. The sheltered path refund is at most 0.6 per metre, against 1 per metre of travel. Thus even a fully screened 3 m trip is worth at most **58.8**. An eligible 6 m trip across open ground tops out at **54**.

Copying the [reactive Stay bonus](../../addons/main/lib/utility.sqf) of 20 into that comparison would give even blind low protection **65**. That would make the decision before measuring the opening. Omit that bonus here. Also test a blind full screen worth 55 against a genuinely useful opening. Even without the bonus, 55 beats a 6 m exposed crossing. Require evidence about the trade before softening protection, changing journey cost or rewarding participation twice.

## First implementation at a free halt

The design below records the hypotheses tested against v1.27.1. Use the [landed rules and results](halt_position_value.md) for current behaviour. The first price is fixed at 45 for a demonstrated working opening. Do not infer its value during a hold from this free-Halt experiment.

A rifleman has a view around the right end of a wall. A trip to its centre gains shoulder protection but costs the opening. A metre further in, a second rifleman has identical low and high obstruction and no such view. From the exposed side a third needs the trip. Preserve all three cases.

### Shape of the change

1. **Enter only where Halt could move today.** Start with AI-led groups. Log the comparison without changing the winner for an existing ATTACK until the [attack controls](#attack-is-a-continuing-objective) pass. Preserve the opt-in player path and test it for regressions. Keep the settled group, actual orders, movement locks, detail, threat, pressure, task priority and `owner_may_act` checks in `halt_try`. Keep `bcombat_halt_next` as the one charge for a search, including if the soldier later stays. Do not touch the reactive cooldown, scout reservation, initiative history or release policy.
2. **Reuse the real search.** Carry the raw sample and permitted anchor through the existing search. Expose the low hit distance already returned by `unit_in_cover`. Keep its close-cover early return intact. Passing a nonempty `_snapshot` into `cover_collect` currently skips that test. Make its use explicit for Halt and characterise the ordinary path first. Keep existing slot and waypoint bounds, pricing, shortlist, path and engagement budgets, and stable ordering. No second collection. If the original winner is absent or fails the 3–10 m or destination checks, leave the original no-move result alone.
3. **Price continuing alongside that move.** Keep the ordinary destination search API for other callers. Use a read-only position assessment in [cover.sqf](../../addons/main/lib/cover.sqf), the price and tie rule in [utility.sqf](../../addons/main/lib/utility.sqf) and eligibility and dispatch in [halt.sqf](../../addons/main/lib/halt.sqf). The move retains its unrounded `cover_evaluate` score. Calculate an independent value here without consuming a destination's engagement slot. Use `utility_best` with continuing first on ties. Comparing against the existing best is equivalent to including all ranked moves while their scores and eligibility are unchanged. Do not use a second preference at dispatch.
4. **Commit once.** Continuing requires no task, STOP, follow, watch, stance, reservation, reactive cache write or commitment to stay. Do not suppress fire, initiative or subsequent incoming reactions. An unclaimed soldier can still move. For a move, revalidate the order, halt epoch, claim, task, locality and destination after scheduled work. Yield on a material change. Use the existing `task_set`, reservation on admission, `cover_launch`, travel, hold and rejoin path. Retain the launch guards even after revalidation. Keep the existing player and Contact paths, cessation, interruption and locality cleanup.
5. **Make the comparison observable.** At the existing debug levels show the threat source, age and error, current posture, screen, live eye check, unknown or skipped facts, prices and reason for each eligibility loss. Identify the winner, admission and any later movement separately. Join to the owner journal. Do not replace the last reactive choice with a diagnostic query. If the next action is an initiative shift, count it as a different departure.

### A falsifiable starting price

Test **positive evidence of protected observation** as a conservative rival. Compare over the next opportunity to use the opening. For reporting use the study’s six-second window plus the full encounter, and show early exits. This window imposes no timer on a soldier. Do not extrapolate a brief observation across an entire hold. This price is a calibration proposal. A later change to defaults needs gameplay evidence.

- Use the current actor's `sight_fix` and a VIEW ray above the existing threshold from the actor's actual eye to the **perceived** point. Require a directional screen at the low probe and confirm the soldier's own animated pelvis, spine2 and spine3 against the same point, with people excluded. Limit the initial experiment to nearby obstructions. Record hit distances. Use the study's 8 m window for replication and compare with the existing 3 m rule and an obstruction beyond the local search area. Do not change the shared definition of arrival or promote the research window to a global radius.
- Start with the existing **45-point low hard-cover value** for a corroborated working screen. This prices the demonstrated use of partial shelter conservatively. Shoulder coverage, a safe firing lane and future protection are unproven. No separate firing, nominal stance, full-height or Stay bonus. Use zero for the additional credit when evidence is insufficient. Preserve the existing move if it is eligible, and the no-command fallback otherwise. A negative observation leaves the usefulness of the position uncertain. In particular it must never evict an existing hold. Hold fire still forbids firing.
- Limit added measurements to one eye ray and three body probes for one threat per eligible Halt search. Skip them when no move can be admitted, the low obstruction is missing, personal evidence fails or the move already exceeds this trial's ceiling. Check the view before the extra body rays. Keep budget exhaustion distinct from measured failure. No extra scans on each bullet. Log query counts and per-sweep cost with and without tracing. Compare a cheaper low-ray-only screen against this version. The mirrored panel found partial exposure that even two nominal heights missed.

| Change one fact | Trial outcome | What would challenge it |
| --- | --- | --- |
| Working edge, ordinary destination 42.82, screened real-eye observation | 45 wins. Keep doing what works. | Losing the opening anyway, or drawing more damaging fire. |
| Same estimate and shelter but the view has just closed | No live-view credit. Preserve the ordinary choice. | A transient duck still yields a timely response from the same mark. |
| Same useful position, credible full-height upgrade scoring 52 | The better move can still win. | Losing a working view to a blind upgrade may justify a different price. |
| Exposed with BLUE orders, or low barrier with a useful rise after moving | Retain the existing move and the existing fire restriction. | The candidate misses the protection or the usable rise the baseline delivered. |
| Replacement order or loss of authority | Yield regardless of score. | Any new command against the order or lingering claim. |

**How often would this change a first decision?** I checked the recorded offers in the [position study](../research/position_value.md#eight-first-halt-searches-per-row). In `searches.csv` take `index=1` with `admitted=True`. Count continuing when `score <= 45` and the evidence column below applies. The simpler comparison drops the torso and view requirements.

| Start | Eligible first moves | Low ray only | Low ray, three torso points, fresh fix and clear eye |
| --- | ---: | ---: | ---: |
| Working edge | 8 | 8 | 8 |
| Inner wall | 8 | 8 | 0 |
| Exposed BLUE | 8 | 0 | 0 |
| Opposed edge, MIDDLE | 7 | 7 | 7 |
| Opposed edge, AUTO | 8 | 8 | 1 |
| Low barrier | 8 | 8 | 0 |
| Turning opponent | 6 | 6 | 4 |

Use `lowNear` in both evidence columns and add `bodyNear=3` and `freshView` in the last one. These are 53 hypothetical choices across the eight Halt-on missions. The other actors had no eligible first move. Rotation 3 of the opposed edge illustrates the difference between admission and execution. Fire preempted the trip. The separate low-barrier comparison recorded 50 linked responses with Halt enabled and zero with it disabled. A low ray alone would also retain those positions. Recheck at unfamiliar ranges and wall types before trusting a price derived from these cases.

Compare stock, the live-read candidate and a separate history variant if the AUTO miss survives. Keep Halt off as an explanatory control only. A three-second, 0.30 m same-contact history at a primary shot with a clear fix recovered three further AUTO cases offline. Before keeping any history, test a new obstruction, an unseen target move, a changed bearing, pose, side, assignment, locality and an unobserved interval. Never refresh old credit from a replay, a group report or a fresh danger clock. The shutter and mirrored controls argue against mandatory waiting based on recent fire or a clear shoulder.

## From arrival to the next opening

Use the same assessment at separate, existing decision points. Let a soldier in shelter go through several cycles of hiding, looking and fighting before returning to formation. Keep only the current objective, owned resources, available evidence and expiry of any commitment. Keep command sequencing inside the executor. The comparison runs when the soldier has a real choice.

**During the hold.** Sample the real stop after arrival, then at a permitted initiative opportunity, on a material change and before discretionary release. A hit or grenade still interrupts immediately. Under pressure, preserving protection while recovering is useful even if no shot is possible. As the soldier recovers, credit current observation, then consider the earliest safe way to regain contact. Compare at the same opportunity using expected time to act, the change in screening and the cost to the existing duty. Count the delay to enter **and leave** a pose. Credit only capabilities a permitted executor can deliver. Until measured, a possible peek is a hypothesis.

**Before release.** In [eight further Free missions](../research/probes/cover_departures/exit/README.md) the initiative target still gave a point at 31 of 35 threat-loss releases, yet neither permitted nominal stance showed a clear line in any of the 31. Four had no focus. Nine of 24 releases at the time limit had a nominal opening, all on the lower layout. A failed nominal test can miss an actual view. Do not wait until just before the cap to start looking. Earlier in the hold there may be time to use an opening before the next duty.

| Evidence while holding | Controlled next alternative | Check that decides |
| --- | --- | --- |
| Demonstrated opening still in use | Continue in place versus the normal discretionary hand-back | Does another protected observation or response occur before the opening closes? Does the soldier then obey? |
| Lost view, ordinary rise feasible | Keep the current pose versus one ordinary peek through the existing owner | Does the soldier actually rise, acquire, act and return in time? Can a changed order cancel it? |
| No usable opening here, pressure easing | A legal shift to another opening versus native resumption, with waiting as control | Does the soldier arrive with a usable view before renewed fire, at tolerable exposure and separation? |
| No fresh actionable contact, no credible improvement | Resume a valid duty when permitted | No target creation, repeated blind wait or return to a retired search. |

Keep hard releases and safety outside the comparison. In particular `task_rejoin` checks maximum duration and absolute separation **before** `cover_exit_reason`. A failed hand-back because nobody can be followed is cleanup pending, never evidence for another voluntary hold. Preserve scope loss, owner changes, interrupted travel, replacement orders, locks, grenade safety, the minimum quiet interval, the contact and Halt epoch rules, and the released timing until a specific test warrants a change. The original function can adopt a contact hold or start a covering-fire wait. Do not call it twice as a speculative scorer.

**Order of experiments.** First use today's poses. Include a moving opponent, a lost contact and a real competing order. If a reachable opening exists only a little to one side, test a direct transition under the current cover owner against an ordinary movement resumption. Require a valid route and actual landing. Carry the original duty, route group, reservations and an overall separation limit across moves. Recheck at launch. A refusal leaves the old valid hold intact. Do not grant a new full time budget to every shift. Avoid shuttling between equally blind spots.

Try [fine vertical adjustment](../workpad/cover_participation.md#when-to-end-the-pose) only where it would change a decision. The ordinary rise can be faster. A high kneel can outlive the initiating task. Test ownership across the next task, interrupted movement, mission stance, locality transfer and restoration without leaving an adjusted gait. Lateral adjustment is movement. Keep timed braking and automatic repeated peeking out. Test alternative landings or J separately only if a better opening is being lost at selection or arrival.

## ATTACK is a continuing objective

The order to engage can remain valid while the soldier seeks shelter, fires from it, ducks, looks again or closes the distance. **Advancing the attack means improving the soldier's ability to engage the intended opponent.** Running closer is one means. Test what the soldier is actually doing before deciding whether giving movement back serves that purpose.

Do not synthesize an attack, retarget the soldier or change the group’s combat mode. Keep the command, the attack target, the threat that prompted cover and the movement claim distinct. In the [position panel](../research/position_value.md#assignment-and-attack) the attack target matched at all 55 searches but there were no ATTACK commands. In the [squad panel](../research/cover_departures.md#attack-is-an-objective) the two contacts could differ. Of ten impact-linked shots under ATTACK with a recorded STOP, eight had three-point protection from another opponent and none from the recipient. A useful view of A does not negate exposure to B. A change of threat can justify immediate evasion.

**Check the actual failure before changing release.** In seven missions, 23 holds had at least one simultaneous ATTACK and owned STOP sample before 62 s. Eighteen gave way to another claim and five remained open. None ended by ordinary hand-back in that window. Nine moved over 3 m while still carrying the stop. This is a small, clustered sample. It does not say how often early hand-back happens in play. It does rule out a longer release timer as a direct remedy for those nine departures.

| Observed transition | Next test | Preserve |
| --- | --- | --- |
| Stationary, valid owned hold, continuing use advances the attack | Compare using the opening for one more opportunity with a discretionary return. Check fresh sight, effective response, protection and eventual resumption. | An active target does not require immediate release. A soldier may duck and recover. Never infer a live ATTACK from target identity alone. |
| Renewed danger would replace the hold | Record whether staying at the actual pose or ducking was offered **against the new threat** in `cover_held`. Compare only defensible options in the existing reactive choice, including smoke and continuing. | Prompt defence, posture permission, geometry checks, cached decision invalidation, movement upper bounds and task priority. Do not reuse the remote Halt test as evidence of immediate safety. |
| Body leaves while STOP remains owned | Check task, first metre, actual loss of the opening and attack target before attributing movement. A longer claim may do nothing. | Leave native progress alone if useful. Do not repeatedly stop, freeze speed, suppress targeting or reissue an attack. |
| Attack ends or a new command surfaces | Check the underlying order through withdrawal and actual resumption. | [Order concealment](../research/movement_authority.md#commands-concealed-by-attack), buried STOP cleanup and release without a command on visible replacement. |

**Controlled comparison before changing ATTACK behaviour.** Extend [the real attack fixture](../../tools/test_harness/bcombat_test.VR/tests/test_attack_cover.sqf) with a still-useful wall edge, a sealed wall and a second shooter at another bearing. Keep every assignment, including non-starts. Report actual ATTACK at first issue, arrival, stationary use, displacement, release and after withdrawal. Compare a legal short continuation only at a reproduced discretionary release, leaving hard exits, caps and orders intact. If there is no such release, test the observed loss at renewal or while moving instead. Measure the first response to the intended opponent, time without shelter or contact, delay to resume when the opening closes, new Move or Stop and final command after target loss. Keep RED and YELLOW, player Engage, AI-led, route and free cases separate. No group combat-mode changes in production.

The [earlier travel study](../research/attack_launch.md) addresses reaching cover under ATTACK. Retain `moveTo`, hop fallback and ATTACK cleanup. Do not conflate a failed trip with departure after arrival.

## Movement duties and voluntary searches

The [search return](voluntary_move_ownership.md) and [peek](peek_ownership.md#short-step-arrival) changes are on master. Keep the following original comparison and its controls when considering further detours.

**Resolve ownership before extending a hold or chaining a second voluntary trip.** In the [live duty test](../research/cover_departures.md#which-duty-survived), 10/10 leaders followed a waypoint edit. With a scripted group move and no active waypoint, 0/10 ended on the new plan with cover on and 10/10 with cover off. Behaviour of the entire encounter changed. The [native control](../research/probes/group_turn/README.md) isolates a sufficient mechanism. Personal replay alone could make a later group instruction ineffective. Unconditional self-follow lost every private point after a stop. There is no licence here to turn absence of a waypoint into permission, change CEH or infer authorship from the plan label.

A more tractable case is a move **we issued**. In Free all 12 pre-intervention prior-point reissues traced to a hearing scout or a pursuit. Six releases named `order resumed`. One leader was still on the investigation after an actual waypoint appeared. This is a real compatibility risk. Neither a scout timer expiring nor the observer deleting an enemy proves what the soldier should have known.

1. Reproduce [investigation](../../addons/main/lib/hearing.sqf) and [pursuit](../../addons/main/lib/movement.sqf) separately. Cross a still-useful search and a retired one with an interruption by cover, no interruption and a new objective before or after return. Include an external Move to the same point, a distinct point, command masking by ATTACK, leader change and ownership transfer. Check the latest plan and physical progress. A personal command alone can be sufficient, so do not assume the defect begins in cover cleanup.
2. In the test branch, record the actual local issuer, unit, group, point, issue generation, original source and time at the existing command boundary. Carry a proven voluntary origin through `cover_claim_move` and a second detour. Never promote an inference from `bcombat_debug_last_move`, proximity or a timeout to proof. The [scout record](../../addons/main/lib/owner.sqf) currently protects a resource for 20 s. It does not withdraw the engine's Move. Do not consume another pursuit sight or extend the original deadline.
3. Compare stock with declining to replay a **provably superseded voluntary objective** through the current safe return path. Require an intact chain of ownership and a valid successor. Respect new orders, command ambiguity, player ownership, group transitions and locks at issue and return. Invalidate on interruption or transfer. Retain current handling when origin is uncertain. Stop if the variant loses a real private point or revives a detached search. If only the mission can distinguish the cases, surface that compatibility decision separately.

The two experiments were combined for verification and play. The movement owner retains the evidence and the existing executor issues commands. Preserve the player and ambiguous-order rules. Verify return through repeated moves before extending the hold.

## Build and decision gates

Keep one writer across the assessment, callers and tests. Use `aa68412` as the accepted parent and the `v1.27.1` tag as the released reference. Do not include the observer in a PBO. Use the ordinary unmodified build for the baseline and keep a fixed candidate revision for review and play.

1. **Characterise first.** Extend the [Halt cases](../../tools/test_harness/bcombat_test.VR/tests/test_halt_cover.sqf) and the [Halt benchmark](../../tools/test_harness/bcombat_test.VR/bench/bench_halt_cover.sqf). Include a working opening, a blind stop, an exposed slot and a disappearing opening. Check the current output, including no destination and ordinary under-fire intervention. Add a scripted replacement between choice and issue. Keep AI and player-led groups separate.
2. **Isolate any mechanical change.** A snapshot must not change the current-cover early exit, search area, cheap shortlist, tie order, contact or reactive search, path and engagement caps or the retry deadline. Instrument call counts, candidate identity, unrounded scores, cooldowns, claims and commands. Run the shared geometry, intent and decision tests before enabling a different winner.
3. **Prove both directions of the choice.** Construct fixed decision inputs that differ by one fact. Exercise stale and absent evidence, false positives, duplicate observations, changed target, locked posture, fire forbidden, occupied lane, interrupted task and locality loss. Test repeated decisions and ties. Assert the chosen option and that only an admitted move can take the task and reservation. Include independent player Move, Stop and Return to Formation. Retain ordinary responses to hits, close passes and grenades.
4. **Measure consequences.** Follow the [testing skill](../../.agents/skills/bcombat-testing/SKILL.md). Run the full HC suite and `python3 tools/run_tests.py ab --base master --head .` for the change. Use fresh servers for the focal repeats and a matching same-build comparison. Check the [analyzer](../../tools/benchmark_analysis.md#standard-behaviour-review), measured fractions, commands, mounted hashes and missed runs. Alternate order where practical. Use full detail near the units. Keep live and controlled scenes separate.
5. **Play the fixed revision.** Compare a quiet wall, a larger fight with alternating pressure, and a leader walking away. Try an opening closing, the nearest contact changing and a sudden flank cue. Check the gesture of stepping out, blind pauses and excessive shuffling. Verify a player-led group with Halt off and on, a waypoint edit and an explicit order. Include SP and hosted or dedicated MP with ownership changes and the [manual release matrix](../../tools/AGENTS.md#manual-release-matrix). Check the debug trace on the owning machine.

Count everyone over the same time window, including soldiers who never reach the mark or fail to act. Record stationary exposure, time to first sustained shelter **anywhere**, time simultaneously screened and observing personally, useful responses at issue, partial and shoulder exposure, and time to recover after losing the opening. Mark when recovery, silence or departure was justified. Count lost opportunities and repeated trips, then measure actual progress towards the next duty. At group level, watch how many different soldiers remain engaged as pressure moves. Separate individual sequences from independent mission repeats.

**Advance only on useful behaviour.** Require repeatable benefit at the working opening under opposition, protection from exposed starts, sensible exits when the opening is gone and no lost orders. Fewer moves, longer ownership, more shots, lower average exposure or faster progress alone cannot pass the comparison. Retain contrary runs. Reject gains caused only by instrumentation, increased blindness, inert soldiers in the open, damaged safety or a slower response to mandatory orders. With noisy live results, inspect sequences and compare same-build variation before attributing a difference.

## Verification and handoff

Both studies used the same v1.27.1 PBO (`25a651b3628f…`). [Position](../research/probes/position_value/README.md) landed via `89c7fa1` and [departures](../research/probes/cover_departures/README.md) via `cf35094`. The coordinator reproduced both sets of tables and timelines byte for byte, independently counted movement while holding under ATTACK and checked the first-search scores against raw records. The [native controls](../research/probes/group_turn/README.md) and [release-time check](../research/probes/cover_departures/exit/README.md) are separate experiments. See the [workpad](../workpad/leaving_cover.md#evidence-in-the-main-checkout) for the archives.

The original research integration passed HEMTT check and build, harness self-test, 55 analyzer tests, eight position reader tests and 73/73 dedicated-server and HC tests (`69bed33b`, locality passed, zero skips or harness script diagnostics). The integrated build matches the release PBO byte for byte. No gameplay change, new default, candidate A/B or human playtest in this delivery.

## Combined playtest and integration

On 18 December 2026 the maintainer reported a good playtest and approved integration of the combined evaluation. Merge `aa68412` brings `codex/halt_movement_evaluation` at `3569325` onto `c9f0af4`. Gameplay and test fixtures match `f913181`. The merged build matches the playtest PBO byte for byte (SHA-256 `cf8ce7ddbc1322fe34dda80ac00b94ff90bb226ae8ac2bb65a68989c5f4b58e4`). Release remains a separate decision. Version and defaults are unchanged.

- [Halt](halt_position_value.md) keeps a screened firing opening against a low-value detour. The controlled benefit came with less shoulder screening. Player-led Halt and live ATTACK retain their earlier rules.
- [Movement](voluntary_move_ownership.md) recognises the local origin of investigations and pursuits, protects the command issue from scheduler interleaving and uses an absolute sight expiry. Retain the limits on inferring who owns a movement order.
- [Peeking](peek_ownership.md#coordinator-verification-of-short-arrivals) protects replacement orders, avoids replaying an identifiable spent step and preserves a response after ordinary arrival. The accepted build matched master on both independent short-walk replays. An earlier PBO at `4caed1e` still lost responses. The [final paired evidence](../benchmarks/peek_arrival/index.json) includes the control variation.

The [combined verification](peek_ownership.md#coordinator-verification-of-short-arrivals) covers the dedicated server, HC and 153 scenarios against the pre-merge master. The maintainer accepted the combined gameplay. The playtest report did not specify player, Zeus, hosted, JIP or damage-enabled coverage. Keep the [manual release checks](../../tools/AGENTS.md#manual-release-matrix) open for those modes.

**Integration checks at `aa68412`.** HEMTT check and build, harness self-test and 55 analyzer tests passed. The [accepted PBO had passed 78/78](peek_ownership.md#coordinator-verification-of-short-arrivals) before playtesting. The two post-merge full runs each finished 77/78 with no skips or script diagnostics. Keep both failures visible.

- In `ebf428e8` the HC receiver recorded the server shooter's fire bearing 7.22° off, outside the allowed 6.32°. The locality test passed three isolated repeats (`d5371d0d`) and the second full run.
- In `87a49e9a` the K3 attacker did not request Halt cover in the test window. The same test passed in the first run and three isolated repeats (`1c5adc5e`). Earlier controls also recorded that failure. Neither intermittent cause is resolved. Recheck both in the next release verification.

**Next action.** Compare continued shelter and an ordinary rise at the first eligible opportunity after a real landing. Track protected observation, response, recovery and obedience through the next change of contact. Separate genuine opportunities from lost targets. Include native ATTACK and preserve the 80 m limit. The free-Halt result alone cannot establish that cycling improved.
