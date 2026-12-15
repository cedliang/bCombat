# Movement authority

[Research queue](README.md) · 15 December 2026 · Runtime and harness v1.26 `9ad144b` · Launch candidate `23b407c`

## Answer

**Interim result.** A settled route signature can hide a personal order, even when every member reports the same formation structure. Separate detecting a change, inferring the obligation and returning control. An order can serve two purposes at once. Even an exact identification of the issuer might settle none of them.

## Question and scope

When could a local executor borrow movement, and how could it tell what control to return? Test three competing explanations. The surface state may identify the underlying obligation. Only its recent transitions may do so. Or both histories may be compatible with different orders, leaving only a bounded claim on bCombat's own action and specific reasons to yield. A successful walk to the old point does not establish that future orders still work.

Stay within individual on-foot movement. Exclude selection, geometry optimisation, group control, gameplay changes, and estimating prevalence from contrived timings. Stop a proposed universal rule on a repeated counterexample. Test any surviving narrower distinction on fresh cases. Require later behaviour before characterising a return. Keep failed stimuli separate.

## Prior evidence

[Movement semantics](movement_semantics.md#signal-table), [command delivery](event_delivery.md#command-changes-during-orders-and-transfer), [temporary leadership](native_formation.md#temporary-leaders) and [recovery](unstuck_ablation.md#implications) challenge snapshot rules. [P2 movement](../plans/perceived_evidence/movement.md#why-turning-can-still-fail-on-the-candidate), [release](../plans/perceived_evidence/release.md#attack-can-hide-a-later-order) and [recovery controls](../plans/perceived_evidence/recovery.md#one-repeat-can-break-the-next-order) distinguish resuming a point from keeping a relationship. [Cover under fire](cover_freeze.md#does-the-extra-check-fight-a-replacement-order) found a promising group-event veto. [Benchmark reliability](benchmark_reliability.md#controller-observations) documents motion away from a still-matching goal. Check the [launch trial](https://github.com/cedliang/bCombat/blob/23b407c/docs/plans/cover_launch_integrity.md) separately from later loss of travel.

## Reproduction

Use the release harness, generated mission overlays and one fresh server per condition. Pin gameplay separately from the probe source and check engine, CBA, FSM, ownership, roster and RPT. Keep v1.25 checks unchanged.

## Experimental plan

1. **Inventory and calibrate.** Inspect command availability in the binary and the engine's own command list. Probe candidate group, local and path events. On open VR compare before, synchronous callbacks, immediate read-back and consecutive frames on leader and member. Include do and radio Move, Stop, follow, equal point, replacement, sibling and no order. Record labels, plan and third field, readiness, stopped, assignment, formation relationships, slot, waypoint, locks and velocity. Check whether repeated reads agree.
2. **Challenge the signature.** Issue a MOVE waypoint. Compare untouched, matching private, team and regrouped cases. Include acting leader, solo, formation changes and script-directed group travel. Edit, replace, reuse and complete waypoints. Test active point alignment, the released shared-route rule and bounded observation of member transitions and leadership splits. Keep intervention labels out of prediction. Score false positives, misses and abstentions against scripted input and separately against later physical travel and plan adoption. Reserve changed role, timing or geometry for confirmation. Compare frame observation with event-only, short windows and a three-second maintenance interval. Measure how long decisive evidence lasts.
3. **Borrow and return.** Compare no intervention, replay, self-follow, follower return and the actual cover executor on matched cases. Measure approach, release, edited objective, original goal, member separation, parent changes, leftover STOP and subsequent direct-order response. At first issue contrast a visible replacement with one sharing the original goal. Compare the two unmodified builds using the same disposable stimulus.
4. **Challenge under ATTACK.** First require actual AI assignment and command. Separate still subjects from established distant motion. Cross no change, sibling change and concealed personal orders. Record owner events and plan while concealed, then uncover and observe movement with and without hand-back. In a separate no-replacement comparison of actual tasks, record launch, visit, displacement and command transitions. Alternate builds and compare repeated same-build outcomes and lighter observation. A repeatable loss of at least ten percentage points in visits warrants escalation, not causal attribution. Do not infer a merge decision from pooled correlated lanes or a different stimulus.
5. **Transfer and validate.** Repeat decisive command comparisons on a real HC, including issuing from a replica, loss and reacquisition of locality, visibility of private history, group and member agreement, and later movement. Use an owner-side human-order recorder for genuine player and Zeus follow-up. Test its automated portions.
6. **Synthesis.** Compare alternatives at the same permission, preservation, initiative, cost and locality boundaries. Keep hard constraints separate from [utility](utility_ai_literature.md#implications-and-two-discriminating-experiments). Report outliers, invalid pilots, evidence limits and the smallest next experiment.

## Results

**Orders.** Two native and two v1.26 missions, 46 independent groups each. In 28/28 radio requests to a subordinate the immediate command, point and mode still matched before issue. Reissuing an established personal Move gave NO CMD and MOVE even for an identical destination. Issuing a personal Move over a group route often gave MOVE alone.

**Aligned plans.** Four missions, 33 groups each. Exclude five special lanes per mission from the route classifier. Of 64 leaders or members later taking the turn, the released shared-route test selected 52. Of 48 keeping the point, it also selected 20. The same eight errors per mission survived changing roster size, direction and addon loading. Follow-up will test hand-back on separate subjects.

**First issue.** Four fresh missions per build, alternating order. Ordinary 19 m and short 8 m requests. Across an immediate west Move, Stop, settled radio Move, settled radio Stop and settled waypoint edit, the release started 40/40 and the guard 0/40. A matching personal Move issued during a route gave a new plan mode at once. After 0.2 s the old signature could return, and the guard started 8/8. Scripted follow from a personal Move also allowed travel. These cases need a separate policy decision.

**Return.** Matched untouched subjects and 9 m real cover requests, 40 pairs per build. In each build 8/18 private points turned with the route and 6/14 route leaders kept the old point. All 80 soldiers per build responded to a subsequent direct order. Sixteen orders to teams or regrouped leaders across both builds split 16/16 after a self-follow return, compared with 0/16 untouched. Follow up with travel-only requests on eight roles. Count both a physical visit within 2.2 m before the edit and agreement with the control after it. No Stop or scripted release.

**Concealment.** In two native trials of Stop before ATTACK, all six subsequent direct or radio Moves emerged on target withdrawal. Zero of those six produced a group command event in the preceding three seconds of observation. Test matching conditions at the scheduled launch probe with both builds and compare with no cover task. Preserve negative controls where a different starting order never reappeared.

**Locality.** Four fresh server + HC round trips. The waypoint leader took the next edit on all eight transfers. In the same groups the private Move and Stop both disappeared eight times each. The server-only controls kept both. A private tracking value from the original owner surfaced again on reacquisition. In four more missions 64 direct or radio orders issued on replicas gave callbacks on the issuer and none on the owner. Requested coordinates were nevertheless visible in 15/16 remote Moves on idle actors at the first check. See the [human check](probes/movement_authority/manual.md) for ordinary squad and Zeus orders.

## Implications

Keep the launch gap, the release of hidden orders and the unexplained post-launch ATTACK losses as separate questions.

## Resume

Run the [isolated controls](probes/movement_authority/README.md) with the committed helper versions. Order, route, return, hidden launch, server and HC evidence checked. One failed HC repeat during fixture extraction was rejected and rerun with matching overlays. Next finish active ATTACK travel, observation cost and the synthesis. No registry or production edits.
