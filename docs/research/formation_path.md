# Which destination does the subordinate approach?

[Research queue](README.md) · 15 December 2026 · [Replay, reader and overhead plot](probes/formation_path/README.md)

## Answer

**Prioritise the handover from formation travel to an individual order.** Confidence is moderate for this scene. Changing only the stationary leader's bearing shifted the formation slot, the first path endpoint and the physical stop. The wall stayed fixed and the greatest difference between cover goals was 0.066 m. Moving the leader east eliminated the long stops, yet only one of six subordinates finished protected at the goal.

**Literal reuse of an earlier route looks unlikely.** Three pauses shared an endpoint with a setup path but approached it differently. Two other soldiers continued past that same setup endpoint. It also appeared inside longer paths. Obstacle-dependent routing remains plausible, with formation state influencing which segment Arma returns. The callbacks carry no order identifier.

## What the perturbation changed

I rechecked the four [animation study](animation_queue.md) pauses. The first endpoint was [−4.5, −2.5] and stops were 0.373–0.580 m away. All nine prior local westbound subordinate trials included a pre-contact endpoint 9.82344 m from the 14 m reference, even the three without pauses. That distance cannot identify a point. The coordinator's separate twelve-lane archive was unavailable here.

Each [VR suddenGroupOn](probes/cover_freeze/confirmation/README.md) mission had three solos, three leaders with a restricted partner and three subordinates. Only the last three varied. Coordinates are metres east and north of the lane start. The source was at [0, 15] and the wall near [−6.03, 0.27]. See `paths.svg` for the matched approaches.

| Leader at setup | Slot at contact | Last setup endpoint | First endpoint after native order |
| --- | --- | --- | --- |
| Original [0, −8] | [−5, −2.99] | Five [−4.5, −2.5], one at slot | Three [−4.5, −2.5], three [−7.5, −3.5] |
| West [−3, −7.42] | [−8, −2.41] | Six within 0.01 m of slot | Six [−7.5, −3.5] |
| East [+3, −7.42] | [−2, −2.41] | Two at slot, four without a callback | Six at goal |

When the setup speed hold ended, each leader was within 0.008 m of the intended point. Later shifts stayed below 0.16 m. Subjects were placed facing 270°. During the speed hold subordinates turned to roughly 335° through north to 11° and shifted up to 0.16 m. These differences could affect routing too. All 18 chose X near −7.391 and Y from +0.004 to +0.069 m, including two larger offsets in the east runs.

