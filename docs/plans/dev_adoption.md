# The corner routine and the blind hold become the mod's own

[What the body can deliver](../decision_roadmap.md#what-the-body-can-deliver) · [Moving between positions](../decision_roadmap.md#moving-between-positions) · 26 December 2026 · Base `bc73a46e` · Work `claude/dev_adopt` · Precedent: [the body's adoption](body_adoption.md)

## Decision and scope

The maintainer played `master` with both dev features on, saw no faults, and adopted both lines for the next release. Everything behind **Dev: Body** (`bcombat_dev_body`) and **Dev: Cover** (`bcombat_dev_cover`) becomes what bCombat does. Both switches go, and with them the settings section **bCombat Dev**, which has none left.

- **Fighting from a corner** ([record](corner_routine.md)): a soldier who holds cover at the corner of a house or the end of a wall kneels inside the edge, comes out by a lean or one step, fires a burst and goes back. [Also against another enemy](corner_known_enemies.md) than the one he was given, if his squad has seen that one.
- **The blind hold** ([record](blind_hold_return.md)): a soldier in cover who sees no enemy weighs waiting, a look on a squad mate's sighting and going back. His squad's contact keeps the hold alive.

**What decides whether they run.** No setting is added.

| Line | Setting | Off means |
| --- | --- | --- |
| The corner routine | **Driven Movement** (`bcombat_allow_driven_movement`), as decided | He stays on his spot in cover, as before |
| Both | **Initiative in Lulls** (`bcombat_allow_initiative`) | Neither runs, and no record of either is kept |

**One small difference from the dev build,** with Initiative in Lulls off: the maintenance sweep could then still put waiting and going back before a blind holder, though not the look. Now nothing of the comparison is asked, so that with the setting off he does what the last release does.

Unchanged: which cover wins, when he looks for it, how long a hold may last, what makes him fire, **Experimental: Native Lean**. The corner routine is not there for a hold without a squad leader.

## The parts and their variables

Plain script variables on each machine, no settings. They are for tracing a fault in the debug console and for benchmarks. Set one on the machine that owns the soldiers. On a server with a Headless Client that is `remoteExec` to both.

| Variable | As shipped | Off, a soldier |
| --- | --- | --- |
| `bcombat_corner_routine` | `true` | Never goes to a corner |
| `bcombat_corner_ask_squad` | `true` | Uses only a corner that looks at the enemy he fights himself, by his own knowledge |
| `bcombat_corner_pulse` | `true` | In RED is walked off his corner by Arma's `ATTACK` |
| `bcombat_corner_hush` | `true` | Fires while hidden too, for the most part into his own cover |
| `bcombat_corner_aim` | **`false`** | *On:* the run to cover ends at the corner itself. It [cost men](corner_routine.md#results-and-handoff) |
| `bcombat_blind_compare` | `true` | Without a view neither rises on a squad mate's word nor weighs going back. The squad's clock goes with it |
| `bcombat_blind_look` | `true` | Does not rise or step out to look at a place that a squad mate has reported. He still weighs waiting, going back and the corner, and his squad's sightings still date the enemies he knows of |
| `bcombat_blind_squad_clock` | `true` | Is sent back about ten seconds after his own last sight, whatever his squad sees |

`bcombat_blind_squad_clock` runs only together with `bcombat_blind_compare`: alone it [kept soldiers sitting for nothing](blind_hold_return.md#what-stands-and-what-is-open).

With `bcombat_corner_routine` and `bcombat_blind_compare` off a soldier in cover does what the last release does. The tests that said so with the switches off say it with these variables: `test_corner_moment` M1, `test_corner_others` E4, `test_blind_hold` C0 and C9.

**The older openings of a holder now have rivals.** A rise over the cover, the walk to its right edge and the native lean join the same comparison as waiting and the corner. Two consequences, both seen in the tests:

- Beside a corner that is worth it the corner wins (9.9 against 6 for the walk to the edge in `test_edge_response`).
- In the first seconds after he has lost sight of an enemy, waiting is worth up to 8 points and beats a rise (7.3) or the walk to the edge (6.0). Waiting loses 0.4 points a second, so such an opening comes about 2 and 5 s later than in the last release. The dev build did the same, and this was not changed here. [How often it happens](#how-often-the-routines-are-used) is counted below.

The tests of those three openings (`test_opening`, `test_edge_response`, `test_lean` and their part of `test_hc_locality`) ask what the opening itself does. They switch the corner and the comparison off.

The decision log keeps the line "look ended" only while action records are on. Until now Dev: Cover wrote it too, and that log has ten lines a soldier.

## The step and the corner without their frame handler

The routine runs in one frame handler for all its soldiers on a machine and the step in another, and both asked their own time limits there. If a handler fell silent, as [the run's did in 2 of about 1,400 test missions](hop_wait_deadline.md), nobody ended the routine. Now it has the bound the run got: the handler notes the time in each record it plays, and a record without a note for a second, or a second past its last possible end, counts as silent.

| Who asks | When | What happens |
| --- | --- | --- |
| The routine's task, while it moves him | Ten times a second | The routine ends where he stands, his fire and his feet his own. The hold goes on by its own rules |
| Maintenance, for a soldier who sits at the corner or still looks for one | Every 3 s | The same |
| The routine's own handler, for the step under it | Each frame | The step ends, and the routine sees that he has not arrived, as after any step that failed |

Whoever finds the silence takes the old handler out and sets up a new one for the soldiers who are left, with a fresh note for each. So one soldier loses his routine and the others lose a second. Mission time gains at most 0.1 s a frame, so a second is ten frames at least and one long frame is not mistaken for silence.

`test_corner_silent_handler` leaves single soldiers out of the handler in seven states of the routine and out of the step's on two walks, and then takes both handlers from CBA. Found out after 1.0 to 1.2 s where a task runs, and at the next round of maintenance elsewhere, so within about 4 s. Those who were let go then carried out a `doMove`. With the bound set out of reach the same test fails in 2 of 2: he stays leaned out or at the corner for as long as the test looks, and later routines on that machine do not run either. Why a handler falls silent is still not known.

## How far he rises for a look

The maintainer adopted the look on a squad mate's report on one condition: he rises only as far as his stance has to for seeing over the cover. The build did not keep it, and no test said so.

- **What was wrong.** A man who lies was offered the kneel only if his weapon, too, would clear the cover from one knee. Kneeling, the eyes are at 1.05 m and the muzzle is at 0.82 m. So behind cover between the two he stood up where a kneel would have shown him the place. Sandbag walls (0.86 and 0.91 m) and an earth mound are such cover, a concrete barrier (0.71 m), a pile of wood or of sacks is not ([low_cover.sqf](../research/probes/routine_use/low_cover.sqf)). The comparison could also have preferred to stand where standing hid more of his body.
- **How often.** In 40 fights of the panel 99 looks were taken. 47 were a kneeling man's, who can only stand up. Of the 49 that a lying man took, 25 went to his feet. The records do not say how many of those needed it.
- **Now** (`bcombat_fnc_blind_rises`): if the kneel shows him the place he only kneels, whether or not he could fire from there. It takes the place of standing up in the comparison and adds no look that was not there.
- **Once he has seen the enemy himself** (`bcombat_fnc_opening_to_fire`) the question is another one, whether he can fire from there. The first own sighting of a look asks it once. If his weapon clears, he fires from his knee. If not, and standing would clear it and show him the enemy, and nothing forbids it, he stands up and has the rest of his [six seconds to fire](#a-second-outside-reading), the second of getting up included. Else the look is over and bCombat asks for no stance any more.
- **Why he does not bob up and down.** The question belongs to the first sighting, and a look has only one. It leads up or ends the look, and no way leads from standing back to the kneel. A look that is over needs a sighting newer than itself and the ordinary pause of a voluntary look, which grows with fruitless ones, before there is another. `test_blind_rise` R6 follows him to the end of the look: one stance to fire from, then none.
- **A fight takes the look over** (a round, a new contact): a kneel that was taken only to look goes in that moment, if he cannot fire from it. The ordinary fire task then rises by its own rules, which ask for a clear weapon.
- **`test_blind_rise`** says it: from lying behind a sandbag wall and behind a concrete barrier he kneels, also after a look that found nobody. As long as he has not seen the enemy himself he is on his feet in no frame. Then he stands up behind the sandbags and fires, and fires kneeling behind the barrier. He does not stand up where a mission has ordered him to kneel meanwhile (that order stands), or where a wall above the slit he looks through would stop his rounds from standing too. Behind a barrier of 1.47 m he stands. Kneeling with the place in view he does not rise. Under a mission's order to stay down he does not rise. On the build before, the sandbag wall fails it: he stood up.

**No other path stands him up for a look.** The corner's turns are always taken kneeling. A lean is offered only from one knee, where kneeling is no rise. A stance that a mission has set refuses the look. A second look makes the same choice as the first. One way remains outside the look: an opening on an enemy he has seen himself asks, as in the last release, for a clear weapon and may stand him up.

## Twelve points from an outside check

An outside check of the two lines on `master` named twelve possible faults. Each was read again here, and run where reading was not enough ([probes](../research/probes/taken_and_given_back/README.md)). "Repaired" is a commit of its own with its test.

| Point | True? | Who meets it, how often | What was done |
| --- | --- | --- | --- |
| A lost frame handler leaves the routine without an end | Yes | Seen twice in 1,400 missions for the run, never for these | Repaired: [above](#the-step-and-the-corner-without-their-frame-handler), `test_corner_silent_handler` |
| A soldier taken by a player or Zeus while he leans comes back leaned for good | Yes, with `remoteControl` and `selectPlayer`. Not with the Zeus module's owner variable alone | A player who takes a man in the seconds he is out by a lean. Native Lean had it before | Repaired: the record waits for his release. `test_hc_corner` K4 |
| The blind look borrows `AUTOTARGET`, and a mission's own lock set meanwhile is undone at the end | Yes, and so does every fire task since long before ([noted in `unit.sqf`](../../addons/main/lib/unit.sqf)) | A script that locks `AUTOTARGET` on a man within the 2 s, at most 12, of a look. 0.5 to 2 looks a fight | Left. Arma does not say who set a lock |
| Enemies beyond the soldier's own weapon range do not count as people who see him at the edge | Yes, against what the comment and the record said | A tank or a marksman beyond the reach of his own weapon, a few hundred metres, with a view of the corner: he went out in front of it, and kept his fire held while it saw him | Repaired. `test_corner_guard` G5 |
| After a way home that failed he keeps the hold's `STOP` a step beside his cover | Yes | 13 of 1,157 ways home in 80 fights: nine stood within 1 m of the spot, four 5 to 8 m off. He may sit down again after half a second, and fire on him sends him to cover as anybody | Left: a rule for it belongs to the hold and would be new behaviour |
| A driven run breaks a mission's `forceWalk` | Yes: 5.3 and 4.1 m/s where Arma walks him at 1.9 and 1.5. A step does not, it is a walk | Escort, patrol and carrying scripts that use `forceWalk`. In the releases since the direct hop | Repaired: the run is refused and ended, he walks. `test_c3_hop_guards` G2 and G4 |
| The time a shot is held is kept for a muzzle's name | Yes | Two weapons with a muzzle of one name: with Arma's own weapons only underslung and launcher muzzles, which he does not fire here | Repaired, one line. No test of its own |
| A corner given up from the seat keeps its two claims | Yes | The enemy has come round the corner. The squad kept off that spot until ten seconds after the hold's longest time | Repaired. `test_corner_claims` |
| The claims of a deleted soldier stay, and nobody can take them back | Yes. So did those of one who changed squad | Zeus or a clean-up script deletes a living man at a corner | Repaired. `test_corner_claims` |
| The 8 m by which a reported place may move are measured from one check to the next | Yes | A look at an enemy who walks follows him for up to 12 s | Meant, as the code says: he looks where the enemy is now. The [record](blind_hold_return.md) and a comment said it wrongly and are corrected |
| A second look within ten seconds is counted by the first one's handlers too | Yes, in the action records alone | Nothing in play. Rounds and hits "after a look" can be counted twice | Left. No figure here rests on them: shares of looks count each look once, and the rounds of turns come from the routine |
| A player takes a man in mid-step and gives him back: he goes on to the old mark | Yes with `selectPlayer`: he walked on 1.6 to 2.0 m. With `remoteControl` he walked back 1.3 to 1.5 m instead, past his start. With the module's variable alone he stayed | A player who takes a man within the second or two of a step. He ends within about 3.5 m of the mark, under the hold's `STOP` | Left |

**Known besides, and left.** A soldier led by a player is asked five times a second whether the routine may run, for as long as his hold lasts, and the answer is always no. It costs that question and never the search for a corner.

**What the repairs mean for the measurements.** The first panel below ran on the build before them. The claims, the lean, the forced walk and the held shot do not touch a fight on the bench. What the repairs after the [second reading](#a-second-outside-reading) mean for it is said there. The far observers and the lower look can. The second set of fights, the count on Altis and all tests ran with them.

## A second outside reading

A second reading of the finished branch named eleven faults. Six were repaired, each in a commit of its own whose test was seen to fail without it. Two of the others took a line or two and were repaired as well.

| Point | True? | What it did | What was done |
| --- | --- | --- | --- |
| A look on a report gets its seconds to fire only while action records are on | Yes, by this branch. The first sighting had its mark in the times kept for the records | As shipped, a soldier who saw the enemy late in his look went down again at the end of the twelve seconds | Repaired: a mark of its own. `test_blind_hold` C13 lets him see the enemy with less than two seconds left, with records at 0 and at 2 |
| He kneels, sees the enemy and cannot fire from there | Yes, by the lower rise. This record said that the fire task would stand him up. Nothing did | Behind sandbags he knelt with a target behind the bags until his time was up | Repaired: [above](#how-far-he-rises-for-a-look), `test_blind_rise` R6 to R9 |
| A run asks for `forceWalk` before it asks for a new order | Yes, by this branch | A `doStop` given together with `forceWalk`, and he is made a captive while the run brakes: the `STOP` was lost in 4 of 4, for a run behind the leader and for an ordinary one | Repaired: the order is asked first. `test_cover_run_interrupted`, "stopped: walked" |
| Two more ways back to looking for a corner keep the claims on the last one | Yes | After an interruption the enemy has come round, or he ended more than 2.2 m from the corner. The squad kept off that spot until the hold was over | Repaired: the claims go on entry to that state, in one place. While he may still go back to the same corner they stand. `test_corner_claims` |
| With Initiative in Lulls off the corner still makes a record and runs its handler | Yes | A question a frame for nothing, and up to four searches a hold | Repaired in `bcombat_fnc_corner_allowed`. `test_corner_permission` P9. A mission that switches the setting on during a hold has the routine from the next hold on |
| [Command ownership](../command_ownership.md) misses three commands | Yes | | Added, with the silent handler and the condition of the "look" line |
| A silent handler stays unnoticed when the only soldier who had a routine is deleted before maintenance comes round | Yes: the next routine on that machine began and ended without ever running | Two rare things together. Never seen | Repaired: a routine or a step that begins looks for a silent record first. `test_corner_silent_handler`, "deleted" |
| A soldier taken while the second command to end his lean runs has his record dropped | Yes | He came back leaned for good. The first command has to have failed before | Repaired: the record waits, as after the first. `test_lean`, the captive |
| bCombat is switched off while a soldier holds behind a leader who stands still | Yes, by reading. Older than this branch: any hold, not only at a corner | There is nobody to follow, so no command is given, the claim goes, and bCombat's `STOP` stays on him until the mission or a player moves him. While bCombat is on, the hold waits for the leader to move | Known, left. It needs a rule for what a soldier does then, and following a leader who stands still has [its own trouble](../command_ownership.md) |
| A player takes a soldier during a kneeling look | Yes, by reading. Older: every rise to fire has it | bCombat forgets the kneel it had asked for and does not take it back. If the request outlives `selectPlayer`, which was not tried, bCombat takes it for a mission's stance once he is an AI again: he keeps the kneel and is not asked to rise or to go to a corner until something sets his stance anew | Known, left |
| The count of the routines calls a seat "seated" when it has only begun | Yes, and a turn counts only once it is finished | Nothing in play | The table is [recounted](#how-often-the-routines-are-used) from the records of the same fights |

**One point was half right:** with Reactive Cover off, or under a mission's `COVER` lock, the comparison of a blind holder can still choose to go back to his duty. It can, and that is right. It asks for no cover and no look, it ends a hold that bCombat itself had put on him, and only when the shortest hold is over, he is not under fire and there is a leader or an order to go back to. With cover switched off, sitting on in it would be the odd choice.

**What was found on the way:** a fight that took a look over while he was getting up ended it within a fifth of a second in 9 of 36 runs of the new test, because the task counted his last contact from the start of the look. It counts from his own sighting now, and in 50 runs since then it has not happened.

**No new panel.** The repairs of the look can change a fight only where a lying man sees the enemy himself from a look. There are about 1.2 looks from lying a fight, and in 18 to 38% of looks he sees anybody: a few cases in ten fights, of which some are behind cover too high to fire over from one knee. Twenty pairs could not show that. The second set of fights below ran without records and so without the seconds to fire for a late sighting. That touches the same few cases. The other repairs meet situations the bench does not have.

## What is left of Native Lean

**Experimental: Native Lean** (`bcombat_allow_lean`, off by default) is not asked by the corner routine, which leans whatever it says. What the setting still switches: a holder who kneels beside an edge, for whom no corner is offered or the comparison prefers it, may lean out for an ordinary look or once his own round has struck the cover in front of him. That is one more pose for the look over the cover, with its own cap of two a hold, and not the way soldiers fight from corners any more. It neither helps nor disturbs the routine.

**Recommended: it stays as it is at this release,** off and marked as experimental. Taking it out would save a setting and leave its code, because the routine uses the same poses, records and restore. The time to settle it is the next round, when it is known whether the ordinary look round an edge is replaced by the corner altogether.

## Before and after in fights

**Written before the runs.** Base `bc73a46e` as it plays by default, so with neither line, against the head with everything on. The adoption is decided. This is its record as a whole and no test of one part.

*The panel:* `python3 tools/panel.py run --base master --head . --pairs 10 --seed 261227 --action-records both --action-trace`. That is twenty mirrored pairs for each scene of the fights at 60 and at 30 frames, ten pairs of the ambush and ten of steady travel. Action records are on at level 2 **on both sides**, because the count of the routines below needs them. So the panel does not run the mod as it ships.

*The same fights as shipped:* `python3 tools/panel.py run --base master --head . --pairs 20 --seed 261228 --only fights60 --action-records none`, with no records on either side. Ten pairs were planned. It became twenty, before this set was started, because the first set crossed two lines on broken ground at 60 frames. It runs on the build with the [repairs](#twelve-points-from-an-outside-check), the first set on the one before them.

What would show harm, against the [floors of one build against itself](../workpad/shelf_control.md) (half-widths of the paired difference, master `74949a13`):

| Measure | Harm is | Floor |
| --- | --- | --- |
| Attackers and defenders alive, each fight scene | An interval that leaves out zero on the side of more dead, for either side | Attackers 0.087 and 0.16 (60 frames, broken ground and village), 0.11 and 0.15 (30). Defenders 0.045 and 0.14, 0.078 and 0.13 |
| Attackers' sustained stops | More, beyond the floor | 0.020 and 0.025 (60), 0.022 and 0.025 (30) |
| Ground gained | Less, beyond the floor | 14 and 12 m (60), 14 and 13 m (30) |
| Ambush: own dead, hits taken | More, by an interval that leaves out zero | 80 m: 1.05 and 4.9. 200 m: 0.58 and 2.4 |
| Ambush: ambushers killed | Fewer by half of the base's or more, at either range | 80 m: 0.68. 200 m: 0.66 |
| Travel under an ambush: share that made its way | Less, beyond the floor | 0.024 |
| Script errors | One | 0 |

About four of 59 intervals leave out zero between two copies of one build. So one line crossed alone is a reason to look at it, and two that say the same thing are a finding. Both sets are read, and a line crossed in one of them and not in the other is reported as that.

### The first set: ten pairs of everything, with records

Panel `67864f91`, base `c7e0c6ba` (the same code as `bc73a46e`), head `81df18d0`, before the repairs of the outside check. 9.5 server hours, no script error. Every figure is head less base with its 95% interval.

| Scene | Attackers alive | Defenders alive | Sustained stops | Ground, m |
| --- | --- | --- | --- | --- |
| Broken ground, 60 | **0.845 → 0.748: −0.096 (−0.172 to −0.020)** | 0.140 → 0.200: +0.060 (−0.009 to +0.128) | +0.018 (−0.005 to +0.041) | **70.9 → 54.7: −16 (−27 to −5)** |
| Village, 60 | 0.571 → 0.631: +0.060 (−0.098 to +0.218) | 0.230 → 0.217: −0.013 (−0.143 to +0.118) | +0.004 (−0.013 to +0.020) | +2 (−10 to +13) |
| Broken ground, 30 | 0.769 → 0.775: +0.007 (−0.129 to +0.142) | 0.218 → 0.184: −0.034 (−0.134 to +0.066) | +0.007 (−0.012 to +0.025) | −2 (−14 to +10) |
| Village, 30 | 0.601 → 0.667: +0.067 (−0.046 to +0.179) | 0.235 → 0.200: −0.035 (−0.125 to +0.056) | −0.015 (−0.039 to +0.010) | +1 (−8 to +11) |

| Ambush | Own dead | Hits taken | Ambushers killed |
| --- | --- | --- | --- |
| 80 m | 3.15 → 3.30: +0.15 (−0.94 to +1.24) | 16.0 → 17.4: +1.4 (−2.9 to +5.7) | 1.75 → 1.70: −0.05 (−0.73 to +0.63) |
| 200 m | 0.98 → 1.30: +0.33 (−0.30 to +0.95) | 7.0 → 8.5: +1.5 (−1.2 to +4.2) | 2.12 → 1.82: −0.30 (−1.01 to +0.41) |

Travel under an ambush: 0.942 → 0.936 made their way (−0.049 to +0.037). The four other ways were as long as before.

**Two lines of the harm rule are crossed, both in one scene:** on broken ground at 60 frames more attackers died and they gained less ground. The same scene at 30 frames shows neither. That is the reason for the twenty pairs of the second set.

### The second set: twenty pairs of the fights, as shipped

Panel `8736b185`, base `285838b0` (the mod as at `bc73a46e`), head `fe50db1f`, forty mirrored pairs a scene, no records. 7.3 server hours, no script error.

| Scene | Attackers alive | Defenders alive | Sustained stops | Ground, m |
| --- | --- | --- | --- | --- |
| Broken ground, 60 | 0.811 → 0.786: −0.025 (−0.103 to +0.053) | 0.178 → 0.184: +0.006 (−0.058 to +0.070) | −0.016 (−0.031 to −0.002) | 64.0 → 56.4: −8 (−14 to −1) |
| Village, 60 | 0.610 → 0.524: −0.085 (−0.172 to +0.002) | 0.199 → 0.256: +0.058 (−0.010 to +0.125) | −0.016 (−0.028 to −0.004) | −3 (−11 to +4) |

**No line of the harm rule is crossed here.** The village comes near it: its interval for the attackers alive ends at +0.002. In the first set the same scene leaned the other way.

### Both sets read together

All 160 pairs of fights, 24 against 24:

| | Broken ground, 60 frames (60 pairs) | Village, 60 frames (60) | All four scenes (160) |
| --- | --- | --- | --- |
| Attackers alive | −0.049 (−0.106 to +0.008) | −0.037 (−0.113 to +0.040) | −0.023 (−0.064 to +0.018) |
| Defenders alive | +0.024 (−0.023 to +0.071) | +0.034 (−0.026 to +0.094) | +0.013 (−0.020 to +0.046) |
| Ground, m | **−10.5 (−16.0 to −5.1)** | −1.7 (−8.0 to +4.5) | **−4.7 (−8.3 to −1.1)** |
| Share of short moves | +0.036 (+0.015 to +0.058) | −0.001 (−0.030 to +0.028) | +0.019 (+0.004 to +0.034) |
| Sustained stops | −0.005 (−0.017 to +0.008) | −0.009 (−0.019 to 0.000) | −0.006 (−0.013 to +0.001) |

- **Attackers on broken ground gain about a sixth less ground,** 10 m of 66, in both sets at 60 frames. It is within the floor the rule set for ten pairs (14 m) and it is real. It fits what was built: who has a corner stays and fights from it. At 30 frames it did not show (−2, −14 to +10).
- **That it costs the attackers men is not shown and not excluded.** Up to 1.5 of 24 more dead over all four scenes is within the interval.
- **The first set's line on attackers dead was not repeated.** With twenty more pairs it is −0.049 and its interval holds zero.

### Dead in all

Of 48 soldiers a fight, both sides, by [`who_died.py`](../research/probes/blind_hold/who_died.py), with the standard error of the paired difference.

| Dead a fight | Neither line, first and second set | Head less base, first set (80 pairs) | Second set (80) | Both (160) |
| --- | ---: | ---: | ---: | ---: |
| All | 26.3, 26.4 | −0.10 ±0.48 | +0.55 ±0.40 | **+0.23 ±0.31** |
| Attackers | 7.3, 7.0 | −0.21 ±0.72 | +1.30 ±0.69 | +0.54 ±0.50 |
| Defenders | 19.1, 19.4 | +0.11 ±0.57 | −0.75 ±0.55 | −0.32 ±0.39 |
| In a hold | 2.2, 2.5 | +0.38 ±0.22 | +0.20 ±0.27 | +0.29 ±0.17 |
| Within 10 s of a hold that ended as "threat lost" | 0.4, 0.5 | −0.41 ±0.07 | −0.47 ±0.09 | −0.44 ±0.06 |
| of a hold he left to go back to his duty | 0.0, 0.0 | +0.20 ±0.05 | +0.25 ±0.06 | +0.23 ±0.04 |
| of his own look | 0.0 | +0.01 ±0.01 | needs records | +0.01 ±0.01 |

**What this says of [the one more dead in 48](blind_hold_return.md#more-dead-one-in-48-not-explained)** that the blind hold's own record could not explain, 1.1 ±0.4 a fight over 108 pairs, and of its sentence that the switch should not become normal behaviour as it stood:

- **That finding was about another build:** the blind hold alone, on against off, on top of a body without the corner routine's later parts. A holder aimed at an enemy on a squad mate's word. Since 26 December he does so only once he has seen that enemy himself, and the corner competes with the look for every holder beside an edge.
- **What still holds:** one ending of a hold has taken the place of another. Fewer die just after "threat lost" and about half as many just after they went back to their duty. Nobody dies of the look itself: one death within ten seconds of one, in 80 fights.
- **What does not show any more:** a deadlier fight. Both lines together against neither give +0.23 ±0.31, so 0.8 more dead at the very most, and 1.1 is outside.
- **What the panel cannot say:** what the blind hold does by itself. The two lines are switched together here, and a cost of one can hide behind a gain of the other. That needs `bcombat_blind_compare` off against on with the routine on, about a hundred pairs.

What was found before for each part stands in its own record: [whole fights with the routine](corner_routine.md#whole-fights-for-harm), [with the look on a report](corner_routine.md#a-look-on-a-squad-mates-report), [the blind hold's panel](blind_hold_return.md#the-panel).

## How often the routines are used

From the head side of the first set, by [use.py](../research/probes/routine_use/README.md), and of twelve fights on Altis on the final build. Figures are for one fight of 24 against 24, both sides. The two frame rates of a scene were alike and are read together. A share is of the row above unless it says otherwise.

| A fight | Broken ground, 40 fights | VR village, 40 | Altis village, 12 |
| --- | ---: | ---: | ---: |
| Cover holds | 103 | 51 | 69 |
| Holds that ended in the fight and had the routine | 68 | 35 | 49 |
| Looked for a corner | 66 (97%) | 34 (97%) | 41 (84%) |
| **A corner offered** | 37 (57%) | 22 (64%) | **4.7 (11%)** |
| **Set out for it** | 15 (40%) | 10 (46%) | 2.2 (46%) |
| Finished a turn | 11 (72%) | 7 (72%) | 1.3 (62%) |
| Turns | 21 | 12 | 2.4 |
| Turns that came out | 18 (86%) | 10 (83%) | 1.8 (76%) |
| Turns that fired, of all turns | 11 (54%) | 6 (49%) | 1.0 (41%) |
| Rounds from turns | 36 | 20 | 3.4 |
| Hits from turns | 4.6 | 2.8 | 0.2 |
| Looks on a squad mate's report | 1.9 | 0.6 | 1.1 |
| He saw the enemy himself, of all looks | 0.5 (27%) | 0.1 (18%) | 0.4 (38%) |
| He fired, of all looks | 0.2 (13%) | 0.03 (5%) | 0.1 (8%) |
| **Time in holds without a view of any enemy** | 79% | 90% | 93% |

**Setting out is not sitting down.** The routine's own count, which the stages above come from, notes that a soldier set out for a corner and that he finished a turn. An earlier form of this table called the first "seated". The records of the same fights also have every walk to a corner and every turn by itself, so the steps between could be counted, here with the holds still open at the end of the fight:

| A fight | Broken ground | VR village | Altis village |
| --- | ---: | ---: | ---: |
| Holds that set out for a corner | 15.7 | 10.3 | 2.5 |
| Sat down there | 15.1 (96%) | 10.0 (97%) | 2.4 (29 of 30) |
| Began a turn, of those | 12.5 (82%) | 8.2 (82%) | 1.9 (23 of 29) |

So nearly everybody who sets out arrives, and one in five of those who arrive has begun no turn when the hold or the fight is over.

What most often keeps a hold from the next stage:

| Stage | VR | Altis village |
| --- | --- | --- |
| A corner is offered | Broken ground: no edge beside his cover 61%, no line to the enemy past the edge 18%, a squad mate has it 17%. Village: no line past the edge 52%, no edge 29%, taken 13% | No line past the edge 54%, no edge 39%. Hardly ever taken |
| He sets out for it | He is asked again until he goes or the hold is over. Of the answers: waiting is worth more than a turn would be 54%, he is firing where he is 9%, another enemy would see him there 6%, the hold is nearly over 5% | Waiting 27%, firing 18%, an order or a lock 16%, suppressed 15% |
| He finishes a turn | The hold ends first 24%, another task such as a run to cover takes him 18%, waiting is worth more 12%, no line 10% | Ten cases: the hold ends 3, another task 2, an order or a lock 2 |
| The turn fires | Nobody shows himself 56%, a run to cover takes him 10%, a round close by 8%, no room to lean 6% | Nobody shows himself, 10 of 17 |
| Another turn | The hold reaches its longest time 52%, or ends 42% | The hold ends, 10 of 16 |
| A look finds the enemy | The place goes out of view or the report is gone 59%, a round close by 20% | The place 4 of 8, a round 3 of 8 |

**What to read from it for the next round:**

1. **Holders are blind for four fifths of the time and more.** Two of three holds and more never have a view at all. That is the time a routine could use.
2. **On the VR scenes the corner is there and he does not go.** More than half of those who are offered one never set out, most often because waiting scores higher.
3. **On Altis the corner itself is missing.** One hold in nine finds one, against six in ten on VR.
4. **Nearly half of the turns fire no round, mostly because nobody shows himself.** The gain from more turns depends on where they look.

Waiting beat an ordinary rise or a walk to the edge in 0.1 comparisons a fight or fewer. Such an opening came up in about one comparison a fight at most. So the delay of 2 to 5 s named [above](#the-parts-and-their-variables) is there and hardly ever met.

### On Altis

**The benchmark of the Altis village runs without a new scene,** twelve fights a build: `python3 tools/run_tests.py ab --world Altis --base master --head fe50db1f -k bench_teamfight_altis --scenario altis_village_24v24_w,altis_village_24v24_e --repeat 6 --randomize-order --order-seed 261229 --action-records both --action-trace`.

**The routine works among Altis's walls and houses, and it is rare there.** Of 41 holds a fight that looked for a corner, 4.7 found one and 1.3 took turns: 2.4 turns, 3.4 rounds, and a hit in one fight of five. Four in ten had no edge within reach, and more than half stood by an edge past which the enemy's place cannot be seen. What stands in the way there was not recorded. Nothing broke: no script error, and one of 29 turns ended for a man in the way. The fights were no worse: 13.2 → 11.6 dead of 48 (−1.6 ±0.8), attackers alive 0.82 → 0.83, defenders 0.64 → 0.70. Twelve pairs are too few to say more. This is one village and its surroundings, not a dense town.

## What is not known

- What the blind hold costs or gains by itself, with the corner routine on.
- Whether the lost ground on broken ground is worth what the attackers get for it.
- Two older faults that are [known and left](#a-second-outside-reading): the `STOP` of a soldier who holds behind a leader who stands still when bCombat is switched off, and the kneel of a soldier whom a player takes during a look.
- A lean ended after the real Zeus module or another mod's has let go. The test takes him by `remoteControl` and `selectPlayer`, which the module uses.
- A hosted server and a player's own machine: the maintainer has played there, no test has.
- Dense towns in numbers. The maintainer played semi-dense towns on Altis and found the corner good and rare.

## Checks

**The final check, by the coordinator on 26 December 2026,** on `master` merged with this branch: `hemtt check`, the build and the self-test pass, and the whole suite with a Headless Client passed once, 140 of 140, no script error, `test_hc_locality` passed. That one pass is the gate, by [the rule agreed that day](../coordinator.md#how-much-checking). The builder's repeat runs of the corner tests were stopped unfinished and give no figure.

**Seen once and left open,** to be looked at if they show again:

- `test_corner`, the lane under RED: the soldier was walked off his corner by an attack order of Arma's, once in a suite and not in 24 runs after it. Not explained.
- `test_blind_rise` asks him to have fired only where Arma has had the enemy in view for three seconds. How often that excuses him was not counted.
- `test_edge_response` "off course", about 1 run in 60, older than this branch.

The builder's checks before that, on the code as it stood before the last three fixtures:

- `hemtt check` and `hemtt build --no-bin` without a warning, the self-test with the release guard, and the nine `tools/test_*.py`.
- Ten times each without a client, 170 of 170: `test_step`, `test_step_limits`, the ten corner tests, `test_blind_hold`, `test_blind_hold_trace`, `test_blind_rise`, `test_overlay_routines`, `test_c3_hop_guards`.
- With a Headless Client: `test_hc_corner` 10 of 10, `test_hc_locality` 9 of 10 and then 26 of 26. The one failure began with the known fault of the harness, a walk along the wall that Arma does not start ([about 1 in 40](../research/suite_reliability.md)). The test then has him decide again, and he declined. Why he declined was not studied. The corner and the comparison are switched off in that test.
- The whole suite with a Headless Client: passed, no script error.
- Seen to fail without the repair they are for: `test_corner_claims` and `test_hc_corner` K4 on the code before it, `test_corner_silent_handler` with the bound set out of reach, and `test_blind_rise` in an earlier form, where he stood up behind the sandbag wall. Not tried that way: `test_corner_guard` G5 and the forced walk in `test_c3_hop_guards`.
