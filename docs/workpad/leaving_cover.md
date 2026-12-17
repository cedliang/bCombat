# Why did the soldier leave?

[Coordinator desk](README.md) · 17 December 2026 · [Participation evidence](cover_participation.md) · [Decision model](../decision_roadmap.md#1-decision-model)

**Play observation.** In larger fights the maintainer sees one set of soldiers leave shelter as incoming fire shifts away, draw fire and return to cover while others leave. Slower movement is welcome when it buys sustained, useful participation from shelter. A quiet soldier can be observing or recovering. A long blind wait can waste the same opportunity. The observation motivates a check of individual decisions. It does not establish that suppression decay caused the exchange.

## Three different choices

- At a free halt, [Halt Cover](../../addons/main/lib/halt.sqf) can take a second trip from an already useful position. It skips an existing hold. Staying here means declining the trip. Arma still controls the soldier.
- During a hold, [task cleanup](../../addons/main/lib/task.sqf) and [maintenance](../../addons/main/lib/maintenance.sqf) can call `task_rejoin`. The latter can release movement before the next initiative opportunity. Declining to release a valid hold preserves an existing STOP. The exit checks already consider suppression, threat freshness, the leader, orders and time. They do not compare the value of continued observation or action here with the alternatives. A native ATTACK can coexist with the owned STOP.
- Another [incoming reaction](../../addons/main/lib/suppression.sqf) can replace a hold directly. The [Stay offer](../../addons/main/lib/utility.sqf) depends on a close protection probe. Press can also leave the soldier where they are. After hand-back, an ordinary Stay win does not cancel an existing movement order. The opt-in Contact walk has its own conversion to a hold.

## What the old patrols show

Exploratory recount of the CEH prototype `209dfd3`, before the production port. Use the [policy archive](../research/probes/cover_policy/README.md#offline-first). Select `control=0`, `build=CEH` in `tables/contact_missions.csv` for the three scenes below. Each has 16 missions with four six-person patrols per mission. A single stationary opponent per patrol, damage off and a scripted withdrawal after 35 s limit transfer to a larger fight. These were moving patrols with a route. The results cannot estimate frequency on v1.27 or identify whether an opponent switched targets.

For each member take the first cover `holding` event before `lull`. Classify by the first subsequent cover `released`, new `claim` or `lull` in journal order. Count each assignment once. The last column ends observation when the opponent is removed. A hold is an ownership event. Actual protection and departure require separate observations.

| Scene | Assigned | Reached hold | Released first | New claim first | Still open at withdrawal |
| --- | ---: | ---: | ---: | ---: | ---: |
| VR column | 384 | 114 | 83 | 3 | 28 |
| Altis streetsA | 384 | 145 | 61 | 13 | 71 |
| Altis streetsB | 384 | 168 | 76 | 12 | 80 |
| Total | 1,152 | 427 | 220 | 28 | 179 |

Of 220 releases, 88 were `anchor too far` (46 at the same logged time as holding), 74 `order resumed`, 24 `max hold reached`, 21 `threat lost`, six `covered`, five `squad moving` and two `leader moved off`. A longer quiet period alone cannot address the immediate cohesion releases. Do not count all these reasons as discretionary or all departures as mistakes.

All 28 new claims before release followed an incoming-fire choice. Only one listed Stay. Eleven had a primary-weapon event under the old STOP within the preceding second. An opening may have become dangerous. A shot alone establishes neither a useful effect nor that shelter survived.

After 16 of the 220 releases, an incoming-fire comparison selected Stay within one second, before a new claim or withdrawal. Fifteen showed MOVE at that choice and one ATTACK. Ten displaced over 3 m from the choice position before a new claim or withdrawal. The one-second cut is descriptive. At three seconds there were 18 such choices and 11 displacements. These are comparison winners and sampled positions, with no inference that cancelling a valid order would have been permissible.

**One example.** In `ab1-6ead562ac5b7/base-s4.log`, streetsB, trial 3, member 1, the last primary event under the STOP was at 24.583 s. At 24.651 s the hold hit its cap and the owner issued `doMove` to the prior point. At 25.446 s incoming fire produced Stay while MOVE stood. The soldier later moved about 8.6 m. To investigate the value of retaining a position, look before the hand-back.

**Recount.** Join on run, side, worker, scenario, trial and member. Use [the reader](../research/probes/cover_policy/audit.py) on the original worker logs to include samples and shots omitted from `events.csv`. For replacement claims match the preceding request to its choice at the same timestamp. For displacement compare the soldier's XY in the Stay choice roster with subsequent sample XY. The selected logs and index matched the archive checksums. Build manifests matched CEH. First transitions agreed with a second count from `events.csv`. Lanes share a mission and observation after late events is short.

## Proposed next check

One bounded v1.27 comparison, one owner. Trace a larger fight where pressure shifts. For each soldier first leaving a useful position record the last personal observation and action, protection, posture, pressure, movement owner, task, reason, live order, scores if any, issued command and physical outcome. Include soldiers without a bCombat claim. Compare staying, regaining a view with existing postures and resuming movement only where each is legal. Track a soldier who stays through the same change too. Keep observer truth out of scoring.

Use the [working opening and exposed start](cover_participation.md#before-moving) as controls. Include an opening that closes, a contact that disappears and a replacement order. Measure protected observation and effective responses, recovery time, exposed pauses, repeated trips without a gain, order response and actual rejoin. Alongside the individual histories, observe how many soldiers remain able to participate as the others move.

Stop once we can choose where to intervene. A useful free position lost to a second Halt move points to P4a. A voluntary release despite an active opening needs a comparison before hand-back. A new detour while already holding calls for inspecting which alternatives were offered. Native movement without a claim, a binding order or a cohesion limit needs its own explanation. Only test a fine posture when it could reverse a real choice. No new controller, wider movement permission or release policy has been approved.
