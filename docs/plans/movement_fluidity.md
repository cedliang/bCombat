# Moving through a leader’s pause

[Movement fluidity](../decision_roadmap.md#movement-fluidity) · Playable experiment · 22 December 2026 · `codex/movement_fluidity` from `0aa4540`

## Before implementation

The maintainer misses seeing several members advancing together. In [earlier trials](perceived_evidence/timing.md#what-happened-in-town), reissuing follow regardless of leader speed helped open travel but hurt some urban stragglers. On this base, [maintenance](../../addons/main/lib/maintenance.sqf) can refresh a follower already moving when its leader exceeds 1 m/s, but always excludes paused leaders and assignments. The separate unstuck helper declines active MOVE. Existing [formation tests](../../tools/test_harness/bcombat_test.VR/tests/test_formation_refresh.sqf) protect an edited waypoint, personal orders, locks and claims.

## Plan

Compare continuing an existing stride with renewing the same formation relationship. Try requiring a measured break, then opening a longer opportunity on a useful forward leg through a pause or missed start. Test one short FORMATION PLANNED destination toward that leg in isolation. Verify body progress and the next order before crediting it. Reproduce the old helper only on disposable test AI. Never hand a route point back as a private order.

| Situation | Expectation |
| --- | --- |
| Live forward formation plan and leader pausing | More concurrent travel and fewer missed starts |
| Active shooter, usable view, high suppression, ATTACK | Leave the engagement alone |
| Assignment without a view, previous fight over | Reconsider progress without clearing the assignment |
| Wrong duty, route edit, owner, player, locality or mission lock | No command based on that plan |

Use the existing unscheduled background admission and recheck at dispatch. No movement claim, persistent order, animation, saved AI override, new tick or change to cover decisions. If a local progress sample helps, expire it on a stale observation and discard on locality loss. Test these boundaries live, including the edited route. Run HEMTT, offline tests, dedicated server with HC and a paired benchmark with same-build control. Trace progress through open ground, obstacles, contact, reassignment and a turn. A frequent command with no useful motion, lost orders or newly idle shooters calls for a different choice. Leave human judgement of pace and spacing open.
