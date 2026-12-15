# Cover and the next mission turn

[Research queue](README.md) · [Launch decision](../decision_roadmap.md#cover-launch) · [Replay](probes/cover_return/README.md) · 16 December 2026

**Hold gameplay acceptance until the maintainer decides which orders may be interrupted. Keep the merged build for diagnostic play.** A leader can take a genuinely useful detour, release its movement claim, reunite with its partner and lead both of them away from the edited waypoint. When a private team Move points to the same place, preserving that point is exactly right. The current movement owner cannot safely promise both outcomes.

- [After a refusal](#two-real-choices-and-a-cancelled-start), nine matched pairs reached a fresh opportunity while the partner was on its own detour. The waypoint parent kept every turn without protection. Merged gained every screen and missed every turn. This is a timing regression relative to the parent.
- [Without a planted request or cue](#an-unprompted-second-decision), the full sequence occurred in a live VR advance. In the release comparison the leader lost 4/54 turns on v1.26 and 9/54 on merged. Both got 44/54 groups through the full check. With a first cue during separation both lost 33/36 turns in a separate concentrated exercise. This is a practical inherited risk. The size and direction of any change in ordinary missions remain uncertain.
- [Declining the move](#declining-only-the-new-destination) can protect both obligations at that instant. It removes real protection. With further incoming fire after reattachment, a new choice can erase the very private order that the earlier restraint preserved. **Do not ship this overlay.**

## What was tested

Research branch `codex/cover_return_research` from `cfe2799`. Linux dedicated [Arma 3 Console 2.22.154089 Stable x64](engine_builds/2.22.154089.md), CBA 3.20.0.261124. Steady local AI unit and group. [How to rerun](probes/cover_return/README.md#full-matrix) · [Lane map](probes/cover_return/README.md#lane-map) · [Run ledger](probes/cover_return/README.md#measured-run-ledger) · [Archive and checks](#evidence-and-verification) · [Human decision](#recommendation-and-human-checks).

| Gameplay | Pin | Main PBO SHA-256 prefix |
| --- | --- | --- |
| Accepted v1.26 | `9ad144b` | `19c6369cca37` |
| Waypoint parent | `7bde7bf` | `0226fb0c4e38` |
| Merged | `cfe2799`, same addon tree as `e98f9f6` and `91575ab` | `11c2aa2e07a9` |
| Temporary exclusion | Export of `cfe2799` with [one insertion](probes/cover_return/anchor.sqf) | `c2190694e68d` |

**Decision test.** We combined [independent reactions](../plans/cover_launch_integrity.md#what-the-extra-return-check-costs) with the next opportunity after separation. The [prior timing panel](../plans/cover_launch_integrity.md#the-next-turn-after-a-fresh-detour) supplied the initial task and stopped a follower. Here a partner can choose and take cover normally. The results include pairs that never separate, choose or start. We test an editable route and a scripted team Move to its current point. On the untouched controls an edit must turn the first and leave the second alone. After a detour, require a matching LEADER PLANNED MOVE and over 10 m gained toward the intended endpoint in 20 s. Check the original members' commands, positions and both parents. The stronger group check also needs >10 m by every member and both parents on the original leader. Count a sustained screen only after a second of continuous independent FIRE occlusion. Use issued commands, approach, owner events, screening and activity as separate evidence.

**What the code predicts.** [Admission](../../addons/main/lib/task.sqf#L299) observes the MOVE after outgoing-task cleanup. [First issue](../../addons/main/lib/task.sqf#L1541) checks authority and changes to the return relationship. [Alignment](../../addons/main/lib/predicates.sqf#L279) can remain true while the shared-route test is false, with a self-led AI plan within 0.1 m of an active MOVE and no follower. If stable across both reads, the owner can [save the point without a group](../../addons/main/lib/owner.sqf#L435). [Release](../../addons/main/lib/task.sqf#L1111) can then issue a fresh personal Move. A later group edit tests what that command did. No stale task or uncleared override is needed. The opposite error follows self-follow on an apparently shared private team order. [Earlier paired histories](movement_authority.md#same-point-different-obligations) and [the original hand-back controls](../plans/perceived_evidence/release.md#cases-where-the-evidence-runs-out) are counterexamples to inferring an issuer from coordinates, roster or event history.

## Two real choices and a cancelled start

**The first veto worked.** In this [overlap experiment](probes/cover_return/bench_return.sqf), offer both soldiers a reaction in the same frame, then give the leader another pass and wall at +1.65 s. Both choose independently. The fixture supplies no cover destination, forced change of parent, change of movement permission, launch delay or early order edit. All leaders started attached and received an initial cover admission. Six lanes cue the partner first and three the leader first. A requested move may never detach a partner. A direct hop can start with the existing relationship intact.

Each column spans **12 separate server missions** with nine assignments each, six in each comparison order. This is a deliberately favourable wall and high-pressure setup, with fire held. The builds have the same two launch checks. The [deadline change](../plans/cover_launch_integrity.md#cooldown-correction) is the relevant gameplay difference.

| Through the second cue and turn | Waypoint parent | Merged |
| --- | ---: | ---: |
| Assigned | 108 | 108 |
| Partner reached travel or requested a hop | 74 | 68 |
| Initially attached, partner issued and now self-led, leader alone at cue | 37 | 37 |
| Also exposed, new opener, still aligned and self-led | 27 | 31 |
| Also first launch refused for changed return, without a claim or first issue | 22 | 28 |
| New search, admission, first command and ≥2 m approach after that refusal | 0 | 28 |
| Leader sustained a screen in the second window, all assignments | 86 | 108 |
| Leader took the turn and the whole original group passed | 108 | 81 |

The two timing comparisons gave **54 → 43** and **54 → 38** correct groups. Parent against itself gave **54 vs 54** with **9 vs 12** changed-return refusals. On merged the leader yielded in 23/72 partner-first and 5/36 leader-first assignments. Those are cue orders. The engine schedules execution separately. The corresponding parent counts were 19 and 3. These histories do not line up automatically across builds.

**After a refusal.** The second opener actually arrived 1.66–1.89 s from the first. All 22 parent actors were throttled with over eight seconds remaining on the movement stamp. They stayed exposed and turned. On merged the short search interval had already elapsed for all 28. Each chose cover, received a fresh task, recorded the old goal without a shared route, moved, and screened for a mean 8.14 of 12 s. All 28 partners screened too. **27 held, replayed the point and missed the edit**, including three hop starts. The other actor gained 10.46 m and screened for 3.32 s in the window. The owner logged an order replacement. It released without reissuing and gained 62.98 m toward the edit (`ab1-1d11ec4f79d9`, head worker 4, trial 4). A saved point alone does not prove replay.

**Nine common refusals** in seven mission pairs met the same conditions on both sides, matched on run, repeat and trial. Parent kept 9/9 turns with no protection. Merged gained 9/9 sustained screens (8.88 s mean) and kept 0/9 turns. Selection on an observed refusal is for diagnosis. The all-assigned rows above include both unmatched sides.

**The whole group can look busy and go the wrong way.** Movement checks were clear for all 216 groups at the edit and the end. The 27 failures ended with both soldiers in MOVE, both parents pointing to the original leader. In 20 s the leaders gained an average 88.69 m toward the original north point and their partners 96.02 m. In 18 cases the leader also gained over 10 m toward the edited point because of the geometry. The continuing north plan rules out credit for turning. Across all 108 assignments mean progress of the less advanced member toward the edit fell from 57.37 to 42.00 m, lower on merged in all 12 mission pairs. The A/A gap was +3.38 m.

### Follow one refusal

In `ab1-1d11ec4f79d9`, head worker 1, trial 1, compare the same base lane. See the [journal format](probes/cover_return/README.md#reading-the-observations). A changed-return refusal happens before any hand-back is needed. It cannot itself leave a stale return command. Only the second decision on merged records a destination to restore.

| Mission time on merged | Recorded event |
| --- | --- |
| 4.252 s | Both know the contact, age 0.033 s. Two members. Both choose cover and are admitted. |
| 4.286–4.418 s | Partner claims with anchor 0 and walks. Leader logs `waypoint return changed`, no command. |
| 6.007 s | New exposed opener. Same north point, leader self-led with one member, partner self-led with a claim anchored to the leader. Fresh knowledge age 0.033 s. Cover 51.92, Press −80. New admission. |
| 6.040–8.563 s | Saves [4020,1220] as a point. Issues `doMove` toward [4012.79,799.77]. Both reach a hold. Partner retains it while the squad is stopped. |
| 24.407 s | Leader issues `doMove prior move`. Partner issues `doFollow anchor`. |
| 46.381–66.323 s | Both free before edit to [3630,885]. Leader gains 11.80 m toward that edit but travels 84.62 m north and remains planned to [4020,1220]. Partner follows. |

The parent refused the launch at 4.312 s. At 5.938 s it still had 8.275 s on the stamp. The partner issued its follow command at 8.594 s. The leader and partner gained 76.23 m and 77.56 m toward the turn. See also the [older imposed split](../plans/cover_launch_integrity.md#the-next-turn-after-a-fresh-detour). The archived rows confirmed 16/16 early misses on the correction against zero on the parent, then 16/16 misses on both after expiry. The new experiments used the natural changes of formation above.

## Is it a mission risk in ordinary contact?

**Yes in this scene.** We saw the whole cancellation and renewed failure in a fight where the fixture supplied **no** reaction, artificial separation, cover destination, pressure, prior detection or launch interference. This matters more than the imposed split alone. We also saw missed turns on v1.26. The evidence does not establish a general increase over the accepted release.

Two AWARE soldiers advance north against a stationary opponent with four nearby walls. The mission prevents casualties. Normal engagement and default reactive choices including smoke are available. At 35 s remove opposition, at 58 s change the active MOVE, then watch for 20 s. This concentrates route edits and available cover, with short distances and no player. Exposure and actual enemy actions vary. It cannot estimate a mission-wide rate or survival benefit.

### An unprompted second decision

In `ab1-d81f803f261a`, base worker 2, encounter trial 6 on merged, both soldiers independently react to a bearing. At 9.124 s the leader chooses cover (49.15 against Press 8.80) and is admitted while attached. At 9.157 the partner walks with the leader as its anchor. The leader refuses for changed return. At 10.720 another incoming event offers two positions against Press 9.02. The leader's comparison still sees an active matching MOVE. Both parents now identify each soldier as leading itself. The partner's movement claim still names the leader.

The winner at 48.59 is admitted. At 10.753 the leader claims [920,7870] as a private return and issues `doMove` to cover. It gains 11.95 m toward the detour and holds at 17.829. Leader and partner accumulate 17.58 and 24.20 s of screening over the encounter, with no primary shots from either. At 33.788 the leader replays the point. The partner follows the leader at 36.872. Both are clear and back together by the edit at 58.145. They travel 34.82 and 28.34 m **north**. The leader still plans [920,7870]. This is the only complete early refusal and replay sequence among the 54 merged encounters in this release comparison. The outcome on another build for this exact fight is unknown.

### Assigned live groups

Six independent missions per build in the release comparison, nine groups per mission. The A/A columns have three missions per side. Each row counts groups once. Anchored means a ready comparison while aligned and alone, with an earlier partner issue, both partner parents self and the partner's current cover anchor pointing back to the leader. These are conditions observed together. A later choice can be different.

| Observation | v1.26 | Merged | Merged A/A |
| --- | ---: | ---: | ---: |
| Assigned | 54 | 54 | 27 / 27 |
| At least one leader reaction to incoming fire | 51 | 48 | 25 / 25 |
| Partner issued and observed apart at some point | 16 | 15 | 5 / 5 |
| Anchored opportunity | 2 | 5 | 2 / 1 |
| Chose a new destination at one | 2 | 4 | 1 / 0 |
| Leader reached a travel or hop call at any time | 17 | 14 | 4 / 5 |
| Leader sustained a body screen | 16 | 13 | 4 / 5 |
| Leader replayed and stayed planned north | 4 | 9 | 4 / 1 |
| Leader took the turn | 50 | 45 | 23 / 26 |
| Leader turned, both parents restored and both gained >10 m | 44 | 44 | 23 / 22 |

All thirteen missed leaders in the release comparison were clear **before** the edit. One other merged team still had work at the edit and turned. All were clear at the end. A few missions account for much of the difference. With release labelled base the release and merged builds missed 1 and 2 turns in 27 respectively. With labels reversed they missed 3 and 7 in 27. Same-build variation alone was three misses in 27. Losses to the old point are credible on both. The extra missed turns on merged are a warning. One observed early re-entry cannot explain all of them.

- Five of the nine merged leaders with a wrong replay had no anchored selection. A partner could be self-led without that claim, including while showing a different command. An acting member could suffer the same error. In `ab1-7dc3250c58a1`, release base worker 1, encounter trial 3, the partner replayed the point while the leader later turned. Seven release partners and five merged partners replayed a point. A leader-only count misses such splits.
- Even a correct warning can expire before the next mistake. In the same run, merged head worker 1, trial 7, the leader took cover while the partner had a claim and again when it did not. Both detours replayed the same goal. The second comparison would fall outside the experimental rule. Neither observation requires an explanation from the separate historical ATTACK travel study.

## Timing, attachment and the opposite obligation

### Release versus merged under the same inputs

For the simultaneous requests followed by the +1.65 s opportunity, **43/54 groups turned on each build**. Release issued the leader's first move on 54/54 and no new one at the second cue. All eleven replays came from earlier starts. Merged had eleven pre-issue return refusals followed by eleven new moves and eleven missed turns. The two smaller whole-panel runs gave 8 → 6 and 5 → 7 turns in nine groups each. The two further runs gave 16 → 15 and 14 → 15 in 18 each. The merged A/A gave 22 vs 23 turns in 27 each. Leader protection was 54 → 52 and partner protection 42 → 33. Both A/A arms screened all 27 leaders and 16 vs 17 partners. Different partner actions limit attribution.

**A first opportunity suffices.** In the activity panel the partner receives the sole initial cue and the leader first gets an opportunity at +4.5 s, with further passes through the ordinary coalescer. Engagement is allowed, smoke off. No leader task was supplied or cancelled by the fixture. In the 36 route groups per build, each had 33 first opportunities while genuinely apart, aligned and anchored. All 33 on **each** chose, were admitted, reached first issue, gained at least 2 m, sustained screening, held, replayed and missed. All those partners screened and rejoined. The other three leaders on each build turned. Merged A/A kept 1/18 vs 2/18 turns. This concentrated challenge consistently reproduces an inherited error.

The other lanes give the team a private Move to the exact same point. Now **18/18 release and 16/18 merged** preserved the private destination and the group. Every one of those successes followed the isolated decision and replay sequence. Both remaining merged actors rejoined the editable route and lost the private order. Merged A/A kept 9/9 on both sides. Compare each obligation with its own untouched control. A high average over both can conceal the wrong policy.

### Timing controls on merged

Each row uses all six merged assignments per obligation in the full paired and private panels, including the two independent sides of the same-build control and the merged sides against release and the overlay. A different group occupies each lane. These counts describe the trajectories and do not contribute extra paired treatment estimates. The private command is an array Move to the current waypoint coordinates.

| Assignment | Correct route | Kept private point | What actually happened |
| --- | ---: | ---: | --- |
| Neither cued | 6/6 | 6/6 | No cover commands. |
| Only partner cued | 6/6 | 6/6 | All partners issued and screened. |
| Both once with no later cue | 6/6 | 0/6 | All leaders started while initially attached. A single shared return can already lose the private order. |
| Both then leader at +4.5 | 6/6 | 0/6 | Only one new leader issue per arm. No ready anchored second comparison in either. |
| First leader cue at +4.5 | 3/6 | 4/6 | Three route and four private leaders had an anchored opportunity. Those seven replayed. The other five used self-follow. |
| Leader at +18 | 6/6 | 0/6 | All attached at the cue. Four route and two private pairs had demonstrated separation and reattachment. The rest never showed separation before the cue. |
| Only leader cued with partner attached | 6/6 | 0/6 | Every leader screened and returned by self-follow. |
| One partner cued in a trio | 6/6 | 0/6 | Exactly one follower remained at the cue in 3 route and 1 private case. Both remained in the others. |
| True solo, leader cued | 0/6 | 6/6 | All screened and replayed. No partner claim can explain this. |

All successful rows here also met the group check. The alternatives panel's individual Move to the same point and its 40 m offset control survived 6/6 each. These individual commands already separated the actor at setup. All twelve partners gained more than 10 m toward their group turn. In the farther-wall panel only 5/18 first offers occurred while isolated and anchored. Four of the eighteen partners never reached an observed command or hop animation call.

## Declining only the new destination

**Research treatment.** At entry to [cover_choose](../../addons/main/lib/utility.sqf#L414) remove the destination pool only on a ready incoming comparison. Require a local nominal AI leader and group, the existing nonzero matching MOVE observation without followers, no existing leader hold or owned contact leg, and another living local member whose current cover claim still names this actor as its anchor. This last observation narrows the intervention to a detour the mod is responsible for. It cannot prove the order's origin.

The [temporary insertion](probes/cover_return/anchor.sqf) supplies a separate search reason before ranking, reservation, task admission or preemption. [Held choices](../../addons/main/lib/suppression.sqf#L179), Press and otherwise eligible smoke still compete normally. Marking this as throttled would also suppress smoke. Press without a feasible move gets no movement commitment. Skipping the collection writes no movement stamp. Subsequent cues can therefore compare again. No new timer, release action or persistent memory. The existing checks at first issue, direct hops, locality, mission guards, refresh and owner are unchanged. This isolated experiment does not cover raw requests, other controllers or transfers.

### One offer

The [single-cue comparison](probes/cover_return/README.md#confirmation-on-a-single-offer) removes later leader cues. Both build orders keep YELLOW. In the 18 editable pairs per build, merged turned 0 times and the exclusion 17. On 18 private pairs per build, merged kept all 18 and the exclusion 16. The two lost points had an attached partner at the cue and no exclusion. All partners screened.

- **Matched exposed opportunities.** Seventeen route pairs and sixteen private pairs had an anchored opportunity on both sides. All 33 merged leaders reached protection, averaging 8.59 s on the route and 8.40 s on the point. All 33 excluded leaders stayed exposed and selected Press. All retained the correct final plan. Physical success rose 0 → 16 for the route and remained 16/16 for the point. In `ab1-a08eb95cbb94`, base worker 2, trial 0, the excluded leader ended on the new west plan but gained only 0.05 m. Its partner gained 1.22 m. Count the failure. The reason for the pause is unknown.
- **Controls.** The six trios per side had exactly one remaining follower at the cue. Every leader moved, screened and turned. Five groups per side passed the stronger travel check. All six unprompted solo routes and all six unprompted solo points per side succeeded. With merged against itself, the paired single-cue actors turned 0/9 vs 1/9 and kept 9/9 private points on both sides.
- **Smoke available.** With smoke explicitly supplied and enabled, all eleven matched single offers per obligation still lost leader screening. Press won the exclusion. In separate repeated lanes the overlay recorded eight smoke wins, seven observed releases and only two groups with sustained VIEW denial while FIRE stayed open. Across those six route and six point lanes it kept six turns and two points. Merged kept zero turns and six points. A smoke alternative can help but does not repair the return rule.

### When new evidence keeps arriving

The activity arm permits engagement and supplies nine leader passes over 5.2 seconds. Each comparison has six missions per side. The table is **all assignments** against the overlay, independent of the release comparison. Each protection window is the first 12 s from the leader's first cue. Partner screening starts at its own earlier cue. Both shot counts use the leader's window.

| Result | Route merged | Route exclusion | Point merged | Point exclusion |
| --- | ---: | ---: | ---: | ---: |
| Assigned | 36 | 36 | 18 | 18 |
| Correct leader and group | 2 | 36 | 18 | 6 |
| Reached a movement call, gained ≥2 m and screened | 36 | 7 | 18 | 12 |
| Leader seconds screened, mean | 9.17 | 0.90 | 9.14 | 4.46 |
| Partner screened | 36 | 36 | 18 | 18 |
| Leader shots / partner shots | 0 / 9 | 158 / 53 | 0 / 0 | 38 / 59 |
| Leader comparisons / collections | 105 / 36 | 300 / 7 | 53 / 18 | 102 / 12 |
| Leader admissions / running fire tasks displaced | 36 / 0 | 7 / 4 | 18 / 0 | 12 / 6 |
| Partner gain toward intended objective after edit, mean m | 9.20 | 35.46 | 38.32 | 51.40 |

**Matched opportunities.** Require an exposed, aligned opener, previous partner issue, separation, existing anchor and ready comparison at the first leader cue on both sides. In 34 matching route pairs the overlay gained 34 correct turns at the cost of 27 screens. In 15 matching private pairs the overlay **lost nine orders and six screens**. All nine losses followed later shared launches. The other six leaders stayed exposed and preserved their point. All 49 merged leaders moved and screened. No stored alternative is credited with protection.

**A counterexample to adopting the restriction.** See `ab1-ecb8e24d8985`, activity trial 6, head worker 7. At 8.838 s the leader is alone, the partner holds a mod STOP with this anchor, and Press wins the restricted comparison. At 9.535 s the partner is again attached and a fresh pass can compare destinations. The leader saves a shared return, hops, holds, and at 30.629 follows self. Both are free before the waypoint edit. The leader turns, the partner continues to its private point. In all twelve point losses with the overlay, both parents on the partner end up pointing to itself. Nine had an earlier exclusion. Three were already outside the rule. A later launch can be completely valid under the existing checks and still erase the obligation.

**Activity and cost.** All 375 excluded activity comparisons selected Press. The 54 leaders made 402 comparisons instead of 158, but only 19 collections instead of 54. We did not time CPU cost. A later launch displaced ten running fire tasks. Only one of those handles had fired in the preceding second. During the common window, 43 leaders fired on the overlay and none on merged. No leader fired during its owned hold, and none accumulated held time with recent personal sight and a clear view. The walls screen both directions. Shots with an invulnerable contact measure participation, with no evidence of hits, damage prevention or a better fight.

**After a simultaneous start.** In the independent overlap comparison the overlay protected 54/54 turns against 39/54, with 45 vs 54 leaders screened. Partner screens were 32 vs 33. Only three pairs had the same initial refusal and isolated opportunity. All three gained the turn and lost a screen. The unequal number of qualifying events (9 vs 15) makes the unconditional difference a poor measure of effect per veto.

**Live cross-check.** Merged and overlay kept 47 vs 50 leader turns in 54 groups each. Both achieved 42 whole-group successes. The difference in leader turns is the same size as the smaller A/A's three-turn gap. All five overlay leaders reaching the narrow exclusion turned, while four other leaders still replayed and missed. Two merged groups in this comparison were still busy at edit time. Keep those observations separate from the after-release proof. Live activity varied, with 12 vs 14 screened leaders, 19 vs 17 screened partners and 512 vs 533 leader shots. One restricted comparison selected Stay and four selected smoke. In two live cases the leader yielded at launch, then encountered nine or ten restricted comparisons. Both turned. No Continue win was demonstrated on that path. In the passive alternatives panel all four excluded comparisons had smoke on offer and chose Press. The individual and offset point controls all kept their points.

## Recommendation and human checks

1. **Retain the current launch protections and cooldown correction together for diagnostic play.** Keep both waypoint checks, including through direct hops and fallback. A genuine change during startup is a reason to yield. A later, stable yet ambiguous MOVE is a different permission question. The [archived calibration](../plans/cover_launch_integrity.md#fresh-incoming-fire) shows that reverting the timestamp would cost 16/16 wall protections and 16/16 smoke releases at nine seconds. Its later failure also recurs after expiry. Reinstating it only moves the problem in time.
2. **Keep this open before acceptance.** The smallest restriction tested here protects the isolated choice by leaving the underlying order in place. It can have a high cost in protection, misses cases with no live anchor and can shift the next decision onto an unsafe shared return. The live whole-group comparison supplies no net case for shipping it. Do not change the executor, formation refresh or mission permissions to compensate. No new timer, standing classifier, unconditional follow, saved-point rule or blanket solo veto is justified.
3. **The policy decision belongs to the maintainer.** Treat a matching, otherwise indistinguishable team or private point as an explicit compatibility limit unless the mission can state which obligation survives. A cooperative mission could forbid the detour or positively identify an editable route. That would supply information the tested observations lack. For unannotated orders, decide whether preserving an editable route warrants declining newly ambiguous detours even when that sacrifices protection, and whether later loss of a private team order remains acceptable. If both obligations are hard requirements across repeated cues, the anchored exclusion fails. My recommendation is to keep v1.26 as the accepted reference pending that decision. It shares the defect.

**Playtest before deciding.** Use the same familiar mission and an editable two-member advance beside a wall on v1.26 and fixed `e98f9f6` with defaults. Include a real team Move to the same point, a third member who stays, and solo. Let the partner react first. Try one pass, another during separation and one after regroup. Edit only after travel and hold release, then make a second turn. Record the owner at levels 30 and 70, first visible step, actual shelter, participation or blind waiting, repeated task changes, commands and both soldiers' next two legs. Compare shelter forfeited with visible pauses and missed participation. Preserve the [full launch checklist](../plans/cover_launch_integrity.md#combined-human-checks).

Use the [passive recorder](probes/movement_authority/manual.md) on the issuer and owner for genuine player Move, Stop and regroup, then Zeus waypoint edits, takeover and release. Include SP, hosted remote leadership, dedicated and HC transfer while pending and holding, and JIP. Neither a scripted array nor an AI-issued radio command establishes player acknowledgement, selection, hidden order semantics or locality across transfer. No human playtest was performed here.

## Evidence and verification

[Replay guide and readers](probes/cover_return/README.md) · Main checkout `tmp/cover_return_research/index.html` and `README.md`. See the individual worker logs, path plots, `tables/`, analyzer reviews, `manifest.json` and `SHA256SUMS`. Raw evidence is local and ignored. Check the mounted digests, not the common displayed version. Active roadmap, workpad, production addon, settings and stock registry are unchanged.

- **16 measured runs, 101 mission pairs and 1,818 group assignments.** Each mission contains nine correlated lanes. One process per scenario, side and repeat. Identical mission PBO within each pair, build labels reversed across batches, no random synchronization. The first eight runs use clean fixture `0d96eaf`. The remaining eight use `02d5759`, which only adds the confirmation launcher. The main mission hash stayed unchanged. The second mission is analyzed separately. Each assigned group counts, including every missed opportunity.
- **Analyzer.** Original bundle verification and separate reviews for each run. Combined reviews with matched A/A evidence covered 378 metrics each for release and overlay against merged (367 measured on both), 54/54 for the parent comparison and 108/108 for the single-offer and smoke confirmation. The live panel has no scripted cue fields. Use the assignment tables for opposite obligations and the rare-event subsets. Three of the main live groups had outstanding work at the edit. All 1,818 groups passed the movement cleanup check at the end. The reader recovered 3,610 member outcomes and 3,459 leader comparisons. Offline replay reproduced all four tables and four combined reviews byte for byte. A missing journal entry and a modified CSV were both rejected. The analyzer excluded no measured run. The first measured overlay run had spot host checks. Eight-second samples in the other fifteen runs showed only their own bCombat workers, with peak sampled CPU pressure some avg10 of 0.14%. No CPU isolation. The two development pilots briefly overlapped.
- **Stock verification at `cfe2799`.** HEMTT 1.22.0 check and build without binarization, Python 3.14.10 harness self-test and all 55 analyzer tests passed. Dedicated plus HC run `c0849ef2` passed 70/70 on ten shards, no skips, HC locality passed, zero harness script errors or warnings. A shell wrapper tried to set zsh's read-only `status` after completion. The saved suite verdict and RPT show the completed pass. All 202 measured workers logged the allowlisted Linux pre-init `a3_characters_f` notice. The stock suite covers the merged addon. The export had HEMTT checks and the opt-in comparisons only. No overlay HC or release qualification is claimed.
- **Earlier evidence.** [Offline review](probes/cover_return/README.md#historical-evidence) checked the archived comparison indexes and release bundles, verified matching addon trees and regenerated the historical full review byte for byte. The historical `2c6a12f` release proxy has the same main PBO as `9ad144b` but different mounted packaging. Historical studies remain at their original pins. The new release runs use `9ad144b` directly.
- **Calibration.** First single-worker pilot `ab1-ed2cb3db86df` failed with `Error Generic error in expression` in the observer's distance subtraction. Excluded in full. Parenthesized the first distance, separated individual partner scoring and observed shots at the event. Fresh merged A/A `ab1-8087fcb959e6` passed and motivated the extra early window, reaction and exit journals and final position reads. Both development batches are archived separately. No pilot value enters the comparisons. Observer reads and buffering can change scheduling. These are behavioural outcomes under observation, without a claim of uninstrumented timing or deployment prevalence.
