# Ground that has seen a fight

**Question** (24 December 2026): a scene played after another scene on the same ground in one mission makes squads move differently ([how it was found](true_arma_arms.md#a-trap-for-benchmark-authors-ground-that-has-seen-a-fight)). What does the first scene leave behind, how far and how long does it reach, and which recorded benchmark figures does it touch?

@@ANSWER@@

## The cause

**Arma keeps, for each side, the places where it believes enemies are, and plans that side's routes around them. An enemy who is deleted alive stays in that memory for the rest of the mission.** Every later squad of the side walks around a place where nobody is. This is the engine's own behaviour, the same without any mod.

Probe: a first scene, a cleanup, then new soldiers get a waypoint 1,400 m north across the old ground. A walk is deflected when its planned route leaves the straight line by more than 28 m. Three missions of each arm for each row unless noted. "On the ground" is the squad on the old start and the men 300 and 600 m south of it. "All" is every start out to 900 m.

| First scene, then cleanup | On the ground: no mod | bCombat | All: no mod | bCombat |
| --- | ---: | ---: | ---: | ---: |
| Nobody there (30 lanes) | 0 / 84 | 0 / 84 | 0 / 366 | 0 / 366 |
| The squad walks alone, or meets two men it never notices, or loses half its men without an enemy | 0 / 27 | 0 / 27 | 0 / 108 | 0 / 108 |
| Full fight, everyone deleted (41 lanes) | 100 / 111 | 99 / 111 | 265 / 504 | 280 / 504 |
| Two enemies known, no shot fired, everyone deleted (42 lanes) | 115 / 117 | 111 / 117 | 267 / 513 | 234 / 513 |
| Nobody could be hurt | 9 / 9 | 9 / 9 | 21 / 36 | 23 / 36 |
| Every body, weapon and object deleted as well | 8 / 9 | 9 / 9 | 21 / 36 | 21 / 36 |
| Bodies left lying | 9 / 9 | 8 / 9 | 17 / 36 | 14 / 36 |
| The squad forgets every enemy (`forgetTarget`) | 8 / 9 | 9 / 9 | 21 / 36 | 24 / 36 |
| Walkers of a third side that had met nobody | 0 / 9 | 0 / 9 | 0 / 36 | 0 / 36 |

So it is not fire, bodies, objects, the old group, or bCombat's state. It takes a side that knew an enemy.

**What releases a place.** The first scene here is the one without a shot. All men are deleted at the end.

| What happens to the known enemies | All starts: no mod | bCombat |
| --- | ---: | ---: |
| Deleted alive | 267 / 513 | 234 / 513 |
| Deleted alive, the squad lives on for 90 s | 17 / 36 | 14 / 36 |
| Die, and a squad that knows them lives on 1 s | 16 / 36 | 15 / 36 |
| The same, 5, 15, 30 or 90 s | **0 / 144** | **0 / 144** |
| Die and their bodies are deleted within half a second, the squad lives on 15 s | 21 / 36 | 23 / 36 |
| Die 1 s after the squad was deleted, bodies stay 15 s | 21 / 36 | 20 / 36 |
| Die together with the squad, bodies stay 15 s | 20 / 36 | 18 / 36 |
| Die after the squad was deleted, but one new soldier of its side has been told of them and lives on 5 s | **0 / 36** | **0 / 36** |
| Made captive, 15 s before they are deleted | **0 / 36** | **0 / 36** |
| Moved to a side friendly to the squad's, 15 s before | 0 / 36 | 6 / 36 |
| The same, 60 s before | **0 / 36** | **0 / 36** |

A place is released when a living soldier who knows of the enemy learns that he is dead or no longer hostile. If nobody is left to learn it, it stays.

**The memory belongs to one side.** After the squad outlived its enemies its own side walked straight, while the enemies' side still avoided the squad's place (24 / 36 and 23 / 36). That also explains the one odd pilot result, the enemy side's second squad being deflected without the mod and not with it. It depends on how many of the squad died: with five or six dead it was deflected in 0 to 2 of 12 walks (5 missions), with none to three dead in 7 to 9 (5 missions). It has nothing to do with the mod.

**An enemy who moves away while known** leaves the old place in the memory for at least 90 s even though the squad lives on (30 / 72 and 24 / 72 deflected after he was put 500 m further east). In that case and in fights on the enemy's side the routes sometimes changed between the first wait and the next, so the memory may still be updated for a minute or two after a fight. After that nothing changed.

**What it is in the engine** was not confirmed. The [exposure map](suite_reliability.md#test_attack_codex-ground-spoiled-by-earlier-fights) named in the binary fits: per side, tied to places, fed by known enemies. No command reads it. *Verify.*

## How far and how long

- **Sideways.** Deflected starts were found up to 600 m either side of the old start, and none at 750, 900 or 1,050 m (0 of 252 walks in the two arms together). The enemies stood 60 to 130 m east of the start.
- **Along the route** there is no safe distance short of not crossing the place. Starts 900 m south were deflected in 42 of 42. Starts 150 or 300 m north of the old start, already level with the enemies or past them, were rarely deflected (12 of 438).
- **How much.** Planned routes left the line by up to 644 m on a 1,400 m walk. After 10 s 2,064 of 2,196 deflected men stood 10 to 39 m beside their line.
- **How long.** It does not fade. After 10, 20 and 30 minutes every planned route was the one from the start (648 of 648 walks, one mission of each arm). Thirty minutes is a lower bound.
- **Behaviour does not switch it off.** CARELESS and SAFE squads plan the same detours (CARELESS 40 / 72 without the mod and 38 / 72 with it, SAFE 37 / 72 and 36 / 72). In COMBAT the engine plans about 25 m at a time, so the first plan hides it, but after 10 s 35 of 144 men stood more than 8 m beside their line, against 0 of 72 on fresh ground.

## Resets

| Between two walks over the same ground | Routes that changed |
| --- | ---: |
| Nothing | 0 of 216 |
| Every empty group deleted | 0 of 216 |
| `deleteCenter` and `createCenter` for all sides, with no group left | 0 of 216 |
| The sides made friends for 5 s, then enemies again | 0 of 216 |
| `skipTime` 6 hours | 0 of 216 |

One mission of each arm for each. **Nothing we tried clears it once the units are gone.** It has to be done before they are deleted:

1. Create one soldier of each side away from the fight, captive, and tell him of everybody on the other side (`reveal`).
2. Kill everybody else (`allowDamage true`, `setDamage 1`). Leave the bodies.
3. Wait 10 s, then delete everything.

After this neither side's walkers were deflected (0 / 72 without the mod, 0 / 72 with it, both sides checked, with a wait of 5 s). In fights with damage where some of the squad lived, 5 s failed in 1 of 4 missions and 15 s in 0 of 3, so take 10 to 15 s. An enemy that a scene deletes alive in the middle cannot be repaired afterwards.

## For mission makers

*This is Arma's own behaviour, with or without bCombat.* When one side knows of an enemy and that enemy is deleted alive, for example by a script that despawns distant units, a garbage collector or a Zeus, the side goes on planning routes around the spot. It also happens when a squad is wiped out and nobody of its side learns what became of the enemies it had seen. AI squads that cross the area later take detours of up to about 600 m, from up to about 600 m to either side of the spot, for at least half an hour and probably for the rest of the mission. No command we tried clears it afterwards, and neither CARELESS nor `forgetTarget` helps. To avoid it, make a unit captive (`setCaptive true`) at least 15 s before deleting it, while somebody of the side that knows it is alive. An enemy who is killed and seen dead by the side leaves nothing. Checked on the flat VR map with a dedicated server only.

@@BENCH@@

## The first check, before the runs

From the logs of the earlier runs and one pilot mission of each arm:

- The squads do not turn back on contact. They leave their start on a wide detour, before anyone sees an enemy. In fresh missions every squad leader was within 2 m of his line after 10 s (362 scenes read). In the chained missions all 8 leaders of the ambush lane that were read stood 10 to 32 m beside it.
- Pilot: a second squad of the same side plans a route up to 612 m off a straight 1,400 m walk. The same happens when the first squad only knew of two enemies who never fired, when nobody was hurt, and when every body, weapon and crater was deleted. Soldiers of a side that had met nobody walk straight. The planned routes were the same after 0 s and after 7 minutes. It happens with bCombat and without any mod.
- A benchmark's trials stand side by side at the same moment. They do not repeat a scene in time, so a trial index is a place and not an order. The order that matters is that of the scenes of one mission.

## Criteria, written before the runs

Probe: [`probes/used_ground`](probes/used_ground/README.md). A walk is **deflected** when its first planned route leaves the straight line by more than 24 m. The pilot's fresh ground reached 16 m.

1. **Cause.** A leftover is *ruled out* when removing it leaves the start on the old ground, or 300 or 600 m south of it, deflected in at least 3 of 4 walks in both arms. It is *the cause* when removing it brings every walk back within 24 m in every mission of both arms. Anything between is reported as partial.
2. **Reset.** A reset between scenes *works* when after it no walk of any lane is deflected and at least 9 in 10 were at 0 or 300 m south before it, in both arms.
3. **Distance.** The effect is gone at the smallest distance from which no walk in either arm is deflected, farther ones included.
4. **Time.** Gone at the first wait after which no walk is deflected. If none, the longest wait tried is the lower bound.
5. **Benchmarks.** Chained against fresh missions of the same build at the same moment, shipped settings. A scenario is *touched* when squads or soldiers on a route are deflected in later scenes and never in fresh ones, or when a headline measure moves by more than 2.5 standard errors of the difference between missions. The first scene of a chained mission is compared as well: it has seen no fight and must not differ, or the comparison itself is off. With this many measures some will pass 2.5 by chance, so a measure alone, without deflection, is reported as *possibly touched*.

Added after the leftover panels and before the first benchmark run:

6. On fresh ground one start of the probe (lane 8, 600 m east) has a planned route 28 m off the line in both arms and every case. The limit for criteria 1 to 4 is therefore *more than 28 m*.
7. In COMBAT the engine plans about 25 m at a time, so the first route cannot show a detour. A squad leader in a benchmark also counts as deflected when he stands at least 8 m farther beside the line to his waypoint after 15 s than any leader of that scene does in fresh missions.
