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

## Reproduction

Use clean isolated inputs. Keep transferred originals unchanged. Freeze the VR mission at `23b407c` plus the recovered overlay and use the [manifested runner and analyzer](../../tools/benchmark_analysis.md) from `8098148`. Check every A/B before interpretation. Exclude failed runs in full and preserve the reason. Use the [Linux installation fingerprint](engine_builds/2.22.154089.md#installation-fingerprint).

## Results

Pending calibration.

## Implications

The [late-order controls](movement_authority.md#first-issue-and-interruption) and the waypoint counterexample stand independently of this question.

## Resume

Recovered the scratch material. The historical owner CSV regenerated byte for byte. Next verify the mission bytes and calibrate on fresh servers.
