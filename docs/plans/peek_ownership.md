# Returning from an interrupted initiative peek

[Formation and orders](../decision_roadmap.md#formation-and-orders) · [Cover and movement duties](using_cover.md#movement-duties-and-voluntary-searches) · 17 December 2026 · Contributor candidate on `codex/peek_ownership` from [search ownership](voluntary_move_ownership.md) at `12a29dc`

**Accepted on master · 18 December 2026.** The maintainer playtested the combined build at `f913181` and approved [integration in `aa68412`](using_cover.md#combined-playtest-and-integration). The original contributor results below describe earlier builds. Released in v1.28.

## Decision and scope

A leader steps out to see a threat. Two members fall back in. A close pass sends the leader to shelter before the step ends. The leader should be free to take a later mission waypoint. If the mission gave a personal Move, even to the same point, preserve that duty.

The independent investigation on the separate local branch `codex/interrupted_peek` (see `git show 0d051ab:docs/research/interrupted_peek.md`) reproduced a surviving MOVE / LEADER PLANNED after self-follow. In the two-trip traces, cover saved and replayed that step twice. I checked the group command callbacks in the archived `returntest/search-1.rpt`. Each returning member produced NO CMD while the leader still read MOVE at its own point. A personal replacement can clear the leader itself, including at zero separation. At the base revision the [peek task](../../addons/main/lib/task.sqf) tried cleanup on both the walk exit and the task exit, even when only a reservation existed. Its generic two-metre check could erase a private order. The cover launch had lost the origin by the time it read the live Move.

## Proposed change

Use the existing [owner](../command_ownership.md) and executor. This corrects command authority after the ordinary comparison. Keep choice, urgency, cooldown, direct hop, hold, route alignment, search and generic movement rules. No new movement command, retry, one-frame delay or setting.

- At scheduled startup, recheck the live task, admission order, freedom to shift and local AI control before issuing the actual step. A reservation permits no cleanup command.
- Attach evidence of the actual issue to the local owner. Use the group watch to detect a clear on **this actor**, a leader change or departure. Require the original local actor, leader, group, current permissions and matching Move. Yield on a replacement, ATTACK, lock, takeover, death, scope or locality loss. Spend the existing cleanup command at most once.
- If a matching personal step survives interrupted leader cleanup, test declining that spent point at the first real cover claim. Include separate yield then cover. Keep an ambiguous duty, a formation anchor and a matching editable route on the existing paths. Do not promote a failed launch into a movement claim. Verify that subsequent detours and private orders cannot reuse spent evidence.
- Test the ordinary free leader with no prior duty. Measure arrival, shelter and subsequent physical progress. If preserving the route loses useful shelter or urgent defence, record the cost before broadening the design. A later order invisible under ATTACK remains unresolved.

## Verification

Add focused VR tests and a controlled benchmark with the two returning partners, repeated detour, intact control, same and nearby private orders and a later waypoint. Inspect command and claim transitions, movement and exposure. Check HEMTT, harness self-test, ten fresh focused copies, full HC suite, full comparison against master and repeated focused comparisons against the parent and itself with the [analyzer](../../tools/benchmark_analysis.md#standard-behaviour-review). Retain contrary outcomes. Human player, Zeus and multiplayer cases remain separate checks.

## Amendment after the first pilot

At `35b8490`, a scripted Move to the same point **after** two members rejoined defeated the clear check. The returning leader had no synchronous command callback. A new MOVE callback showed the old point again. The earlier pilot `ab1-afa97cc3c475` and both returning repeats in `ab1-df84fbe98b2d` lost this assignment on both builds. The second probe also found no synchronous clear on nearby replacements after the members returned. A changed point still withdrew the candidate's cleanup authority.

In `b4de6e30`, at the JOIN callbacks the actor led both members. At the next MOVE after a personal replacement neither still followed this actor, including when one was also given its own Move. A sibling's Move alone left the other attached. Intact self-follow retained both. Test a conservative veto when the previously observed followers have **all** gone on a MOVE event. This cannot prove authorship. Use it only to discard authority and let the ordinary private policy stand. Check concurrent orders and a lone sibling order separately. Preserve the pilot evidence.

## First plan on a dedicated server with an HC

At `0205ba3` the fresh transfer actor had a real Move and lost the local evidence before handoff. The diagnostic in `c1c0bddd` bracketed issue frame 865 and a MOVE callback on 866. On this actor the command was MOVE but the plan still read DoNotPlan, all local eligibility checks true. The requested point settled later. Waiting before admission did not help. Preserve the pending issue across an initial unplanned notification. Require a live personal plan before cleanup or retirement. An observed command clear is still decisive from the instant of issue. Recheck actual HC transfer and all movement controls.

## Candidate

The implementation at `f63b35f` shares the existing group observation helpers with the search candidate. Only the [peek task](../../addons/main/lib/task.sqf) and its interaction with cover change. The [owner](../../addons/main/lib/owner.sqf) keeps the issuing script handle, local soldier, group, leader and requested point. This is evidence of an issue, never admission to movement. The group's existing CommandChanged, LeaderChanged and UnitLeft handlers are shared. No additional movement command, side issuer, timer, setting or per-frame callback.

| Decision point | Rule |
| --- | --- |
| Scheduled launch | Recheck the current task, local AI control, strict admission order, empty command, readiness, slot and movement guards in the same unscheduled block as the step. A veto can free the reservation, with no movement or stance to undo. |
| Command observation | A clear on the actor itself withdraws the issue immediately. An unplanned first notification can precede the first real plan. It gives no permission to act. When a leader's JOIN shows returning members, remember those observed members. If a MOVE then shows **none** still following this leader, give up authority even at the identical point. Neither a surviving follower nor a quiet group proves authorship. |
| Walk exit and preemption | Require the original local owner, current permissions and a live MOVE / LEADER PLANNED within 0.1 m horizontally of the recorded step. Consume the script handle before the first cleanup command. End a nonleader’s movement under its existing rules. Only the original leader's still-planned step can remain relevant after that. Release only a walking stance set by this task. A superseded walk cannot start a look or a fire task over a visible replacement. |
| First real cover claim | Recheck the surviving evidence, self leadership and plan after admission. Spend the evidence without transferring it to the hold. A shared route keeps the existing waypoint treatment. An ordinary unmatched personal plan matching the spent step supplies no prior duty. The formation and Halt fallbacks still apply. A free leader therefore releases on arrival. A rejected launch discards the handoff. |
| Later actions | No second claim or replay can inherit the peek evidence. The command watcher, task, existing sweep and locality and death handlers discard invalid evidence. A visible ATTACK, takeover, lock, change of leader or departure prevents new authority. No search refresh or resumption change. |

The cleanup command can fail to clear the engine plan. A leader can also finish a short step without an interruption. There is no extra follow command for that outcome. Active histories can be lost between observations. Arma still does not tell this code who wrote a command. In particular, an order with no distinct local signal can be mistaken for the old one. Concealed orders under ATTACK, the matching waypoint convention and a scripted group move remain separate limitations. Multiple simultaneous attachments and detachments have no general attribution rule.

**Known regression.** A new personal order can detach every member who just rejoined a peeking leader. Independent new orders to all those members can do the same. In the second case the leader may still owe only a group route. Withdrawing cleanup authority preserves the possible private order at the cost of a turn in this control. A single member's reassignment left the leader in charge of the other and did not cause this withdrawal.

**Independent close-pass checks.** The coordinator ran two paired repetitions of the sibling study's `returnPlain` on `12a29dc` and `f63b35f`, leaving the peek script untouched. A round passed the actor. The fixture supplied a fixed diversion, with no guarantee of directional shelter. In the single, second-trip, delayed and edited lanes the parent saved and replayed ten steps. The candidate saved and replayed zero. STOP at activation changed 8/8 to 0/8. Correct final west plan with over 10 m gain improved from 0/8 to 8/8, mean gain from −11.97 to +19.80 m between 19 and 36 s. In an earlier `0205ba3` pair, four candidate leaders had the right plan but only one advanced over 10 m, with one timed-out trip. Plan and travel can still disagree.

The coordinator also crossed private and member orders with the close pass. Local evidence is under `tmp/peek_ownership_review/replay_f63b35f` in the coordinator's handoff. Each result counts both repetitions.

| After members joined the peeking leader | Parent | Candidate |
| --- | --- | --- |
| Actual same-point personal Move on the leader, one or two members returned | 0/4 captured and replayed | 4/4 captured and replayed |
| Reassign one of two members, no leader replacement | 0/2 correct turns with gain | 2/2 correct turns with gain |
| Reassign **both** members, no leader replacement, then a delayed diversion | 2/2 correct turns, +25.07 and +35.34 m | 0/2 correct turns, −15.96 and 0.00 m |

In the delayed case the observer still requests cover after the task has yielded. The loss also appeared on `0205ba3` (−16.65 m against +39.69 m). This is a repeatable cost of the conservative choice. The controls establish neither its incidence in missions nor the overall value of the trade. Keep acceptance with the maintainer.

**Before the scheduled step.** The coordinator also observed all 14 supplied private plans at the first sample on the candidate, against two coincident points on the parent. The candidate issued no step across those 14 orders, two Stops, ten waypoint activations or six lock cases. Each of the ten waypoint leaders gained over 10 m by 16 s, then made little additional progress after the same goal was reasserted. Late progress was also limited without initiative.

**Cost without cover.** In two repetitions with only peek cleanup, six leaders received a personal Move to the same point, 1 m away or 2.1 m away. The number reaching within 1.5 m of their assignment before 19 s rose from 2/6 to 6/6. Correct subsequent west plan with over 10 m progress fell from 4/6 to 0/6. Protecting the private order did not guarantee progress on the later waypoint.

## Checks and fixtures

The [new VR regression](../../tools/test_harness/bcombat_test.VR/tests/test_peek_return.sqf) uses deliberate long steps behind a screen so the changes arrive during a walk. It covers abandonment before issue, a new Stop, identical and nearby Moves, pending launch replacement, simultaneous sibling orders, a second detour, withdrawal and one cleanup. It calls the real member movement issuer directly for the subordinate check. Player leadership and detected ATTACK use predicate substitutions. The Zeus case supplies the remote-control marker. The [locality case](../../tools/test_harness/bcombat_test.VR/tests/test_hc_locality.sqf) transfers a real issued step and verifies that neither the HC nor the returning server inherits its evidence.

The [comparison](../../tools/test_harness/bcombat_test.VR/bench/bench_peek_return.sqf) uses ordinary three-metre initiative choices. Full detail, near a wall, a previously seen inert target, COMBAT, BLUE except for the decision, native attacks and the leader FSM off. There is no live incoming round. The benchmark calls the ordinary cover dispatcher with a fixed screened mark behind a second wall. The normal maintenance tick is suspended. Five members include two given independent Moves and two stopped, then either left stopped or told to rejoin. Every actor has its own group. Nine trials within a scenario share a simulation.

- Offer a single detour, a second after release, an editable turn, or an explicit yield then a delayed detour. These four lanes should finish west. A west plan requires MOVE / LEADER PLANNED within 0.1 m. Count a turn only with more than 10 m gain between 19 and 38 s.
- For personal replacements issue at 1.05 s, at 0, 1, 2 or 2.1 m west of the step. Check the actual settled plan before the 1.45 s interruption. The late case receives a separate east order at 16 s. Record actual replays, personal plans from 17 s and nearest sampled distance. A short Move can complete before 38 s. Final displacement and terminal plan are separate.
- At 11 s request release for the repeated trip only, then at 11.5 s offer another detour if free. At 16 s activate the waypoint, south first in the edited case. At 17 s advance any remaining owned hold's cap. Edit west at 19 s. The benchmark checks a free owner before the second request, checks the enlarged decision journal never fills and restores its capacity.
- Sample independent FIRE geometry, proximity within 3 m of the supplied mark and ownership of STOP from 9 to 11 s at roughly 0.15 s intervals. Before waypoint activation take another protection and distance sample using the second mark in the repeated case. A screened low or chest ray alone cannot prove engagement, survival or sustained protection.

### Corrections during testing

The [first pilot](../benchmarks/peek_initial/index.json) and [second pilot](../benchmarks/peek_replacement/index.json) are preserved separately. Both used parent PBO `486d924c06ff` and candidate `7d760a0011ce`, with uncommitted fixtures at `35b8490`. Analyse individually because their mission inputs differ.

| Pilot | Finding | Why the final test differs |
| --- | --- | --- |
| `ab1-afa97cc3c475`, 1 repeat, 18 trials per side, mission `1c8ca3894bbf` | All four returning route cases turned on the candidate and none on the parent. Both lost the returning same-point replacement. The 2 m and 2.1 m east offsets did not show an active assignment by interruption on either build. | Those points were close to the start. Use west offsets, check the actual plan, count a second claim only after a free hand-back and enlarge the log to avoid truncating two trips. |
| `ab1-df84fbe98b2d`, 2 repeats, 36 trials per side, mission `d382abbbb3c0` | Each side saw a synchronous clear on 8/8 waiting private orders and 0/8 with returning members. The candidate replayed 8/8 and 6/8 respectively. Both returning misses were exact replacements. Neither of the parent's returning exact orders survived either. | Withdraw authority when all observed followers detach on a Move. A waiting same-point replay could also reach its mark before cutoff. Measure intermediate plans and nearest approach. |

The analyzer checked both pilots and excluded neither. The original files remain the evidence for the unchanged endpoint counterexample. Treat the first pilot's possible journal truncation and unqualified close inputs as limitations. Neither pilot supplies a matching same-build reference.

- In VR run `5af78a1c`, disabling the whole mod to test scope withdrawal invalidated every actor. Restrict scope loss to one actor. Runs `514aae40`, `0a8ddbf0` and `b4de6e30` then showed the surviving replacement after self-follow and a missed same-point replay. The first attempt at removing diagnostics, `ef9c90c4`, had two RPT script errors from leftover test instrumentation and is invalid. In `2e7d149d` a second request on one copy overlapped the first trip. Wait for that trip to finish independently of the private actors.
- Ten copies at `6b1b4b0` passed the new regression and search tests but failed to establish the live peek transfer precondition (`f1e0fcbb`). Two more copies (`cc9b5502`) and a diagnostic setup (`530433b0`, stopped early) still lost the evidence. Moving the setup and waiting for a free leader did not fix it. In the isolated `c1c0bddd` trace, the owner received the MOVE callback before its matching plan. The local log and probe are preserved as `tmp/peek_ownership/peek_diag.rpt` and `tmp/peek_ownership/peek_diag.sqf`. The probe records MOVE with `[[0,0,1e+09],"DoNotPlan",false]` and the interrupted owner confirms intact local permissions. The corrected test requires a real settled plan before handing off. Copies of the verified suite and repeat RPTs and the raw journal recount are also in `tmp/peek_ownership/` in this worktree. Historical suite `526ea6f9` and master comparison `ab1-0d4e627d9eab` were retired before completion and supply no result.

### Final verification

Pinned gameplay and fixtures at `f63b35fe346b6d167b96e4e39837ecd2cf7ef9d3`. HEMTT 1.22.0 check, build, harness self-test and 55 offline analyzer tests passed. `python3 tools/run_tests.py --hc -j auto` passed 75/75 on ten shards (`0a258cda`), including `test_hc_locality`, with no skips or harness diagnostics. Ten fresh server and HC pairs (`e4434923`) passed `test_peek_return`, `test_search_return` and `test_hc_locality` 10/10 each with no skips or harness diagnostics.

**Focused comparison.** Run `ab1-674adfebe15f` used the [parent candidate](voluntary_move_ownership.md) at `12a29dc` and this branch at `f63b35f`. Mounted mod hashes begin `b3283ce1abdb` and `cc015a5c7984`, PBOs `486d924c06ff` and `c8c1f5b3c149`. Arma Linux 2.22.154089, CBA 3.20.0.261124, clean mission `114b66e05e3b`, server config `0d64c55dd1b3`. Each build ran 54 trials in three repeats. All 54 leaders chose and planned the shift. All 60 detours including the six second trips started and reached cover on each build. No terminal STOP or claim. The largest journal had 12 entries, capacity 40.

| Case | Parent | Candidate |
| --- | --- | --- |
| Two returning members, original step, west plan at 38 s | 8/12 | 12/12 |
| Same cases also gaining over 10 m west | 0/12 | 12/12 |
| Mean gain west, individual range | −15.18 m (−16.33 to −13.44) | +19.05 m (+12.17 to +30.93) |
| Captures and replays of the step in those 15 trips | 15 and 15 | 0 and 0 |
| Members stay stopped, west plan with gain | 12/12 (+25.80 m) | 12/12 (+26.75 m) |
| Mission replaces the step by 0, 1 or 2 m before interruption, actual private plan after cover | 0/18 | 18/18 |
| 2.1 m replacement resumed | 6/6 | 6/6 |
| Later private Move, final plan and over 10 m gain | 6/6 | 6/6 |

The returning leaders turned 0/4 versus 4/4 in each repeat. Their 11 s owned stops changed 12/12 to zero. All 12 remained screened at 11 s and at waypoint activation on both builds. The mean distance to the current mark at activation was 1.23 versus 1.21 m. All were screened throughout the 9–11 s samples, mean fraction within 3 m 1.000 versus 0.993. An arrival can still include a brief stop and immediate release. In candidate repeat 1, returning `again` retired the peek at 16.263 mission seconds, released the first arrival via self-follow at 23.010, then released the second with no command at 29.628. The selected wall supported early release here. There is no live opposition in this comparison.

Every pre-interruption private input was planned at 1.45 s. In both builds the 12 replacements with waiting members all produced a synchronous clear and the 12 with returning members produced none. In the returning case the two members were following at 1.05 s. Neither still followed this leader at 1.45 s after a replacement. The candidate replayed all 24 settled personal inputs. All six identical replacements came within 0.05–0.27 m of the point and then showed the west plan at cutoff. Counting only a final personal plan would miss them. Of the 18 inputs within two metres, 16 reached within 1 m. Two returning actors in repeat 2 only reached 3.02 and 2.74 m. The 2.1 m controls reached within 1 m in 5/6 versus 6/6. Less westward progress across mixed lanes can mean a private order survived. Split the original CSV by `scenario` and `lane` before interpreting it.

**Same-build variation.** In the [archived comparison and matching reference](../benchmarks/peek_ownership/index.json), the analyzer checked all original digests and excluded neither run. Each had 74/74 comparable metrics with measurements on both sides and all 74 matched. I recounted claims and replays from the CSV and checked all 216 owner journals and command streams against the logged release and callback counts. The maximum journal length was 12 on the candidate and nine on the parent.

In `ab1-91690bef9b31` both sides used the identical parent PBO and the same clean mission. Both turned 0/12 after reattachment, despite both showing the west plan at cutoff on 9/12. Mean gain was −14.69 and −13.73 m. The waiting route controls turned 12/12 on both sides. Both lost all 18 near or identical active private inputs and resumed the six 2.1 m replacements and six late orders. In head repeat 1 the returning delayed request was abandoned before launch with “new order before launch”. That leader was exposed at the turn and made no progress. The original assignments are retained, with 60/60 and 59/60 observed claims and arrivals. This is variation in an unopposed fixture.

Reproduce at `f63b35f` with the seeded Linux environment. The baseline in the focused runs is the direct parent branch. Read the two pilots individually because they have different mission inputs.

```sh
hemtt check && hemtt build --no-bin
python3 tools/run_tests.py self-test
python3 tools/run_tests.py --hc -j auto
python3 tools/run_tests.py --no-build --hc -k test_peek_return,test_search_return,test_hc_locality -j 1 --repeat 10 --timeout 500
python3 tools/run_tests.py ab --base 12a29dc --head . -k peek_return --repeat 3 -j 6
python3 tools/run_tests.py ab --base 12a29dc --head 12a29dc -k peek_return --repeat 3 -j 6
python3 tools/run_tests.py ab --base master --head . -j 12
```

Review the original bundles from the completed branch.

```sh
A=docs/benchmarks/peek_ownership
python3 tools/analyze_benchmarks.py "$A/ab1-674adfebe15f" --baseline 12a29dc --noise "$A/ab1-91690bef9b31"
python3 tools/analyze_benchmarks.py docs/benchmarks/peek_initial/ab1-afa97cc3c475
python3 tools/analyze_benchmarks.py docs/benchmarks/peek_replacement/ab1-df84fbe98b2d
```

### Comparison with master

The master baseline was `c9f0af4407dc9c2b3d929cb0a166561452c2ca05` (mounted mod `53353b115931`, PBO `25a651b3628f`). This comparison includes the parent search change. The gameplay PBO, mounted candidate and mission match the focused run. I kept the original bundles and worker logs under `tmp/peek_ownership/ab/` in this worktree.

1. Exclude the whole initial 12-worker run `ab1-178ff1443044`. During [cover hold setup](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_hold.sqf), `head-s4` reported `squad_sustained_20s` trial 2 with `slot 0.0 m away, cmd=ATTACK` and failed the formation requirement. Its complete 1,148 rows and 3,240 metrics supply no eligible comparison. The retired earlier run also showed this setup failure on master, trial 3. This does not establish attribution to either build.
2. Isolate the failed scenario without changing its preconditions. In `ab1-d72c5eb1e5db`, all four soldiers per side held and rejoined with zero final STOP. The analyzer accepted 15/15 metrics. Mean rejoin from last pass was 13.55 s versus 14.05 s. One repeat on each build.
3. Rerun the complete comparison on the same Git pins. Both the isolated and fresh full runs used the clean fixture checkout at `15e95aa`, identical to `f63b35f` under `tools/`.

```sh
python3 tools/run_tests.py ab --base master --head f63b35f -k bench_cover_hold --scenario squad_sustained_20s -j 2
python3 tools/run_tests.py ab --base master --head f63b35f -j 14
```

**Fresh full result.** `ab1-60fd22a5073a` passed 145 scenarios across 28 benchmarks, one repeat, 574 rows on each side, all 14 workers successful. The analyzer verified all four original files and excluded nothing, with 3,240 comparable metrics and 3,079 measured on both sides. This comparison has no matching master A/A. The focused reference uses the separate parent branch. I also checked the 36 raw issue streams and owner journals against the full comparison's peek rows.

- In the returning route cases, correct plan with gain changed 0/4 to 4/4, mean −11.22 to +22.78 m. The candidate had no personal replay in those five trips and all four leaders were screened at the turn. Master replayed four steps. Its delayed request was vetoed before launch and the actor was exposed at the turn. Waiting controls turned 3/4 to 4/4. On master, the leader taking two trips gained 9.23 m. The candidate resumed all six near or identical assignments against zero on master, and all six came within 0.43 m. Both builds resumed both 2.1 m orders and both late assignments. One candidate 2.1 m order in the returning group came no closer than 3.43 m during observation. No final STOP or claim.
- The existing cover route panel resumed all 8/8 editable routes per side without a replay or terminal STOP. Edits after cover showed larger mean leader gains (65.33 to 91.30 m) (Leader gains read 2 to 3 m long on both sides: [correction](perceived_evidence.md#verification-of-the-shared-route-fix).) and larger mean maximum gaps (25.98 to 36.05 m). In the separate formation turns all four leaders per side had an east plan, mean east gain fell from 57.53 to 47.95 m and mean maximum gap rose from 44.03 to 58.35 m. In sustained fire all four units per side held and rejoined.
- In the original search panel, planned turns with progress changed 0/20 to 19/20. The one pursuit member without a detour had the route but gained only 8.0 m. All eight private and eight unsuperseded searches per side continued with progress. Neither build had a qualifying ATTACK in the six concealment attempts. This does not settle hidden-order behaviour.
- Live observations were mixed. In the 150 m RED lull west shifts per soldier averaged 0.25 to zero and shots 40.6 to 34.5. In the damage lull shifts rose from 0.25 to 0.50 and shots from 25.8 to 48.15. Normal advance rose from 36.50 to 42.35 m but mean northward gain in the following 50 s without opposition fell from 138.70 to 103.15 m. Normal advance with damage rose from 33.85 to 60.30 m. RED attack advance rose from 21.15 to 39.75 m while loss share changed from zero on 1/2 measured groups to 0.05 on 2/2. The analyzer also highlighted a change from one to four crouching soldiers at cutoff in four 100 m live cover-choice trials. Two groups per side in each lull, advance and attack comparison and no matching live A/A give little basis for causal claims.

## Original handoff

Local contributor branch `codex/peek_ownership`, based directly on `12a29dc`, verified gameplay and fixtures `f63b35f`. Subsequent commits cover documentation and benchmark evidence only. Combined verification and human acceptance followed on the evaluation branch.

The original recommendation was to playtest the fixed candidate alongside the parent. It protected the demonstrated private orders and stopped the reproduced double replay. The cost when both followers leave and the slower later turn without cover remain playtest risks. Keep both in mission checks, including a lone remaining follower, early withdrawal before a plan settles, an editable first waypoint, a concealed order emerging after ATTACK, player Move, Stop and Return to Formation, Zeus takeover, transfer, hosted play and JIP. Compare actual movement and protection across the [manual checks](../../tools/AGENTS.md#manual-release-matrix). The coordinator owns roadmap changes and integration.

## Combined evaluation follow-up

The starting build is `137aa5b`. A maintenance sweep immediately after `doMove` lost the step in three of three controlled trials while the engine still reported MOVE with DoNotPlan. The soldier kept moving. This is a forced ordering, with unknown frequency in play. A separate member pilot observed self-follow returning JOIN or normal completion with an empty command. The review also identified a member cleanup that can leave MOVE visible.

- Preserve a pending issue across observation until the first matching plan, within the existing six-second walk. A pending issue never authorises cleanup or cover capture. Preemption, a clear, a mismatch or loss of authority must still retire it.
- Finish a verified member walk and decide on the initial look or fire handoff together. Do not transfer a member's step to cover. Recheck the order after any sleep, including during a watch.
- Exercise the real sweep, scheduled issue and member task with blocked, visible and replaced orders. Compare movement, watch and fire handoffs with the previous combined build. Keep the existing benchmark for interrupted routes and personal orders. Run the server and HC suite and compare with master.

### What changed

At `4caed1e` an unconfirmed MOVE with DoNotPlan keeps its issuing task under observation. The command watcher, maintenance and walk use the same owner check. The walk waits for the first matching plan before accepting readiness, distance or sight as a reason to stop. Its original six-second bound still applies. A command clear, different plan or permission loss can still withdraw the step immediately. Ending a pending task discards its evidence without issuing cleanup. After confirmation, a return to DoNotPlan loses authority.

The last verified stop and first watch or fire decision now run together. A member can finish with MOVE still visible in that call if the plan is pending or matches its step or current position. After sleeping, a member MOVE vetoes the handoff. A leader still needs its surviving evidence to act over MOVE. The three-second watch remains conditional on no assigned target at issue. Fire still goes through task admission. No new watcher, additional movement order, timer or setting.

### Verification on the combined candidate

[Completion regression](../../tools/test_harness/bcombat_test.VR/tests/test_peek_completion.sqf) · [Interrupted orders](../../tools/test_harness/bcombat_test.VR/tests/test_peek_return.sqf) · [Benchmark](../../tools/test_harness/bcombat_test.VR/bench/bench_peek_completion.sqf)

- The earlier `sameMid` failure reproduced on both `c89433f` and `137aa5b` with the preceding HC test order. In both, `new order before launch` protected the personal replacement directly. The combined actor was already within 0.6 m at inspection. Only that explicit refusal, no diversion command or claim, and an observed personal plan or arrival can bypass the hold assertion. Settled replacements must still reach a hold and replay.
- Against the exact same completed test mission, `137aa5b` lost pending authority during the forced sweep. The revised task kept the walk through confirmation and reached the look. Cancelling before a plan left no cleanup right. The sweep is deliberately forced at the vulnerable instant. Its incidence in ordinary missions remains unknown.
- In the member fixture a formation gate is substituted to exercise the executor. The native stop control returned JOIN and admitted a fire task on both builds. To exercise the other branch the fixture uses the real end check and a real move to the soldier's feet. A separate run without the early sweep isolated this result. The previous build lost the immediate and delayed fire handoffs. The candidate admitted both and yielded the look to a new personal Move. Fire admission alone does not establish a shot or hit.
- Eight of eight focused repeats passed all three tests for interrupted peeks, ordinary completion and search return. Those checks preceded the short-arrival correction and playtest acceptance. Check a short opening with a real subordinate, both visible and occluded contacts, player and Zeus replacement orders and multiplayer responsiveness in play.

### Timing comparison

[Original manifests, reports and rows](../benchmarks/peek_completion/index.json) from clean fixtures at `ca8b769`. Five paired repeats compared `137aa5b` with `4caed1e`. A separate five repeats used `137aa5b` on both sides. The main PBO digests start with `60a946ea6f9e` and `c59d5e5caca6`. All 40 metrics had matched coverage and same-build controls. All 80 assignments across the two comparisons caught MOVE with DoNotPlan, including the ordinary lane which observes without invoking maintenance.

| Controlled situation | Previous | Revised |
| --- | ---: | ---: |
| Ordinary walk, watch observed | 5/5 | 5/5 |
| Early sweep, watch observed | 0/5 | 5/5 |
| Early sweep, mean additional travel from 6.5 to 11 s | 18.44 m | 0.12 m |
| Target appears one second into the trial, fire task observed | 0/5 | 5/5 |
| Replacement east, mean displacement east | 37.71 m | 40.69 m |

The ordinary long step stopped after about 13 m on both builds. Neither build started a watch or fire task over the replacement. With an early sweep, the old build against itself missed every watch and fire handoff in the corresponding lanes. Additional travel averaged 18.01 and 15.58 m. These deliberately long walks, forced timing, disabled weapons and scripted sight changes isolate the task. They do not estimate combat incidence, damage or player perception.

The first callback pilot observed a settled plan. A single queued observer then sampled before the command in later scenarios, including all early-sweep cases in `ab1-2f312a831a4e` and its control `ab1-fc416aeed970`. Exclude those pilots for the timing question. Bracketing dispatch with two one-shot observers lets only the first observation of MOVE invoke maintenance. Check both noticed and pending on replay.

```sh
A=docs/benchmarks/peek_completion
python3 tools/analyze_benchmarks.py "$A/ab1-afc7d8eec2f8" --baseline 137aa5b --noise "$A/ab1-bec159e0df9b"
```

### Whole candidate

The full comparison `ab1-edf3ae692a9b` used clean checkout `4caed1e` against `c9f0af4`, with the same candidate PBO as the focused comparison. It completed all 150 scenarios with 586 emitted trials on each side. The analyzer found comparable coverage on 3,289 of 3,299 metrics. This was a single run, with no matching whole-suite A/A. Its earlier completion observer missed the timing window. Use the later paired collection above for that question.

- The returning-member peek cases had four correct plans with more than 10 m progress versus zero on master. Both builds had 20 claims and 20 arrivals across 18 peek assignments, with no residual Stop or claim. All six same or nearby personal assignments on the candidate were seen again as the plan and reached within 1 m.
- All 20 voluntary search route cases had the correct plan versus zero on master. Nineteen gained over 10 m. The late pursuit member gained only 3.1 m despite the sweep and correct route. Eight personal searches continued on each build.
- The single working opening retained torso screening with a usable sight for 73.5% of samples versus 2.4% on master. Both shoulders were screened in 0% versus 94.5%. Both blind and exposed BLUE controls still took ordinary cover. Do not infer a universal cover benefit from this one run. Live-combat figures also varied, including two damage-enabled RED attacks averaging 2.5 surviving opponents versus 4.0 on master.

Full server and HC runs `ac323a12` and `84fcb3ca` each passed 76/77 with locality and no script diagnostics. The first had an ATTACK moveTo timeout in K1, the second an angled G8 refusal with “no room to blend”. The same K1 timeout appeared in one of four focused runs on each of `137aa5b` and `4caed1e`. The previous build also had one K2 startup failure. This does not resolve the underlying ATTACK variability.

The final standalone run `9b67b36b` with the benchmark workers idle passed 77/77, including HC locality, ATTACK and hop guards, with no skips or script diagnostics. This leaves the causes of the earlier failures open. HEMTT check, build without binarisation and the harness self-test passed. That earlier evaluation used `4caed1e` gameplay through `546a3b7`. The short-step correction below superseded it.

## Short step arrival

The combined candidate at `546a3b7` has the same gameplay as `4caed1e`. In the coordinator's sixteen-walk fixture, 10/48 instrumented trials and 6/48 passive trials missed both the watch and the fire handoff. In the ten instrumented misses the walk had a matching plan. Seven soldiers cleared MOVE just outside 0.8 m, then coasted inside. Three still showed MOVE with DoNotPlan inside 0.8 m. In a separate frame trace I saw DoNotPlan still naming the step immediately before NO CMD and at that callback. A self-follow instead showed a clear while the plan still read LEADER PLANNED.

Keep the movement check strict. Use the existing observer to retain only a chance to respond when a confirmed local step ends in DoNotPlan at its own point near the destination. Wait briefly within the existing walk limit for readiness, no command and the original arrival distance. Keep the evidence revocable through a watch and disallow any cleanup move or transfer from that state. Reject intervening commands, control changes, locks and preemption. Exercise both orders of observation, same-point and different replacements, locks and withdrawal. Compare short walks and the existing long and interrupted controls. The coordinator verified the combined build. Release remains with the maintainer.

### Implementation and focused checks

The [owner](../../addons/main/lib/owner.sqf) recognises a final stride when DoNotPlan still names the confirmed personal step within 0.1 m and the same soldier is within 1.25 m. This is an observation limit only. A new plan, explicit order, missing task, release of control or lost permission withdraws the observation. It can survive the point reverting to zero after the clear. **If Arma omits the old point at the transition and no earlier observation saw it in DoNotPlan, the soldier forgoes this follow-up.** I observed the old point on the traced natural clears. Its availability in other engine states is unconfirmed.

In the [executor](../../addons/main/lib/task.sqf), each existing walk poll checks the live plan and decides whether to finish in one unscheduled call. A soldier can wait up to 0.5 seconds for the last stride, stopping the wait at the usual six-second walk limit. The response still requires readiness, an empty command, the original order and actual distance within 0.8 m. Sight and ordinary task admission decide the fire handoff. A watch keeps the revocable observation until cleanup. No extra movement command, cover handoff, claim or setting. The owner can never reclassify the final stride as a live move.

The first version withdrew on every group MOVE event. That cost a valid look or a later fire task when a different member moved. The revised observer spares a soldier whose own command has already cleared and is still empty and ready with MOVE visible on another member. In a separate server probe the other member received a Move while the actor still read MOVE with DoNotPlan. The actor cleared before the group MOVE callback and all six such actors watched. One same-point personal replacement and three cancelled replacements had no response. At the MOVE callback the replaced actor read MOVE or JOIN. An unassigned group MOVE with no visible recipient still vetoes the response. Simultaneous changes with no distinct signal remain ambiguous.

- [Short arrival regression](../../tools/test_harness/bcombat_test.VR/tests/test_peek_arrival.sqf) uses real three-metre walks and lets the engine finish by withholding the scheduled early stop. Eight actors also sample the final MOVE with DoNotPlan before its clear. At the first scheduled check with no command the test places the actor 0.95 m away, then moves it to 0.5 m on the next frame. It verifies watch and fire admission, a sibling's Move, a personal Move during a watch, same-point and different replacements, immediate cancellation, Stop, a COVER lock, preemption and no movement cleanup or remaining step.
- HEMTT check, build without binarisation and harness self-test passed on PBO `cf8ce7ddbc13`. Ten fresh copies passed with all 80 extra observations catching terminal MOVE. Run `fcd6571f` passed all four focused tests for arrival, completion, interrupted peeks and search return with no skips or script diagnostics.
- [Short walk comparison](../../tools/test_harness/bcombat_test.VR/bench/bench_peek_arrival.sqf) leaves the executor untouched. Eight solo soldiers per scenario take 1.5 or 3 m steps left and right. Keep the initial screen, move a target into view or give an eastward replacement within 1.25 m. Record first response relative to approach, final screening and eastward displacement. A missed response has no delay sample. The actor's weapon is disabled. A fire task establishes admission only. Human play, the broader comparisons and multiplayer verification are separate checks.

### Coordinator verification of short arrivals

The [paired benchmark and same-build control](../benchmarks/peek_arrival/index.json) use clean checkout `f913181` and four repeats with eight soldiers per scenario. Gameplay went from `4caed1e` (also used at `546a3b7`, PBO `c59d5e5caca6`) to `f913181` (PBO `cf8ce7ddbc13`). The maintainer subsequently approved the latter build for integration.

| Observed during the short walk comparison | Previous | Corrected |
| --- | ---: | ---: |
| Screened approach, watch observed | 26/32 | 32/32 |
| Target moved into sight, fire task observed | 27/32 | 32/32 |
| Replaced with an eastward Move, watch or fire observed | 0/32 | 0/32 |
| Replaced with an eastward Move, over 10 m east of the step | 32/32 | 32/32 |

All 96 soldiers per side received an order, planned their step and approached. Screened describes the initial setup. On the previous build three soldiers in that lane also entered a fire task. Do not add those to the watch count. Final body screening was 30/32 and 32/32. Neither fire admission nor a watch proves a successful shot.

The A/A control kept the same issue and planning totals. In repeat two on **both** sides none reached the approach threshold during the observation window. Keep those eight rows per scenario in the archive. They did not receive the target move or replacement stimulus. Among 24 approaches per side the previous build watched 22 and 21 times, started fire on 20 and 21 visible trials, and honoured all 24 replacements each. Variation and missing delay samples limit timing conclusions.

```sh
A=docs/benchmarks/peek_arrival
python3 tools/analyze_benchmarks.py "$A/ab1-8c38962907e2" --baseline 4caed1e --noise "$A/ab1-72b14ebb5750"
```

**Independent reproduction.** I used the original sixteen-soldier review missions from `546a3b7`, with 1.5, 3, 4.5 and 6 m walks to either side. The first observer wraps task admission and stop, the second samples task state and watch each frame without wrappers. In three fresh missions per build and method the previous candidate responded 45/48 and 43/48. Both master (`c9f0af4`) and the corrected PBO responded 48/48 with each observer. All actors admitted and planned their walks. These are deliberately triggered solo tasks without damage, incoming fire or routine maintenance.

**New orders.** In two separate three-mission panels, 75 of 120 candidate walks reached the measured terminal interval before ordinary cleanup. Of those, 16 quiet controls and 15 actors with a sibling-only Move all watched. No watch or fire followed any of the other 44 interventions (6 eastward, 17 same-point, 8 issued then cancelled, 4 Stops and 9 PATH locks). No actor in that interval issued another movement cleanup or kept a peek record. Five of the six eastward orders gained over 10 m, so preserve the difference between accepting an order and making progress. A separate post-clear control on the same candidate bytes kept all 19 sibling looks and yielded to all 17 same-point or cancelled orders. The initial implementation discarded all 18 eligible sibling looks in the first probe. Simultaneous orders with no distinct engine signal remain ambiguous.

The final PBO passed HEMTT check and build, harness self-test and all 78 dedicated server and HC tests in `1b841aa6`, including locality, with no skips or script diagnostics. Check ordinary firing openings and interruptions with human players, multiplayer and terrain clutter before gameplay acceptance.

The full comparison `ab1-454e84019a25` ran on the clean gameplay revision against `c9f0af4`, 153 scenarios and 610 trials per build. The analyzer found comparable coverage on all 3,326 metrics. Both builds responded on all eight ordinary screened and eight new-sight approaches. After a replacement, master still started a watch or fire task on eight of eight. The candidate started none and averaged 25.03 m east versus 13.90 m. The long early-sweep control watched and moved another 0.13 m after the cutoff on the candidate. Its sight control admitted fire.

Returning leaders made all four edited turns with over 10 m of progress versus zero on master. Both sides recorded 20 arrivals on 20 claims and no residual Stop or claim. All six close private orders resumed on the candidate. Five came within 1 m. The returning two-metre replacement came only within 2.76 m. The candidate took the correct plan on all 20 search route cases, with 19 gaining over 10 m. The late pursuing member gained −1.3 m. The working opening kept simultaneous screening and personal view for 100% of samples versus 7% on master, at the cost of both shoulders screened falling from 92% to zero. These single comparisons cannot establish ordinary mission frequency or human playtest quality. The earlier ambiguity when every returning follower leaves independently remains open.
