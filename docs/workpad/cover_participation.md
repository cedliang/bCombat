# Participation from cover

[Coordinator desk](README.md) · [Product criterion](reachable_cover.md#participating-from-cover) · 16 December 2026

**[The Codex study](../research/cover_participation.md) at `30a7379` landed in `aedd4fc` with maintainer approval.** It includes a [reader](../research/probes/cover_participation/second_read.py) for [Gemini’s evidence](https://github.com/cedliang/bCombat/blob/2ac6e9b33b4cdcf71bd7aa8f84ea2d97dfe6eec6/docs/research/cover_participation.md) at `2ac6e9b`. Keep the latter pinned separately. Both branches add files at identical paths from `cfe2799`, and their definitions of a screen and a response differ. Both used the unreleased `e98f9f6` gameplay build. No production change or release decision.

## Sequencing

**Follow-up on v1.27.1.** The [position study](../research/position_value.md) and [larger fights](../research/cover_departures.md) now supply the baseline. See the [decision and implementation plan](../plans/using_cover.md). The earlier controls below retain their original pin.

The [joint review](cover_policy.md#separating-shelter-from-the-later-turn) found a large gain in ordinary route obedience with little evidence about activity during the hold. Measure participation in a subset of the live movement comparison. A soldier who stays voluntarily at a productive spot and one who cannot launch a needed move can look identical in the movement totals.

With [CEH selected](cover_policy.md), use one estimate of what the soldier can do here. First distinguish the [decision to leave](leaving_cover.md) from the decision to take another detour at a free halt. Measure usefulness with today's postures. Then check whether high kneel and its exit change the preferred action. Reassess J and additional points on the same object with those measures in place.

## Before moving

On the CEH baseline, test [ordinary Halt against continuing here](../decision_roadmap.md#p4a). Eight quiet missions per setting showed 59.16 s of corroborated observation with three torso points screened when Halt was disabled against 5.65 s enabled. The detour also hid both shoulders for 52.14 s. From exposure it gained about 58 s of screening. Disabling Halt left reactive moves available.

In nine opposed searches with a same-time request, the active soldier had recent screened responses but the nominal engagement check found no usable posture. The wall was about 5.85 m away, outside the normal close-cover test. Give the current position credit for directional protection and recent personal evidence of use. Keep impact links and true opponent locations in the observer. Preserve the exposed, AUTO, restricted and changed-order controls. A decision to continue issues no movement command.

## When to end the pose

**Reassess at a task boundary.** The task ending says little about whether the pose is still useful. Keep ordinary peeking and continuing in the comparison. Test a conditional return at the first eligible task end against retaining the pose while it remains useful and reconsidering it at existing hold transitions. Check the same owner, hold, actual pose and permissions before any restoration. Yield to new orders and locks immediately. Measure lost opportunities, adjusted gait and time to obey. Include unseen movement, a 6 cm higher barrier and live interruption. No independent controller or timer.

The [timing study](https://github.com/cedliang/bCombat/blob/30a7379d4ff278c698b3f8db103ee4eb07029226/docs/research/cover_participation.md#how-long-did-it-take-to-use-the-opening) compared 32 assignments per main arm in 16 full missions at one barrier. My recount measures first issue of an event subsequently linked to impact, from the actual offer until the common check near 22 s.

| Main arm | Actors responding by 8 s after offer | By the check | Linked events | Torso points screened at issue |
| --- | ---: | ---: | ---: | --- |
| Ordinary rise | 25 | 25 | 139 | Two for all 139 |
| High kneel, normal or extended task | 0 each | 0 each | 0 | — |
| High kneel retained past task end | 0 | 14 | 49 | Three for all 49 |

- The retained responders first acted 9.19–9.96 s after the offer. Nominated approaches produced 10/16 responders and 45 events. Ordinary searches produced 4/16 and four events, each issued just 0.17–0.43 s before the check. At a common 9.8 s of follow-up, available to every actor, the counts were 7/16 and 4/16. Report both clocks. These retrospective cutoffs establish no engine minimum.
- All eight opposed actors busy at the check subsequently had a poll with no named task while stationary in the high pose at a claimed STOP before release. Five produced 22 further linked events after their first such poll with corroborated sight and three points screened. All eight still ended adjusted. The polls cannot prove full permission to reverse, or which responses an earlier return would cost. The common removal at 32 s gave them another gap before release. A real interruption may give none.
- Three points screened does not establish safety. Keep partial coverage, incoming activity, unconfirmed intervals and effective responses together. Human checks still include body exposure with damage enabled, pace, visible transitions and movement on replacement orders.

## What to carry forward from Gemini

- Record the blocker and separate people from durable shelter. The historical first ray was blocked for 487/512 rear actors, just 21 continuously for a second. Blocker identity was never logged. Skipping the first five seconds preserved the direction of J's exposed stationary result.
- Keep the damaged `Land_Stone_8mD_F` wall as an additional test of discarded alternatives. In `results/p2/funnels.json` the lower point could overtake the retained point on engagement in three of eleven recorded evaluations across twelve missions. The rejected point's actual landing and use remain unknown. On other walls the Codex restored alternatives helped on a slope and lost protection on a level barrier.
- In six detailed current A/J missions the mean torso gain was 2.01 s and simultaneous view gained only 0.035 s. Keep J experimental. The timed 1.07 m step in `deep_hold_hopStep` produced 115 clear events with a claim but zero with any of Gemini’s three points screened. Five shorter attempts in the separate real-approach study travelled about four metres. Reject fixed-time braking for precision.

## Evidence on this host

In the main checkout open `tmp/cover_participation_research/TWO_STUDIES.md`, then `handoff/INDEX.md` and `handoff/results/decisions.html`. The ZIP and checksum sit one level above the evidence root. Both Git bundles and all 68 source files matched the pins. The package manifest covered 3,612 files plus the manifest itself. The inner v1.26 archive is an intentional subset. See the [replay instructions](https://github.com/cedliang/bCombat/blob/30a7379d4ff278c698b3f8db103ee4eb07029226/docs/research/probes/cover_participation/README.md).

Offline replays matched the four Codex result trees (740 current missions plus 32 historical), the separate recount of 64 Gemini logs, the ten outputs of Gemini’s three current readers and the earlier A/G benchmark report. Keep the two changed calibration inputs and two changed light overlay runs out of the primary contrast. Local HEMTT build and check, harness self-test, 55 analyzer tests and both reader suites (24 Codex and five Gemini tests) passed. No fresh server runs. The archived final HC results were 70/70, 69/70 and 70/70, locality passing each time. The search-lifetime failure remains unexplained after eight focused passes.

The separate `tmp/cover_participation_review/` directory holds the coordinator's `recount.py`, `opportunities.csv` and `exits.csv`. For a portable check join `handoff/results/subjects.csv` to the `compare` rows of `windows.csv` and matched `shots.csv` by run and actor. Use full `timeWall` and `timeDuel` only, excluding the extra repeat control. Inspect `lateReturn`, subsequent polls and the next owner event in the RPTs for the busy cases.
