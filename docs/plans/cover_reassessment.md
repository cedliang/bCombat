# Reconsidering an expiring cover hold

[Leaving cover](../decision_roadmap.md#leaving-cover) · Experiment · 20 December 2026 · `codex/cover_reassessment` from the [combined playtest](fire_pause_ownership.md#combined-playtest), `b1d5b96ff0027f1299602767c6d6741939cd93e1`

## Question

A rifleman crouches behind a wall on the way to a MOVE. He has recovered some composure but would have to leave the screen now because time ran out. Is the remaining protection or opportunity to fight worth more than the progress he can make by resuming? Try one bounded change inside the existing hold. Keep leaders and ordinary members separate because a leader's STOP can delay many other hand-backs.

The local study at `38b6c5a`, `docs/research/hold_exit_value.md`, recounts the separate routed observations at `5a48c4a`, `docs/research/routed_departures.md`. At least 12 of 14 original expiry cycles still had a reason to wait. All 25 expiry and threat-loss cycles lacked a working view at release, as did all 22 in the follow-up on this parent. These are selected cases. An intervention may simply shift a costly trip later. Existing [task_rejoin](../../addons/main/lib/task.sqf) already waits to the cap in those cases. An earlier passive check would change nothing.

## Choice and limits

- Keep the original hold, minimum, cap, reservation, movement claim and return duty. At first ordinary expiry, allow at most one extra interval ending **ten seconds from the original cap**. Reconsider at existing checks. Do not lend a fresh ten seconds from a late tick. Ignore a first check later than a normal default maintenance interval or deferred by another task. Burn eligibility on refusal, an interrupted grant, an observed duty change or a blocked hand-back. Nobody safe to follow remains a release problem for the existing owner.
- Record a witnessed native formation or aligned editable MOVE at launch. Match group, leader and waypoint identity and geometry at checks, the actual duty on the hold and a feasible ordinary hand-back. Exclude other prior orders, interrupted searches, inherited, adopted or refreshed activities, fixed posts, player control, native ATTACK, movement, features, speed locks, active competing tasks and mission or safety conflicts. Preserve ordinary release, including threat loss, the 80 m ceiling and all cleanup paths. A coincident private order can be indistinguishable under the existing route convention. Do not claim general proof of authorship.
- Compare the next opportunity in the opening comparison's units. Credit resuming for progress and catching up, recovery for outstanding suppression behind effective nearby cover against fresh perceived danger, and participation for a screened personal opening usable by ordinary fire. Resume on ties, missing evidence, lost protection or an independent reason to go. Check one perceived bearing at a time. Do not infer a firing lane from group knowledge, a falling suppression score or a projected stance. Rises remain for ordinary initiative under its own permissions. No extra move, pose, task, lock, free-Halt walk or new information.
- Keep the state inside the [owner](../../addons/main/lib/owner.sqf). Command changes, superseding claims, death and locality loss discard the opportunity with the claim. Existing rejoin issues the hand-back. Distinguish the tactical cutoff, first legal hand-back and physical travel.

| Check | Expected result |
| --- | --- |
| Same wall, suppressed versus recovered with no view | Brief recovery versus resume |
| Screened personal firing lane versus blocked lane at low pressure | Retain the useful opening only while justified |
| Exposed soldier, stale threat, expired or already deferred hand-back, changed order or lock | No extra interval |

## Evaluation planned before coding

1. Exercise admission, scoring reversals, hard negatives, rechecks, absolute cutoff, release, waypoint edits and later orders in VR. Check transfer through the dedicated server and HC. Run HEMTT, harness self-test, focused repetitions and full suite.
2. Use identical harness scenarios for the parent A/A and A/B with followers and leaders separately. Keep release master separate. Observe both controlled opportunities and longer 12 versus 3 encounters, including damage and later movement orders. Distinguish claims, releases, travel, renewed trips, actual three-point protection, lower suppression, personal sight and linked fire. Keep misses, casualties, contributors, progress and dispersion. Follow beyond the ten-second grant. Preserve decisive comparisons using the [archive policy](../benchmarks/README.md).
3. Seek less cumulative exposure or more useful recovery or screened participation beyond same-build variation, with actual subsequent action. A ten-second shift alone, recurring lost orders or a new stranded STOP fails the test. Avoid promoting a role on sparse uncontrolled differences. Retain contrary results and separate automated observations from human checks. No integration or release decision here.

**Next action** — Implement the experiment and controls on this branch. The coordinator owns roadmap and integration decisions.
