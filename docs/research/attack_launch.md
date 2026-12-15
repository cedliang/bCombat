# Cover travel during a native ATTACK

[Research queue](README.md) · 15 December 2026 · v1.26 `9ad144b` and held candidate `23b407c` · Runner `8098148`

## Answer

**Untested on this host.** Keep the atomic order check. The question is whether uninterrupted travel also needs an execution change before [playtest](../decision_roadmap.md#cover-launch).

## Question and scope

### Experimental plan

Freeze this plan before fresh observations. Compare candidate minus release. A sustained **ten percentage point** drop in cover arrivals is large enough to matter here, close to the historical warning and the threshold used by the [authority study](movement_authority.md#travel-without-a-replacement-order). This is a decision aid for this stress case. It is not a margin of safety for losing a mission order.

* **Primary.** For each independent pair of fresh missions, take candidate minus release in the fraction logging `holding` or `arrived` on the first request among lanes with owner requests on both sides. Average pair differences equally. Use the original owner-log fixture, 54 s window, no restrictions on launch, method, retry or endpoint. Also report every scheduled lane (nine per side), request availability, all requests, unmatched lanes, timing and competing outcomes. Retain zero-overlap missions separately. If readiness or admission differs, the matched comparison alone cannot estimate the effect on attempted sites.
* **Calibration and stopping.** First one pair at one worker. Verify the packed stimulus, logs, actual versions, locality, pairing and measurements. Exclude calibration from the primary result. Then eight blocks of eight fresh pairs, requested `-j 16`, four each way. Interleave four same-release blocks of eight. At a paired SD of 0.24 this gives a rough 95% half-width of six points. Keep single missions and blocks identifiable. Report direction by order, variation, leave-one-block-out and whole-pair and block resampling. A/A describes these missions only. Never count nine lanes as nine independent servers.
* **Rivals.** Actor mix predicts different roles, approaches, speeds, plans or pressure before submission and attenuation with controlled geometry. Scheduling or observation predicts dependence on worker count or added instrumentation. Execution predicts different effective orders, early plan retention or physical progress before any retry. Sampling predicts similar early travel followed by changed controller clocks, first observation, classification or reissue. Hops predict changed eligibility, fallback, opening or snap handoff. Separate late departures and release. A log time is not a command time.
* **Controls.** Reverse launch labels and use fresh A/A. Compare light and buffered observations at both four and sixteen requested workers with the same window and log capacity. Target 16 pairs plus eight A/A per diagnostic cell, reusing the primary high-worker light arm. Check actual concurrency and unrelated workload. Repeat the recovered heavier observer separately. Check stationary actors and a moving native leg using pre-request displacement, closure, stable point, role and controlled turn, with hops disabled separately. Retain sparse and failed setups. Compare damage-enabled ordinary play separately, including deaths and cutoffs.
* **Decision.** Escalate a repeatable material loss in both orders, or a repeatable earlier physical failure, to isolated experimental variants. Specify the predicted intermediate change and what would refute it before testing. Require late Move, Stop, cancellation and free travel controls, with final validation uninterrupted through first issue. Preserve hard permissions, selection, follower veto and recovery. If the primary loss does not repeat, finish the independent controls and stop without searching for a favourable subgroup. If resolution remains poor, name the smallest further discriminating check. No waypoint edits, hidden orders, attack-objective success or production changes in this study.

### Secondary checks before the main series

The historical audit suggests two splits. Keep the assigned long offsets (lanes 0–5 and 7, at least 16 m), long request-only lanes (0, 1, 2, 7) and the two 4 m lanes separate. Compare original worker indices 1–6 with 7–8 **and** check actual server start times. In the original light batches those last two pairs started later, accounting for 12 of the 18 extra misses. Neither partition supersedes the primary endpoint. Check physical displacement and closure at one second and whether the controller saw the point before its two-second grace expired. Method, snap, first retry time and drag before a retry are downstream observations.

## Prior evidence

The [original warning](../workpad/cover_launch.md#uninterrupted-attack-travel) was 77/137 versus 59/137 with matching by mission and lane. The [separate authority panel](movement_authority.md#travel-without-a-replacement-order) had little overlap. [Movement semantics](movement_semantics.md#signal-table) and [controller observations](benchmark_reliability.md#controller-observations) explain why a plan match, a controller arrival and continued protection need separate measurements.

### Audit of the transferred runs

The old checkout points at a different host. I read its report, measurements, replay and source, then ran the readers on separate copies. All 418 owner records regenerated byte for byte, as did the controlled, live, per-mission, previous-tracer and plan-event CSVs. The 18-row pilot gained four derived columns with the surviving parser. Every shared field agreed. The owner-log file contains admitted requests only.

The [analyzer](../../tools/benchmark_analysis.md) read 21 legacy bundles across both checkouts. Twenty passed its table and health checks. `dbee416b` has a plan and a packed mission but no rows. `6035b572` failed a formation assertion in `bench_cover_hold` on base worker 3, so exclude the whole run. The historical live tracer comparison that includes it is descriptive history only. The eligible reversed run `753debc7` showed fewer west arrivals per soldier (0.697 to 0.479), also fewer requests (−0.198 per soldier). Lost share rose 0.079 with 16 and 15 measured trials. A/A `aa3dfb27` moved −0.169 on that share. None measures arrival conditional on an uninterrupted request.

The legacy reports lack manifests. For all 134 investigation RPTs the printed mod hash agreed with the corresponding surviving cache, taking SHA-1 of the lowercase hex PBO footer digest after verifying the footer. The main PBO bytes match the fresh builds. All six active mission payloads match the reconstructed files for their treatment, including matching injected selections within each treatment. These checks corroborate the arm labels. They cannot reconstruct every mount or prove provenance retrospectively.

| Historical treatment, release then candidate | Pairs | Requests / attempts | Matched arrivals | A/A matched arrivals |
| --- | ---: | --- | --- | --- |
| Fixed, mostly stationary | 12 | 104, 108 / 108 each | 102 vs 101 / 104 | 53 vs 52 / 53 |
| Distant plan with wrappers | 12 | 104, 106 / 108 each | 63 vs 59 / 102 | 29 vs 31 / 53 |
| Distant plan, owner logs | 16 | 139, 142 / 144 each | 77 vs 59 / 137 | 35 vs 34 / 65 |

The fixed runs `8ff684a5`, `37751483` and `ae1d14e0` differed in waiting limits and second scenarios. Those second scenarios and `b555ab59` are pilots. The wrappers in `1e0d73dd`, `40a3684b` and `798fa90f` had a shorter possible window and smaller owner log than the light treatment. In the independent damage-enabled `9a7dd8f5`, 33/52 and 35/53 requests under ATTACK arrived. Five and three ended in death, seven and five at cutoff. All are different samples.

In `6448e082` and `fe385e1a`, the analyzer gives 78/144 vs 60/144 arrivals across **all sites**. On common requests, 42 vs 30 of 69 and 35 vs 29 of 68 arrived, with all 274 starting. The pair-weighted difference was −13.2 points, with 9 lower, 5 tied and 2 higher. There were 22 vs 37 drags and 38 vs 41 timeouts. A/A `daacb81c` gave −3.2 points (four lower and four higher). The original conservative cut at mission time <22 s gives 75 vs 57 of 133. Relaxation occurs 22 s **after fixture start**, so this is a subset of the strict window. The plain log cannot prove ongoing physical movement before issue. A 34 ms median on each side times the movement log.

**Exploratory leads.** Long offsets accounted for 17 of the 18 extra misses (55 vs 38 of 105) and gave 47 vs 37 of 78 with wrappers. The short instrumented comparison went the other way (16 vs 22 of 24). In the 42 matched instrumented long request-only pairs, 18 actors on each side had a sample at least a metre from their issue position within one second of native issue, but 12 vs 3 closed a metre. All logged their first move one frame after request. Both sides had the correct point at issue. Matching on leadership and broad plan hemisphere left 17 pairs with 8 vs 9 arrivals. This cannot recover entry momentum or establish a compositional explanation. Among 102 light pairs starting with `moveTo` on both sides, 51 vs 38 arrived. A snap occurred in 21 vs 14, with 21 vs 12 arrivals. These are consequences of approach as well as possible causes of arrival.

### Where the paths differ

Source comparison of [release](https://github.com/cedliang/bCombat/blob/9ad144b/addons/main/lib/task.sqf#L1510-L1905) and [candidate](https://github.com/cedliang/bCombat/blob/23b407c/addons/main/lib/task.sqf#L1510-L1952). Only task, owner and hop source changed in the addon. Both capture the original order for these triggers after preemption. Admission logs a request and may set a travel stance before spawning the task. [Non-strict validation](../../addons/main/lib/movement.sqf#L316) allows a changed ATTACK point. The [owner](../../addons/main/lib/owner.sqf#L288) also permits ATTACK over this cover move.

| Stage | Release | Candidate |
| --- | --- | --- |
| Before the scheduled hop probe | Recheck order, claim movement and save the return relationship. Disable enabled TARGET and AUTOTARGET, clear watch. | Validate at task start. Leave the claim and overrides until final permission. |
| Ordinary native issue | Set deadline, then scheduled travel. | Final validation, claim, overrides, travel and uncapped forced speed in one unscheduled block. Set deadline afterwards. |
| Native travel on both | Capture old point, record method, watch the new point, issue `moveTo`, then record the issued movement. | Same. [Saving AI state](../../addons/main/lib/unit.sqf#L6) only records the speed to restore. |
| Ordinary movement log | Log, then set 20 if still uncapped. | 20 already set if uncapped. |
| Hops | [Start](../../addons/main/lib/hop.sqf#L644) checks eligibility after the task has claimed. | [Start](https://github.com/cedliang/bCombat/blob/23b407c/addons/main/lib/hop.sqf#L645-L760) invokes the guard before taking the first stride. A refused plan can fall back through a fresh check. |

Both hand a continuing hop to native travel [before restoring MOVE and PATH](../../addons/main/lib/hop.sqf#L982). Timing of the native leg can precede the caller's post-hop log. A native first method does not preclude a later snap hop. Both start the leg clock after the movement log, extend the outdoor deadline once from ten to eighteen seconds, then initialise physical progress and wait 0.1 s before polling. The [classifier](../../addons/main/lib/task.sqf#L1421) starts with no observed match. It does not inherit an exact issue point. A change of at least 0.4 m in position refreshes the stationary clock even while moving away. Radial progress is separate. After two seconds a mismatched active plan can prompt reissue. Drag also requires an earlier match, no recent closure and sustained displacement evidence. Up to eight reassertions can occur, at least 1.5 s apart. Only the first logs `given again`. A failed incoming-fire request can later lead to a new decision. It cannot turn the first outcome into a success.

## Reproduction

Origin matched the release tag (peeled), both branch tips and `master` at the start. The addon tree at `8098148` is identical to v1.26. The [replay](probes/attack_launch/README.md) stages the VR mission from `23b407c` plus an explicit overlay in a new private checkout. Use the [manifested runner and analyzer](../../tools/benchmark_analysis.md) at `8098148`. Its checkout is deliberately dirty with the mission differences. Both gameplay builds come from pinned Git exports, never the working tree. The [Linux installation fingerprint](engine_builds/2.22.154089.md#installation-fingerprint) matched (Stable dedicated Arma 3 2.22.154089 Linux x64, BuildID 25600558, CBA 3.20.0.261124, HEMTT 1.22.0). Python 3.14.10, Ryzen 9 8945HX with 16 cores, affinity 0–31, about 31 GiB RAM, no lower cgroup quota observed. The original host reported twelve logical CPUs. Preserve original run IDs, logs, analyzer exclusions, observed process counts and sampled host conditions.

### Calibration and diagnostic limits

The first five serial pairs are separate from every estimate. Both owners in a comparison run in separate fresh server processes. The light replay had eight and nine requests and 2 vs 6 arrivals in eight common sites. The buffer had 4 vs 5 in nine. A steady moving pilot had 8 vs 7 requests and **1 vs 0 in seven common sites**. The trace had 5 vs 5 in nine. Calibration verifies the stimulus and the measurements. It cannot predict rates. After the low steady pilot, add a single angular control with the same history and 30° instead of 90°. Expect earlier closure on both arms. No gain would contradict the simple advantage of forward momentum.

Freeze the diagnostic series separately from the primary. Use 8+8 reversed pairs and 8 A/A per buffer, low-concurrency light, native-only, trace, moving and shallow panel. Use 4+4 and 4 A/A for the stationary control. Repeat the historical full observer in batches of six per direction and six A/A with twelve requested workers. Compare the ordinary damage-enabled scenario in the historical observer with 6+6 and 6 A/A, and without wrappers with 4+4 and 4 A/A. Keep unmodified detour, the late-order comparison and candidate cancellation tests as independent controls. Each diagnostic has much less resolution than the primary. Count failures and sparse eligibility separately. Do not pool panels or increase a panel because a trend looks interesting.

**One host sensitivity check, added after half the primary series.** The first six blocks admitted up to 12–16 simultaneous containers on a 32-thread host. The original comparison had 16 on twelve logical CPUs. Limit the invoking process and each server launcher to twelve logical CPUs on six physical cores, changing no mission bytes. Run one serial calibration and three more blocks of eight at 16 requested workers (both orders and A/A). A workload explanation predicts more delayed logs and a renewed candidate deficit across both orders, especially on late starts. A slower launch on both sides alone cannot explain the contrast. Failure to recreate the load limits the test.

## Results

Pending calibration.

## Implications

The [late-order controls](movement_authority.md#first-issue-and-interruption) and the waypoint counterexample stand independently of this question.

## Resume

Historical logs reconciled. Calibration and the first two directional blocks plus their A/A ran. Continue the prespecified series. No addon change or permanent harness wiring.
