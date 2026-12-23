# Ground that has seen a fight

**Question** (24 December 2026): a scene played after another scene on the same ground in one mission makes squads move differently ([how it was found](true_arma_arms.md)). What does the first scene leave behind, how far and how long does it reach, and which recorded benchmark figures does it touch?

Status: criteria written before the runs, results open.

## What was known before the runs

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
