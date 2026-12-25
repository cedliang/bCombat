# The last metre of a walk to cover

**Status:** [adopted](body_adoption.md) after the maintainer watched it: the mod does this by default and the dev switch is gone. Before that it was built and measured behind `bcombat_dev_body` and on inside it for play (`bcombat_cover_walk_past = true`) by the maintainer's choice of 26 December 2026: it does what it is for and narrowly missed two of its limits ([the choice](#for-the-maintainer)). Follows [where a hop leaves the soldier](landing_of_hops.md), which found that a soldier who *walks* to his cover (`doMove`, no hop) ends in the open far more often than one who hops.

## In short

- **The fault is confirmed.** bCombat stops a walking soldier 0.90 m before the spot, and he never closes the rest. The middle is still open in 57% after five seconds.
- **The one condition that was proposed does not mend it.** Arma ends its own `doMove` 0.5 to 1.0 m before the goal, so without bCombat's STOP he stands in the same place.
- **Ordering him on does not work under fire.** A second `doMove` in the last one or two metres is lost or brings him to a stand in four walks of ten.
- **What works is a goal behind the spot from the start,** and a STOP once the cover hides him. A second after the hold a shoulder was open in 80% before and in none of 68 after. The hold comes 0.4 s later.
- **What it costs is not settled.** Hits in 20 s −0.22 [−0.66, +0.22], deaths after 20 s the same. On the last metre he is out for 0.4 s more: 17% against 11% were dead after 2 s, and 7% against 1% were alive without a hold. Each may be 5 points higher by the rule written first, and they are 5.4 and 6.0.

## What stops him

[walk_watch.sqf](../research/probes/moving_start/fights/walk_watch.sqf) records the last 3 m of every walk ten times a second, the frame in which bCombat gives its STOP, and the 10 s after it. 24 ambush missions, dev feature off, 90 walks that end within a metre of the spot and hold.

- **bCombat's own arrival test stops him, on the way.** In 83 of the 90 Arma's MOVE still ran as the STOP was given, 0.90 m before the spot, at 1.4 m/s. Within a metre he counts as arrived whether the cover hides him or not. In five Arma had ended the move, in two an engine ATTACK lay over it.
- **He never closes the rest.** He glides 0.07 m (median) and stays: 0.73 m short a second later, 0.66 m after nine.
- **So he stays in the open.** The middle is open in 72% at the STOP, 61% a second later and 57% after five. The spot is hidden in all 90. Of the 65 who were open, 12 were ever hidden in the 10 s that follow.
- **Farther than a metre** he counts as arrived once the cover hides his middle. Those 57 are open in 2% at the STOP. A shoulder is open in 70% then and 21% a second later, because they come in faster and glide 0.3 m. They are left as they are.

## Waiting for him does not help

**Arma ends the move itself up to a metre before its goal.** Plain Arma, [walk_end.sqf](../research/probes/moving_start/start/walk_end.sqf), soldiers sent 5 to 9 m by `doMove`:

- The MOVE ends 0.5 to 1.0 m before the point, and most then rest 0.4 to 0.8 m short. So the condition as it was proposed, not to accept him within a metre while he is open, would only have him stopped by Arma in place of bCombat.
- **A new `doMove` given in that last metre to a point less than 1.8 m from him ends at once.** One to 0.4, 0.6 or 0.8 m past the spot changed little.
- **The length of the move changes nothing** ([short_move.sqf](../research/probes/moving_start/start/short_move.sqf), 156 moves of 1.9 to 6 m, from rest or given on the way): the MOVE ends at 1.0 m from the goal or nearer in every one.
- **One to 1.2 m past the spot carries him there.** 60 of 60 passed the spot, and Arma ended the move 0.2 to 0.8 m behind it.
- **A `doFollow` in that metre looks like an end of the move:** the command is gone, as after an arrival. But Arma ends its own move only within a metre of the goal. Gone while he is farther off, somebody took it.

## First build: ordered on at one metre

