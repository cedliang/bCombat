# Late orders after a hand-back, and a cover moveTo that runs on under ATTACK

[Research queue](README.md) · Last updated 2026-12-23 · Tested ref: branch `claude/late_orders` from `c1302e7` (`claude/suite_reliability`, master `c95a855` + test fixes), addon unchanged · [Arma 3 2.22.154089](engine_builds/2.22.154089.md) Linux x64 dedicated, CBA 3.20.0.261124 · [Probes and reader](probes/late_orders/README.md)

## Answer

**`test_hc_locality`'s late walk after the hand-back is the engine's, not bCombat's.** Three things add up, and bCombat issues nothing during any of them:

1. **The STOP does not cross `setGroupOwner`** (known, [command ownership §4.6](../command_ownership.md#46-locality-transfer-during-a-cover-move-or-hold)). On the headless client the soldier leaves his cover and walks toward his leader, out from behind the wall and into the enemy's view.
2. **The way back to the server is slow by turns.** The fixture asks for the group back 0.2 s after it left. The soldier was local on the server again 0.1–0.2 s later in 5 of 12 lanes, 1.9–2.4 s later in 4 and 9.1–9.2 s later in 3. Asked after 6 s more on the headless client, he came back 3.1–5.5 s later in 12 of 12. Every 9 s return came about a second after a 4–8 s `forceSpeed 0` stop on the headless client ended. That stop is the danger FSM's `Stop_to_fire`, which the game's own FSM makes in the same way and which bCombat's FSM falls back to for soldiers outside its detail range, which on the harness's headless client is every soldier.
3. **After the fresh `doMove` the soldier stands, with the right plan.** His command is `MOVE` and his planned destination the ordered point within 0.1 s of the order, every lane. He then sets off a median 4.5–6.2 s later (3.1–17.2 s), and in 35 of 36 lanes stood still in `MOVE` for 4 s or more at a stretch (median 6 s, longest 12.6 s). With bCombat off the danger FSM's `Stop_to_fire` holds him there too, in 7 of 18 lanes. With bCombat on it never does, and no bCombat task, fire pause, forced speed, movement hold or AI lock is ever set on him; he stands anyway, turning on the spot.

With bCombat switched off on both machines, in a copy of the fixture's own lane from the same start (crouched in `STOP` behind the wall, the enemy seen), the fixture's check failed as often as with bCombat on: **6 of 18 against 9 of 18** (`hla1`, chance difference). The coordinator's failing trace (`sr_full1`, back after 9.3 s, 62 m out, running toward the leader, then two seconds on and six seconds standing in `MOVE`) is the probe's slow-return case line for line.

**Missions:** a mission that hands groups to a headless client loses their `STOP` (known). One that takes a group back and orders it at once should expect the order to start several seconds late, longer when the soldier has a visible enemy. **bCombat should not act**: the order is the mission's, the stop on the headless client is the game's own danger FSM, and on the server the stand has no bCombat holder. The fixture's check is too tight for the round trip it makes: it asks for 2 m of progress from where the soldier stood before the transfer, by a deadline counted from before the transfer. [Recommendation](#what-the-test-and-the-docs-should-say).

Part 2 (`test_attack_cover` K1 and K2): see [below](#part-2-the-cover-movetos-under-attack).

Confidence is high that bCombat is not the cause (no bCombat activity in any trace after the hand-back, and bCombat off fails as often). It is moderate in the mechanism of the slow return: the link between the headless client's stop and the 9 s return rests on 3 of 3 lanes with dwell 0 and is consistent with the 12 dwell lanes, but the off lanes show returns of 2–5 s without any stop, so the engine's rule for when a group may be moved again is not known. Nothing was checked with bCombat unloaded (the off lanes run bCombat's copy of the vanilla FSM), on another engine build or with a player on the headless client's side.

## Question and scope

The brief: after its group goes to the headless client and back, the soldier in `test_hc_locality`'s expiry fixture is ordered 51 m away and sometimes sets off late, walks the wrong way first or stands (slow or failed in 9 of 33 missions, [suite reliability](suite_reliability.md#test_hc_locality-shared-ground-at-the-edge-start-a-late-hand-back-walk)). Find the first point where what bCombat decided and what the soldier did part ways, and decide whether bCombat or the engine is responsible.

Competing explanations, and what would separate them:

- bCombat on the returned soldier: a fire task's pause (`forceSpeed 0`), a cover hold or claim restored on the locality gain, a hop or AI lock, or the `CommandChanged` handler. Each leaves a mark in the trace (task, fire pause, forced speed, hold, `PATH`/`MOVE`).
- The danger FSM's `Stop_to_fire`: shows as danger state "stop/fire" with forced speed 0.
- The engine: the order issued before the group's locality arrived; or the engine standing a soldier with a correct plan.
- The drift: the walk to formation on the headless client puts him farther away and in view.

Out of scope: changing the test's checks (diagnostics only), changing group settings, synthetic orders.

## Prior evidence

- [Suite reliability](suite_reliability.md#test_hc_locality-shared-ground-at-the-edge-start-a-late-hand-back-walk): the four failures ended 50.9–60.2 m from the point, 2–15 m toward the leader; command and plan right throughout. Its [probe](probes/suite_reliability/test_zz_handback.sqf) saw the engine delay or replace a fresh order with bCombat off, but from a different start (no `STOP`, some soldiers already walking).
- [Command ownership §4.6](../command_ownership.md#46-locality-transfer-during-a-cover-move-or-hold): the movement order does not cross `setGroupOwner`; transfers took 6.6–9.1 s.
- [§4.5](../command_ownership.md#45-danger-fsm-fallback-speed--confirmed-probe-unconscious-case-fixed): the danger FSM's fallback `Stop_to_fire` holds a soldier bCombat is not handling with `forceSpeed 0` for 4–8 s. The game's own `danger.fsm` (`characters_f.pbo`, `scripts\danger.fsm`, extracted from the seeded server) does the same on cause 8 ("can fire"): `_stopUntil = time + 4 + random 4; if (vehicle _this==_this) then {_this forceSpeed 0;}`. bCombat's copy refuses more cases (incapacitated, a bCombat task, `BLUE`/`WHITE`, forced speed), never fewer.
- `bcombat_fnc_is_in_detail_range` sends every soldier more than `bcombat_degradation_distance` (1250 m) from a player to the fallback. The fixture sets the distance to −1 on the server only, and the harness has no players, so on the headless client every soldier is outside it.

## Reproduction

- Probe [`test_zz_late_order.sqf`](probes/late_orders/test_zz_late_order.sqf): the fixture's transfer lane, six lanes per round, 1.2 km apart. Leader 17 m east with `PATH` and `FIREWEAPON` off; the soldier crouched in `STOP` behind a 4 m concrete wall, the group in COMBAT and BLUE on a MOVE waypoint 300 m north; an invulnerable enemy 75 m north. Ready when the soldier is in `STOP`, crouched and has a fresh personal sighting of the enemy (`bcombat_fnc_sight_fix`, which only reads the engine's knowledge). In the first launch the bCombat-off lanes asked only `knowsAbout > 0`; from the second they ask the same as the fixture. At the cap: YELLOW, stance AUTO and, with bCombat on, the fixture's own cover hold, review and two hand-backs. Then the fixture's round trip: group to the headless client, wait for the server to drop him, one message to the headless client, group back, wait for the soldier (and, with bCombat on, bCombat's set-up) on the server, `doMove` 51 m south-west, watch 22 s.
- Rounds: bCombat on or off on both machines; the group back at once or after 6 s more on the headless client; or no transfer at all and a `doFollow` to the leader for 7 s instead (the drift without the transfer).
- Trace [`handback_trace.sqf`](../../tools/test_harness/bcombat_test.VR/tests/handback_trace.sqf), every frame on both machines: locality of unit and group, command, plan, animation, forced speed, stance, behaviour, bCombat task, fire pause, movement hold, danger-FSM state, assigned target, `PATH`/`MOVE`, rounds; distances every 0.5 s. The fixture prints the same trace in its "new destination and real progress" message.
- Launch `hla1`: one fresh mission, `-k test_settings_init,test_hc_locality` with the probe registered as `test_hc_locality_zz_late_order` after the test, `--hc -j 1`, through the shared wrapper. `test_hc_locality` passed; zero script errors. Read with `read.py hla1.rpt`, `--why` and `--trace <lane>`.

## Results

### Part 1: the hand-back

`hla1`, 36 lanes, all valid (ready, in `STOP` when sent). "Back" is seconds after the cap until the soldier was local on the server again (bCombat on: and set up); the fixture's own check asks for him within 49 m of the point by 20.5 s after the cap.

| Case | Back after | Stop on the headless client | Stop on the server after the order | Set off after the order, median (range) | Fixture check failed |
| --- | --- | --- | --- | --- | --- |
| bCombat on, back at once | 0.3 s ×3, 9.3–9.4 s ×3 | 3/6, each a 9 s return | 0/6 | 4.5 s (3.1–15.7) | 2/6 |
| bCombat off, back at once | 0.3–0.4 s ×2, 2.1–2.6 s ×4 | 0/6 | 2/6 | 5.3 s (3.3–17.2) | 1/6 |
| bCombat on, 6 s more there | 9.3–10.3 s | 6/6 | 0/6 | 6.2 s (4.4–13.3) | 5/6 |
| bCombat off, 6 s more there | 10.7–11.7 s | 1/6 (4/6 stood in an engine `ATTACK`) | 0/6 | 5.9 s (4.1–14.4) | 5/6 |
| bCombat on, no transfer, 7 s `doFollow` | 7.0 s | — | 0/6 | 5.4 s (3.2–11.4) | 2/6 |
| bCombat off, no transfer, 7 s `doFollow` | 7.0 s | — | 5/6 (began on the walk) | 5.2 s (2.8–8.7) | 0/6 |

"Set off" is the first time he was 2 m closer to the point than at the order. In every lane the command was `MOVE` and the plan the ordered point ("LEADER PLANNED") within 0.1 s of the order. The longest stretch standing still in `MOVE` after the order (the start-up included) was 4 s or more in 35 of 36 lanes, median 6 s, longest 12.6 s.

**The first divergence is the engine's.** bCombat's last act is the fixture's own hand-back at the cap. On the server the departing record is dropped and nothing is issued (`H` false from the send). After the order, in the 18 bCombat-on lanes the server trace never shows a bCombat task, a fire pause, a forced speed, a hold or an AI lock; the danger FSM only passes through its queue state for a tenth of a second at a time. The soldier still stands. A bCombat-on lane with a 9 s return (`0_4`):

| s after cap | Headless client | Server |
| --- | --- | --- |
| 0.0–2.5 | arrives in `MOVE` to his formation slot, runs toward the leader, 51 → 54.5 m from the point | asks for the group back at 0.2 |
| 2.48 | danger FSM "stop/fire", forced speed 0, kneels; 55.2 m | |
| 8.60 | "resume", forced speed −1, runs again | |
| 9.23 | leaves | local; 9.31 `doMove`, plan the point |
| 9.5–11.7 | | stands kneeling, turning; target assigned at 9.9 |
| 12.1–14.1 | | walks 2 m toward the point |
| 14.5–24.0 | | stands 9.5 s in `MOVE`, forced speed −1, no task |
| 24.0 | | sets off; 51.2 m at 26 s (fixture check failed) |

A bCombat-off lane (`1_4`) back after 2.6 s: at 2.74 s the danger FSM stopped him on the server for 7.9 s; after "resume" he stood another 8 s in `MOVE`, turning, before he set off at 19.8 s.

**The slow return.** In the three bCombat-on lanes that came back after 9 s, the headless client's stop ended 0.6–1.1 s before the group arrived; in the three that came back at once he never got the time to walk. In the bCombat-off lanes the group's locality came back after 0.2 s and the soldier's 2 s later, with no stop. So the engine moves a returning group's soldier only when something about him allows it, and the stop is one thing that does not. What else delays it is not known. The fixture waits up to 10 s for the soldier, then orders him; the order is issued only where he is local.

**Why bCombat on gets the stop on the headless client more often** is not known either: all 9 bCombat-on lanes still there 2.5 s after the cap stopped, against 1 of the 6 bCombat-off lanes kept there 6 s more. With bCombat off the soldier's leader gave him an engine `ATTACK` there instead, in which he also stood. Both are the game's own reactions on the headless client, where bCombat leaves the soldier to the fallback FSM.

**The drift without the transfer.** With no transfer, a `doFollow` for 7 s put him 46–65 m out, as the transfer does, and the order then started as late. So neither the transfer nor bCombat's locality handling is needed for the late start; the walk into the enemy's view and the stand after the order are.

### Part 2: the cover moveTos under ATTACK

**K1, the 8 s stand: the takeover could not have caught it in this test.** `test_attack_cover` switches Direct Cover Hops off ("exercise the engine fallback"). Both the snap and the route takeover of Keep Moving Under Fire go through `bcombat_fnc_hop_probe`, whose first check (`bcombat_fnc_hop_eligibility`) refuses with "disabled" when hops are off (`lib/predicates.sqf`, `lib/hop.sqf`, the travel loop in `lib/task.sqf`). The stand is the engine fallback the test asks for. An archived K1 failure (`ac_moved` in the suite reliability study) shows it: the plan read the cover spot (error 0.0 m) while the `ATTACK` took him from 12.9 to 18.9 m away, then he stood 8 s at 18.9 m with the plan still on the spot, and the move timed out. The drag classifier (`bcombat_fnc_cover_leg_sample`) gives a move up only once the plan has left the spot, so it could not fire; the bounded re-issue of the `moveTo` (logged on its first use only) did not move him either. With the defaults (both settings on) nothing in the route takeover excludes a `moveTo` under an engine `ATTACK`: after 1 s without 0.4 m of headway in COMBAT it asks for a route and hops. *Inferred from the code, not run.*

**K2:** *pending `as1` (probe `test_zz_attack_stop.sqf`).*

## What the test and the docs should say

- **Test** (for the coordinator; the brief keeps the checks): `test_hc_locality`'s "new destination and real progress" should count from the order, not the cap, and ask for progress from where the soldier stood at the order, with time for one danger-FSM stop and an engine stand (8 + 10 s). Alternatively hold the soldier still on the headless client with a mission-side `doStop` there before the return. As written it fails whenever the round trip is slow and he drifted, with or without bCombat.
- **Docs**: [command ownership §4.6](../command_ownership.md#46-locality-transfer-during-a-cover-move-or-hold) should add that a group asked back at once may return after 0.1–9 s and that an order issued after the return starts 3–17 s late here, bCombat on or off.
- **Readme**: nothing for players. For mission makers, the Headless Client note could say that a group's `STOP` does not survive a transfer and that a group taken back and ordered at once may answer late; neither is bCombat's.

## Implications

- No change to bCombat. The candidate levers either belong to the mission (holding the soldier on the headless client, ordering only once the group has arrived) or would have bCombat push a mission order (a hop or re-issued `doMove` for an order it does not own), which the charter forbids.
- The fallback FSM's stop on headless clients is a harness artefact as much as a play fact: with players near, the headless client's soldiers are inside the detail range and bCombat's own FSM handles them, which never stopped a soldier on the server here.
- What would change the conclusion: a bCombat holder in a failing trace of the real test (the fixture now prints it), or a clear difference between bCombat on and off over more lanes.

## Resume

Waiting for `hlb1` (more lanes back at once, no enemy after the cap, no transfer at all; shots) and `as1` (Part 2). Temporary: both probes registered in `initServer.sqf` and copied into `tests/`; remove before committing.
