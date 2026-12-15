# Reactive cover during a mission MOVE

[Launch decision](../decision_roadmap.md#cover-launch) · [Investigation](../research/cover_policy.md) · 16 December 2026 · Investigator branch `codex/cover_policy_research`

## Decision before implementation

Which otherwise eligible detour should a soldier actually start, and what obligation should survive it? Recover useful protection for **both** members of an advancing pair while keeping the later mission turn or personal point. Keep a change only if the improvement survives physical travel and release. The maintainer owns any change to the compatible classes of mission. No release or integration here.

Start from `cfe279992dcd8304f523191efba15fa5abc588da` (B), including the first-issue guard and the pending long deadline. Compare directly with accepted v1.26 `9ad144b` (A). Pinned [launch history](cover_launch_integrity.md), [authority controls](../research/movement_authority.md#same-point-different-obligations), [earlier return](perceived_evidence/release.md), [timing experiment](perceived_evidence/movement.md#a-separate-loss-between-acceptance-and-travel), [return study](https://github.com/cedliang/bCombat/blob/071b799f2e088afce23f58eb31532bb439a78ee7/docs/research/cover_return.md) and coordinator review (`git show e0909fb3c4508e2aa3ea059fa3d5a8e1813b948c:docs/workpad/cover_launch.md` on the original host) are the starting evidence. The last two documents are off baseline.

### Audit

- Both historical builds chose and admitted cover on 17/17 challenged reactions. Twelve starts disappeared, six on alignment and six on the predicted return. These include deliberately conflicting orders. The old full run used a release-equivalent addon in different packaging.
- Verified 501 archive checksums. The release and merged overlap panels have 31 and 22 of 54 assignments with both screened and the group through the later turn. Partner travel or animation calls fell from 45 to 36. In the separate first-cue-during-separation exercise both lost 33/36 turns. A live journal also shows an attached return followed by a new isolated claim at the **same** point. No admission or cooldown adjustment alone repairs that sequence.
- [Admission and issue](../../addons/main/lib/task.sqf) compare the [same plan and active MOVE](../../addons/main/lib/predicates.sqf). A change in the only follower can flip the result. A leader moving first can turn a follower's slot into a personal-looking plan and trip [order_intact](../../addons/main/lib/movement.sqf). The [owner](../../addons/main/lib/owner.sqf) holds the prior point and optional route group. On release the executor follows self in the same AI group for a shared plan and can replay a private point otherwise. The same observable plan has opposite correct returns in real missions.
- Historical launchers have strict runtime pins. Preserve them. Use a temporary benchmark mission on the current harness, retaining the original return mission bytes for direct comparisons where possible. The old wait was a disposable variation. Reconstruct its semantics against the pending task in slot 7. Leave historical expectations visible, including policy conflicts.

## Isolated changes

| Arm | Choice, action and hand-back | Falsifying observation |
| --- | --- | --- |
| C, editable MOVE | For a self-led, non-player AI MOVE, LEADER PLANNED within 0.1 m of an active MOVE, let the route win even alone. Keep both parent checks, changes of alignment, order checks, nonzero point, same-group release, actual replacements and other restrictions. | Lost aligned personal, team or solo points are an explicit cost. A loss on a distinguishable order or a failure to turn after a clean shared return challenges the design. |
| D, owned absence | Treat a live local cover claim anchored to this actor as evidence for the missing follower. No persistent inference after release. Check the reverse case where a partner is promoted while the original leader detours. | No anchor on a later opportunity, an intervening personal order, a changed group or an expired claim. Report which route failures remain and which points the narrower exception saves. |
| E, pendings | Briefly yield in the existing scheduled launch for direct local followers with their own accepted, unissued cover task. Bound at 0.25 s, stop on change of handle or departure. Keep current admission and final checks. | Merely transfers the lost start to the leader, leaves hops unprotected, adds exposed delay or lets an order slip through. |
| F, combination | Only after measuring C, D and E. Compare the preferred return with and without waiting. Retain the other combination if the narrower boundary matters. | Little added protection for both members, lost turns, material delay or a simpler equally effective option. |
| G, one fresh comparison | Discard an incoming-fire proposal on a real MOVE edit. If still relevant, use one spendable opportunity after the plan catches up. Require the same authority, fresh perception, eligible pressure and budget. Keep the ordinary short charge and the long deadline only at issue. | No replans in time, stale action after withdrawal, a private replacement lost, duplicate event effects or repeated work with little protection. |
| Short hop control | Where plausible, use the existing standalone hop and normal braking without a new command. Test a useful pause, actual later turn and a paired private point. | No sustained shelter, snap-back or interruption failure ends this line. Leave any separate movement mechanism to its own study. |

Keep one [perceived comparison](../../addons/main/lib/utility.sqf) of Stay, Continue, Press, eligible destinations and eligible smoke via [evasive_cover](../../addons/main/lib/suppression.sqf). No fabricated event, score change, forced follower action, new group controller, persistent authorship history, general retry or timer refund. Keep task priority and current issuer. Any fresh opportunity must expire or be invalidated on new work or locality loss. Keep actual first-issue validation on native travel, [hops](../../addons/main/lib/hop.sqf) and fallback. Preserve restrictions, prior owned STOP, release, reservations, player orders, transfer and cleanup under the [current ownership rules](../command_ownership.md#21-inside-the-task-registry). No changes to contact, posture, ATTACK, recovery, formation refresh or public settings.

## Measurement plan

1. Use one worker first. Check the stock harness and compare B to each change separately. Start with overlap in both cue orders, first opportunity during separation, a route and matching team point, and the direct return reversals. Require actual stimuli. Keep invalid setups, misses and opposite obligations separate.
2. Challenge viable policies with two completed detours, private replacement between them, one follower left, acting leaders, true solos, reattachment and group change. Compare a real objective moving, advancing or being deleted or replaced, locks and stops, a settled replacement, an occupied or reserved spot, a lost threat and another change before issue. Observe ordinary walks, whole and opening hops, fallback, a short and an over-budget follower delay, cancellation and transfer.
3. Test unforced encounters, larger moving formations and town geometry. Include repeated pressure, a genuine lull and subsequent travel. Preserve the quieter stock observations alongside instrumented comparisons. No inference about player frequency from deliberately loaded lanes.
4. Pair by run, scenario, repeat and lane. Show all assignments first and matched opportunities separately. Count distinct worker missions, reverse labels and run the same build twice on the same fixture. Save actual commands, packed missions, mounted digests, logs, host samples and [analyzer reviews](../../tools/benchmark_analysis.md#standard-behaviour-review). Exclude a broken run as a whole. Keep diagnostics. Do not pool different observers or correlated soldiers as independent missions.
5. Record opportunities, perception, choices and search cost, admission and displacement, actual issue, approach, arrival, sustained protection, time exposed stationary, latency, observation and action during protection, later release and physical travel for every original member. Use continuous sampled screening for at least a second alongside independent displacement, current plan, parents and post-edit progress. Track losses of private orders and editable turns separately. A faster exposed walk or a stationary blind hold is insufficient evidence.
6. Keep playable configurations on independent branches. Run all [three tiers](../../tools/AGENTS.md), focused repeats and full stock A/B on a clean candidate. Capture baseline test failures before revising any intentional policy expectation. Human feel, UI orders, hosted play, Zeus and JIP remain manual. Leave the active roadmap, workpad and master alone.

## Handoff

Initial plan before addon changes. See the [investigation](../research/cover_policy.md) for the current evidence and next comparison.

### First checks and a narrower extension

On current gameplay both original route tests passed. Against the same unmodified expectations C failed the private-return test and the pending return panel. It started on all six return flips and took the later turn in the three editable histories. It lost the aligned private point on split, join and a settled equal replacement. D failed only the required refusal on the partner's own detour. It started, turned and matched the control roster there. E and G passed both tests. No harness script diagnostics in these checks.

In the first return panel C and D each turned 6/6 in the active separation case where their B controls turned 0/6. Each lost the opposite team point 3/3. E retained the underlying return error. Its pending wait can precede a leader refusal. Reversals, repetition and single-cue controls are needed before choosing a candidate.

**Additional experiment before combining.** In the archived encounter `ab1-bccb98f82330`, head worker 1, lane 2, the partner saved [7120,1670] as private at 19.042 s. The original leader claimed it as shared at 19.009 s. Check the opposite direction from D. Let an acting member count the nominal leader's *current* same-group shared cover claim for this same XY. Check both the resulting return and a true private replacement during that claim. End the exception immediately with the claim. No general inference from previous detours. Reject the extra code if it adds no material recovery over the simpler approaches.

### Competing starts after the wait

First three independent overlap missions per arm (`ab1-2774b0bbe45f` and `ab1-658d344ba083`). B → E removed partner refusals for a new order before launch (5 → 0 of 27), but partner losses marked order replaced rose from 6 to 15. Seven E partners had no observed travel or animation despite a claim. Leader return refusals increased from 6 to 10. Only 7 vs 13 pairs screened both and kept the turn, with the wait worse in both run orders. Keep the wait as a constituent, never as a standalone recommendation on these data.

**New hypothesis.** A direct hop takes control before animation but can leave a live formation destination underneath. It can still be interrupted by the leader's own departure. Test using the normal validated walk for the first leg of an AI follower's independently admitted reaction only while its direct leader is also leaving for cover. Leave snap hops, clearance, speed caps, the hop replacement test, player-led groups and the leader's choice unchanged. Compare this change alone, waiting alone, walking controls and the combined start on an eligible route. Discard it if requests increase without real protection or if it impairs useful ordinary hops. Also record the before and after plan at any real hop cancellation. Never waive the new-order check.

### A change after the engine replans

Initial G (`35692fb`) kept the short charge and allowed at most one new comparison 1.03–1.40 s after a real opener. Require a newly aligned shared route, original bullet window, fresh contact, positive pressure and a free owner. In `ab1-c884a042ce7a`, all five editable changes gained a new screened detour and obeyed. Under replacement occupancy and reservation the chosen spot moved 2 m. A later private Move elsewhere and an individual replacement at the new goal were left alone. **An array Move issued to the newly edited coordinates at +0.53 s was lost**. No acceptance of this version.

Test a second version that requires the next observed plan to be the new shared plan, then kills the opportunity on a further group command event. The event names no member. This deliberately gives up some fresh detours even for a sibling's command. Require actual followed turns, an individual replacement, opposite team outcome, independent first activation and only one spend. Abandon the opportunity if the plan has not settled, restrictions changed or the event window closed. Keep the working case where the new assignment requires a different wall.

### When to combine

The first walking-only timing challenge gave six of six partner screens in pairs with E but six leader return refusals. In the trio and six-person group, both cued soldiers started. In a direct hop (`ab1-f76872b5ef41`, head worker 1, synchronous lane 4), slot [4023.47,3988.52] became self-led [4020,4460] while the leader went to [4010.29,3966.18]. The first animation had not played. The order check worked. Changing the first travel mechanism is a separate test from changing eligibility. A later audit found two snapshot mismatches of about 0.78 m in a different lane of that same run. Treat that entire batch as calibration. The revised fixture samples positions together and moves the second cue later to observe a completed release.

Now combine E separately with D and C. Require improvement in simultaneous starts and subsequent obligations over the constituent builds. Compare conditional walking against the same return and wait without that intervention before choosing a playable branch. Check the repeated private order and acting partner separately from a split during startup. Keep replan independent.

### Does a new order leave a local sign during the absence?

The historical collisions do not make every new command invisible. A MOVE replacing a waypoint plan may produce another local group MOVE event with no intervening clear. The group event lacks a subject. Inspect it inside the gap between real detours, including controls with an ordinary sibling movement and an existing hand-back. Record both formation parents, current plan and live claims for each member. If there is a repeatable edge, test invalidating the loan of the relationship only for a live claim. Require a paired route, individual and spectator control. Do not keep group history past a claim or infer a private order from missing events. This is an extra observer and remains separate from the uninstrumented comparisons.

### First joint starts

With the one-cue paired lanes, B vs E in walking mode changed partner protection from 10/12 to 12/12 and leader protection from 2/12 to 0/12. In the separate B vs DE comparison with normal movement, 5/12 vs 11/12 pairs reached both selected detours with sustained screening and completed the later turn. Before deciding whether to retain the wait, compare D vs DE, D vs D with conditional walking alone (DH) and DH vs the same movement with the wait. The same-build pair had 3/12 vs 5/12 in the normal case. The scheduling effect is large enough to require repeated missions.

### Preserve only the last observed relationship

In the first callback probe (`ab1-baace6aa52a1`, head), the two clean departures at +26.13 s had no MOVE event between native departure and the next leader cue. A real Move of the leader to the active XY at +28.02 s did. In the opposite direction the promoted partner received a matching personal point at +2.06 s, also accompanied by a MOVE. Neither transition needed a NO CMD event. The signal is local and has no subject. It cannot settle the earlier history of a team point.

**D3.** Test one current, local peer and one matching route XY on the departing actor's existing movement claim. At issue require the actual parent when the follower leaves, or exactly one direct follower still attached when the nominal leader leaves. In the latter direction require the existing shared plan as well. Bind it to this group and this claim. Drop it on a later group MOVE after the issue frame, including an innocent sibling move. Never infer meaning from a previous return. Check matching replacements in both directions, group departure, later separation with no peer, repeated pressure and the original team point. Measure false losses alongside point recovery. Drop this extension if its additional checks lose ordinary useful results. The claim's own release, force cleanup or transfer must remove all extra evidence.

### Separating the second decision from a fresh override

The two ordinary away lanes in the first D vs B pass (`ab1-5ced0496e996`) still had a direct relationship on D at the second cue despite a live anchor. The individual replacement lane was genuinely separate. D lost the new personal Move where B kept the actor on the point. Record both observations. Repeat with hops off and keep every position sample after +26 s. A second departure must follow a completed release. Compare controls with no second cue. The acting soldier panel must distinguish initially attached members from those already promoted through an external Stop.

G2 vetoed the intervening team point at about +0.5 seconds. Now force the real replacement in the second scheduled probe, before its final issue check. Give controls the same interventions at +1.6 seconds if no second probe runs. Record the actual timing. Separate equal team and individual placements from a distinct replacement, new restriction and new objective, and require the launch guard through the second issue. Restore smoke availability and remove it completely in separate controls. Removing just one magazine class left a smoke alternative in the earlier trial, so do not count that as a missing option.

### Leave the original move underneath a completed short hop

On the standalone control, 12/12 personal and 12/12 editable points survived a short angled hop. All 24 arrived and spent at least one second near the screened destination. None rested there for a second after the engine resumed. Median stationary duration was about 0.9 s. Late Move, Stop and mid-hop waypoint edit each worked 4/4. Two unassisted route controls failed the travel criterion. This is encouraging for a very short diversion but does not establish useful held protection.

**W, short hop without STOP.** Test the real executor narrowly. For a whole direct hop into the chosen shelter, require an unreplaced self-led AI MOVE matching the active MOVE with no current formation dependants, no borrowed previous hold, no native leg and no anchor. On arrival leave the underlying command untouched. Release the movement claim and reservation, end the travel task normally and retain the full cooldown. Compare actual retained shelter, interruption, later participation and mission outcome with B. Do not relax admission, skip the first-issue check, or add a speed lock to simulate holding. Abandon this option if too few real cases qualify or if the brief diversion leaves soldiers exposed. A longer form of native command preservation would need a separate study.

### The renewed task still has a scheduler gap

In `ab1-36a631e5e187` (closing, both worker pairs), G2 lost the equal team Move submitted **inside the second scheduled probe**. It protected individual equal and distinct Moves, Stop, locks, takeover marker, protected area and another waypoint edit. The two team cases were also aligned after settling. There was no interval guard once the new choice dispatched. The original comparison had no second launch, and all its controls received the actual change at +1.6 s. Keep G2 as a failed alternative.

**G3.** Bind the already-confirmed command watch to exactly the new pending task and the original opening window. Continue withdrawing on group commands. Enforce its expiry and evidence through the renewed first issue, still running every original check. Release the watch on issue, veto, removal, replacement or locality loss. No third decision. Repeat second-window cases and the earlier edited route, including the stock 17-case comparison. A simpler refusal wins if the bounded extra work does not recover real ordinary routes safely.

### Distinguish the first native callback

D3 missed ordinary walks in `ab1-5a7b7b90f19b`. In the earlier event trace `ab1-baace6aa52a1`, second lane 0, head, the follower claimed and issued on frame 999. The MOVE callback followed on **frame 1000**, still at +26.13 s. In the opposite direction the leader issued on frame 214 with the event on 215. A pure departure-frame test throws away the relationship on a normal departure. Keep that build for comparison and stop widening it.

D4 may consume **one** next-frame MOVE event only when the actor that owns this claim has actually issued a native leg to precisely its now visible planned destination. Any other MOVE still withdraws the evidence. Test a fresh personal command after the gap in both directions and preserve the original team collision as a separate cost.

### What the movement plan actually did when the waypoint changed

G3 deliberately keeps the original shared-plan restriction. That excludes the real solo edit and the three aligned or newly aligned point cases on the historical shelter panel. An edit offers more evidence than a static snapshot. Test a single additional convention **only during that same short-lived opportunity**.

**G4.** Remember the actual active MOVE XY at the opener and stop if that objective did not change. Compare the order's original and next-frame settled plan. If the soldier's XY followed the changed goal, try the editable return, including an otherwise eligible solo. If it stayed at its original XY while the waypoint moved away from or onto that point, try the point return. Use only a current self-led AI MOVE, coherent group, the same settled plan again before comparison, the same deadline and all G3 checks. Never infer anything from a previous completed detour. A third point, another command, new task or a restriction voids the offer. Test actual individual and team obligation, membership, settlement races and the effect on partners. Reject this widening if it mistakes a replacement, loses personal travel or produces an uncontrolled Stop. Keep the narrower build independently playable.

### Combining a current peer with pending followers

In the first walking control `ab1-8d82f7ced94e`, D4 recovered all three promoted partners' editable turns from zero and kept both promoted partners' equal personal orders. It still missed prior private points in the other direction after reattachment. No rule here follows an actor beyond a claim. The corresponding starts on D vs E with and without native first travel need a direct comparison. In `ab1-ebfaab3f3249` the conditional walk improved paired success with normal movement from 7 to 11 of 12. In `ab1-669fc0d22cf8` under broad precedence the result was 7 to 12 of 12. Both pairs need comparison under repeated cues. Try D4 with those same two launch changes. Keep the plain D and C alternatives.

A longer control will check each original city and field member at 20 s and again at 62 s after the turn. The short urban control `ab1-da8849f22f23` gave just one complete group in sixteen on identical gameplay. Keep this design separate from the short one. The original city pilot lost the tail of a long roster row and is excluded. Only buffered output changed in the replacement control.

G3 kept 36/36 group obligations with actual interventions in every renewed probe in the first closing comparison. In the first ordinary edit pass it retained all five newly settled eligible starts and holds. Check another boundary before considering adoption. Settle a new private or team Move in the **first** scheduled probe following the edit. An actor already pointing at the new waypoint when a stale task wakes is a weaker witness than an actual observed change.

### Restrict the origin of a fresh comparison

In the settled probe `ab1-cccb209775a3`, G3 lost all four matching team orders. Revision lane 3, head worker 1, shows MOVE at the edited XY and two members by +0.33 s. The first veto was **new order before launch**. Reopening that case turned a real point into a route. Do not recommend this handling of a replaced order.

**G5.** Even if a new movement destination happens to be the active waypoint, no reconsideration after an order change. Require the actual waypoint alignment veto with the original order still intact. Check that the actor is still leading the same size class of formation (one vs more than one), so a settled same-point personal replacement with a simultaneous loss of followers cannot be a reason to reconsider. Retain the bounded checks, actual second issue and original window. Measure how many true edits no longer qualify. Distinguish travel to the point by every member from the stronger roster test when a team splits.

### A point can survive for each member and still split the formation

In `ab1-fec3b9914aca`, G4 lost 4/4 matching private replacements and all four simultaneous team orders. The team and gain controls with an earlier point also deserve attention. The leader and partner each kept the intended point, but the two were now leading themselves separately. In the delayed private lane, worker 4, the existing point lost out after order replacement during the detour. Record the outcome for every member separately from restored group membership.

**G6.** An observed change is more useful than an observed absence of change. Require the original self-led AI plan still to match its admitted XY at the veto, the original waypoint to have moved away, and an actual new matching plan on the next frame and again at the decision and renewed issue. No new choice for a settled replacement or an unmoved point. Permit a solo on the same evidence. Test this narrower rule in the original 17 and the edit and command panels. Preserve the costs of missing a fully settled route. Do not apply this change to ordinary detours without a real edit.

### Qualification target

Prepare a clean, independently buildable version of the D4, E and H comparison, with one further guard. The peer evidence must name the same nominal leader as well as the same actor and group. A new commander must not inherit it. Check the direct peer at departure, same-group release and cancellation, superseding personal point and ordinary orders, actual arrival on the former duo refusal, steady HC and transfer. Use the bounded wait helper only for scheduled cover. Never follow a replaced handle or command a peer. Keep the unchanged tests on the prototype pins and an affirmative test on the qualification branch. Keep any reconsideration on a separate branch. The comparison data, including the benefit of each start change, still govern which build to recommend.

### Second qualification build

G6 reached 4/5 ordinary edited opportunities in `ab1-82afe653a9cf` and kept all 36 group outcomes. All 36 settled cases retained their obligations without a new comparison. Both repeats of all nine intrusions in the new probe vetoed the movement. The wider G5 restored some already-private detours but separated the team controls while both members obeyed.

Put G6 on a separate child of the paired-start candidate. Preserve the first build as the direct comparator. Keep the timer and fresh situation in the suppression response, the issue guard in the existing task and command invalidation in the existing watcher. Share the freshness checks between the delayed decision and issue. Recheck current occupancy and reservations excluding the actor's own at renewed issue. Carry no pending evidence beyond issue, veto or locality loss. Add steady HC coverage and retain the previous transfer and command tests. Measure whether three possible recovered shelters on the original panel justify the extra lifecycle.

### Interpreting the implementation pins

The [launcher](../research/probes/cover_policy/run.py) resolves full revisions. [Mounted digests](../research/probes/cover_policy/pins.json) distinguish each mod directory from its addon. Obtain the branch tips under `codex/cover_policy_*`. An earlier constituent can be checked out by its SHA through the named branch. All are relative to `cfe2799` except for the accepted release.

| Arm | Commit | Change isolated by that arm |
| --- | --- | --- |
| A / B | `9ad144b` / `cfe2799` | Accepted release and development control |
| C | `9706c7f` | Aligned self-led AI plan returns to the editable route |
| D | `5b0e2b6` | Count an anchored local follower currently in cover |
| D2 | `a29be1b` | Also use the original leader's live claim for a promoted member |
| D3 / D4 | `7f814b4` / `d62cf54` | Single named relationship and command withdrawal, then the correction for the next-frame native callback |
| E / H | `0f8765f` / `aae1349` | Pending wait and conditional first native leg separately |
| DE / DH / DEH | `0d9559e` / `b57290a` / `26ed56a` | Two-way and three-way combinations with the anchored follower |
| CE / CEH | `0abc759` / `209dfd3` | The broad alternative with each successive launch change |
| D4EH | `9d78056` | Current peer plus both start changes, before the play branch's nominal leader guard |
| W | `aa1beea` | No STOP on successful isolated whole-hop arrivals if the original plan still stands |
| G / G2 | `35692fb` / `c095cd5` | A single opportunity after an edit, then a watch once the plan catches up |
| G3 / G4 | `c858b1a` / `feb66bd` | Watch through renewed issue, then classify changed and unchanged points |
| G5 / G6 | `51faf9a` / `0ba5f8f` | Require an intact first order, then require the plan actually to follow the changed objective as well |
| G7 | `1ad24e7` | Watch the actual sequence of command changes immediately on veto |
| F / FP | `ad2395d` / `cd585c3` | Named peer, wait and first-leg choice with a nominal leader check, then delayed confirmation of an empty native plan |
| FG / FG8 | `ff00344` / `7013178` | F with the veto watch, then confirm a replanned MOVE after 0.12 s |
| L / L2 | `5bc57ee` / `9f400c4` | Clean up the listener on loss of the last local soldier, then distinguish group transfer latency in the new test |
| Pair | `cc3d578` | Confirmed peer and both launch changes with L2 |
| Turn / Turn2 | `d4a7cb1` / `ddf69b6` | Pair with one fresh comparison after a confirmed edit. Identical addon. Run the new test last in Turn2 |
| NoWait / OrdinaryHop | `fcee074` / `6b3029e` | Pair gameplay without the wait, or with the original hop choice. Both use the baseline harness |
| Link | `506f571` | Allow the current claim of a promoted partner to carry one reciprocal relationship in a pair |
| Linked | `58118df` | Same Link addon with regression and player notes. Both are rejected after the same-pass rejoin test |
| Bound | `fa229cc` | Clear the named relationship at the actual group departure |

### Qualification notes

The unchanged launch panel at `cfe2799` requires refusal when the only follower starts another cover task. On the playable narrow rule that single `duoCover` case must launch unscheduled, reach cover, return without a point replay, make over 10 m progress and match both parents of the untouched control. The other five change-of-relationship refusals and all waypoint, private and player-order controls still apply. The original tests and failures remain in the archive and at the earlier pins.

The new timing test at `178ddad` and `4377b18` initially expected an interrupted leader to be west of X = 1699 two seconds after the two admissions. That assertion failed on the dedicated server and HC. The corrected test logs that checkpoint, requires the precise replacement plan there and then requires both crossing the same coordinate and over 10 m approach from the intervention on that plan within a further 10 seconds. In the first ten dedicated repeats only five passed the original two-second location check. The actors began at X = 1701.19–1701.49. All ten were on the west plan and measured over 10 m of progress 3.555–4.151 s from the replacement. Gameplay PBOs were unchanged in both branches. The [ownership inventory](../command_ownership.md) on the research branch remains the baseline inventory. See the candidate revisions for each change to tests, command documentation and player notes.

### Checks between the two launches

The ten-repeat waypoint controls on the first play build occasionally reached the normal validated walk in a lane requiring the whole or opening hop. The untouched control, and the second play build in the first repeat, passed. Preserve all assertions. Inspect the probe, hop startup answer, active stride and command history under the same worker budget using an isolated observer. Check for work before the first probe that may delay an otherwise independent actor and compare a lower-contention run.

One time boundary remains under-observed in the renewed comparison. A matching mission Move can arrive **after an actual veto but before confirmation**. Give both sides an identical intervention at the return of the original failed launch, and separately on the following frame. Include a matching point for a solo, a team and an individual, a distinct personal point, the old point, Stop, a movement lock and unchanged route controls. Log group callbacks to distinguish actual command signals from the changed plan. Preserve each actor's private or group goal. If the game supplies a visible change before confirmation, withdraw the opportunity there as well. Reject a renewal that reinterprets such a change. Keep the original settlement and late-probe cases.

### Start watching at the actual cancellation

In `ab1-79ae0173e932` the first post-veto probe exposed a lost matching solo Move on G6. In the second `revision` assignment for lane 4 the mission intervened in frame 217 after the veto. The actor still showed MOVE but switched immediately to DoNotPlan. A NO CMD event still showed that combination, followed by **two** MOVE callbacks in 218. The actor took the next turn instead of keeping the new point. In the unchanged solo the NO CMD callback observed an empty command and the intact old plan, then one MOVE callback to the changed waypoint. The identical personal command a frame later stayed protected in both repetitions. A clean run of the existing tests is insufficient.

**G7.** Install the existing local watcher at the original alignment veto. Require a clear of this actor's command with the same old plan, then one new MOVE corresponding to the changed waypoint. Any missing, conflicting or extra transition withdraws this opportunity. Check the real plan on the next frame and at the later comparison and renewed issue as before. No retained history. Compare with G6 on the new panel and on positive edits, including advance and replacement. If normal edits also fail to leave this evidence, prefer a narrower offer over an unjustified replay.

### Live ownership transfer

The existing suite transfers a pending cover start, a move, a hold and a hop. It also exercises the command handler on HC and starts both comparison branches under steady HC ownership. Its deferred-comparison cleanup check seeds a local token directly. The active movement transfer uses a stationary leader without an editable route.

Use an additional disposable HC fixture against the same candidate bytes. Transfer a paired route during a hold carrying the actual peer relationship. On the reconsideration branch also transfer an actual renewed task paused in its second scheduled probe. Use the existing transfer test's extended hold and probe pause to keep the target phases alive long enough for the engine handover. Record which phase actually survived to transfer. Require the old machine to discard its state and the new machine to receive no stale permission. Compare untreated actors, later mission progress and the return of locality. No manual intervention in addon cleanup. Keep these artificial delays separate from timing and gameplay measurements.

### Connect repeated pressure to the same physical result

The unmodified return study supplies essential direct comparisons. Its one-second chest screen can occur on ordinary mission travel. Its focused approach measure can also omit a useful first leg that started before the second cue. Keep those original results. On a separate mission take the same starts, repeated pressure and unforced encounters from the archived source, with the newer cadence and position, approach, screen and later travel checks applied to each original actor. Score from the opening reaction and through enemy withdrawal. Preserve the time of the first leader cue during separation. Track waiting while exposed, action after screening, group turns and private points. Do not mix these extra observations into the historical screen counts. Compare changes under both observers and report where they disagree.

The first strict cancellation watch (`1ad24e7`) kept 54/54 group obligations with 12/12 actual screened detours in the unchanged route lanes. In direct comparison with the previous watch it kept both immediate solo replacements that the previous watch lost. In the first full late-intervention comparison, 17 of 18 placements actually reached the renewed probe. One had already settled before the original launch and received the fallback intervention. Retain that difference. The second play branch now includes this stricter rule and two cancellation-frame regressions with later progress checks.

### Distinguish an order loss from a slow group member

On the first real transfer the held leader at `ad2395d` already lacked the peer relationship. It cannot establish cleanup of that evidence. Both recipients missed the 20-second group turn check, then took independent new Moves. Keep this failed setup and the untouched twin. Compare the same transfer on B. To test a live relationship, let the direct follower hold while the mission pauses the leaders of both groups with identical local speed caps. Observe the group callbacks, the last local peer, 20 and 62 seconds of subsequent route travel, explicit individual orders and the return transfer. Keep any adverse outcome visible even if the local state was correctly cleared.

The initial reconsideration play build at `00825d6` passed the new cancellation-frame test that failed at `fe6a482`. The first repeat series still failed two workers in different tests. One used native travel instead of the required hop. The other missed the ten-second progress test for the additional point replacements. The diagnostic copy `6049fc0` retained that deadline. In repeat 8, dedicated worker 2, both parents and the leader plan were correct for all three actors at 10.039 s. The solo and group leader had gained 17.00 and 17.66 m, the follower 9.26 m. At 13.36 s the follower had gained 10.50 m.

One other diagnostic repeat failed a new assertion that the first animated stride or native issue had occurred inside the renewal window. This observer records `hop_play`, after the unscheduled hop acceptance and the initial turn. In prior direct measurements, `1.227 → 1.426` and `1.329 → 1.461` s separated an on-time claim from a later animation. The duration of that specific failing repeat is unknown. Log both measurements. Require the unscheduled walk issue or accepted hop inside the original window. Require the native issue in that call or the observed stride within normal hop startup and real approach for every successful launch. Check expiry during a stalled renewed probe too. For the new fixed-point exercise, record whether the original ten-second test passed, require the exact plan and both parents there, and apply the existing benchmark's 20-second travel window. The historical suite's deadlines and actual stride assertions stay intact.

The initial full run on `00825d6` also failed the unchanged search-lifetime test. Ten isolated copies passed. [The earlier diagnostic](../research/attack_launch.md#validation) reproduced a clock-rounding case on older gameplay. The failing age here is unknown. Leave pursuit and its test unchanged.

### When the native destination is still empty

The new follower transfer fixture exposed a specific failure of the temporary relationship. In `checks/transfer/follower.rpt` the actor started a real native leg in frame 65842. At 65843 it had MOVE but the destination mode was still DoNotPlan. The active peer rule withdrew its evidence. On arrival the actor had the real intended point. Both actors followed the edited objective at 20 and 62 s after transfer and then obeyed individual Moves, but this was another missed setup for transferring a live peer. Preserve it. Require an actual hop for a second attempt at transferring the evidence through a hold. The native observer may still encounter this issue during normal gameplay.

Measure the same real callback on one and nine pairs. Retain the plan at the event, on the next frame and after a short interval, the named relationship and the next reaction. Check whether losing the follower in this interval costs a later detour or mission order before considering further code. Any ambiguity should expire with the claim. No new timeout should let an order through based solely on a missing destination.

### Clock and process controls

In the first nine-pair instrumented missions, all 41 named relationships at a native departure saw a matching plan on the next frame. The median frame times at claim were 30–37 ms. The high-rate HC transfer could show an empty plan at the callback. A later hop transfer carried a real relationship to the hold but lost it before transfer. The renewed comparison failed to confirm and the old owner's combined cleanup assertion failed. All six actors took both later orders on HC. Trace the states separately. Move the fixture's leader caps before the initial march so the lead stays within the hold radius. Compare the normal harness rate limit with a 50 FPS server launch limit. The HC client command line stays unchanged. Keep the command line difference explicit and separate from all qualification runs.

A full fresh suite passed on the reconsideration branch but all ten one-shard sets failed. The server usually missed confirmation of the revised plan. An untouched radius control also missed the expected travel distance. Compare a clean development control, a fresh server with and without an HC, and the same order of cases. Record the exact visible data at the event and on the next frame. Do not change a permission or a historical assertion to force the result.

### Confirmation time instead of a single renderer frame

The dedicated side of `checks/probe_frames/first.rpt` vetoed the old turn with its original point at 13.348 s (frame 9874). Confirmation was attempted at 13.352 s with the same original command, before NO CMD and the genuine new MOVE at 13.362 s (9878–9879). The solo lost its confirmation in the same interval. A real matching personal replacement instead emitted MOVE on 9876 and invalidated the observation. The ordinary benchmark missions had much longer frame intervals even with one pair. Treat command ordering and elapsed time as distinct inputs.

**G8** on the second play build. Keep the watcher immediately active. Check the exact same clear of the old plan and the single matching new MOVE at +0.12 s after the veto instead of on the next frame. Keep the original evidence and absolute decision and issue deadlines. Evaluate against the fast server plus the earlier edited, late, settled and immediate replacement controls. Any extra command still cancels.

**One separate peer refinement** on the first play build. If the only next-frame MOVE after an issued native leg still shows DoNotPlan with empty XY, mark the peer unavailable. Confirm that very same claim once at +0.12 s only if the intended destination is then actually visible. A second command, replacement, locality loss or an unconfirmed destination must never count as the missing follower. No new cover proposal or second travel mechanism. Measure the original pending pair and later encounter cases separately. Compare code cost and practical effect before retaining. Keep the previous branches for exact comparisons.

The untouched radius twin in the first trace was already about 51 m east of its original X before the turn. In the next 14 s it ran a further 62.5 m north despite reporting the correct west plan and no local speed, MOVE or PATH lock. Track this as a separate fixture problem. It does not explain the command confirmation sequence.

### Group ownership can change after the unit

The supplementary 50 FPS check `checks/transfer/tracked50.rpt` isolated the outstanding cleanup condition. Member 4 lost its task, permission, movement claim and reservation. The group was now remote, but the old server still had watcher 1 at receipt, six seconds later and on return. That marker can prevent installing a fresh observer. All six actors on the HC nevertheless followed the edited route and the later personal orders. The paired hold ended during the staggered transfer and the solo had declined the second comparison. Those phases need a separate successful transfer. No command should be issued to influence the result of locality cleanup.

Register the same watcher on the existing real solo pending-transfer test and observe the unit, group and other members inside Local. Keep an untouched travelling control. If the old owner sees a still-local group after its final actor leaves, remove the watcher there too. Preserve the handler whenever another member remains local and the group is still owned. Check loss, reacquisition and actual later command handling. Keep the change independently reviewable, then test a combined build only after the isolated result.

In the supplemental exercise, observe the actor and anchor throughout the handover. The server-side cap need not apply on the receiving client. Arrange an equivalent mission pause of both leaders on that client just until their respective partners arrive, restoring each leader's actual prior value. Check native plans without any assistance thereafter. Confirm a real personal sight before the original incoming event and log eligibility at the subsequent check. Keep all earlier failures.

### The partner can return before the second cue

In `separate_BD4`, second lane 3, the partner accepted a real walk at +26.227 s, separated, received no personal order and held at +29.258 s. Its original leader was already too far away. It released and rejoined in the same tick, before the planned leader cue at +30 s. The leader had received a matching individual point in the gap. Neither actor satisfied the separate final obligations. This is a real outcome but the leader no longer had a partner claim to consult.

Keep that exercise and add a shorter gap. Preserve the first detour, release, +26 s follower cue, later reattachment control and final travel. In independent missions move the intervention to +27 s and the second cue to +27.65 s. Record actual departure and continuing responsibility for the follower, both parents, the identity of the carried peer where available, and the active route before and after intervention. Include a paired control with no second leader cue. First report all assignments. Then restrict to both builds having made an earlier shared return with the same plan and a currently separated partner still on its issued walk or hold. Distinguish the actual private subject's progress from the partner's competing obligation. A returned follower or a changed group cannot support the same inference.

### Native movement result

`borrow_BW2`, `borrow_WB`, `borrow_BW3` contain 13 releases that kept the native command in place across 12 leader assignments. Only one of the 12 first-opportunity editable lanes during separation reached that branch. Complete turns rose from 0 to 3 of 12 in those lanes, so the three cannot all be credited to avoiding a STOP. Both builds kept 6/6 matching team points. In overlap, the group kept the turn in 14/18 on both, with both screened as well in 8 on B and 6 on W.

The 11 editable assignments where W used this release had 6 to 9 complete turns and 8.42 to 5.22 s of mean leader screening. In the three live assignments among them the screen instead rose from 6.00 to 9.93 s. These subsets are conditional on W's action. Across all 18 live assignments leader screens were 4/18 on either side, mean screen 4.44 to 2.90 s, total shots 317 to 354. The short hop can preserve a command. It is too rare here and release is too prompt to use as a general replacement for a held detour. The earlier excluded `borrow_BW` had an inconsistent position sample.

### Isolate three fast-server effects

All three solo losses in the new `430acf0` test on the unchanged baseline addon saw a remote unit, local group, zero remaining local members and watcher 0. All three still had it on reacquisition. Each failed the new cleanup assertion alone. The later actual event counts agreed. Test the small change `5bc57ee` separately on the same setup. The group event handler still stays installed for other local members, without an extra timer.

At `7013178` all three fast-server repetitions of the peer, pending follower and reconsideration cases passed. The nine expected renewed moves were issued within the original window. Both repetitions of reconsideration followed by the earlier waypoint panel still failed the untouched radius control. Both also passed the reconsideration assertions. The earlier partner tests followed by the waypoint panel, without reconsideration, preserved that control on both `ad2395d` and `cd585c3`. Move only the new reconsideration exercises in the two western columns farther east. Keep relative geometry, timing, order of tests and all assertions. The cause of the control actor's path change is unconfirmed.

Separately, `duoCover` failed to launch on both fast-server runs at `ad2395d`, on 6/10 previous combined runs and on one of the two latest runs at `7013178`. The version with a single 0.12 s confirmation of an unsettled peer passed all three early runs. Record the actual command, native destination, claim and relationship in the callback and again at the unchanged +0.20 s check on both versions. Keep the conditions for lending the relationship as strict as in the prior plan. Check genuine later Moves on the two-detour panel. Confirm on the final build without the observer before drawing a conclusion.

### Candidate assembly

`fa1cbc0` and `29001bb` add the same observer to the original pair and the version that suspends an empty plan respectively. Addon hashes equal `ad2395d` and `cd585c3`. Two of four originals saw DoNotPlan on the one next-frame MOVE. Both dropped the peer. Both had the correct plan by launch, but both declined. The other two launched. The new version saw the empty plan once in four, suspended it and confirmed the actual issued destination in time. All four launched. `traced_peer` also observed the empty plan and carried the confirmed evidence to transfer. Both members and two controls followed both orders. In `traced8`, a held peer and a genuinely reconsidered task survived to transfer together. All six original actors followed both subsequent orders. The solo watcher on the old owner was the only remaining failure.

Prepare two clean branches with the independent watcher fix, subject to its standalone verification. **Pair** combines the confirmed, live relationship with the bounded wait and the conditional native first leg. Add negative tests of the suspended state and a callback delivered after a replacement. **Turn** adds only the one new comparison on evidence of a changed plan, with immediate command monitoring and the short confirmation interval. Keep the first charge, absolute deadline, genuine command tests and stalled probe. Verify both on the normal suite, ten focused copies, the higher rate, actual transfers and the original benchmark suite. Compare with B, with each other and with the accepted and simpler alternatives. Retain a component only if its contribution stands up in the separated measurements.

Give the maintainer a small, optional single-player observation mission alongside the exact unsigned builds. Include paired independent cues in either order, a normal encounter and a direction change after withdrawal. A spectator can observe who actually moves, how long they wait and who takes the turn. Keep this separate from the scored missions and the addon. Check the scene logic on a server. The client view, timing in a human game and the manual release matrix remain human work.

### Time the watcher separately from the transfer

On the corrected watcher, `watch_fixed/first` had four returning actors with no stale listener marker. Three failed both new timing assertions. The new test asks for marker removal **and** a remote group within four seconds after the pending script stops. It then asks for the returned group within five seconds of local unit readiness. The existing test gives the initial unit 30 seconds and returning units 15 seconds. Observe the marker itself immediately and at the original bounds. Record the actual time to each group transition and whether the final unit still belongs to that group. Keep the earlier assertions in this trace. A group delay cannot excuse a listener still registered on the old owner. The real later Move must reach exactly one fresh listener. Preserve the untouched unit, all original timings and real handover conditions.

The independent full run on `5bc57ee` failed only the added timing checks (69/70). The timed copy `ebb7ed4` found the marker gone at the very first observation after unit loss on **all four** workers. The group was still local with zero local members. It became remote after 2.604, 2.653, 7.363 and 4.703 s. The return took 6.656, 2.601, 6.853 and 6.756 s after the corresponding units were ready. All eight transitions retained group identity. Keep the four- and five-second observations in the new test. Require the marker gone immediately on unit loss and still absent through return. Independently require the same group to complete the transfer within 30 s outward and 15 s back, followed by the same real Move test. This changes only the new test. The original assertions at `cfe2799` and the gameplay bytes at `758ff1d`, `8e6bc78` and `5bc57ee` stay unchanged.

### When the first return happens during the other detour

The original live comparison `wave_B_F` had one F leader miss. The more detailed `closeup_B_F` had three. All four included a self-follow and a later point replay at the same XY. In the original, the partner continued from an anchored hold to a further detour while already detached. In the closer view, one promoted partner carried the same shared XY, one continued an anchored trip and one had already released. A fresh direct relationship at **departure** cannot recover all of those. No change to the native ATTACK handling is proposed.

Isolate the earlier release inside an already active partner detour. Place the partner's cue after the leader departs, around +10 s. Record the actual first return, native command sequence, partner's anchor or shared claim and its lifetime. Try the next decision shortly after the return and after a longer interval. Include a genuine equal personal point immediately after the command, a frame later and after settlement, a distinct point, a team command, a group change and no-second-cue controls. Preserve every missed setup. Compare the eligible anchor alone, the current named relationship and coordinate precedence. Only consider another bounded implementation if the event evidence and ordinary losses justify it. It must stop at the current partner claim, withdraw on observed replacements and avoid any general memory of past waypoint authorship.

### Rehearse the new wall exercise after the movement controls

Moving the western column of the new test from X = 900 to X = 4250 removed the repeated radius failure. At `d4a7cb1` another route showed a problem. On dedicated repeat 5 and HC repeats 5 and 6 the unchanged `hopClear` actor near X = 4670 performed the hop and returned with self-follow. Its progress after the turn was +0.23, −9.55 and −10.88 m. The untouched twins progressed 60.19, 57.77 and 59.77 m. The earlier radius control near X = 1280 also ran roughly 400 m east of the previous column. A geometry or test order effect is plausible. Its engine cause is unconfirmed.

Hold the exact walls, cases and assertions fixed. Register **only the new reconsideration exercise** last, after the old travelling actors on both machines. This also gives the same waypoint predecessors as Pair in the one-shard test. Compare the unmodified baseline, both candidate orders, ten one-shard repetitions and the normal sharded suite. Preserve the separate missed hop starts. In Pair repeat 4 the HC took a native walk instead of the opening hop with 18.62 m approach and 54.34 m later travel. This is still a failed hop assertion. In an earlier diagnostic `probe_f/probe`, worker 2 repeat 5, the actual answer was stale plan. At return to the observer that actor was 2.02 m from the probe's origin. No causal assignment to every missed hop, and no weakening of the staleness guard.

### Does the delay still help on the final peer rule?

The anchored rule with a conditional first walk, DH, already obtained 11/12 joint successes in the first comparison to DEH's 10/12 under ordinary hop settings. Adding the wait instead raised the short-delay result from 1/6 to 5/6 and the native-walk result from 9/12 to 12/12. With the longer delay both admitted leaders still launched but the second member frequently missed out. Reverse the comparison. Record actual use of the conditional walk from the existing movement reason.

One feature can change how often the other is relevant. Compare **NoWait**, the Pair addon without the wait, and **OrdinaryHop**, Pair with the normal hop choice, separately against Pair. Keep the exact peer lifetime, watcher fix, first-issue and cooldown code. No change to the native fallback, movement restrictions or any scores. These are subtraction experiments on the baseline harness. Use independent single cues, reversed pairs, repeated pressure, ordinary contact and already delayed followers. A deliberately paused follower alone cannot establish how frequently the delay matters.

### Launch components on the anchored rule

The following are full assignments from four worker pairs per comparison per scenario, half with each build first. In the six two-member lanes per worker both get a single cue. Both must spend a continuous second screened after travelling towards their actual destinations. Both must satisfy the later order. The two delay columns use the same group outcome with only three or two lanes per worker. They include assigned interventions even if the partner lost permission before the pause. Each row has its own independently run control.

| Change | Ordinary, 24 | Hops off, 24 | Brief pause, 12 | Over budget, 8 |
| --- | --- | --- | --- | --- |
| B → E, wait alone | 7 → 8 | 0 → 0 | 5 → 4 | 5 → 2 |
| DH → DEH, add wait with an anchored return and conditional walk | 21 → 22 | 19 → 22 | 3 → 10 | 2 → 3 |
| DE → DEH, add conditional walk with an anchored return and wait | 16 → 23 | 24 → 22 | 8 → 12 | 1 → 6 |
| B → DEH | 10 → 22 | 0 → 22 | 5 → 12 | 5 → 2 |

The standalone wait changed ordinary leader screens from 18 to 12 and partner screens from 13 to 19. Requiring two recorded arrivals as well left just 6 joint successes on each. With hops off the leader went from 5 to 1 and partner from 19 to 24. The failure changed hands. Simply restoring the old wait in this executor is a poor bet.

With the anchored rule and conditional walk, adding the wait produced ordinary joint changes of −1 and +2 across orders. During the brief pause it produced +4 and +3 and eliminated nine requests with no first issue. Mean exposure in that panel fell from 8.09 to 6.11 s. In the over-budget challenge it **rose** from 8.36 to 10.00 s. There is no general reason to stretch the wait until the other soldier finishes.

Adding the conditional walk to DE gained four and three ordinary joint results across orders. The movement reason recorded the feature six times total. Not every gain can be assigned to it. With hops disabled it never applied and the joint result moved by two anyway. The effect on arrivals is more convincing than a claim that it always acts faster. Where both matched partners reached their first shelter (15 pairs), time from admission to that interval rose from 3.83 to 4.25 s. Mean exposure across **all** ordinary members fell from 5.97 to 4.60 s.

### Check for an early finish in town

In `late_BB`, first layout lane 3, **both** identical builds had an idle leader within half a metre of the new objective at 62 seconds. On the base side all six were still together, 162–190 m closer, with no commands. On the other side one member was 331 m away, 115 m farther from the goal and leading itself elsewhere. Neither actor's empty command can establish a whole-group result. Keep the original end checks and add the same predeclared [early-finish sensitivity](../research/probes/cover_policy/README.md#reading-the-results) on the recorded paths before the candidate field comparisons. No mission change. This credits only the former group in the calibration pair.

### Give coordinate precedence a direct comparison

In the historical overlap exercise, CEH and D4EH each had 36/36 leaders screened, 35/36 partners screened, 36/36 complete turns and 35/36 joint successes across both orders. In the separate encounter, CEH had **36 vs 31** complete turns, **7 vs 9** leader screens and **11 vs 14** partner screens. Three D4EH leaders replayed the same point on a later trip. No CEH leader did. Both took 33/36 groups through the turn against their own B draws. B itself had 26/36 against CEH and 30/36 against D4EH. The more permissive route convention warrants a direct check against the final guard and a same-build control. There is no basis here to claim it sends more soldiers to shelter in ordinary encounters.

When the partner was already on a detour in the direct comparison, CEH turned 24/24 and D4EH 23/24. **Both lost all 12 matching team obligations**. In separate comparisons B kept 11/12 on each draw. Cost the simple alternative separately on a solo, a prior team Move, a new individual Move during the gap and an acting partner. Also use both town layouts, VR formations, same-build controls and complete stock reviews for the material alternatives. Keep the unchanged B tests on CEH. The clear cases that fail them are evidence against this convention.

### Planned final comparisons

Use the exact Pair and Turn2 gameplay commits for the main comparisons against A and B and each other. In the first-opportunity test count both soldiers together only when each independently chose and admitted cover. Also preserve outcomes for **every** assignment, including setup variation, interventions and untargeted members. Separate the first physical result from later success under continuing pressure. Record joint outcomes with three seconds behind shelter, use of the conditional walk, task interruptions, later shots and blind or exposed delays. The extended live tests include identical builds, both assignment orders, two independent repetitions per side and a later check after the first 20 seconds. The stock suite is an additional independent assessment with its own observers.

An old-observer endpoint discrepancy excludes the entire pair of worker sets from the summary. Record the identifier, keep all material and use a fresh run under a separate label. The active normal and reverse commands, mission hashes and any such exclusions are in the [reproduction instructions](../research/probes/cover_policy/README.md) and the local archive.

### Test a reciprocal relationship on the remaining claim

In `returning_BPair`, all four Pair leaders in the uninterrupted second-cue lanes returned to an editable route while the partner still held its own independent active claim. The partner was temporarily self-led, with that exact shared XY. Three leaders accepted another detour and replayed the same point. One group turned. All four no-second-cue controls turned. The ordinary master partner in this exercise generally saved the point as private instead. A live partner movement alone would be a very weak reason to trust a route.

**Link** tests one more bounded alternative to the basic peer. A member of a two-person group starts a new self-led detour. It personally qualifies as shared **only because** the original leader still carries that member on a live matching peer. On that new claim allow the same relationship in the opposite direction. The original leader cannot reciprocate while alone. An ordinary unrelated self-led actor cannot start the sequence. Retain the same command withdrawal, expiry, group, leader and destination checks. No record written at return, no decision from a previous release and no other actor's movement request. Look for repeated or intervening orders and for unexpected behaviour on the wider panels. Reject this extension for any new loss of a visible personal command, or if its recovery remains too rare to justify even this extra case.

An early second cue needs separate interpretation. After 1.65 s the leader could still be near the earlier wall. Three of four first Pair assignments above issued another movement but none reached the stricter second screen. Keep the immediate window for timing and order observations. Add a later case with **only the earliest second opportunity** moved from 1.65 to 5.25 seconds after hand-back. Apply the same controls, frame-specific personal replacements and full-cadence travel check. No change to the elapsed threshold of the long reattachment control.

### Check the final hop method against a matched control

The unchanged B launch checks in `reference/classic` passed ten one-shard repetitions. In Turn2 the same full waypoint exercise preceded the new geometry. This removed the three observed travel failures but missed the required hop check on the HC in repeat 1. The walk fallback met the changed waypoint, declined and the actor later travelled 67.79 m with the expected roster. On Pair under automatic sharding the dedicated server in repeat 1 took the walk fallback in the unchanged whole-hop control. It approached 7.73 m and made 56.05 m of later progress. Both are test failures. Keep the earlier misses and the full suites in view.

Measure the original B, Pair and Turn2 with the same two waypoint tests on two shards. Log the answer and displacement at the actual unscheduled hop return before the scheduler resumes. Keep every control, deadline, refusal and assertion. Earlier observers sampled only the scheduled return and could conflate movement after acceptance with the reason at first issue. Split the two machines in an additional uninstrumented run with the full set of focused cases on each candidate. Report results for one shard, two shards and automatic sharding separately. No relaxation of the stale-plan rejection, the fallback validation or any test. Treat a successful walk as a failed required hop even if obedience and cleanup succeeded.

### Check when the protection starts

Compare five- and ten-second onset counts beside the full result in the pending-start and repeated-pressure panels. These are descriptive checks chosen after the constituent trials, before the final comparisons. The earlier result tests fast protection and the later one spans the initial movement commitment. Count a pair only when both **first** requests produced approached one-second screens and the group later obeyed. Also average the delay capped at ten seconds per member with misses set to ten. Keep actual exposure and exposed stationary times. A missed detour does not imply ten exposed seconds.

In the anchored comparison the conditional walk gave 16 → 23 of 24 joint results with the wait in place. With the five-second cut the direction reversed, 15 → 12. At ten seconds the figures were 16 → 23. The capped mean per member fell from 5.01 to 4.50 s. Check this speed cost again in the exact subtraction comparison. Do not credit a successful later response to the original vetoed one.

### Distinguish a right answer from a successful return

The return-timed control and reverse comparison are `returning_PairC` and `returning_CPair`. Compare only this panel and these two runs here. No human observer. Direct hops disabled. The partner received an independent cue at +10 s. Trigger a replacement at the first shared hand-back, one frame afterward or at least 0.4 s afterward. A new leader opportunity can arrive 1.65 s or more after return. Where the release was missed, the same assignment continued from +35 s. The actors can still be beside the **first** wall. These samples test order risk particularly well and a genuinely new physical detour poorly.

| Assignment | C, all | Pair, all | Same overlapping claim on both sides, C → Pair |
| --- | --- | --- | --- |
| No replacement, later cue, whole group turned | 8/8 | 3/8 | 7/7 → 3/7 |
| Equal personal replacement, later cue, both obligations | 2/12 | 11/12 | 2/10 → 9/10 |
| Equal personal replacement, no later cue | 12/12 | 12/12 | Both preserved every matched assignment |
| Distinct point, later cue | 4/4 | 4/4 | 3/3 → 3/3 |
| Same team point, later cue | 1/4 | 0/4 | The command ended the claim |
| Same team point, no later cue | 4/4 | 4/4 | The command ended the claim |
| Group change, later cue | 4/4 | 0/4 | The partner left |
| Longer reattachment window | 4/4 | 4/4 | The previous claim ended |

All 12 personal replacements had a group MOVE event between the intervention and the opportunity on **each** build. In the six matched immediate or next-frame replacements C kept none and Pair kept all. Both C successes on the later personal order had no second issue. In the uninterrupted lanes one C leader and no Pair leader reached a new approached screen. The old and new screens must be scored separately. The direction of both the uninterrupted and the personal results persists in either comparison order.

In `ab1-0108219fb3a9` base worker 2, second lane 4, the leader correctly kept the point private for its second trip. The game dropped the 1.624 m native leg. The executor abandoned it. The leader followed the later route edit and lost the personal order. Count that as a failure too. Do not assume that a dropped leg is permission to reissue a command. On both builds a new team Move at the active waypoint ended the partner's claim and reattached the two soldiers before the next opportunity. There was then no outstanding peer to preserve or withdraw. In the earlier B × Pair comparison the same team case lost 4/4 with a cue and kept 4/4 without one, on both builds.

### Ordinary regression checks on the two candidate pins

The complete fresh default runs on Pair and Turn2 passed 72/72 and 73/73 respectively with the normal HC and zero script diagnostics. Both one-shard sets passed nine of ten, failing a different hop expectation. Automatically sharded focused copies passed 9/10 on Pair and 10/10 on Turn2. Across **each** candidate's 1,440 dedicated and HC waypoint checks in these two repeat sets the later order, roster match and cleanup all held. This does not count a required hop replaced by a walk as a pass. The three missed progress checks at the earlier test order on Turn remain in `checks/turn_checked`. The repeated unmodified reference panel passed 10/10 in `checks/reference/classic`.

### Both trips and the last local claim

Link and the test-bearing Linked (`58118df`) share an identical gameplay PBO. The packaged readme and changelog changed. A new exercise at that revision passed all three preliminary repetitions, including both personal timings, the route and the distinct point. Compare the identical assertions at `91b9116` with the unmodified Pair addon. Keep the later-cue comparison separate, with its own full decision, actual approach, sustained screen and group order. Require the first leader screen, a real return, the partner's own screen, a new leader screen and both later obligations together as an additional check. On the first Pair × Pair control, three of four trips reached that later screen and those three all lost the turn. The fourth turned with no second start.

As a distinct locality check, hold the promoted partner on its new claim, release the original leader first and observe its own resumed MOVE. Transfer while the partner still names this leader. Use the same checks on the old owner, HC, later mission travel and control group as for the first peer. Move the fixture speed caps until after the two independent departures for this setup only. Record any claim loss before transfer as a failure even when both subsequent orders succeed.

### Add precision without changing the setup

On `later_PairLink` the reciprocal candidate kept 4/4 complete turns in the uninterrupted lanes against 0/4. This is **not** four demonstrated repairs. Only one Link actor actually released the first claim as intended and that case had no second approached screen. The other three reached the timing fallback. In head worker 1, lane 5 a distinct point at [7175,4460] was correctly classified, with the relationship already gone. The native movement to [7110.74,3949.05] then ended with a command clear near that wall, followed by an order-replaced exit. The leader missed its private destination. Keep this case, even if another sample succeeds.

If the reversed run also supports further evaluation, add one fixed block of six independent worker pairs per order and six per same-build pairing in the second-cue mission alone. Same fixture bytes and cadence, twelve workers total per comparison. Combine these with the earlier orientations but show differences by run separately. The direct block then has 32 uninterrupted assignments per side, 48 equal personal replacements and 16 distinct replacements. Preserve every assignment. Show observed hand-backs, relationship continuity, actual later issues, achieved protection, subsequent obligations, failure reason and the subset with the matching setup in both arms. Inspect every lost point to distinguish a wrongly shared return from the executor yielding on a changed or disappeared command. An unmatched fallback case cannot prove a recovered trip.

### A peer can leave and come back

The `apart` timing challenge changes groups before the decision and restores the roster in the lull. Link can still name the leader on a detached partner while the actual membership check refuses to use it. Test a faster round trip. A group callback contains no subject and iterates the group's **current** members. A command to the original leader while the partner is in another group could therefore miss the live evidence on that partner. Distinguish an unused name on an absent soldier from a stale relationship actually used on reattachment.

After the first return, put the partner in another group at +0.4 s. Log the original and temporary rosters, actual claim identity and peer with the same observer as the later opportunity. In selected lanes assign a matching or distinct personal point to the original leader around +1 s. Bring the same partner back around +1.75 s with no bCombat assistance. Compare the +5.25 s decision, a no-cue control and assignments with the same changes while the partner stays in the original group. Require final travel of each original actor. A clear replacement during absence must not gain a shared return from a reinstated peer. Preserve any losses already present with ordinary reattachment. Run this only against the candidate that may be using that evidence and the narrower control.

At `ab1-4c5de72d16f3` the name survived the actual join in the three matching-point assignments with an observed first release on Link. The same claim was absent by the +5.25 s cue. Retain those and the reversed check. Move only the opportunity into the rejoin pass at +1.75 s. Record frame separation, actual claim presence and what happens at issue when the earlier relationship is about to end. Keep the no-cue controls. Check both timing windows before trusting an overlapping detour after a temporary group change.

### A personal replacement makes the same movement lead somewhere else

On the later-cue panel, both orders of Pair vs C supplied eight uninterrupted second opportunities and twelve with individual Moves matching the waypoint. All issued on both builds. Without replacement, C turned **8/8** against **0/8** and had all three physical screens and both orders in **7/8** against none. With a personal replacement C kept **0/12**, Pair **12/12**. The opportunity had the same overlapping claim on both sides in ten of those twelve, with the same direction of loss. A current movement can therefore carry useful information without resolving the fundamental ambiguity of an earlier team Move.

The fixed precision block adds six missions in each run order to the first two in each. Same `later` mission bytes, four direct comparisons and 16 independent worker pairs. The early experiments use Link (`506f571`), with the same PBO as Linked. Rows count all original assignments and then a subset requiring actual first hand-back, the same partner's claim through the next observation and an isolated leader on both builds. Every setup miss remains. Matching on the observed claim can select different kinds of behaviour. The runs have several lanes per worker.

| Later-cue result | Pair | Link |
| --- | --- | --- |
| All uninterrupted assignments, leader’s second issue | 32/32 | 32/32 |
| Second approached one-second screen | 32/32 | 27/32 |
| Complete subsequent turn | 1/32 | 32/32 |
| All three screens and both orders, including the successful first return | 0/32 | 23/32 |
| Matched continuing partner claim, second screen | 27/27 | 22/27 |
| Matched continuing partner claim, complete turn | 0/27 | 27/27 |
| Matched continuing partner claim, all three screens with both orders | 0/27 | 22/27 |
| Equal personal overrides with both actors obeying | 45/48 | 44/48 |
| Distinct personal overrides with both actors obeying | 16/16 | 15/16 |
| All matched personal overrides with both actors obeying | 51/54 | 51/54 |
| Matching team order, complete | 0/16 | 0/16 |
| Partner still in another group at choice, both turned later | 2/16 | 0/16 |
| Later opportunity after the earlier trip ended, both turned | 16/16 | 16/16 |

The 27 matched uninterrupted cases covered 15 separate worker pairs. Link recovered turns on **all 15**. It gained 14 and 13 across the two orders. The five missing screens were on five different workers. The mean per member over the pressure window changed from 22.10 to 22.34 s exposed and 9.06 to 9.58 s stationary in the open. In all assignments, including those without matching setups, those means were 22.64 → 24.99 and 8.92 → 10.30 s. This change gives the return a different meaning. It offers no faster protection in these trials.

During the lull the matched pairs' mean gain per member fell from 91.41 to 65.34 m. In all 32 assignments both builds advanced every original actor over 10 m. Partners averaged 92.72 m on Pair and 42.14 m on Link. The latter soldiers were attached to their actual leader on 24/32 at withdrawal and **32/32** at the edit, against 0/32 and 1/32 on Pair. No actor still had a claim at the edit. All 32 Link partners also travelled through the later turn. Faster separate movement was a poor guide to the subsequent group outcome.

The three Pair and five Link personal losses included no shared second return. All eight kept a private classification but lost the order after a native leg was dropped or replaced. Each missed actor ended up following the edited goal. No equal personal assignment retained a named peer at the next decision on Link. Excluding the extra block, all 16 no-second-cue personal controls kept both assignments on each build. In the separate six-repeat same-build block, each build kept 47/48 personal assignments across its two sides. The corresponding uninterrupted turns were 2/24 on Pair and 24/24 on Link. There is no evidence for a blanket guarantee of point replay, or enough precision to dismiss a small additional cost.

An independent B vs Pair draw also lost three of 16 individual points on B with a non-shared second trip. Two lacked the first return marker and one was a next-frame intervening Move. Alongside the physical issues, correctly preserving a leader’s personal order can still leave its partner detached from an editable mission route. On B none of those 16 mixed assignments met both duties, against all 16 on Pair. Do not cover an order loss by forcing a new movement after the engine has dropped the old one.

### A real order bypasses the reciprocal record

Stop qualification of Link and Linked. On the same-pass `rejoined` comparison the reciprocal rule kept **1/8** matching personal points against **7/8** on Pair. Both comparison orders showed the problem. In `ab1-839eacf9b15d` base worker 1 lane 3 the partner left the group in frame 831, still carrying a record of STOP but immediately showing an empty command. The leader's matching personal Move produced a MOVE callback in 852 while that partner was absent. In 874 the partner rejoined and already showed the route MOVE. Both its old claim and the relationship were still readable. The new leader trip claimed the same XY as shared in 875, **before** the previous partner claim yielded. Six of eight Link leaders explicitly returned to the edited route after a real replacement. A seventh lost the point when the new leg was interrupted. No Link actor that actually issued used a private return. Later-cue checks alone missed this failure.

Use the engine's group departure signal if it arrives in time. The seeded 2.22 Linux binary contains `UnitLeft` next to `UnitJoined`, `LeaderChanged` and `CommandChanged`. First measure actual arguments, frame and delivery at a temporary move to another group and back, including an immediate round trip and a departure of the nominal leader. Verify the group, subject and timing on fresh workers. Only if supported, test withdrawing the affected relationship on departure of either party or the nominal leader. Keep cleanup bound to the existing group watcher. A callback queued before the loss must not revive the old claim. Re-evaluate the very same order, active reciprocal, ordinary team, fresh departure, ownership transfer and no-replacement opportunities. Keep every unsatisfactory build pinned separately.

### Withdraw evidence on the actual native departure

In `checks/membership/first`, four independent clean B exports observed all 24 `UnitLeft` events synchronously before `joinSilent` returned. Each passed [old group, departing unit]. During that callback the unit was still local but **absent** from the group's roster. No duplicates or delayed arrivals. This included three changes within the same frame per worker and movement of the leader. These are measured facts for this server, unit type and mission operation.

**Bound.** Only when a peer has actually been recorded, use one additional local `UnitLeft` listener per group alongside its existing command listener. Examine the departing actor explicitly as well as current members. Remove the relationship if the holder, named peer or nominal leader leaves that very group. Do not change a route, release a STOP, end an unrelated action or infer private intent. A departure can cost a later shared turn. Require removal of the extra handler on last local loss and preservation while another member still needs it. Check the subject leaving and the holder leaving, a still pending confirmation, removal through a same-frame round trip and the exact original point that Link lost. Keep the unmodified first-issue and ownership checks. Test the fixed version against Link on the failure and against Pair for useful protection.

### Predecessor timing and physical controls


The two-shard diagnostic used fresh exports of the same three revisions. B and Pair passed all ten repetitions. Turn2 failed one. In `checks/issue_Turn2/paired`, dedicated repetition 10, the hop in the changed-order lane reached the unscheduled return in frame 207 at age 0.033 s and displacement 1.01043 m. That exceeds the 0.65 m fresh-plan bound. The actual hop result was stale plan. Fallback then declined on changed alignment. No stride or point replay followed. Progress on the changed order was 69.18 m against 61.59 m for its untouched twin. In Pair repetition 5 on the HC the deliberately blocked fallback lane also observed a stale plan at 0.081 s and 1.01051 m, followed by the intended walk check and 67.45 m on the later route. The observer adds instructions. This demonstrates a mechanism without attributing every earlier miss to it. No proposed change to the hop staleness rule or test.

All three copies of the **same** two-trip challenge failed on `91b9116`, the Pair addon without the reciprocal record. The route leaders made 32.10–37.79 m of approach but still had the **old** plan. The other soldiers had the new turn. This explains why the test requires the actual current destination as well as distance. The reciprocal version passed that exercise but failed the more demanding group change. It remains rejected.

The additional uninstrumented **two-shard** sets passed all ten on both Pair and Turn2. Across one-shard, two-shard and automatic qualification sets each had 2,160 actor and control pairs with the later obligation, roster and cleanup checks met. The hop-method failures in their respective prior sets remain. See `qualification.csv`, `lanes.csv` and `hop_diagnostic.csv`. Do not count monitored and unmonitored repetitions as the same workload.

### Membership while a renewed choice is pending

Withdrawing the live relationship at departure (`fa229cc`) kept all eight equal personal replacements on the original same-pass challenge against two on Link. Five and six actually issued, respectively. In the four matched issues only the corrected version kept the point. In a separate pair against Pair the corrected version still missed two of 16 personal assignments during group absence. Neither involved a shared claim. The unmodified one-shard, two-shard and automatic hop expectations remain in force.

The same group observer serves the one-shot waypoint reconsideration. Can a fresh personal Move during a group change escape it too? Before combining any successful changes, test the independently qualified Turn2 against Pair. Temporarily move either actor to a different group during the wait or inside a renewed launch. Include reinstating the original leader, matching and separate replacement points before and after return, a team replacement, unchanged roles and an ordinary edit. Inspect whether the new order actually survives the mission's own regrouping without any renewed comparison. Do not credit a lost point to a renewed action that never ran. Test a stronger cancellation rule in the combined build only where the observed gap, costs and hard permissions justify it.

### The first membership suite failed

On `fa229cc` both new checks passed three times in isolation. In `checks/bound/suite`, 72/73 tests passed, including the HC locality and cover exercises, but `test_fire_bearing` failed with **111** harness script diagnostics. This is a failed full run. Shard eight first passed `test_smoke_release` and `test_ownership_fight_leader`. The fire-bearing test's synthetic direction check printed two fixes. The first live check then timed out on an empty record. The first errors were undefined values in the assertion and angle helper, followed by a missing record element and repeated comparisons against an undefined first timestamp. The original log cannot tell why the record failed to arrive.

The three tests, the fire-bearing record, the input handler, and the initial registration are unchanged on this branch. Inspect actual defaults against the pinned development build. Run the failing case on ten fresh dedicated servers per addon, then ten more per addon after exactly its two predecessors in registry order, reversing addon order. Keep the checks intact. Independently repeat the clean build, self-test and full HC suite, followed by two-shard focused tests, in a second results directory. The first failed run remains part of the handoff. Do not change perception or grant any RPT exception.

### Independent failures on another worker

The fire-bearing case passed **40/40** across those four sets. It also passed in `bound_recheck/suite`. The second full suite failed **71/73** with locality passing and zero script diagnostics. The standalone angled hop over a sprint refused to start with "no room to blend". On the same worker the following halt exercise timed out on a 5 m moveTo. Both passed on the first suite. The angle and speed of the sprint at the check were unobserved. Do not attribute the refusal to either one. Neither transfer nor peer evidence is required for that standalone hop.

The seven tests on this worker are identical at B and Bound. Compare them in the same order on ten servers for each build. Then take one independent full suite on each, reversing build order, and the remaining one-shard focused set on Bound. Preserve all three full outcomes and the one, two and automatic focused results separately. Use `reference_control` and `bound_control`. This checks whether any one failure is reproducible. It does not reopen the native ATTACK study or relax an assertion.

### When an equal individual Move arrives inside the paired start

The true point in the split and rejoin checks is given between detours. The delayed pending-follower case gives a distinguishable late point. Check the intersection. During the partner's scheduled probe, assign the still-moving leader a matching point, a different point, a team Move or nothing. A normal callback may precede any peer record. Also intervene at the leader's own scheduled probe, with immediate and settled checks. Independently control for the effect of withdrawing the leader's cue. Record the actual timing relative to both actors' first issues, both parents, the group command callback and whether the order survives with and without that leader reaction. Score the personal subject and the partner's turn separately.

Compare Bound with B in both orders and use identical-build controls. If any new loss can be traced to overriding visible evidence, challenge the permission rule before recommending it. Preserve the case where a team point was already the operative plan before the cue as a separate compatibility class. Do not infer a command's subject from the group event alone.

### Keep the membership revision unqualified

The unchanged seven-test sequence passed **7/10** times on B and **6/10** on Bound. On both it passed the hop guards 9/10 and attack cover 7/10. On B one worker saw both failures, including the same standalone hop refusal. On Bound the failed hop exercise concerned its ATTACK setup. The other five tests passed 10/10 on each. The conditions that failed vary. There is no evidence from this contrast to connect the old ATTACK issue to the new choices.

In the third full run Bound again passed 72/73 with the same missing first fire-bearing record and **111** script diagnostics. B passed all 70 tests including locality. B put that test after the danger queue and alertness on worker 5 of 10. Bound put it after smoke release and leader ownership on worker 8 of 11 in all three full runs. The existing evidence cannot isolate the reason for the missed live event. Neither the 40 clean targeted cases nor the different failures on other workers can turn these into successful full runs.

In two-shard focused repetitions Bound passed 8/10. Two dedicated cases required a hop and got a walk, one whole and one opening. They approached 7.78 and 18.85 m and made 60.65 and 57.33 m of later progress respectively. Both sets of 720 paired checks on automatic and two-shard repeats have all obligations, parent checks and final cleanup. These facts distinguish method failures from order failures. The branch remains research material.

The stock comparison now retains the eleven originally lost cases as two fixed sets. Only **five** had no order gain for the measured actor. The other **six** all gained the order. Five more kept the screen. On `advance` neither screened. The release registered a movement in that case but the first-issue observer logged neither travel nor animation. The 17 original release starts were **16 actual observed calls**. Keep all 17 assignments in the results.

### What a renewed comparison recovered on Pair

The remaining one-shard focused set on Bound passed 9/10. A required whole hop on the HC walked instead (7.81 m approach, 58.37 m later). Across all 2,160 sets of a waypoint actor and its control in the three focused layouts on Bound, both obligations, the roster and eventual cleanup passed. The method failures and all three failed full suites stand.

In `turn_Pair_Turn2` and `turn_Turn2_Pair`, both builds selected and admitted all 17 original challenges each time. Pair screened six. Turn2 screened nine. Both kept all 17 actor orders each time. Turn2 added `edit`, `advance` and `solo` in each direction. The release had screened the first and last, with the solo missing the turn. A fresh control can differ at any one of the seventeen positions. Keep the original case sets and the direct controls separate.

In `commands_Pair_Turn2` and its reverse over 72 assignments per build, each actor had an opening reaction. Two of the assignments included a second, genuine incoming reaction on each build. The reader saw the same **74 actual reactions**. Comparing again raised recorded searches from 72 to 96 and requests from 72 to 90, with no active fire task displaced in this panel. At +1.03 to +1.06 s, 28 new comparisons chose cover 18 times, Stay twice, Continue twice, Press five times and smoke once. The latter actually ran. Two admitted movements expired after another change. Sixteen issued at +1.03 to +1.26 s. All sixteen arrived, reached an approached screen and subsequently obeyed. The median screen started 4.61 s after the cue (range 3.65 to 6.03 s). All original groups met their orders. Leader time stationary in the open across all assignments averaged 5.67 vs 4.75 s. This is a scripted edit challenge with few opportunities for useful fire.

An occupied or newly reserved destination changed the issued location by 2 m on each of four tests. Removing and replacing the original wall moved it by 16.94–17.28 m in four. There was no renewed issue on deletion without a new active MOVE, earlier personal or team points, a second stimulus, loss of the opponent or a remote-control marker. There was no pending observation at the end. Keep the cost of the extra travel checks in the later-probe and settlement controls separate.

### Changing groups while the objective changes

In the two `exchange` runs of Pair vs Turn2 there were 72 direct assignments per build (four workers per timing). In 32 editable histories including an immediate change and restoration of leadership, both builds kept both members' obligations. Turn2 reached a new one-second screen on all 32. In 24 assignments with new individual or team Moves after return or to a leader who remained in the group, both met all orders. Ten of those reached the second scheduled probe and received the change there. Two other such commands arrived by the fallback clock after the changed plan had already precluded reconsideration. No new issue on any of the 24.

On **all sixteen** orders to the leader while outside its own group, both builds missed the personal point after reinstatement, including a distinct point. Turn2 screened on sixteen and Pair did not re-evaluate. In the no-reconsideration controls the act of reinstating the old leader already restored its route. In `ab1-73d58136b08c`, head worker 3, recheck lane 3, the claim was taken in the same frame as the group exchange. The local watch did survive the absence. The group command in that interval need not reach it. The final result is a compatibility limitation, with **no additional observed loss** from a renewed detour on that setup. Both same-build comparisons also lost all eight points assigned in the absence and kept the other 28 assignments per comparison, counting the two sides.

### How the timing of a new order changes the result

After the first veto, `veto_Pair_Turn2` and its reversal put 36 checks in that exact frame and 36 in the following frame on each build. All 56 real interruptions prevented another choice, including a matching replacement. Of the 16 editable controls Turn2 added 15 issued and reached shelters. In the one missed solo, the new command had overtaken the old one before the veto. All 72 groups met the later obligation. Mean leader time exposed at low speed fell from 5.41 to 1.81 s on the sixteen controls. On the 56 interventions it rose from 6.85 to 7.05 s.

In `closed_Pair_Turn2` and its reversal the second scheduled launch actually occurred on all 36 interruption cases. Turn2 searched again, admitted a new cover task and then respected all 36 vetoes, including the four matching group Moves and four matching personal replacements. Both builds obeyed on all 36, including the control that received the interventions by clock. In this window the second decision doubled searches without adding a single movement. The other 36 assignments removed the original cover. Smoke entered the comparison 20 times, won three and ran three. With the inventory actually removed it was offered zero times in 16. All 36 groups obeyed on both builds.

The stronger settlement challenge gives an earlier replacement 0.20 s to become the visible plan, either alongside the objective change or after 0.08 s. In `settled_Pair_Turn2` and its reverse, no further comparison took place. Both builds kept all 24 new personal or team obligations and all 24 earlier points. All 24 genuine edits also went without that extra chance of shelter. Both builds kept their later turns. This is a cost of requiring evidence of the old plan **at veto**, followed by observing the actual change.

### Reject a second setup on the same observer

The first direct pending-point run `ab1-5cffb4f5cf95` packed two scenarios on each of its first two worker pairs. All four of those servers stalled after the initial rows and isolation check. The per-scenario initializer wrapped the setup function again, making the original pointer refer to the wrapper itself. I stopped only those four workers after confirming the stalled output. The archive retains the full incomplete comparison in `pilots/`. No lanes from it enter the results. The preceding same-build control already had one scenario per server.

Preserve the pinned mission bytes and give each setup observer a fresh server, queuing the pairs under the normal worker limit. The launcher now does this even if the number of jobs is small. The offline reader checks every actual assignment. All 172 earlier measured worker pairs using the affected observers already met this condition. The new offline test compares plans with the harness on a pool wide enough for each scenario and repeat to receive its own server. Repeat both directions under an eight-worker limit.
