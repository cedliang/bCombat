# Late orders after a hand-back, and a cover moveTo that runs on under ATTACK

[Research queue](README.md) · Last updated 2026-12-23 · Tested ref: branch `claude/late_orders` from `c1302e7` (`claude/suite_reliability`, master `c95a855` + test fixes), addon unchanged · [Arma 3 2.22.154089](engine_builds/2.22.154089.md) Linux x64 dedicated, CBA 3.20.0.261124 · [Probes and reader](probes/late_orders/README.md)

## Answer

**`test_hc_locality`'s late walk after the hand-back is the engine's, not bCombat's.** bCombat issues nothing on the returned soldier, and the fixture's check fails almost only when the round trip is slow. Three steps add up:

1. **The `STOP` does not cross `setGroupOwner`** (known, [command ownership §4.6](../command_ownership.md#46-locality-transfer-during-a-cover-move-or-hold)). On the headless client the soldier leaves his cover for his formation slot, out from behind the wall.
2. **Sometimes the group does not come back when asked.** The fixture asks for it 0.2 s after it left. In 44 of 60 probe lanes with the enemy in view the soldier was local on the server again 0.0–2.4 s later. In the other 16 nothing came back until **9.0–9.3 s after the request**; once the group came back then and the soldier only 9.1 s later still. **The slow return followed an "enemy detected" in the headless client's danger FSM before the request in 16 of 17 lanes that had one, and in none of the 43 that did not.** While he waits there he runs toward his leader, out into the enemy's view, ending 5–14 m farther from the point, and stops and fires there.
3. **After the fresh `doMove` the soldier stands, with the right plan.** His command is `MOVE` and his planned destination the ordered point within 0.1 s of the order, in every lane. In the first launch he set off 3–17 s later and stood in `MOVE` for 4 s or more at a stretch in 35 of 36 lanes, bCombat on or off. In none of the 59 bCombat-on lanes that got the order was a bCombat task, fire pause, forced speed, movement hold or AI lock on him.

**In the real test it is the same.** Over eight fresh missions (`hlr8`) the check failed once. That mission was the only one with the early "enemy detected" (0.18 s) and the only slow return (9.1 s after the request); he ended 60.9 m from the point. The other seven came back 0.06–0.07 s after the request and passed.

**In the probe the fixture's check failed in 9 of the 16 slow round trips and 1 of the 44 quick ones.** With the enemy gone at the start of the round trip, it failed 0 of 12 times. With no transfer at all, the order given where he stood, it failed 0 of 12 times, though he started as late.

**bCombat on and off show no reliable difference.** The slow return came in 10 of 24 lanes with bCombat on and 4 of 24 with it off (Fisher p = 0.11), and the launches disagree: 6 of 12 against 1 of 12 in the first two, 4 of 12 against 3 of 12 in the third. The check failed in 6 of 24 against 3 of 24. bCombat's precise `reveal` of a fresh sighting, the one candidate that travels with the soldier, is ruled out. In the third launch the soldier's `knowsAbout` was 4 at the send in all 36 lanes, bCombat on, off or with the reveal off. With the reveal off the slow return came in 2 of 12.

The coordinator's failing trace (`sr_full1`: back 9.3 s after the cap, 62 m out, running to the leader, then six seconds standing in `MOVE`) is the probe's slow-return case line for line.

**Missions:** a mission that hands groups to a headless client loses their `STOP` (known). A group asked back while it is taking in an enemy can come back about 9 s late. An order given after it arrives starts several seconds late, as any order to a soldier with an enemy in view does. **bCombat should not act.** The order and the transfer are the mission's, and the delay is the engine's. On the server the stand has no bCombat holder. The fixture's check is too tight for the round trip it makes. It asks for 2 m of progress from where the soldier stood before the transfer, by a deadline counted from before it. See [what the test and the docs should say](#what-the-test-and-the-docs-should-say).

**Part 2 (`test_attack_cover`).** *K1* (an 8 s stand and a timeout) could not have been caught by the Keep Moving Under Fire takeover in that test. The test switches Direct Cover Hops off, and the takeover needs them. *K2* (a preempted cover `moveTo` that runs on) looks like **bCombat's own commands meeting each other**, but that is not confirmed. In every lane where the soldier ran on, the cover move had given its `moveTo` a second time (its bounded re-issue under `ATTACK`) before its cleanup's `doStop`. In the two lanes with timestamps, the re-issue came 0.04 and 0.09 s before the stop (62 fps). Preempted bCombat lanes ran on in 4 of 6 with a re-issue and 0 of 4 without (30 and 62 fps). The game's own orders ran on in 0 of 13: a `doStop` after one `moveTo` or 0.5 s or more after a second, and a `moveTo` to his own position 0.06–0.07 s after a second (bCombat off). The one plain case that would settle it, a `doStop` a frame or two after a second `moveTo`, produced no valid lane. No fix is proposed until it does. See [Part 2](#part-2-the-cover-movetos-under-attack).

**Frame rates.** Part 1 ran with the server at 924–950 fps on average (a dedicated server with a headless client connected runs uncapped here; `fpsmin` 14–18, `ratiomin` 1.00) and the headless client at 50 fps in every sample (logged from `hlr8` on). `hlr8` shared the machine with other runs (6–16 of 32 logical CPUs busy) and its rates match the launches that had it alone. Part 2 ran at 30.1 fps in `as1` and `as4` (a server with no client connected is capped at 30 by `idleFPSLimit`), and at 62.1 fps (`fpsmin` 41.7) in `as2`, with a temporary `idleFPSLimit = 60` in the harness's `server.cfg`, restored after and never committed. A real server runs near 70. `as3` (30 fps) was a broken mission (every soldier in the drag pose, the runner's `POSE` flag) and is left out. For Part 1 no tested way to run the server and headless client near a real rate is known. That check is open.

Confidence is high that bCombat is not the cause in Part 1: there is no bCombat activity in any trace after the hand-back, and the slow return and the stand happen with bCombat off too. Confidence is high that the slow return goes with the early "enemy detected" (16 of 17 against 0 of 43), but that is a correlation, and the engine's rule is not known. The 9 s step is constant enough to suggest a retry; that is an inference. Nothing was checked with bCombat unloaded (the off lanes run bCombat's copy of the vanilla danger FSM), on another engine build or with a player on the headless client's side.

