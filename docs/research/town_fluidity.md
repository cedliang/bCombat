# Squad movement in towns: v1.25 and the combined playtest build

[Research queue](README.md) · Last updated 2026-12-22 · v1.25 `527e4d9`, master `5f6d839`, combined playtest gameplay `f65a95a` (branch tip `3266f6e`) · Fixture: [probes/town_fluidity](probes/town_fluidity/README.md) · [Map replay](https://claude.ai/artifact/RxpkYb6PcBtcDUXxdnji5W) (private to the maintainer)

## Answer

**Yes, the combined build moves less fluidly than v1.25 in towns, and its formation refresh does not close the gap there.** While a squad is in COMBAT with nobody to fight, v1.25 has four or more of six soldiers moving 21% of the time. The combined build manages 6%, master 5% and Arma without bCombat 4%. The earlier VR panel counted four or more *advancing* together, and there the refresh raised it from [12.9% to 23.4%](../workpad/prototype_review.md#movement-through-a-pause). In towns that same measure is 2.4% on master, 2.8% on the combined build and 8.9% on v1.25.

**The old unstuck routine accounts for nearly all of the difference, in both directions.** Putting it back into the combined build restores the movement (22%). It also restores squads strung out over 110 m and leaders who ignore a moved waypoint (1 of 72 turned). Taking it out of v1.25 removes both.

**The gap was only there in COMBAT.** Squads that start the same streets in AWARE cross them alike on v1.25, the combined build and plain Arma, with four or more moving about 79% of the time.

**bCombat keeps squads in COMBAT long after the enemy has gone, in v1.25 as well.** Plain Arma squads left COMBAT about 28 s after the opponents vanished. About seven in ten bCombat squads were still in it 110 s later, when the recording ended. When a test mission stopped bCombat from ordering COMBAT itself, the combined build went from 31% to 72% on the same measure, kept its spread and followed the moved waypoint better. This is the largest gain found and it does not need the old routine. Its cost in caution has not been measured.

Confidence is high for these twelve routes on a dedicated server. The results say nothing about how movement looks on a Windows client.

## What each build buys

Quiet crossing in COMBAT. Means over 12 missions of six squads per build. The interval is for combined minus v1.25.

| | No bCombat | v1.25 | Master | Combined | Combined with the old routine | Combined minus v1.25 (95%) | Routes higher : lower |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Four or more moving, % of time | 3.9 | 21.1 | 5.2 | 5.7 | 22.5 | −15.4 (−17.3 to −13.5) | 0 : 12 |
| Four or more gaining on the goal, % of time | 1.7 | 8.9 | 2.4 | 2.8 | 9.6 | −6.1 (−7.2 to −5.1) | 1 : 11 |
| Soldier time standing still, % | 73.0 | 51.3 | 71.0 | 73.2 | 50.7 | +21.9 (+18.8 to +25.1) | 12 : 0 |
| Wait to get 10 m nearer after the first order, s | 70 | 44 | 64 | 69 | 45 | +25 (+20 to +31) | 11 : 1 |
| Mean stride, m | 8.2 | 12.0 | 8.6 | 7.3 | 11.5 | −4.8 (−5.2 to −4.3) | 0 : 12 |
| Brief stops per 100 m walked | 0.4 | 0.3 | 0.7 | 2.3 | 0.5 | +2.0 (+1.8 to +2.2) | 12 : 0 |
| Mean wait, s | 21 | 10 | 19 | 26 | 10 | +16 (+12 to +21) | 12 : 0 |
| Longest near-stall, s | 40 | 14 | 35 | 49 | 15 | +35 (+26 to +44) | 12 : 0 |
| Squads with a near-stall of 60 s or more | 12 of 72 | 0 of 72 | 12 of 72 | 18 of 72 | 1 of 72 | | |
| Mean gain in 150 s, m | 56 | 115 | 62 | 54 | 114 | −60 (−69 to −52) | 0 : 12 |
| Slowest soldier's gain, m | 44 | 73 | 47 | 37 | 73 | −36 (−43 to −28) | 1 : 11 |
| Farthest soldier from the leader, m | 40 | 115 | 39 | 44 | 111 | −71 (−82 to −61) | 0 : 12 |
| **After the waypoint moves, 70 s** | | | | | | | |
| Leader heading for the new point, % | 100 | 1 | 100 | 100 | 1 | +99 (+96 to +102) | 12 : 0 |
| Soldiers 10 m or more nearer it, % | 77 | 37 | 76 | 65 | 40 | +28 (+18 to +39) | 11 : 1 |
| Slowest soldier's gain on it, m | 12 | −36 | 11 | 10 | −34 | +46 (+39 to +53) | 12 : 0 |
| Farthest soldier from the leader, m | 43 | 129 | 38 | 41 | 128 | −87 (−101 to −74) | 0 : 12 |

- **v1.25 buys** shorter waits, longer strides, twice the ground and almost no long stalls. Its slowest soldier also gets farther on average.
- **v1.25 costs** cohesion and obedience. In 26 of 72 crossings somebody was over 100 m from the squad's middle, against none on the combined build. After the edit it still has four or more moving 27% of the time, with 42% of soldiers walking toward the old point.
- **The combined build buys** a squad that stays together and turns with its orders.
- **The combined build costs** time. Its squads wait longer than master's and make nearly eight times as many brief stops as v1.25's. A quarter of them stood nearly still for a minute or more.
- **Circling** did not differ. Soldiers spent about 1.4% of the time walking in small circles on both builds.

Against master, the combined build shows no change in four or more moving (+0.5, −0.8 to +1.8). It has more brief stops (+1.6 per 100 m, +1.3 to +1.9), longer near-stalls (+13 s, +4 to +22) and less gain by the slowest soldier (−10 m, −17 to −4). Fewer soldiers followed the edit (−11 points, −22 to −1).

The same-build control had no difference whose interval excluded zero in 42 quiet-travel measures, and one in 42 contact measures (0.4 s in the time of first sight). It also shows the noise: 48.7 and 47.4 s for the longest near-stall, 65% and 61% for soldiers following the edit.

## Question and scope

Does the loss of fluidity reported in play exist in dense towns, how large is it, and what does each build give up? The earlier movement metrics came from open VR ground. Competing explanations were the removal of the old unstuck routine, some other change since v1.25, town pathfinding that affects every build, and the squad's behaviour mode.

Measurement only. No gameplay change is proposed or made. Out of scope: player-led squads, vehicles, buildings entered on purpose, casualties and client-side animation.

## Prior evidence

- [Towns, 14 December](../plans/perceived_evidence/towns.md#neochori-and-lakka) compared an earlier guarded build on constructed Neochori and Lakka routes: 178 m of gain and 23 of 30 squads split with the old routine, 74 m and none split without it. A leader retried by personal move kept the later edit in 0 of 15 trials.
- [When to refresh a follower](../plans/perceived_evidence/timing.md) found that refreshing interrupts strides and that no refresh rule fixed the worst long stalls.
- [Legacy movement recovery](unstuck_ablation.md) showed the old routine cancelling fresh orders. It could not estimate how often it helps overall.
- [Native formation behaviour](native_formation.md#temporary-leaders) showed that reissuing a leader's destination can split formation leadership.

None of these tested the combined build in a town or the behaviour mode after contact.

## Reproduction

Arma 3 Stable 2.22.154089, Linux x64 dedicated server in Docker, CBA, Altis, 12-thread host. No players and no Headless Client. Each mission is a fresh server with six AI-led squads of six, one per route, WEDGE, YELLOW, NORMAL, damage off. The twelve routes run 356 to 546 m along streets in Neochori, Lakka, Kavala, Pyrgos, Athira and Paros. Odd and even blocks alternate two sets of six, and the start is mirrored every second pair. Positions are recorded four times a second and unit state once a second.

| Scene | Script |
| --- | --- |
| Quiet travel | Starts in COMBAT with a MOVE to the far end. The live waypoint moves at 150 s, recording ends at 220 s |
| AWARE control | The same in AWARE |
| Contact | Starts in AWARE and walks into three static opponents. They are removed at 90 s, the waypoint moves at 120 s, recording ends at 200 s |

Stock settings, except that three player-distance settings are opened because no player is present. Direct Cover Hops therefore keeps each build's own default. The [kit](probes/town_fluidity/README.md#arms) lists the twelve arms. Diagnostic arms change functions inside the mission only.

```sh
K=docs/research/probes/town_fluidity; D=.hemttout/test/town
# Routes. Only needed to rebuild routes.sqf.
python3 $K/launch.py $D/survey survey --arms combined -j 1
python3 $K/routes.py $D/survey/survey-01-combined.rpt.gz
python3 $K/launch.py $D/survey sight --arms combined -j 1
python3 $K/routes.py $D/survey/survey-01-combined.rpt.gz $D/survey/sight-01-combined.rpt.gz
# Main comparison. Run it in two halves (--start 1 --blocks 8, then --start 9 --blocks 4) if a job may last only two hours.
python3 $K/launch.py $D/main travel --arms v125 master combined again v125_nohelper combined_helper combined_leader combined_neither combined_oldonly native --blocks 12 -j 5
python3 $K/launch.py $D/main contact --arms v125 master combined again v125_nohelper combined_helper combined_leader native --blocks 12 -j 5
python3 $K/launch.py $D/main aware --arms v125 combined native --blocks 4 -j 5
# COMBAT order follow-up on fresh blocks.
python3 $K/launch.py $D/follow contact --arms v125 combined v125_nocall combined_nocall native --start 13 --blocks 8 -j 3
# Scores, comparisons and descriptive tables.
for s in main follow; do python3 $K/read.py $D/$s --json $D/$s.json; python3 $K/analyse.py $D/$s.json --json $D/$s-pairs.json > $D/$s.md; done
python3 $K/orders.py $D/main travel
python3 $K/stalls.py $D/main 60
# Replay. Serve replay.html as index.html beside replay.json.
python3 $K/replay.py $D/survey/survey-01-combined.rpt.gz $K/cases.json --runs $D/main $D/follow --scores $D/main.json --out $D/replay.json
```

**Statistics.** The mission is the unit. Each interval is a 95% t interval on the paired difference within a block, pooled inside the two route sets. The route count shows how widely a result holds. There is no allowance for the number of measures, so weigh each result against the same-build control.

**Validity.** 268 of 268 missions completed: 120 quiet, 12 AWARE, 96 contact and 40 follow-up. None was rejected and no script error appeared. Nine pilot missions are not counted. The first launch was stopped early to split it into two shorter jobs, and the missions then in progress were run again. Simulated time matched wall time in every main mission, at 29.9 to 30.2 frames a second with a worst frame of 149 ms. Another developer's test servers shared the host for part of the run. Arms were shuffled inside each block, so that load is spread across builds.

**Measures.** Moving means over 1 m/s across one second, still under 0.3 m/s. A near-stall is the longest time in which the same five or more soldiers each stay within 5 m of where they stood, with the leader at least 40 m short of the goal. That is the definition used in the [earlier town study](../plans/perceived_evidence/towns.md#neochori-and-lakka).

## Results

### The old routine, swapped in and out

| Quiet crossing | Four or more moving, % | Slowest soldier's gain, m | Farthest from the leader, m | Leaders on the new point, % |
| --- | ---: | ---: | ---: | ---: |
| v1.25 | 21.1 | 73 | 115 | 1 |
| v1.25 without the old routine | 4.1 | 43 | 44 | 100 |
| Combined | 5.7 | 37 | 44 | 100 |
| Combined with the old routine | 22.5 | 73 | 111 | 1 |
| Combined with the old routine and no refresh | 22.1 | 73 | 119 | 4 |
| Combined with the old routine for leaders only | 6.5 | 49 | 154 | 6 |
| Combined with neither | 3.5 | 44 | 42 | 100 |
| No bCombat | 3.9 | 44 | 40 | 100 |

The routine works by giving a stopped soldier who leads his own formation a personal move, or a follow order onto a nearby squadmate. Limiting it to squad leaders sends the leader ahead alone. It shortens stalls (25 s against 49 s) without getting four men moving, and gives the widest spread of all.

Removing the refresh from the combined build cuts brief stops from 2.3 to 0.3 per 100 m and lengthens strides from 7.3 to 8.5 m. The slowest soldier gets 7 m farther (+1 to +12). Four or more moving falls by 2.2 points (−3.3 to −1.2). In these streets the refresh costs about as much as it gives.

### What followed each order

Descriptive, from the 120 quiet missions. Orders go to soldiers who already met a routine's conditions, so these rows are not a controlled comparison.

- A personal move to a leader who was standing still: 60 to 73% had gone 3 m within six seconds. Leaders left alone while still: 12 to 15% on master, the combined build and plain Arma.
- A formation refresh to a follower who was standing still: 36 to 37% had gone 3 m on the combined build. Plain Arma followers left alone: 24%.
- A formation refresh to a follower who was already walking: 75 to 78% dropped below 0.3 m/s within 1.5 s. Walking followers without an order: 43 to 44% on plain Arma and on the combined build with neither routine.

### What held squads in the longest stalls

In every near-stall of a minute or more on the combined build (18 of 72 squads, and 18 of 72 in its repeat), the leader stayed in place with a live MOVE to a point over 40 m away. In nearly all of that time at least one follower was more than 8 m from his place. Recovery orders kept arriving, 13 to 16 a minute, all to followers. Only between a fifth and a third of these stalls ended before the waypoint moved. Plain Arma showed the same picture without any orders (12 of 72).

### Where it is worst

Every route favours v1.25 on four or more moving. On the combined build and its repeat, minute-long near-stalls were most common in northern Pyrgos (7 of 12 squads), northern Kavala (6 of 12) and southern Paros (5 of 12). None occurred in Athira's southern route or southern Kavala. v1.25 had none anywhere.

### Contact

| | v1.25 | Combined | Combined minus v1.25 (95%) | Routes higher : lower |
| --- | ---: | ---: | ---: | ---: |
| **During contact** | | | | |
| Four or more moving, % of time | 26.0 | 24.3 | −1.6 (−5.2 to +1.9) | 4 : 8 |
| Still and firing, % | 6.2 | 5.8 | −0.4 (−2.0 to +1.2) | 6 : 6 |
| Still, sheltered, no view, % | 29.7 | 34.1 | +4.4 (+1.6 to +7.2) | 9 : 3 |
| Soldier time exposed, % | 25.9 | 24.5 | −1.5 (−4.3 to +1.4) | 5 : 7 |
| Shots per soldier | 5.5 | 5.4 | −0.1 (−2.6 to +2.4) | 7 : 5 |
| **After the opponents go** | | | | |
| Soldiers going again within 30 s, % | 72 | 55 | −18 (−24 to −12) | 1 : 11 |
| Four or more moving, % of time | 37.5 | 26.7 | −11 (−20 to −1) | 1 : 11 |
| Soldier time standing still, % | 39.8 | 52.4 | +13 (+7 to +18) | 11 : 1 |
| **After the waypoint moves** | | | | |
| Leader heading for the new point, % | 24 | 100 | +76 (+64 to +89) | 12 : 0 |
| Soldiers 10 m or more nearer it, % | 60 | 73 | +13 (+5 to +21) | 8 : 4 |
| Slowest soldier's gain on it, m | −26 | 36 | +62 (+39 to +84) | 9 : 3 |
| Farthest soldier from the leader, m | 143 | 68 | −76 (−102 to −49) | 0 : 12 |

While opponents were present the two builds moved, fired and exposed themselves about equally. Stationary soldiers were mostly sheltered without a view: 34% of soldier time on the combined build, against 6% still and firing. The difference returns once the opponents are gone.

The old routine explains less here. Without it v1.25 still lost two thirds of its leaders' edits (35% turned) and kept a 131 m spread. Something else in v1.25 also takes leaders off the waypoint after contact. This study did not isolate it.

One side observation: without bCombat, soldiers were exposed 53% of the time and fired about 43 shots each. Against static targets in a scene without damage this says little about which is better.

### How long squads stay in COMBAT

| After the opponents go | v1.25 | Combined | Combined, no COMBAT order | v1.25, no COMBAT order | No bCombat |
| --- | ---: | ---: | ---: | ---: | ---: |
| Squads out of COMBAT within 110 s, % | 31 | 35 | 100 | 100 | 100 |
| Four or more moving, % of time | 44.7 | 30.8 | 72.3 | 80.5 | 66.6 |
| Soldier time standing still, % | 36 | 49 | 21 | 15 | 26 |
| Soldiers 10 m or more nearer the moved waypoint, % | 54 | 85 | 98 | 57 | 94 |
| Slowest soldier's gain on it, m | −38 | 43 | 123 | −49 | 120 |
| Farthest soldier from the leader, m | 162 | 78 | 85 | 202 | 75 |

Forty fresh missions on blocks that played no part in forming the idea. The main contact runs gave the same picture: 25% of v1.25 squads, 28% on master and 28% on the combined build left COMBAT within 110 s, against all 72 without bCombat.

Removing the order raised four or more moving on the combined build by 41 points (+31 to +51). The slowest soldier gained 80 m more on the moved waypoint (+63 to +97). Spread did not clearly change (+7 m, −15 to +29). During contact nothing clearly changed: exposure +0.8 points (−4.5 to +6.1), shots +2.4 (−0.1 to +4.9).

By reading: `bcombat_fnc_danger` calls `setBehaviour "COMBAT"` on the group when it is not already in COMBAT or STEALTH. [Command ownership](../command_ownership.md) lists that change as not restored, by design. The code is the same in v1.25, master and the combined build.

The follow-up logged each such order, and it separates the squads almost perfectly. On v1.25 and the combined build together, 0 of 61 squads that got the order before the opponents went left COMBAT, against 32 of 35 squads that did not get it. When the game's own AUTOCOMBAT switches the squad first, bCombat's function does nothing and the squad settles by itself.

### AWARE control

Four missions per build, quiet streets, squads starting in AWARE. Four or more moved 79% of the time on v1.25 and the combined build and 80% on plain Arma. The mean gain was 343 m on all three, so most squads finished the route within 150 s. No near-stall lasted five seconds and every leader turned with the waypoint. No recovery order was issued on any build.

## The replay

The [replay](https://claude.ai/artifact/RxpkYb6PcBtcDUXxdnji5W) puts builds side by side on the street map. Cases were picked by rule, not by eye.

| Case | Rule | What it shows |
| --- | --- | --- |
| Typical crossing, western Neochori | The crossing whose three squads lie closest to their builds' medians on four or more moving, standing still, mean and slowest gain, longest near-stall, spread, soldiers following the edit and slowest gain after it | v1.25 gets farther, the combined build stays together and turns |
| Longest stall, northern Kavala | Longest near-stall on the combined build | 149 s without progress, then all six follow the edit |
| Good average, man left behind, northern Lakka | v1.25 squad with the widest gap between its mean and its slowest soldier | 137 m of mean gain with one soldier still at the start. The combined squad barely leaves either |
| After a fight, eastern Paros | Contact crossing closest to the medians with the COMBAT order removed | Two squads creep on in COMBAT, the third walks off in AWARE |

## Implications

**Measured.** The gap, the swap results, the mode results and the intervals above.

**Interpretation.** In COMBAT the game moves a squad in bounds, and in narrow streets the leader often waits for a follower who cannot reach his place. The old routine broke that wait by taking soldiers out of the formation. That is why it is quick, and also why it strings squads out and loses edits. The refresh leaves the formation intact but speaks only to followers, while the longest stalls have a waiting leader. This fits the swaps above. It has not been traced inside the engine.

**What it means for the choice.** Restoring the old routine and keeping the refresh are two points on one trade between pace and cohesion. The mode result suggests a way to gain pace without that trade: let the squad leave COMBAT when a fight is over. It should help every build. It would not help a squad that has good reason to stay in COMBAT, where the leader's wait remains.

**Limits**

- A dedicated server records positions. It cannot show animation, client frame rate, interpolation or how a pause feels to a player.
- The original playtest coordinates were not preserved, so these are constructed streets in the same towns.
- The quiet scene puts squads in COMBAT by script. How often ordinary play leaves a squad there without an enemy near is not measured, only that it is common after these fights.
- Opponents stood still, could not be hurt and vanished at once. Lingering fire, a second contact or a wounded squad could all justify staying in COMBAT. AWARE squads are less careful, and nothing here measures what that costs when the enemy returns.
- Progress is straight-line distance to the waypoint. Progress along the street route gives the same picture (130 m on v1.25, 52 m on the combined build).
- The COMBAT order idea came from looking at the first contact runs. It was then tested on fresh blocks of the same twelve routes, not on new routes.

**Next step.** Compare the combined build with and without a way out of COMBAT when the enemy comes back or keeps firing from a distance, then playtest it in Neochori. If squads still wait too long inside a real fight, look at the waiting leader rather than refreshing followers more often. This bears on [movement fluidity](../decision_roadmap.md#movement-fluidity) and on the `danger` entry in [command ownership](../command_ownership.md). Both are left to the coordinator.
