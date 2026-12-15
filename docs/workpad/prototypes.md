# What is worth adapting?

[Coordinator desk](README.md) · 16 December 2026 · Assessed at `e98f9f6` against v1.26 `9ad144b` · [Current priorities](../decision_roadmap.md)

**No outstanding branch to merge.** The useful experiments live mostly in research missions. A frequent failure in these studies is success on the quantity the change directly controls, followed by failure one step later. A soldier can start promptly and lose the next order, reach the chosen spot and see nothing, or look stuck while already protected. Follow the same soldier until the tactical opportunity or mission obligation changes.

## Experiments on master

**Use now as instruments.** Keep the [two-member launch cases](cover_launch.md#the-next-detour), [raw event observer](../plans/contact_responses.md#first-experiment) and [cover observations](reachable_cover.md#participating-from-cover). The [animation and path work](engine_visibility.md) distinguishes a pending animation from a pause and an exposed stop from shelter away from the goal. In the mirrored test the same follower could move directly away from its old slot. No general formation workaround follows. Preserve original harness pins. Use separate fixtures for current gameplay.

**First small change to evaluate.** At a halt, a soldier can already be protected before [Halt Cover](../../addons/main/lib/halt.sqf) asks for a destination. [P4a](../decision_roadmap.md#p4a) has a clear reversal between sheltered and exposed soldiers, even on hold fire. The current [Stay probe](../../addons/main/lib/utility.sqf#L280) also depends on close cover. Calling it unchanged could miss the 6.35 m case again. Compare staying with reachable destinations using perceived protection here. Keep the definition of travel completion separate. If Halt stops displacing a useful stationary action, remeasure the remaining conflict before extending the comparison.

**First selector prototype.** Rebase [J](../research/probes/reachable_cover/reduce.sqf) in isolation. The [study](../research/reachable_cover.md#cost-of-the-bounded-alternatives) measured about 2.5 ms extra per four fresh town decisions against 9 ms for K with a full planner check. Both were effective in constructed geometry. In 762 fresh street searches J and K agreed and no addition won. An ordinary-route comparison with the current selector can therefore close the experiment quickly if it rarely changes a first decision. If it does change choices, run both through travel and return with the [participation measures](reachable_cover.md#participating-from-cover). Distinguish gains at existing detours from exposure to additional hand-backs. Every new detour also exercises the unresolved return decision.

Keep A as the original control. The [four-way comparison](../research/reachable_cover.md#the-missing-fourth-arm) rules against the isolated discount B. C added offers and D combined both changes at high cost. G often proposed obstructed trips on streets. Keep G and K for checking false promotions and needless rejections. Preserve the later execution check and native fallback. Avoid bundling more points, new posture actions and wider arrival tolerances in one build.

**Conditional alternatives.** If paired landings show that the usable view disappears only during a protected hold, test [in-place adjustment](reachable_cover.md#could-a-small-adjustment-restore-participation) before expanding movement. If inactive but protected travel dominates instead, compare the [earlier hold](../research/cover_path_handover.md#priority-for-coordinator-review) with continuing and releasing. Require perceived protection, intact permission and a better actual response. The two cases have different owners.

**Leave recovery alone.** The [longer snap](../research/cover_freeze.md#does-the-extra-check-fight-a-replacement-order) could rescue selected long stalls, yet seven of eight contested replacements after planning still started towards the stale point in one arm. Reopen only for repeated long, exposed, still-owned stalls on current gameplay. Separately, [additional close checks](../research/cover_path_handover.md#was-another-plan-possible) passed for two already screened soldiers and failed for both exposed ones. Keep the four attempts. The [ATTACK review](cover_launch.md#uninterrupted-attack-travel) supplies further controls if a current departure recurs.

## Branch disposition

After refreshing origin, `git branch -a --no-merged e98f9f6` returned only the following remote tips. Compare actual trees as well as ancestry. These are historical references. Leave them intact.

| Branch and tip | What survives |
| --- | --- |
| `cover_stall_recovery` · `0f28b76` | Reuse the synthetic scene only if relevant. [Live play and group comparisons](../checkpoint_roadmap_2026_12.md#L1467) overturned the short test. Ordinary startup triggered aborts and 15/27 aborted moves never reached cover again. Drop the timer and quiet retry. |
| `proto_careless_cover` · `1e08fba` | Retire the `761c218` travel override. Even a brief variant could [leave the wrong behaviour on transfer](../research/cover_freeze.md#an-unsafe-window-during-multiplayer-handoff). The original first-contact pause also responded to [perception changes](../research/cover_freeze.md#confirmation-on-the-playtested-build) already released. |
| `roadmap_a2` · `39a7b2b` | [Reassessed previously](../checkpoint_roadmap_2026_12.md#L46). Formation cost landed in `12766bc`. Preserve route scoring, the posture window and casualty alertness. Leave the old trigger bundle retired. |
| `new_horizons_phase2` · `55b86d2` | Superseded by `b98160a` and the current [player order check](../../addons/main/lib/movement.sqf). Reactive cover permissions cannot fix the missing [player-led Halt sweep](settings_1_26.md#findings-for-players-and-mission-makers). |
| `playtest/d1-a12` · `b2be0a4` and `playtest/a12-f1-f2` · `ae1676e` | Addon trees identical to integrated `471f2d0` and `d59696a` respectively. No gameplay delta to recover. |

`proto_c3_direct_hop` at `7a7d49f` is already in history via `f201e27`. Keep the [later playtested work](../plans/direct_hop_smoothness.md) in `9d7c8d4`. Likewise the three launch tips `23b407c`, `7bde7bf` and `c899096` are all ancestors of `b9decc8`. Only the last includes the cooldown correction.