A soldier who came within a metre of the spot by `doMove`, was open there and whose spot was hidden was given a second `doMove` to 1.2 m past it (commit `b7b5f50e`). It failed. What stands now is [further down](#what-is-built).

### Criteria, written before the panel

First look, 12 missions, 19 walks: a second after the hold a shoulder open in 7 of 9 who stopped and 0 of 7 who were sent on, 0.7 s from the last metre to the hold. The arms work and nothing else can be read from it.

**Panel:** 120 fresh ambush missions, a third each of the halted squad at 80 and 40 m and the walking squad at 80 m. The dev feature is on in every squad, the part in every second one. **Only the walks in which the mod says "go on" are compared,** asked in both arms, as with the last stride of the hop. 1.6 a mission, about 190. The size is fixed. Intervals 95%, whole squads drawn.

- **It does its job if** the share with a shoulder open a second after the hold falls by at least half.
- **It stays behind the switch if** it does its job, he holds on average at most 1.5 s later, the share who never hold is at most 10 points higher, hits in 20 s are not higher with an interval above zero, and dead after 20 s are at most 10 points higher.
- **It is a gain in fights only if** hits in 20 s are lower with an interval below zero and dead after 20 s are not higher.
- **It goes out if** a condition for staying fails, or if he fires fewer rounds in 20 s with an interval below zero and hits are not lower.
- Both hold and hits count from the moment the mod is asked. The middle, the enemies who see him and the metres past the spot are reported beside them.

**One block of 24 against 24:** 48 missions, both villages and broken ground, every squad draws its arm. Squads of one fight meet the same enemies, so a man saved in one could in principle change another's hits. With about one such walk a fight that is far below what can be seen. The open share must fall by half there too. Hits are reported and decide nothing: some 50 walks are too few.

### The panel: it fails one of its conditions

120 ambush missions, addon `b7b5f50e`, 235 walks asked, 119 in squads without the part and 116 with it.

| | Stops, 119 | Is sent on, 116 | Difference |
| --- | ---: | ---: | ---: |
| a shoulder open at the hold | 1.00 | 0.33 | −0.67 [−0.76, −0.58] |
| a shoulder open a second later | 0.84 | 0.29 | −0.54 [−0.65, −0.42] |
| the middle open at the hold | 0.80 | 0.23 | −0.56 [−0.67, −0.45] |
| the middle open a second later | 0.67 | 0.21 | −0.46 [−0.58, −0.34] |
| an enemy who knows him sees 0.6 m a second later | 0.54 | 0.15 | −0.38 [−0.50, −0.26] |
| hits in 20 s | 1.72 | 1.25 | −0.47 [−0.93, −0.02] |
| dead after 20 s | 50% | 40% | −10 [−23, +3] |
| rounds in 20 s | 6.46 | 6.40 | −0.06 [−2.22, +2.03] |
| seconds from the request to the hold | 3.61 | 4.42 | +0.81 [+0.23, +1.40] |
| **never hold** | **0%** | **19%** | **+19 [+12, +26]** |

The share who never hold was allowed to be 10 points higher and is 19. By the rule this build goes out, whatever the hits say.

**Why, looked at afterwards.** Of the 22 who never held, 8 died on the way, 0.1 to 1.1 s after the question. In the other squads nobody can: there the hold follows within 0.02 s. One slid 1.51 m past the spot and no longer counted as arrived. **13 lost the order:** the command was gone 0.03 to 0.8 s after it was given, still 2 m from the goal, and bCombat took that for somebody else's order and gave the walk up. Nobody else gives orders in this mission. And of the 31 who held in the open 29 had *stopped walking* as the order came and stood, mostly until the bound of 1 s ran out.

Both have one cause: at 1 m Arma is already ending the old move, and an order given into that is lost or leaves him standing. The lanes had not shown it because nobody shot at those soldiers. Of the 74 who did not stand, 54 ended hidden.

## Two trials of a repair

**First trial: the second order comes 2 m before the spot,** while he still walks. Rule written first: 24 ambush missions, everybody sent on, against the 116 above. It goes to a fresh panel if at most 5% lose the order (11% above) and at most 17% of those who hold do so with a shoulder open (33% above). Lost orders fell to 1 of 58. But 9 of 31 still held in the open, 29%, and 29 of the 58 stood for long after the order. So a new `doMove` costs a walker under fire his step wherever it comes, not only at the end. **Failed, taken out.**

**So no second order.** Arma is told to walk past the spot *from the start*, and bCombat stops him when he is hidden. The goal of the one `doMove` that is given anyway lies 1.2 m behind the spot where the straight way would end in the open. Nothing is ordered in the last metres, so nothing can be lost there or bring him to a stand.

**Second trial, rule written first, the same as above:** 24 ambush missions, fresh numbers, everybody sent past the spot. Counted are those who come within a metre while still open, as in the first panel. At most 5% of them lose the order and at most 17% of those who hold do so with a shoulder open. Otherwise the line ends here.

24 missions, 28 walks came within a metre while open. One of 28 lost the order (3.6%), four of the 24 who held did so with a shoulder open (17%), three died on the way. The hold came 0.43 s after that moment (median). **Passed,** the second condition only just.

## Second panel, rule written first

120 fresh ambush missions in the same three scenes, the part in every second squad. Two counts, both read from outside and alike in both arms ([walk_arms.sqf](../research/probes/moving_start/fights/walk_arms.sqf)):

- **The last metre:** from the first frame in which he is within a metre of the spot, open, and still walks by Arma's MOVE. About 300 are expected from four missions run to try the script. The rule is about these.
- **Every walk:** from the `doMove`, whatever becomes of it. Most of these end in a hop or in cover anyway, so this count can show harm but hardly a gain.

Changed from the first rule, before the run: "never holds" is split. In the squads without the part the hold begins at once, so nobody can die before it and every death on the way counted against the part. Now deaths are compared after the same 2 s in both arms, and missing holds are counted among the living.

- **It does its job if** the share with a shoulder open a second after the hold falls by at least half.
- **It stays behind the switch if** it does its job, the hold comes on average at most 1.5 s later, at most 5 points more are dead after 2 s, at most 5 points more are alive then without a hold, hits in 20 s are not higher with an interval above zero in either count, and dead after 20 s are at most 10 points higher.
- **It is a gain in fights only if** hits in 20 s from the last metre are lower with an interval below zero and dead after 20 s are not higher.
- **It goes out if** a condition for staying fails, or if he fires fewer rounds in 20 s with an interval below zero and hits are not lower.

**One block of 24 against 24** as before, 48 missions, every squad draws its arm: the open share at the hold must fall by half, and hits decide nothing.

### Result

Addon `eded3dee`, 120 of 120 missions healthy. 174 walks came within a metre while open, 1,460 requests were given a walk past the spot or would have been. Fewer than the 300 expected.

| The last metre | To the spot, 90 | Past it, 84 | Difference |
| --- | ---: | ---: | ---: |
| a shoulder open at the hold | 0.99 | 0.00 | −0.99 [−1.00, −0.96] |
| a shoulder open a second later | 0.80 | 0.00 | −0.80 [−0.88, −0.72] |
| the middle open at the hold | 0.66 | 0.00 | −0.66 [−0.76, −0.55] |
| the middle open a second later | 0.48 | 0.00 | −0.48 [−0.60, −0.36] |
| an enemy who knows him sees 0.6 m, at the hold | 0.59 | 0.00 | −0.59 [−0.69, −0.48] |
| the same a second later | 0.47 | 0.00 | −0.47 [−0.57, −0.37] |
| hits in 20 s | 1.04 | 0.82 | −0.22 [−0.66, +0.22] |
| dead after 20 s | 35% | 36% | 0 [−15, +15] |
| rounds in 20 s | 5.25 | 6.08 | +0.83 [−1.61, +3.23] |
| **dead after 2 s** | 11.2% | 16.7% | **+5.4** [−5, +15] |
| **alive after 2 s, but no hold** | 1.1% | 7.1% | **+6.0** [0, +12] |
| seconds from the last metre to the hold | 0.11 | 0.54 | +0.43 [+0.36, +0.50] |
| seconds from the request to the hold | 4.38 | 4.65 | +0.27 [−0.34, +0.87] |
| metres past the spot at the hold | −0.58 | −0.07 | +0.51 [+0.39, +0.62] |

| Every walk | To the spot, 749 | Past it, 711 | Difference |
| --- | ---: | ---: | ---: |
| a shoulder open a second after the hold | 0.23 | 0.04 | −0.20 [−0.25, −0.15] |
| hits in 20 s | 1.74 | 1.82 | +0.08 [−0.11, +0.27] |
| dead after 20 s | 51% | 53% | +2 [−4, +8] |
| rounds in 20 s | 4.36 | 4.28 | −0.08 [−0.83, +0.69] |
| no hold | 53% | 55% | +1 [−5, +7] |

- **It does its job:** met. He stops *because* the cover hides him, so the open share falls to nothing almost by construction. The enemies who see him are counted by Arma's own line of sight and say the same.
- **It stays behind the switch if:** the hold 0.27 s later, met. Hits not higher, met in both counts. Dead after 20 s, met. **Dead after 2 s, 5.4 points for at most 5, missed. Alive without a hold, 6.0 points for at most 5, missed.**
- **A gain in fights:** not shown.
- **So by the rule it goes out.** It was switched off inside the dev feature, until the maintainer [chose](#for-the-maintainer) to have it on.

Looked at afterwards:

- The two misses are 14 of 84 against 10 of 89 dead, and 6 of 84 against 1 of 89 without a hold. One man fewer in each and both limits hold. With 85 walks in each arm a limit of 5 points could not be judged either way. That was my mistake in writing the rule.
- Four of the six without a hold lost their command 0.14 to 0.26 s into the last metre, 1.6 m or more from the goal. By the lanes that is no end of Arma's. Walks to the spot lose theirs too: over whole requests 5 past the spot and 8 to it. On the last metre bCombat used to hold him before it could happen. Of the other two one ended as *new order* and one as *order replaced*.
- Of the requests with such a walk, 292 of 1,852 end as *order replaced*, alike in both arms, although nothing in the mission gives orders. Not part of this work, see the handoff.
- In the second trial three of four who stopped in the open had just been let go by a hop that ended early (*wounded*, *blocked*), and stood while the new `doMove` started. The panel had none.

**24 against 24,** 48 missions: 12 and 11 walks on the last metre, half a fight. A shoulder open a second after the hold 91% against 27%, −64 points [−92, −30]: more than half, met. Hits in 20 s 0.42 against 1.00, +0.58 [−0.83, +2.14], two dead in each arm. Too few to say anything, as written before.

## What is built

As bCombat gives the `doMove` of a reaction to fire (`bcombat_fnc_cover_travel`), it asks `bcombat_fnc_cover_walk_goal` whether the straight way would end in the open: 0.9 m before the spot a shoulder open to the threat his cover was chosen for, at the spot and 0.6 m past it both hidden, and the ground there free. Then the goal of that same `doMove` lies 1.2 m past the spot, at least 1.85 m from him.

- **The stop.** Farther than a metre from the spot nothing changes. Within it he has arrived once both shoulders are hidden. Otherwise he walks on until they are, by the same STOP and into the same hold.
- **The bound, so that he cannot hang short of a spot.** He also stops and holds where he is when he has come no 0.2 m nearer to the goal for 1 s, 2 s after he came within the metre, or when Arma has ended the move.
- **Orders.** All checks of the walk go on on every pass. A MOVE elsewhere, a STOP, a lock or a changed waypoint ends it as before. A command that is gone while he is more than 1.05 m from the goal counts as an order: the walk is given up and bCombat gives no command. Nearer than that a `doFollow` cannot be told from the end of the move, and he holds, as he does today within a metre of the spot.
- **Not:** voluntary walks, contact, a `moveTo` under an engine ATTACK, hops.
- **Cost:** once a `doMove` at most six rays along the cover, and if they pass, the obstacles within 3 m and the ground past the spot. In the last metre two rays on every frame for half a second.
- **Changed after the panel:** it had looked every 0.1 s and drawn that line at 1.3 m. The test then took a `doFollow` for the end of the move in 2 of 10 runs, because a running man had come nearer in between. Now it looks on every frame. 12 more missions with it, 35 walks: a shoulder open at the hold in none of 14 sent past and in all of 17 others, the hold 0.46 s later.
- `bcombat_cover_walk_past` takes the part in and out. With the dev feature off the question is answered with no before any ray.

## For the maintainer

**Decided on 26 December 2026: on, for play.** The variable stays, so that the two can be compared: `bcombat_cover_walk_past = false` in the debug console, where the AI runs. What was asked: whether the walk past the spot is on inside the dev feature for the playtest of the arrival.

- **Off.** The rule says so, and fights show no fewer hits.
- **On,** by `bcombat_cover_walk_past = true;` in `lib/hop.sqf`, one word. What one would see is a soldier who kneels behind the end of the wall instead of beside it, about one walk and a half in an ambush mission and one in two fights of 24 against 24.
- **Recommended: on, for playing only.** This is a matter of how it looks as much as of hits, the two misses are one man each, and nothing measured over 20 s is worse. *A judgement, not a result.* A panel that could settle the 5 points needs about 500 missions.

## Tests and handoff

- `test_walk_arrival` (with the part on): who is sent past the spot and where to; walks of six lengths along a barrier with the part off and on; `doMove`, `doStop` and `doFollow` in the last metre win within 0.6 s; a soldier whom nothing hides and one who gets no nearer hold all the same.
- `test_screened_stop` no longer demands that one of the six crouched runs without the part ends in the open. By chance none does, and that failed 1 run in 10.
- **Checks** on `6d4d1566`, the last commit with code: `hemtt check` and build clean, self-test passed, `test_walk_arrival`, `test_screened_stop`, the ownership tests and `test_ai_locks` 10 of 10. All 110 tests with a headless client: 109 in the first run, 110 in the second, no script errors, `test_hc_locality` passed in both. The one failure was `test_attack_cover` K2, a walk by `moveTo` under an engine ATTACK with the dev feature off, known to be [unsteady](cover_leg_end.md); alone it passed 20 of 20.
- **Watch for in play:** an unhurt soldier who comes in at a run slides on. In the lanes of the test he ends up to 1.7 m past the spot, in fights at most 1.23 m. The cover is only asked 0.6 m past it.
- **Not measured:** a soldier near a player, who moves in finer steps; 24 against 24 with the part on and off in whole sides; covers narrower than the barrier of 3 m.
- **For the coordinator:** 16% of the requests of this ambush end as *order replaced* with the part on or off, and nobody gives orders there. Who does is not known. A watch of these would come before any more work on the walk.
- **Cost:** 24 ambush missions to watch, 20 for first looks and causes, 48 for the two trials, 16 to try the script and the last change, 240 for the two panels, twice 48 missions of 24 against 24, and 11 short lane missions.