At contact [formationPosition](https://wiki.arma3.io/commands/formationPosition.html) matched [expectedDestination](https://wiki.arma3.io/commands/expectedDestination.html) within 0.01 m, about [−5, +5] from the leader in WEDGE. Five original and six west subjects showed `FORMATION PLANNED`. The others showed `DoNotPlanFormation`.

On return from `doMove` all 18 read `WAIT / DoNotPlan`. The partner retained group leadership. [formationLeader](https://wiki.arma3.io/commands/formationLeader.html) and `formLeader` now identified the subject itself. In 3,877 first-leg MOVE frames outside hops, the slot tracked the subject's feet while the destination read `LEADER PLANNED` at the goal. **Save the slot before dispatch.** At the first callback after issue, all 18 showed `BUSY` and reported the requested destination. The first positive `knowsAbout` samples came later.

## Where they stopped

The original `moveStand` checks two quiet, exposed upright seconds in the first eight seconds of the move. The physical measure checks two seconds at ≤0.5 m/s within 0.4 m after motion begins, until hop or release. Sustained protection requires one screened second within 2.2 m of the goal beginning by ten seconds from contact.

| Matched subjects | Valid / attempted | Upright | Physical | Arrived or holding | Sustained | Screened there at end |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Original subordinate | 6/6 | 3 | 3 | 5 | 4 | 3 |
| West subordinate | 6/6 | 0 | 4 | 2 | 2 | 5 |
| East subordinate | 6/6 | 0 | 0 | 6 | 4 | 1 |
| Unchanged leaders | 18/18 | 0 | 0 | 18 | 17 | 17 |
| Unchanged solos | 18/18 | 0 | 0 | 18 | 18 | 18 |

- **Original.** The three-point callbacks came 33–34 ms after the travel call returned. Stops lasted 4.00–6.81 s, within 0.37–0.68 m of the endpoint and 4.08–4.46 m from cover. Each resumed 0.33–0.40 s after a six-point callback to the goal. Two began holding and one timed out. The three longer first paths led to final scripted hops.
- **West.** All first endpoints were about 1.20 m from the slot. Four soldiers stopped within 0.56–0.63 m of the endpoint, 3.95–4.02 m from goal. **No original sample during those four stops showed exposure.** Three stayed stopped until timeout (4.74–5.23 s observed). One resumed after 4.00 s following a three-point path to goal, then timed out. Three of the four finished screened at goal after release. The two shorter waits led into final hops.
- **East.** Four routes passed north of the wall and two went south. One soldier used a final hop. All 36 solo and leader controls had seven-point first paths to their goals and no setup callbacks.

## Timing and geometry

**Original rotation 2, arm 8.** At −3.133 s the leader-change event already showed the new group leader while the subject still led its formation. By the time `selectLeader` returned, the partner led both. With forced speed zero, a path at −2.835 ended at [1.5, −7.5]. At −1.001 the next path ran via [1.5, −5.5] to [−4.5, −2.5]. The contact frame removed the hold and screens at zero knowledge.

| Seconds from contact | Observation |
| --- | --- |
| 0.133 | Cover selected and requested. Still planning for the formation slot. |
| 0.199 | Frame 256 bracketed `doMove`. Frame 257 delivered MOVE at the same mission time with the new destination. |
| 0.233 | Path [−0.5, 0.5] → [−3.5, −2.5] → [−4.5, −2.5]. |
| 0.897–2.691 | Movement, then rest at [−3.86, −2.72]. First positive knowledge at 1.296. `WAIT` already appeared at 3.88 m/s. |
| 9.173–10.206 | New path to goal, motion at 9.504, then timeout and release. First screened proximity at 11.209. |

The soldier came within 0.04 m of the new interior vertex and stayed at least 5.70 m from the old detour. Across all 18 subordinates every interior vertex on the first post-order path had a sampled foot position within 0.70 m. This spatial check ignores visit order.

**Rotation 4, arm 8.** The three goals differed by less than 0.004 m. All three paths included [−4.5, −2.5]. Only the original path ended there.

| Leader | Request → issue | First path → motion | Stop and recovery | Owner |
| --- | --- | --- | --- | --- |
| Original | 0.165 → 0.198 | 0.231 → 1.263 | [−4.13, −2.46] at 3.463. Path at 7.668, resumed 8.069 | Holding 10.067 |
| West | 0.433 → 0.466 | 0.733 → 1.198 | [−7.14, −4.00] at 5.367. No further callback before release | Timeout 10.594 |
| East | 0.401 → 0.434 | 0.735 → 1.298 | No long stop | Holding 7.364 |

**Timing control.** In the west example a callback to [−4.5, 0.5] came between request and issue within frame 233. In a separate original-position rotation 4 mission I delayed the first subordinate travel call by 0.75 s after admission. All three reported two-point paths ending at [−4.5, 0.5] at 0.367–0.434 s with `FORMATION PLANNED` and no MOVE. After issue at 0.934–1.034 s, the paths for arms 6, 7 and 8 ended at [−7.5, −3.5], the goal and [−4.5, −2.5] respectively. The last soldier paused for 3.23 s. All three reached sustained protection.

Fresh formation-related path activity can intervene at contact. The short path still appeared after a different formation callback had completed. Delaying the call consumed deadline time and allowed movement before issue. These data cannot justify a gameplay delay.

## Limits and next decision

**Next experiment for coordinator review.** In one matched rotation keep the slot, wall and dispatch timing. Compare the west order with a mirrored east order into open ground. Require the west control to reproduce first. A westward path and step after confirmed east dispatch would strengthen the case for competing plans. Immediate eastward travel would keep route segmentation and accessibility central.

All six matched missions passed on westbound rotations 2 and 4. The one timing control also passed. All 63 subjects counted, with no exclusions. Lanes share a clock and sites repeat. The original placement gave three pauses here and four in the earlier instrumented pair. The extra observer could affect scheduling. Timing and headings varied. Maximum sample and frame gaps were 166 and 35 ms. One east call spanned a frame without an intervening callback. Events during creation before attachment remain unobserved.

## Reproduction and handoff

[Instructions and output schema](probes/formation_path/README.md). [Arma 3 Stable 2.22.154089 Linux x64](engine_builds/README.md), dedicated VR, local AI, one worker, CBA 3.20.0.261124, bCombat reporting 1.25. Full detail, normal Confirm Visible Contacts and direct hops. Original 14 s observation with 11 s stimulus.

| Input | Revision |
| --- | --- |
| Research base and archived fixture | `534dd9350a094210e008f0d98b8a8fd91cb16609` |
| Probe, reader and plot | `a9a79137a67ddb215c2482d602c7e132e59a9ade` |
| Historical harness and bootstrap | `5354485a49bb023f5f463afc5d61984abb235bfb` |
| Gameplay | `7ac415236db82c692bab7a3043800c60abc4d7a3` |

Local `tmp/formation_path_investigation/` holds the RPTs and JSONL in `base/`, `west/`, `east/`, `late/`, plus `lanes.csv`, `paths.svg`, PNG preview, validation logs, checksums and pinned clone. HEMTT check and build passed with bundled wiki fallback, as did the self-test, 56 historical reader tests, engine verification, original fixture checks and reconstructed overlay digests. No harness-reported script diagnostics. The known Linux content warning, stock animation and offline startup messages remain in the logs. No full HC suite, benchmark, client playtest or other build comparison.
