# Fighting from successive positions

[Moving between positions](../decision_roadmap.md#moving-between-positions) · Merged in `8b239cc` inside [voluntary positioning](voluntary_positioning_synthesis.md#integration-on-master), released in v1.29 · 22 December 2026 · Base `0aa4540` · `codex/successive_cover` · Playable code `dff3e70`

## Decision and scope

A rifleman has made it behind a high fence. As pressure drops he should be able to see and contribute again, keeping a useful position or going directly to another opening. A second lost angle can justify a third position. The prototype is **on by default** through Initiative in Lulls. It uses one valuation in YELLOW and RED.

The existing maintenance sweep checks release before initiative. Initiative can rise, lean or try a short edge step, but the ordinary shift cannot borrow a movement claim. Existing travel can already take a hold directly. It normally restarts quiet time, expiry and leader distance on arrival, and protection short of the requested point can stop a walk behind an obstruction.

## Implementation

- At the first outdoor cover claim, the [owner](../../addons/main/lib/owner.sqf) can remember a local AI-led formation return or a shared MOVE, including a leader's free Halt. The original six-metre leader or eight-metre follower circle must include that first destination. A private Move, active Contact Cover policy, fixed post or special waypoint gives no such permission. The initial hold supplies its ordinary quiet time, minimum, absolute cap and leader distance. This record does not survive release or locality loss.
- [Initiative](../../addons/main/lib/initiative.sqf) checks a settled STOP on the existing maintenance sweep. The first opportunity is due after 1.2–2.2 s, then after 2.5–3.5 s between blind comparisons, depending on disposition and rounded to the next sweep. The last two seconds of shooting or incoming fire exclude this early check. A new landing gets one earlier callback at 0.48–0.88 s with its exact local hold, after checking release. Task priority and existing immediate reactions still apply. The ordinary lull and its backoff continue to govern ordinary fire.
- A clear eye line to the estimate keeps the current position. While blind, [the comparison](../../addons/main/lib/position.sqf) adds transfer and return to the existing recovery, rise, optional lean and edge scores. The original initiative eligibility still applies. Travel additionally requires actual presence at the owned STOP, a live unchanged duty, permission to fire and to move, detail range and recent personal hostile evidence with at most 2 m error. No trip during native ATTACK, an order change, wait for covered rejoin, pending STOP, mission speed cap or posture lock. The current position and destination must stay inside the original circle.
- Charge a possible angle 2 points to switch, 0.35 per metre, 0.32 per predicted exposed metre, one for standing and three if a 0.9 m short landing loses screen or opening. Start with the existing 15-point opportunity decaying with personal sight age. Travel requires less than 20 s age, suppression at most 25, at least five seconds left on the cap and at least three metres to travel. A missed shot or group report cannot refresh the personal sight clock. A clear recent personal view with an open muzzle lane can buy up to five seconds of commitment to the same pose, place and angle. Returning near the previous departure or chosen point within 25 s costs 14. Emergency cover decisions ignore this history.
- Search only when the optimistic score could win. The existing outdoor collector takes at most 16 hard objects, returns at most one point per object and skips defilade here. Test up to four low finalists for a usable eye and muzzle, blockers, the short landing and crossing. Maximum trip length is the smaller of the configured object radius and 10 m. A tie retains the earlier option. Firing permission and actual pose still belong to the existing fire executor. A forecast has no authority to fire.
- A blind soldier can choose to resume a live route or close a widening leader gap after the minimum. Mandatory releases still take precedence. [Travel and rejoin](../../addons/main/lib/task.sqf) use the same task, initiative priority, hop or native travel and one movement claim. Revalidate before the first stride. Veto retires the new reservation and retains the original hold and review. Taking movement spends that review. Carry the original anchor, prior point, editable group route, Halt epoch and limits across up to two transfers. Do not stop early just because intermediate shelter hides the body. Check a low hard screen at the actual landing. The launch and travel check the existing duty again and a later order can interrupt. See [command ownership](../command_ownership.md).

## Controlled evidence

[Fixture](../../tools/test_harness/bcombat_test.VR/bench/bench_successive_cover.sqf) · [Regression](../../tools/test_harness/bcombat_test.VR/tests/test_successive_cover.sqf)

Nine lanes at least 3 km apart. A stationary opponent 75 m north becomes visible before the fence appears. No reveal, supplied claim or scripted ATTACK. Seven lanes let ordinary Halt select the first trip. Route and edit request a first cover task under a real MOVE. A low alternative appears only after the first hold. In the second-obstruction lane a shutter closes at 15 s and a left wall appears. Personal Move and waypoint change occur about 6 s after the start. Route lanes and the personal Move remove the opponent at 12 s. The target-loss control kills it at the first hold. These are designed geometry changes in VR. The opponent holds fire and damage is off. They do not demonstrate survival, a natural moving enemy or a live suppression curve.

Poll approximately every 0.26 s. Sight needs a living target, personal sight within one second and a clear eye-to-aim VIEW ray. Count FIRE screening of pelvis, spine2 and spine3 from the opponent's eye. A linked hit tracks the shooter's bullet through HitPart. At issue the fixture records physical VIEW, proximity to the held position and torso screening. The fixed-height exposure measure uses a separate chest ray. Measure positions across crossing and hold. An owner event, a geometric lane and fresh personal sight answer different questions.

### Depth test

Early exploratory pairs `ab1-6713b119b746` and `ab1-5f2fd489b039` used different evolving fixtures. The first produced a full second transfer in both modes, many standing shots and an ambiguous RED personal Move with negative gain. The second exposed a short landing and a missed opportunity. Neither pilot has a matched same-build control. Keep them separate.

I tried aiming 1.1 m inside a short wall at `8e23b53`. In `ab1-0e1d664cdf81` the six YELLOW assignments across single, second and short wall in two paired missions completed eight transfers and regained **zero** fresh views. Estimated standing geometry alone was misleading. RED recovered six views but averaged 40% exposure after its first hold. Several later variant missions reused sites and sometimes missed initial acquisition in the working-wall control. Restoring the ordinary 0.55 m inset was the sole gameplay difference at `dff3e70`. The three fresh YELLOW pairs below support that choice in this scene. This is no general wall-depth estimate.

### Final playtest build

Three runs used the same mounted candidate and fixture. The first three YELLOW mission pairs (`ab1-c0557d8579da`) were on the corrected working tree from `8e23b53`, then committed as `dff3e70`. Two further runs on the clean commit added one YELLOW and one RED pair each. `ab1-a4ff739f6f8f` also tested a single voluntary transfer and `ab1-6545df1fff81` disabled episode memory. Each pair had a fresh mission on each side. No cross-lane events were reported. The three blind lanes are single opening, second obstruction and short wall. Counts below refer to assigned riflemen, **nested in five YELLOW and two RED pairs**.

| Blind lanes, default settings | YELLOW master → prototype | RED master → prototype |
| --- | --- | --- |
| First hold observed | 15/15 → 15/15 | 6/6 → 6/6 |
| Fresh sight after the first hold | 0/15 → 14/15 | 0/6 → 6/6 |
| Any hit-linked shot | 0/15 → 14/15 | 0/6 → 6/6 |
| Clear held hit with at least one torso point screened | 0/15 → 12/15 | 0/6 → 5/6 |
| Clear held hit with at least two points screened | 0/15 → **2/15** | 0/6 → **1/6** |
| Blind and still, mean share after first hold | 100% → 64.0% | 100% → 29.5% |
| Chest exposure, mean share after first hold | 0% → 1.3% | 0% → 34.6% |
| Standing samples | 0/1,722 → 460/1,718 | 0/685 → 281/685 |

**Opportunity.** After the first observed hold all 21 prototype soldiers compared within 1.59–5.05 s with sight ages of 2.49–5.78 s. Suppression was zero in those lanes. Median delay from the first hold to renewed personal sight among successes was 6.38 s YELLOW and 6.65 s RED. In the five YELLOW pairs, 2, 3, 2, 2 and 3 of three riflemen respectively registered a clear held hit with at least one point screened. Fifteen YELLOW assignments produced 108 linked hits. Ninety had a clear eye ray at issue and were within the owned position. Of those 90, 76 had one screened torso point, six had two and eight had three. In RED the split was 26, zero and one of 27 such hits out of 42 total. A fixed-height chest ray alone understates the amount of torso exposed in YELLOW.

**Travel.** Of 19 YELLOW trips, 16 established a new hold. Twelve of 132 crossing samples showed chest exposure. Of six RED trips, five established a new hold and two of 35 crossing samples exposed the chest. The median YELLOW landing error was 0.32 m. In short-wall repeat 3 a 0.348 m miss changed the estimated standing eye and muzzle lane from clear at the selected point to blocked at the actual landing. That soldier stayed blind. The other 15 observed YELLOW landings preserved the estimated lane. Stops without a formal new hold include a fire preemption. There was no observed voluntary reversal.

**Repeated transfers.** Four of five YELLOW second-obstruction cases attempted A → B → C. Three held and saw from C, with 0, 6 and 8 hits after that arrival. In YELLOW repeat 3 the same soldier hit from one-point screening at B and three-point screening at C. The other two cases were interrupted at B by fire or lost the landing or duty check at C. Both RED actors left B under native ATTACK. A bare hold record can persist after departure. The benchmark's heldSight column includes those samples. Use the positional check at shot time for the joint result above. Of 397 RED fresh sight frames in these blind lanes, 209 had zero torso screening.

The one-trip YELLOW control saw from B then lost sight after the shutter appeared. The memory-off case was preempted by fire before establishing B. Both controls recovered sight somewhere in all three blind lanes. One mission each cannot separate the memory effect. The deterministic test does reverse a decision by supplying a recent failed destination then switching that memory off. The controls use mission-local changes to `bcombat_position_limit` and `bcombat_position_memory`.

**Stay and release.** No voluntary transfer on seven working-wall, seven sealed-fence or seven target-loss cases. The working-wall hit totals across the entire window, including fire before a hold, were 158 → 153 YELLOW and 20 → 25 RED. One master YELLOW and one actor per RED build missed the first hold there. Rows with no hold use zero samples and zero fractions. In the first three YELLOW pairs the sealed fence drew 5, 6 and 5 searches, approximately 3 ms in total with a 1 ms maximum, measured around the search only with a coarse clock. This cannot bound a dense urban solve or a synchronous squad cost.

**Orders.** All 21 order controls per build reported the intended point and ended without STOP. The seven waypoint edits interrupted seven transfers. The unchanged route often released the soldier almost immediately from B. No actor on that route gained a fresh view during a documented hold. A first comparison could still run before the quiet window normally resumed the prior move. The move bought little opportunity to fire. Across the three order lanes, mean net progress fell from 38.6 to 31.7 m in YELLOW and rose from 41.1 to 43.3 m in RED. Personal Move repeat 2 kept the westward destination but ran south, gaining just 2.48 m by 34 s. No transfer was issued there. No sampled subsequent hold had an extended deadline.

## Verification and replay

Arma 3 2.22.154089, CBA 3.20.0.261124, HEMTT 1.22.0. The master PBO was `a15c3f4a3529fc2e690aaab36bda02c85fe736cc53be5bb7d8f197f7a9d9d3fc`. The final PBO matched all three manifests and the full-suite build at `f40d2f942f5fb67c7c1e59c02c913ed612b713c8b9ad44ec66f555f9d6cc03dd`. The mounted directories matched across final runs. Analyzer review confirmed 120/120 comparable metrics with compatible A/A `ab1-4cb924eb6ba4`, no excluded runs. A/A had zero fresh views and zero hits in all three blind lanes on both sides in both modes. It had just one repeat per scenario. The A/A memory-off scenario reused a site. All behavior trials are exploratory.

```sh
hemtt check
hemtt build --no-bin
python3 tools/run_tests.py self-test
python3 tools/run_tests.py --hc -j 6 --save-log tmp/successive/full.log
python3 tools/run_tests.py --no-build -k test_perception -j 1 --save-log tmp/successive/perception.log
python3 tools/run_tests.py --hc -j 6 --save-log tmp/successive/confirm.log
python3 tools/run_tests.py --no-build -k test_fire_bearing -j 1 --save-log tmp/successive/bearing.log
python3 tools/run_tests.py --no-build -k test_attack_cover -j 1 --save-log tmp/successive/attack.log
for i in 1 2
do
    python3 tools/run_tests.py --no-build -k test_successive_cover --repeat 5 --timeout 500 --save-log tmp/successive/repeat$i.log
done
python3 tools/run_tests.py ab --base master --head master -k bench_successive_cover --repeat 1 -j 6
python3 tools/run_tests.py ab --base master --head . -k bench_successive_cover --scenario fence_yellow --repeat 3 -j 6
python3 tools/run_tests.py ab --base master --head . -k bench_successive_cover --scenario fence_yellow,fence_red,fence_once -j 6
python3 tools/run_tests.py ab --base master --head . -k bench_successive_cover --scenario fence_yellow,fence_red,fence_no_memory -j 6
dir=.hemttout/test/ab
python3 tools/analyze_benchmarks.py "$dir/ab1-c0557d8579da" "$dir/ab1-a4ff739f6f8f" "$dir/ab1-6545df1fff81" --noise "$dir/ab1-4cb924eb6ba4"
```

The first two pilots used `-k bench_successive_cover -j 4` and one repeat per build, filtering the second to `--scenario fence_yellow,fence_red`. The deeper build used all four scenarios with `--repeat 2 -j 6`. Original run directories including raw logs remain under the local path above. The mounted directory digests begin with `1e1cdbecd8e6` and `498cb8b228ad` for master and candidate. Fixture digest begins with `cd8b84f513aa`.

HEMTT check and build, harness self-test and 10/10 fresh copies of the new regression passed (`c2902bdf`, `05001220`). The regression uses real approach travel, a scripted suppression change and a separate installed route claim for the review boundary. It exercises a pre-launch veto, surviving expiry review and reservation, a granted replacement spending the review, inherited limits, both combat modes and a later waypoint. Full HC `c48ff6c8` passed 85/86 and failed overall with locality passing and zero script diagnostics. In test_perception the pacified squadmate already had a personal sighting and the group-only expectation failed before a cover choice. Unchanged isolated retest `ac549faf` passed. Cause unresolved.

The unchanged full HC rerun `4841d8e7` passed 84/86, including perception, locality and the new test. In `test_fire_bearing` the first simulated pass failed to record a bearing with movement locked. The subsequent checks used missing values including `_t1`, yielding 111 script diagnostic lines from that fixture and the assertion helpers. In `test_attack_cover` the K2 running precondition failed. The initial 16 m request issued and retried moveTo but did not meet the required speed, distance and plan together. This was before a hold or transfer. Both tests passed in the first full run and in separate unchanged retests `209a5be1` and `7f7a8382`. Neither full run qualifies as a pass. The intermittent causes remain unresolved.

## Coordinator handoff

**Play the local branch against master.** Prioritise whether a useful return to fire pays for exposed standing, a blind landing and slower returns. The three successful A → B → C sequences and the lost opening 35 cm short are the strongest illustrations. Check free AI-led holds and squad members on the move in real terrain. Watch for later order edits and any apparent oscillation. In particular, verify that native ATTACK takes a soldier where the mission expects and that the positions still help when the other side fires back. This trial does not settle the value of a discretionary crossing from a shared MOVE.

The private playtest kit is `tmp/successive/bCombat-successive-cover-dff3e70.zip` in the branch worktree. Load `tmp/successive/playtest/@bCombat` with CBA_A3 instead of any other bCombat build. See `tmp/successive/playtest/PLAYTEST.md`. Open `tmp/successive/playtest/observer.html` offline for the 81 paired cases, including both diagnostic variants. Chromium verified the slider, playback, all scene and repeat selectors and the four bookmarks. The companion `tmp/successive/bCombat-successive-evidence-dff3e70.zip` preserves run files, logs, analyzer and replay scripts. No human playtest, hosted multiplayer, JIP or Zeus validation was performed. A fresh-machine transfer during the new leg itself remains untested. No merge or release.
