# Returning fire from a cover stop

[Replacement Move](../decision_roadmap.md#what-to-do-next) · 20 December 2026 · Base `bfc8925` (v1.28) · `codex/fire_pause_ownership` · Proposed for playtest

## Decision and scope

A soldier who receives a personal Move while firing from an established stop may acknowledge it immediately and still wait several seconds to move. Compare keeping the ordinary fire engagement on its existing timer with acquiring an additional speed lock. The chosen action is still return fire. Only its execution changes.

[Earlier controls](../workpad/after_1_28.md#when-the-soldier-owes-a-move) implicated the active fire task. A movement study (local ref `fc81209`, `docs/research/move_response.md`) restored speed during a personal withdrawal while leaving the engagement and targeting alone. Among nine cases per treatment the median time to displace three metres fell from 9.60 to 3.38 seconds. The experiment required recognising a changed order, and a later pause could take speed again. In a further v1.28 mission experiment the coordinator omitted the speed write at entry. Median time to displace three metres on withdrawal went from 8.77 to 4.82 seconds in nine cases per treatment, with 56 versus 21 linked rounds after issue. These induced encounters do not measure frequency. The same change could cost useful fire, especially when withdrawing.

## Proposed change

At the first direct engagement of a reactive task, keep the full pause duration without taking speed when the soldier is visibly in STOP under a cover claim, holding still below 0.5 m/s. Require an established hold, no lean or outstanding stop state and no overwatch. An ATTACK above a STOP, a travelling soldier, a short pause, a voluntary task and its later promotion keep the existing code. Check the command after targeting. Leave fire permission, line checks, movement locks, the choice to pause and weapon-specific timing with their current owners.

The [fire task](../../addons/main/lib/task.sqf) keeps the decision through refresh, target changes and sight loss. It may update its ordinary contact and inactivity checks without moving its hard end. Keep the physical stop flags and snapshot exclusive to an actual speed write. Sidesteps still require their own permission and cannot restore an unowned speed. The same cleanup drops the task on interruption, preemption or transfer. A successor decides afresh. Leave cover release, initiative, native targeting and other speed claims alone. No command classifier, new order, global cooldown or task cancellation on MOVE.

## Verification and handoff

Exercise a real task through refresh and replacement, including a prior positive speed cap, a later mission zero, interruption and a fresh successor. Run static checks, build, harness self-test, focused runs, the dedicated suite with HC and controlled benchmark comparisons with a matching A/A. Measure actual travel towards the order, the native plan, effective fire, surviving task and speed restraint. Keep a no-order control. Reconsider if timing or permission leaks, stationary holders drift, or movement gains do not justify lost fire. Human trials must check the balance in play, including player orders and Zeus.
