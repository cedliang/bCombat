# Choosing a response when several contacts compete

[Decision roadmap · P3](../decision_roadmap.md#p3) · Closed without implementation · 16 December 2026 · Tested `e98f9f6`

## Decision and scope

**Keep the current single-event response.** The [first experiment](../research/contact_opportunities.md) reproduced lost alternatives under forced ordering. The [natural observations](../research/contact_opportunities.md#natural-occurrence-results) found no clear example that a fallback could recover. Across 2,231 queue calls in 26 full server missions, the reader flagged 20 alternatives. Ten appeared ineligible and two had an admitted or refreshed winner. Of the other eight, five faced a predicted task conflict. The remaining three had a response in progress and later shot evidence. Two concerned the same enemy under different event causes.

No selector was trialled, so the study cannot tell us whether a different choice would have been faster or better. Assignment and task samples are broad indicators, alternative admission is inferred, and small VR encounters cannot establish the rate in crowded towns. The [replay guide](../research/probes/contact_opportunities/README.md) separates the 26 full missions from delivery, timing and locality controls.

**Reopen on repeated, attributable misses.** Trace a failed winner, another permitted contact in the same call, an owner free to respond and an opening that closes without effective action by Arma or bCombat. A change to default eligibility or reports from larger urban encounters could motivate that check. A wider decision over remembered contacts needs its own evidence. Do not add sensing or lengthen the queue on the strength of geometric visibility alone.

## Original question

Two contacts appear together. The first slips out of view before the soldier can respond. The second still offers a clear opening. Can the soldier use it in time, while still respecting an explicit assignment or a useful activity already in progress?

Start with **one batch delivered to the danger handler**. Compare carrying on, maintaining a permitted current focus and responding to another eligible contact in that batch. Some apparent alternatives may amount to the same action. Keep native behaviour available. One decision may request at most one task, including a refresh. The task owner retains interruption rights.

Leave other triggers, pursuit, scouts, movement recovery, posture, smoke and cover, initiative, hearing transport, FSM timing and morale tuning alone. Trace competing writers when they explain the outcome. No replacement proximity scan, cross-tick target list or new setting.

## Evidence before implementation

The [launch change](../decision_roadmap.md#cover-launch) left the danger handler unchanged from v1.26. Its task and movement changes can affect which responses actually run. Keep observation on a fixed build, then recheck decisive cases if the intended gameplay baseline moves.

- [danger.fsm](../../addons/main/fsm/danger.fsm) assembles the initial event and queue. [`process_danger_queue`](../../addons/main/lib/fsm.sqf) filters and deduplicates events, applies effects and returns the first event of highest priority. `danger_handle_queue` checks that one response. A rejected event ends the attempt. A casualty can outrank a nearby contact. Two equal priorities can depend on arrival order.
- The first-contact rule can skip a second detection **inside** processing. Looking at the returned event alone loses that information. A second action candidate must not produce another first-contact gain. Preserve established filtering, deduplication, alert source, escalation, suppression, timeouts, visible confirmation and exclusion of the separately handled close-pass event. Keep the tested event return contract while separating it from action selection.
- In P2's [line-of-fire test](../../tools/test_harness/bcombat_test.VR/tests/test_lof_safety.sqf), each contact gets a separate one-element call and the fixture intercepts `task_set`. It proves individual eligibility. It cannot establish how often both arrive together or whether a different choice would help.
- [`task_set`](../../addons/main/lib/task.sqf) can refresh a live task before the general [owner check](../../addons/main/lib/owner.sqf). A different contact at equal priority may be refused. A call, a statistic increment, an accepted refresh, a changed focus and an effective response are different observations. Check the [command inventory](../command_ownership.md#2-inventory) before altering any writer.

## First experiment

Completed on the unreleased launch build. The original brief follows for [replay](../research/probes/contact_opportunities/README.md).

1. **Controlled failure.** On defaults, test a lost view alongside an independently usable contact. Pass two Cause 8 events in one call, then reverse them from reset conditions. Include both closed, sole clear, duplicate and empty controls. Repeat with two Cause 0 events and with a casualty plus Cause 3. Check actual batch effects for each order. Retain the single-contact cases. Run the friendly-obstruction example separately with the experimental check enabled and sidestep off. [The dispatch helper](../../addons/main/lib/geometry.sqf#L844) bypasses that check on [defaults](../../addons/main/config.sqf#L245).
2. **Live opportunity.** Adapt the [raw batch observer](../research/probes/events/watch.sqf) with distinct IDs for both contacts. Verify full-detail processing on the AI owner and preserve normal FSM timing. Sample the [open team and duel](../../tools/test_harness/bcombat_test.VR/bench/bench_contact.sqf) and a staggered versus simultaneous appearance. Record the batch before filtering, the current focus, vetoes, selection, admission, refresh or refusal, actual response and release. Use an independent observer to mark the opening. Count a later batch or native response in time as an answer. Separate missing cues, distinct batches, same-batch misses, protected orders and owner refusals. Compare with observation disabled to check for interference.
3. **Decide from the evidence.** Report the number of actionable overlaps per mission and the share where the baseline misses a usable opening. Show at least one representative trace. If contacts only arrive separately or the existing action already suffices, document that result and reassess scope. A forced queue alone cannot justify a new sensor, longer batch window or broad selector.

## Design if reopened

Use the [shared decision model](../decision_roadmap.md#1-decision-model). Record the following choices in this plan before changing behaviour.

| Change to the same situation | Expected outcome |
| --- | --- |
| First contact blocked, second clear, free soldier and no useful ongoing response | Consider the clear response in either enumeration order. |
| Reverse the obstruction | The preference follows the opportunity. |
| Current permitted focus remains useful and the rival offers no improvement | Continue without a switch. Avoid unnecessary refreshes. |
| Explicit player assignment, hold fire, both blocked or no reliable evidence | Respect the constraint even if another response would score highly. |
| A replacement order, lost locality or ignore between evaluation and execution | Yield to the changed situation. Preserve the replacement through cleanup. |

- **One read and one effects pass.** Identify distinct potential contacts without applying effects twice. Keep original evidence time and source. Apply the existing event effects once. Specify which observations are read before and after confirmation. A cue, a zero sight clock or a newly written flag alone cannot grant personal sight. Candidate evaluation must leave the pursuit slot, knowledge and gaze untouched. The [first-contact experiment](../research/cover_freeze.md#confirmation-on-the-playtested-build) found that a single premature knowledge write could stall travel. Keep hearing and incoming fire free of scripted confirmation. Check both a sound-only cue and a legitimate visible confirmation. Record knowledge at movement dispatch if a cover reaction overlaps.
- **Pure comparison.** Enforce mission and player authority, local ownership, permitted knowledge, safety and physical eligibility before comparing outcomes. Name contributions for a useful response during the opening, present activity, interruption and switch cost on a common scale. Define stable ties and a bound on expensive checks. Exercise the reversals above against an exhaustive small set. Separate the existing random suppression check from candidate enumeration so duplicate events cannot buy extra attempts. Document changes to that policy separately from mechanical extraction.
- **Single dispatch.** Revalidate at the owner and scheduled start. Use the existing task, refresh and release paths. Preserve higher-priority work and assignments through watch cleanup. A losing proposal must leave no command, state, timer or diagnostic claiming success. If eligibility changes, yield or select a still-valid fallback before the single request. No loop issuing requests until one sticks.

## Verification if reopened

Keep characterisation, mechanical extraction and behaviour in separate commits. Exercise `test_danger_queue`, `test_alertness`, `test_perception`, `test_lof_safety`, `test_hold_fire`, `test_initiative_guards` and the P2 evidence, close-contact, order and locality tests. Include a real owner refusal, live same-focus refresh, a protected assignment and a change between admission and startup. Check the opt-in line controls separately.

Before choosing a variant, define a meaningful difference in **usable openings answered before closure**, counting misses. Measure delays among successes alongside switches, interruptions, redundant requests, cost and preserved orders. Add a controlled multi-contact benchmark. Use `bench_contact`, `bench_close_awareness` and `bench_contact_loss` as controls. Compare against the accepted base, check [same-build variation](../research/benchmark_reliability.md) across independent missions and follow the [full verification workflow](../../AGENTS.md#3-workflow-for-any-change). Preserve the intermittent ATTACK failures in the record. Human checks should include a crossing friendly, a player assignment, a natural doorway return and a case best left to Arma.
