# How long Arma's combat alarm lasts

[Research queue](README.md) · Last updated 2026-12-23 · Engine 2.22.154089 Stable, Linux x64, CBA 3.20.0.261124 · Mod `c95a855` to `269fea1`, bCombat left out unless marked · Fixture: [probes/combat_alarm](probes/combat_alarm/) · Built on as [the COMBAT hand-back](../plans/combat_handback.md)

## Answer

**Arma lowers its alarm about 30 seconds after the squad loses the last living enemy it has seen.** It does not lower it 30 seconds after the last sighting. An enemy who is out of sight but alive and within about 1.5 km stays known for about six minutes. The alarm stays up all that time. A shooter the squad has only been hit by is known at 1.5, and that holds the alarm for only 9 to 14 s after his last round.

| After contact, the enemy… | Squads alarmed | Lapsed | Lapse after he went, median (IQR, range) |
| --- | ---: | ---: | --- |
| is killed | 9 of 9 | 9 of 9 | 32 s (31–33, 30–33) |
| is deleted | 9 of 9 | 9 of 9 | 30 s (26–34, 25–35) |
| moves 6 km away, alive | 9 of 9 | 9 of 9 | 31 s (28–33, 27–35) |
| steps behind a wall 78 m away, alive, watched 130 s | 9 of 9 | 0 of 9 | still up after 130 s |
| the same, watched 600 s | 9 of 9 | 8 of 9 | 386 s (384–388, 382–391) |
| steps behind a wall 300 m away, watched 600 s | 9 of 9 | 7 of 9 | 387 s (383–388, 381–389) |
| hides 1500 m away, watched 130 s | 9 of 9 | 0 of 9 | still up |
| hides 2500 m away | 9 of 9 | 9 of 9 | 29 s (28–33, 27–34) |

