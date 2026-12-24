# Ground that has seen a fight

**Question** (24 December 2026): a scene played after another scene on the same ground in one mission makes squads move differently ([how it was found](true_arma_arms.md#a-trap-for-benchmark-authors-ground-that-has-seen-a-fight)). What does the first scene leave behind, how far and how long does it reach, and which recorded benchmark figures does it touch?

**Answer.** Arma itself remembers the enemies. An enemy who is deleted alive stays in his opponents' side memory for the rest of the mission, and that side plans its routes up to about 600 m around the empty spot. It is the same with bCombat and without any mod. Nothing we tried clears it once the units are gone, but a reset before the deletion does ([resets](#resets)).

On master's exposed benchmarks the effect is small. One of 25 later scenes had squad routes bent by it, `bench_launch_repeat/renewed_isolated` (9 of 24 leaders). Two more differences came from the first seconds of a mission and not from the ground, and `bench_opening` is changed a little by the scene before it. No merged decision that we found needs to be reopened ([list](#recorded-decisions)). The benchmark reader now says whether scenes shared a mission and refuses to pool the two kinds.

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

**The memory belongs to one side.** After the squad outlived its enemies its own side walked straight, while the enemies' side still avoided the squad's place (24 / 36 and 23 / 36). That also explains the one odd pilot result, the enemy side's second squad being deflected without the mod and not with it. It depends on how many of the squad died: with five or six dead it was deflected in 0 to 2 of 12 walks (6 missions), with none to three dead in 7 to 9 (4 missions). It has nothing to do with the mod.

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

## Benchmarks: chained against fresh missions

Build `956b3c3`, shipped settings, all arms at the same moment, the nine benchmarks whose squads walk or meet on shared ground plus `bench_opening`. A chained mission runs a benchmark's scenes in order, as `ab` does. A fresh one runs one scene. 8 missions of each arm and scene, 12 or 13 for cover route, opening and waypoint. All 491 missions counted passed.

| Benchmark, later scenes | Leaders on a bent route: fresh | chained | Measures beyond 2.5 standard errors | Verdict |
| --- | ---: | ---: | --- | --- |
| `launch_repeat/renewed_isolated` | 0 / 24 | **9 / 24** | advance 37.0 → 44.6 m | **Touched.** Routes left the line by up to 164 m, against 36 m. All soldiers took the turn in both arms |
| `launch_repeat/renewed_route` | 0 / 72 | 0 / 72 | screen +0.14 | Possibly |
| `waypoint/route_established` | 0 / 24 | 0 / 24 | men on the scouts' side 2.0 → 0.5, members 16 m further east | Mission age, not ground |
| `cover_route/turn_after_cover` | none | none | turn after 17.3 → 16.9 s, least gain +3.6 m | Mission age, not ground |
| `opening/opening_recovery` | none | none | offer 14.4 → 13.4 s, arrival 4.9 → 3.6 s, open 0.45 → 0.49 | Changed by the scene before |
| `opening/opening_attack` | none | none | standing still in the open 0.32 → 0.39, `ATTACK` 0.36 → 0.25 | Changed by the scene before |
| `steady_travel/travel_ambush` | 0 / 16 | 0 / 16 | walks of 8 s or more 0.08 → 0.17 | Possibly |
| `steady_travel/travel_member` | none | none | walk 5.6 → 5.4 s, exposed 4.7 → 4.6 s | Possibly |
| `steady_travel`: wall, known | none | none | none | No |
| `advance`: limited, full, normal with damage | 0 / 24 | 0 / 26 | 5 of 44, e.g. cover released 2.4 → 1.4 times | Possibly |
| `attack`: red with damage, heavy | none | none | 1 of 41 | Possibly (heavy) |
| `contact`: vanilla, duel | none | none | 1 of 36 | Possibly (vanilla) |
| `lull`: four scenes | none | none | 3 of 197 | No more than chance |
| `night`: three scenes | 0 / 72 | 0 / 72 | none | No |
| `waypoint/route_silent` | 0 / 24 | 0 / 24 | none | No |

"None" under the leaders means that no leader there had a planned route of 60 m or more. The leaders' positions after 15 s agree with the routes. One of the 24 in `renewed_isolated` stood aside, and no other later scene had one.

**The comparison itself holds.** In the first scenes, which had seen no fight, 2 of 156 measures passed the limit. In later scenes 29 of 435 did, and 14 of those are in four scenes: both opening scenes, `route_established` and `turn_after_cover`.

**A mission's first seconds are different.** `route_established` behaves the same after an earlier scene as after a quiet wait on fresh ground, and 5 s of waiting is enough (4 missions each at 5, 10, 20 and 40 s: 0.1 to 0.3 men on the scouts' side against 2.0). `turn_after_cover` moved by −1.1 s after 10 quiet seconds, more than by chaining. So a fresh mission is not automatically the truer one. What the engine does in those seconds was not looked into.

**The opening scenes** are not explained. A quiet minute changed neither the offer, arrival and open share of the recovery scene nor the `ATTACK` share (4 missions), so those come from the earlier scene. For the time standing in the open the quiet minute gave +0.05 ±0.02 and does not decide it.

**The reset** (arm `reset`, 2 to 4 missions) did not help `renewed_isolated`: 4 of 12 leaders were still on a bent route. The benchmark deletes one live enemy for each soldier 11 s into every scene, which no reset at the end can repair. With two missions the other scenes of this arm say little. It also raised the shot count in all four `bench_night` scenes, the first included, which was not looked into.

**Only read, not measured:** the other benchmarks in the [exposure list](true_arma_arms.md#a-trap-for-benchmark-authors-ground-that-has-seen-a-fight), where one or a few soldiers have a set task. `bench_edge_response`, `bench_lean`, `bench_opening`, `bench_launch_repeat` and `bench_steady_travel` delete a live enemy during a scene.

### Do a scene's own trials touch each other?

Not in time. The trials of a scene stand side by side and run at the same moment, so none walks over ground another has finished with. Two neighbours less than about 600 m apart whose sides know each other's enemies can still bend each other's routes during the scene. That happens in every arm and in fresh missions as well. No fresh scene here showed it.

## Recorded decisions

`plan.json` of every archived run lists the scenes of each mission, so old runs could be checked. Both builds of a comparison always had the same chain, so what an earlier scene leaves is common to both sides. A conclusion is at risk only where the effect is as large as the difference it rests on.

| Decision | Record | How it ran | Could it change? |
| --- | --- | --- | --- |
| 24 against 24 panels | [teamfight benchmarks](../plans/teamfight_benchmarks.md), [larger fights](larger_fights_baseline.md) | `--fresh-missions`: 124 of 127 archived runs. The other three are cited nowhere | No |
| Long strides | [plan](../plans/long_strides.md), [study](combat_strides.md) | Its own study, one scene in each fresh mission | No. Its contact scene deletes live opponents after 90 s and then sends the squads on, so progress *after* contact may be too low, in both arms alike |
| Cover policy | [plan](../plans/cover_policy.md) | 47 of 48 runs with one scene in each mission, the other on its own benchmark | No |
| Steady travel | [plan](../plans/steady_travel.md) | Chained, the ambush last | No. Walks given up fell from 21% to none and arrivals rose from 73% to 98%. Chaining bent no route and moved slow walks by 9 points, in both builds |
| Cover launch | [plan](../plans/cover_launch_integrity.md) | 19 of 28 runs found were chained, 23 cited runs are lost | Unlikely. `renewed_isolated` is the touched scene, but what was judged is whether the soldier took the turn, and all did in both arms. Distances in that scene should not be quoted |
| Edge response, fire pauses, peek ownership | [edge](../plans/cover_edge_response.md), [pauses](../plans/fire_pause_ownership.md), [peek](../plans/peek_ownership.md) | Mostly chained, with opening scenes | Unlikely. The opening scenes move by about 1 s and 4 to 11 points. A difference of that size between two *runs* would mean nothing, between two builds of one run it still does |
| `ATTACK` authority, cover cohesion, halt cover, fighting from cover, framework guards, voluntary moves | their plans | Mostly chained | Unlikely. Advance and attack scenes had no bent route and a few small shifts |

This is a reading of the records against the table above. No old comparison was run again.

## What changed in the tools

- `analyze_benchmarks.py` states for every run whether its missions were fresh or chained, and how many scene runs came after another scene. It takes this from `plan.json`, so it works for old runs too.
- It refuses to pool a chained run with a fresh one or to use one as the other's noise. `teamfight_analysis.py` refuses as well.
- `ab` itself was unchanged and still chained when this was written. **Since 24 December 2026 it runs every scene in a fresh mission**, on the maintainer's decision, and `--chained` gives the old behaviour.

A count of bent routes in every benchmark was not added. [`routes.sqf`](probes/used_ground/routes.sqf) does it for a run of the probe and could move into the harness.

## Question for the maintainer

**Should `ab` run every scene in a fresh mission by default?** Estimated from the timing of 2,372 server launches, for all benchmarks but the 24 against 24 fights:

| | Chained | Fresh |
| --- | ---: | ---: |
| One repeat, `-j 8` | 30 min | 41 min |
| Three repeats, `-j 8` | 90 min | 123 min |
| One repeat, `-j 4` | 60 min | 82 min |
| The ten measured here, four repeats, `-j 8` | 37 min | 44 min |
| `bench_steady_travel` alone, five repeats, `-j 8` | 6 min | 5 min |

*Recommendation: yes, together with 10 quiet seconds before the first scene of a mission.* It costs about a third more on a full set and next to nothing on a single benchmark, and it removes the effect without anyone having to remember it. The wait adds about 4 min to a full repeat at `-j 8` (205 scenes) and keeps a scene away from the mission's odd first seconds. That 10 s is enough was checked for one scene only. Until then use `--fresh-missions` for any scene in which a squad walks after contact. A change of default means that new runs cannot be pooled with old chained ones. A reset between chained scenes costs about the same time as a fresh mission and does less, so it is not worth building for benchmarks.

## The test suite

The suite's cleanup (`BCT_cleanup`) deletes its soldiers alive, so its missions must leave the same memory behind. *Inferred.* `test_attack_codex` is a likely victim: it fails after tests that fought on or near its ground, with the mod switched off too, and passes when moved away ([record](suite_reliability.md)). In a full run on this branch it failed as the tenth test, after three tests that had used the same 250 m cells, and then passed 4 of 4 without them. That its missing `ATTACK` comes from this memory was not tested.

The reset could run inside `BCT_cleanup`, at about 10 s for each cleanup that had two hostile sides. It would not cover enemies a test deletes midway, and was not tried in the suite. Moving a test more than 750 m from its neighbours is cheaper.

## Limits

One engine build, one build of the mod, the flat VR map, dedicated servers, no Headless Client in the probe or the benchmarks. On a map with roads and buildings the detours may look different. Two benchmark runs were stopped by a time limit and their logs lost. The first was replaced by smaller runs, the second left out because every scene already had 8 missions of each arm.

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