## Question and scope

The brief: after its group goes to the headless client and back, the soldier in `test_hc_locality`'s expiry fixture is ordered 51 m away. Sometimes he sets off late, walks the wrong way first or stands (slow or failed in 9 of 33 missions, [suite reliability](suite_reliability.md#test_hc_locality-shared-ground-at-the-edge-start-a-late-hand-back-walk)). Find the first point where what bCombat decided and what the soldier did part ways, and decide whether bCombat or the engine is responsible.

Competing explanations, and what would separate them:

- bCombat on the returned soldier: a fire task's pause (`forceSpeed 0`), a cover hold or claim restored on the locality gain, a hop or AI lock, or the `CommandChanged` handler. Each leaves a mark in the trace (task, fire pause, forced speed, hold, `PATH`/`MOVE`).
- The danger FSM's `Stop_to_fire`: shows as danger state "stop/fire" with forced speed 0.
- The engine: the order issued before the group's locality arrived; or the engine standing a soldier with a correct plan.
- The drift: the walk to formation on the headless client puts him farther away and in view.

Out of scope: changing the test's checks (diagnostics only), changing group settings, synthetic orders.

## Prior evidence

- [Suite reliability](suite_reliability.md#test_hc_locality-shared-ground-at-the-edge-start-a-late-hand-back-walk): the four failures ended 50.9–60.2 m from the point, 2–15 m toward the leader. Command and plan were right throughout. Its [probe](probes/suite_reliability/test_zz_handback.sqf) saw the engine delay or replace a fresh order with bCombat off, but from a different start (no `STOP`, some soldiers already walking).
- [Command ownership §4.6](../command_ownership.md#46-locality-transfer-during-a-cover-move-or-hold): the movement order does not cross `setGroupOwner`; transfers took 6.6–9.1 s.
- [§4.5](../command_ownership.md#45-danger-fsm-fallback-speed--confirmed-probe-unconscious-case-fixed): the danger FSM's fallback `Stop_to_fire` holds a soldier bCombat is not handling with `forceSpeed 0` for 4–8 s. The game's own `danger.fsm` (`characters_f.pbo`, `scripts\danger.fsm`, extracted from the seeded server) does the same on cause 8 ("can fire"): `_stopUntil = time + 4 + random 4; if (vehicle _this==_this) then {_this forceSpeed 0;}`. bCombat's copy refuses more cases (incapacitated, a bCombat task, `BLUE`/`WHITE`, forced speed), never fewer.
- `bcombat_fnc_is_in_detail_range` sends every soldier more than `bcombat_degradation_distance` (1250 m) from a player to the fallback. The fixture sets the distance to −1 on the server only, and the harness has no players. So on the headless client every soldier is outside it.

## Reproduction

- Probe [`test_zz_late_order.sqf`](probes/late_orders/test_zz_late_order.sqf): the fixture's transfer lane, six lanes per round, 1.2 km apart.
  - The set-up: leader 17 m east with `PATH` and `FIREWEAPON` off; the soldier crouched in `STOP` behind a 4 m concrete wall; the group in COMBAT and BLUE on a MOVE waypoint 300 m north; an invulnerable enemy 75 m north.
  - Ready when the soldier is in `STOP`, crouched and has a fresh personal sighting of the enemy (`bcombat_fnc_sight_fix`, which only reads the engine's knowledge). In the first launch the bCombat-off lanes asked only `knowsAbout > 0`; from the second they ask the same as the fixture.
  - At the cap: YELLOW, stance AUTO and, with bCombat on, the fixture's own cover hold, review and two hand-backs.
  - Then the fixture's round trip: group to the headless client, wait for the server to drop him, one message to the headless client, group back, wait up to 10 s for the soldier (and, with bCombat on, bCombat's set-up) on the server, `doMove` 51 m south-west, watch 22 s.
- Rounds: bCombat on or off on both machines; the group back at once or after 6 s more on the headless client. Three control rounds:
  - no transfer, a `doFollow` to the leader for 7 s instead (the drift without the transfer);
  - the enemy deleted at the cap;
  - no transfer and the order at the cap.
- Trace [`handback_trace.sqf`](../../tools/test_harness/bcombat_test.VR/tests/handback_trace.sqf), every frame on both machines. It logs locality of unit and group, command, plan, animation, forced speed, stance, behaviour, bCombat task, fire pause, movement hold, danger-FSM state, assigned target, `PATH`/`MOVE` and rounds, plus distances every 0.5 s. From `lo3` on it also logs each machine's frame rate. The fixture prints the same trace in its "new destination and real progress" message.
- Launches, each one fresh mission with `test_hc_locality` (passed every time) and the probe registered after it, `--hc -j 1`, through the shared wrapper, zero script errors:
  - `hla1`: on and off, back at once, 6 s more there, and the drift without the transfer. 36 lanes.
  - `hlb1`: on and off, back at once with and without the enemy, and no transfer. 36 lanes.
  - `lo3`: back at once with bCombat on, off, and on with `bcombat_allow_reveal` off, 12 lanes each; knowledge at the send and on the headless client. 36 lanes.
  - `hlr8`: the real test alone, eight fresh missions at once (`--hc -j 1 --repeat 8 -k test_settings_init,test_hc_locality`). Read with `read.py hlr8.rpt --fixture`.
- Read with `read.py <rpt>`, `--why` and `--trace <lane>`.

## Results

### Part 1: the hand-back

#### Lanes, three launches

"Back" is seconds after the cap until the soldier was local on the server again. The group was asked back 0.2 s after the cap, or 6.2 s for the "6 s more" rounds. The fixture's own check asks for him within 49 m of the point by 20.5 s after the cap. Server 932–950 fps; headless client 50 fps (`lo3`).

| Case (launch) | Soldier back after | Enemy detected on the HC before the ask | Stop on the HC | Fixture check failed |
| --- | --- | --- | --- | --- |
| bCombat on, back at once (`hla1`, `hlb1`) | 0.2–0.3 s ×6, 9.2–9.4 s ×5, 18.35 s ×1 | 6/12 (the 6 slow ones) | 5/12 | **5/12** |
| bCombat off, back at once (`hla1`, `hlb1`) | 0.3–0.4 s ×4, 1.0–2.6 s ×7, 9.3 s ×1 | 2/12 (the slow one; one with the return) | 1/12 | **1/12** |
| bCombat on, back at once (`lo3`) | 0.2–0.3 s ×5, 1.2–1.6 s ×3, 9.2–9.4 s ×4 | 4/12 (the 4 slow ones) | 4/12 | 1/12 |
| bCombat off, back at once (`lo3`) | 0.2–0.7 s ×9, 9.2–9.3 s ×3 | 3/12 (the 3 slow ones) | 2/12 | 2/12 |
| bCombat on, reveal off, back at once (`lo3`) | 0.2–0.3 s ×10, 9.2–9.3 s ×2 | 2/12 (the 2 slow ones) | 2/12 | 1/12 |
| bCombat on, 6 s more there (`hla1`) | 9.3–10.3 s | — | 6/6 | 5/6 |
| bCombat off, 6 s more there (`hla1`) | 10.7–11.7 s | — | 1/6 (4/6 stood in an engine `ATTACK`) | 5/6 |
| On and off, back at once, enemy deleted at the cap (`hlb1`) | 0.3 s ×11, 9.2 s ×1 (on) | 3/12 (none slow) | 0/12 | 0/12 |
| On and off, no transfer, 7 s `doFollow` first (`hla1`) | — | — | — | on 2/6, off 0/6 |
| On and off, no transfer, the order at the cap (`hlb1`) | — | — | — | 0/12 |

With the enemy kept and the group asked back at once (60 lanes), the soldier came back more than 5 s after the ask in 16 of 17 lanes with an early "enemy detected" on the headless client. That was 0 of 43 without one. The one quick lane with it (`hla1` off `1_5`) took it 0.36 s after the cap, as he left. The check failed in 9 of the 16 slow lanes and 1 of the 44 quick ones (`hla1` `1_4`, a server stop of 7.9 s after the order).

#### The first divergence is the engine's

bCombat's last act is the fixture's own hand-back at the cap. On the server the departing record is dropped and nothing is issued (`H` false from the send). From the order on, in all 59 bCombat-on lanes that got one, the server trace never shows a bCombat task, a fire pause, a forced speed, a hold or an AI lock. The danger FSM only passes through its queue state for a tenth of a second at a time. The soldier still stands. A bCombat-on lane with a slow return (`hla1` `0_4`):

| s after cap | Headless client | Server |
| --- | --- | --- |
| 0.04 | arrives in `MOVE` to his formation slot | asks for the group back at 0.2 |
| 0.19 | danger FSM "enemy detected" (`Signal_enemy`) | |
| 0.2–2.5 | runs toward the leader, 51 → 54.5 m from the point | |
| 2.48 | danger FSM "stop/fire", forced speed 0, kneels; 55.2 m | |
| 8.60 | "resume", forced speed −1, runs again | |
| 9.23 | group and soldier leave | both local; 9.31 `doMove`, plan the point |
| 9.5–11.7 | | stands kneeling, turning; target assigned at 9.9 |
| 12.1–14.1 | | walks 2 m toward the point |
| 14.5–24.0 | | stands 9.5 s in `MOVE`, forced speed −1, no task |
| 24.0 | | sets off; 51.2 m at 26 s (fixture check failed) |

#### The slow return

In the first two launches, 16 of the 17 quick returns brought the group's locality to the server 0.23–0.37 s after the cap (1.84 s in one). The soldier's followed at once or 0.8–2.3 s later. In a slow return neither came back on the request.

- In 15 of 16 lanes group and soldier arrived together 9.0–9.3 s after it.
- In `hlb1` `0_5` the group arrived at 9.23 s and the soldier at 18.35 s. He was firing on the headless client the whole time (21 rounds). The fixture's 10 s wait ran out and its order was never issued.

The step is the same whether the danger FSM had him stopped (6 lanes, the stop ending 0.6–1.8 s before the return) or not (`hlb1` `0_5`, and `2_5` with the enemy deleted). The engine's rule is not known. A request that does not take effect is apparently retried after about 9 s (*inferred*). What precedes it, in 16 of the 17 slow returns, is the early "enemy detected". The exception is `hlb1` `2_5` (enemy deleted, no detection, stance and behaviour changed on the headless client at 4.6–6.0 s). From the second launch on, every slow return with the enemy kept fired on the headless client (7–21 rounds), and the quick ones fired none there but one round in one lane.

The soldier's own sighting does not travel. On arrival on the headless client, `targetKnowledge` read known by the group but not by him in all 36 `lo3` lanes, while `knowsAbout` stayed 4; his last-seen time was lost in 13 of them. So the "enemy detected" is most likely his re-detection on the new machine, and whether it lands before or after the request decides the round trip (*inferred*).

When the group stayed 6 s more there, it came back 3.1–5.5 s after the request in 12 of 12 lanes, with or without a stop.

**Measured and inferred.**

- *Measured*, from locality as each machine reported it every frame: the request at 0.2 s; the group's and the soldier's locality on each machine; a slow return 9.0–9.3 s after the request in 16 of 60 lanes; one further 9.1 s step for a soldier after his group.
- *Measured*, from the danger FSM's own state variable on the headless client: the "enemy detected" before the request in 16 of the 17 slow lanes and 1 of the 44 quick ones.
- *Measured* in `lo3`: `knowsAbout` and `targetKnowledge` at the send and on arrival.
- *Inferred*: that the engine defers the request because of the detection rather than something that comes with it. Also inferred: that the 9 s is a retry period, and that the detection is the soldier re-detecting an enemy whose personal sighting did not travel.
- *Not checked*: whether the request is refused or queued (`setGroupOwner`'s return value was not logged), the network traffic, and any frame-rate or network-setting dependence. The server ran at about 930 fps and the headless client at 50.

#### bCombat on and off

The first two launches suggested bCombat on returned slowly more often: 6 of 12 against 1 of 12. The headless client runs the same fallback FSM for both, since every soldier there is outside bCombat's detail range, so a difference would have to travel with the soldier. The one candidate was bCombat's `bcombat_fnc_reveal` (`lib/geometry.sqf`), which gives the engine a precise copy of a soldier's own fresh sighting (`reveal [enemy, 4]`) on the server before the transfer.

The third launch does not bear it out. Slow returns: on 4 of 12, off 3 of 12, on with `bcombat_allow_reveal` off 2 of 12. `knowsAbout` was 4 at the send in all 36 lanes whatever the setting, so the reveal does not change what the engine carries over. Pooled, on 10 of 24 against off 4 of 24 (p = 0.11), with the launches disagreeing. The rate of the early detection varies from launch to launch; bCombat is not shown to move it.

#### No enemy, no transfer, the drift

- **Enemy deleted at the cap:** the round trip was quick in 11 of 12 lanes. The check never failed, and he set off 1.8–6.4 s after the order.
- **No transfer, the order at the cap** (enemy in view, invulnerable): the check never failed. He still set off 3.0–14.6 s after the order (median 3.8), stood 5 s or more in `MOVE` in 11 of 12 lanes and fired 0–22 rounds on the server meanwhile. The late start does not need the transfer.
- **No transfer, a 7 s `doFollow` first:** this put him 46–65 m out, as the transfer does, and the order then started as late. With bCombat off the danger FSM stopped him on the server in 5 of 6 lanes; with bCombat on, in none.

So the transfer matters only through the drift it allows. The late start after an order to a soldier with an enemy in view is the engine's, and the danger FSM adds to it with bCombat off.

### Part 2: the cover moveTos under ATTACK

**K1, the 8 s stand: the takeover could not have caught it in this test.** `test_attack_cover` switches Direct Cover Hops off ("exercise the engine fallback").

- Both the snap and the route takeover of Keep Moving Under Fire go through `bcombat_fnc_hop_probe`. Its first check (`bcombat_fnc_hop_eligibility`) refuses with "disabled" when hops are off (`lib/predicates.sqf`, `lib/hop.sqf`, the travel loop in `lib/task.sqf`). The stand is the engine fallback the test asks for.
- An archived K1 failure (`ac_moved` in the suite reliability study) shows it. The plan read the cover spot (error 0.0 m) while the `ATTACK` took him from 12.9 to 18.9 m away. He then stood 8 s at 18.9 m with the plan still on the spot, and the move timed out.
- The drag classifier (`bcombat_fnc_cover_leg_sample`) gives a move up only once the plan has left the spot, so it could not fire. The bounded re-issue of the `moveTo` (logged on its first use only) did not move him either.
- With the defaults (both settings on) nothing in the route takeover excludes a `moveTo` under an engine `ATTACK`. After 1 s without 0.4 m of headway in COMBAT it asks for a route and hops. *Inferred from the code, not run.*

**K2, a preempted cover `moveTo` that runs on.** Probe [`test_zz_attack_stop.sqf`](probes/late_orders/test_zz_attack_stop.sqf): `test_attack_cover` K2's fight. A RED squad of four, leader pinned, an invulnerable enemy 90 m north. A subordinate in `ATTACK` is given a `moveTo` to a spot 16 m east and 2 m south, as the cover move gives it (`TARGET` and `AUTOTARGET` off, a watch on the spot). Once he runs toward it 9–15 m out, he is interrupted one way per lane. "Ran on" is reaching 1.5 m of the spot within 6 s (the test's check). No headless client; 30.0–30.1 fps.

*First launch (`as1`, 4 rounds × 8 ways; `test_cover_reassessment` passed alongside).*

- bCombat's own cover task, preempted by `task_clear` as K2 does: ran on in 2 of 4 lanes, a third to 5.3 m. All three had the cover move's re-issue of the `moveTo` ("given again"). The fourth, without it, stopped 13.7 m out.
- The plain lanes (bCombat off) showed no effect of a same-frame `doFollow`, but they were confounded. The danger FSM's fallback stopped 10 of 11 interrupted soldiers 0.27 s after `TARGET` came back (`forceSpeed 0` for 4–8 s).
- So the first hypothesis, a `doFollow` in the same frame undoing the `doStop`, has no support. The new one: a `doStop` does not end a `moveTo` that was given twice under `ATTACK`.

*Second and fourth launches.* `as2` ran at 62 fps with 4 rounds × 9 ways and the plain lanes' danger FSM off. `as4` ran at 30 fps with 4 rounds × 6 ways: a plain `moveTo` given again and interrupted at the next check (0.05 s), by a `doStop`, by a `doStop` repeated 0.5 s later, or by a `moveTo` to his own position. A lane counts only if he ran into the window 9–15 m out with the plan on the spot. 16 of 36 lanes counted in `as2` and 8 of 24 in `as4`; in the others the `ATTACK` took him elsewhere first.

| Way (bCombat off unless named) | Ran on, 62 fps (`as2`) | Ran on, 30 fps (`as1`, `as4`) |
| --- | --- | --- |
| nothing (control) | 1/1 | 2/2 |
| `doStop` after one `moveTo`, alone or with a same-frame `doFollow` | 0/2 | 0/1 (`as4`; `as1`'s plain lanes were confounded by the danger FSM) |
| `moveTo` given again, `doStop` (once or twice, or with a same-frame `doFollow`) 1.8–5 s later | 0/6 | — |
| `moveTo` given again, `moveTo` to his own position 1.9–3.5 s later (62 fps) or 0.06–0.07 s later (30 fps) | 0/2 | 0/2 |
| `moveTo` given again, `doStop` 0.05 s later | — | no valid lane |
| bCombat's cover task preempted, re-issue 0.04–0.09 s before | 2/2 | — |
| bCombat's cover task preempted, re-issue at a time not logged (`as1`) | — | 2/3 (the third to 5.3 m) |
| bCombat's cover task preempted, re-issue 1.0 s before (`as4`) | — | 0/1 |
| bCombat's cover task preempted, no re-issue | — | 0/4 |

So the same-frame `doFollow` (the first hypothesis) does not undo a `doStop`: 0 of 4. A second `moveTo` does not make the first immune to a later `doStop` either: 0 of 6. What remains is the timing. K2's preemption, like the probe's, waits for the soldier's plan to be within 2.5 m of the spot. Under the `ATTACK` the plan leaves the spot, and the cover move's re-issue brings it back. So the first moment the preemption may happen is often just after a re-issue. A `doStop` given a frame or two after a `moveTo` may not end it (*inferred, not shown in a plain lane*). The re-issue (`bcombat_cover_attack_reasserts`, `lib/task.sqf`) and the cleanup's `doStop` (`bcombat_fnc_task_move_to_cover_cleanup`) are both bCombat's, so if this holds, K2 is bCombat's. `bcombat0` (the re-issue switched off) never produced a valid lane.

## What the test and the docs should say

- **Test** (for the coordinator; the brief keeps the checks): `test_hc_locality`'s "new destination and real progress" fails whenever the round trip is slow and the soldier drifted, with or without bCombat. The fix is to count from the order rather than the cap, and to ask for progress from where the soldier stood at the order. Allow for the engine stand (up to 15 s here) and the 10 s wait for the return. Alternatively, keep the enemy out of the soldier's view during the round trip; with the enemy deleted it failed 0 of 12.
- **K2** (for whoever takes the cover move under `ATTACK`): first confirm the timing with the probe's `againquick` ways over several missions (the open check below). If a `doStop` just after a `moveTo` is lost, the candidate fix stays inside bCombat's own commands: in the cleanup, when the move's last `moveTo` is younger than about half a second, end it with a `moveTo` to his own position (it stopped him 2 of 2 times 0.06–0.07 s after a second `moveTo`) or repeat the `doStop` a moment later under the same ownership checks. It needs a setting, K2 itself as the guard at 30 and 60 fps, the three tiers and an `ab` review. Not implemented here.
- **Docs**: [command ownership §4.6](../command_ownership.md#46-locality-transfer-during-a-cover-move-or-hold) should add two facts.
  - A group asked back to the server while its soldiers take in an enemy on the headless client can come back about 9 s later; its soldier can follow after another 9 s.
  - An order issued after the return starts 3–17 s late here, bCombat on or off.
- **Readme**: nothing for players. For mission makers, the Headless Client note could say two things. A group's `STOP` does not survive a transfer. A group taken back while in contact may arrive late and answer late. Neither is bCombat's.

## Implications

- No change to bCombat for Part 1. The candidate levers either belong to the mission (holding the soldier on the headless client, ordering only once the group has arrived) or would have bCombat push a mission order (a hop or re-issued `doMove` for an order it does not own), which the charter forbids.
- On headless clients the fallback FSM's stop is as much a harness artefact as a fact of play. With players near, the headless client's soldiers are inside the detail range and bCombat's own FSM handles them. That FSM never stopped a soldier on the server here.
- What would change the conclusion: a bCombat holder in a failing trace of the real test (the fixture now prints it), or a difference between bCombat on and off in the stand after the order.

## Open

- K2's timing, directly: register the attack probe as the [probe readme](probes/late_orders/README.md#register-a-probe-for-one-launch) shows, with `BCT_attackStopWays` defaulting to `["againquick", "againquicklate", "againquickmoveto", "bcombat"]`, then run `python3 tools/run_tests.py --no-build -j 1 -k test_settings_init,test_zz_attack_stop --save-log tmp/lo/as5.rpt --timeout 1500`, at 30 fps and once with a temporary `idleFPSLimit = 60`. Only about a third of lanes are valid, so plan on three or more missions per rate.
- The engine's rule for deferring `setGroupOwner`, and whether the 9 s step depends on frame rate or network settings.
- Part 1 with the server near a real rate (about 70 fps). The headless client already ran at 50.
- Whether the early detection on arrival depends on how long the soldier has seen the enemy before the transfer; the fixture's own lane set-up decides that.