- **Unseen fire raises the alarm, and the alarm drops fast.** [Corrected on 24 December](#near-misses-again-24-december): with live rounds, or created rounds that come from where the shooter stands, near misses raised it in 81 of 81 squads. It lapsed about 15 s after the last round. In the first runs, four created near misses from 120 m raised it in 2 of 9 squads. A round that struck a soldier raised it in 9 of 9. The alarm lapsed 9 to 14 s after the last round. Shots heard from 250 m raised it in none of 9 squads.
- **A renewal did not extend it.** When the enemy had moved 6 km away, a near miss, a one-second sighting, a `reveal` or a squadmate's shot 12 s later left the lapse at about 30 s after he went (9 of 9 in each case).
- **The alarm never goes back to SAFE.** A squad that started in SAFE reads AWARE after the lapse and stays there. In the longest windows that was 215 s.
- **bCombat's order is a separate thing.** `combatBehaviour group` reads Arma's alarm. `combatBehaviour unit` reads the order. `behaviour unit` reads the stronger of the two. Orders from `setBehaviour` do not touch the alarm, and the alarm does not touch the order.

Most fights end in the first three rows. The enemy dies, retreats out of range or is never seen. bCombat's order is what keeps such a squad in COMBAT afterwards. A squad that has seen a living enemy break contact nearby stays alarmed by Arma itself for six minutes, whatever bCombat does.

**Limits.** Squads of four in VR with the probe's own opponents. bCombat was left out except in [one check](#with-bcombat-active). Forgetting after about six minutes was seen in 15 of 18 squads, and 3 kept full knowledge to the end of the window. What sets the six minutes, the 1.5 km to 2.5 km boundary and the 30 s was not probed. Weather, night, other terrain and larger groups were not tried. No other engine build was tested.

## Question and scope

The roadmap asks [whether bCombat should give its COMBAT order back](../decision_roadmap.md). The decision needs to know when Arma would let the squad go by itself, and what renews the alarm. In particular, it needs to know how long the alarm lasts with a living enemy out of sight, since that is when caution matters.

The competing explanations were these:

1. A fixed time after the last sighting.
2. A time that each new cue (round, sound, sighting, report) restarts.
3. A time after the group stops knowing a living enemy.

Different hiding distances, killing and deleting the enemy, and renewals after he hides separate them. The study stops at the alarm. What bCombat does with it is in the [plan](../plans/combat_handback.md).

## Prior evidence

- **By reading.** `bcombat_fnc_danger` ([hearing.sqf](../../addons/main/lib/hearing.sqf)) orders the group into COMBAT when the leader is not already in COMBAT or STEALTH. `bcombat_fnc_react_safe_ambush` ([suppression.sqf](../../addons/main/lib/suppression.sqf)) does the same for a SAFE or CARELESS squad. `bcombat_fnc_hearing_leader` raises SAFE to AWARE. On `c95a855` nothing gave any of these back. [Command ownership](../command_ownership.md) listed them as not restored by design.
- **[Squad movement in towns](town_fluidity.md#how-long-squads-stay-in-combat).** On v1.25 and the combined build, 0 of 61 squads that got bCombat's order before the opponents went left COMBAT within 110 s. 32 of 35 squads without the order did. Without the order, four or more soldiers were moving 72.3% of the time, against 30.8% with it.
  - The figure quoted on the roadmap, 344 m in 150 s, is from [the AWARE control](town_fluidity.md#aware-control) of quiet travel with no fight at all. It is not a measurement after a fight.
- **[Movement execution](movement_execution.md).** `probe_alarm.sqf` showed that only `behaviour` reads a squad that Arma alarmed without an order. This study separates the three reads.
- **Not found.** The server binary names no `BehaviourChanged` event. It names `setBehaviourStrong`, `forceBehaviour` and `waypointForceBehaviour`, which were not probed.

## Reproduction

The fixture is in [probes/combat_alarm](probes/combat_alarm/). `run.py` runs isolated missions on the test image. `alarms.py` summarises the rows.

Each mission sets up nine identical squads 2 km apart. Each squad has four BLUFOR riflemen, skill 0.5, combat mode YELLOW and no waypoint. Each opponent is an OPFOR rifleman with damage off and `MOVE`, `PATH`, `TARGET` and `AUTOTARGET` disabled, in combat mode BLUE. He waits in a parking cell 7.8 km north.

"Excluded" sets `bcombat_allowed_sides = [civilian]`, so bCombat is loaded but leaves both sides alone. A 0.25 s per-frame handler logs every change of `[combatBehaviour group, combatBehaviour leader, behaviour leader]` and the leader's `knowsAbout`. A later sample every tenth of the window logs knowledge and how long ago he was seen (`targetKnowledge`).

The cases are named `stimulus-contact-hide-n-behaviour[-reset[-skill]]`. The [probe header](probes/combat_alarm/probe_duration.sqf) defines each one.

- **reveal.** He stands 70 m ahead and the leader is told (`reveal 4`).
- **natural.** He stands there and nobody is told.
- **shots.** Unseen rounds (`B_762x51_Ball` with `setShotParents`) pass the leader from 120 m, one every 1.5 s.
- **hit.** The same, but the first round strikes a soldier. A `HandleDamage` returning 0 keeps his health.
- **heard.** Single shots from 250 m behind a wall, fired away from the squad.
- **Hiding.**
  - `far`: alive, moved 6 km away.
  - `wall`: alive, behind three `Land_Stone_8m_F` 78 m ahead.
  - `wallN`: the same at N m.
  - `delete`, or `dead`.

```sh
P=docs/research/probes/combat_alarm
hemtt build --no-bin
python3 $P/run.py semantics --case base --rotations 1 --window 75 -j 1 --out .hemttout/alarm/sem1
python3 $P/run.py duration --case reveal-6-far-4-AWARE,shots-6-far-4-AWARE,heard-6-wall-4-AWARE,reveal-6-wall-4-AWARE-report --rotations 1 --timeout 400 -j 4 --out .hemttout/alarm/pilot1
python3 $P/run.py duration --case reveal-6-wall-4-AWARE,reveal-6-wall300-4-AWARE,reveal-6-wall800-4-AWARE,reveal-6-delete-4-AWARE,reveal-6-dead-4-AWARE,natural-6-wall-4-AWARE,reveal-2-wall-4-AWARE,reveal-30-wall-4-AWARE,reveal-6-wall-1-AWARE,reveal-6-wall-4-SAFE,reveal-6-wall-4-AWARE-none-s9,reveal-6-wall-4-AWARE-none-s2,reveal-6-far-4-AWARE-round,reveal-6-far-4-AWARE-peek,reveal-6-far-4-AWARE-reveal,reveal-6-far-4-AWARE-friendly,shots-20-wall-4-AWARE,hit-6-wall-4-AWARE --rotations 1 --timeout 450 -j 4 --out .hemttout/alarm/batchA
python3 $P/run.py duration --case reveal-6-wall-4-AWARE,reveal-6-wall300-4-AWARE --param 600 --rotations 1 --timeout 1100 -j 2 --out .hemttout/alarm/long
python3 $P/run.py duration --case reveal-6-wall1500-4-AWARE,reveal-6-wall2500-4-AWARE,reveal-6-wall4000-4-AWARE,natural-20-wall-4-AWARE --rotations 1 --timeout 450 -j 2 --out .hemttout/alarm/dist
python3 $P/run.py duration --mode normal --case reveal-6-far-4-AWARE,reveal-6-wall-4-AWARE,shots-6-far-4-AWARE,hit-6-wall-4-AWARE --rotations 1 --timeout 450 -j 2 --out .hemttout/alarm/normal
python3 $P/alarms.py .hemttout/alarm/*/rows.csv
```

The runner caps live servers at `-j`. The [movement execution runner](probes/movement_execution/run.py) it was copied from does not. Every mission was valid: 0 invalid missions in each batch.

## Results

### What each read shows

One mission, nine squads of three, one case each. The opponent was in view from 3 s or 6 s for 6 s, then deleted. The last column reads [alarm, leader's order, leader's behaviour].

| Case | Alarm up, down (s) | At 75 s |
| --- | --- | --- |
| `setBehaviour "COMBAT"` on the group, nobody to see | never | SAFE, COMBAT, COMBAT |
| `setCombatBehaviour "COMBAT"` on the group only | never seen, overwritten within 0.25 s | SAFE, AWARE, AWARE |
| AWARE squad sees him | 3.8, 36.5 | AWARE, AWARE, AWARE |
| SAFE squad sees him | 3.5, 36.3 | AWARE, SAFE, AWARE |
| STEALTH squad sees him | 3.5, 35.3 | AWARE, STEALTH, STEALTH |
| COMBAT order at 3 s, then he is seen | 6.5, 41.5 | AWARE, COMBAT, COMBAT |
| A current waypoint with behaviour COMBAT | never | SAFE, COMBAT, COMBAT |
| He is seen, then `setBehaviour "AWARE"` at 10 s | 3.8, 46.0 | AWARE, AWARE, AWARE |
| `setCombatBehaviour "COMBAT"` on the group, then he is seen | 6.3, 43.5 | AWARE, AWARE, AWARE |

- The alarm rises within 0.25 to 1 s of `reveal 4` (first sample 3.25 to 4.02 s against the stimulus at 3.0 s, over the duration runs).
- An order of AWARE given while the alarm is up does not lower it. A STEALTH order is not overridden.
- After the lapse the alarm reads AWARE. It read AWARE at the end of every window, 215 s after the lapse in the longest.

### Duration and what renews it

Nine squads per row, excluded mode, contact 6 s unless named. The lapse is counted from the last stimulus: the hide, the reset or the last round.

| Case | Alarmed | Lapsed | Lapse, median (IQR, range) | Leader's knowledge at end |
| --- | ---: | ---: | --- | --- |
| reveal, far | 9 | 9 of 9 | 30.5 (27.6–33.4, 27.4–34.5) | 0 |
| reveal, deleted | 9 | 9 of 9 | 30.4 (26.3–33.7, 25.2–34.7) | — |
| reveal, dead | 9 | 9 of 9 | 32.2 (30.8–32.7, 30.0–33.2) | 4 |
| reveal, wall 78 m (130 s) | 9 | 0 of 9 | — | 4 |
| reveal, wall 300 m (130 s) | 9 | 0 of 9 | — | 4 |
| reveal, wall 800 m (130 s) | 9 | 0 of 9 | — | 4 |
| reveal, wall 1500 m (130 s) | 9 | 0 of 9 | — | 4 |
| reveal, wall 2500 m | 9 | 9 of 9 | 29.2 (27.6–32.7, 26.7–33.7) | 0 |
| reveal, wall 4000 m | 9 | 6 of 9 | 26.8 (25.8–28.2, 25.4–30.7) | 0 |
| reveal, wall 78 m (600 s) | 9 | 8 of 9 | 385.6 (384.0–387.6, 382.0–391.2) | 0 in 8, 4 in 1 |
| reveal, wall 300 m (600 s) | 9 | 7 of 9 | 386.7 (383.2–388.2, 381.2–388.7) | 0 in 7, 4 in 2 |
| reveal 2 s, wall | 9 | 0 of 9 | — | 0–4 |
| reveal 30 s, wall | 9 | 0 of 9 | — | 4 |
| reveal, wall, lone soldier | 9 | 0 of 9 | — | 4 |
| reveal, wall, SAFE squad | 9 | 0 of 9 | — | 4 |
| reveal, wall, skill 0.2 | 9 | 0 of 9 | — | 4 |
| reveal, wall, skill 0.9 | 9 | 0 of 9 | — | 4 |
| reveal, far, near miss at +12 s | 9 | 9 of 9 | 17.2 after it (14.1–21.6, 13.2–22.7) | 0 |
| reveal, far, back in view 1 s at +12 s | 9 | 9 of 9 | 18.9 after it (16.3–21.8, 14.4–22.9) | 0 |
| reveal, far, `reveal 4` at +12 s | 9 | 9 of 9 | 18.4 after it (14.2–20.2, 12.9–21.9) | 0 |
| reveal, far, a squadmate fires at +12 s | 9 | 9 of 9 | 17.7 after it (15.9–21.1, 15.4–22.4) | 0 |
| reveal, wall, unseen shot from behind it at +12 s | 9 | 0 of 9 | — | 4 |
| 4 near misses, far | 2 | 2 of 2 | 10.8 | 0 |
| 13 near misses, wall | 2 | 1 of 2, raised twice in 1 | 13.8 | 0–4 |
| 4 rounds, the first a hit, wall | 9 | 9 of 9 | 9.1 (9.1–10.0, 9.1–12.4) | 0 |
| shots heard from 250 m | 0 | — | — | 0 |
| standing in view 6 s, nobody told | 2 | 0 of 2 | — | 0–4 |
| standing in view 20 s, nobody told | 0 | — | — | 0 |

- **Six minutes of memory.** In the 600 s runs the leader's knowledge read 4.0 at every sample up to 350 s after the last sighting and 0 from 400 s on. The alarm lapsed about 30 s after that. Three of 18 squads kept knowledge 4.0 and the alarm to the end.
- **Distance.** Up to 1500 m the enemy stayed known. At 2500 m he was forgotten at once and the lapse matched a deletion. The boundary between was not narrowed. In the 4000 m case 3 squads' hiding place was off the map (y ≈ 9578). They never lapsed and are a fixture artefact.
- **A dead enemy** stays known at 4.0. His death lets the alarm go after the same 30 s as a deletion.
- **Renewals.** The four renewals after a far hide lapsed 13 to 23 s after the renewal, about 30 s after the hide in every squad. None restarted the count. They were tried only where the enemy had already been forgotten, so they show that the count runs from losing him and not from the last cue. They do not show what a renewal does while he is still known, since the alarm was up then anyway.
- **Unseen fire.** The alarm rose on the first round that struck someone. Near misses gave the shooter knowledge 1.5 and raised it in 2 of 9 squads. With a hit, Arma treated the shooter as known for under 15 s.

### With bCombat active

Normal mode, run on `269fea1` with the setting on. Nine squads per row.

| Case | Alarmed | Lapsed | Lapse, median (range) |
| --- | ---: | ---: | --- |
| reveal, far | 9 | 9 of 9 | 31.0 (27.5–33.7) |
| reveal, wall 78 m (130 s) | 9 | 0 of 9 | — |
| 4 near misses, far | 1 | 1 of 1 | 10.8 |
| 4 rounds, the first a hit, wall | 9 | 7 of 9 | 9.1 (9.1–9.1) |

The timings match the excluded runs. In 2 of 9 hit squads the leader came to know the shooter fully and the alarm stayed up. No squad got bCombat's COMBAT order: the leader's order read AWARE in every sample. Where the hit raised Arma's alarm first, `bcombat_fnc_danger` has nothing to order. Why the probe's created rounds did not trigger it on near misses was not checked. So this shows that bCombat does not change Arma's alarm, and it does not measure bCombat's own escalation. [The benchmark](../plans/combat_handback.md#ab-results) measures that.

### Near misses again, 24 December

`probe_near_miss.sqf` on the hand-back branch at `86282c55` plus its repair. The shooter stands where the rounds come from, hidden, 160 to 390 m away, against squads in SAFE and in AWARE. "Real" is a suppressed machine gun that fires at the leader for 12 s. The `Suppressed` event marks each near miss.

| Rounds | bCombat | Alarm up at the first near miss | Lapsed | Lapse after the last near miss, s |
| --- | --- | ---: | ---: | --- |
| created | excluded | 27 of 27 | 19 of 27 | 15.0 |
| created | active | 9 of 9 | 9 of 9 | 15.0 |
| real | excluded | 18 of 18 | 12 of 18 | 15.0–15.3 |
| real | active | 27 of 27 | 25 of 27 | 15.0–15.3 |

- In the 16 squads without a lapse the leader knew the shooter at 1.5 to 4 when the window closed.
- This contradicts the 2 of 9 above. A created round that does not come from the shooter's place gave no `Suppressed` event at all. The first probe also named the shooter after setting the round's velocity, and this one before it. Either may be why. That was not tested.
- With bCombat active, the leader never got its COMBAT order in the 27 squads where that was recorded. Arma's alarm was up first.

```sh
python3 $P/run.py near_miss --case created-390-SAFE,created-390-AWARE,created-160-AWARE,real-390-AWARE,real-200-SAFE --rotations 1 -j 3 --out .hemttout/alarm/nm1
python3 $P/run.py near_miss --mode normal --case real-390-SAFE,pause-390-AWARE-20,pause-390-AWARE-35,pause-390-AWARE-60 --rotations 1 -j 3 --out .hemttout/alarm/nm2
python3 $P/run.py near_miss --mode normal --case real-390-SAFE,real-390-AWARE,created-390-SAFE --rotations 1 -j 3 --out .hemttout/alarm/nm4
```

The `pause` cases measure [bCombat's order](../plans/combat_handback.md#repair-of-24-december-fire-the-quiet-time-did-not-see), not the alarm.

## Implications

- **Findings.**
  - Arma's alarm follows whether the group knows a living enemy it has seen (knowledge 4 here), plus about 30 s. Knowledge 1.5 from incoming rounds holds it for about 10 s.
  - An enemy alive within about 1.5 km stays known for about six minutes after the last sighting.
  - Unseen fire raises the alarm briefly: it lapses 9 to 15 s after the last round. It raises it at the first near miss, before bCombat reacts ([24 December](#near-misses-again-24-december)).
  - The alarm cannot be written. It ends at AWARE, not SAFE.
- **Interpretation for the design.**
  - Handing bCombat's order back once the alarm is down leaves the squad alarmed by Arma whenever it still knows a living enemy close by. That is the lull in a fight that is not over.
  - It gives up caution in the other cases: the enemy dead, the enemy gone far away, or the enemy never seen. The last is where an unseen shooter pauses for longer than the alarm's 10 to 15 s, and the plan answers it with its own quiet time.
- **What would change this.** A probe that showed a renewal restarting the count while the enemy is still known, or a forgetting time much shorter than six minutes in towns, at night or for larger groups. The same applies if a new engine build changes forgetting.
- **Not settled.** What happens when the squad's own soldiers know different enemies. Whether `setBehaviourStrong` or `forceBehaviour` interact with the alarm. Whether a player-led group behaves the same.
