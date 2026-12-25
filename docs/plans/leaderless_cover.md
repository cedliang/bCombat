# Cover while a squad has no leader

State: part of the dev feature Body (`bcombat_dev_body`), on master since 26 December 2026 (merge `f42da69b`), to be judged by watching. With the switch off the mod is as before. With it on, `bcombat_leaderless_cover` in [task.sqf](../../addons/main/lib/task.sqf) tells the part apart from the others: 0 is off, 1 is the default, 2 lets a man rejoin at once when a leader is named. [What changed on the way there, and what a fresh ambush panel says](#in-the-dev-feature-body). In short: men stay in the cover they reach, no more of them die, and the squad shoots less just after its leader's fall, because once a new leader is named they [lie down behind the cover](#can-the-silent-men-see). Fewer kills in one panel were not there in the next. The maintainer has decided that the part stays on inside the dev feature.

Everything above that section, except this paragraph and the one before, describes the prototype on `claude/leaderless_cover`, cut from `claude/sweep_and_routes` (`9d67a09`), as it was built and measured. It had no setting then.

## The problem

When a leader dies, Arma names the next one after 1 to 30 s. Until then [no man of the squad takes `doMove`, `doStop` or `doFollow`](../research/leaderless_squad.md), and the order is lost for good. A soldier under fire who is told to take cover in that time either runs on after the dead man's formation slot, or hops into cover and is dragged out of it again, because the `doStop` that should hold him there does nothing. bCombat notes a hold that does not exist.

## What it does

| Step | With the switch on |
| --- | --- |
| Detection | `bcombat_fnc_is_leaderless`: the squad's leader is dead, the test the hand-back already used. It uses nothing else about the death, neither the place nor who did it. Squads of a player are left out, also while the player is dead |
| Way to cover | Direct hops only, up to three in a row. A running man is braked first. The rule that keeps a follower behind a leader who is himself moving to cover is lifted, as the leader is dead. No `doMove`, and no `moveTo` for a free man, who ignores it. Under an engine ATTACK the `moveTo` of before stays |
| Hold | `forceSpeed 0.01` on arrival, through `bcombat_fnc_cover_lock` ([owner.sqf](../../addons/main/lib/owner.sqf)), and once `setDestination` onto his own spot |
| No hop possible | The cover move is given up at once instead of after 10 s. He keeps moving as Arma has him move |

**Which snapshot, and why.** The cap uses `bcombat_cover_pause`, the snapshot of the pause in cover. It is the one that belongs to the claim: every way a claim ends already gives it back, and it already restores a man who returns from another machine. The lock stores the speed that lay beneath bCombat's own running actions, so a mission's cap comes back and not the 20 of a hop.

**Release.** `bcombat_fnc_cover_lock_review` looks every 0.2 s and with every hand-back.

| What happens | Then |
| --- | --- |
| Arma names a leader | Value 1: the lock becomes the ordinary STOP of a hold, which then ends by its own rules. Value 2: he rejoins at once |
| A player leads | The cap goes and nothing is ordered. His Move, Stop or return to formation in the same second stands |
| The new leader or a mission orders him elsewhere | Released, the order stands |
| A mission caps his speed, switches his movement or animation off, takes him out of scope | Released. The mission's cap or lock stays |
| A grenade lands near him | Released |
| A better cover | The next hop starts from under the lock |
| His hold time ends while nobody leads | He stays. Released, he would walk towards the dead man |
| He changes machine, dies, or the switch goes off | Nothing is left on him |

**Not built**: naming a leader, joining him to another group, any waypoint or squad order.

## Alternatives

Locks tried on a man who had hopped into cover under a dead leader ([lock.sqf](../research/probes/leaderless_cover/lock.sqf), a server at 60 and 30 and a client):

| Lock | Stayed within 1 m | Turned to a man at his side and fired |
| --- | --- | --- |
| None | 2 of 17 | yes |
| `PATH` off | 17 of 17 | yes |
| `forceSpeed 0` | 16 of 16 | yes |
| `forceSpeed 0.01` | 15 of 15 | yes |
| `MOVE` off | 15 of 15 | **0 of 15 turn or fire. This is the reason not to use that lock anywhere** |

`PATH` is a lock missions use themselves, and one flag cannot tell whose it is. `forceSpeed 0` is the value of the short fire pause. So 0.01.

**The jump back.** With any of these locks Arma can still set a man back on the path he had before his hop, 8 to 14 m in one frame, as soon as MOVE is his again. With a leader the `doStop` replaces that path. Tried just before MOVE comes back, 24 hops each ([snap_fix.sqf](../research/probes/leaderless_cover/snap_fix.sqf), 60 frames a second): nothing 9 jumped, `setPosASL` in place 23, `LEADER PLANNED` 9, `FORMATION PLANNED` 10, MOVE a second later 16, `setDestination` with `DoNotPlan` **0**. Arma plans his formation slot again within a second, so the call does not hold him. The cap does.

## Criteria for the fights, written before the runs

The scene is the first contact of nine walking squads of six with three ambushers each, at the shipped burst of 1.5 s, one fresh mission a wave, 40 s ([fights](../research/probes/leaderless_cover/fights/fight.sqf)). In every mission three squads have the new path and six are two copies of the reference. The reference is the same build with `bcombat_fnc_cover_unled` false for its soldiers.

The effect is expected **at 80 m only**: 23% and 21% of the cover moves there (YELLOW and RED) are asked for under a dead leader, against 2% at 200 m and 3% in the 24 against 24. Those two are checks that nothing gets worse.

Runs: 80 m YELLOW at 60 frames a second, 64 missions, for value 1 and again for value 2. 80 m RED at 30, 48 missions, value 1. 200 m YELLOW at 60, 32 missions. 24 against 24, base against branch and base against itself. 80 m with leaders who cannot be hurt, 16 missions.

1. **Lives decide.** Deaths while a squad has no leader and in the 5 s after, per squad whose leader fell, both 80 m runs of value 1 together. *Fewer*: the 90% interval of the difference lies below 0. *No worse*: it reaches no higher than +0.15. *Worse*: it lies above 0.
2. Then ambushers killed, then seconds in an ambusher's view. The interval of the kills must not lie below 0.
3. The lock must do its job: of the men noted as holding under a dead leader and alive 5 s later, at least 80% are still held at the spot.
4. On by default only if 1 is fewer or no worse, and 2 and 3 hold. Otherwise the recommendation is off.
5. Value 1 unless value 2 is clearly better in 1: it leaves the hold to the rules of every other hold.
6. "Past the man ahead" and "braked" are counted apart, each with the deaths within 5 s, beside the reference's men refused for the same reason.
7. 200 m and 24 against 24: deaths in the whole fight must not lie wholly above 0 beyond what the reference differs from itself.
8. Leaders who cannot be hurt: the new path must run 0 times.

**Added after the planned runs of value 1 and before the next one.** Both 80 m runs together meet 1 to 3. In the 48 RED missions alone, though, deaths in the whole fight lie above the reference, +0.31 (+0.02 to +0.59), while in the 64 YELLOW ones they lie below it, -0.34 (-0.61 to -0.07). So the RED run is repeated with 48 fresh missions, 100 to 147, at the same settings. If the whole-fight deaths of the repeat again lie wholly above 0, the switch is recommended off. If they do not, both RED runs are reported together and the doubt is stated.

**Added after the 200 m run and before the next one.** The deaths meet criterion 7 there, +0.28 (-0.31 to +0.84). The kills do not look equal, 0.84 against 1.45 a squad, -0.60 (-0.93 to -0.24), with only 25 squads on the new path and 21 holds among them. So 200 m gets 64 fresh missions, 100 to 163. If the kills after the leader's fall again lie wholly below 0, the switch is recommended off. The reader now also splits deaths and kills at the first leader's fall. Before it the arms are the same, so a difference there is chance.

## Evidence

**In short.** A soldier now stays in the cover he reached after his leader fell, and nobody runs after the dead man from there. That he survives more often because of it is not shown: at 80 m the deaths come out the same, a little lower under YELLOW and not under RED. The criteria above are met, so the switch is on with value 1.

### Does he get there and stay

[walk.sqf](../research/probes/leaderless_cover/walk.sqf) on a server at 60 (twice) and 30 and on a Headless Client, six men a case and run. The numbers are men in cover when Arma names the next leader.

| Way into cover | Branch, values 1 and 2 alike | Base |
| --- | --- | --- |
| Hop, planned route, running man | 6 of 6 in every run | 0 |
| Leader falls while he is on his way | 6 of 6, once 5 of 6: released for a grenade 1.8 m away | 0 |
| Walked towards the dead man | 0 to 1.5 m | 20 to 84 m |
| No hop possible | Not in cover, drifts 40 to 64 m | The same. A squad outside bCombat drifts 45 to 68 m, so this is Arma's own |

- **After the promotion** (value 1) the STOP comes within 0.02 to 0.23 s. He leaves the spot 2.1 to 4.8 s after it, when the hold ends by its own rules.
- **The probe that showed the fault**, `dead_walk`, five runs: with a hop 30 of 30 held, base 0 of 30. With hops off nobody is held on either build, and he drifts 21 m against 35 m. With a living leader both builds are alike.

### Fights at 80 m, where the effect was expected

Per squad whose leader fell, new path minus both references, 90% interval. *Window* is the time without a leader and the 5 s after it.

| Run, missions | Deaths in the window | Deaths in the whole fight | Ambushers killed | Seconds in view, window |
| --- | --- | --- | --- | --- |
| YELLOW at 60, value 1, 64 | -0.23 (-0.44 to -0.03) | -0.34 (-0.61 to -0.07) | +0.18 (-0.04 to +0.39) | -1.6 (-3.3 to +0.2) |
| RED at 30, value 1, 48 | +0.02 (-0.21 to +0.25) | +0.31 (+0.02 to +0.59) | -0.22 (-0.47 to +0.02) | -1.4 (-3.4 to +0.7) |
| **Both, as planned, 112** | **-0.13 (-0.29 to +0.02)** | -0.07 (-0.28 to +0.13) | +0.01 (-0.16 to +0.17) | -1.5 (-2.8 to -0.1) |
| RED again, value 1, 48 fresh | +0.04 (-0.15 to +0.24) | +0.18 (-0.14 to +0.49) | -0.15 (-0.40 to +0.10) | -0.4 (-2.4 to +1.7) |
| RED together, value 1, 96 | +0.03 (-0.12 to +0.18) | +0.24 (+0.02 to +0.45) | -0.19 (-0.36 to -0.01) | -0.8 (-2.2 to +0.6) |
| All of value 1, 160 | -0.08 (-0.20 to +0.04) | +0.01 (-0.16 to +0.17) | -0.04 (-0.18 to +0.09) | -1.1 (-2.3 to -0.1) |
| YELLOW at 60, value 2, 64 | -0.20 (-0.39 to -0.01) | -0.07 (-0.32 to +0.18) | -0.03 (-0.24 to +0.19) | -2.3 (-4.3 to -0.3) |
| RED at 30, value 2, 64, not planned | -0.02 (-0.24 to +0.20) | -0.19 (-0.47 to +0.09) | +0.14 (-0.08 to +0.35) | +1.7 (-0.3 to +3.6) |

The references have 1.3 to 1.6 deaths in the window, 3.9 to 4.2 in the whole fight and 1.3 to 1.6 kills.

**How far to trust one interval.** The two references are the same thing, and their interval misses 0 in 5 of 70 comparisons. Before the first leader falls all three arms are the same, and the new path's interval misses 0 in 2 of 7 runs. So single rows here are weak evidence in both directions.

**The doubt: RED.** Over 96 missions the new path has 0.24 more deaths and 0.19 fewer kills a squad. After the leader's fall it is +0.18 (-0.04 to +0.38) and -0.16 (-0.33 to +0.01). In the window itself there is no difference. A cost of men who stay in cover instead of fighting cannot be ruled out. The repeat alone does not show it, and by the rule set before it the switch stays on.

### Against the criteria

| | Result |
| --- | --- |
| 1 Lives | *No worse.* -0.13 (-0.29 to +0.02). Not *fewer* |
| 2 Kills, then seconds in view | Kills +0.01 (-0.16 to +0.17). In view 1.5 s less |
| 3 The lock does its job | 439 of the 451 seen alive after 5 s are still held, 97% |
| 4 Default | On |
| 5 Value | 1. Value 2 is not clearly better: -0.11 (-0.25 to +0.04) over 128 missions, against -0.08 (-0.20 to +0.04) |
| 6 The two extras | Neither shows a cost, below |
| 7 200 m and 24 against 24 | No worse, below |
| 8 Leaders who cannot be hurt, 16 missions | The new path ran 0 times, no soldier was locked |

### How often it runs, and what each part buys

Under a dead leader soldiers ask for 16% of their cover moves at 80 m YELLOW (604 of 3829), 18% under RED (549 of 3106) and 2% at 200 m (42 of 2336, the first 32 missions). In the 160 missions of value 1 at 80 m the lock held a man 557 times. 454 of these ended because a leader was named, 82 with his death or the end of the scene, 17 were released earlier, and 4 gave way to a new claim. A lock lasts 1.7 s in the median and 31 s at most. Arma names the next leader no later than before, after 4.3 s against 4.1 and 4.0.

| Part, all of value 1 at 80 m | New path: used, dead within 5 s | References: refused for the same reason, dead within 5 s |
| --- | --- | --- |
| Hop although the dead leader was moving to cover | 96, 28 (29%) | 128, 42 (33%) |
| Running man braked first | 95, 30 (32%) | 193, 88 (46%) |

Either can be dropped alone. Braking looks like the more useful one. The men are not the same men, so this is a hint and no comparison.

**The moves "noted as holding".** The base notes a hold and has none. What became of the holds noted under a dead leader at 80 m:

| | New path, 550 | References, 465 |
| --- | --- | --- |
| Held after 1 s | 504 | 62 |
| Seen alive after 5 s | 451 | 332 |
| of these held | 439 | 45 |
| at the spot, hold over | 6 | 258 |
| gone from the spot | 6 | 29 |

So about six in seven such lines in a log of the base are no hold. Most of those men still stand at the spot, because the next leader is often named within two seconds of the arrival. The scene looks at 1 s and 5 s only.

### Where nothing should change

**200 m**, 96 missions. The first 32 had fewer kills on the new path. The 64 fresh ones do not: +0.08 (-0.21 to +0.38) after the leader's fall, and deaths in the window -0.14 (-0.26 to -0.01). Together: deaths in the whole fight +0.05 (-0.20 to +0.31), kills -0.20 (-0.42 to +0.05).

**24 against 24**, village and broken ground, eight pairs a cap, at the harness's own settings. Each cell is base to second arm.

| | Base against itself | Base against branch |
| --- | --- | --- |
| At 60: attackers alive, standing share, ground | 0.73 to 0.76, 0.40 to 0.38, 60 to 66 m | 0.64 to 0.67, 0.41 to 0.38, 45 to 54 m |
| At 30 | 0.57 to 0.71, 0.37 to 0.37, 46 to 56 m | 0.62 to 0.70, 0.36 to 0.39, 45 to 53 m |

Runs `ab1-64bff99c5fe2` and `ab1-8c294d501be8` at 60, `ab1-b4c8de4db1aa` and `ab1-97083292aa04` at 30. No difference beyond what the base has with itself.

### Tests

- `test_leaderless_cover` is new, 15 lanes: a living leader, a new AI leader, a player who becomes leader and in the same frame orders Move, Stop or return to formation, a mission's `PATH` lock before and during the hold, its walking pace before and `forceSpeed` during it, `ANIM` off, a throw, a second cover, death, the switch off in mid-hold, and a man with a MOVE on his squad's waypoint. Passes at 60 and 30, fails on `9d67a09` in nearly every lane.
- `test_hc_framework_guards` has a lane for a held man who changes machine and comes back. Nothing is left on him on either side.
- `e43d269`, whose code and tests are those of the branch's end: tier 1 and 2 pass. Tier 3 with a Headless Client 95 of 96, no script errors, `test_hc_locality` passed. The one failure is `test_cover_launch_waypoints` ("hop/opening pending plan at actual first issue"). Alone at 30 it failed 1 of 3 on the branch and 1 of 3 on the base.
- The fights and the panel ran on `a700e93`. Since then `cover_lock` has one more line, which gives back a pause in cover that is still open before it takes the snapshot. The suite ran with it, the fights did not.

### Not checked

- No person has played it. In the tests a player as leader is imitated: the test makes bCombat's own check answer that the new leader is a player.
- Fights on a Headless Client. The probes and the suite ran there.
- How often the new path runs in the 24 against 24. At a similar range about 3% of the cover moves are asked for under a dead leader.
- Mission frameworks that name a leader themselves or change groups in that moment.

### In a playtest

A squad that walks into fire at close range and loses its leader in the first seconds.

- *Working:* men who reach cover stay there, turn and shoot. Nobody runs on alone to where the leader fell. Within a few seconds of the new leader they move again.
- *Wrong:* a man jumps several metres in one frame. A man stands frozen or creeps after somebody else has taken over. You become the leader and somebody does not follow your first order.
- *The open question:* squads under RED. Do they fight on after their leader falls, or do too many sit in cover? Compare with `bcombat_leaderless_cover = 0`.

## In the dev feature Body

25 December 2026, on `claude/body_leaderless`, together with the [takeover of a moving soldier](moving_start_build.md).

**The switch.** `bcombat_fnc_cover_unled`, the one question everything here hangs on, asks for `bcombat_dev_body` first. A switch that goes off during a hold ends the hold within 0.2 s.

**Decided by reading the code.**

| Question | Decision | Why |
| --- | --- | --- |
| The takeover refused every soldier whose leader was dead | It takes him over wherever this part holds him at the cover. It still refuses in a player's squad and with the part off | Its only reason was that the stop at the cover would be lost |
| Braking a running man first | Kept, as the second choice | The takeover admits him only with the cover beside or behind him, with his rifle up, and out of the strides it was measured in. A man who runs *towards* his cover is refused, no order slows him, and he would run past it. He is asked for the takeover first and braked only when it says no |
| The first hop when the man ahead is moving to cover | Goes on as in the prototype | That man is the dead leader, or somebody who is as unled |
| A further hop (`_next` in `_runHop`) | Starts from rest, never a takeover and never upright | He stands under the cap when it is asked for |
| The extra stride at the cover, and the kneel after an upright run | Nothing to do | Both are the end of the same hop. It ends through the same handoff, which sets the cap where it would have given the STOP |

**The ambush panel, with its rule. Written before the runs.** The walking ambush of the takeover's own panel: nine squads of six on a MOVE, low barriers, three ambushers at 80 m, YELLOW. 48 missions, 24 at 60 and 24 at 30 frames a second, `--first 9700` to `9747` in blocks of 12, with [leaderless_arms.sqf](../research/probes/moving_start/fights/leaderless_arms.sqf). The dev switch is on in every squad, this part in every second one.

1. **The forecast.** Of the runs with an order, about 20% end with "order replaced" without the part. With it at most 5% do. A run the part itself gives up because no hop is possible is another end, and is reported beside it, so that a change of name does not pass for a success.
2. **Hits and deaths not worse.** Counted for a squad's other five in the 20 s after their first leader fell, because up to then the arms are the same. *Worse* is an interval wholly above 0 for either, or more than 0.3 deaths a squad above the other arm. A difference of less than about 0.25 deaths cannot be seen with this many squads.
3. Reported, deciding nothing: holds, hits and deaths in the 20 s after a request, how far a held man has moved after 0.3, 2 and 5 s, and the hops from motion and after braking apart.

One panel. It is not repeated for a clearer answer.

### What the panel says

48 of 48 missions, none left out, 216 squads in each arm, on `b8654fc6`. The mod's code has not changed since. Four queued runs of 12 missions, about a minute and a half each.

| Runs with an order | Without the part, 1,484 | With it, 1,445 | Difference |
| --- | ---: | ---: | ---: |
| Order replaced | 20.1% | 5.2% | −14.9 points [−17.5, −12.2] |
| Given up, nobody leads and no hop | 0 | 1.0% | +1.0 [+0.5, +1.6] |
| Holds | 55% | 66% | +11 [+7, +15] |
| Dead on the way | 23% | 26% | +3 [0, +6] |
| Hits in 20 s | 2.28 | 2.34 | +0.06 [−0.13, +0.26] |
| Dead in 20 s | 46% | 48% | +2 [−3, +7] |

| A squad's other five, 20 s after their first leader fell | Without, 164 squads | With it, 160 | Difference |
| --- | ---: | ---: | ---: |
| Deaths | 1.59 | 1.50 | −0.09 [−0.40, +0.20] |
| Hits | 8.2 | 7.4 | −0.8 [−2.2, +0.6] |

**Against the rule.**

1. *The forecast is missed by a hair:* 5.2% where at most 5% was written. The fall itself is as large as expected. 33 of the 75 replaced runs that are left ended with their first leader alive, which this part does not touch.
2. *Hits and deaths are not worse.*

**The cost, seen afterwards: the squad shoots less and kills less.** This was not in the rule. In the 10 s after the leader's fall the men with the part fire 0.61 rounds for each second one of them lives, against 0.76, −0.15 [−0.22, −0.08]. After the fall they kill 0.87 of their three ambushers, against 1.31, −0.44 [−0.69, −0.19]. It shows at 30 and at 60 frames a second. Their own deaths after the fall are the same, +0.08 [−0.24, +0.42].

- The prototype's record had this as its doubt under RED (−0.19 kills over 96 missions) and did not have it under YELLOW (+0.18). Here it is there under YELLOW too, and larger. That doubt is therefore not smaller but wider: it no longer belongs to RED alone.
- By the prototype's own second criterion, "the interval of the kills must not lie below 0", this panel would not have passed.
- Part of the plain count of deaths in the scene, +0.35 a squad, is chance: 0.26 of it fell before the first leader died, when the arms are the same.
- *Why* is sized [below](#where-the-lost-fire-goes). More men are hopping or held, and a man on a hop does not shoot. A held man fires 2.2 rounds from the second to the fifth second of his hold against 2.9, and as many as the others after that.

**The parts of it.** A hold noted while nobody leads is now one: 211 of 214 have the cap, and 172 of the 176 seen alive after 5 s are within a metre of the place. None had moved more than 0.9 m after 0.3 s, so nobody was set back on his old path. Without the part 85 of 95 are, because the next leader is often named within seconds.

| Hops of runs that ended after the first leader fell, with the part | Runs | Hold | Dead on the way | Replaced | Given up |
| --- | ---: | ---: | ---: | ---: | ---: |
| Taken over in his run | 33 | 15 | 17 | 1 | 0 |
| Braked first | 32 | 16 | 4 | 6 | 6 |
| Past the man ahead | 27 | 15 | 1 | 9 | 2 |

So braking serves as many soldiers as the takeover does, and dropping it would leave them without a way to cover. Of the 54 requests given up, 47 are men with wounded legs, whom no hop carries. They cannot use the [longer walk](wounded_cover_time.md) either while nobody leads, unless they were already on it.

### Where the lost fire goes

Read from the same 48 missions with [leaderless_seconds.py](../research/probes/moving_start/fights/leaderless_seconds.py). No new missions. A measurement, all of it made after the panel was seen. It decides nothing.

Each second a squad's other five live after their leader's fall is put into one state:

- **Running to cover:** from the first order of the run or hop until its record closes.
- **Held without a leader:** after a hold that began while nobody led. With the part he is held by the speed cap. Without it the mod notes the same hold, but Arma does not take the STOP. He mostly stays near the spot, held by nothing.
- **Ordinary hold:** after a hold begun under a living leader. Counted apart by whether it began before the first leader fell, when the arms are the same.
- **None:** everything else, mostly men in formation or standing in the open.

*What the records do not hold is the end of a hold.* So a hold counts here until the man's next run, his death or the end of the scene. With the part 175 of 176 living men are still held after 5 s, and later ends are not known. Counting only the first 5 s of each hold is the other extreme, given below where it matters.

| | Man-seconds in 10 s, without and with | Rounds a second | Man-seconds in 20 s | Rounds a second |
| --- | ---: | ---: | ---: | ---: |
| Running to cover | 1,060 and 1,112 | 0.03 and 0.02 | 1,390 and 1,286 | 0.03 and 0.03 |
| Held without a leader | 717 and 1,298 | 1.32 and 0.86 | 1,427 and 2,767 | 0.87 and 0.65 |
| Ordinary hold, begun after the fall | 602 and 638 | 0.72 and 0.58 | 1,747 and 1,724 | 0.51 and 0.49 |
| Ordinary hold, begun before it | 913 and 1,152 | 0.58 and 0.61 | 1,570 and 2,033 | 0.47 and 0.48 |
| None | 2,254 and 974 | 1.01 and 1.00 | 3,826 and 1,408 | 0.80 and 0.77 |
| All | 5,546 and 5,174 | 0.76 and 0.61 | 9,960 and 9,218 | 0.60 and 0.51 |

The part takes its seconds from "none", where a man fires most. Each state is therefore charged with the seconds it gains, at its rate against that of "none", and with the change of its own rate.

| Rounds for each second a man lives | 10 s | 20 s |
| --- | ---: | ---: |
| More time spent running | −0.03 [−0.05, 0.00] | 0.00 [−0.02, +0.02] |
| Held without a leader | **−0.08 [−0.11, −0.04]** | **−0.05 [−0.09, −0.02]** |
| Left over: ordinary holds begun after the fall | −0.02 [−0.05, +0.01] | −0.01 [−0.03, +0.02] |
| Left over: ordinary holds begun before it | −0.02 [−0.06, +0.03] | −0.02 [−0.05, +0.02] |
| Left over: none | 0.00 [−0.05, +0.04] | −0.01 [−0.04, +0.03] |
| **All** | **−0.15 [−0.22, −0.07]** | **−0.09 [−0.15, −0.02]** |

- **Running is not the cause.** It is about a sixth of the drop in the first 10 s and nothing over 20 s.
- **The held men are the larger part,** about half in 10 s and three fifths in 20 s. If only the first 5 s of a hold are counted it is −0.04 [−0.07, −0.01] and −0.01 [−0.03, +0.01], and the rest moves into "none". So in the first 10 s the held men account for between a quarter and a half of the drop.
- **Some of it is chance from before the fall.** When the leader fell, the squads with the part had 3.85 other men left against 4.13, 2.82 ambushers against 2.92, and it came 2.6 s later. Nothing sets the arms apart up to there. With these three taken out by a regression the drop is −0.12 [−0.19, −0.05] in 10 s and −0.06 [−0.13, 0.00] in 20 s.

**The kills.** Of the 0.44 a squad, 0.43 are found in squads whose leader fell (165 and 166), where they are 0.57 [0.28, 0.85] a squad. 0.51 of these 0.57 come within 20 s. Kills are men's living seconds, times rounds a second, times kills a round:

| Kills a squad whose leader fell | 10 s | 20 s |
| --- | ---: | ---: |
| Fewer living seconds | −0.05 [−0.12, +0.01] | −0.09 [−0.21, +0.03] |
| Fewer rounds a second | −0.18 [−0.26, −0.09] | −0.19 [−0.33, −0.04] |
| of these: running, held without a leader, left over | −0.03, −0.09, −0.05 | 0.00, −0.12, −0.07 |
| Fewer kills a round | −0.16 [−0.36, +0.06] | −0.24 [−0.51, +0.01] |
| **All** | **−0.39 [−0.61, −0.15]** | **−0.51 [−0.78, −0.25]** |

- Running explains next to nothing of the kills either. Over 20 s fewer rounds are a good third, and fewer kills for each round nearly half. The second is the least certain figure of this table: its interval reaches zero in both spans.
- With the men, ambushers and time of the fall taken out, 0.57 becomes 0.44 [0.18, 0.72], so about a quarter of the loss is owed to how the squads stood before the part could act.
- *Weak:* who killed an ambusher is not recorded. If each kill goes to the men who fired in the 0.35 s before it, men held without a leader score 2.9 kills for 100 rounds against 4.5, and the other states are alike in both arms. In about two thirds of the kills two or more men had fired, and there are only 245 and 159 kills, so this points somewhere and shows nothing.

**Seconds 2 to 5 of a hold without a leader: can they not see, or do they not shoot?** *The records cannot settle it.* They hold no line of sight, no exposure and no posture after the hold has begun. What they do say:

| Seconds 2 to 5 | Men | Rounds a second | Fired at all | Rounds a second of those who did |
| --- | ---: | ---: | ---: | ---: |
| Without the part, held by nothing | 101 | 1.57 | 84% | 1.87 |
| With it, held | 182 | 0.92 | 71% | 1.29 |
| Ordinary hold begun after the fall, without and with | 182, 175 | 0.66, 0.54 | 48%, 44% | 1.36, 1.23 |

- **Most of them have something to shoot at.** 71% fire in those three seconds.
- **Two thirds of the gap is among men who do fire.** Of the −0.65 [−0.89, −0.39] rounds a second, −0.45 [−0.63, −0.27] is that those who fire do so less, and −0.20 [−0.35, −0.04] that more men are silent.
- **The silent ones are open.** 52 of 182 against 16 of 101. Of the 52, 49 are still there in the next five seconds and 12 of those fire. That fits men who see nobody, and men who do not shoot, equally well.
- **A held man without a leader does not shoot less than one in an ordinary hold,** but more. What he shoots less than is a man whom nothing holds.
- **Posture:** known only up to the last tenth of a second before the hold. 121 of the 213 held men were upright and 92 kneeling, against 48 and 77 without the part. It makes no difference to their fire: 0.95 and 0.89 rounds a second.
- The two groups are not the same men. 100 of the 182 came walking, against 14 of the 101, because without the part most walkers never reach a hold. Among those who came by an ordinary hop the gap is the same, 0.96 against 1.67 (63 and 72 men). So it is without the autoriflemen, 0.90 against 1.38.

*What an answer took:* new missions with an observer, [next](#can-the-silent-men-see).

### Can the silent men see

**Written before the runs** (one mission in advance was read, to see that the observer works, and one more was run with it).

- *Missions:* the panel's own ambush, 80 m, YELLOW, both arms as before, on the build with the [walk past the spot](arrival_of_walks.md) on. 24 missions, `--first 9800` to `9823`, half at 60 and half at 30 frames a second. If the rule below is not met, 24 more (`9824` to `9847`), then no more.
- *Observer:* [leaderless_sight.sqf](../research/probes/moving_start/fights/leaderless_sight.sqf), five times a second for the first 10 s of every hold that begins after the first leader fell. The enemies are taken by `BIS_fnc_sideIsEnemy`.
- *Each sample goes to the first of these that is true,* over the living enemies the man or his squad knows:
  1. *None known.*
  2. *No line:* nothing free from his eye to the head or chest of any of them.
  3. *Cannot shoot over it:* free from the eye, but not from the shoulder, where bCombat measures the line of fire.
  4. *Not seen:* a line from eye and shoulder, but his own last sight of all of those is more than a second old. Beyond 50 m Arma [looks again](../research/sight_retest.md) only after up to 20 s.
  5. *No target:* a line, seen, and neither `assignedTarget` nor `getAttackTarget` names one of those.
  6. *Ready:* a line, seen and a target. A silent man there is asked further: line-of-fire safety, a comrade in the line, reloading, his aim more than 10 degrees off, his posture changing.
- *A man* belongs where he spends most of the samples of the span.
- *Answered* if among the held men who are silent in seconds 2 to 5 the largest group stands clear of the next: the interval of the difference of their shares, over whole squads, lies above 0. The gap to the other arm counts as explained by where the men are if the shares, at the mean rates, make up at least half of it.

**The answer: they cannot see, because they lie down behind their cover.** 48 missions of 48, on `d36268d6`. After the first 24 the rule was not met (+0.33 [−0.05, +0.68]), after 48 it is.

*Held* is a hold without a leader with the part. *Loose* is the same note without the part, where Arma does not take the STOP. *Ordinary* is a hold begun under the new leader, both arms together.

| Seconds 2 to 5 | Held, 151 men | Loose, 73 | Ordinary, 318 |
| --- | ---: | ---: | ---: |
| Rounds a second | 0.90 | 1.63 | 0.50 |
| Silent | 42 (28%) | 9 (12%) | 185 (58%) |
| *All men, share of the time:* no line | 44% | 6% | 63% |
| none known | 3% | 6% | 14% |
| cannot shoot over it | 2% | 0% | 1% |
| not seen | 0% | 0% | 0% |
| no target | 3% | 4% | 2% |
| ready | 47% | 83% | 20% |
| Rounds a second while ready | 1.67 | 1.84 | 1.68 |
| Prone | 43% | 11% | 59% |

| The silent men, each where he spends most of the span | Held, 42 | Loose, 9 | Ordinary, 185 |
| --- | ---: | ---: | ---: |
| no line | 28 (67%) | 2 | 138 (75%) |
| none known | 4 (10%) | 2 | 38 (21%) |
| no target | 1 (2%) | 0 | 3 (2%) |
| ready, and does not fire | 9 (21%) | 5 | 6 (3%) |

- **The rule is met.** Among the silent held men "no line" leads the next group by 45 points [20, 71].
- **It explains the gap to the loose men.** Held men fire 0.73 [0.45, 1.01] rounds a second less. 0.60 [0.44, 0.75] of that is where they are, 0.14 [−0.09, +0.38] how they fire there. A held man with a line, a sight and a target fires like the others.
- **Over the first 10 s it is the same:** 41% of the time without a line against 5%, 0.79 rounds a second against 1.21, and all of the difference lies in where they are (−0.43 [−0.55, −0.32]). 14 of 150 held men are silent for the whole 10 s, 10 of them for want of a line.
- **It is the posture.** 86% of the held samples without a line are of a prone man. On his knees he would have a line in 97% of all of them.
- **What it is not.** Arma's late second look plays no part: the ambushers fire, and who fires is seen at once. Line-of-fire safety blocked nobody. A held man has a fire task as often as a loose one (69% and 70%).
- **The ready who are silent** are few: 25 man-seconds among the held. In 37% a comrade stood within 0.6 m of the line, in 44% nothing was found.

**What lays them down** *(looked at after the count above)*. Not the hold. It is bCombat's own rule for a man under fire who decides to stay where he is: he takes the highest posture his cover hides, and behind this low barrier that is prone (`"stay"` in `bcombat_fnc_cover_held`, carried out by `bcombat_fnc_stance_set`). The rule leaves out a man whose command is MOVE.

| Seconds 2 to 5 | Men | Rounds a second | Prone | Lies down, times for each second he is up |
| --- | ---: | ---: | ---: | ---: |
| Held, command still MOVE (nobody leads, the speed cap on) | 65 | 1.95 | 4% | 0.03 |
| Held, command STOP (mostly after the leader is named, the cap off) | 143 | 0.71 | 50% | 0.42 |
| Loose, MOVE | 77 | 1.64 | 7% | 0.05 |
| Ordinary, STOP | 305 | 0.51 | 58% | 0.32 |

- **The speed cap and the destination on his own place do not keep him from firing.** While they act he fires as much as a loose man. The drop comes when the hold turns into the ordinary STOP: −1.23 [−1.57, −0.87] rounds a second. Of 134 men who were up at that moment 80 were prone within a second and 106 within three.
- **The rule itself was watched** in four more missions (`9790` to `9793`, [leaderless_duck.sqf](../research/probes/moving_start/fights/leaderless_duck.sqf)), a check of the cause and not part of the count. Under MOVE a held man had decided to duck 89 times and was not laid down once. Under STOP he was put or left prone 69 times of 71. No other rule laid a held man down.
- **So a loose man shoots more because he never got his STOP.** Every man in an ordinary hold is under the same rule, and is silent more often still.
- **Half of them go up and down.** 89 of 181 held men lay down more than once in 10 s. In 42% of the time without a line a fire task had already told him to rise, in another 42% he had no fire task.
- **Lying down is worth something.** Within 10 s of the hold 19% of the held men are dead and 43% of the loose, −24 points [−36, −13]. The two are not the same men, so this is no measure of the rule.

*A repair in a sentence, not built:* a man in cover who has a fire task and a living enemy he has just seen stays at the lowest posture that has a line to him, and ducks to prone only while his suppression is high. That is a change to every hold of the mod, not to this part.

**The kills did not repeat.** The same 48 missions are a second panel, with the walk past the spot on in both arms and the observer running. Read with the panel's own reader, for all squads:

| With the part less without | First panel | This one | Both, 432 squads an arm |
| --- | ---: | ---: | ---: |
| Ambushers killed after the leader's fall | −0.44 [−0.69, −0.19] | +0.01 [−0.23, +0.26] | −0.22 [−0.39, −0.04] |
| Rounds a living second, 10 s after | −0.15 [−0.22, −0.08] | −0.10 [−0.17, −0.02] | −0.12 [−0.18, −0.07] |
| Deaths of the other five in 20 s | −0.09 [−0.40, +0.20] | −0.29 [−0.62, +0.02] | −0.19 [−0.42, +0.02] |
| Orders replaced, points | −14.9 | −13.7 | −14.3 [−16.2, −12.4] |

The lost fire is there again. The lost kills are half of what the first panel said, and their interval still lies below 0.

**Limits.** One low barrier, one range, YELLOW, ambushers who fire all the time. Behind a wall that hides a kneeling man the rule asks for a kneel, and nothing of this need hold.

### With the rule that an order ends the fire pause

25 December 2026. Master has since learned to end a soldier's [fire pause](fire_pause_ownership.md#an-order-ends-the-pause) when somebody else orders him to move. Every `doMove`, `doFollow` or `moveTo` of the mod's own has to be marked before it is given (`bcombat_fnc_order_own`), or it counts as such an order. The pause now caps the speed at 0.01, and only a cap of exactly 0 keeps a soldier from being moved.

| What this line adds or changes | Command | Marked? |
| --- | --- | --- |
| Takeover, upright start, extra stride, kneel after the run | Animations, `setUnitPosWeak`, `forceSpeed 20` | Needs none: no order to move |
| What follows a hop | `doMove`, or `moveTo` under an ATTACK, through `bcombat_fnc_cover_issue_move` and `bcombat_fnc_owner_move_order` | Yes, in both |
| Walk past the spot (part switch) | The same two functions, with the farther point | Yes. The merge had to join the two changes of `cover_issue_move` |
| Hold without a leader, and braking | `setDestination` on his own place with "DoNotPlan", `forceSpeed 0.01` | Deliberately not. It never reads as a new order, and the mark would hide a real one for 0.5 s |
| The hold becomes a STOP under the next leader | `doStop` | Needs none: a STOP the mod owns is read as its own |
| Release of the hold | Gives back the speed, no command | Needs none. The `doFollow` or `doMove` of a later return is marked |
| Longer walk of a wounded man | Moves the time limit only | Needs none |

Forced speeds: the hold's 0.01 passes the test for exactly 0, as it must for the next hop. A 0 of the mission's during the hold still ends it. The hold and the fire pause use the same number, and a restore that finds "his" number would then lift the other's. They never lie on one soldier together: the fire task takes no pause while he is held, and a cover move ends the pause before it starts.

`test_body_orders` is new and has the four places where the two meet: a runner who is taken over in the frame his fire pause begins, and a man who fires from the hold without a leader and gets a leader with an order, a leader without one, or the mission's `forceSpeed 0`.

Two `moveTo` without a mark of their own were seen beside the way, both master's: the one a cover move gives again after 1.5 s, and the step to a cover's edge (`bcombat_fnc_owner_edge_move`). Not looked into and not changed.

### Checks

After the second merge of master, with the walk past the spot on, on `d36268d6`: `hemtt check`, `hemtt build --no-bin` and the self-test pass. Tier 3 with a Headless Client: 117 of 117, no script errors, `test_hc_locality` passed.

After the first merge of master, on `8e17b7b6`: `hemtt check`, `hemtt build --no-bin` and the self-test pass. Tier 3 with a Headless Client: 117 of 117, no script errors, `test_hc_locality` passed. `test_body_orders` 20 of 20.

Before it, on `928ceb66`: `hemtt check`, `hemtt build --no-bin` and the self-test pass. Tier 3 with a Headless Client: 114 of 114, no script errors, `test_hc_locality` passed.

- `test_leaderless_motion` is new: the switch off (no takeover, no braking, no cap, the ordinary STOP is noted), the part off with the switch on, the takeover and the braking under a dead leader, the extra stride at a barrier, the switch turned off during the hold, a dead player as leader. 10 of 10.
- `test_leaderless_cover` runs with the switch on and turns it off in its lane M. 10 of 10.
- `test_hc_framework_guards` has both lanes of soldiers who change machine: one in the stop of a takeover, one held without a leader. 10 of 10.
- `test_moving_start` refused for the wrong reason now and then in its cases of blocked ground. Its fixture is steadier, the mod was not at fault. 10 of 10.

**Not checked:** no person has played it. RED was not run again. The larger wounded panel was not run.

### What to look for in play

With **Dev: Body** on, a squad that walks into fire at close range and loses its leader in the first seconds. Set `bcombat_leaderless_cover = 0` in the debug console, where the AI runs, to see the same without this part.

- *Working:* men who reach cover stay there, turn and shoot. Nobody runs on alone to where the leader fell. A man running the other way stops, turns and goes to his cover. They move again within seconds of the new leader.
- *Wrong:* a man jumps several metres in one frame. A man stands frozen, or creeps, after somebody else has taken over. You become the leader and somebody does not follow your first order.
- *The open question:* does the squad still fight back in the ten seconds after its leader falls, or do too many lie flat behind their cover? Under YELLOW and under RED.
