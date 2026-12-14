# Protect orders through the first cover movement

[Cover launch](../decision_roadmap.md#cover-launch) · Proposed 15 December 2026 · Base v1.26 `9ad144b` · `codex/cover_launch_integrity`

## Decision

A soldier accepts cover to the east. The mission orders him west or stops him while the route is being checked. Yield before the first step. If the original order still permits cover, launch promptly and preserve the usual return to formation, personal Move or shared route.

This is an execution guard. Keep the choice of cover, formation veto, hop geometry, speed, braking, later legs, recovery and release policy. Leave follower waits and orders hidden by ATTACK to their separate investigations.

## Reproduction on v1.26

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

## Proposed execution and cleanup

1. In [task_set](../../addons/main/lib/task.sqf), capture the order after preemption. Extend slot 4 from incoming fire, hit, reconsider and request to halt, contact and direct calls. Preserve the halt epoch in slot 3. Keep early rejection and the non-strict [order comparison](../../addons/main/lib/movement.sqf). Accept valid formation updates and reject changed personal MOVE points or plan modes.
2. Keep searches and [hop_start](../../addons/main/lib/hop.sqf)'s stale-plan recheck scheduled. Defer the movement claim and travel overrides until issue. Keep the pending task, requested position, reservation, startup stance and any prior owned STOP with its order watcher.
3. Use one cover launch check in the **same unscheduled execution as first issue**. Enclose validation, claim and `cover_travel` (`doMove` or ATTACK's `moveTo`) together. For whole or partial hops, pass an optional callback into the unscheduled part of `hop_start`, after re-probing and eligibility checks, before overrides and the first stride. Revalidate a native fallback after hop refusal. A permission veto ends this request. Leave standalone hops, snap, later handoffs and retries alone.
4. Check the original script handle, local eligible AI, live destination permissions, group, leader, player rules, command and admission snapshot. Keep contact's formation and knowledge checks. A pending claim would let `can_reposition` excuse a foreign STOP and `can_move_to_cover` bypass player orders. Accept only a still-owned prior cover STOP, and yield if that ownership was lost. On success inherit the prior anchor and route, take the [existing claim](../command_ownership.md#21-inside-the-task-registry) and apply only the original travel overrides.
5. On veto, check identity before any cleanup, log the reason, release this reservation and use task self-clear and normal stance cleanup. Bypass the ordinary unsuccessful-arrival path, which can issue `doStop` when `_canFinish` is false. Leave no provisional hand-back for `task_rejoin` to replay. Drop a superseded claim without commands. Retain an unchanged previous hold through a temporary lock. A cancelled or remote script must leave cleanup to the current owner and locality handlers.

## Verification and limits

- Re-run `python3 tools/run_tests.py --no-build -k test_cover_launch --repeat 10 --timeout 500` after rebuilding. Extend coverage to late locks, task cancellation and replacement, existing holds, AI state, a refreshed plan and ownership transfer in `test_hc_locality`. Check real progress and route edits as well as logs and claims. A stale start, lost valid launch, changed next leg, extra launch delay or leaked override requires revision.
- Run the [three tiers and A/B](../../tools/AGENTS.md) against master. Include a controlled late-order comparison and normal movement controls. Review attack travel, contact, halt, route and hop tests. Observe player orders, Zeus, timing and return to an edited waypoint in play. Identical visible mission orders, the existing STOP watcher's grace frames and commands hidden by ATTACK remain limits.
- **Handoff.** HEMTT check and build and harness self-test passed. The three focused runs intentionally failed gameplay assertions with zero harness script errors. The standard pre-mission Linux `a3_characters_f` warning was present and excluded by the harness. Gameplay is unchanged. Design review precedes implementation, full verification and human testing.
