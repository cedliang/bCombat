# Protect orders through the first cover movement

[Cover launch](../decision_roadmap.md#cover-launch) · [CEH integration](#editable-routes-and-overlapping-cover-moves) · [cooldown](#cooldown-correction) · [waypoint parent](#waypoint-revision) · [original candidate](#original-candidate-at-23b407c)

## Editable routes and overlapping cover moves

**17 December 2026 · merged as `787a100` from `codex/ceh` (`b1f28ce`) onto `635c1f3` · released in v1.27.** The maintainer playtested the CEH policy from `209dfd3` and selected it as the default. The evaluation selector was temporary. Keep [Recovery and its checks](../workpad/cover_policy.md) available separately.

Two soldiers independently choose cover on the same advance. If the leader departs first, Arma can invalidate the follower's start. If the follower departs first, the leader can mistake the route for a private destination. The [return investigation](../research/cover_return.md) reproduced the wrong turn. The [policy comparison](../research/cover_policy.md) found that protection and later obedience improved together under overlapping reactions. Ordinary live differences were smaller and variable.

The research shorthand CEH refers to three changes.

1. **C · Return to the editable route.** For a self-led AI in an AI-led group, match a LEADER PLANNED destination to the active MOVE within 0.1 m horizontally, including acting and solo leaders. Preserve the final order, waypoint alignment and area checks. A change of follower count alone no longer reverses the return. At release use the existing shared-route hand-back. Keep distinct personal destinations and player-led checks.
2. **E · Let a pending follower start.** In the scheduled cover task, a self-led AI can wait up to 0.25 s for already admitted, local direct followers. Observe only their original pending tasks. Create no follower action. Recheck the leader at launch, including orders, permissions, locality and task identity. Keep Contact and Halt out of the wait.
3. **H · Use native travel on a conflicting first leg.** When a formation follower's direct leader is also diverting, use the existing validated native start in place of a first hop. *Loosened on 26 December: he hops at once, with a `doMove` of his own ([record](leader_rule.md#adopted-26-december)).* Retain later hops from an owned movement. Keep the common utility comparison, release, transfer, reservation cleanup and first-issue cooldown unchanged. See [command ownership](../command_ownership.md).

**Compatibility cost.** A matching personal or team Move can follow a subsequent waypoint edit, including a new same-point order during admission. The [original failures](cover_policy.md#break-the-old-promise-in-a-visible-test) remain evidence of this loss. The [mission guide](../../readme.md#for-mission-makers-and-server-admins) recommends editable group waypoints for squad movement and distinct destinations for independent assignments.

### Production checks

The maintainer reported that CEH felt good in play and approved its behaviour for v1.27. The temporary evaluation build loaded the selected implementation at mission start. The production implementation `912483d` removes the duplicated return flag and unreachable follower-count veto from `209dfd3`. It isolates the bounded wait in `cover_wait_followers`, checks the original group and live task, and keeps the same native fallback. No branch selector, command listener or new gameplay setting. The human report applies to the playtested policy. It does not certify the repackaged build or the entire [manual matrix](../../tools/AGENTS.md#manual-release-matrix).

- The new solo and paired tests originate at `2879ce2`. The waypoint panel now checks both the edited plan and more than ten metres of travel toward it, plus the actual return command. In `pointSplit`, `pointJoin` and `sameMove` the detouring actor loses the private obligation. The untouched twin must still obey it. The original mission-duty metrics in `bench_cover_waypoint` continue to score those losses. The extra order checks, holds, cleanup, unchanged starts, actual hops and caller interruption remain exercised on server and HC.
- HEMTT check and build, harness self-test and 55 analyzer tests passed. PBO SHA-256 `948106432138b788159b5bef5629cbc202389c1fde4bb8353038be174492ed0a`. Linux Arma 3 2.22.154089 with CBA 3.20.0.261124.
- Initial full run `86d50a3c` passed 71/73, including all revised tests and HC locality. The F1 observation in `test_fire_bearing` was missing. Subsequent reads of unset values in the test produced script diagnostics. In `test_attack_cover` K2, the requested native move and retry were recorded but the required running phase was missed. The unchanged full rerun `de96552e` passed 73/73, including HC locality, with no skips or script errors.
- In separate fresh servers the fire-bearing test passed 3/3 on both builds. The ATTACK test passed 3/3 on `635c1f3` (`6714fdc4`) and 2/3 on CEH (`daae3dad`), missing K2 once. The fixture has hops disabled and no group waypoint. There was no logged wait before issue. This small comparison cannot attribute the intermittent failure. Preserve the assertions and the [separate ATTACK evidence](../research/attack_launch.md#validation).
- In `90e2d762` all six focused tests passed ten times each on two shards per repetition. Server checks covered launch waypoints, solo duties, concurrent followers and cover returns. The HC ran the waypoint, solo and concurrent follower checks.

### Comparison with the playtested policy

Both Git builds ran with the fixture from `912483d`. The analyzer verified the manifests. The checkout for the direct comparison had documentation edits in progress. The mission digest matched the clean control. The original CEH PBO matched the research pin and the new PBO matched the tested production build.

- In `ab1-3705a7d8f9aa`, both builds resumed all eight turns during and after cover, launched and arrived in all nine `route_returns` cases and handled all six hop cases alike. Both met six of the nine original return duties, losing the same three coincident points. Timing varied. The mean leader gain during a turn from cover was 102 m on the prototype and 91 m on production in this single draw. (Leader gains read 2 to 3 m long on both sides: [correction](perceived_evidence.md#verification-of-the-shared-route-fix).)
- In `return_shelter` one of three followers missed shelter on production. Three extra repeats (`ab1-181ba80f37f0`) gave the opposite result with 8/9 on the prototype and 9/9 on production. Both misses were in `oneOfTwo`, after native starts. Across assignments, followers gained shelter 11/12 on each build, primary actors 35/36 and 36/36 respectively. Weighting each run equally instead gives 94% and 83% for followers because the first run contained only one repeat. The same-prototype control `ab1-a88651cbf232` gave 3/3 on both sides. All 86 metrics had comparable coverage and 27 had matching A/A evidence. This checks for a major departure from playtested behaviour, with too few missions to rank small differences.

### Stock comparison against the previous master

`python3 tools/run_tests.py ab --base master --head .` at clean `912483d` compared `635c1f3` with the production PBO (`ab1-b1c442b713c2`). All 135 scenarios ran once per build. The [analyzer](../../tools/benchmark_analysis.md#standard-behaviour-review) checked the four-file bundles, excluded neither run and found comparable coverage for 3,029/3,039 metrics, 2,873 measured on both sides. The ten unmatched metrics were in contact loss. The same-master reference `ab1-df7afce84876` covered 175 waypoint and route metrics. Local runs are under `.hemttout/test/ab/` on the integration checkout. Use the original harness at `912483d` for a replay.

| Controlled panel | Previous master | CEH |
| --- | ---: | ---: |
| Late Move or Stop prevented launch | 8/8 | 8/8 |
| Uncontested starts | 4/4 | 4/4 |
| Unchanged waypoint cases arrived | 8/8 | 8/8 |
| Edited-waypoint panel obeyed | 8/8 | 8/8 |
| `route_returns` reached the issued spot | 1/9 | 9/9 |
| `return_shelter` primary soldier gained shelter | 3/9 | 9/9 |
| Original duties met in each of those last two panels | 9/9 | 6/9 |
| `renewed_isolated` took the turn | 1/3 | 3/3 |

In `renewed_route`, the three ordinary edits passed on both builds. The split group improved from one to three turns. The matching private orders fell from three to zero preserved. Six CEH actors were still busy at the one-second cleanup check because their first requests actually launched. All nine had released movement by the edit and passed final cleanup. The separate `sameTeam` control in `route_roles` lost the fixed duty on both builds.

These panels deliberately place opposing obligations at the same coordinates. They show what a mission can lose, without establishing how frequently that occurs. Live results varied. For instance, west cover arrivals per soldier in the three RED attack scenarios changed from 0.09 to 0.83 without damage, 0.58 to 0.34 with damage and 0.25 to 0.42 under heavier pressure. There is no matched same-build evidence for those rows. Retain the [ordinary field comparison](../research/cover_policy.md) separately. The maintainer later approved the [player-squad playtest](player_squad_halt_cover.md). Coverage of every player order, Zeus, hosted clients and joining in progress remains unconfirmed.

## Cooldown correction

The following sections preserve earlier decisions, contrary results and replay instructions at their original pins. The [CEH integration](#editable-routes-and-overlapping-cover-moves) supersedes the follower-count veto and the earlier recommendations about holding gameplay acceptance.

**Merged into master on 16 December 2026.** Tested `91575ab` on `7bde7bf`. Moving the long charge to first issue restores protection on fresh evidence. At nine seconds, previously refused soldiers gained 16/16 sustained wall protections and 16/16 smoke releases, including 11 sustained screens. Both launch checks remained intact at that checkpoint. Two findings motivated the later policy comparison.

- [Renewed detours](#the-next-turn-after-a-fresh-detour) lost a later waypoint turn in 16/16 isolated cases where the parent stayed exposed and obeyed. The existing return decision also loses those turns on both builds after expiry. Personal orders to the same point require the opposite result. Review that trade before a combined playtest.
- [Repeated late conflicts](#repeated-cues-with-firing-permitted) cost seven extra searches per soldier and displaced recently firing tasks. When the lock lifted, all 24 gained shelter, with fewer shots and less subsequent advance. No extra cooldown or change to orders, utility, hops or ATTACK recovery policy was added.

[Verification](#verification-on-the-cooldown-branch) · [Fresh cues](#fresh-incoming-fire) · [Live signals](#master-comparison-and-live-limits) · [Replay](#reproduce-the-timing-comparison) · [Human checks](#combined-human-checks)

**Integration note.** Master advanced to `2d3725c` during verification. Compared with tested master `2c6a12f`, only documentation and research changed. The cover launch paragraphs in the roadmap overlap. Keep the coordinator’s current roadmap and workpad at integration. The completed independent study (`git show 2d3725c:docs/research/attack_launch.md`) compared v1.26 with `23b407c`. Its primary replication did not reproduce the historical arrival deficit. It did not test either this correction or its waypoint parent.

**Scope agreed 15 December 2026.** Master `2c6a12f` differs from `8098148` only under research and the workpad. The [writer audit](#current-writers-and-readers-at-3ffd508) and [falsification plan](#smallest-correction-to-try-separately) still applied. Distinguish a real search from taking movement control. Keep the short charge, release pending work with the task and preserve the deadline on successful launches. A timestamp cannot identify its writer. Refunding it could erase another commitment. Check for extra work and displaced activity even if the guard successfully yields.

### What changed

Before the production change, the parent reproducer `c77c0d5e` on the unchanged `7bde7bf` addon passed the waypoint test and failed the three new sets of timing assertions, without script errors. A real collection at 0.33 s left 10.33 after PATH refusal. A hit and an explicit request then failed. A pending contact promoted at 0.363 replaced 20.363 with 10.363 before it moved. The fallback after losing the smoke slot also charged immediately.

The [dispatcher](../../addons/main/lib/suppression.sqf) passes the absolute deadline (admission time plus ten seconds) as the fifth cover input to the [registry](../../addons/main/lib/task.sqf). Reservation and queued statistics still follow admission. Slot 3 still belongs to halt. The registry creates a fresh pending array in slot 7 alongside the order and waypoint observations, after preemption cleanup. It contains the absolute deadline or −1 for an uncharged raw, Halt Cover or Contact Cover task. Empty means issued. No new unit variable or cross-owner state.

- The existing unscheduled `cover_launch` requires the current handle and reads its live pending array. Startup validation does not consume it. At the final movement claim, the executor removes the single element and publishes a nonnegative value once. Both launch guards still run. Native issue is in this same call chain. The last fallible hop check precedes the claim, followed directly by MOVE/PATH control and steering. A rejected hop leaves the charge for the validated walk. An interrupted committed hop keeps it. A later snap, handoff or reissue cannot charge again.
- Contact adoption requires local unit and group ownership and a live move. Continue sets a pending deadline from promotion time or writes it immediately for an issued walk. A held option can win with no collection. Its veto leaves even a pre-existing future stamp intact. A successful promotion still replaces it. Stay and adoption of a hold use the existing paths.
- A real search keeps its charge. Clearing a pending task just drops the pending writer. There is no timer rollback or autonomous retry. An ordinary opener requires more than a second past the stamp. A hit can reopen the ordinary budget. Actual smoke probes and releases have their own clocks. After issue, eligible ATTACK failure still replaces the stamp with failure time plus one second, now atomically under current handle and locality. The one-shot retry logic and travel thresholds are unchanged.

### Verification on the cooldown branch

`91575ab67064155fbb65504af39040bf87a86842` is the clean test pin. Production changed only in `cc16e2f`. Addon tree `b9eba28c`, mission tree `96ad90e8`. Linux dedicated Arma 3 2.22.154089 with HC, CBA 3.20.0.261124, HEMTT 1.22.0 and Python 3.14.10. The handoff and evidence follow the pin.

```sh
hemtt check
hemtt build --no-bin
python3 tools/run_tests.py self-test
python3 tools/test_analyze_benchmarks.py
python3 tools/run_tests.py --hc -j auto
python3 tools/run_tests.py --no-build --hc -k test_cover_cooldown,test_cover_launch,test_smoke_decision,test_contact_cover,test_hc_locality,test_attack_cover,test_halt_cover --repeat 10 -j 3 --timeout 500
```

All three tiers passed. Analyzer 55/55. Full suite `122cf512` passed 70/70 with no skips, including `test_hc_locality`. Zero RPT script errors or warnings under the harness. Linux pre-init `a3_characters_f` and engine animation notices remain in the raw log. In `856b38f1`, twelve tests passed 10/10, one 8/10. No script errors.

- [Cooldown](../../tools/test_harness/bcombat_test.VR/tests/test_cover_cooldown.sqf) exercised an actual collection, persistent and lifted PATH, a hit inside the search window, cancellation, death, equal-deadline replacement, promotion of pending contact tasks with a +20 sentinel and explicit re-entry. A cancelled hit launched nothing. The succeeding explicit walk kept its original deadline through cancellation. [Contact](../../tools/test_harness/bcombat_test.VR/tests/test_contact_cover.sqf) also promoted a real voluntary formation walk after issue and kept its deadline through arrival.
- [Launch](../../tools/test_harness/bcombat_test.VR/tests/test_cover_launch.sqf) delayed the ordinary control by 1.25 s, offered another reaction and kept the original task and deadline. Whole and opening hops, the interrupted hop and the capped fallback kept the dispatch deadline. Locks, preemption and STOP ownership remained intact. All ten late locks prevented native ATTACK issue. All ten unlocked attempts issued and gained over 3 m east. [Smoke fallback](../../tools/test_harness/bcombat_test.VR/tests/test_smoke_decision.sqf) spent only the probe at admission and the original long deadline on first movement. [Halt Cover](../../tools/test_harness/bcombat_test.VR/tests/test_halt_cover.sqf) kept its independent stamp.
- [Locality](../../tools/test_harness/bcombat_test.VR/tests/test_hc_locality.sqf) paused a real dispatch before issue. The HC received no pending task or movement stamp. Both actors progressed west and the original owner retained its old sentinel on return. On all ten returns the unit became eligible before the group was local. Admission was refused each time.
- [ATTACK](../../tools/test_harness/bcombat_test.VR/tests/test_attack_cover.sqf) failure and retry assertions passed in all ten copies, including a timeout with a future stamp. Two copies (3 and 8) failed the separate K2 running precondition. Both issued and reissued a raw `moveTo` without meeting the heading, speed, plan and distance condition within 16 s, so those copies could not test mid-run cancellation. Earlier pilot `5fb3570b` had a K3 timeout after an issued and reissued 5 m Halt Cover walk. Neither case passes through the new dispatcher charge. In a standalone repeat (`d8122110`, `--no-build -k test_attack_cover --repeat 10 --timeout 500`), all ten passed. The two mixed-run failures still need consideration alongside the ATTACK investigation. Their cause remains uncertain.

### Reading the controlled comparisons

The [fresh reaction panel](../../tools/test_harness/bcombat_test.VR/bench/bench_launch_reaction.sqf) keeps the fixed 19 m admission and separated sites at nine seconds and after expiry. The added short panel runs a real explicit search at a wall, locks PATH on both actors, removes the first site and uses a second shooter. Each delay has separate actors, even trials untouched and odd offered. Set pressure to 100 and open one new bullet window via `BCB_closePass`. No movement or smoke stamp edits. [Observation](../../tools/test_harness/bcombat_test.VR/bench/launch_observe.sqf) counts actual `cover_collect` calls and once per task the first native issue or animation request. Steering control may precede animation. Measure displacement over 3 m separately. Shelter requires a full second of blocked FIRE. Smoke release comes from FiredMan. Effective screening needs one second of VIEW at most 0.5 to both eye and aim point while FIRE remains open. Observe for 18 s.

The [repeated response and route panels](../../tools/test_harness/bcombat_test.VR/bench/bench_launch_repeat.sqf) use scripted cues. Trials in a mission share one process. Frequency in play remains unknown. Use the raw trial IDs, since averaging opposite obligations together hides the risk.

#### Fresh incoming fire

In the two comparison orders, `7bde7bf` → `91575ab`. Each build had 96 offered actors and 96 untouched controls. All 96 first admissions per build ended in refusal with no first issue. The short panel charged 32/32 real searches on both. At the next cue those 32 stamps were admission +10 on the parent and admission time on this build. The 64 fixed dispatches left +10 versus no stamp. All actors were eligible, exposed and clear to VIEW. Every smoke site had a proposal.

| Time since admission | Actual collections after refusal | Wall task, first issue, displacement and sustained shelter | Smoke task and release | Sustained VIEW denial | Untouched VIEW denial |
| --- | ---: | ---: | ---: | ---: | ---: |
| 0.66–0.73 s | 0 → 0 / 16 | 0 → 0 / 8 | 0 → 0 / 8 | 0 → 0 / 8 | 7 → 8 / 8 |
| 1.30–1.40 s | 0 → 16 / 16 | 0 → 8 / 8 | 0 → 8 / 8 | 0 → 7 / 8 | 8 → 7 / 8 |
| 9.00–9.20 s | 0 → 32 / 32 | 0 → 16 / 16 | 0 → 16 / 16 | 0 → 11 / 16 | 13 → 12 / 16 |
| 11.50–11.69 s | 32 → 32 / 32 | 16 → 16 / 16 | 16 → 16 / 16 | 14 → 11 / 16 | 14 → 11 / 16 |

Every untouched actor searched once and achieved its wall or release endpoint. Each wall count applies to every stage in that column. Every newly started wall trip after refusal registered an actual hop animation call. At nine seconds the restored wall and release counts each split evenly across PATH and waypoint refusals. At expiry the lower screening count also occurred in untouched controls. Release alone is an optimistic measure of protection.

The broad `clean` check at +0.25 s passed on 27/32 short-window refusals per build and on 25/32 → 30/32 untouched controls. Keep all rows. Even restricting to paired clean refusals, both builds skipped collection 13/13 inside the budget. Just after it, collections rose 0/11 → 11/11. A temporary diagnostic mission replayed just the early snapshot (`69529372`, 32/32 clear) and then the three scenes in sequence (`89ae8fcf`). In the latter 4/48 snapshots failed only on a stance tag under active suppression, three of them untouched. No movement task, hold, claim, reservation, speed or feature residue in any of the 48. The original aggregate flag cannot diagnose individual rows retrospectively.

#### Repeated cues with firing permitted

`repeat_engagement` repeats three situations three times per mission. Each trial uses a YELLOW rifleman following a MOVE beside a wall. Leave movement clear, briefly lock COVER after **every** admission, or do that only for the first two seconds. Unlock when the pending task ends. Use an unarmed, invulnerable opposing contact and permit normal responses. Skill 0.9, initial suppression 20, final cue levels 35–56. Deliver two measured 2 m passes in the same frame every 0.55 s for 16 volleys. Every soldier opened 16 windows for 32 cues. No manual window reset. No two searches within one second. Count primary-weapon shots for 11 s and remove the opponent. First useful response means a shot, gaining 2 m toward issued cover, or a full second screened, whichever occurs first. A shot need not hit, and movement alone need not protect.

Each condition has 24 soldiers per build. Attempts and refusals are per soldier. Searches and admissions had identical counts here. All reached a useful response by this definition. Advance measures metres gained toward the existing waypoint after the firing interval, through +41 s.

| Interference | Attempts | Refusals | Starts and shelter | Mean first useful response | Mean seconds screened | Total shots | Mean subsequent advance |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| None | 1 → 1 | 0 → 0 | 24 → 24 | 1.33 → 1.22 s | 7.77 → 7.80 | 3 → 4 | 46.49 → 45.54 m |
| Every admission | 1 → 8 | 1 → 8 | 0 → 0 | 1.70 → 2.27 s | 0 → 0 | 123 → 109 | 75.40 → 72.63 m |
| Ends at two seconds | 1 → 3 | 1 → 2 | 0 → 24 | 1.50 → 1.68 s | 0 → 5.25 | 129 → 28 | 72.32 → 54.79 m |

- **Recurring conflicts waste work and can displace useful activity.** All 168 extra admissions failed. Twenty of 24 soldiers lost at least one running fire task, 54 replacements total versus zero. In 15 cases on nine soldiers, the same fire task had been running when the soldier fired in the preceding second. Eight of nine fired again within observation, a mean 2.09 s after the first such interruption. A lost task does not establish how many shots would otherwise have followed. All 24 fired on both builds. Median first shot was 0.53 → 0.46 s. The mean penalty reversed across build orders. The same-build control itself varied 0.94 → 2.47 s on this arm, with 55 shots on each side and no displacement. There was no independent retry. The fixture supplies another genuine opener each time.
- **When the conflict lifts**, all 24 gained at least 2 m and sustained protection. Nineteen lost a running fire task, 30 replacements total including three recently firing tasks. Seventeen fired versus all 24 on the parent. Fewer shots and slower subsequent advance occurred in all eight paired repeats. On the parent control the two sides fired 72 vs 63 shots and advanced 74.43 vs 73.10 m. The wall itself denies a line of fire and the detour carries a hold. This comparison cannot attribute the whole change to preemption. With clear launches, both builds gained about 7 m toward cover. In all three arms every actor ended on the original plan and gained over 10 m after contact.
- These imposed, repeated permission changes demonstrate a real cost. A persistent lock is different. It excludes the move before a new search. The correction adds no timer or retry. A new blanket delay would also remove useful responses when permission returns. Keep this as a decision for the coordinator.

#### The next turn after a fresh detour

The hold-fire panel distinguishes a mission waypoint from a personal order to the same point. Change the active waypoint at the first probe with a follower attached (`edit`) or already stopped (`isolated`). Alternatively stop the last follower there, either on the genuine waypoint (`split`) or after the team was given a personal Move to the same point (`pointSplit`). Each role has independent no-cue, +1.5 s and +11.5 s actors. The cue is a new high-pressure pass at a newly placed wall. At +35 s turn the waypoint west. Check the actual planned destination and more than 10 m gained toward the required objective by +58 s. A continuing team Move must keep its point.

All 96 initial admissions per build yielded without a command. All 32 no-cue cases per build kept their obligation and none restarted. Every actor offered another pass was aligned when it came. Only the `edit` leader still had a follower. At +1.5 s the parent stayed out of cover in all 32 and the correction admitted, started, progressed and sheltered in all 32. At +11.5 s both did so in all 32.

| Required response | No renewed cue | Early cue | After expiry |
| --- | ---: | ---: | ---: |
| Follow second edit, attached | 8 → 8 | 8 → 8 | 8 → 8 |
| Follow second edit, already isolated | 8 → 8 | 8 → 0 | 0 → 0 |
| Follow new waypoint after split | 8 → 8 | 8 → 0 | 0 → 0 |
| Keep same-coordinate team order after split | 8 → 8 | 8 → 8 | 8 → 8 |

**Earlier reconsideration exposes a mission regression relative to the parent.** The original launch stayed cancelled. In the isolated cases, both checks on the fresh launch saw the same matched plan with no follower. It saved the then-current point and replayed it on release. All eight isolated leaders stayed on the first edited point and all eight newly split leaders stayed on the original point. Every movement claim was clear by the test turn and the movement cleanup checks passed. The stopped partner remained stopped. Suppression and a stance tag were still present at the end, including no-cue controls. For a team Move to those coordinates the same replay preserved the obligation. Forcing follow would lose those orders. Both sides of the parent control kept all 16 early obligations and lost the same eight isolated turns out of 16 after expiry. The same failure after expiry on both builds identifies an existing return limitation. Review the conditions for accepting a later detour separately. Neither launch guard was weakened and no formation workaround was added.

### Master comparison and live limits

`python3 tools/run_tests.py ab --base master --head .` produced `ab1-5c527697ee27`. Master control `ab1-88d46ff76124` used `ab --base 2c6a12f --head 2c6a12f -j 10`. Identical five-pair plan, one repeat of all 26 benchmarks, 135 scenarios, 502 rows per build. Master mounted mod `ee13274b68da88d09f379e4596fc935faef4630a213897de93f476c86d1a7260`. The clean local build and mission digests matched the pinned correction. No excluded run. The [analyzer](../../tools/benchmark_analysis.md) compared all 3,039 metrics, 2,877 measured on both builds. A/A coverage matched for 3,029. One missing lane in `bench_contact_loss/slow` removed ten A/A contrasts. Both full runs began clear and had no other bCombat workers in ten-second samples.

- **Combined changes against master.** Stale launches fell 8/8 → 0/8. All four clear controls started and passed the physical check on each. The 45 fixed waypoint comparisons improved 28 → 44 matches including roster. The team Move with no observable change (`sameTeam`) still failed. The two incoming shelter panels improved obedience 11/17 → 17/17 at a cost of sustained protection 16/17 → 5/17. All 12 hold trials per build rejoined and all eight turns during or after cover resumed without replay. Master started the first request in all four offered waypoint reaction lanes and all twelve later-turn lanes. Exclude these master lanes from estimates of the effect of refusal.
- **Live smoke is reciprocal.** In `live_hold`, subject releases fell 2/2 → 0/2 even though sight denial rose. The opponent released in both lanes on both sides. Same-master control subject releases were 0/2 vs 1/2. The scripted burst and late cases each released 2/2, and the throttled cases 0/2 on each build. A smoke cloud in a live encounter does not establish its source.
- **Contrary live evidence.** At NORMAL speed the mean advance per west soldier at 75 s fell 70.50 → 47.85 m and sustained screening 0.78 → 0.57. After removing opposition the additional advance was 137.9 → 150.15 m. LIMITED advanced 47.6 → 56.65 m. Same-master advance differed by +3.0 and +14.7 m respectively. In heavy ATTACK, mean survivors fell 4.5 → 0, advance 24.4 → 8.85 m, requests 0.915 → 0.50 and arrivals 0.33 → 0.085 per soldier. The control had 5 vs 2 survivors. Standard damage ATTACK went the other way, 2 → 5.5 survivors and 32.4 → 47.1 m. Without damage, arrivals averaged 0.5 on both. These are two trials per scenario. These outcomes combine mortality, changes in requests and incomplete travel observations. Uninterrupted ATTACK attribution remains separate.

#### Stock live comparisons against the parent

We repeated five unchanged scenarios in both build orders and a parent A/A. The filter also selects NORMAL with damage. Three repeats per run, ten workers, two trials per scenario and repeat. Each A/B estimate has twelve trials per build. A/A has six per side. Both full batches and all three focused live batches were staggered. No other bCombat containers in the samples. No fixture exclusions. All 93 metrics had matching A/A coverage.

| Outcome | Parent → correction | Parent A/A | Limits |
| --- | ---: | ---: | --- |
| NORMAL advance per west soldier | 47.93 → 46.23 m | 44.17 → 49.75 m | 75 s. The extra 50 s without opposition gave 94.08 → 110.64 m, changing direction between runs. |
| LIMITED advance | 45.83 → 46.04 m | 49.70 → 52.63 m | Opposite directions. Sustained screening 0.623 → 0.571, lower in both runs. |
| NORMAL damage advance | 59.43 → 50.31 m | 51.25 → 60.08 m | Difference shrank from −16.03 to −2.22 m in reverse order. Mean survivors 5.08 → 5.58. |
| Damage ATTACK advance | 24.69 → 21.35 m | 18.20 → 26.62 m | Mean survivors 5.58 → 4.08. Requests 0.818 → 0.708 and arrivals 0.569 → 0.388 per soldier. |
| Heavy ATTACK advance | 17.09 → 20.83 m | 16.87 → 25.22 m | Mean survivors 2.50 → 3.58. Requests 0.638 → 0.777 and arrivals 0.304 → 0.376. |

The heavy survival collapse against master did not recur on average. Standard damage ATTACK instead had fewer survivors and arrivals in both orders. Its arrival difference shrank from −0.305 to −0.058 per soldier. Total arrivals depend on how many soldiers start and survive. Survivors and arrivals each fell in five of six paired repeats, together in four. In A/A the differences were −0.17 survivors and +0.055 arrivals. There were also fewer logged losses on the correction. Its mean loss share fell 0.270 → 0.177, measured in 12/12 → 10/12 trials with at least one tracer outcome, using the analyzer’s equal run weights. In heavy ATTACK the A/A itself gained 1.67 survivors and lost 0.108 arrivals. Mean alertness fell on the correction in all six heavy repeats, 46.45 → 40.51. The live effects remain unresolved. Keep both directions in the joint review.

### Reproduce the timing comparison

At the clean pin, working from the repository root, run the [standard analysis](../../tools/benchmark_analysis.md#standard-behaviour-review) on each resulting directory. Replace the run IDs below only when rerunning. Both sides received the same worker missions. The [selected archive](../benchmarks/cover_launch_cooldown/index.json) retains both orders and their A/A for the controlled panels and flagged live comparisons. The three controlled runs used four repeats of six scenarios, 180 trial rows per side per run, ten workers. No excluded runs or rows in these three. The analyzer accepted all 156 comparisons with matching A/A coverage, 153 measured on both builds. The other three were the two missing fixed-dispatch stamps on the correction and the post-interruption time unavailable on the parent.

| Build or input | SHA-256 |
| --- | --- |
| Parent mounted mod | `49d6095a3b7f884ca18ae7a61e6735dd0260a6f27027844f8ff965475b76b8b9` |
| Correction mounted mod | `d972e467661e5f4331b19670a27a56d27e02600132bd1fa35852e0f7896e0c71` |
| Correction main PBO | `11c2aa2e07a97ce0d05c8f4e567b1acaf8f60a658caefb018ac568f403e35ec1` |
| Test mission source | `351bfa9ce28d24838c709e63e71838289ee6f26f2862a11457f5bf53cf6722c6` |
| Server configuration | `0d64c55dd1b303ed51d90977edeae570cc321b830f4d4c18375cf42aea03a1ef` |

```sh
run_cooldown_comparisons() {
    python3 tools/run_tests.py ab --base "$1" --head "$2" \
        -k bench_launch_reaction,bench_launch_repeat --repeat 4 -j 10
    python3 tools/run_tests.py ab --base "$1" --head "$2" -k bench_advance,bench_attack \
        --scenario advance_normal,advance_limited,attack_red_heavy,attack_red_damage --repeat 3 -j 10
}
run_cooldown_comparisons 7bde7bf 91575ab
run_cooldown_comparisons 91575ab 7bde7bf
run_cooldown_comparisons 7bde7bf 7bde7bf
A=docs/benchmarks/cover_launch_cooldown
python3 tools/analyze_benchmarks.py "$A/ab1-b8a3d64f68bf" "$A/ab1-96be3a1d5efa" \
    --baseline 7bde7bf --candidate 91575ab --noise "$A/ab1-7fafbc6aca05"
python3 tools/analyze_benchmarks.py "$A/ab1-07fea47c2e41" "$A/ab1-f9f4bf316838" \
    --baseline 7bde7bf --candidate 91575ab --noise "$A/ab1-d526cd00ab8c"
```

Read `rows.csv` by build, scenario, trial and repeat. Reverse `ab1-96be3a1d5efa` and `ab1-f9f4bf316838`. For reaction rows use `offered`, `wait` and `wall`. For engagements use `role` (trials modulo three in table order). For route rows use `role` and `wait` (−1 for no cue). The tables pool equal-sized repetitions. Keep pilots separate. `ab1-1f5537021654` first exposed both problems, `ab1-276d9c535532` found that a newly spawned shooter could lack a personal fix inside the short budget. `ab1-2353f894721f` checked the final two-threat setup and isolated edit with the earlier `782fda7` build. No pilot contributes to the reported totals.

The host has 32 logical CPUs. We used shared harness admission, staggered the batches and sampled bCombat workers and CPU pressure every ten seconds during comparisons. In UTC on 15 December, the forward run overlapped the tail of `652005cc` and up to five `75dfc447` workers from 11:57:56 to 12:01:06. The reverse began clear at 12:02:08, then overlapped one `cbf82adb` and up to four `02569c62` workers. The parent control overlapped the tail of `02569c62` and a single `a21f8423` sample. The functional HC run overlapped the end of `ab1-697f0073eb0b` and the start of the ten copies. Two small cleanup diagnostics overlapped the end of the standalone ATTACK repeats. Peak sampled CPU PSI some avg10 for the three controlled comparisons was 0.23%. These are shared-host results. Neither load average nor PSI guarantees equal scheduling.

Raw harness files remain under `.hemttout/test/ab/<run_id>/`. Regression RPTs, host samples, analyzer reports and local diagnostics are in ignored `tmp/cover_launch_cooldown/`. Only the decisive parent comparisons and controls are archived. Replaying both commands from the committed archive reproduced the original analyzer JSON byte for byte.

### Combined human checks

Once the coordinator has reconciled the missing turns, repeated interruptions and independent ATTACK results, compare identical missions on the held parent and the proposed combined build. Include v1.26 as a feel reference. Log one actor at levels 30 and 70. Note perceived threat, new orders, first visible step, time exposed, useful shots, actual screening, hold release and the next two legs. Keep stock settings first.

1. In SP, put a soldier near a flank wall, then in an open lane with smoke. Cancel the first request before movement with a short PATH lock or an active waypoint edit. Keep the lock for one run. Otherwise lift it and use separate runs for incoming fire within one second, just after, at nine seconds and after eleven. Look for prompt fresh responses when allowed and no old move without new evidence. Contrast a successful walk, opening hop, interrupted hop and a rejected hop that walks.
2. Permit ordinary engagement. Repeat short bursts while moving past the wall. Alternate clear launches, recurring mission interference and interference that ends after two seconds. Look for repeatedly abandoned starts, lost return fire, jerky posture and visible hesitations. Compare actual shots, cover, formation progress and any compensating native response.
3. Turn the active MOVE before launch, allow a detour on new fire and turn again after release. Keep one follower, stop the last follower, and repeat the isolated case with a private team Move to the same point. Check all members. Record the exact plan at return. A leader running strongly towards the wrong point is a failure.
4. Repeat with a player leader, a prior held STOP, an opt-in contact walk promoted before and after issue, Halt Cover and native ATTACK. Check existing orders, fire permissions, hand-backs and recovery. Exercise hosted remote leadership, dedicated HC transfer out and back while pending, JIP settings, Zeus takeover and release. Check RPTs, restored controls and no resumed cancelled action.

## Waypoint revision

**Parent handoff at `7bde7bf`.** Review `3ffd508` with the independent ATTACK results before selecting a playtest build. Keep the late-order protection. Yield when the same eligible plan gains or loses its active MOVE match, or a still-matching point would now need a different return. No new movement command. No changes to later travel, recovery or cooldowns.

- [Orders](#original-candidate-against-the-revision). Both the held guard and revision blocked 64/64 visible late conflicts. The held guard took 1/24 decisive second turns and the revision 24/24. Every one of 120 clear detours on each build launched and arrived. Both lost an equal new team Move with no change in the observed relationship.
- [Protection](#what-the-extra-return-check-costs). With imposed joins and splits the extra check cost 128/128 protected detours against alignment alone and prevented 64 lost orders. In two-person groups reacting to separate cues, it declined 5/64 leader moves. All five leaders remained exposed. Their partners obtained shelter. Different partner actions on the other build prevent an exact attribution.
- [Second reaction](#a-second-incoming-reaction-after-refusal). Nine seconds after admission, the timestamp left by refused launches still suppressed 16 wall and 16 smoke opportunities that untouched soldiers took. The [separate proposal](#separate-proposal-for-coordinator-review) defers the long charge until first issue. No timer change in the waypoint revision.
- [Live fights](#repeating-the-flagged-live-scenarios). Progress was mixed. At LIMITED speed, soldiers strayed farther from their formation slots than on the original guard. Heavy ATTACK progress was lower against master. Neither comparison isolates a cause.
- [Automated checks](#final-verification) passed. [Human play](#proposed-combined-playtest) is outstanding. These deliberately concentrated cases do not estimate how often a player will encounter the conflict.

### Diagnosis and scope

Origin confirmed v1.26 `9ad144b`, master `8098148`, the held candidate `23b407c` and study `ab65841`. Master and v1.26 share addon tree `133bf193`. The topic merge `28a1fba` retained master's roadmap, guide and tools and matched the candidate's addon tree `2895c13c` and mission files.

Replayed the [shortest challenge](../research/probes/movement_authority/README.md#shortest-replay-of-the-waypoint-failure) in a fresh, clean `ab65841` worktree on Linux 2.22.154089, one worker, default quiet observer. In dedicated missions `0f2ec2cd5d` / `427e2fea27` then `fa69696e45` / `a00e5bfd2f` (release first then reversed), edit, deletion with successor and explicit advancement all reached native issue in the edit frame with the old plan. All six actors per build started east. After another edit, v1.26 took the turn **6/6** (74–84 m west) and the candidate **0/6** (73–81 m north). On a matching team Move, **0/2** vs **2/2** kept the private point. Both kept 2/2 individual points. The candidate already refused both settled edits and turned. These are imposed timing windows, with several cases per mission.

The candidate defers its claim until first issue, correctly leaving new Stops and Moves visible. But `order_intact` still accepts the old planned point when the waypoint has already moved. `leads_waypoint_move` then reads the new objective. The task saves the old point as private and eventually issues `doMove` there. Taking the return decision earlier loses the team case. Unconditional follow, replay and an issuer inferred from events or follower counts have [counterexamples](../research/movement_authority.md#same-point-different-obligations). A fixed wait costs responsiveness and has no reliable end condition.

### Proposed change and falsification

First turn the decisive failures into VR regressions on the held source. Pin the exact frame at the unscheduled issue boundary in tests. Retain scheduled comparisons. Separate mechanical extraction from changed permissions.

After preemption cleanup, capture the active MOVE relationship alongside the order and existing STOP. Compare at final issue for a local unit and group, the same AI-led MOVE with both formation parents self, LEADER PLANNED and no owned STOP. Decline if identical planned XY gained or lost a match (strictly under 0.1 m). Do not veto index or radius alone. Preserve the separate formation refresh tolerance and normal hand-back. Use the existing executor before ordinary travel, ATTACK `moveTo`, whole and opening hops or native fallback.

Reject stale starts, lost obligations that abstaining preserves, needless suppression of steady controls, bypassed permissions or leaked ownership. Keep utility, the follower veto, hop geometry, travel, recovery and release rules. Measure first commands, actual movement, subsequent turns or private points, all members' commands and parents, refusals, cleanup and lost opportunities. Run all three tiers, ten focused repeats, controlled and same-build comparisons and the full master A/B. Investigate the [post-veto search](../research/movement_authority.md#through-the-real-dispatcher) separately. Leave ATTACK attribution to the independent study.

### Regression before the change

The quiet replay's two extra disposable checks ran as `0dc83e2c19` (walk) and `d423d3ab68` (forward). All six missions and the rejection checks passed the study audit. Both arms of the walk panel reached the original comparison with matching flags in 13/14 pairs. Agreement with the untouched direction and roster improved from 5 to 12 of 14 overall, at a cost of eight starts. In the forward panel it improved from 10 to 12 of 14, with 12 comparable pairs. Every actual start in that panel was a hop. The injected rule in those two probes is the older, wider check. Equal team orders and sibling splits still escaped. The separate HC replay `5ae8a13d00`, `703886c044`, `1174914e9e`, `70c102aa41` passed the audit and also gave 6/6 vs 0/6. Another session's A/B overlapped this HC batch.

The [new VR test](../../tools/test_harness/bcombat_test.VR/tests/test_cover_launch_waypoints.sqf) edits both groups on entry to the final unscheduled check. Only one group receives a fixed spot via real dispatch. The [shared fixture](../../tools/test_harness/bcombat_test.VR/tests/cover_waypoint_helpers.sqf) observes native travel and the first animated stride independently. It compares the intended later plan, over 10 m physical progress after the second edit and each member's final command and two formation parents. Refusals must be clean before reservation expiry. The [benchmark](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_waypoint.sqf) instead edits on return from the scheduled probe, or independently on the next frame.

With the held PBO `264bf29b…3230`, dedicated pilot `0bc3f9c7` and both copies of `f6eea2c7` (also [on HC](../../tools/test_harness/bcombat_test.VR/tests/test_hc_cover_launch.sqf)) failed as intended with no script errors. In each 27-pair panel the 14 alignment changes all started, ten actors missed their later objective and an eleventh kept the team point but split the group. Both interrupted forward hops started then aborted. The private point matched either way. All eleven clear controls started and took the later turn. The settled and out-of-area HOLD cases already yielded. With two extra cases in `b4f49f21`, the 5 cm edit retained the route but the 15 cm edit replayed the old point.

A further HC replay on the same untouched checkout ran alone after waiting for the other workers to finish (`124f9266ed`, `34816be98e`, `17f699edd6`, `99dec33b94`). All four passed the pinned audit and challenge. All 12 immediate edit, replacement and advancement offers reached issue in the edit frame with the old plan. Release turned 6/6, gaining 74–77 m west. The candidate replayed the point 6/6, gaining 75–80 m north. The opposite team result also repeated.

### Implementation

`860b347` added the failing test and first paired comparison. `e0d93ef` extracted the waypoint observation. On that extraction `80a13770` passed the older launch, refresh and shared-route tests. All 29 new cases matched `b4f49f21` on first method, frame offset, return, later outcome, roster and cleanup. The regression still failed.

In `4f3760e`, [task admission](../../addons/main/lib/task.sqf) requires group locality before preemption. After cleanup it stores order, STOP ownership and alignment in slots 4–6. Slot 3 retains the halt epoch. The [observation](../../addons/main/lib/predicates.sqf) compares the planned XY with the active MOVE. A missing waypoint is a non-match. An ineligible plan supplies no observation. Both formation parents must be self.

Startup and issue require local unit and group. Unit loss belongs to the Local handler. A local task in a remote group uses normal refusal cleanup. Only the unscheduled issue call compares the relationship. One bounds-checked [waypoint read](../../addons/main/lib/movement.sqf) serves area, alignment and return. Ordinary order and area checks win first. A match flip at identical XY logs `waypoint alignment changed` before the claim, travel overrides or stride. Any surviving STOP stays with its existing owner.

### A counterexample with no waypoint edit during launch

Stopping all other members while a leader's launch was pending still lost a subsequent turn. In `ab1-1aa080fea7b2` (full master vs `4453f6d`) the release rejoined and turned. Both the original guard and alignment alone replayed the point in all eight copies each in `ab1-182e853609ef` and `ab1-c595165d55ae`. The [study](../research/movement_authority.md#test-of-a-narrow-veto) also recorded this case. An independent `ab1-0e800f1aa4bf` (master vs `1b5a9fc`, four repeats of seven roles) confirmed **4/4 vs 0/4**. Both lost the equal new team order 4/4. Alignment alone matched all 20 other roles.

The leader's command, parents, plan and waypoint still agreed. Only the return choice had changed. Before touching the addon again, test a veto if the **existing** return choice flips on the same, still-aligned nonzero point. Challenge loss and gain of followers against both a route and a private point. Include one remaining follower, a partner going to cover, a new equal order and an unaligned point. Require a demonstrated loss in each direction and quantify lost shelter. No veto for a mere change of membership that leaves the return choice intact. Never use the earlier choice to force a return.

### Result of the second experiment

The expanded [VR panel](../../tools/test_harness/bcombat_test.VR/tests/test_cover_launch_waypoints.sqf) failed on both owners before the change (`10db19e1` with 35 pairs, then `a138757b` with 36). The alignment-only leader missed the turn if the last follower stopped or took cover. It lost the private point and split the group if followers rejoined. Three other cases with a real change of return method already succeeded.

- `ab1-d2ff7ef04642`, master vs `1b5a9fc`, fixture `6cf8b51`, two repeats. When the others stopped, the release kept 2/2 routes but lost both team points. When they rejoined, it lost both routes and kept both private points, splitting the team. Alignment alone gave the opposite actor results. Both builds screened 12/12 real incoming reactions.
- `ab1-75f3638528bb`, same builds, `10e7200`, four repeats. Give both members cover requests in one frame, in either order. On both builds the follower left before the leader issued and the leader missed the later edit 8/8 times.
- **Retain the second invalidation** in `d5fae1d`. The observation adds the existing shared-route test as a Boolean. A still-aligned nonzero point switching return method logs `waypoint return changed`. Alignment takes priority. This affects only a pending request. After pause cleanup the live plan still determines how a successful detour ends.
- `ab1-9c90c3b0b927`, `1b5a9fc` vs `d5fae1d`, fixture `321f305`, three repeats. Of 24 extra refusals in 27 fixed pairs, 15 improved later results including roster. On actual incoming choices, obedience improved 20/27 → 27/27 and sustained screening fell 27/27 → 11/27. Imposed joins and splits cost twelve protections, an equal new personal Move cost three. The remaining difference was one of six two-person simultaneous reactions. There the partner never issued on the other build. Its one missed turn occurred in a different lane. Keep this pilot separate from the final counts.

### Test controls and calibration

- [Launch](../../tools/test_harness/bcombat_test.VR/tests/test_cover_launch.sqf) simulates player leadership, late Move or Stop, takeover, a free follower and promotion. It changes waypoint type inside preemption cleanup and restores MOVE before the next script runs. An earlier snapshot would miss both changes.
- Pilot `0a0568f1` failed to get two simultaneous eligible attackers. Use the same actor twice, first with a late COVER lock and then without. All three pilots in `9f1afb81` issued `moveTo` and gained 3.13–3.52 m east.
- [Transfer](../../tools/test_harness/bcombat_test.VR/tests/test_hc_locality.sqf) checks both actors' progress on the new owner. In ten natural Local returns unit ownership preceded group ownership but the unit was also ineligible. The controlled callback now runs normal unit setup while the group is still remote if needed. Eligible admission was refused in `153752c3`.
- `ab1-48a67f280cf9` (clean `860b347`, master vs held, 37 pairs per build). Eight scheduled objective cases fell from 7/8 to 2/8 matches including roster. Independent next-frame edits gave 3/8 on each. All eight unchanged controls passed.
- `ab1-d5ec8c952a9f` (dirty `4f3760e`, new reaction fixture) first measured a lost response. `ab1-c6305e822480` and `ab1-d3be237162aa` (dirty `aaa6d99`, wall fixture) compared held vs alignment alone. A 19 m wall outside the moving 14 m search produced only 2/8 and 4/8 cover choices. At 12 m both admitted 16/16. Screening in twelve changed cases fell 9 → 0. Suppression still owned stance at +40 s, so the final panel separates travel and suppression cleanup.
- Exclude reaction results on `4453f6d` from the final counts. Smoke could block VIEW in a subsequent scenario despite an open FIRE ray. `1b5a9fc` separates the sites by 480 m and checks visibility and smoke eligibility. In `ab1-7346922075b5` (two sequential copies per build), the revised waypoint refusal cost both cover tasks and both smoke releases at nine seconds. All four fresh post-expiry subjects acted.

### Final verification

Tested `3ffd508d5472958ef3d60026beced0287fd9c0f5`, including the test mission. The [production change](../../addons/main/lib/task.sqf) last moved at `d5fae1d`. Addon tree `393a975c`, mission harness tree `3e4a0ad1`. Linux dedicated server and HC, Arma 3 2.22.154089, CBA 3.20.0.261124, HEMTT 1.22.0 and Python 3.14.10. Fresh processes, shared worker scheduler. Host has 32 logical CPUs. Other benchmark work could overlap. No claim of CPU isolation.

```sh
hemtt check
hemtt build --no-bin
python3 tools/run_tests.py self-test
python3 tools/test_analyze_benchmarks.py
python3 tools/run_tests.py --hc -j auto --save-log .hemttout/test/suite-3ffd508.rpt
python3 tools/run_tests.py --no-build --hc -k test_cover_launch,test_hc_cover_launch,test_hc_locality \
  --repeat 10 --timeout 500 --save-log .hemttout/test/ten-3ffd508.rpt
```

All three tiers passed. Analyzer tests 55/55. Full suite `bb3a7060` 69/69 on eight shards, no skips. Focused `d0aa9953` 10/10 fresh repeats of all four tests. Zero harness script errors or warnings including HC. The raw logs include the allowlisted Linux pre-init `a3_characters_f` message and engine animation notices. The transfer check actually observed an eligible unit before its group on all ten returns and refused all ten offers.

Each owner had **360/360** later plans with more than 10 m of progress in the intended direction and the control's final command and both formation parents for every member. These are 36 related cases in each of ten missions per owner. Thus each owner had 150 alignment refusals, 60 return refusals, 20 existing settled-order or HOLD refusals and 130 uninterrupted starts. All 230 refusals per owner had no first travel or replay and were clean at 1.5 s. All actors were clean at the end. The original three edits (move, replace, advance) turned 30/30 per owner, gaining 60–71 m west. Individual, team and reverse alignment cases kept the point 30/30 per owner. Small approaches after refusal include normal route motion.

All 20 whole hops across owners made 6.47–6.92 m toward the spot while running the requested forward animation above 1 m/s. The 20 opening hops made 6.50–7.84 m during that run and ultimately approached by 18.31–18.97 m. The 20 cross-stride requests walked, with zero measured first-hop progress and 6.38–7.88 m approach. The measure excludes later snaps and braking.

**ATTACK observation only.** Each repeat lost COVER after validation, then ran an unlocked control under the same native ATTACK. The lock blocked the first call and the second actually issued `moveTo` unscheduled 10/10. The test sampled at 3 m east or after eight seconds. Nine of ten had gained 3.16–3.49 m. One ended 7.19 m **west of the start**. Its task logged `dragged off by the attack`, closest 19.0 m, then 27.2 m away. No arrival claim or attribution from this test. The independent investigator owns that comparison. The only new movement-order check concerns MOVE.

### Reading the controlled comparisons

Each build pair used the same mission from `3ffd508` (SHA-256 `af3f5aaa4b04f78bfad65ace280bc0ef11aa464a5f4f4af21ff12c13737901a2`, server configuration `0d64c55dd1b3…`). The comparisons used below passed full manifest, worker, plan, table and coverage checks in the [standard analyzer](../../tools/benchmark_analysis.md#standard-behaviour-review). The full run uses a clean working tree. Its PBO and mounted bytes equal the pin used for Git builds. Keep its label separate. No pooling across fixture revisions. Run IDs and SHA-256 prefixes identify the inputs.

| Build | Role | Main PBO | Mounted mod |
| --- | --- | --- | --- |
| `8098148` | Master, v1.26 gameplay | `19c6369cca37` | `ee13274b68da` |
| `23b407c` | Original held guard | `264bf29b3c63` | `f1cdac7e56e5` |
| `1b5a9fc` | First revision, alignment alone | `742cea644f96` | `d011cc0ebbd8` |
| `3ffd508` | Both invalidations | `0226fb0c4e38` | `49d6095a3b7f` |

- [Late orders](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_launch.sqf) include a 19 m walk, an 8 m whole hop, a 19 m request with a short opening hop and a speed cap forcing native fallback. Count starts from the decision log. Independently require less than 1 m east before going more than 3 m west or remaining stopped within 1 m. A clear control must go over 3 m east.
- [Fixed routes](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_waypoint.sqf) use a 320 m objective and 15 s before another turn, then 14 s to demonstrate direction and the matching plan. Count success only with the control and every member's final command and both formation parents. Subsequent displacement alone cannot establish obedience. Both groups receive the partner's request in the two-person lanes. The capped fallback has a speed treatment on the offered actor only. A start can end before an animated stride. Delay is unmeasured on a non-start.
- [Actual incoming choices](../../tools/test_harness/bcombat_test.VR/bench/waypoint_shelter.sqf) use passive moving AI groups, one measured pass per reacting soldier, suppression 100, cover radii 40/25 m, walls 12 m away and smoke off. No forced choice. Sustained shelter means at least one continuous second with the FIRE ray blocked within the first 12 s. The second turn comes at +26 s, scoring at +40 s. Score the actor separately from the fixed group's stricter roster outcome. Stance can still belong to suppression. Record travel cleanup first, then test normal suppression release. These settings concentrate conflicts and opportunities. Neither pass frequency nor survival in ordinary play is measured.
- Match by run, repeat, scenario and trial. For the extra cost of a veto require an old start and the specified new refusal, a valid control on both sides for fixed routes, and exposure, admission and a scheduled probe on both sides for shelter. For the return check also require the same transition in attached status. For simultaneous passes also require partner exposure, admission and an observed travel or animation call in each build. Count a protection loss only when the original screened and the revision did not. Report unmatched outcomes separately. A refusal with no observed return benefit may still prevent a first step over an order. Several groups share a mission within each repeat.

#### Full comparison with master

`python3 tools/run_tests.py ab --base master --head .` on clean `3ffd508` produced `ab1-41629ff47870`. Ten workers, five build pairs, one repeat, 25 benchmarks, 131 scenarios and 473 rows per side. No exclusions. All 2,923 metric comparisons had matching coverage, 2,770 had values on both sides. Missing values include delays on refused moves, partner observations on solo tests and outcomes never reached.

- All eight late Moves or Stops started over the mission order on master. The revision started none, with no eastward displacement. Physical obedience rose from 2/4 to 4/4 on Moves and 0/4 to 4/4 on Stops. Both started and progressed on all four clear requests. Median log delay 33 ms on each.
- Later fixed-route and roster matches **28/45 → 44/45**. Both took the three decisive turns. Master started and returned by self-follow. The revision declined before issue. All fifteen clear routes launched and matched on both. The thirteen without an imposed settlement delay had median 33 ms on both. Independent next-frame edits and their controls gave 3/8 → 8/8. The equal new array Move still escaped. All 90 offered actors were clean at the end. Both builds also held and resumed by self-follow on 8/8 existing [during and after cover turns](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_route.sqf).
- In the 17 incoming choices, sustained screening fell **16/17 → 6/17**, later obedience increased **12/17 → 17/17**. The three simultaneous lanes and three unchallenged or unaligned controls retained all six starts and protections. This one repeat mixes the original guard, alignment and return change. The separate comparisons below isolate those effects.

**Same-build control.** `ab --base master --head master -j 10`. Excluded the whole of `ab1-ed8f9768534c`. The [cover hold](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_hold.sqf) start check failed on head shard 5, `squad_sustained_20s` trial 3. The subject showed ATTACK with slot error 0.0 m and failed the group or formation requirement. No fixture change. Fresh `ab1-c2430b0b82f5` passed all 131 scenarios with the identical worker plan and compatible A/A evidence on all 2,923 metrics. In the full A/B both builds held and rejoined in all 12 cover-hold trials. After cover, the mean maximum distance from the leader grew 19.1 → 26.2 m in four trials. Master against itself varied by 10.2 m.

**Live cross-check.** Use the existing advance, ATTACK and route benchmarks. Include clear and interrupted launches and `brief_excluded`, where the full comparison recorded a first visible shot during the brief opening in 4/4 vs 0/4 cases with the tested side excluded from bCombat. The full A/B had only two trials per advance or ATTACK scenario. Under normal advance, west gained 35.5 → 28.1 m in contact, then 84.1 → 101.1 m during the withdrawal window. A/A differences were −10.5 m and +10.8 m respectively. In RED without damage the share with an empty command rose by 0.435. The same-build gap was 0.370. With damage, requests per soldier fell 1.585 → 0.835 and arrivals 1.25 → 0.585. This is different from measuring arrivals given an uninterrupted ATTACK launch.

#### Repeating the flagged live scenarios

`ab1-d65d828b337f`, then reversed `ab1-f0dcea79e20a`, three repeats each. The 12 unmodified scenarios produced 108 rows per side in each run. All 48 mission-order interruptions launched on master and none on the revision. Both builds moved on 24/24 clear controls. All 48 edits during and after cover per build hit their intended phase. Both builds rejoined every time with no final leader STOP. Mean progress of the least advanced member was 65.30 → 65.36 m during and 53.96 → 55.61 m after cover. First shots in the excluded awareness case occurred in 14/24 → 12/24. The full run's complete absence on the revision did not repeat.

For the 12 trials per side per live fight, compare requests and arrivals per west soldier separately. A lower arrival count can accompany fewer requests. Six repeat differences per scenario, including two trials in each repeat.

Same-release control `ab1-33d3902376d4`, three repeats with the same six-worker assignments. All 172 metrics comparable with A/A evidence. 168 had measurements on both sides. The four unavailable contrasts were first or second opening task time in the excluded group and the two interrupted launch delays. Each A/A mean below has six trials per side. The sign count is the number of paired repeats with a lower value on the revision out of six. A/A is head minus base.

| Measurement | Master → revision | Lower on revision | A/A difference |
| --- | ---: | ---: | ---: |
| NORMAL advance under contact, m | 51.73 → 51.08 | 3 | −6.42 |
| NORMAL gain after withdrawal, m | 111.8 → 118.7 | 2 | −6.93 |
| NORMAL advance with damage, m | 54.41 → 49.33 | 4 | −10.67 |
| LIMITED advance, m | 52.27 → 44.39 | 5 | +4.98 |
| RED, no damage, share under ATTACK | 0.876 → 0.596 | 5 | +0.087 |
| RED, no damage, requests / arrivals | 0.68 / 0.54 → 0.43 / 0.32 | 5 / 4 | −0.03 / +0.03 |
| RED with damage, requests / arrivals | 0.56 / 0.46 → 0.68 / 0.47 | 2 / 3 | +0.06 / +0.25 |
| Heavy RED advance, m | 20.30 → 13.04 | 5 | +2.48 |
| Heavy RED requests / arrivals | 0.82 / 0.52 → 0.60 / 0.36 | 4 / 4 | +0.14 / +0.28 |

NORMAL advance changed direction when the builds were reversed (−13.52 m, then +12.22 m). LIMITED fell in both orders (−11.27 m and −4.50 m), while the full run favoured the revision by 10.35 m. Its stationary exposed share rose 0.108 → 0.152 in the repeats.

Heavy RED progress fell in both orders. Survivor counts went in opposite directions across runs and changed by two soldiers in the A/A. The RED no-damage cover loss fraction was available in 12/12 vs 9/12 trials, heavy RED in 10/12 vs 12/12. These are whole fights, with varying requests, threat exposure and survival. They cannot isolate uninterrupted native ATTACK travel or identify a waypoint refusal. Keep this evidence with the coordinator's independent comparison. No ATTACK travel or threshold changes here.
**LIMITED against the original guard.** To check the adverse result, repeat just this lane with `23b407c` as baseline. `ab1-b5cf82e8d332` then reversed `ab1-64efb99cb725`, each with three repeats, two trials per side per repeat. A/A `ab1-158264207484` matched all 14 metrics. Progress rose 43.14 → 47.50 m (+8.50 m, then +0.22 m). A/A rose 3.53 m. The loss against master did not repeat against the held guard. There was more spacing. Average distance from formation slot rose **7.47 → 9.23 m** in aggregate and increased in all six paired repeats, vs +0.30 m in A/A. The fraction over 20 m rose 0.052 → 0.094. Sustained screening rose 0.576 → 0.632. Check whether this separation is useful in play. The unchanged live fixture does not identify which launches were vetoed.

#### Original candidate against the revision

`ab1-75e67e58d059` then reversed `ab1-c4f26a971bfb`, four repeats each. Each run had 360 rows per build in 13 scenarios. No run excluded. Same-candidate control `ab1-9b3b152c4935`, four repeats. All 212 metrics have compatible A/A evidence, 208 have measured values on both comparison sides. Non-starts explain the other four timing metrics.

**Release control.** On the same final mission, `ab1-c56f9209c36d` ran four repeats of `route_edit,route_roles,route_returns,route_pending` on master and the original guard. Both had 124 valid controls. Including roster, agreement fell 56/124 → 40/124. Master followed the three same-frame edits 12/12 and kept the later turn in all eight split or delayed two-person cases. The guard went 0/12 and 0/8. But in the scheduled team case the release lost the personal point 4/4 and the guard retained it 4/4. Both split the team. The independent next-frame panel matched only 12/32 on each build.

| Fixed intervention | Held | Revised |
| --- | ---: | ---: |
| Stale starts over late Moves and Stops | 0/64 | 0/64 |
| Clear launches with physical progress | 32/32 | 32/32 |
| Later route or point **and roster**, all fixed waypoint cases | 178/360 | 352/360 |
| Included above, edit, deletion with successor or advancement | 1/24 | 24/24 |
| Independent next-frame edits and controls | 24/64 | 64/64 |
| Clear route controls, including index or radius alone | 120/120 | 120/120 |
| New team Move with no change in visible relationships | 0/8 | 0/8 |

All 64 interruptions per build passed the physical check with zero eastward peak. All 120 clear detours started and arrived. On the 104 without a scripted settlement delay the median to first issue was 33 ms on each build. All 720 fixed waypoint actors were clean. Each repeat matched 22 or 23 of 45 on the held build and 44/45 on the revision. The A/A gave 88/180 vs 90/180 with 0/12 decisive turns on either side. The eight misses per build in the last row still split the team. A command or endpoint alone cannot protect them.

The decisive held failure occurred at same-frame issue in **23/23** starts. Each replayed the point. On the remaining edit, the ordinary order check caught up. The revision yielded 23 times for alignment and once for an already changed plan on a different trial. It gained 59–69 m west. In the scheduled benchmark a short forward request could walk. The revision recorded 3/8 genuine uninterrupted whole hops, 8/8 opening hops and 0/8 cross-stride hops. The candidate gave 0/8, 7/8 and 0/8. All reached the spot. The tighter VR controls above separately require a real animated run.

**Cost among comparable requests.** There were 152 intended alignment changes, including earlier independent edits. The ordinary vetoes just described exclude two pairs from the incremental count. Of 150 held launches with an additional alignment veto, 133 preserved a result otherwise lost. Eight private points already survived. Nine earlier hops ended before arrival but still returned correctly. Of 64 additional return vetoes, 40 improved the result. In total, **173 improvements in 214 comparable refusals**, with 41 showing no later advantage. The original reached the spot in 205/214. These are supplied spots.

**Actual screening.** In `route_shelter` both builds chose cover on all 48 changed offers. The held build refused two edits by the ordinary check. On the 46 remaining pairs, sustained protection fell **33/46 → 0/46**, later actor agreement rose **28/46 → 46/46**. Twelve held starts logged movement without reaching either the native call or the observed hop animation. None of those twelve screened. In 17 of the 33 cases that lost protection the actor gained later obedience. In the other 16 the actor already succeeded. Eight of those sixteen still benefited as a team. On all eight team orders both siblings ended under member 1 on the held build and under the lead actor on the revision. The 16 steady and appended routes retained screening and obedience. The next comparison isolates the additional cost of the return check.

#### What the extra return check costs

Compare **alignment alone** `1b5a9fc` with **both checks** `3ffd508` on the same final mission. `ab1-6795d08afda2` then `ab1-a8a4a20e1b39` with the builds reversed, eight repeats each. Four workers, `route_returns,return_shelter`. Then `ab1-ef6a17df0cb3` and reversed `ab1-b4080df6d0ce` ran only `return_shelter` on fresh servers, again eight repeats each. This tests the same scenario without first running the fixed panel. In total 144 fixed-spot pairs and 288 incoming episodes per build. All 49 metrics had comparable coverage and compatible A/A evidence.

**Fixed requests.** All 144 controls met the physical and plan criteria. Including final roster, agreement improved **64/144 → 144/144**. With alignment alone all 144 started and arrived. The extra check declined 128. Of those, 80 saved a later result and 48 gave no measured improvement. The 16 unaligned personal points all started and survived. The partner logged a start in both groups of every two-person comparison. The fixed panel does not measure the partner’s stride. That includes 32 pairs with simultaneous fixed requests, 16 in each submission order. The unguarded leader replayed the old point in all 32. These tests supply a fixed destination to each soldier.

**Incoming reactions.** Each of the two soldiers in the simultaneous tests independently chooses how to respond on an ordinary MOVE. No waypoint edit, forced membership change, chosen destination or delay at launch. The same-frame cues, walls and high pressure are imposed. The later edit is the challenge. All leaders and reacting partners in the table were exposed and admitted. A choice is not an issued command.

| History | Trials per side | Extra refusals | Leaders screened | Leaders kept obligation |
| --- | ---: | ---: | ---: | ---: |
| Stop all followers of a route | 32 | 32 | 32 → 0 | 0 → 32 |
| Stop all followers of a team Move | 32 | 32 | 32 → 0 | 32 → 32 |
| Followers join a route | 32 | 32 | 32 → 0 | 32 → 32 |
| Followers join a private Move | 32 | 32 | 32 → 0 | 0 → 32 |
| New equal personal Move | 32 | 32 | 32 → 0 | 32 → 32 |
| Unaligned personal point, followers stopped | 32 | 0 | 32 → 32 | 32 → 32 |
| Two independent reactions, leader cued first | 32 | 0 | 32 → 32 | 32 → 32 |
| Two independent reactions, partner cued first | 32 | 5 | 32 → 27 | 23 → 32 |
| Two independent reactions with a third soldier | 32 | 0 | 32 → 31 | 32 → 32 |

**Imposed changes.** Gaining or losing followers cost a protected detour in **128/128** matched aligned cases. The leader had averaged 7.48 s screened over the first twelve seconds. The refusals protected 64 obligations and gave no eventual advantage in the other 64. An equal private re-order cost another 32/32 with no improvement on the later measure, although bCombat avoided moving over a fresh order. The unaligned control lost no protection.

**Independent reactions.** In two-person groups the leader yielded **5/64** times (3/32 in the main runs, 2/32 in the separate repeats), always with the partner cued first. Both requests were admitted each time. In all five the partner went to cover, the leader stayed exposed and took the later turn, and the partner ended attached. At the [movement threshold](../../addons/main/lib/utility.sqf) of 1.5 m/s the revised leader was already moving in 21/64 trials and refused 2/21. The other three refusals were among 43 slower actors. Partner speed was not recorded. With a third soldier, 0/32 extra refusals. One leader lost protection after a launch. In the separate fixed sibling control a follower actually stopped while another remained attached, and the leader still launched.

**What can be attributed.** In the two-person comparison, 51 → 48 partners reached native travel or the hop animation call, 43 → 40 obtained sustained screening and 43 → 35 groups screened both members. All 128 groups ended with both formation parents pointing to the leader. A partner call was observed in both builds in 37/64 trials. No paired trial showed the same follower departure before issue on both builds. In those five comparisons the other build’s partner reached `hop_play` four times. In the fifth we observed neither travel nor an animation call. These observations establish that the animation was requested. The stride measurement belongs to the separate hop panel. The five lost starts and exposures are real. **How many of those five would have obtained protection remains unmeasured.**

There is evidence that the opportunity is valuable. On the ten alignment-only launches with the same observed departure, all ten leaders and partners achieved protection. Nine leaders replayed the point and missed the turn. One abandoned when the order changed and turned successfully. These ten cases are descriptive, separate from the five refusals. Membership at the scheduled probe can differ from membership at the animation call. A hop can commit to turning first. The owner decision and the recorded hand-back matter here.

**Variation.** `ab1-d281a89250e8` ran eight repeats on `1b5a9fc` twice. Fixed agreement was 32/72 on each. Screening was 72/72 on each across the nine incoming histories. In two-person groups the leader lost the last follower before launch 3/16 vs 4/16 times. All seven replays missed the turn. Both soldiers obtained screening in 13/16 vs 11/16. Across all four A/B runs the deliberately mixed incoming total was 215/288 → 288/288 obedient and 288/288 → 122/288 screened. Each of the 32 repeats improved obedience and reduced shelter. Both builds cleared travel resources on all 288 and passed cleanup after suppression release. Partner cleanup was measured on the 96 simultaneous reactions per side and passed throughout.

#### Could more cover be retained?

The original guard can replay a stale waypoint. The alignment check corrects those cases, including solo and acting leaders. The extra return check protects **only** a pending launch whose matching point would now use a different return. It introduces the loss measured against `1b5a9fc`.

- Keeping just alignment would preserve all the successful detours on the matching split and join cases. It also repeats the release regression when the last follower stops, and erases a private point on reattachment.
- Dropping just the loss direction strands the route. Dropping just the gain direction loses the private Move. Only checking leaders with followers misses solo, isolated and newly separated soldiers. Exempting a follower's own cover task fails the two-person controls, including the same-frame requests with no artificial delay. Exempting hops also fails. Three of the ten alignment-only launches with an observed follower departure logged a direct hop first, replayed the point and missed the turn.
- Retaining the old return choice saves a known waypoint and can erase a private point. The actor, destination, command and final formation alone cannot select the correct return. The paired histories and [earlier collisions](../research/movement_authority.md#same-point-different-obligations) are counterexamples. A new team order with no change in the tested signals remains a failure. A rejection based on any formation event would also hit the surviving-follower control.

I found no less restrictive **tested** alternative preserving all demonstrated obligations. This is a choice to protect orders during a specific change, with real lost cover. It gives no guarantee for an edit already complete at admission, a later edit with a stable ambiguous starting plan, a radio command still hidden at issue, the existing STOP watcher’s grace interval or an order hidden underneath ATTACK. The veto does not authorise a follow, resubmit an old destination or solve the separate follower veto. It makes no estimate of incidence in play.

### A second incoming reaction after refusal

[Reaction panel](../../tools/test_harness/bcombat_test.VR/bench/bench_launch_reaction.sqf), same two held-comparison runs. Even trial numbers get only the mission change. Odd twins also get an actual 19 m dispatch. Either lock PATH on both and remove it at +1.5 s, or move both active waypoints to a short leg at probe return. At +4 s place the next opportunity relative to each soldier. At +9 or +11.5 s send a fresh measured close pass through `bullet_incoming`. Use different actors at each delay. Neither search stamp is reset. The [pass helper](../../tools/test_harness/bcombat_test.VR/bench/helpers.sqf) resets `bcombat_suppression_time` to open one fresh bullet window, with pressure set to 100. This does not test a burst. Verify the new opener, decision and task. Count an actual smoke release via FiredMan. Require at least a second of reduced VIEW to both eye and aim point while FIRE remains open.

All revised actors were stationary, eligible, exposed and initially clear to VIEW. All smoke lanes had a proposal. All 64 offered actors were clean after refusal with a stamp exactly ten seconds after admission. Each cell below is **untouched → offered** out of eight pairs per cause and delay, no exclusions.

| Cause and actual delay | Wall task and sustained screening | Smoke task and release | Sustained VIEW denial |
| --- | ---: | ---: | ---: |
| PATH, 9.00–9.19 s | 8 → 0 | 8 → 0 | 7 → 0 |
| Waypoint, 9.00–9.19 s | 8 → 0 | 8 → 0 | 6 → 0 |
| PATH, 11.50–11.70 s | 8 → 8 | 8 → 8 | 7 → 5 |
| Waypoint, 11.50–11.70 s | 8 → 8 | 8 → 8 | 5 → 6 |

At nine seconds every offered reaction reported throttling. The controls obtained 16/16 sustained wall protections and 13/16 sustained smoke screens. After expiry no offered actor was throttled. Smoke release did not guarantee protection. The original candidate also lost all eight wall and eight smoke opportunities after PATH refusal. Its waypoint subjects instead started the first move 32/32 and none passed the early cleanup check. Exclude them from claims about a **refused** launch. The unchanged PATH result distinguishes an inherited dispatch defect from its increased reach on this revision.

### Separate proposal for coordinator review

**Original proposal at `7bde7bf`, implemented separately in the [cooldown correction](#cooldown-correction).** The held candidate inherited a commitment on admission. The new refusals expose it on more paths. The [reaction comparison](../../tools/test_harness/bcombat_test.VR/bench/bench_launch_reaction.sqf) demonstrates a lost opportunity, without testing a replacement timer policy.

#### Current writers and readers at 3ffd508

| Site | What it owns |
| --- | --- |
| [`evasive_cover`](../../addons/main/lib/suppression.sqf) after choice | Writes `bcombat_move_to_cover_checktime = time` only for a ready search. A real smoke probe has its own `bcombat_smoke_grenades_checktime = time`. The charges stand even on stale results, rejected admission or an alternative winning. |
| `cover_dispatch` after `task_set` | Reserves the position, writes `time + 10` and counts a queued move. Includes explicit requests, the stored fallback after smoke admission loss, and eligible reconsideration. Raw task calls, [halt](../../addons/main/lib/halt.sqf) and voluntary [contact](../../addons/main/lib/contact.sqf) bypass this writer. |
| [`task_adopt_cover`](../../addons/main/lib/task.sqf) | **Continue** promotes the same contact walk in place and writes `time + 10`. Stay, a retained hold and halt adoption use other paths with no such write. Choosing another cover spot uses dispatch. |
| `task_move_to_cover` failure | A timeout, short `moveTo`, failure to reach cover or being dragged away under ATTACK writes `time + 1`. This replaces the previous stamp. It can shorten a recent commitment or impose a new delay after a later failure. |
| [`cover_situation` and `cover_choose`](../../addons/main/lib/utility.sqf) | Ordinary re-entry requires more than one second past the movement stamp. A hit can reopen the search once the stamp is no longer in the future. Contact uses its own permission. A throttled search also removes smoke from the comparison. Smoke probe limits and actual grenade cooldowns are independent. |
| [`cover_retry_check`](../../addons/main/lib/task.sqf) | Checks its own array by reference, consumes it once, requires over one second past the stamp and rechecks group, task, ATTACK, permissions and knowledge. A qualifying dragged incoming or hit leg can ask once at about +2.1 s, within +2.05 to under +4 s. Reconsider cannot chain. |

#### Smallest correction to try separately

1. Leave selection, probe budgets, reservations, queued statistics and the running-task guard in place. Replace the dispatcher's long write with a task argument carrying the **absolute deadline** `admission time + 10`. For example, normalize slot 7 after alignment to `[pending, deadline]`. Start pending, with no deadline for raw, halt or contact tasks. The dispatcher sets it explicitly. Trigger names cannot distinguish direct requests from dispatch.
2. In the unscheduled `cover_launch` first-issue call, after final validation, require the current handle, local unit and group and the pending state in the **live** arguments. At the movement claim consume this state once and publish any deadline. For native travel this is the block issuing `doMove` or `moveTo`. For a hop this is committed control of MOVE, PATH and steering, even if interrupted before [`hop_play`](../../addons/main/lib/hop.sqf). A rejected hop that never commits can still start its validated walk. Preserve the admission deadline on success. No second charge on a snap, handoff or reissue.
3. Keep the existing +10 from **adoption time** for Continue on an intact, issued contact walk. If adopted while pending, put that deadline on the same task for first issue. [`cover_moving`](../../addons/main/lib/owner.sqf) starts at admission and an empty command can pass `owner_move_intact`. Absence of `issuedMove` alone cannot prove pending either, since cleanup removes it. Check the task phase and live contact move. A held option can win without a new search. In that case a veto must preserve the exact prior stamp or absence. Stay and a replacement follow their own normal paths.
4. A veto, cancellation, preemption, death or locality loss before issue discards the task without a timer write. Never refund by timestamp equality. Two tasks can have identical deadlines. Normal re-entry exits while running. Keep the later ATTACK +1 assignment and one-shot token. Its scheduled write precedes the final self-clear identity check. Guard it with current handle and locality against a displaced script. Do not take a maximum or minimum of deadlines. [Local loss](../../addons/main/lib/unit.sqf) clears task, retry and smoke probe. The existing local movement scalar can outlive a round trip. Keep that separate policy intact. No pending state travels to another owner or back.
5. A refused launch creates no retry or fresh decision. Keep normal event coalescing, the one-second search budget, hit exception, explicit requests, held options and smoke limits. New evidence can enter through the existing decision. No replay, extra polling or timer-triggered dispatch.

**Falsify before integration.** In [smoke decision](../../tools/test_harness/bcombat_test.VR/tests/test_smoke_decision.sqf) replace the synchronous +10 fallback expectation with probe-only while pending and the same original deadline on successful first issue. Include a real initial search. The fixed dispatch here bypasses it. In [contact cover](../../tools/test_harness/bcombat_test.VR/tests/test_contact_cover.sqf) try promotion before issue with its +20 sentinel intact, then compare veto, actual issue and promotion during travel.

Count openers, collections, admissions and first commands over a burst, just inside and outside one second, at +9 and after +11. Test a hit over the ordinary budget, a second shooter, persistent and lifted locks, same-frame replacement, transfer out and back, older STOP ownership, hops, fallback and the existing [retry controls](../../tools/test_harness/bcombat_test.VR/tests/test_attack_cover.sqf). Require no search loop, cancelled order resurrection, delayed recovery or altered successful deadline. Verify protection on genuine new evidence and issue another route edit after the next detour. A now-isolated leader could still replay a stable point. The +11.5 s cohort cannot rule out that loss or repeated refusals after quicker re-entry.

### Evidence and replay

Three collections preserve the comparisons, including adverse results, and their same-baseline controls. See the [original candidate and release](../benchmarks/cover_launch_revision/index.json), the [cost of the extra check](../benchmarks/cover_return_cost/index.json) and the [repeated live controls](../benchmarks/cover_launch_live/index.json). Use the [archive guide](../benchmarks/README.md) to verify the original inputs. The archive holds 4,244 rows in 15 runs. All files matched the original bytes and the collection hashes. Repeating the reviews on the archived inputs produced identical analyzer JSON. Runtime logs and routine full runs stay in the ignored test directories.

Use a clean `3ffd508` checkout. Substitute `8098148` for master if it has moved. Also run the first, second, fourth and fifth commands in reverse and with the baseline on both sides. Repeat the second without `route_returns,` in both directions for the independent shelter series. Only the historical study uses `ab65841`.

```sh
python3 tools/run_tests.py ab --base 23b407c --head 3ffd508 \
  -k bench_cover_launch,bench_cover_waypoint,bench_launch_reaction --repeat 4 -j 8 --timeout 1400
python3 tools/run_tests.py ab --base 1b5a9fc --head 3ffd508 \
  -k bench_cover_waypoint --scenario route_returns,return_shelter --repeat 8 -j 4 --timeout 600
python3 tools/run_tests.py ab --base master --head 23b407c \
  -k bench_cover_waypoint --scenario route_edit,route_pending,route_returns,route_roles --repeat 4 -j 8 --timeout 660

python3 tools/run_tests.py ab --base master --head 3ffd508 \
  -k bench_cover_route,bench_advance,bench_attack,bench_cover_launch,bench_close_awareness \
  --scenario turn_in_cover,turn_after_cover,advance_normal,advance_limited,attack_red,launch_,brief_excluded \
  --repeat 3 -j 6 --timeout 1500

python3 tools/run_tests.py ab --base 23b407c --head 3ffd508 \
  -k bench_advance --scenario advance_limited --repeat 3 -j 6 --timeout 600

A=docs/benchmarks/cover_launch_revision
python3 tools/analyze_benchmarks.py "$A/ab1-75e67e58d059" "$A/ab1-c4f26a971bfb" \
  "$A/ab1-c56f9209c36d" "$A/ab1-b5cf82e8d332" "$A/ab1-64efb99cb725" \
  --baseline 23b407c --noise "$A/ab1-9b3b152c4935" --noise "$A/ab1-158264207484"
B=docs/benchmarks/cover_return_cost
python3 tools/analyze_benchmarks.py "$B/ab1-6795d08afda2" "$B/ab1-a8a4a20e1b39" \
  "$B/ab1-ef6a17df0cb3" "$B/ab1-b4080df6d0ce" --baseline 1b5a9fc --noise "$B/ab1-d281a89250e8"
C=docs/benchmarks/cover_launch_live
python3 tools/analyze_benchmarks.py "$C/ab1-d65d828b337f" "$C/ab1-f0dcea79e20a" \
  --baseline 8098148 --noise "$C/ab1-33d3902376d4"
```

For the return-cost table, filter `return_shelter` by trial or `case`. Trials 0–3 impose the two opposite split and join histories, 4 is a new individual Move, 5 the unaligned control, 6–7 the pair, 8 the trio. For `refusal_path` and `refusal_waypoint`, compare adjacent even and odd trials within the same build and repeat. Lanes 0–1 and 4–5 test walls, 2–3 and 6–7 smoke. Trial numbers 4–7 use the later delay.

The full run overlapped other bCombat workers at startup (including `ab1-ae09a6a1d09c`), with first launches staggered from 08:25:40 to 08:26:47 UTC. Only our batch was visible in samples at 08:29, 08:32 and 08:39. The next external batch started about eight seconds before the last pair finished. This is a sample of shared-host activity. Neither CPU isolation nor identical AI scheduling can be assumed. Checked active workers, CPU pressure and memory pressure. The host’s load average alone cannot measure queueing.

After the overlap request, the next two large external campaigns (`ab1-3c7422c01de2`, `ab1-1da169be7f27`) and a final worker finished before the quiet HC replay began at 08:46 UTC. The final focused batches and the full A/A runs were staggered. Each began only after checking for no other live bCombat workers. The scheduler still applied throughout.

The reversed 12-scenario comparison ended at 10:30:21 UTC. The next external batch appeared at 10:30:27, so the matching live control waited for a gap and started at 10:42:36. Only its six workers were visible at 10:44 and 10:54. The single-scenario LIMITED comparison found a gap at 10:56:45. Another batch (`ab1-3487f5a391fa`) began a second later. The scheduler started our six workers at 10:57:52–53. Two external workers remained at 10:58:10, none at 10:58:31. The reverse and its A/A started on a clear host.

### Proposed combined playtest

For the coordinator after reviewing the independent ATTACK result. No human playtest of this revision yet. Compare v1.26 and a fixed combined build on the same mission. Begin on defaults, repeat the short and long approaches with Direct Cover Hops off. Use owner debug levels `6,30,70`, the [optional human recorder](../research/probes/movement_authority/manual.md) and short clips of the first few metres. Mark when the owner first saw each order.

1. **Two turns.** In Eden, lead an AI patrol toward a distant MOVE past a wall. In Zeus or by a timed mission edit, move the active point across the route as the leader breaks for cover. Repeat just before the break and during the hold. Redirect it again after the patrol has resumed. Watch the leader and the last member through both turns. Check that a default uninterrupted group still reaches shelter and resumes. Repeat solo and with the original leader stopped while another member leads. Run two soldiers past separate cover on one MOVE. Give both a reason to react together. Compare a third soldier staying in formation. Note who reached cover, whether anyone was left exposed and whether all still turned.
2. **Private order.** Pair the patrol with one under an individual or team Move to the original point. Leave a twin unchallenged. Try both an edit away and an edit onto the personal point. Check each member's final command, physical travel and formation parents against the twin. Also give an equal new order with no waypoint change to expose the remaining ambiguity.
3. **Player squad.** In SP and hosted MP, have a human leader issue Move across the approach, Stop, Return to Formation and Engage. Include an unchanged follower and the player-squad opt-out. Watch for a first step the wrong way, lost personal order, stuck stance or stranded stop. Distinguish a visible replacement before launch from a radio order that appeared after it. Confirm an actual forward dash and a walk after a refused hop.
4. **Response after refusal.** Repeat on a server and HC, with fresh contacts at roughly 9 and 12 seconds, an exposed wall and an open smoke opportunity. Compare fresh protection, exposure, hesitation and any excessive repeat searches. During a second request from a halt, impose and release a temporary PATH lock. Check that the original hold still releases with the group.
5. **Ownership.** Transfer the AI group while a task is pending, then give a fresh order once both group and unit are local. Repeat with a Zeus takeover and release, and a human joining in progress. Check speed, posture, overrides and absence of a stale launch on both peers. Complete the [manual release matrix](../../tools/AGENTS.md#manual-release-matrix) and the separate uninterrupted ATTACK checks on the same build.
6. **Advance.** Compare NORMAL and LIMITED speed under contact, then remove opposition. Check both leader progress and the slowest follower, time spent standing exposed and distance from formation slots. Record whether extra spacing bought any protection and whether the group closed up after the threat ended.

Flag a missed second turn, a lost private point, an unwanted first command over a visible restriction, a group split that the untouched group avoids or a persistent override. Also report a meaningful protection loss in ordinary play even when the new order survives.

## Original candidate at 23b407c

Historical record of the first guard. The results below predate the waypoint study and the revision.

### Decision

A soldier accepts cover to the east. The mission orders him west or stops him while the route is being checked. Yield before the first step. If the original order still permits cover, launch promptly and preserve the usual return to formation, personal Move or shared route.

This is an execution guard. Keep the choice of cover, formation veto, hop geometry, speed, braking, later legs, recovery and release policy. Leave follower waits and orders hidden by ATTACK to their separate investigations.

### Reproduction on v1.26

The [original test](../../tools/test_harness/bcombat_test.VR/tests/test_cover_launch.sqf) passed on Linux dedicated Arma 3 2.22.154089. It intervenes before the task starts. The extension gives a real mission command as the scheduled `hop_probe` returns, after validation but before travel. It leaves the plan unchanged and adds no sleep. Incoming fire permits an 8 m opening hop toward the 19 m spot. For fallback, the mission caps speed at 1.5 m/s just after a valid 8 m probe.

Three fresh missions ran the extension with the unchanged addon. All 27 interrupted launches issued stale movement. All 15 controls used the expected first method and travelled east. Distances below are peak eastward displacement during up to ten seconds.

| Case | Mission Move 50 m west | Mission Stop |
| --- | --- | --- |
| Ordinary 19 m | 19.0–19.2 m east | 17.9–19.3 m east |
| Whole 8 m hop | One went 8.1 m east before turning west. Two went west directly. | 8.1 m east |
| Partial hop then walk | All three went west despite starting a hop. | 18.4–19.0 m east |
| Rejected hop, native fallback | 6.4–6.6 m east | 6.6–6.7 m east |
| Replace a planned personal Move north | Command still MOVE, changed non-formation plan visible. 17.9–18.8 m east and holding STOP. | Untested |

**Natural scheduling check.** A disposable mission queued 96 spaced solo requests together, cycling ordinary, whole and partial travel and alternating Move and Stop. An external per-frame observer acted only on a live claim with no issued movement, hop or travel log yet. No addon hooks or forced yields. One pilot caught a stale hop that went west. In ten more missions all eight observed gaps led to stale hops. One whole hop went 7.7 m east under MOVE. A whole and a partial hop went 7.7 and 18.9 m east under STOP. Five went west without measurable eastward travel. Ordinary-only batches caught no gaps in ten missions of 96 and five of 240. As in the [earlier investigation](perceived_evidence/movement.md#a-real-order-can-also-arrive-too-late-for-the-first-check), actors shared each mission's timing. These conditional results cannot estimate frequency in play.

### Execution and cleanup

1. After preemption, [task_set](../../addons/main/lib/task.sqf) keeps the halt epoch in slot 3 and stores an order snapshot and prior STOP ownership in slots 4 and 5 for every cover trigger. The pending task owns the requested position, reservation and any startup stance. An old hold keeps its order watcher. Claiming movement now would let `can_reposition` excuse a foreign STOP and `can_move_to_cover` bypass player orders.
2. `cover_launch` checks the captured task handle, locality, AI eligibility, destination, player orders and the original group, leader and command. The [order comparison](../../addons/main/lib/movement.sqf) permits formation updates but rejects a changed non-formation MOVE point or plan mode. Contact also requires formation and current evidence. An already held STOP needs continuous ownership. A pending STOP still showing the old MOVE vetoes the launch without discarding the watcher's grace period.
3. Check once at startup and again **in the same unscheduled execution as the first movement**. On success, take the [movement claim](../command_ownership.md#21-inside-the-task-registry) and travel overrides. The task and hop handoff share the accepted anchor and prior Move. Native travel calls `cover_travel` for `doMove` or ATTACK's `moveTo`. A whole or opening hop calls the guard inside [hop_start](../../addons/main/lib/hop.sqf) after its eligibility checks and before its first stride. Route probes stay scheduled. A plan that goes stale again at handoff counts as a refusal. A refusal allows a newly checked native fallback. A hop that ended before the caller resumed still counts as started.
4. A veto releases this reservation and stance through task cleanup. It bypasses failed arrival and rejoin, so neither `doStop` nor a hand-back overwrites the new order. [owner.sqf](../../addons/main/lib/owner.sqf) drops a superseded claim and restores a surviving hold's trigger, halt epoch and contact group. A cancelled or remote script yields to the task and locality handlers. The old owner also drops its travel stance tag without changing the remote unit.

### Verification

The failing regression is `5681af2`. Gameplay is `fdf340a` plus `e3b9bf5`. The [extended VR checks](../../tools/test_harness/bcombat_test.VR/tests/test_cover_launch.sqf) in `b7d895e` cover late PATH, MOVE and COVER locks, zero speed, cancellation, a replacement task with only a position request, a new Move during the scheduled re-probe, interruption just after a successful start and an existing halt STOP under a lock or replacement order.

The first [HC transfer](../../tools/test_harness/bcombat_test.VR/tests/test_hc_locality.sqf) left the old owner's startup stance tag behind. Cleanup now drops that tag. The first immediate Move on HC1 also failed to progress 3 m. The test now waits for both group and unit ownership and four frames, then gives the subject and an untouched control matching orders. Both progressed 3.5 m west in the first recheck. Ten fresh HC and launch repeats passed together on `fdf340a`. Movement immediately during transfer remains unverified.

The first full run passed 65 of 67 tests, including HC, with zero script errors. Two corrections followed. Both fixtures and the launch checks then passed together in three fresh missions.

- [test_contact_cover_hold](../../tools/test_harness/bcombat_test.VR/tests/test_contact_cover_hold.sqf) models an accepted voluntary arrival using the same STOP. Rolling back every `cover_begin` undid that acceptance. Only a pending task admitted from an owned STOP now saves the previous release rules.
- [test_task_invariants](../../tools/test_harness/bcombat_test.VR/tests/test_task_invariants.sqf) Lead7 dispatched cover on the first visible MOVE. A disposable dedicated probe saw `[0,0,1e+09]` and `DoNotPlan` change to `[0,0,0]` and `LEADER PLANNED` at startup twice. A separate Move to `[7470,5000,0]` followed the same sequence. The guard yielded in all three. A fresh personal Move settling at that point can therefore cost a cover opportunity. The fixture now asserts the intended planned zero before dispatch, then still requires a claim, an empty return point and a valid squad anchor.

**Ten fresh dedicated missions on the corrected build** (`--no-build -k test_cover_launch --repeat 10 --timeout 500`) had zero stale starts in 90 interrupted cases. All 50 Moves ended 5.0–21.9 m west with at most 0.2 m eastward excursion at log precision. All 40 Stops held. All 50 controls used the expected method and went 6.0–19.3 m east. Every lock, hold, replacement and cleanup check passed.

**Final checks.** HEMTT check and build and the harness self-test passed. Fresh `--hc -j auto` passed all 67 tests across eight shards, including HC locality, route edits, formation, halt, contact, ATTACK and hop coverage. No skips, script errors or script warnings. The RPT includes stock animation loop warnings and the harness-excluded pre-mission Linux `a3_characters_f` message.

The [controlled A/B](../../tools/test_harness/bcombat_test.VR/bench/bench_cover_launch.sqf) ran three fresh server pairs against `9ad144b`, eight seconds per scenario. Each pair exercised ordinary, whole, partial and capped fallback travel. A Move needed over 3 m westward progress, a Stop needed STOP within 1 m, and neither allowed a 1 m eastward excursion. Uninterrupted controls needed over 3 m east. On both builds the median time from request to the first travel log was 33 ms, with means of 44 and 47 ms. Actual animation onset needs observation in play.

| Result | v1.26 | Trial |
| --- | ---: | ---: |
| Stale cover starts | 24/24 | 0/24 |
| Mission Moves obeyed physically | 6/12 | 12/12 |
| Mission Stops obeyed physically | 0/12 | 12/12 |
| Uninterrupted controls moved | 12/12 | 12/12 |

The full A/B (`ab --base master --head . -j 26`) passed all 26 fresh servers, 23 benchmarks, 121 scenarios and 790 rows. Stale starts fell from 8/8 to 0/8. All four controls moved on both builds, with mean travel log delays of 41 and 42 ms. Both builds resumed all eight edited routes without replaying the old point or ending in STOP. Live ATTACK travel and arrival results varied in both directions over two trials per scenario. These small samples cannot establish a general change in combat outcomes.

Two timing differences in that run reversed in four more repeats (`--scenario sharp_turn,halt_then_move --repeat 4`). Time below 1 m/s on sharp native turns rose from 0.41 to 0.80 s in the full run and fell from 0.65 to 0.58 s on repeat. All 12 repeat turns per build arrived and stayed in the area. Time until all three followers moved 3 m after a halt rose from 2.33 to 2.82 s, then fell from 2.52 to 2.29 s across 16 groups per build. No consistent slowdown appeared.

The [combined playtest protocol](#proposed-combined-playtest) supersedes the original manual checklist.
